extends Node2D
## Reusable dimensional Space Rift visual effect (8-frame jagged tear in reality).
## Plays once over the configured lifetime (default 0.45s) and removes itself automatically.

signal collapse_started()

@export_range(0.15, 2.0, 0.05, "suffix:s") var rift_lifetime: float = 0.45

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var _collapse_emitted: bool = false


func _ready() -> void:
	if animated_sprite == null or animated_sprite.sprite_frames == null:
		queue_free()
		return

	animated_sprite.animation_finished.connect(_on_animation_finished)
	animated_sprite.frame_changed.connect(_on_frame_changed)
	_start_rift()


## Configures rift lifetime before or right after entering the scene tree.
func setup(lifetime: float) -> void:
	if lifetime > 0.05:
		rift_lifetime = lifetime
	if is_node_ready():
		_start_rift()


func _start_rift() -> void:
	var anim_name := &"rift"
	if not animated_sprite.sprite_frames.has_animation(anim_name):
		queue_free()
		return

	var frame_count: int = animated_sprite.sprite_frames.get_frame_count(anim_name)
	var base_fps: float = animated_sprite.sprite_frames.get_animation_speed(anim_name)
	if frame_count > 0 and base_fps > 0.0:
		var target_fps: float = float(frame_count) / maxf(rift_lifetime, 0.1)
		animated_sprite.speed_scale = target_fps / base_fps

	animated_sprite.play(anim_name)


func _on_frame_changed() -> void:
	if not _collapse_emitted and animated_sprite.frame >= 6:
		_collapse_emitted = true
		collapse_started.emit()


func _on_animation_finished() -> void:
	queue_free()
