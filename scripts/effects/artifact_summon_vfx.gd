class_name ArtifactSummonVfx
extends Node2D
## Temporary visual-only artifact manifestation (zero collision, auto-cleans after lifetime).
## Displays seals, mirror barriers, hovering pagodas, gourds, talismans, bells, or dharma wheels
## strictly during active artifact activation — never permanent orbiting objects.

var artifact_instance: ArtifactInstance = null
var follow_target: Node2D = null
var follow_offset: Vector2 = Vector2.ZERO
var lifetime: float = 2.0
var rotate_speed: float = 0.0
var bob_amplitude: float = 4.0
var base_scale: float = 1.15
var aura_tint: Color = Color.WHITE

var _elapsed: float = 0.0
var _anchor_pos: Vector2 = Vector2.ZERO

@onready var halo_sprite: Sprite2D = $HaloSprite
@onready var artifact_sprite: Sprite2D = $ArtifactSprite


func setup(
	p_artifact: ArtifactInstance,
	p_lifetime: float,
	p_follow_target: Node2D = null,
	p_follow_offset: Vector2 = Vector2.ZERO,
	p_rotate_speed: float = 0.0,
	p_scale: float = 1.15
) -> void:
	artifact_instance = p_artifact
	lifetime = maxf(p_lifetime, 0.2)
	follow_target = p_follow_target
	follow_offset = p_follow_offset
	rotate_speed = p_rotate_speed
	base_scale = p_scale
	_anchor_pos = global_position
	if p_artifact != null and p_artifact.data != null:
		aura_tint = p_artifact.data.aura_color
	_apply_textures()


func _ready() -> void:
	_anchor_pos = global_position
	_apply_textures()


func _apply_textures() -> void:
	if artifact_sprite == null or artifact_instance == null or artifact_instance.data == null:
		return
	artifact_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if artifact_instance.data.spritesheet_texture != null:
		artifact_sprite.texture = artifact_instance.data.spritesheet_texture
		artifact_sprite.hframes = 5
		artifact_sprite.vframes = 1
		artifact_sprite.frame = 3
	elif artifact_instance.data.icon_texture != null:
		artifact_sprite.texture = artifact_instance.data.icon_texture
		artifact_sprite.hframes = 1
		artifact_sprite.vframes = 1
	artifact_sprite.scale = Vector2.ONE * base_scale
	if halo_sprite != null:
		halo_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		halo_sprite.modulate = Color(aura_tint.r, aura_tint.g, aura_tint.b, 0.65)
		halo_sprite.scale = Vector2.ONE * (base_scale * 0.95)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= lifetime:
		queue_free()
		return

	if follow_target != null:
		if not is_instance_valid(follow_target) or bool(follow_target.get("is_dead")):
			queue_free()
			return
		global_position = follow_target.global_position + follow_offset
	else:
		global_position = _anchor_pos + Vector2(0.0, sin(_elapsed * 4.5) * bob_amplitude)

	if artifact_sprite != null:
		if rotate_speed != 0.0:
			artifact_sprite.rotation += rotate_speed * delta
		var t: float = _elapsed / lifetime
		var alpha: float = 1.0 if t < 0.72 else clampf(1.0 - (t - 0.72) / 0.28, 0.0, 1.0)
		var punch: float = 1.0 + sin(minf(_elapsed * 8.0, PI)) * 0.18
		artifact_sprite.scale = Vector2.ONE * (base_scale * punch)
		artifact_sprite.modulate.a = alpha
		if artifact_sprite.hframes >= 5:
			artifact_sprite.frame = 3 if int(_elapsed * 8.0) % 2 == 0 else 4

	if halo_sprite != null:
		var t2: float = _elapsed / lifetime
		halo_sprite.rotation -= 1.8 * delta
		halo_sprite.modulate.a = 0.65 * (1.0 - t2)
