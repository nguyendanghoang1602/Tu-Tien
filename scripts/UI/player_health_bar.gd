extends CanvasLayer
## Epic Chinese Cultivation Gameplay HUD.
## Hosts Portrait + Level, HP & Qi Bars, Main Weapon & Selected Artifact Badges,
## Live Top-Right Mini-Map, Mandatory 5 Square Artifact Quick Slots (Bottom Center),
## Skill Indicators, Compact Combat Log, Right-Side Quick Buttons, and Death Notification.

@export_range(0.05, 0.8, 0.02, "suffix:s") var fill_tween_duration: float = 0.22

const PORTRAIT_TEX: Texture2D = preload("res://assets/UI/player_portrait.png")

@onready var root_control: Control = $RootControl
@onready var health_bar: ProgressBar = $RootControl/HpFrame/HpProgressBar
@onready var hp_label: Label = $RootControl/HpFrame/HpLabel
@onready var qi_bar: ProgressBar = get_node_or_null("RootControl/QiFrame/QiProgressBar")
@onready var qi_label: Label = get_node_or_null("RootControl/QiFrame/QiLabel")
@onready var weapon_hint_label: Label = get_node_or_null("RootControl/WeaponHintLabel")
@onready var death_banner: PanelContainer = $RootControl/DeathBanner

var _bound_player: Node = null
var _bound_energy: SpiritualEnergySystem = null
var _bound_equipment: EquipmentManager = null
var _bound_artifact_ctrl: ArtifactController = null
var _bound_weapon_ctrl: WeaponController = null
var _bound_combo_ctrl: CombinationController = null
var _fill_tween: Tween = null

# Dynamic HUD widgets
var _level_label: Label = null
var _main_weapon_icon: TextureRect = null
var _main_weapon_label: Label = null
var _selected_artifact_label: Label = null
var _minimap: HudMiniMap = null
var _coords_label: Label = null
var _log_label: Label = null
var _log_lines: Array[String] = []
var _skill_cd_label: Label = null
var _combo_cd_label: Label = null

# Mandatory 5 Square Artifact Quick Slots
var _quick_slots: Array[Dictionary] = []
var _hud_refresh_accum: float = 0.0


func _ready() -> void:
	if death_banner != null:
		death_banner.visible = false
	_build_epic_hud()

	if _bound_player == null:
		var candidate: Node = get_tree().get_first_node_in_group(&"player")
		if candidate != null:
			bind_player(candidate)


func _make_style(bg: Color, border: Color, bw: int = 2, corner: int = 4, pad: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(corner)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _build_epic_hud() -> void:
	if root_control == null:
		return

	# 1. Top-Left Portrait Frame + Realm/Level Header + Active Equipment Card
	var top_left_back := Panel.new()
	top_left_back.name = "CharacterStatusBack"
	top_left_back.position = Vector2(12, 10)
	top_left_back.size = Vector2(368, 106)
	top_left_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left_back.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.08, 0.14, 0.90), Color(0.83, 0.65, 0.32, 1.0), 2, 6, 0))
	root_control.add_child(top_left_back)
	# Ensure HpFrame & QiFrame sit on top of CharacterStatusBack
	root_control.move_child(top_left_back, 0)

	var portrait_frame := PanelContainer.new()
	portrait_frame.name = "PortraitFrame"
	portrait_frame.position = Vector2(18, 16)
	portrait_frame.size = Vector2(62, 62)
	portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.12, 0.22, 1.0), Color(0.95, 0.78, 0.36, 1.0), 2, 5, 2))
	root_control.add_child(portrait_frame)

	var portrait_tex := TextureRect.new()
	portrait_tex.texture = PORTRAIT_TEX
	portrait_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_frame.add_child(portrait_tex)

	_level_label = Label.new()
	_level_label.position = Vector2(86, 13)
	_level_label.size = Vector2(224, 18)
	_level_label.text = "Unknown Cultivator  •  Realm 5"
	_level_label.add_theme_font_size_override("font_size", 12)
	_level_label.add_theme_color_override("font_color", Color(0.98, 0.85, 0.45))
	_level_label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08))
	_level_label.add_theme_constant_override("outline_size", 3)
	root_control.add_child(_level_label)

	var eq_row := HBoxContainer.new()
	eq_row.position = Vector2(18, 84)
	eq_row.size = Vector2(354, 24)
	eq_row.clip_contents = true
	eq_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eq_row.add_theme_constant_override("separation", 5)
	root_control.add_child(eq_row)

	_main_weapon_icon = TextureRect.new()
	_main_weapon_icon.custom_minimum_size = Vector2(22, 22)
	_main_weapon_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_main_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	eq_row.add_child(_main_weapon_icon)

	_main_weapon_label = Label.new()
	_main_weapon_label.text = "Kiếm • Common"
	_main_weapon_label.add_theme_font_size_override("font_size", 11)
	_main_weapon_label.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0))
	eq_row.add_child(_main_weapon_label)

	_selected_artifact_label = Label.new()
	_selected_artifact_label.text = " | Artifact: Jade Pendant"
	_selected_artifact_label.add_theme_font_size_override("font_size", 11)
	_selected_artifact_label.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48))
	eq_row.add_child(_selected_artifact_label)

	# 2. Top-Right Mini-Map Panel (Anchored Top Right)
	var mm_panel := PanelContainer.new()
	mm_panel.name = "MiniMapPanel"
	mm_panel.anchor_left = 1.0
	mm_panel.anchor_right = 1.0
	mm_panel.offset_left = -168
	mm_panel.offset_top = 12
	mm_panel.offset_right = -12
	mm_panel.offset_bottom = 166
	mm_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm_panel.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.08, 0.14, 0.90), Color(0.83, 0.65, 0.32, 1.0), 2, 6, 6))
	root_control.add_child(mm_panel)

	var mm_vb := VBoxContainer.new()
	mm_vb.add_theme_constant_override("separation", 3)
	mm_panel.add_child(mm_vb)

	var mm_title := Label.new()
	mm_title.text = "Thanh Vân Tông"
	mm_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mm_title.add_theme_font_size_override("font_size", 11)
	mm_title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.44))
	mm_vb.add_child(mm_title)

	var mm_box := PanelContainer.new()
	mm_box.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.07, 0.10, 1.0), Color(0.45, 0.38, 0.24, 1.0), 1, 3, 1))
	mm_vb.add_child(mm_box)

	_minimap = HudMiniMap.new()
	_minimap.name = "MiniMapCanvas"
	_minimap.custom_minimum_size = Vector2(138, 100)
	_minimap.size = Vector2(138, 100)
	mm_box.add_child(_minimap)

	_coords_label = Label.new()
	_coords_label.text = "(608, 590)"
	_coords_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coords_label.add_theme_font_size_override("font_size", 10)
	_coords_label.add_theme_color_override("font_color", Color(0.68, 0.88, 1.0))
	mm_vb.add_child(_coords_label)

	# 3. Bottom-Center: MANDATORY FIVE SQUARE ARTIFACT QUICK SLOTS + Skill Badges
	var quick_dock := PanelContainer.new()
	quick_dock.name = "ArtifactQuickBar"
	quick_dock.anchor_left = 0.5
	quick_dock.anchor_right = 0.5
	quick_dock.anchor_top = 1.0
	quick_dock.anchor_bottom = 1.0
	quick_dock.offset_left = -205
	quick_dock.offset_top = -104
	quick_dock.offset_right = 205
	quick_dock.offset_bottom = -12
	quick_dock.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.07, 0.13, 0.92), Color(0.84, 0.66, 0.32, 1.0), 2, 7, 8))
	root_control.add_child(quick_dock)

	var dock_vb := VBoxContainer.new()
	dock_vb.add_theme_constant_override("separation", 4)
	quick_dock.add_child(dock_vb)

	var slot_row := HBoxContainer.new()
	slot_row.name = "QuickSlotsRow"
	slot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slot_row.add_theme_constant_override("separation", 8)
	dock_vb.add_child(slot_row)

	_quick_slots.clear()
	for i in range(5):
		var slot_panel := Panel.new()
		slot_panel.name = "QuickSlot_%d" % (i + 1)
		slot_panel.custom_minimum_size = Vector2(64, 64)
		slot_panel.pivot_offset = Vector2(32, 32)
		slot_panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.12, 0.22, 0.98), Color(0.78, 0.62, 0.30, 1.0), 2, 4, 0))
		slot_row.add_child(slot_panel)

		var icon := TextureRect.new()
		icon.position = Vector2(12, 10)
		icon.size = Vector2(40, 40)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_panel.add_child(icon)

		var cd_overlay := ColorRect.new()
		cd_overlay.color = Color(0.02, 0.04, 0.09, 0.72)
		cd_overlay.position = Vector2(2, 2)
		cd_overlay.size = Vector2(60, 0)
		cd_overlay.visible = false
		cd_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_panel.add_child(cd_overlay)

		var cd_lbl := Label.new()
		cd_lbl.position = Vector2(2, 18)
		cd_lbl.size = Vector2(60, 26)
		cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_lbl.add_theme_font_size_override("font_size", 14)
		cd_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
		cd_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08))
		cd_lbl.add_theme_constant_override("outline_size", 3)
		cd_lbl.visible = false
		slot_panel.add_child(cd_lbl)

		var key_lbl := Label.new()
		key_lbl.text = str(i + 1)
		key_lbl.position = Vector2(4, 1)
		key_lbl.add_theme_font_size_override("font_size", 11)
		key_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.45))
		key_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08))
		key_lbl.add_theme_constant_override("outline_size", 2)
		slot_panel.add_child(key_lbl)

		var cost_lbl := Label.new()
		cost_lbl.position = Vector2(28, 46)
		cost_lbl.size = Vector2(32, 16)
		cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cost_lbl.add_theme_font_size_override("font_size", 10)
		cost_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
		cost_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08))
		cost_lbl.add_theme_constant_override("outline_size", 2)
		slot_panel.add_child(cost_lbl)

		var btn := Button.new()
		btn.flat = true
		btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.focus_mode = Control.FOCUS_NONE
		var slot_idx: int = i
		btn.pressed.connect(func() -> void: _on_quick_slot_clicked(slot_idx))
		slot_panel.add_child(btn)

		_quick_slots.append({
			"panel": slot_panel,
			"icon": icon,
			"cd_overlay": cd_overlay,
			"cd_label": cd_lbl,
			"cost_label": cost_lbl,
			"button": btn,
		})

	var skill_row := HBoxContainer.new()
	skill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	skill_row.add_theme_constant_override("separation", 14)
	dock_vb.add_child(skill_row)

	var atk_hint := Label.new()
	atk_hint.text = "[J/LMB] Attack"
	atk_hint.add_theme_font_size_override("font_size", 10)
	atk_hint.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
	skill_row.add_child(atk_hint)

	_skill_cd_label = Label.new()
	_skill_cd_label.text = "[K] Skill: Ready"
	_skill_cd_label.add_theme_font_size_override("font_size", 10)
	_skill_cd_label.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	skill_row.add_child(_skill_cd_label)

	var art_hint := Label.new()
	art_hint.text = "[E] Use Artifact"
	art_hint.add_theme_font_size_override("font_size", 10)
	art_hint.add_theme_color_override("font_color", Color(0.98, 0.85, 0.45))
	skill_row.add_child(art_hint)

	_combo_cd_label = Label.new()
	_combo_cd_label.text = "[R] Combo"
	_combo_cd_label.add_theme_font_size_override("font_size", 10)
	_combo_cd_label.add_theme_color_override("font_color", Color(0.84, 0.62, 1.0))
	skill_row.add_child(_combo_cd_label)

	# 4. Bottom-Left Compact System Log (3 lines max)
	var log_panel := PanelContainer.new()
	log_panel.name = "CombatLogPanel"
	log_panel.anchor_top = 1.0
	log_panel.anchor_bottom = 1.0
	log_panel.offset_left = 12
	log_panel.offset_top = -76
	log_panel.offset_right = 330
	log_panel.offset_bottom = -12
	log_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	log_panel.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.08, 0.14, 0.84), Color(0.68, 0.54, 0.28, 0.90), 1, 5, 6))
	root_control.add_child(log_panel)

	_log_label = Label.new()
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_log_label.add_theme_font_size_override("font_size", 11)
	_log_label.add_theme_color_override("font_color", Color(0.76, 0.90, 0.98))
	log_panel.add_child(_log_label)
	push_log("Entered Thanh Vân Tông Outer Courtyard.")

	# 5. Right-Side Quick Action Dock (Armory, Swap, Skill, Combo)
	var side_vb := VBoxContainer.new()
	side_vb.name = "QuickActionDock"
	side_vb.anchor_left = 1.0
	side_vb.anchor_right = 1.0
	side_vb.anchor_top = 1.0
	side_vb.anchor_bottom = 1.0
	side_vb.offset_left = -104
	side_vb.offset_top = -148
	side_vb.offset_right = -12
	side_vb.offset_bottom = -12
	side_vb.add_theme_constant_override("separation", 5)
	root_control.add_child(side_vb)

	var side_actions: Array = [
		["Armory [I]", _toggle_armory],
		["Swap [Q]", _trigger_swap_weapon],
		["Skill [K]", _trigger_weapon_skill],
		["Combo [R]", _trigger_combo],
	]
	for sa in side_actions:
		var b := Button.new()
		b.text = sa[0]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 11)
		b.add_theme_stylebox_override("normal", _make_style(Color(0.06, 0.10, 0.18, 0.92), Color(0.82, 0.64, 0.30, 1.0), 1, 4, 4))
		b.add_theme_color_override("font_color", Color(0.96, 0.88, 0.62))
		b.pressed.connect(sa[1])
		side_vb.add_child(b)


func _toggle_armory() -> void:
	var ep := get_tree().current_scene.get_node_or_null("EquipmentPanel") if get_tree().current_scene != null else null
	if ep != null and ep.has_method(&"toggle_panel"):
		ep.call(&"toggle_panel")


func _trigger_swap_weapon() -> void:
	if _bound_equipment != null:
		_bound_equipment.switch_weapons()


func _trigger_weapon_skill() -> void:
	if _bound_weapon_ctrl != null and _bound_player != null:
		_bound_weapon_ctrl.execute_active_skill(_bound_player.get("facing_direction"))


func _trigger_combo() -> void:
	if _bound_combo_ctrl != null and _bound_player != null:
		_bound_combo_ctrl.execute_combination(_bound_player.get("facing_direction"))


func push_log(msg: String) -> void:
	_log_lines.append("• " + msg)
	while _log_lines.size() > 3:
		_log_lines.pop_front()
	if _log_label != null:
		_log_label.text = "\n".join(_log_lines)


func get_quick_slot_count() -> int:
	return _quick_slots.size()


func click_quick_slot(slot_index: int) -> Dictionary:
	return _on_quick_slot_clicked(slot_index)


func _on_quick_slot_clicked(slot_index: int) -> Dictionary:
	if _bound_artifact_ctrl == null or _bound_player == null:
		return {"ok": false, "reason": "not_bound"}
	var dir: Vector2 = _bound_player.get("facing_direction")
	return _bound_artifact_ctrl.handle_quick_slot_press(slot_index, dir)


## Connects this HUD to a Player node and all equipment/combat controllers via signals.
func bind_player(player_node: Node) -> void:
	if player_node == null or player_node == _bound_player:
		return

	_disconnect_bound_player()
	_bound_player = player_node

	if _bound_player.has_signal(&"health_changed"):
		_bound_player.connect(&"health_changed", _on_player_health_changed)
	if _bound_player.has_signal(&"died"):
		_bound_player.connect(&"died", _on_player_died)

	var cur_hp: int = int(_bound_player.get("current_hp"))
	var max_val: int = maxi(int(_bound_player.get("max_hp")), 1)
	_apply_health_immediate(cur_hp, max_val)

	if death_banner != null:
		death_banner.visible = bool(_bound_player.get("is_dead"))

	_bound_energy = _bound_player.get_node_or_null("SpiritualEnergy") as SpiritualEnergySystem
	if _bound_energy != null:
		if not _bound_energy.energy_changed.is_connected(_on_energy_changed):
			_bound_energy.energy_changed.connect(_on_energy_changed)
		_on_energy_changed(_bound_energy.current_energy, _bound_energy.max_energy)

	_bound_equipment = _bound_player.get_node_or_null("EquipmentManager") as EquipmentManager
	if _bound_equipment != null:
		if not _bound_equipment.active_weapon_changed.is_connected(_on_active_weapon_changed):
			_bound_equipment.active_weapon_changed.connect(_on_active_weapon_changed)
		if not _bound_equipment.selected_artifact_changed.is_connected(_on_selected_artifact_changed):
			_bound_equipment.selected_artifact_changed.connect(_on_selected_artifact_changed)
		if not _bound_equipment.artifact_slots_changed.is_connected(_refresh_quick_slots):
			_bound_equipment.artifact_slots_changed.connect(_refresh_quick_slots)
		if not _bound_equipment.equipment_changed.is_connected(_refresh_quick_slots):
			_bound_equipment.equipment_changed.connect(_refresh_quick_slots)
		_on_active_weapon_changed(_bound_equipment.get_main_weapon())
		_refresh_quick_slots()

	_bound_artifact_ctrl = _bound_player.get_node_or_null("ArtifactController") as ArtifactController
	if _bound_artifact_ctrl != null and not _bound_artifact_ctrl.artifact_activated.is_connected(_on_artifact_activated):
		_bound_artifact_ctrl.artifact_activated.connect(_on_artifact_activated)

	_bound_weapon_ctrl = _bound_player.get_node_or_null("WeaponController") as WeaponController
	if _bound_weapon_ctrl != null and not _bound_weapon_ctrl.weapon_skill_executed.is_connected(_on_weapon_skill_executed):
		_bound_weapon_ctrl.weapon_skill_executed.connect(_on_weapon_skill_executed)

	_bound_combo_ctrl = _bound_player.get_node_or_null("CombinationController") as CombinationController
	if _bound_combo_ctrl != null and not _bound_combo_ctrl.combination_executed.is_connected(_on_combo_executed):
		_bound_combo_ctrl.combination_executed.connect(_on_combo_executed)

	if _minimap != null:
		_minimap.player_node = _bound_player as Node2D
		var dummy: Node = get_tree().current_scene.get_node_or_null("SolidProps/TrainingDummy") if get_tree().current_scene != null else null
		_minimap.dummy_node = dummy as Node2D
		_minimap.queue_redraw()


func _disconnect_bound_player() -> void:
	if _bound_energy != null and is_instance_valid(_bound_energy) and _bound_energy.energy_changed.is_connected(_on_energy_changed):
		_bound_energy.energy_changed.disconnect(_on_energy_changed)
	_bound_energy = null
	if _bound_equipment != null and is_instance_valid(_bound_equipment):
		for sig_cb in [[&"active_weapon_changed", _on_active_weapon_changed], [&"selected_artifact_changed", _on_selected_artifact_changed], [&"artifact_slots_changed", _refresh_quick_slots], [&"equipment_changed", _refresh_quick_slots]]:
			if _bound_equipment.is_connected(sig_cb[0], sig_cb[1]):
				_bound_equipment.disconnect(sig_cb[0], sig_cb[1])
	_bound_equipment = null
	if _bound_player == null or not is_instance_valid(_bound_player):
		_bound_player = null
		return
	if _bound_player.has_signal(&"health_changed") and _bound_player.is_connected(&"health_changed", _on_player_health_changed):
		_bound_player.disconnect(&"health_changed", _on_player_health_changed)
	if _bound_player.has_signal(&"died") and _bound_player.is_connected(&"died", _on_player_died):
		_bound_player.disconnect(&"died", _on_player_died)
	_bound_player = null


func _process(delta: float) -> void:
	_hud_refresh_accum += delta
	if _hud_refresh_accum < 0.08:
		return
	_hud_refresh_accum = 0.0

	if _bound_player is Node2D and is_instance_valid(_bound_player):
		var pos: Vector2 = (_bound_player as Node2D).global_position
		if _coords_label != null:
			_coords_label.text = "(%d, %d)" % [int(pos.x), int(pos.y)]
		if _minimap != null:
			_minimap.queue_redraw()

	_update_quick_slot_cooldowns()
	_update_skill_labels()


func _update_quick_slot_cooldowns() -> void:
	if _bound_artifact_ctrl == null:
		return
	for i in range(_quick_slots.size()):
		var entry: Dictionary = _quick_slots[i]
		var cd_ov: ColorRect = entry["cd_overlay"]
		var cd_lbl: Label = entry["cd_label"]
		var rem: float = _bound_artifact_ctrl.get_slot_cooldown_remaining(i)
		if rem > 0.0:
			var max_cd: float = _bound_artifact_ctrl.get_slot_cooldown_max(i)
			var ratio: float = clampf(rem / max_cd, 0.0, 1.0)
			cd_ov.visible = true
			cd_ov.size.y = 60.0 * ratio
			cd_ov.position.y = 2.0 + 60.0 * (1.0 - ratio)
			cd_lbl.visible = true
			cd_lbl.text = "%.1fs" % rem
		else:
			cd_ov.visible = false
			cd_lbl.visible = false


func _update_skill_labels() -> void:
	if _skill_cd_label != null and _bound_weapon_ctrl != null:
		var rem: float = _bound_weapon_ctrl.skill_cooldown_timer
		_skill_cd_label.text = "[K] Skill: Ready" if rem <= 0.0 else "[K] %.1fs" % rem
	if _combo_cd_label != null and _bound_equipment != null and _bound_combo_ctrl != null:
		var combos: Array[CombinationData] = _bound_equipment.get_unlocked_combinations()
		if combos.is_empty():
			_combo_cd_label.text = "[R] Combo: --"
		else:
			var c: CombinationData = combos[0]
			var rem_c: float = _bound_combo_ctrl.get_cooldown_remaining(c.combo_id)
			_combo_cd_label.text = "[R] %s" % c.vn_name if rem_c <= 0.0 else "[R] %.1fs" % rem_c


func _refresh_quick_slots() -> void:
	if _bound_equipment == null:
		return
	var sel_idx: int = _bound_equipment.selected_artifact_slot_index
	if _level_label != null:
		var w: WeaponInstance = _bound_equipment.get_main_weapon()
		var wlv: int = w.level if w != null else 1
		_level_label.text = "Unknown Cultivator  •  W.Lv.%d • Realm %d" % [wlv, _bound_equipment.cultivation_realm]

	for i in range(_quick_slots.size()):
		var entry: Dictionary = _quick_slots[i]
		var panel: Panel = entry["panel"]
		var icon: TextureRect = entry["icon"]
		var cost_lbl: Label = entry["cost_label"]
		var art: ArtifactInstance = _bound_equipment.get_quick_slot_artifact(i)
		var is_sel: bool = (i == sel_idx)

		var rarity_col: Color = Color(0.50, 0.56, 0.66)
		if art != null and art.data != null:
			var rd: RarityData = _bound_equipment.db.get_rarity(art.rarity_tier)
			rarity_col = rd.color if rd != null else Color(0.76, 0.68, 0.36)
			icon.texture = art.data.icon_texture
			cost_lbl.text = "%d" % int(art.data.active_energy_cost)
		else:
			icon.texture = null
			cost_lbl.text = ""

		if is_sel:
			panel.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.19, 0.34, 1.0), Color(0.45, 0.94, 1.0, 1.0), 3, 5, 0))
			var tw := create_tween()
			tw.tween_property(panel, "scale", Vector2(1.08, 1.08), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.09, 0.16, 0.96), rarity_col * 0.85, 2, 4, 0))
			panel.scale = Vector2.ONE

	var sel_art: ArtifactInstance = _bound_equipment.get_selected_artifact()
	if _selected_artifact_label != null:
		if sel_art != null and sel_art.data != null:
			_selected_artifact_label.text = " | Artifact: %s" % sel_art.data.vn_name
		else:
			_selected_artifact_label.text = " | Artifact: None"


func _on_energy_changed(current: float, maximum: float) -> void:
	var safe_max: float = maxf(maximum, 1.0)
	if qi_bar != null:
		qi_bar.min_value = 0.0
		qi_bar.max_value = safe_max
		qi_bar.value = clampf(current, 0.0, safe_max)
	if qi_label != null:
		qi_label.text = "QI %d / %d" % [int(roundf(current)), int(roundf(safe_max))]


func _on_active_weapon_changed(weapon: WeaponInstance) -> void:
	if _bound_equipment == null:
		return
	if weapon != null and weapon.data != null:
		var rd: RarityData = _bound_equipment.db.get_rarity(weapon.rarity_tier)
		var rname: String = rd.vn_name if rd != null else "Phàm Phẩm"
		if _main_weapon_icon != null:
			_main_weapon_icon.texture = weapon.data.icon_texture
		if _main_weapon_label != null:
			_main_weapon_label.text = "%s • %s" % [weapon.data.vn_name, rname]
			_main_weapon_label.add_theme_color_override("font_color", rd.color if rd != null else Color(0.62, 0.90, 1.0))
		push_log("Equipped Weapon: %s" % weapon.data.display_name)
	else:
		if _main_weapon_icon != null:
			_main_weapon_icon.texture = null
		if _main_weapon_label != null:
			_main_weapon_label.text = "Unarmed"


func _on_selected_artifact_changed(_slot_index: int, artifact: ArtifactInstance) -> void:
	_refresh_quick_slots()
	if artifact != null and artifact.data != null:
		push_log("Selected Artifact [%d]: %s" % [_slot_index + 1, artifact.data.display_name])


func _on_artifact_activated(artifact: ArtifactInstance, _slot: EquipmentManager.Slot) -> void:
	if artifact != null and artifact.data != null:
		push_log("Activated %s!" % artifact.data.active_name)


func _on_weapon_skill_executed(_weapon: WeaponInstance, skill_name: String, _dmg: int) -> void:
	push_log("Weapon Skill: %s!" % skill_name)


func _on_combo_executed(combo: CombinationData, _dmg: int) -> void:
	if combo != null:
		push_log("Combination: %s!" % combo.display_name)


func _apply_health_immediate(current: int, maximum: int) -> void:
	var safe_max: int = maxi(maximum, 1)
	var safe_cur: int = clampi(current, 0, safe_max)
	if health_bar != null:
		health_bar.min_value = 0.0
		health_bar.max_value = float(safe_max)
		health_bar.value = float(safe_cur)
	_update_label(safe_cur, safe_max)


func _on_player_health_changed(current: int, maximum: int) -> void:
	var safe_max: int = maxi(maximum, 1)
	var safe_cur: int = clampi(current, 0, safe_max)
	_update_label(safe_cur, safe_max)
	if health_bar != null:
		health_bar.min_value = 0.0
		health_bar.max_value = float(safe_max)
		if _fill_tween != null and _fill_tween.is_running():
			_fill_tween.kill()
		_fill_tween = create_tween()
		_fill_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_fill_tween.tween_property(health_bar, "value", float(safe_cur), fill_tween_duration)
	if death_banner != null and safe_cur > 0:
		death_banner.visible = false


func _on_player_died() -> void:
	if death_banner != null:
		death_banner.visible = true
	push_log("Cultivator has fallen...")


func _update_label(current: int, maximum: int) -> void:
	if hp_label != null:
		hp_label.text = "HP %d / %d" % [current, maximum]
