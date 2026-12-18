class_name HudMiniMap
extends Control
## Compact live top-right pixel-art minimap showing Thanh Van Tong landmarks, Training Dummy, and Player.

const WORLD_RECT := Rect2(-320.0, -288.0, 1920.0, 1568.0)

var player_node: Node2D = null
var dummy_node: Node2D = null


func _map_point(world_pos: Vector2) -> Vector2:
	var nx: float = clampf((world_pos.x - WORLD_RECT.position.x) / WORLD_RECT.size.x, 0.0, 1.0)
	var ny: float = clampf((world_pos.y - WORLD_RECT.position.y) / WORLD_RECT.size.y, 0.0, 1.0)
	return Vector2(nx * size.x, ny * size.y)


func _draw() -> void:
	# Deep forest & mountain base backdrop
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.16, 0.14, 0.96))
	# Central courtyard plaza
	var c_tl: Vector2 = _map_point(Vector2(360.0, 190.0))
	var c_br: Vector2 = _map_point(Vector2(860.0, 520.0))
	draw_rect(Rect2(c_tl, c_br - c_tl), Color(0.32, 0.28, 0.22, 0.9))
	# Grand Sect Temple marker at north
	var t_tl: Vector2 = _map_point(Vector2(430.0, -140.0))
	var t_br: Vector2 = _map_point(Vector2(786.0, 40.0))
	draw_rect(Rect2(t_tl, t_br - t_tl), Color(0.18, 0.34, 0.56, 0.95))
	draw_rect(Rect2(_map_point(Vector2(576.0, -48.0)), Vector2(6, 6)), Color(0.38, 0.88, 1.0, 1.0))
	# Lotus pond marker at upper-right
	var p_pos: Vector2 = _map_point(Vector2(1056.0, 160.0))
	draw_circle(p_pos, 10.0, Color(0.16, 0.48, 0.72, 0.95))
	# Training Dummy marker
	if dummy_node != null and is_instance_valid(dummy_node):
		draw_circle(_map_point(dummy_node.global_position), 2.8, Color(0.95, 0.36, 0.30, 1.0))
	# Player marker
	if player_node != null and is_instance_valid(player_node):
		var pp: Vector2 = _map_point(player_node.global_position)
		draw_circle(pp, 4.2, Color(1.0, 0.84, 0.28, 1.0))
		draw_circle(pp, 2.2, Color(0.38, 0.94, 1.0, 1.0))
