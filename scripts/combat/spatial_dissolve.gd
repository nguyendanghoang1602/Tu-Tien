extends Node2D
## One-shot player disappearance dissolve effect with layered pixel particles.
## Frees itself automatically once both the sprite animation and particles finish.

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var particles: CPUParticles2D = $DissolveParticles

var _anim_done: bool = false
var _elapsed: float = 0.0
var _max_lifetime: float = 0.55


func _ready() -> void:
	if animated_sprite != null:
		animated_sprite.animation_finished.connect(_on_animation_finished)
		animated_sprite.play(&"dissolve")
	else:
		_anim_done = true

	if particles != null:
		particles.one_shot = true
		particles.emitting = true


func _process(delta: float) -> void:
	_elapsed += delta
	if _anim_done and (_elapsed >= _max_lifetime or particles == null or not particles.emitting):
		queue_free()


func _on_animation_finished() -> void:
	_anim_done = true
	if animated_sprite != null:
		animated_sprite.visible = false
