extends CharacterBody2D
## Top-down player controller for the Unknown Cultivator.
## Step 06 scope: 8-directional smooth movement, physics-synced Camera2D follow,
## and directional basic sword combat with Sword Qi visual effects and hitbox detection.

signal attack_started(direction: Vector2)
signal attack_hit_target(target: Node, damage: int)
signal attack_finished()

const IDLE_ANIMATIONS: Dictionary = {
	Vector2.DOWN: &"idle_down",
	Vector2.UP: &"idle_up",
	Vector2.LEFT: &"idle_left",
	Vector2.RIGHT: &"idle_right",
}

const WALK_ANIMATIONS: Dictionary = {
	Vector2.DOWN: &"walk_down",
	Vector2.UP: &"walk_up",
	Vector2.LEFT: &"walk_left",
	Vector2.RIGHT: &"walk_right",
}

const ATTACK_ANIMATIONS: Dictionary = {
	Vector2.DOWN: &"attack_down",
	Vector2.UP: &"attack_up",
	Vector2.LEFT: &"attack_left",
	Vector2.RIGHT: &"attack_right",
}

# ==============================================================================
# 1. Movement Settings
# ==============================================================================
@export_group("Movement")
@export_range(10.0, 600.0, 5.0, "suffix:px/s") var move_speed: float = 180.0
@export_range(100.0, 5000.0, 50.0, "suffix:px/s²") var acceleration: float = 1400.0
@export_range(100.0, 5000.0, 50.0, "suffix:px/s²") var deceleration: float = 1600.0

@export_group("Camera")
@export_range(1.0, 20.0, 0.5) var camera_smoothing_speed: float = 6.0

# ==============================================================================
# 2. Combat Settings
# ==============================================================================
@export_group("Combat")
@export_range(1, 500, 1) var attack_damage: int = 25
@export_range(0.1, 2.0, 0.05, "suffix:s") var attack_cooldown: float = 0.45
@export_range(0.05, 0.6, 0.01, "suffix:s") var attack_active_duration: float = 0.20
@export_range(0.0, 0.3, 0.01, "suffix:s") var attack_active_delay: float = 0.08
@export_range(16.0, 96.0, 1.0, "suffix:px") var attack_reach: float = 38.0
@export_range(12.0, 64.0, 1.0, "suffix:px") var attack_hitbox_width: float = 32.0
@export_range(12.0, 64.0, 1.0, "suffix:px") var attack_hitbox_depth: float = 28.0
@export var lock_movement_during_attack: bool = true
@export var sword_slash_scene: PackedScene

# ==============================================================================
# 3. Player State
# ==============================================================================
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_collision: CollisionShape2D = $AttackArea/CollisionShape2D

var input_direction: Vector2 = Vector2.ZERO
var is_moving: bool = false
## Last active cardinal facing direction (DOWN, UP, LEFT, or RIGHT).
var facing_direction: Vector2 = Vector2.DOWN

var is_attacking: bool = false
var _attack_direction: Vector2 = Vector2.DOWN
var _attack_cooldown_timer: float = 0.0
var _attack_elapsed: float = 0.0
var _hitbox_active: bool = false
var _slash_spawned: bool = false
var _hit_targets: Array[Node] = []


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_initialize_camera()
	_initialize_combat()
	play_idle_animation()


func _initialize_camera() -> void:
	if camera == null:
		camera = get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return

	camera.enabled = true
	camera.ignore_rotation = true
	camera.zoom = Vector2.ONE
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = camera_smoothing_speed
	camera.limit_smoothed = true
	camera.make_current()
	camera.reset_smoothing()


func _initialize_combat() -> void:
	if animated_sprite != null and not animated_sprite.animation_finished.is_connected(_on_animation_finished):
		animated_sprite.animation_finished.connect(_on_animation_finished)

	if attack_area != null:
		attack_area.monitoring = true
		attack_area.monitorable = false
		if not attack_area.area_entered.is_connected(_on_attack_area_entered):
			attack_area.area_entered.connect(_on_attack_area_entered)

	_set_hitbox_enabled(false)


## Configures Camera2D world boundaries in pixel coordinates and resets smoothing.
func configure_camera_limits(world_bounds: Rect2i) -> void:
	var cam: Camera2D = camera
	if cam == null:
		cam = get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return

	cam.limit_left = world_bounds.position.x
	cam.limit_top = world_bounds.position.y
	cam.limit_right = world_bounds.end.x
	cam.limit_bottom = world_bounds.end.y
	cam.reset_smoothing()


func _physics_process(delta: float) -> void:
	_update_cooldowns(delta)
	input_direction = _read_movement_input()
	is_moving = input_direction != Vector2.ZERO

	if _wants_attack():
		_start_attack()

	if is_attacking:
		_process_active_attack(delta)
	else:
		_update_facing_direction(input_direction)

	_apply_movement(delta)
	_move_and_collide()
	_update_animation()


# ==============================================================================
# 4. Input Handling
# ==============================================================================
func _read_movement_input() -> Vector2:
	# Input.get_vector cancels opposing keys and normalizes diagonals to length <= 1.0.
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func _wants_attack() -> bool:
	return Input.is_action_just_pressed(&"attack") and _can_attack()


func _can_attack() -> bool:
	return not is_attacking and _attack_cooldown_timer <= 0.0


# ==============================================================================
# 5. Physics and Movement
# ==============================================================================
func _apply_movement(delta: float) -> void:
	if is_attacking and lock_movement_during_attack:
		velocity = velocity.move_toward(Vector2.ZERO, deceleration * delta)
		return

	if is_moving:
		var target_velocity: Vector2 = input_direction * move_speed
		velocity = velocity.move_toward(target_velocity, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, deceleration * delta)


func _move_and_collide() -> void:
	move_and_slide()


# ==============================================================================
# 6. Facing Direction
# ==============================================================================
## Public helper to explicitly set cardinal facing direction and update animation.
func set_facing_direction(direction: Vector2) -> void:
	if direction == Vector2.ZERO or is_attacking:
		return
	_update_facing_direction(direction)
	_update_animation()


func _update_facing_direction(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return

	var abs_x: float = absf(direction.x)
	var abs_y: float = absf(direction.y)

	# Dominant-axis selection with flicker prevention on equal-magnitude diagonals.
	if abs_x > abs_y + 0.001:
		facing_direction = Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
	elif abs_y > abs_x + 0.001:
		facing_direction = Vector2.DOWN if direction.y > 0.0 else Vector2.UP
	else:
		var horiz: Vector2 = Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
		var vert: Vector2 = Vector2.DOWN if direction.y > 0.0 else Vector2.UP
		if facing_direction != horiz and facing_direction != vert:
			facing_direction = horiz


# ==============================================================================
# 7. Attack Execution
# ==============================================================================
func _update_cooldowns(delta: float) -> void:
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(_attack_cooldown_timer - delta, 0.0)


func _start_attack() -> void:
	is_attacking = true
	_attack_direction = facing_direction
	_attack_cooldown_timer = attack_cooldown
	_attack_elapsed = 0.0
	_hitbox_active = false
	_slash_spawned = false
	_hit_targets.clear()

	_configure_attack_hitbox(_attack_direction)
	_set_hitbox_enabled(false)
	play_attack_animation(_attack_direction)
	attack_started.emit(_attack_direction)


func _process_active_attack(delta: float) -> void:
	_attack_elapsed += delta
	var active_end: float = attack_active_delay + attack_active_duration

	if not _slash_spawned and _attack_elapsed >= attack_active_delay:
		_slash_spawned = true
		_spawn_sword_slash_effect(_attack_direction)

	var should_be_active: bool = _attack_elapsed >= attack_active_delay and _attack_elapsed <= active_end
	if should_be_active != _hitbox_active:
		_set_hitbox_enabled(should_be_active)
		if should_be_active:
			_check_existing_overlaps()


func _spawn_sword_slash_effect(direction: Vector2) -> void:
	if sword_slash_scene == null:
		return

	var effect: Node2D = sword_slash_scene.instantiate() as Node2D
	if effect == null:
		return

	# Place the slash arc visually in front of the cultivator's torso/sword.
	var spawn_offset: Vector2 = direction * (attack_reach * 0.65) + Vector2(0.0, -16.0)
	effect.global_position = global_position + spawn_offset
	if effect.has_method(&"setup"):
		effect.call(&"setup", direction)

	var parent_node: Node = get_parent()
	if parent_node != null:
		parent_node.add_child(effect)
	else:
		add_child(effect)


# ==============================================================================
# 8. Hitbox Activation
# ==============================================================================
func _configure_attack_hitbox(direction: Vector2) -> void:
	if attack_area == null or attack_collision == null:
		return

	# Position hitbox in front of the player's torso along the locked attack direction.
	var reach_offset: Vector2 = direction * (attack_reach * 0.65) + Vector2(0.0, -14.0)
	attack_area.position = reach_offset

	var rect := attack_collision.shape as RectangleShape2D
	if rect == null:
		rect = RectangleShape2D.new()
		attack_collision.shape = rect

	# Vertically oriented for UP/DOWN swings, horizontally oriented for LEFT/RIGHT swings.
	if absf(direction.y) > absf(direction.x):
		rect.size = Vector2(attack_hitbox_width, attack_hitbox_depth)
	else:
		rect.size = Vector2(attack_hitbox_depth, attack_hitbox_width)


func _set_hitbox_enabled(enabled: bool) -> void:
	_hitbox_active = enabled
	if attack_collision != null:
		attack_collision.disabled = not enabled


# ==============================================================================
# 9. Damage Detection
# ==============================================================================
func _on_attack_area_entered(area: Area2D) -> void:
	if not _hitbox_active or not is_attacking:
		return
	_try_apply_damage_to_area(area)


func _check_existing_overlaps() -> void:
	if attack_area == null or not _hitbox_active:
		return
	for area in attack_area.get_overlapping_areas():
		_try_apply_damage_to_area(area)


func _try_apply_damage_to_area(area: Area2D) -> void:
	if area == null:
		return

	var target: Node = _resolve_damage_target(area)
	if target == null or target == self:
		return
	if target in _hit_targets:
		return

	_hit_targets.append(target)
	target.call(&"take_damage", attack_damage, self)
	attack_hit_target.emit(target, attack_damage)


func _resolve_damage_target(area: Area2D) -> Node:
	if area.has_meta(&"damage_target"):
		var meta_target: Variant = area.get_meta(&"damage_target")
		if meta_target is Node and (meta_target as Node).has_method(&"take_damage"):
			return meta_target as Node
	if area.is_in_group(&"damageable") and area.has_method(&"take_damage"):
		return area
	var parent_node: Node = area.get_parent()
	if parent_node != null and parent_node.is_in_group(&"damageable") and parent_node.has_method(&"take_damage"):
		return parent_node
	return null


# ==============================================================================
# 10. Animation Selection
# ==============================================================================
func _update_animation() -> void:
	# Priority: 1. Attack -> 2. Walk -> 3. Idle
	if is_attacking:
		return

	if is_moving:
		play_walk_animation()
	else:
		play_idle_animation()


func play_idle_animation() -> void:
	var anim_name: StringName = IDLE_ANIMATIONS.get(facing_direction, &"idle_down")
	_play_animation_safe(anim_name)


func play_walk_animation() -> void:
	var anim_name: StringName = WALK_ANIMATIONS.get(facing_direction, &"walk_down")
	_play_animation_safe(anim_name)


func play_attack_animation(direction: Vector2) -> void:
	var anim_name: StringName = ATTACK_ANIMATIONS.get(direction, &"attack_down")
	_play_animation_safe(anim_name, true)


func _play_animation_safe(anim_name: StringName, force_restart: bool = false) -> void:
	var sprite: AnimatedSprite2D = animated_sprite
	if sprite == null:
		sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return

	if sprite.sprite_frames.has_animation(anim_name):
		if force_restart or sprite.animation != anim_name or not sprite.is_playing():
			sprite.play(anim_name)


# ==============================================================================
# 11. Attack Completion
# ==============================================================================
func _on_animation_finished() -> void:
	if not is_attacking:
		return
	_finish_attack()


func _finish_attack() -> void:
	is_attacking = false
	_set_hitbox_enabled(false)
	_hit_targets.clear()
	attack_finished.emit()

	# Immediately resume walking or idle based on current input state.
	input_direction = _read_movement_input()
	is_moving = input_direction != Vector2.ZERO
	if is_moving:
		_update_facing_direction(input_direction)
		play_walk_animation()
	else:
		play_idle_animation()
