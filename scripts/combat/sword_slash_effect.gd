extends Node2D
## One-shot directional Sword Slash and Sword Qi visual effect.
## Plays once in the given cardinal direction and frees itself automatically on completion.

const SLASH_ANIMATIONS: Dictionary = {
	Vector2.DOWN: &"slash_down",
	Vector2.UP: &"slash_up",
	Vector2.LEFT: &"slash_left",
	Vector2.RIGHT: &"slash_right",
}

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var _slash_direction: Vector2 = Vector2.DOWN


func _ready() -> void:
	if animated_sprite == null:
		queue_free()
		return

	animated_sprite.animation_finished.connect(_on_animation_finished)
	_play_slash()


## Configures the cardinal slash direction before or right after entering the scene tree.
func setup(direction: Vector2) -> void:
	if direction != Vector2.ZERO:
		if absf(direction.x) >= absf(direction.y):
			_slash_direction = Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
		else:
			_slash_direction = Vector2.DOWN if direction.y > 0.0 else Vector2.UP

	if is_node_ready():
		_play_slash()


func _play_slash() -> void:
	var anim_name: StringName = SLASH_ANIMATIONS.get(_slash_direction, &"slash_down")
	if animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(anim_name):
		animated_sprite.play(anim_name)
	else:
		queue_free()


func _on_animation_finished() -> void:
	queue_free()
