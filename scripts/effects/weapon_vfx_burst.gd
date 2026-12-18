class_name WeaponVfxBurst
extends Node2D
## Visual-only directional combat VFX burst using weapon_arcs_sheet.png (8 categories x 4 frames).
## Has ZERO Area2D/collision so it never deals duplicate damage.

const ARCS_SHEET: Texture2D = preload("res://assets/effects/combat/weapon_arcs_sheet.png")

var category_row: int = 0
var direction: Vector2 = Vector2.RIGHT
var base_scale: float = 1.25
var tint_color: Color = Color.WHITE
var fps: float = 18.0
var is_radial: bool = false

var _elapsed: float = 0.0
var _frame_idx: int = 0

@onready var main_sprite: Sprite2D = $MainSprite
@onready var echo_sprite: Sprite2D = $EchoSprite


func setup(
	p_category: int,
	p_direction: Vector2,
	p_scale: float = 1.25,
	p_tint: Color = Color.WHITE,
	p_radial: bool = false
) -> void:
	category_row = clampi(p_category, 0, 7)
	direction = p_direction.normalized() if p_direction.length_squared() > 0.001 else Vector2.RIGHT
	base_scale = p_scale
	tint_color = p_tint
	is_radial = p_radial
	_apply_frame()


func _ready() -> void:
	_apply_frame()


func _apply_frame() -> void:
	var f_coord: int = category_row * 4 + _frame_idx
	var ang: float = 0.0 if is_radial else direction.angle()
	if main_sprite != null:
		main_sprite.texture = ARCS_SHEET
		main_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		main_sprite.hframes = 4
		main_sprite.vframes = 8
		main_sprite.frame = f_coord
		main_sprite.rotation = ang
		main_sprite.scale = Vector2.ONE * base_scale
		main_sprite.modulate = Color(tint_color.r * 1.15, tint_color.g * 1.15, tint_color.b * 1.15, 0.96)
	if echo_sprite != null:
		echo_sprite.texture = ARCS_SHEET
		echo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		echo_sprite.hframes = 4
		echo_sprite.vframes = 8
		echo_sprite.frame = category_row * 4 + maxi(_frame_idx - 1, 0)
		echo_sprite.rotation = ang
		echo_sprite.scale = Vector2.ONE * (base_scale * 1.18)
		echo_sprite.modulate = Color(tint_color.r, tint_color.g, tint_color.b, 0.42)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	var target_frame: int = int(_elapsed * fps)
	if target_frame >= 4:
		queue_free()
		return
	if target_frame != _frame_idx:
		_frame_idx = target_frame
		_apply_frame()
	if main_sprite != null:
		var fade: float = 1.0 - (float(_elapsed) * fps / 4.2) * 0.45
		main_sprite.modulate.a = clampf(fade, 0.0, 1.0)
	if echo_sprite != null:
		echo_sprite.modulate.a = clampf(0.45 * (1.0 - float(_elapsed) * fps / 4.0), 0.0, 1.0)
