extends CanvasLayer
## Complete Toggleable 11-Screen Cultivation Weapon & Artifact UI.
## Hidden by default during exploration; toggled via I / Tab or API.
## Strictly event-driven — rebuilds content only on open, user interaction, or EquipmentManager signals.

const TAB_NAMES: Array[String] = [
	"Equipment Slots",
	"Weapon Selection",
	"Weapon Info",
	"Artifacts",
	"Enhancement",
	"Evolution",
	"Awakening",
	"Weapon Spirit",
	"Skill Tree",
	"Elemental Info",
	"Comparison",
]

var equipment: EquipmentManager = null
var energy_system: SpiritualEnergySystem = null
var current_tab: int = 0
var selected_item: Object = null
var status_message: String = ""

var _panel_root: PanelContainer = null
var _header_meta_label: Label = null
var _status_label: Label = null
var _tab_buttons: Array[Button] = []
var _content_box: VBoxContainer = null


func _ready() -> void:
	layer = 20
	visible = false
	_build_shell_ui()

	# Auto-bind if placed in a scene with Player in "player" group
	var player: Node = get_tree().get_first_node_in_group(&"player")
	if player != null and player.has_node("EquipmentManager"):
		bind_player(player)


func bind_player(player_node: Node) -> void:
	if player_node == null:
		return
	var eq := player_node.get_node_or_null("EquipmentManager") as EquipmentManager
	var en := player_node.get_node_or_null("SpiritualEnergy") as SpiritualEnergySystem
	if eq == null:
		return
	if equipment != null and is_instance_valid(equipment):
		if equipment.equipment_changed.is_connected(_on_equipment_updated):
			equipment.equipment_changed.disconnect(_on_equipment_updated)
		if equipment.progression_updated.is_connected(_on_progression_updated):
			equipment.progression_updated.disconnect(_on_progression_updated)
	equipment = eq
	energy_system = en
	equipment.equipment_changed.connect(_on_equipment_updated)
	equipment.progression_updated.connect(_on_progression_updated)
	selected_item = equipment.get_main_weapon()
	if visible:
		refresh_ui()


func toggle_panel() -> void:
	if visible:
		close_panel()
	else:
		open_panel()


func open_panel(tab_index: int = -1) -> void:
	if tab_index >= 0 and tab_index < TAB_NAMES.size():
		current_tab = tab_index
	if selected_item == null and equipment != null:
		selected_item = equipment.get_main_weapon()
	visible = true
	refresh_ui()
	if _panel_root != null:
		_panel_root.modulate.a = 0.0
		_panel_root.scale = Vector2(0.96, 0.96)
		_panel_root.pivot_offset = _panel_root.size * 0.5
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_panel_root, "modulate:a", 1.0, 0.16)
		tw.tween_property(_panel_root, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func close_panel() -> void:
	visible = false


func select_tab(tab_index: int) -> void:
	current_tab = clampi(tab_index, 0, TAB_NAMES.size() - 1)
	refresh_ui()


func get_tab_count() -> int:
	return TAB_NAMES.size()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_equipment_ui"):
		toggle_panel()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed(&"ui_cancel"):
		close_panel()
		get_viewport().set_input_as_handled()


func _on_equipment_updated() -> void:
	if visible:
		refresh_ui()


func _on_progression_updated(_item: Object, _event_name: String) -> void:
	if visible:
		refresh_ui()


# ------------------------------------------------------------------------------
# THEME & SHELL CONSTRUCTION (DARK NAVY + GOLD BORDERS + CYAN/PURPLE ACCENTS)
# ------------------------------------------------------------------------------

func _make_box_style(bg: Color, border: Color, border_w: int = 2, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


func _build_shell_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.02, 0.04, 0.08, 0.72)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_panel_root = PanelContainer.new()
	_panel_root.name = "MainPanel"
	_panel_root.anchor_left = 0.05
	_panel_root.anchor_top = 0.05
	_panel_root.anchor_right = 0.95
	_panel_root.anchor_bottom = 0.95
	_panel_root.add_theme_stylebox_override("panel", _make_box_style(Color(0.05, 0.07, 0.13, 0.97), Color(0.83, 0.65, 0.32, 1.0), 2, 14))
	backdrop.add_child(_panel_root)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 8)
	_panel_root.add_child(main_vbox)

	# Header Row
	var header := HBoxContainer.new()
	main_vbox.add_child(header)

	var title := Label.new()
	title.text = "HỆ THỐNG VŨ KHÍ & PHÁP BẢO TU TIÊN  |  CULTIVATION ARMORY"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.45))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_header_meta_label = Label.new()
	_header_meta_label.add_theme_font_size_override("font_size", 13)
	_header_meta_label.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	header.add_child(_header_meta_label)

	var close_btn := Button.new()
	close_btn.text = " Close [I] "
	close_btn.pressed.connect(close_panel)
	header.add_child(close_btn)

	# 11-Tab Navigation Grid
	var tab_flow := HFlowContainer.new()
	tab_flow.add_theme_constant_override("h_separation", 4)
	tab_flow.add_theme_constant_override("v_separation", 4)
	main_vbox.add_child(tab_flow)

	_tab_buttons.clear()
	for i in range(TAB_NAMES.size()):
		var btn := Button.new()
		btn.text = TAB_NAMES[i]
		btn.add_theme_font_size_override("font_size", 12)
		var idx: int = i
		btn.pressed.connect(func() -> void: select_tab(idx))
		tab_flow.add_child(btn)
		_tab_buttons.append(btn)

	# Scrollable Content Container
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(scroll)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_content_box)

	# Footer status line
	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color(0.65, 0.92, 0.72))
	main_vbox.add_child(_status_label)


func _set_status(msg: String) -> void:
	status_message = msg
	if _status_label != null:
		_status_label.text = msg


func refresh_ui() -> void:
	if _content_box == null or equipment == null:
		return
	equipment.db.ensure_loaded()

	_header_meta_label.text = "Realm %d  |  Path: %s  |  Materials: %d   " % [
		equipment.cultivation_realm,
		String(equipment.cultivation_path),
		equipment.enhancement_materials,
	]

	for i in range(_tab_buttons.size()):
		var b: Button = _tab_buttons[i]
		if i == current_tab:
			b.add_theme_stylebox_override("normal", _make_box_style(Color(0.16, 0.24, 0.42, 1.0), Color(0.95, 0.78, 0.36, 1.0), 2, 5))
			b.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68))
		else:
			b.add_theme_stylebox_override("normal", _make_box_style(Color(0.08, 0.11, 0.20, 1.0), Color(0.32, 0.42, 0.58, 1.0), 1, 5))
			b.add_theme_color_override("font_color", Color(0.78, 0.85, 0.95))

	for child in _content_box.get_children():
		child.queue_free()

	match current_tab:
		0: _render_equipment_slots()
		1: _render_weapon_selection()
		2: _render_weapon_info()
		3: _render_artifact_management()
		4: _render_enhancement()
		5: _render_evolution()
		6: _render_awakening()
		7: _render_weapon_spirit()
		8: _render_skill_tree()
		9: _render_elemental_info()
		10: _render_comparison()

	_status_label.text = status_message if status_message != "" else "Rule: 1 Main Weapon + 1 Selected Active Artifact  |  [1-5] Quick Bar  |  [E] Use Artifact  |  [Q] Swap Weapon"


func _make_card(border_color: Color = Color(0.55, 0.45, 0.26, 0.9)) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box_style(Color(0.08, 0.11, 0.19, 0.95), border_color, 1, 8))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return card


func _rarity_color(tier: RarityData.Tier) -> Color:
	var rd: RarityData = equipment.db.get_rarity(tier)
	return rd.color if rd != null else Color.WHITE


func _add_section_title(parent: Control, text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.82, 0.46))
	parent.add_child(lbl)


# ------------------------------------------------------------------------------
# TAB 0: EQUIPMENT SLOTS (8 SLOTS + TOTAL STATS + SYNERGIES + COMBINATIONS)
# ------------------------------------------------------------------------------

func _render_equipment_slots() -> void:
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 12)
	_content_box.add_child(split)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(left)
	_add_section_title(left, "Loadout Slots (1 Main Weapon + 1 Active Artifact)")

	var swap_btn := Button.new()
	swap_btn.text = "Switch Main <-> Secondary Weapon [Q]"
	swap_btn.pressed.connect(func() -> void:
		var r: Dictionary = equipment.switch_weapons()
		_set_status("Switched active weapon!" if bool(r.get("ok", false)) else "Switch blocked: %s" % str(r.get("reason", "")))
		refresh_ui()
	)
	left.add_child(swap_btn)

	var slot_order: Array[EquipmentManager.Slot] = [
		EquipmentManager.Slot.MAIN_WEAPON,
		EquipmentManager.Slot.SECONDARY_WEAPON,
		EquipmentManager.Slot.ARTIFACT_1,
		EquipmentManager.Slot.ARTIFACT_2,
		EquipmentManager.Slot.ARTIFACT_3,
		EquipmentManager.Slot.ARTIFACT_4,
		EquipmentManager.Slot.ARTIFACT_5,
		EquipmentManager.Slot.SPIRITUAL_ACCESSORY,
		EquipmentManager.Slot.SPECIAL_ARTIFACT,
	]
	for s_val in slot_order:
		var slot: EquipmentManager.Slot = s_val
		var item: Object = equipment.get_slot_item(slot)
		var q_idx: int = EquipmentManager.QUICK_ARTIFACT_SLOTS.find(slot)
		var is_active_art: bool = (q_idx >= 0 and q_idx == equipment.selected_artifact_slot_index)
		var border_col: Color = Color(0.42, 0.94, 1.0) if is_active_art else (_rarity_color(item.get("rarity_tier")) if item != null else Color(0.3, 0.36, 0.48))
		var card := _make_card(border_col)
		left.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(32, 32)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if item is WeaponInstance and (item as WeaponInstance).data != null:
			icon.texture = (item as WeaponInstance).data.icon_texture
		elif item is ArtifactInstance and (item as ArtifactInstance).data != null:
			icon.texture = (item as ArtifactInstance).data.icon_texture
		row.add_child(icon)

		var txt := Label.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sname: String = EquipmentManager.SLOT_NAMES.get(slot, "Slot")
		var active_tag: String = " [ACTIVE]" if is_active_art else ""
		if not equipment.is_slot_unlocked(slot):
			txt.text = "%s: [LOCKED]" % sname
			txt.add_theme_color_override("font_color", Color(0.55, 0.55, 0.62))
		elif item == null:
			txt.text = "%s: (Empty)" % sname
			txt.add_theme_color_override("font_color", Color(0.60, 0.65, 0.72))
		else:
			txt.text = "%s: %s%s" % [sname, item.call(&"get_display_title", equipment.db.rarities), active_tag]
			txt.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0) if is_active_art else _rarity_color(item.get("rarity_tier")))
		row.add_child(txt)

		if item != null:
			if q_idx >= 0 and not is_active_art:
				var act_b := Button.new()
				act_b.text = "Set Active [%d]" % (q_idx + 1)
				var captured_q: int = q_idx
				act_b.pressed.connect(func() -> void:
					equipment.select_artifact_slot(captured_q)
					_set_status("Selected Quick-Slot %d as the single active artifact." % (captured_q + 1))
					refresh_ui()
				)
				row.add_child(act_b)

			var inspect_b := Button.new()
			inspect_b.text = "Select"
			inspect_b.pressed.connect(func() -> void:
				selected_item = item
				_set_status("Selected %s for Enhancement/Evolution/Spirit/Comparison." % item.call(&"get_display_title", equipment.db.rarities))
			)
			row.add_child(inspect_b)

			var un_b := Button.new()
			un_b.text = "Unequip"
			un_b.pressed.connect(func() -> void:
				var r: Dictionary = equipment.unequip_slot(slot)
				_set_status("Unequipped %s." % sname if bool(r.get("ok", false)) else "Cannot unequip: %s" % str(r.get("reason", "")))
				refresh_ui()
			)
			row.add_child(un_b)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	_add_section_title(right, "Total Aggregated Attributes (15 Stats)")

	var stat_card := _make_card(Color(0.35, 0.78, 0.92))
	right.add_child(stat_card)
	var st_lbl := Label.new()
	var d: Dictionary = equipment.total_stats.to_dictionary()
	st_lbl.text = (
		"Physical Damage: %.1f    |  Magical Damage: %.1f\n" +
		"Attack Speed: %+.0f%%     |  Attack Range: +%.1f px\n" +
		"Crit Chance: %.0f%%       |  Crit Damage: +%.0f%%\n" +
		"Defense: %.1f             |  HP Bonus: +%d (Regen +%.1f/s)\n" +
		"Move Speed Bonus: +%.1f   |  Max Spiritual Energy: +%.0f\n" +
		"Elemental Dmg: +%.0f%%    |  Elemental Resist: %.0f%%\n" +
		"Cooldown Red.: %.0f%%     |  Skill Effectiveness: +%.0f%%"
	) % [
		d["physical_damage"], d["magical_damage"],
		d["attack_speed"] * 100.0, d["attack_range"],
		d["crit_chance"] * 100.0, d["crit_damage"] * 100.0,
		d["defense"], d["hp_bonus"], d["hp_regen"],
		d["move_speed_bonus"], d["max_spiritual_energy"],
		d["elemental_damage"] * 100.0, d["elemental_resistance"] * 100.0,
		d["cooldown_reduction"] * 100.0, d["skill_effectiveness"] * 100.0,
	]
	st_lbl.add_theme_font_size_override("font_size", 12)
	stat_card.add_child(st_lbl)

	_add_section_title(right, "Active Cultivation Synergies")
	var syn_card := _make_card(Color(0.45, 0.85, 0.65))
	right.add_child(syn_card)
	var syn_txt := ""
	for syn in equipment.active_synergies:
		syn_txt += "• %s — %s\n" % [syn.display_name, syn.description]
	if syn_txt == "":
		syn_txt = "No active synergies for current loadout."
	var syn_lbl := Label.new()
	syn_lbl.text = syn_txt.strip_edges()
	syn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	syn_card.add_child(syn_lbl)

	_add_section_title(right, "Unlocked Combination Techniques [R]")
	var combo_card := _make_card(Color(0.76, 0.48, 1.0))
	right.add_child(combo_card)
	var combos: Array[CombinationData] = equipment.get_unlocked_combinations()
	var c_txt := ""
	for c in combos:
		c_txt += "★ %s (%s) — %.0f Qi, %.1fs CD\n   %s\n" % [c.display_name, c.vn_name, c.spiritual_energy_cost, c.cooldown, c.description]
	if c_txt == "":
		c_txt = "Equip matching Weapon + Artifact pairs (e.g., Sword + Flying Swords, Fan + Pagoda, Staff + Talismans, Spear + Wheel, Fist + Bell) to unlock Combination Techniques!"
	var c_lbl := Label.new()
	c_lbl.text = c_txt.strip_edges()
	c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	combo_card.add_child(c_lbl)


# ------------------------------------------------------------------------------
# TAB 1: WEAPON SELECTION (8 PRIMARY WEAPON CATEGORIES)
# ------------------------------------------------------------------------------

func _render_weapon_selection() -> void:
	_add_section_title(_content_box, "8 Primary Weapon Categories (8 Loại Vũ Khí Chính)")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_content_box.add_child(grid)

	for w in equipment.owned_weapons:
		var card := _make_card(_rarity_color(w.rarity_tier))
		grid.add_child(card)
		var vb := VBoxContainer.new()
		card.add_child(vb)

		var top := HBoxContainer.new()
		vb.add_child(top)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(36, 36)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = w.data.icon_texture
		top.add_child(icon)

		var title := Label.new()
		title.text = "%s (%s)" % [w.get_display_title(equipment.db.rarities), w.data.vn_name]
		title.add_theme_color_override("font_color", _rarity_color(w.rarity_tier))
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title)

		var desc := Label.new()
		desc.text = w.data.description
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD
		desc.add_theme_font_size_override("font_size", 11)
		vb.add_child(desc)

		var actions := HBoxContainer.new()
		vb.add_child(actions)
		var eq_m := Button.new()
		eq_m.text = "Equip Main"
		eq_m.pressed.connect(func() -> void:
			selected_item = w
			var r: Dictionary = equipment.equip_weapon(w, EquipmentManager.Slot.MAIN_WEAPON)
			_set_status("Equipped %s to Main Weapon." % w.data.display_name if bool(r.get("ok", false)) else "Cannot equip: %s" % str(r.get("reason", "")))
			refresh_ui()
		)
		actions.add_child(eq_m)

		var eq_s := Button.new()
		eq_s.text = "Equip Secondary"
		eq_s.pressed.connect(func() -> void:
			selected_item = w
			var r: Dictionary = equipment.equip_weapon(w, EquipmentManager.Slot.SECONDARY_WEAPON)
			_set_status("Equipped %s to Secondary Weapon." % w.data.display_name if bool(r.get("ok", false)) else "Cannot equip: %s" % str(r.get("reason", "")))
			refresh_ui()
		)
		actions.add_child(eq_s)

		var info_b := Button.new()
		info_b.text = "Inspect / Skills"
		info_b.pressed.connect(func() -> void:
			selected_item = w
			select_tab(2)
		)
		actions.add_child(info_b)


# ------------------------------------------------------------------------------
# TAB 2: WEAPON INFO
# ------------------------------------------------------------------------------

func _render_weapon_info() -> void:
	var w: WeaponInstance = selected_item as WeaponInstance if selected_item is WeaponInstance else equipment.get_main_weapon()
	if w == null or w.data == null:
		_add_section_title(_content_box, "No weapon selected.")
		return
	selected_item = w
	var wd: WeaponData = w.data
	var st: EquipmentStats = equipment.get_item_stats(w)
	var elem: ElementData = equipment.db.get_element(w.element)

	_add_section_title(_content_box, "Weapon Information — %s (%s)" % [w.get_display_title(equipment.db.rarities), wd.vn_name])
	var card := _make_card(_rarity_color(w.rarity_tier))
	_content_box.add_child(card)
	var vb := VBoxContainer.new()
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vb.add_child(hdr)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(48, 48)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = wd.icon_texture
	hdr.add_child(icon)
	var rd: RarityData = equipment.db.get_rarity(w.rarity_tier)
	var hdr_lbl := Label.new()
	hdr_lbl.text = "%s (%s)\nRarity: %s (%s)  |  Enhancement: Lv.%d (+%d Refine)  |  Evolution Stage: %d%s" % [
		wd.display_name, wd.vn_name,
		rd.display_name if rd != null else "Common", rd.vn_name if rd != null else "Phàm Phẩm",
		w.level, w.refinement_level, w.evolution_stage,
		"  |  AWAKENED ★" if w.is_awakened else ""
	]
	hdr_lbl.add_theme_color_override("font_color", _rarity_color(w.rarity_tier))
	hdr.add_child(hdr_lbl)

	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.text = (
		"Category: %s  |  Element: %s (%s)\n" +
		"Attack Cooldown: %.2fs  |  Reach: %.0f px  |  Hitbox: %.0fx%.0f  |  Knockback: %.0f\n" +
		"Combo Steps: %d  |  Mobile Attack: %s\n" +
		"Weapon Skills: %s\n\n" +
		"Computed Stats -> Phys: %.1f | Mag: %.1f | Atk Spd: %+.0f%% | Crit: %.0f%% | Range: +%.0f | Def: %.1f | HP: +%d | Qi: +%.0f\n\n" +
		"Lore: %s"
	) % [
		WeaponData.WeaponCategory.keys()[wd.category],
		elem.display_name if elem != null else "None",
		elem.vn_name if elem != null else "",
		wd.base_cooldown, wd.reach, wd.hitbox_width, wd.hitbox_depth, wd.knockback_force,
		wd.combo_steps, "Yes" if not wd.locks_movement else "Stance-locked",
		", ".join(wd.special_ability_names),
		st.physical_damage, st.magical_damage, st.attack_speed * 100.0, st.crit_chance * 100.0,
		st.attack_range, st.defense, st.hp_bonus, st.max_spiritual_energy,
		wd.description,
	]
	vb.add_child(l)


# ------------------------------------------------------------------------------
# TAB 3: ARTIFACT MANAGEMENT (8 ARTIFACT CATEGORIES)
# ------------------------------------------------------------------------------

func _render_artifact_management() -> void:
	_add_section_title(_content_box, "8 Cultivation Artifact Categories (8 Loại Pháp Bảo)")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_content_box.add_child(grid)

	for a in equipment.owned_artifacts:
		var card := _make_card(_rarity_color(a.rarity_tier))
		grid.add_child(card)
		var vb := VBoxContainer.new()
		card.add_child(vb)

		var top := HBoxContainer.new()
		vb.add_child(top)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(32, 32)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = a.data.icon_texture
		top.add_child(icon)

		var title := Label.new()
		title.text = "%s (%s)" % [a.get_display_title(equipment.db.rarities), a.data.vn_name]
		title.add_theme_color_override("font_color", _rarity_color(a.rarity_tier))
		top.add_child(title)

		var info := Label.new()
		info.autowrap_mode = TextServer.AUTOWRAP_WORD
		info.add_theme_font_size_override("font_size", 11)
		info.text = "Passive: %s\nActive [%s] (%.0f Qi, %.1fs CD): %s" % [
			a.data.passive_description, a.data.active_name, a.data.active_energy_cost, a.data.active_cooldown, a.data.active_description
		]
		vb.add_child(info)

		var btns := HBoxContainer.new()
		vb.add_child(btns)
		for idx in range(5):
			var slot: EquipmentManager.Slot = EquipmentManager.QUICK_ARTIFACT_SLOTS[idx]
			var b := Button.new()
			b.text = "Slot %d" % (idx + 1)
			b.pressed.connect(func() -> void:
				selected_item = a
				var r: Dictionary = equipment.equip_artifact(a, slot)
				_set_status("Assigned %s to Quick-Bar Slot %d." % [a.data.display_name, idx + 1] if bool(r.get("ok", false)) else "Cannot equip: %s" % str(r.get("reason", "")))
				refresh_ui()
			)
			btns.add_child(b)

		var sel_b := Button.new()
		sel_b.text = "Select"
		sel_b.pressed.connect(func() -> void:
			selected_item = a
			_set_status("Selected artifact %s for Enhancement/Evolution/Spirit." % a.data.display_name)
		)
		btns.add_child(sel_b)


# ------------------------------------------------------------------------------
# TAB 4: ENHANCEMENT (LEVELING + SAFE REFINEMENT)
# ------------------------------------------------------------------------------

func _render_enhancement() -> void:
	var item: Object = selected_item if selected_item != null else equipment.get_main_weapon()
	if item == null:
		return
	var tier: RarityData.Tier = item.get("rarity_tier")
	var rd: RarityData = equipment.db.get_rarity(tier)
	var lv: int = int(item.get("level"))
	var ref_lv: int = int(item.get("refinement_level"))
	var lv_cost: int = equipment.enhancer.get_level_up_cost(lv, tier)
	var ref_cost: int = equipment.enhancer.get_refinement_cost(ref_lv, tier)
	var rate: float = equipment.enhancer.get_refinement_success_rate(ref_lv, rd)

	_add_section_title(_content_box, "Enhancement & Refinement — %s" % item.call(&"get_display_title", equipment.db.rarities))
	var card := _make_card(_rarity_color(tier))
	_content_box.add_child(card)
	var vb := VBoxContainer.new()
	card.add_child(vb)

	var lbl := Label.new()
	lbl.text = (
		"Level: %d / %d  (Next Level Cost: %d Materials)\n" +
		"Milestones: Lv.10 (+8%% Skill), Lv.20 (+4%% Crit), Lv.30 (+12%% Elemental), Lv.40 (+20%% Crit Dmg & Awakening)\n\n" +
		"Refinement: +%d / +%d  (Cost: %d Materials | Success Rate: %.0f%% | Safe Failure — Item Never Destroyed)"
	) % [lv, rd.max_level if rd != null else 20, lv_cost, ref_lv, rd.max_refinement if rd != null else 5, ref_cost, rate * 100.0]
	vb.add_child(lbl)

	var row := HBoxContainer.new()
	vb.add_child(row)
	var lv_btn := Button.new()
	lv_btn.text = "Level Up (+1)"
	lv_btn.pressed.connect(func() -> void:
		var r: Dictionary = equipment.level_up_item(item)
		_set_status("Leveled up to Lv.%d!" % int(r.get("new_level", lv)) if bool(r.get("ok", false)) else "Level up failed: %s" % str(r.get("reason", "")))
		refresh_ui()
	)
	row.add_child(lv_btn)

	var ref_btn := Button.new()
	ref_btn.text = "Refine Equipment"
	ref_btn.pressed.connect(func() -> void:
		var r: Dictionary = equipment.refine_item(item)
		if bool(r.get("ok", false)):
			_set_status("Refinement SUCCEEDED (+%d)!" % int(r.get("new_refinement", ref_lv)) if bool(r.get("success", false)) else "Refinement failed safely — equipment preserved at +%d." % int(r.get("new_refinement", ref_lv)))
		else:
			_set_status("Cannot refine: %s" % str(r.get("reason", "")))
		refresh_ui()
	)
	row.add_child(ref_btn)


# ------------------------------------------------------------------------------
# TAB 5: EVOLUTION
# ------------------------------------------------------------------------------

func _render_evolution() -> void:
	var item: Object = selected_item if selected_item != null else equipment.get_main_weapon()
	if item == null:
		return
	var evo: EvolutionData = null
	if item is WeaponInstance:
		evo = equipment.db.get_weapon_evolution((item as WeaponInstance).data.category)
	elif item is ArtifactInstance:
		evo = equipment.db.get_artifact_evolution((item as ArtifactInstance).data.category)
	if evo == null:
		return

	var stage: int = int(item.get("evolution_stage"))
	_add_section_title(_content_box, "Evolution Chain — %s" % item.call(&"get_display_title", equipment.db.rarities))
	var card := _make_card(Color(0.95, 0.78, 0.36))
	_content_box.add_child(card)
	var vb := VBoxContainer.new()
	card.add_child(vb)

	var chain_txt := ""
	for i in range(evo.stage_names.size()):
		var mark: String = " [CURRENT]" if i == stage else (" ✓" if i < stage else "")
		chain_txt += "%d. %s (%s) — Req Lv.%d, Ref +%d, Realm %d, Cost %d%s\n" % [
			i + 1, evo.stage_names[i], evo.stage_vn_names[i],
			evo.stage_required_levels[i], evo.stage_required_refinements[i],
			evo.stage_required_realms[i], evo.stage_material_costs[i], mark
		]
	var lbl := Label.new()
	lbl.text = chain_txt.strip_edges()
	vb.add_child(lbl)

	var btn := Button.new()
	btn.text = "Evolve to Next Stage"
	btn.pressed.connect(func() -> void:
		var r: Dictionary = equipment.evolve_item(item)
		_set_status("Evolved into %s!" % str(r.get("stage_name", "")) if bool(r.get("ok", false)) else "Evolution requirement unmet: %s" % str(r.get("reason", "")))
		refresh_ui()
	)
	vb.add_child(btn)


# ------------------------------------------------------------------------------
# TAB 6: AWAKENING
# ------------------------------------------------------------------------------

func _render_awakening() -> void:
	var item: Object = selected_item if selected_item != null else equipment.get_main_weapon()
	if item == null:
		return
	var evo: EvolutionData = null
	if item is WeaponInstance:
		evo = equipment.db.get_weapon_evolution((item as WeaponInstance).data.category)
	elif item is ArtifactInstance:
		evo = equipment.db.get_artifact_evolution((item as ArtifactInstance).data.category)
	if evo == null:
		return

	var awakened: bool = bool(item.get("is_awakened"))
	_add_section_title(_content_box, "Awakening (Thức Tỉnh) — %s" % item.call(&"get_display_title", equipment.db.rarities))
	var card := _make_card(evo.awakening_aura_color)
	_content_box.add_child(card)
	var vb := VBoxContainer.new()
	card.add_child(vb)

	var lbl := Label.new()
	lbl.text = (
		"Status: %s\n" +
		"Awakening Skill Unlocked: %s\n" +
		"Bonuses: +30%% Base Stat Scaling, +6%% Crit Chance, +15%% Skill Effectiveness, Awakening Aura\n\n" +
		"Requirements: Level %d | Evolution Stage %d | Refinement +%d | Realm %d | Cost %d Materials"
	) % [
		"AWAKENED ★" if awakened else "Dormant",
		evo.awakening_skill_name,
		evo.awakening_required_level, evo.awakening_required_stage,
		evo.awakening_required_refinement, evo.awakening_required_realm, evo.awakening_material_cost
	]
	vb.add_child(lbl)

	var btn := Button.new()
	btn.text = "Awaken True Potential" if not awakened else "Already Awakened ★"
	btn.disabled = awakened
	btn.pressed.connect(func() -> void:
		var r: Dictionary = equipment.awaken_item(item)
		_set_status("AWAKENED! Unlocked %s!" % str(r.get("awakening_skill", "")) if bool(r.get("ok", false)) else "Awakening requirement unmet: %s" % str(r.get("reason", "")))
		refresh_ui()
	)
	vb.add_child(btn)


# ------------------------------------------------------------------------------
# TAB 7: WEAPON SPIRIT
# ------------------------------------------------------------------------------

func _render_weapon_spirit() -> void:
	var item: Object = selected_item if selected_item != null else equipment.get_main_weapon()
	if item == null:
		return
	var sp: WeaponSpiritData = null
	if item is WeaponInstance:
		sp = equipment.db.get_default_spirit_for_weapon((item as WeaponInstance).data.category)
	elif item is ArtifactInstance:
		sp = equipment.db.get_default_spirit_for_artifact((item as ArtifactInstance).data.category)
	if sp == null:
		return

	var sp_lv: int = int(item.get("spirit_level"))
	var bond: int = int(item.get("spirit_bond"))
	var sp_awk: bool = bool(item.get("spirit_awakened"))
	var elem: ElementData = equipment.db.get_element(sp.affinity_element)

	_add_section_title(_content_box, "Weapon & Artifact Spirit (Khí Linh)")
	var card := _make_card(sp.awakening_aura_tint)
	_content_box.add_child(card)
	var vb := VBoxContainer.new()
	card.add_child(vb)

	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	lbl.text = (
		"Spirit: %s — %s\n" +
		"Affinity: %s  |  Spirit Level: %d  |  Bond: %d / 100  |  Awakened: %s (Req Bond %d)\n" +
		"Special Spirit Ability: %s\n" +
		"Spirit Voice: \"%s\"\n" +
		"(Requires Mystic Rarity [Huyền Phẩm] or higher to awaken spirit intelligence.)"
	) % [
		sp.spirit_name, sp.title,
		elem.display_name if elem != null else "Spirit",
		sp_lv, bond, "YES ★" if sp_awk else "No", sp.awakening_bond_required,
		sp.special_ability_name, sp.get_spirit_greeting(sp_awk)
	]
	vb.add_child(lbl)

	var btn := Button.new()
	btn.text = "Nurture Spirit Bond (+25 Bond)"
	btn.pressed.connect(func() -> void:
		var r: Dictionary = equipment.nurture_item_spirit(item, 25)
		_set_status("Spirit Bond reached %d (Lv.%d)!" % [int(r.get("spirit_bond", bond)), int(r.get("spirit_level", sp_lv))] if bool(r.get("ok", false)) else "Cannot nurture spirit: %s" % str(r.get("reason", "")))
		refresh_ui()
	)
	vb.add_child(btn)


# ------------------------------------------------------------------------------
# TAB 8: WEAPON SKILL TREE (12 MODULAR SKILLS PER WEAPON)
# ------------------------------------------------------------------------------

func _render_skill_tree() -> void:
	var w: WeaponInstance = selected_item as WeaponInstance if selected_item is WeaponInstance else equipment.get_main_weapon()
	if w == null or w.data == null:
		return
	var tree: WeaponSkillTree = equipment.db.get_skill_tree(w.data.category)
	if tree == null:
		return

	_add_section_title(_content_box, "%s — %s (%d Skills)" % [tree.tree_name, w.data.display_name, tree.skills.size()])
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	_content_box.add_child(grid)

	for s in tree.skills:
		var rank: int = int(w.unlocked_skills.get(s.skill_id, 0))
		var is_active_sel: bool = w.active_skill_id == s.skill_id
		var card := _make_card(Color(0.45, 0.92, 1.0) if rank > 0 else Color(0.32, 0.36, 0.48))
		grid.add_child(card)
		var vb := VBoxContainer.new()
		card.add_child(vb)

		var type_name: String = WeaponSkillData.SkillType.keys()[s.skill_type]
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "[%s] %s  (Rank %d/%d | Req Lv.%d)%s\n%s" % [
			type_name, s.display_name, rank, s.max_rank, s.required_weapon_level,
			"  [ACTIVE]" if is_active_sel else "", s.description
		]
		vb.add_child(lbl)

		var row := HBoxContainer.new()
		vb.add_child(row)
		var up_btn := Button.new()
		up_btn.text = "Unlock / Upgrade" if rank < s.max_rank else "MAX"
		up_btn.disabled = rank >= s.max_rank
		up_btn.pressed.connect(func() -> void:
			var r: Dictionary = equipment.unlock_weapon_skill(w, s.skill_id)
			_set_status("Upgraded %s to Rank %d!" % [s.display_name, int(r.get("rank", rank))] if bool(r.get("ok", false)) else "Skill locked: %s" % str(r.get("reason", "")))
			refresh_ui()
		)
		row.add_child(up_btn)

		if rank > 0 and s.skill_type in [WeaponSkillData.SkillType.ACTIVE, WeaponSkillData.SkillType.ADVANCED, WeaponSkillData.SkillType.ULTIMATE]:
			var set_b := Button.new()
			set_b.text = "Set Active [K]"
			set_b.pressed.connect(func() -> void:
				w.active_skill_id = s.skill_id
				_set_status("Set active weapon skill to %s." % s.display_name)
				refresh_ui()
			)
			row.add_child(set_b)


# ------------------------------------------------------------------------------
# TAB 9: ELEMENTAL INFO (10 ELEMENTS)
# ------------------------------------------------------------------------------

func _render_elemental_info() -> void:
	_add_section_title(_content_box, "10-Element Cultivation Architecture (Hệ Thống Nguyên Tố)")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_content_box.add_child(grid)

	var order: Array[ElementData.ElementType] = [
		ElementData.ElementType.FIRE, ElementData.ElementType.ICE, ElementData.ElementType.LIGHTNING,
		ElementData.ElementType.WIND, ElementData.ElementType.EARTH, ElementData.ElementType.WATER,
		ElementData.ElementType.LIGHT, ElementData.ElementType.DARK, ElementData.ElementType.SPIRIT,
		ElementData.ElementType.SPACE,
	]
	for et in order:
		var ed: ElementData = equipment.db.get_element(et)
		if ed == null:
			continue
		var card := _make_card(ed.color)
		grid.add_child(card)
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", ed.color)
		var st_name: String = ElementData.StatusEffect.keys()[ed.status_effect]
		var str_e: ElementData = equipment.db.get_element(ed.strong_against)
		var wk_e: ElementData = equipment.db.get_element(ed.weak_against)
		lbl.text = "%s (%s) — Status: %s\nStrong vs: %s  |  Weak vs: %s\n%s" % [
			ed.display_name, ed.vn_name, st_name,
			str_e.display_name if str_e != null else "Balanced",
			wk_e.display_name if wk_e != null else "None",
			ed.description
		]
		card.add_child(lbl)


# ------------------------------------------------------------------------------
# TAB 10: EQUIPMENT COMPARISON
# ------------------------------------------------------------------------------

func _render_comparison() -> void:
	var candidate: Object = selected_item if selected_item != null else (equipment.owned_weapons[1] if equipment.owned_weapons.size() > 1 else null)
	var baseline: Object = equipment.get_main_weapon() if (candidate is WeaponInstance) else equipment.get_slot_item(EquipmentManager.Slot.ARTIFACT_1)

	_add_section_title(_content_box, "Equipment Comparison (So Sánh Trang Bị)")
	if candidate == null:
		return

	var card := _make_card(Color(0.50, 0.85, 1.0))
	_content_box.add_child(card)
	var vb := VBoxContainer.new()
	card.add_child(vb)

	var header := Label.new()
	var c_name: String = candidate.call(&"get_display_title", equipment.db.rarities)
	var b_name: String = baseline.call(&"get_display_title", equipment.db.rarities) if baseline != null else "(Empty Slot)"
	header.text = "Candidate: %s   VS   Equipped: %s" % [c_name, b_name]
	header.add_theme_color_override("font_color", Color(0.98, 0.84, 0.45))
	vb.add_child(header)

	var diff: Dictionary = equipment.compare_items(candidate, baseline)
	var c_dict: Dictionary = equipment.get_item_stats(candidate).to_dictionary()
	var b_dict: Dictionary = equipment.get_item_stats(baseline).to_dictionary()

	for k in diff.keys():
		var delta: float = float(diff[k])
		var row := Label.new()
		row.add_theme_font_size_override("font_size", 12)
		var sign_txt: String = "+%.2f" % delta if delta > 0.0 else ("%.2f" % delta)
		row.text = "%-22s :  %.2f  vs  %.2f   (%s)" % [String(k), float(c_dict[k]), float(b_dict[k]), sign_txt]
		if delta > 0.001:
			row.add_theme_color_override("font_color", Color(0.45, 0.96, 0.56))
		elif delta < -0.001:
			row.add_theme_color_override("font_color", Color(0.96, 0.42, 0.42))
		else:
			row.add_theme_color_override("font_color", Color(0.75, 0.80, 0.86))
		vb.add_child(row)
