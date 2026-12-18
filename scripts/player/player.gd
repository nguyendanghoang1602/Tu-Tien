extends CharacterBody2D
## Top-down player controller for the Unknown Cultivator.
## Step 08 scope: 8-directional movement, physics-synced Camera2D follow,
## directional sword combat + Sword Qi, Space Rift spatial teleportation (Thuan Di),
## and complete Player Health, Damage, Healing, Unified Invincibility & Death system.

# Combat signals
signal attack_started(direction: Vector2)
signal attack_hit_target(target: Node, damage: int)
signal attack_finished()

# Spatial teleportation signals
signal teleport_started(origin: Vector2, destination: Vector2, direction: Vector2)
signal teleport_completed(destination: Vector2)
signal teleport_cancelled(reason: StringName)

# Health, damage, healing & death signals
signal health_changed(current: int, maximum: int)
signal damaged(amount: int, current: int, source: Node)
signal healed(amount: int, current: int)
signal died()
signal damage_ignored_invincible(amount: int, source: Node)

enum PlayerState {
	IDLE,
	MOVING,
	ATTACKING,
	TELEPORTING,
	HURT,
	DEAD,
}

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

const MIN_TELEPORT_DISTANCE: float = 16.0
const OBSTACLE_BACKOFF_MARGIN: float = 2.0

# ==============================================================================
# 1. Movement & Camera Settings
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
# 3. Spatial Teleportation Settings (Thuan Di - Space Rift)
# ==============================================================================
@export_group("Spatial Teleportation")
@export_range(48.0, 400.0, 8.0, "suffix:px") var teleport_distance: float = 200.0
@export_range(0.05, 0.5, 0.01, "suffix:s") var teleport_activation_duration: float = 0.12
@export_range(0.2, 5.0, 0.1, "suffix:s") var teleport_cooldown: float = 1.2
@export_range(0.05, 1.5, 0.05, "suffix:s") var teleport_invincibility_duration: float = 0.30
@export_range(0.15, 1.5, 0.05, "suffix:s") var rift_lifetime: float = 0.45
@export var space_rift_scene: PackedScene
@export var spatial_dissolve_scene: PackedScene
@export var spatial_reappear_scene: PackedScene

# ==============================================================================
# 4. Health, Healing & Invincibility Settings
# ==============================================================================
@export_group("Health")
@export_range(1, 99999, 50) var max_hp: int = 1000:
	set(value):
		var clamped_max: int = maxi(value, 1)
		if max_hp == clamped_max:
			return
		max_hp = clamped_max
		if current_hp > max_hp:
			current_hp = max_hp
		if is_node_ready():
			health_changed.emit(current_hp, max_hp)

@export_range(0, 99999, 50) var current_hp: int = 1000:
	set(value):
		var clamped_hp: int = clampi(value, 0, maxi(max_hp, 1))
		if current_hp == clamped_hp:
			return
		current_hp = clamped_hp
		if is_node_ready():
			health_changed.emit(current_hp, max_hp)

@export_range(0.05, 3.0, 0.05, "suffix:s") var damage_invincibility_duration: float = 0.80
@export_range(0.05, 0.5, 0.01, "suffix:s") var hurt_flash_duration: float = 0.14
@export_range(0.05, 0.5, 0.01, "suffix:s") var hurt_animation_duration: float = 0.22
@export var hp_regeneration_enabled: bool = false
@export_range(0.0, 200.0, 1.0, "suffix:hp/s") var hp_regeneration_per_second: float = 10.0
@export var hit_impact_scene: PackedScene
@export var heal_effect_scene: PackedScene

# ==============================================================================
# 5. Player State & Nodes
# ==============================================================================
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var body_collision: CollisionShape2D = $CollisionShape2D
@onready var camera: Camera2D = $Camera2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_collision: CollisionShape2D = $AttackArea/CollisionShape2D

@onready var sfx_gather: AudioStreamPlayer = get_node_or_null("SpatialSfx/SfxGather") as AudioStreamPlayer
@onready var sfx_tear: AudioStreamPlayer = get_node_or_null("SpatialSfx/SfxTear") as AudioStreamPlayer
@onready var sfx_vanish: AudioStreamPlayer = get_node_or_null("SpatialSfx/SfxVanish") as AudioStreamPlayer
@onready var sfx_reappear: AudioStreamPlayer = get_node_or_null("SpatialSfx/SfxReappear") as AudioStreamPlayer
@onready var sfx_collapse: AudioStreamPlayer = get_node_or_null("SpatialSfx/SfxCollapse") as AudioStreamPlayer

@onready var spiritual_energy: SpiritualEnergySystem = get_node_or_null("SpiritualEnergy") as SpiritualEnergySystem
@onready var equipment_manager: EquipmentManager = get_node_or_null("EquipmentManager") as EquipmentManager
@onready var weapon_controller: WeaponController = get_node_or_null("WeaponController") as WeaponController
@onready var artifact_controller: ArtifactController = get_node_or_null("ArtifactController") as ArtifactController
@onready var combination_controller: CombinationController = get_node_or_null("CombinationController") as CombinationController

var _base_max_hp: int = 1000
var _base_move_speed: float = 180.0
var _equipment_move_speed_bonus: float = 0.0
var _equipment_hp_regen: float = 0.0
var _equipment_defense: float = 0.0
var _current_attack_damage: int = 25
var _current_attack_active_delay: float = 0.08
var _current_attack_active_duration: float = 0.20
var _current_attack_locks_movement: bool = true

var state: PlayerState = PlayerState.IDLE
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

var is_teleporting: bool = false
var _teleport_direction: Vector2 = Vector2.DOWN
var _teleport_destination: Vector2 = Vector2.ZERO
var _teleport_elapsed: float = 0.0
var _teleport_relocated: bool = false
var _teleport_cooldown_timer: float = 0.0
var _world_bounds: Rect2i = Rect2i()
var _has_world_bounds: bool = false

var is_dead: bool = false
var is_hurt: bool = false
var _hurt_timer: float = 0.0
var _flash_timer: float = 0.0
var _flash_color: Color = Color.WHITE
var _regen_accumulator: float = 0.0
var _invincibility_blink_elapsed: float = 0.0
## Unified source-based invincibility map: { StringName source -> float remaining_seconds }
var _invincibility_sources: Dictionary = {}


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group(&"player")
	add_to_group(&"damageable")

	_base_max_hp = maxi(max_hp, 1)
	_base_move_speed = move_speed
	max_hp = _base_max_hp
	current_hp = max_hp
	is_dead = false
	state = PlayerState.IDLE

	_initialize_camera()
	_initialize_combat()
	_initialize_equipment_ecosystem()
	play_idle_animation()
	health_changed.emit(current_hp, max_hp)


func _exit_tree() -> void:
	if animated_sprite != null:
		animated_sprite.visible = true
		animated_sprite.modulate = Color.WHITE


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


func _initialize_equipment_ecosystem() -> void:
	if equipment_manager == null:
		return
	equipment_manager.set_combat_lock_callback(func() -> bool:
		return is_attacking or is_teleporting
	)
	if not equipment_manager.stats_recalculated.is_connected(_on_equipment_stats_recalculated):
		equipment_manager.stats_recalculated.connect(_on_equipment_stats_recalculated)
	if weapon_controller != null:
		weapon_controller.setup(self, equipment_manager, spiritual_energy)
	if artifact_controller != null:
		artifact_controller.setup(self, equipment_manager, spiritual_energy)
	if combination_controller != null:
		combination_controller.setup(self, equipment_manager, spiritual_energy, weapon_controller)
	_on_equipment_stats_recalculated(equipment_manager.total_stats)
	current_hp = max_hp
	if spiritual_energy != null:
		spiritual_energy.reset_full()


func _on_equipment_stats_recalculated(stats: EquipmentStats) -> void:
	if stats == null:
		return
	var new_max_hp: int = maxi(_base_max_hp + stats.hp_bonus, 1)
	var prev_max_hp: int = max_hp
	max_hp = new_max_hp
	if new_max_hp > prev_max_hp and not is_dead:
		current_hp = mini(current_hp + (new_max_hp - prev_max_hp), max_hp)
	else:
		current_hp = mini(current_hp, max_hp)

	_equipment_move_speed_bonus = stats.move_speed_bonus
	_equipment_hp_regen = stats.hp_regen
	_equipment_defense = stats.defense
	if spiritual_energy != null:
		spiritual_energy.apply_bonus(stats.max_spiritual_energy)
	health_changed.emit(current_hp, max_hp)


## Configures Camera2D world boundaries in pixel coordinates and stores them for teleport validation.
func configure_camera_limits(world_bounds: Rect2i) -> void:
	_world_bounds = world_bounds
	_has_world_bounds = world_bounds.size.x > 0 and world_bounds.size.y > 0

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
	_update_timers(delta)
	_update_sprite_feedback(delta)

	# DEAD state permanently locks all player actions until explicit respawn().
	if is_dead:
		velocity = velocity.move_toward(Vector2.ZERO, deceleration * delta)
		_move_and_collide()
		return

	_process_hp_regeneration(delta)

	input_direction = _read_movement_input()
	is_moving = input_direction != Vector2.ZERO

	# TELEPORTING has highest live action priority.
	if is_teleporting:
		_process_teleport_sequence(delta)
		return

	if _wants_teleport():
		if _try_start_teleport():
			return

	_handle_equipment_combat_inputs()

	if _wants_attack():
		_start_attack()

	if is_attacking:
		_process_active_attack(delta)
	elif is_hurt:
		_update_facing_direction(input_direction)
	else:
		_update_facing_direction(input_direction)
		state = PlayerState.MOVING if is_moving else PlayerState.IDLE

	_apply_movement(delta)
	_move_and_collide()
	_update_animation()


# ==============================================================================
# 6. Input Handling
# ==============================================================================
func _read_movement_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


func _wants_attack() -> bool:
	return Input.is_action_just_pressed(&"attack") and _can_attack()


func _can_attack() -> bool:
	return not is_dead and not is_attacking and not is_teleporting and _attack_cooldown_timer <= 0.0


func _wants_teleport() -> bool:
	return Input.is_action_just_pressed(&"dash") and _can_teleport()


func _can_teleport() -> bool:
	return not is_dead and not is_teleporting and _teleport_cooldown_timer <= 0.0


func _handle_equipment_combat_inputs() -> void:
	if is_dead or is_teleporting:
		return
	if InputMap.has_action(&"switch_weapon") and Input.is_action_just_pressed(&"switch_weapon"):
		if equipment_manager != null:
			equipment_manager.switch_weapons()
	if InputMap.has_action(&"weapon_skill") and Input.is_action_just_pressed(&"weapon_skill"):
		if weapon_controller != null and not is_attacking:
			weapon_controller.execute_active_skill(facing_direction)
	if InputMap.has_action(&"combo_technique") and Input.is_action_just_pressed(&"combo_technique"):
		if combination_controller != null and not is_attacking:
			combination_controller.execute_combination(facing_direction)
	if artifact_controller != null:
		var art_actions: Array[StringName] = [&"artifact_1", &"artifact_2", &"artifact_3", &"artifact_4", &"artifact_5"]
		for idx in range(art_actions.size()):
			var act: StringName = art_actions[idx]
			if InputMap.has_action(act) and Input.is_action_just_pressed(act):
				artifact_controller.handle_quick_slot_press(idx, facing_direction)
		if InputMap.has_action(&"use_artifact") and Input.is_action_just_pressed(&"use_artifact"):
			artifact_controller.activate_selected_artifact(facing_direction)


# ==============================================================================
# 7. Physics and Movement
# ==============================================================================
func _apply_movement(delta: float) -> void:
	if is_dead or (is_attacking and _current_attack_locks_movement):
		velocity = velocity.move_toward(Vector2.ZERO, deceleration * delta)
		return

	if is_moving:
		var effective_speed: float = maxf(move_speed + _equipment_move_speed_bonus, 60.0)
		var target_velocity: Vector2 = input_direction * effective_speed
		velocity = velocity.move_toward(target_velocity, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, deceleration * delta)


func _move_and_collide() -> void:
	move_and_slide()


# ==============================================================================
# 8. Facing Direction
# ==============================================================================
func set_facing_direction(direction: Vector2) -> void:
	if direction == Vector2.ZERO or is_dead or is_attacking or is_teleporting:
		return
	_update_facing_direction(direction)
	_update_animation()


func _update_facing_direction(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		return

	var abs_x: float = absf(direction.x)
	var abs_y: float = absf(direction.y)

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
# 9. Unified Invincibility, Health, Damage, Healing, Regeneration & Death
# ==============================================================================
func _update_timers(delta: float) -> void:
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(_attack_cooldown_timer - delta, 0.0)
	if _teleport_cooldown_timer > 0.0:
		_teleport_cooldown_timer = maxf(_teleport_cooldown_timer - delta, 0.0)
	if _flash_timer > 0.0:
		_flash_timer = maxf(_flash_timer - delta, 0.0)
	if _hurt_timer > 0.0:
		_hurt_timer = maxf(_hurt_timer - delta, 0.0)
		if _hurt_timer <= 0.0 and is_hurt:
			is_hurt = false
			if not is_dead and not is_attacking and not is_teleporting:
				state = PlayerState.MOVING if is_moving else PlayerState.IDLE

	# Decrement each independent invincibility source without conflicts.
	if not _invincibility_sources.is_empty():
		var expired: Array[StringName] = []
		for src in _invincibility_sources.keys():
			var rem: float = float(_invincibility_sources[src]) - delta
			if rem <= 0.0:
				expired.append(src)
			else:
				_invincibility_sources[src] = rem
		for src in expired:
			_invincibility_sources.erase(src)


func _update_sprite_feedback(delta: float) -> void:
	if animated_sprite == null:
		return

	if is_dead:
		animated_sprite.modulate = Color.WHITE
		return

	if _flash_timer > 0.0:
		animated_sprite.modulate = _flash_color
		return

	# Subtle flicker indicates active damage-recovery invincibility without altering materials.
	if has_invincibility_source(&"damage") and not is_teleporting:
		_invincibility_blink_elapsed += delta
		var alpha_val: float = 0.48 if int(_invincibility_blink_elapsed * 16.0) % 2 == 0 else 1.0
		animated_sprite.modulate = Color(1.0, 1.0, 1.0, alpha_val)
	else:
		_invincibility_blink_elapsed = 0.0
		animated_sprite.modulate = Color.WHITE


## Grants or extends a named invincibility source (e.g. &"teleport", &"damage").
func grant_invincibility(source: StringName, duration: float) -> void:
	if duration <= 0.0:
		return
	var existing: float = float(_invincibility_sources.get(source, 0.0))
	_invincibility_sources[source] = maxf(existing, duration)


func clear_invincibility() -> void:
	_invincibility_sources.clear()
	_invincibility_blink_elapsed = 0.0
	if animated_sprite != null:
		animated_sprite.modulate = Color.WHITE


func is_invincible() -> bool:
	return not _invincibility_sources.is_empty()


func has_invincibility_source(source: StringName) -> bool:
	return _invincibility_sources.has(source) and float(_invincibility_sources[source]) > 0.0


func get_invincibility_remaining(source: StringName = &"") -> float:
	if source != &"":
		return float(_invincibility_sources.get(source, 0.0))
	var max_rem: float = 0.0
	for rem in _invincibility_sources.values():
		max_rem = maxf(max_rem, float(rem))
	return max_rem


func get_teleport_cooldown_remaining() -> float:
	return _teleport_cooldown_timer


## Applies validated damage to the player. Respects DEAD state and unified invincibility.
## Returns true if damage was applied, false if ignored.
func take_damage(amount: int, source: Node = null) -> bool:
	if amount <= 0 or is_dead:
		return false

	if is_invincible():
		damage_ignored_invincible.emit(amount, source)
		return false

	# Apply active artifact barrier damage reduction cleanly.
	var final_damage: int = amount
	var barrier_dr: float = artifact_controller.get_active_damage_reduction() if artifact_controller != null else 0.0
	if barrier_dr > 0.0:
		final_damage = maxi(int(roundf(float(final_damage) * (1.0 - barrier_dr))), 1)

	current_hp = maxi(current_hp - final_damage, 0)
	damaged.emit(final_damage, current_hp, source)

	_spawn_vfx_scene(hit_impact_scene, global_position + Vector2(0.0, -20.0))

	if current_hp <= 0:
		_trigger_death()
		return true

	# Activate damage-recovery invincibility & non-permanent red hit flash + hurt reaction.
	grant_invincibility(&"damage", damage_invincibility_duration)
	_trigger_sprite_flash(Color(1.85, 0.38, 0.38, 1.0), hurt_flash_duration)

	if not is_attacking and not is_teleporting:
		is_hurt = true
		_hurt_timer = hurt_animation_duration
		state = PlayerState.HURT
		_play_animation_safe(&"hurt", true)

	return true


## Restores HP up to max_hp. Dead players cannot be healed. Returns actual HP restored.
func heal(amount: int) -> int:
	if amount <= 0 or is_dead:
		return 0

	var prev_hp: int = current_hp
	current_hp = mini(current_hp + amount, max_hp)
	var restored: int = current_hp - prev_hp

	if restored > 0:
		healed.emit(restored, current_hp)
		_spawn_vfx_scene(heal_effect_scene, global_position)
		_trigger_sprite_flash(Color(0.65, 1.45, 0.85, 1.0), 0.16)

	return restored


## Dynamically updates maximum HP and notifies connected UI listeners.
func set_max_hp(new_max_hp: int, restore_ratio: bool = false) -> void:
	var target_max: int = maxi(new_max_hp, 1)
	if restore_ratio and max_hp > 0:
		var ratio: float = float(current_hp) / float(max_hp)
		max_hp = target_max
		current_hp = clampi(int(roundf(ratio * float(max_hp))), 0, max_hp)
	else:
		max_hp = target_max
		current_hp = mini(current_hp, max_hp)
	health_changed.emit(current_hp, max_hp)


func _process_hp_regeneration(delta: float) -> void:
	if is_dead:
		return
	var total_regen: float = (hp_regeneration_per_second if hp_regeneration_enabled else 0.0) + _equipment_hp_regen
	if total_regen <= 0.0:
		return
	if current_hp >= max_hp:
		_regen_accumulator = 0.0
		return

	_regen_accumulator += total_regen * delta
	if _regen_accumulator >= 1.0:
		var whole: int = int(floorf(_regen_accumulator))
		_regen_accumulator -= float(whole)
		current_hp = mini(current_hp + whole, max_hp)


func _trigger_sprite_flash(color: Color, duration: float) -> void:
	_flash_color = color
	_flash_timer = maxf(duration, 0.01)
	if animated_sprite != null:
		animated_sprite.modulate = _flash_color


func _trigger_death() -> void:
	if is_dead:
		return

	is_dead = true
	is_hurt = false
	_hurt_timer = 0.0
	_flash_timer = 0.0
	_regen_accumulator = 0.0
	clear_invincibility()

	# Safely halt active combat, artifact, combo, and teleport states.
	is_attacking = false
	_set_hitbox_enabled(false)
	_hit_targets.clear()
	if artifact_controller != null:
		artifact_controller.cancel_active_effects()
	if combination_controller != null:
		combination_controller.cancel_active_effects()
	if spiritual_energy != null:
		spiritual_energy.regen_paused = true

	if is_teleporting:
		is_teleporting = false
	if animated_sprite != null:
		animated_sprite.visible = true
		animated_sprite.modulate = Color.WHITE

	velocity = Vector2.ZERO
	state = PlayerState.DEAD
	_play_animation_safe(&"death", true)
	died.emit()


## Reusable future respawn interface (not invoked automatically on death).
func respawn(spawn_position: Vector2 = global_position) -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	is_dead = false
	is_hurt = false
	is_attacking = false
	is_teleporting = false
	_hurt_timer = 0.0
	_flash_timer = 0.0
	_regen_accumulator = 0.0
	_attack_cooldown_timer = 0.0
	_teleport_cooldown_timer = 0.0
	clear_invincibility()
	_set_hitbox_enabled(false)
	_hit_targets.clear()

	if animated_sprite != null:
		animated_sprite.visible = true
		animated_sprite.modulate = Color.WHITE

	current_hp = max_hp
	if spiritual_energy != null:
		spiritual_energy.regen_paused = false
		spiritual_energy.reset_full()
	facing_direction = Vector2.DOWN
	state = PlayerState.IDLE
	play_idle_animation()
	if camera != null:
		camera.reset_smoothing()
	health_changed.emit(current_hp, max_hp)


# ==============================================================================
# 10. Spatial Teleportation (Thuan Di - Space Rift)
# ==============================================================================
func _try_start_teleport() -> bool:
	var raw_dir: Vector2 = input_direction if input_direction != Vector2.ZERO else facing_direction
	if raw_dir == Vector2.ZERO:
		raw_dir = Vector2.DOWN
	var locked_dir: Vector2 = raw_dir.normalized()

	var validation: Dictionary = _find_safe_teleport_destination(locked_dir)
	if not bool(validation.get("valid", false)):
		teleport_cancelled.emit(&"blocked")
		return false

	var dest: Vector2 = validation["position"]

	if is_attacking:
		is_attacking = false
		_set_hitbox_enabled(false)
		_hit_targets.clear()
	if is_hurt:
		is_hurt = false
		_hurt_timer = 0.0

	is_teleporting = true
	state = PlayerState.TELEPORTING
	_teleport_direction = locked_dir
	_teleport_destination = dest
	_teleport_elapsed = 0.0
	_teleport_relocated = false
	_teleport_cooldown_timer = teleport_cooldown
	grant_invincibility(&"teleport", teleport_invincibility_duration)
	velocity = Vector2.ZERO

	_update_facing_direction(locked_dir)

	var origin_pos: Vector2 = global_position
	_spawn_space_rift(origin_pos)
	_spawn_vfx_scene(spatial_dissolve_scene, origin_pos)
	_play_sfx(sfx_gather)
	_play_sfx(sfx_tear)
	_play_sfx(sfx_vanish)

	if animated_sprite != null:
		animated_sprite.visible = false

	teleport_started.emit(origin_pos, _teleport_destination, _teleport_direction)
	return true


func _process_teleport_sequence(delta: float) -> void:
	_teleport_elapsed += delta
	velocity = Vector2.ZERO

	var relocate_time: float = teleport_activation_duration * 0.5
	if not _teleport_relocated and _teleport_elapsed >= relocate_time:
		_teleport_relocated = true
		if _is_position_free(_teleport_destination):
			global_position = _teleport_destination
		velocity = Vector2.ZERO
		_spawn_space_rift(global_position)
		_spawn_vfx_scene(spatial_reappear_scene, global_position)
		_play_sfx(sfx_reappear)

	if _teleport_elapsed >= teleport_activation_duration:
		_complete_teleport()


func _complete_teleport() -> void:
	if not _teleport_relocated:
		_teleport_relocated = true
		if _is_position_free(_teleport_destination):
			global_position = _teleport_destination
		_spawn_space_rift(global_position)
		_spawn_vfx_scene(spatial_reappear_scene, global_position)
		_play_sfx(sfx_reappear)

	is_teleporting = false
	velocity = Vector2.ZERO

	if animated_sprite != null:
		animated_sprite.visible = true

	if is_dead:
		return

	input_direction = _read_movement_input()
	is_moving = input_direction != Vector2.ZERO
	if is_moving:
		_update_facing_direction(input_direction)
		state = PlayerState.MOVING
		play_walk_animation()
	else:
		state = PlayerState.IDLE
		play_idle_animation()

	teleport_completed.emit(global_position)


func _find_safe_teleport_destination(direction: Vector2) -> Dictionary:
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if space_state == null or body_collision == null or body_collision.shape == null:
		return {"valid": false, "position": global_position}

	var start_shape_pos: Vector2 = global_position + body_collision.position
	var full_motion: Vector2 = direction * teleport_distance

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body_collision.shape
	query.transform = Transform2D(0.0, start_shape_pos)
	query.motion = full_motion
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.margin = 0.08

	var cast_result: PackedFloat32Array = space_state.cast_motion(query)
	if cast_result.size() < 2:
		return {"valid": false, "position": global_position}

	var safe_fraction: float = clampf(cast_result[0], 0.0, 1.0)
	var reachable_dist: float = teleport_distance * safe_fraction
	if safe_fraction < 1.0:
		reachable_dist = maxf(reachable_dist - OBSTACLE_BACKOFF_MARGIN, 0.0)

	if reachable_dist < MIN_TELEPORT_DISTANCE:
		return {"valid": false, "position": global_position}

	var candidate_dist: float = reachable_dist
	while candidate_dist >= MIN_TELEPORT_DISTANCE:
		var candidate_pos: Vector2 = global_position + direction * candidate_dist
		if _is_inside_world_bounds(candidate_pos) and _is_position_free(candidate_pos):
			return {"valid": true, "position": candidate_pos}
		candidate_dist -= 4.0

	return {"valid": false, "position": global_position}


func _is_position_free(world_pos: Vector2) -> bool:
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if space_state == null or body_collision == null or body_collision.shape == null:
		return false

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body_collision.shape
	query.transform = Transform2D(0.0, world_pos + body_collision.position)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.margin = 0.04

	return space_state.intersect_shape(query, 1).is_empty()


func _is_inside_world_bounds(world_pos: Vector2) -> bool:
	if not _has_world_bounds:
		return true
	var pad_x: float = 8.0
	var pad_y: float = 8.0
	return (
		world_pos.x >= float(_world_bounds.position.x) + pad_x
		and world_pos.x <= float(_world_bounds.end.x) - pad_x
		and world_pos.y >= float(_world_bounds.position.y) + pad_y
		and world_pos.y <= float(_world_bounds.end.y) - pad_y
	)


func _spawn_space_rift(world_pos: Vector2) -> void:
	if space_rift_scene == null:
		return
	var rift := space_rift_scene.instantiate() as Node2D
	if rift == null:
		return
	rift.global_position = world_pos
	if rift.has_method(&"setup"):
		rift.call(&"setup", rift_lifetime)
	if rift.has_signal(&"collapse_started"):
		rift.connect(&"collapse_started", _on_rift_collapse_started)

	var parent_node: Node = get_parent()
	if parent_node != null:
		parent_node.add_child(rift)
	else:
		add_child(rift)


func _spawn_vfx_scene(scene: PackedScene, world_pos: Vector2) -> void:
	if scene == null:
		return
	var fx := scene.instantiate() as Node2D
	if fx == null:
		return
	fx.global_position = world_pos
	var parent_node: Node = get_parent()
	if parent_node != null:
		parent_node.add_child(fx)
	else:
		add_child(fx)


func _on_rift_collapse_started() -> void:
	_play_sfx(sfx_collapse)


func _play_sfx(player_node: AudioStreamPlayer) -> void:
	if player_node != null and player_node.stream != null:
		player_node.play()


# ==============================================================================
# 11. Attack Execution, Hitbox & Damage Detection
# ==============================================================================
func _start_attack() -> void:
	is_hurt = false
	_hurt_timer = 0.0
	is_attacking = true
	state = PlayerState.ATTACKING
	_attack_direction = facing_direction
	_attack_elapsed = 0.0
	_hitbox_active = false
	_slash_spawned = false
	_hit_targets.clear()

	if weapon_controller != null and weapon_controller.get_active_weapon() != null:
		_attack_cooldown_timer = weapon_controller.get_effective_cooldown(attack_cooldown)
		_current_attack_active_delay = weapon_controller.get_effective_active_delay(attack_active_delay)
		_current_attack_active_duration = weapon_controller.get_effective_active_duration(attack_active_duration)
		_current_attack_locks_movement = weapon_controller.locks_movement_during_attack()
		var dir_name: String = "down"
		if _attack_direction == Vector2.UP:
			dir_name = "up"
		elif _attack_direction == Vector2.LEFT:
			dir_name = "left"
		elif _attack_direction == Vector2.RIGHT:
			dir_name = "right"
		_current_attack_damage = weapon_controller.execute_basic_attack(_attack_direction, dir_name)
		_slash_spawned = true
	else:
		_attack_cooldown_timer = attack_cooldown
		_current_attack_active_delay = attack_active_delay
		_current_attack_active_duration = attack_active_duration
		_current_attack_locks_movement = lock_movement_during_attack
		_current_attack_damage = attack_damage

	_configure_attack_hitbox(_attack_direction)
	_set_hitbox_enabled(false)
	play_attack_animation(_attack_direction)
	attack_started.emit(_attack_direction)


func _process_active_attack(delta: float) -> void:
	_attack_elapsed += delta
	var active_end: float = _current_attack_active_delay + _current_attack_active_duration

	if not _slash_spawned and _attack_elapsed >= _current_attack_active_delay:
		_slash_spawned = true
		_spawn_sword_slash_effect(_attack_direction)

	var should_be_active: bool = _attack_elapsed >= _current_attack_active_delay and _attack_elapsed <= active_end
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

	var spawn_offset: Vector2 = direction * (attack_reach * 0.65) + Vector2(0.0, -16.0)
	effect.global_position = global_position + spawn_offset
	if effect.has_method(&"setup"):
		effect.call(&"setup", direction)

	var parent_node: Node = get_parent()
	if parent_node != null:
		parent_node.add_child(effect)
	else:
		add_child(effect)


func _configure_attack_hitbox(direction: Vector2) -> void:
	if attack_area == null or attack_collision == null:
		return

	var eff_reach: float = attack_reach
	var eff_w: float = attack_hitbox_width
	var eff_d: float = attack_hitbox_depth
	if weapon_controller != null and weapon_controller.get_active_weapon() != null:
		var hp_dict: Dictionary = weapon_controller.get_effective_hitbox_params()
		eff_reach = float(hp_dict.get("reach", attack_reach))
		eff_w = float(hp_dict.get("width", attack_hitbox_width))
		eff_d = float(hp_dict.get("depth", attack_hitbox_depth))

	var reach_offset: Vector2 = direction * (eff_reach * 0.65) + Vector2(0.0, -14.0)
	attack_area.position = reach_offset

	var rect := attack_collision.shape as RectangleShape2D
	if rect == null:
		rect = RectangleShape2D.new()
		attack_collision.shape = rect

	if absf(direction.y) > absf(direction.x):
		rect.size = Vector2(eff_w, eff_d)
	else:
		rect.size = Vector2(eff_d, eff_w)


func _set_hitbox_enabled(enabled: bool) -> void:
	_hitbox_active = enabled
	if attack_collision != null:
		attack_collision.disabled = not enabled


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
	target.call(&"take_damage", _current_attack_damage, self)
	attack_hit_target.emit(target, _current_attack_damage)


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
# 12. Animation Selection & Completion
# ==============================================================================
func _update_animation() -> void:
	if is_dead or is_teleporting or is_attacking or is_hurt:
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


func _on_animation_finished() -> void:
	if is_dead:
		return

	if is_attacking:
		_finish_attack()
		return

	if is_hurt:
		is_hurt = false
		_hurt_timer = 0.0
		if not is_teleporting:
			state = PlayerState.MOVING if is_moving else PlayerState.IDLE
			_update_animation()


func _finish_attack() -> void:
	is_attacking = false
	_set_hitbox_enabled(false)
	_hit_targets.clear()
	attack_finished.emit()

	if is_dead or is_teleporting:
		return

	input_direction = _read_movement_input()
	is_moving = input_direction != Vector2.ZERO
	if is_moving:
		_update_facing_direction(input_direction)
		state = PlayerState.MOVING
		play_walk_animation()
	else:
		state = PlayerState.IDLE
		play_idle_animation()
