extends Node2D
## Reusable one-shot pixel-art VFX controller with optional CPUParticles2D burst.
## Plays the configured animation once and frees itself cleanly on completion.

@export var animation_name: StringName = &"play"
@export_range(0.2, 2.0, 0.05) var max_lifetime: float = 0.65

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var particles: CPUParticles2D = get_node_or_null("Particles") as CPUParticles2D

var _anim_done: bool = false
var _elapsed: float = 0.0


func _ready() -> void:
	if animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(animation_name):
		animated_sprite.animation_finished.connect(_on_animation_finished)
		animated_sprite.play(animation_name)
	else:
		_anim_done = true

	if particles != null:
		particles.one_shot = true
		particles.emitting = true


func _process(delta: float) -> void:
	_elapsed += delta
	if _anim_done and (_elapsed >= max_lifetime or particles == null or not particles.emitting):
		queue_free()


func _on_animation_finished() -> void:
	_anim_done = true
	if animated_sprite != null:
		animated_sprite.visible = false
