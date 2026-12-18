extends StaticBody2D
## Stationary wooden cultivation training dummy for basic combat testing.
## Implements the reusable `take_damage(amount, source)` contract for future enemies.

signal damaged(amount: int, current_hp: int, source: Node)
signal defeated()
signal restored()

@export_group("Training Dummy")
@export_range(1, 9999, 5) var max_health: int = 100
@export_range(0.05, 0.5, 0.01) var hit_flash_duration: float = 0.12
@export_range(0.5, 5.0, 0.1) var reset_delay: float = 1.5

@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: Area2D = $Hurtbox

var current_health: int = 100
var is_defeated: bool = false
var _hit_count: int = 0
var _base_sprite_position: Vector2 = Vector2.ZERO
var _flash_tween: Tween = null
var _overhead_fill: ColorRect = null


func _ready() -> void:
	current_health = max_health
	add_to_group(&"damageable")

	if sprite != null:
		_base_sprite_position = sprite.position

	if hurtbox != null:
		hurtbox.add_to_group(&"damageable")
		hurtbox.set_meta(&"damage_target", self)

	_create_overhead_health_bar()


func _create_overhead_health_bar() -> void:
	var border := ColorRect.new()
	border.name = "OverheadHpFrame"
	border.position = Vector2(-20.0, -56.0)
	border.size = Vector2(40.0, 7.0)
	border.color = Color(0.82, 0.65, 0.32, 0.95)
	border.z_index = 12
	add_child(border)

	var bg := ColorRect.new()
	bg.position = Vector2(1.0, 1.0)
	bg.size = Vector2(38.0, 5.0)
	bg.color = Color(0.10, 0.10, 0.14, 1.0)
	border.add_child(bg)

	_overhead_fill = ColorRect.new()
	_overhead_fill.position = Vector2(1.0, 1.0)
	_overhead_fill.size = Vector2(38.0, 5.0)
	_overhead_fill.color = Color(0.88, 0.22, 0.24, 1.0)
	border.add_child(_overhead_fill)


func _refresh_overhead_bar() -> void:
	if _overhead_fill != null:
		var ratio: float = clampf(float(current_health) / float(maxi(max_health, 1)), 0.0, 1.0)
		_overhead_fill.size.x = 38.0 * ratio


## Reusable damage-receiving contract. Validates amount and triggers visual feedback.
func take_damage(amount: int, source: Node = null) -> void:
	if amount <= 0 or is_defeated:
		return

	current_health = maxi(current_health - amount, 0)
	_hit_count += 1
	_refresh_overhead_bar()
	damaged.emit(amount, current_health, source)

	_play_hit_feedback(amount)

	if current_health <= 0:
		_enter_defeated_state()


func _play_hit_feedback(amount: int) -> void:
	_spawn_damage_popup("-%d" % amount, Color(1.0, 0.92, 0.48, 1.0))

	if sprite == null:
		return

	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()

	sprite.modulate = Color(2.0, 2.0, 2.0, 1.0)
	sprite.position = _base_sprite_position + Vector2(2.0 if _hit_count % 2 == 0 else -2.0, 0.0)

	_flash_tween = create_tween()
	_flash_tween.set_parallel(true)
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, hit_flash_duration)
	_flash_tween.tween_property(sprite, "position", _base_sprite_position, hit_flash_duration)


func _enter_defeated_state() -> void:
	is_defeated = true
	defeated.emit()

	_spawn_damage_popup("DEFEATED", Color(0.62, 0.92, 1.0, 1.0), Vector2(0.0, -56.0))

	if sprite != null:
		if _flash_tween != null and _flash_tween.is_running():
			_flash_tween.kill()
		sprite.position = _base_sprite_position
		sprite.modulate = Color(0.55, 0.55, 0.62, 0.85)
		sprite.rotation_degrees = 14.0

	var timer: SceneTreeTimer = get_tree().create_timer(reset_delay)
	timer.timeout.connect(_restore_dummy)


func _restore_dummy() -> void:
	current_health = max_health
	is_defeated = false
	_refresh_overhead_bar()

	if sprite != null:
		sprite.modulate = Color.WHITE
		sprite.rotation_degrees = 0.0
		sprite.position = _base_sprite_position

	restored.emit()


func _spawn_damage_popup(text: String, color: Color, start_offset: Vector2 = Vector2(0.0, -58.0)) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = start_offset + Vector2(-36.0 + randf_range(-6.0, 6.0), 0.0)
	label.custom_minimum_size = Vector2(72.0, 20.0)
	label.z_index = 20
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.10, 1.0))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", 15)
	add_child(label)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 26.0, 0.65)
	tween.tween_property(label, "modulate:a", 0.0, 0.65)
	tween.chain().tween_callback(label.queue_free)
