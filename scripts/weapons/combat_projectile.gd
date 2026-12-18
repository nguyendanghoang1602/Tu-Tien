class_name CombatProjectile
extends Area2D
## Reusable pixel-art combat projectile, boomerang, homing blade, orbiter, and AoE formation actor.
## Targets Layer 4 Hurtboxes (collision_mask = 8) with per-target hit deduplication and auto-cleanup.

enum Behavior {
	LINEAR,
	PIERCING,
	RETURNING,
	HOMING,
	ORBITING,
	AOE_FIELD,
}

const PROJECTILES_SHEET: Texture2D = preload("res://assets/effects/combat/weapon_projectiles_sheet.png")
const FORMATIONS_SHEET: Texture2D = preload("res://assets/effects/combat/formation_circles_sheet.png")

var behavior: Behavior = Behavior.LINEAR
var owner_node: Node2D = null
var direction: Vector2 = Vector2.DOWN
var speed: float = 300.0
var max_distance: float = 240.0
var lifetime: float = 1.2
var damage: int = 25
var element: ElementData.ElementType = ElementData.ElementType.SPIRIT
var sprite_index: int = 0
var tint_color: Color = Color.WHITE
var hit_radius: float = 18.0
var spin_speed: float = 0.0
var orbit_radius: float = 64.0
var orbit_angle: float = 0.0
var orbit_angular_speed: float = 5.0
var pulse_interval: float = 0.45
var expand_scale_from: float = 0.65
var expand_scale_to: float = 1.65
var cancel_on_owner_death: bool = false

var _elapsed: float = 0.0
var _traveled: float = 0.0
var _returning_phase: bool = false
var _pulse_timer: float = 0.0
var _hit_targets: Dictionary = {}

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)
	_configure_visuals()


func _configure_visuals() -> void:
	var shape := CircleShape2D.new()
	shape.radius = hit_radius
	collision_shape.shape = shape

	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate = tint_color

	if behavior == Behavior.AOE_FIELD:
		sprite.texture = FORMATIONS_SHEET
		sprite.hframes = 4
		sprite.vframes = 1
		sprite.frame = clampi(sprite_index, 0, 3)
		scale = Vector2.ONE * expand_scale_from
		z_index = 1
	else:
		sprite.texture = PROJECTILES_SHEET
		sprite.hframes = 8
		sprite.vframes = 1
		sprite.frame = clampi(sprite_index, 0, 7)
		if spin_speed == 0.0 and direction.length_squared() > 0.001:
			sprite.rotation = direction.angle()
		z_index = 3


func _physics_process(delta: float) -> void:
	if cancel_on_owner_death and owner_node != null and is_instance_valid(owner_node):
		if bool(owner_node.get("is_dead")):
			queue_free()
			return

	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()
		return

	if spin_speed != 0.0:
		sprite.rotation += spin_speed * delta

	match behavior:
		Behavior.LINEAR, Behavior.PIERCING:
			var step: float = speed * delta
			global_position += direction * step
			_traveled += step
			if _traveled >= max_distance:
				queue_free()

		Behavior.RETURNING:
			var step: float = speed * delta
			if not _returning_phase:
				global_position += direction * step
				_traveled += step
				if _traveled >= max_distance:
					_returning_phase = true
					_hit_targets.clear() # Can strike targets again on return trip!
			else:
				if owner_node == null or not is_instance_valid(owner_node):
					queue_free()
					return
				var to_owner: Vector2 = owner_node.global_position + Vector2(0.0, -14.0) - global_position
				if to_owner.length() <= 18.0:
					queue_free()
					return
				direction = to_owner.normalized()
				global_position += direction * step * 1.15

		Behavior.HOMING:
			var target: Node2D = _find_nearest_damageable()
			if target != null:
				var desired: Vector2 = (target.global_position - global_position).normalized()
				direction = direction.lerp(desired, clampf(8.0 * delta, 0.0, 1.0)).normalized()
			global_position += direction * speed * delta
			sprite.rotation = direction.angle()

		Behavior.ORBITING:
			if owner_node == null or not is_instance_valid(owner_node):
				queue_free()
				return
			orbit_angle += orbit_angular_speed * delta
			global_position = owner_node.global_position + Vector2(0.0, -12.0) + Vector2(cos(orbit_angle), sin(orbit_angle)) * orbit_radius
			_pulse_timer += delta
			if _pulse_timer >= pulse_interval:
				_pulse_timer = 0.0
				_hit_targets.clear()
				_damage_overlapping_areas()

		Behavior.AOE_FIELD:
			var t: float = clampf(_elapsed / maxf(lifetime, 0.05), 0.0, 1.0)
			var cur_scale: float = lerpf(expand_scale_from, expand_scale_to, ease(t, 0.45))
			scale = Vector2.ONE * cur_scale
			sprite.modulate.a = clampf((1.0 - t * 0.65) * tint_color.a, 0.0, 1.0)
			_pulse_timer += delta
			if _pulse_timer >= pulse_interval:
				_pulse_timer = 0.0
				_hit_targets.clear()
				_damage_overlapping_areas()


func _find_nearest_damageable() -> Node2D:
	var best: Node2D = null
	var best_d2: float = 360.0 * 360.0
	for n in get_tree().get_nodes_in_group(&"damageable"):
		if n is Node2D and n != owner_node and is_instance_valid(n):
			var d2: float = global_position.distance_squared_to((n as Node2D).global_position)
			if d2 < best_d2:
				best_d2 = d2
				best = n as Node2D
	return best


func _damage_overlapping_areas() -> void:
	for a in get_overlapping_areas():
		_apply_hit_to_area(a)


func _on_area_entered(area: Area2D) -> void:
	_apply_hit_to_area(area)


func _apply_hit_to_area(area: Area2D) -> void:
	if area == null or area.get_parent() == owner_node:
		return
	var target: Node = area.get_meta(&"damage_target", area.get_parent())
	if target == null or target == owner_node:
		return
	var tid: int = target.get_instance_id()
	if _hit_targets.has(tid):
		return
	if target.has_method(&"take_damage"):
		_hit_targets[tid] = true
		target.call(&"take_damage", damage, owner_node if owner_node != null else self)
		if behavior == Behavior.LINEAR or behavior == Behavior.HOMING:
			queue_free()
