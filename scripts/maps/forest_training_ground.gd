extends Node2D
## Map initializer for Thanh Van Mountain - Outer Courtyard.
## Computes exact world pixel bounds from GroundLayer for Camera2D and binds the Player HP UI.

@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var player: CharacterBody2D = $SolidProps/Player
@onready var player_health_bar: CanvasLayer = get_node_or_null("PlayerHealthBar") as CanvasLayer
@onready var equipment_panel: CanvasLayer = get_node_or_null("EquipmentPanel") as CanvasLayer


func _ready() -> void:
	_apply_camera_bounds()
	_bind_player_ui()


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


func _bind_player_ui() -> void:
	if player_health_bar != null and player != null and player_health_bar.has_method(&"bind_player"):
		player_health_bar.call(&"bind_player", player)
	if equipment_panel != null and player != null and equipment_panel.has_method(&"bind_player"):
		equipment_panel.call(&"bind_player", player)
