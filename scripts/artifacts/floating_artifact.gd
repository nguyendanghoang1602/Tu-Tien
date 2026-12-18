class_name FloatingArtifact
extends Node2D
## Lightweight pixel-art visual representation of an equipped Cultivation Artifact
## floating/orbiting smoothly around the cultivator with activation pulse animation.

var artifact_instance: ArtifactInstance = null
var orbit_angle: float = 0.0
var orbit_radius: float = 30.0
var orbit_speed: float = 2.0
var _frame_timer: float = 0.0
var _activate_flash: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func setup(inst: ArtifactInstance, start_angle: float) -> void:
	artifact_instance = inst
	orbit_angle = start_angle
	if inst != null and inst.data != null:
		orbit_radius = inst.data.orbit_radius
		orbit_speed = inst.data.orbit_speed
		if sprite != null:
			_apply_visuals()


func _ready() -> void:
	_apply_visuals()


func _apply_visuals() -> void:
	if sprite == null or artifact_instance == null or artifact_instance.data == null:
		return
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if artifact_instance.data.spritesheet_texture != null:
		sprite.texture = artifact_instance.data.spritesheet_texture
		sprite.hframes = 5
		sprite.vframes = 1
		sprite.frame = 0
	elif artifact_instance.data.icon_texture != null:
		sprite.texture = artifact_instance.data.icon_texture
		sprite.hframes = 1
		sprite.vframes = 1
	sprite.scale = Vector2(0.72, 0.72)


func trigger_activation_pulse() -> void:
	_activate_flash = 0.55
	if sprite != null and sprite.hframes >= 5:
		sprite.frame = 3


func _process(delta: float) -> void:
	orbit_angle += orbit_speed * delta
	var bob: float = sin(orbit_angle * 2.1) * 3.0
	position = Vector2(cos(orbit_angle) * orbit_radius, -18.0 + sin(orbit_angle) * (orbit_radius * 0.45) + bob)
	z_index = 2 if sin(orbit_angle) > 0.0 else -1

	if sprite == null:
		return
	if _activate_flash > 0.0:
		_activate_flash = maxf(_activate_flash - delta, 0.0)
		var pulse: float = 0.72 + (_activate_flash / 0.55) * 0.42
		sprite.scale = Vector2(pulse, pulse)
		sprite.modulate = Color(1.4, 1.4, 1.4, 1.0)
	else:
		sprite.scale = Vector2(0.72, 0.72)
		sprite.modulate = Color.WHITE
		if sprite.hframes >= 5:
			_frame_timer += delta
			if _frame_timer >= 0.24:
				_frame_timer = 0.0
				sprite.frame = (sprite.frame + 1) % 3
