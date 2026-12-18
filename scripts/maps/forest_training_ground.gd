extends Node2D
## Map initializer for Thanh Van Mountain - Outer Courtyard.
## Computes exact world pixel bounds from GroundLayer and applies them to the Player Camera2D.

@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var player: CharacterBody2D = $SolidProps/Player


func _ready() -> void:
	_apply_camera_bounds()


## Calculates pixel boundaries directly from the TileMapLayer used rect and assigns them to the player camera.
func _apply_camera_bounds() -> void:
	if ground_layer == null or ground_layer.tile_set == null or player == null:
		return

	var used_cells: Rect2i = ground_layer.get_used_rect()
	var tile_size: Vector2i = ground_layer.tile_set.tile_size
	var world_rect := Rect2i(
		used_cells.position * tile_size,
		used_cells.size * tile_size
	)

	if player.has_method(&"configure_camera_limits"):
		player.call(&"configure_camera_limits", world_rect)
