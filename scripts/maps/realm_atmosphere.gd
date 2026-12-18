extends Node2D
## Lightweight ambient realm animator & particle controller for Thanh Van Tong.
## Drives 4-frame portal/waterfall animations, floating stone platforms, lantern/crystal glows,
## drifting fog wisps, and low-overhead spiritual qi + cherry blossom petal particles.

var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _time: float = 0.0

var _animated_4frame_sprites: Array[Sprite2D] = []
var _floating_nodes: Array[Dictionary] = [] # {"node": Node2D, "base_y": float, "phase": float}
var _glow_halos: Array[Dictionary] = []     # {"node": Sprite2D, "base_alpha": float, "phase": float}
var _fog_wisps: Array[Dictionary] = []      # {"node": Sprite2D, "base_x": float, "phase": float}


func _ready() -> void:
	_collect_targets()
	_create_ambient_particles()


func _collect_targets() -> void:
	var map_root: Node = get_parent()
	if map_root == null:
		return
	for node in map_root.find_children("*", "Sprite2D", true, false):
		var sp: Sprite2D = node as Sprite2D
		if sp == null:
			continue
		var n: String = sp.name
		if n.begins_with("MysticalPortal") or n.begins_with("WaterfallSprite"):
			_animated_4frame_sprites.append(sp)
		elif n.begins_with("LanternGlow") or n.begins_with("CrystalGlow") or n.begins_with("PortalGlow"):
			_glow_halos.append({"node": sp, "base_alpha": sp.modulate.a, "phase": randf() * TAU})
		elif n.begins_with("FogWisp"):
			_fog_wisps.append({"node": sp, "base_x": sp.position.x, "phase": randf() * TAU})
		elif n.begins_with("FloatingPlatform"):
			_floating_nodes.append({"node": sp, "base_y": sp.position.y, "phase": randf() * TAU})


func _create_ambient_particles() -> void:
	# 1. Soft cyan/gold spiritual qi motes rising subtly around the courtyard & temple
	var qi_motes := CPUParticles2D.new()
	qi_motes.name = "SpiritualQiMotes"
	qi_motes.position = Vector2(608.0, 260.0)
	qi_motes.z_index = 6
	qi_motes.amount = 36
	qi_motes.lifetime = 4.2
	qi_motes.preprocess = 2.0
	qi_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	qi_motes.emission_rect_extents = Vector2(620.0, 420.0)
	qi_motes.direction = Vector2(0.0, -1.0)
	qi_motes.spread = 28.0
	qi_motes.gravity = Vector2(0.0, -6.0)
	qi_motes.initial_velocity_min = 6.0
	qi_motes.initial_velocity_max = 18.0
	qi_motes.scale_amount_min = 1.6
	qi_motes.scale_amount_max = 3.2
	qi_motes.color = Color(0.55, 0.92, 1.0, 0.55)
	add_child(qi_motes)

	# 2. Gentle drifting pink cherry blossom petals
	var petals := CPUParticles2D.new()
	petals.name = "CherryBlossomPetals"
	petals.position = Vector2(608.0, 140.0)
	petals.z_index = 6
	petals.amount = 24
	petals.lifetime = 5.5
	petals.preprocess = 2.5
	petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	petals.emission_rect_extents = Vector2(580.0, 320.0)
	petals.direction = Vector2(0.85, 0.55)
	petals.spread = 25.0
	petals.gravity = Vector2(6.0, 10.0)
	petals.initial_velocity_min = 12.0
	petals.initial_velocity_max = 26.0
	petals.scale_amount_min = 2.0
	petals.scale_amount_max = 3.2
	petals.color = Color(0.98, 0.68, 0.82, 0.72)
	add_child(petals)


func _process(delta: float) -> void:
	_time += delta
	_anim_timer += delta
	if _anim_timer >= 0.16:
		_anim_timer = 0.0
		_frame_idx = (_frame_idx + 1) % 4
		for sp in _animated_4frame_sprites:
			if is_instance_valid(sp):
				sp.frame = _frame_idx

	for entry in _floating_nodes:
		var node: Node2D = entry["node"]
		if is_instance_valid(node):
			node.position.y = float(entry["base_y"]) + sin(_time * 1.8 + float(entry["phase"])) * 4.5

	for entry in _glow_halos:
		var sp: Sprite2D = entry["node"]
		if is_instance_valid(sp):
			sp.modulate.a = float(entry["base_alpha"]) * (0.82 + 0.18 * sin(_time * 2.6 + float(entry["phase"])))

	for entry in _fog_wisps:
		var sp: Sprite2D = entry["node"]
		if is_instance_valid(sp):
			sp.position.x = float(entry["base_x"]) + sin(_time * 0.45 + float(entry["phase"])) * 22.0
