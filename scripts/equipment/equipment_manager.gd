class_name EquipmentManager
extends Node
## Complete 8-Slot Cultivation Equipment Manager.
## Manages Main/Secondary weapons, 4 configurable Artifact slots, Spiritual Accessory & Special Artifact,
## owned inventory rosters, duplicate & restriction checks, comparison, progression wrappers, and
## centralized event-driven stat recalculation.

signal equipment_changed()
signal stats_recalculated(total_stats: EquipmentStats)
signal active_weapon_changed(weapon: WeaponInstance)
signal artifact_slots_changed()
signal selected_artifact_changed(slot_index: int, artifact: ArtifactInstance)
signal progression_updated(item: Object, event_name: String)

enum Slot {
	MAIN_WEAPON = 0,
	SECONDARY_WEAPON = 1,
	ARTIFACT_1 = 2,
	ARTIFACT_2 = 3,
	ARTIFACT_3 = 4,
	ARTIFACT_4 = 5,
	SPIRITUAL_ACCESSORY = 6,
	SPECIAL_ARTIFACT = 7,
	ARTIFACT_5 = 8,
}

const SLOT_NAMES: Dictionary = {
	Slot.MAIN_WEAPON: "Main Weapon",
	Slot.SECONDARY_WEAPON: "Secondary Weapon",
	Slot.ARTIFACT_1: "Artifact Slot 1",
	Slot.ARTIFACT_2: "Artifact Slot 2",
	Slot.ARTIFACT_3: "Artifact Slot 3",
	Slot.ARTIFACT_4: "Artifact Slot 4",
	Slot.ARTIFACT_5: "Artifact Slot 5",
	Slot.SPIRITUAL_ACCESSORY: "Spiritual Accessory",
	Slot.SPECIAL_ARTIFACT: "Special Artifact",
}

const QUICK_ARTIFACT_SLOTS: Array[Slot] = [
	Slot.ARTIFACT_1,
	Slot.ARTIFACT_2,
	Slot.ARTIFACT_3,
	Slot.ARTIFACT_4,
	Slot.ARTIFACT_5,
]

## Number of Quick-Bar Artifact Slots (1..5) currently unlocked (configurable for future cultivation progression).
@export_range(1, 5, 1) var unlocked_artifact_slots: int = 5
## Currently selected Quick-Bar Artifact Slot index (0..4). Strictly ONE artifact is active at a time.
var selected_artifact_slot_index: int = 0
## Player cultivation realm level interface (future cultivation progression hook).
@export_range(1, 10, 1) var cultivation_realm: int = 5
## Active cultivation path interface (e.g. "sword_cultivation", "body_cultivation", "elemental_cultivation").
@export var cultivation_path: StringName = &"sword_cultivation"
## Enhancement material balance interface (spirit stones / tempering essence).
@export var enhancement_materials: int = 5000
## Quest / achievement flags interface for future evolution gates.
@export var completed_quest_flags: PackedStringArray = PackedStringArray()

var db: EquipmentDatabase = EquipmentDatabase.new()
var enhancer: WeaponEnhancementSystem = WeaponEnhancementSystem.new()

var owned_weapons: Array[WeaponInstance] = []
var owned_artifacts: Array[ArtifactInstance] = []
var slots: Dictionary = {} # Slot -> WeaponInstance / ArtifactInstance / null

var total_stats: EquipmentStats = EquipmentStats.new()
var active_synergies: Array[CultivationSynergyData] = []
var _is_combat_locked_callback: Callable = Callable()


func _ready() -> void:
	db.ensure_loaded()
	for s in Slot.values():
		slots[s] = null
	_populate_starter_loadout()
	recalculate_stats()


func set_combat_lock_callback(cb: Callable) -> void:
	_is_combat_locked_callback = cb


func is_combat_locked() -> bool:
	return _is_combat_locked_callback.is_valid() and bool(_is_combat_locked_callback.call())


func _populate_starter_loadout() -> void:
	if not owned_weapons.is_empty():
		return
	# Create one instance of every primary weapon category so all 8 categories are immediately playable.
	var cat_order: Array[WeaponData.WeaponCategory] = [
		WeaponData.WeaponCategory.SWORD,
		WeaponData.WeaponCategory.SABER,
		WeaponData.WeaponCategory.SPEAR,
		WeaponData.WeaponCategory.HALBERD,
		WeaponData.WeaponCategory.FIST,
		WeaponData.WeaponCategory.FAN,
		WeaponData.WeaponCategory.STAFF,
		WeaponData.WeaponCategory.SICKLE,
	]
	for idx in range(cat_order.size()):
		var wdata: WeaponData = db.weapons_by_category.get(cat_order[idx], null)
		if wdata != null:
			var inst := WeaponInstance.new(wdata, "starter_w_%d" % idx)
			# Unlock first basic skill & first active skill for starter responsiveness
			var tree: WeaponSkillTree = db.get_skill_tree(wdata.category)
			if tree != null and tree.skills.size() >= 4:
				inst.unlocked_skills[tree.skills[0].skill_id] = 1
				inst.unlocked_skills[tree.skills[3].skill_id] = 1
				inst.active_skill_id = tree.skills[3].skill_id
			owned_weapons.append(inst)

	# Create one instance of every artifact category so all 8 categories are available.
	var art_order: Array[ArtifactData.ArtifactCategory] = [
		ArtifactData.ArtifactCategory.JADE_PENDANT,
		ArtifactData.ArtifactCategory.MYSTICAL_MIRROR,
		ArtifactData.ArtifactCategory.FLYING_SWORDS,
		ArtifactData.ArtifactCategory.MAGICAL_PAGODA,
		ArtifactData.ArtifactCategory.SPIRITUAL_GOURD,
		ArtifactData.ArtifactCategory.TALISMANS,
		ArtifactData.ArtifactCategory.SPIRITUAL_BELL,
		ArtifactData.ArtifactCategory.MAGICAL_WHEEL,
	]
	for idx in range(art_order.size()):
		var adata: ArtifactData = db.artifacts_by_category.get(art_order[idx], null)
		if adata != null:
			owned_artifacts.append(ArtifactInstance.new(adata, "starter_a_%d" % idx))

	# Default equipped setup:
	# Main Weapon: Azure Cloud Sword | Secondary: Azure Gale Folding Fan
	# 5 Quick-Bar Artifact Slots: Jade Pendant, Mystical Mirror, Flying Swords, Magical Pagoda, Magical Wheel
	if owned_weapons.size() > 0:
		slots[Slot.MAIN_WEAPON] = owned_weapons[0]
	if owned_weapons.size() > 5:
		slots[Slot.SECONDARY_WEAPON] = owned_weapons[5]
	if owned_artifacts.size() >= 8:
		slots[Slot.ARTIFACT_1] = owned_artifacts[0] # Jade Pendant
		slots[Slot.ARTIFACT_2] = owned_artifacts[1] # Mystical Mirror
		slots[Slot.ARTIFACT_3] = owned_artifacts[2] # Flying Swords
		slots[Slot.ARTIFACT_4] = owned_artifacts[3] # Magical Pagoda
		slots[Slot.ARTIFACT_5] = owned_artifacts[7] # Magical Wheel
	selected_artifact_slot_index = 0


# ------------------------------------------------------------------------------
# SLOT ACCESSORS
# ------------------------------------------------------------------------------

func get_main_weapon() -> WeaponInstance:
	return slots.get(Slot.MAIN_WEAPON, null) as WeaponInstance


func get_secondary_weapon() -> WeaponInstance:
	return slots.get(Slot.SECONDARY_WEAPON, null) as WeaponInstance


func get_slot_item(slot: Slot) -> Object:
	return slots.get(slot, null)


func get_equipped_artifacts() -> Array[ArtifactInstance]:
	var result: Array[ArtifactInstance] = []
	var art_slots: Array[Slot] = [
		Slot.ARTIFACT_1,
		Slot.ARTIFACT_2,
		Slot.ARTIFACT_3,
		Slot.ARTIFACT_4,
		Slot.ARTIFACT_5,
		Slot.SPIRITUAL_ACCESSORY,
		Slot.SPECIAL_ARTIFACT,
	]
	for s in art_slots:
		if not is_slot_unlocked(s):
			continue
		var item: Object = slots.get(s, null)
		if item is ArtifactInstance:
			result.append(item as ArtifactInstance)
	return result


func get_quick_slot_artifact(quick_index: int) -> ArtifactInstance:
	if quick_index < 0 or quick_index >= QUICK_ARTIFACT_SLOTS.size():
		return null
	var slot: Slot = QUICK_ARTIFACT_SLOTS[quick_index]
	if not is_slot_unlocked(slot):
		return null
	return slots.get(slot, null) as ArtifactInstance


func get_selected_artifact() -> ArtifactInstance:
	return get_quick_slot_artifact(selected_artifact_slot_index)


func select_artifact_slot(quick_index: int) -> Dictionary:
	if quick_index < 0 or quick_index >= QUICK_ARTIFACT_SLOTS.size():
		return {"ok": false, "reason": "invalid_slot_index"}
	var slot: Slot = QUICK_ARTIFACT_SLOTS[quick_index]
	if not is_slot_unlocked(slot):
		return {"ok": false, "reason": "slot_locked"}
	selected_artifact_slot_index = quick_index
	recalculate_stats()
	var selected: ArtifactInstance = get_selected_artifact()
	selected_artifact_changed.emit(selected_artifact_slot_index, selected)
	equipment_changed.emit()
	return {"ok": true, "slot_index": selected_artifact_slot_index, "artifact": selected}


func get_active_artifact_slots() -> Array[Slot]:
	var out: Array[Slot] = []
	for i in range(mini(unlocked_artifact_slots, QUICK_ARTIFACT_SLOTS.size())):
		out.append(QUICK_ARTIFACT_SLOTS[i])
	return out


func is_slot_unlocked(slot: Slot) -> bool:
	match slot:
		Slot.ARTIFACT_1:
			return unlocked_artifact_slots >= 1
		Slot.ARTIFACT_2:
			return unlocked_artifact_slots >= 2
		Slot.ARTIFACT_3:
			return unlocked_artifact_slots >= 3
		Slot.ARTIFACT_4:
			return unlocked_artifact_slots >= 4
		Slot.ARTIFACT_5:
			return unlocked_artifact_slots >= 5
		_:
			return true


func is_weapon_slot(slot: Slot) -> bool:
	return slot == Slot.MAIN_WEAPON or slot == Slot.SECONDARY_WEAPON


func find_equipped_slot(item: Object) -> int:
	if item == null:
		return -1
	for s in slots.keys():
		if slots[s] == item:
			return int(s)
	return -1


# ------------------------------------------------------------------------------
# EQUIP / UNEQUIP / SWITCH (WITH DUPLICATE & RESTRICTION VALIDATION)
# ------------------------------------------------------------------------------

func equip_weapon(weapon: WeaponInstance, slot: Slot = Slot.MAIN_WEAPON) -> Dictionary:
	if weapon == null or weapon.data == null:
		return {"ok": false, "reason": "invalid_weapon"}
	if not is_weapon_slot(slot):
		return {"ok": false, "reason": "invalid_slot_type"}
	if slot == Slot.MAIN_WEAPON and is_combat_locked():
		return {"ok": false, "reason": "combat_action_in_progress"}
	if cultivation_realm < weapon.data.required_realm_level:
		return {"ok": false, "reason": "realm_requirement_not_met"}

	# Prevent duplicate equip across main/secondary slots
	var other_slot: Slot = Slot.SECONDARY_WEAPON if slot == Slot.MAIN_WEAPON else Slot.MAIN_WEAPON
	if slots[other_slot] == weapon:
		return {"ok": false, "reason": "duplicate_equipment"}

	if not owned_weapons.has(weapon):
		owned_weapons.append(weapon)

	slots[slot] = weapon
	recalculate_stats()
	if slot == Slot.MAIN_WEAPON:
		active_weapon_changed.emit(weapon)
	equipment_changed.emit()
	return {"ok": true, "slot": slot}


func equip_artifact(artifact: ArtifactInstance, slot: Slot = Slot.ARTIFACT_1) -> Dictionary:
	if artifact == null or artifact.data == null:
		return {"ok": false, "reason": "invalid_artifact"}
	if is_weapon_slot(slot):
		return {"ok": false, "reason": "invalid_slot_type"}
	if not is_slot_unlocked(slot):
		return {"ok": false, "reason": "slot_locked"}
	if cultivation_realm < artifact.data.required_realm_level:
		return {"ok": false, "reason": "realm_requirement_not_met"}
	if artifact.data.allowed_special_slot_only and slot != Slot.SPECIAL_ARTIFACT:
		return {"ok": false, "reason": "special_slot_required"}

	# Duplicate validation: forbid equipping same artifact instance or same artifact category twice
	for s in slots.keys():
		if s == slot:
			continue
		var existing: Object = slots[s]
		if existing is ArtifactInstance:
			var ea: ArtifactInstance = existing
			if ea == artifact or ea.instance_id == artifact.instance_id:
				return {"ok": false, "reason": "duplicate_equipment"}
			if ea.data != null and ea.data.category == artifact.data.category:
				return {"ok": false, "reason": "duplicate_artifact_category"}

	if not owned_artifacts.has(artifact):
		owned_artifacts.append(artifact)

	slots[slot] = artifact
	recalculate_stats()
	artifact_slots_changed.emit()
	equipment_changed.emit()
	return {"ok": true, "slot": slot}


func unequip_slot(slot: Slot) -> Dictionary:
	if slots.get(slot, null) == null:
		return {"ok": false, "reason": "slot_already_empty"}
	if slot == Slot.MAIN_WEAPON and is_combat_locked():
		return {"ok": false, "reason": "combat_action_in_progress"}

	var removed: Object = slots[slot]
	slots[slot] = null
	recalculate_stats()
	if slot == Slot.MAIN_WEAPON:
		active_weapon_changed.emit(null)
	elif not is_weapon_slot(slot):
		artifact_slots_changed.emit()
	equipment_changed.emit()
	return {"ok": true, "removed": removed}


func switch_weapons() -> Dictionary:
	if is_combat_locked():
		return {"ok": false, "reason": "combat_action_in_progress"}
	var main_w: WeaponInstance = get_main_weapon()
	var sec_w: WeaponInstance = get_secondary_weapon()
	if sec_w == null:
		return {"ok": false, "reason": "no_secondary_weapon"}
	slots[Slot.MAIN_WEAPON] = sec_w
	slots[Slot.SECONDARY_WEAPON] = main_w
	recalculate_stats()
	active_weapon_changed.emit(sec_w)
	equipment_changed.emit()
	return {"ok": true, "active_weapon": sec_w}


# ------------------------------------------------------------------------------
# STATS, COMPARISON, SYNERGIES, COMBINATIONS
# ------------------------------------------------------------------------------

func recalculate_stats() -> EquipmentStats:
	db.ensure_loaded()
	# Strictly ONE selected active artifact contributes active combat stats at any time (never 5 simultaneous).
	var active_arts: Array[ArtifactInstance] = []
	var sel: ArtifactInstance = get_selected_artifact()
	if sel != null:
		active_arts.append(sel)
	total_stats = EquipmentStatCalculator.calculate_total_stats(
		get_main_weapon(),
		active_arts,
		db,
		cultivation_path,
		active_synergies
	)
	stats_recalculated.emit(total_stats)
	return total_stats


func get_item_stats(item: Object) -> EquipmentStats:
	db.ensure_loaded()
	if item is WeaponInstance:
		var w: WeaponInstance = item
		var sp: WeaponSpiritData = db.spirits.get(w.spirit_id, null) if w.spirit_id != &"" else null
		var tree: WeaponSkillTree = db.get_skill_tree(w.data.category) if w.data != null else null
		return w.compute_stats(db.get_rarity(w.rarity_tier), sp, tree)
	if item is ArtifactInstance:
		var a: ArtifactInstance = item
		var sp: WeaponSpiritData = db.spirits.get(a.spirit_id, null) if a.spirit_id != &"" else null
		return a.compute_passive_stats(db.get_rarity(a.rarity_tier), sp)
	return EquipmentStats.new()


func compare_items(candidate: Object, equipped: Object) -> Dictionary:
	var a: EquipmentStats = get_item_stats(candidate)
	var b: EquipmentStats = get_item_stats(equipped)
	return a.diff_against(b)


func get_unlocked_combinations() -> Array[CombinationData]:
	db.ensure_loaded()
	var out: Array[CombinationData] = []
	var main_w: WeaponInstance = get_main_weapon()
	var active_arts: Array[ArtifactInstance] = []
	var sel: ArtifactInstance = get_selected_artifact()
	if sel != null:
		active_arts.append(sel)
	for c in db.combinations:
		if c != null and c.is_unlocked_for(main_w, active_arts):
			out.append(c)
	return out


# ------------------------------------------------------------------------------
# PROGRESSION WRAPPERS (LEVEL, REFINE, EVOLVE, AWAKEN, SPIRIT, SKILL TREE)
# ------------------------------------------------------------------------------

func level_up_item(item: Object) -> Dictionary:
	db.ensure_loaded()
	var res: Dictionary
	if item is WeaponInstance:
		res = enhancer.level_up_weapon(item as WeaponInstance, db.rarities, enhancement_materials)
	elif item is ArtifactInstance:
		res = enhancer.level_up_artifact(item as ArtifactInstance, db.rarities, enhancement_materials)
	else:
		return {"ok": false, "reason": "invalid_item"}
	if bool(res.get("ok", false)):
		enhancement_materials = maxi(enhancement_materials - int(res.get("cost", 0)), 0)
		recalculate_stats()
		progression_updated.emit(item, "level_up")
	return res


func refine_item(item: Object, roll_override: float = -1.0) -> Dictionary:
	db.ensure_loaded()
	var res: Dictionary = enhancer.refine_item(item, db.rarities, enhancement_materials, roll_override)
	if bool(res.get("ok", false)):
		enhancement_materials = maxi(enhancement_materials - int(res.get("cost", 0)), 0)
		recalculate_stats()
		progression_updated.emit(item, "refine")
	return res


func evolve_item(item: Object) -> Dictionary:
	db.ensure_loaded()
	var evo: EvolutionData = null
	if item is WeaponInstance and (item as WeaponInstance).data != null:
		evo = db.get_weapon_evolution((item as WeaponInstance).data.category)
	elif item is ArtifactInstance and (item as ArtifactInstance).data != null:
		evo = db.get_artifact_evolution((item as ArtifactInstance).data.category)
	var res: Dictionary = enhancer.evolve_item(item, evo, cultivation_realm, enhancement_materials, completed_quest_flags)
	if bool(res.get("ok", false)):
		enhancement_materials = maxi(enhancement_materials - int(res.get("cost", 0)), 0)
		recalculate_stats()
		progression_updated.emit(item, "evolve")
	return res


func awaken_item(item: Object) -> Dictionary:
	db.ensure_loaded()
	var evo: EvolutionData = null
	if item is WeaponInstance and (item as WeaponInstance).data != null:
		evo = db.get_weapon_evolution((item as WeaponInstance).data.category)
	elif item is ArtifactInstance and (item as ArtifactInstance).data != null:
		evo = db.get_artifact_evolution((item as ArtifactInstance).data.category)
	var res: Dictionary = enhancer.awaken_item(item, evo, cultivation_realm, enhancement_materials)
	if bool(res.get("ok", false)):
		enhancement_materials = maxi(enhancement_materials - int(res.get("cost", 0)), 0)
		recalculate_stats()
		progression_updated.emit(item, "awaken")
	return res


func nurture_item_spirit(item: Object, bond_gain: int = 25) -> Dictionary:
	db.ensure_loaded()
	var sp: WeaponSpiritData = null
	if item is WeaponInstance and (item as WeaponInstance).data != null:
		sp = db.get_default_spirit_for_weapon((item as WeaponInstance).data.category)
	elif item is ArtifactInstance and (item as ArtifactInstance).data != null:
		sp = db.get_default_spirit_for_artifact((item as ArtifactInstance).data.category)
	var res: Dictionary = enhancer.nurture_spirit(item, sp, bond_gain)
	if bool(res.get("ok", false)):
		recalculate_stats()
		progression_updated.emit(item, "spirit")
	return res


func unlock_weapon_skill(weapon: WeaponInstance, skill_id: StringName) -> Dictionary:
	db.ensure_loaded()
	if weapon == null or weapon.data == null:
		return {"ok": false, "reason": "invalid_weapon"}
	var tree: WeaponSkillTree = db.get_skill_tree(weapon.data.category)
	if tree == null:
		return {"ok": false, "reason": "missing_skill_tree"}
	var res: Dictionary = tree.unlock_or_upgrade_skill(weapon, skill_id)
	if bool(res.get("ok", false)):
		recalculate_stats()
		progression_updated.emit(weapon, "skill_unlock")
	return res


func find_weapon_by_category(cat: WeaponData.WeaponCategory) -> WeaponInstance:
	for w in owned_weapons:
		if w != null and w.data != null and w.data.category == cat:
			return w
	return null


func find_artifact_by_category(cat: ArtifactData.ArtifactCategory) -> ArtifactInstance:
	for a in owned_artifacts:
		if a != null and a.data != null and a.data.category == cat:
			return a
	return null


# ------------------------------------------------------------------------------
# SERIALIZATION INTERFACE (CALLED BY VERSIONED SAVE SYSTEM)
# ------------------------------------------------------------------------------

func serialize_state() -> Dictionary:
	var w_list: Array = []
	for w in owned_weapons:
		w_list.append(w.serialize())
	var a_list: Array = []
	for a in owned_artifacts:
		a_list.append(a.serialize())
	var slot_map: Dictionary = {}
	for s in slots.keys():
		var item: Object = slots[s]
		slot_map[str(int(s))] = str(item.get("instance_id")) if item != null else ""
	return {
		"unlocked_artifact_slots": unlocked_artifact_slots,
		"selected_artifact_slot_index": selected_artifact_slot_index,
		"cultivation_realm": cultivation_realm,
		"cultivation_path": String(cultivation_path),
		"enhancement_materials": enhancement_materials,
		"owned_weapons": w_list,
		"owned_artifacts": a_list,
		"slots": slot_map,
	}


func deserialize_state(data: Dictionary) -> void:
	db.ensure_loaded()
	unlocked_artifact_slots = clampi(int(data.get("unlocked_artifact_slots", 5)), 1, 5)
	selected_artifact_slot_index = clampi(int(data.get("selected_artifact_slot_index", 0)), 0, 4)
	cultivation_realm = clampi(int(data.get("cultivation_realm", 5)), 1, 10)
	cultivation_path = StringName(str(data.get("cultivation_path", "sword_cultivation")))
	enhancement_materials = maxi(int(data.get("enhancement_materials", 5000)), 0)

	owned_weapons.clear()
	owned_artifacts.clear()
	var id_lookup: Dictionary = {}

	var raw_w: Variant = data.get("owned_weapons", [])
	if raw_w is Array:
		for entry in raw_w:
			if entry is Dictionary:
				var wi := WeaponInstance.deserialize(entry as Dictionary, db.weapons)
				owned_weapons.append(wi)
				id_lookup[wi.instance_id] = wi

	var raw_a: Variant = data.get("owned_artifacts", [])
	if raw_a is Array:
		for entry in raw_a:
			if entry is Dictionary:
				var ai := ArtifactInstance.deserialize(entry as Dictionary, db.artifacts)
				owned_artifacts.append(ai)
				id_lookup[ai.instance_id] = ai

	for s in Slot.values():
		slots[s] = null

	if owned_weapons.is_empty() and owned_artifacts.is_empty():
		_populate_starter_loadout()
	else:
		var raw_slots: Variant = data.get("slots", {})
		if raw_slots is Dictionary:
			for s_key in (raw_slots as Dictionary).keys():
				var s_int: int = int(str(s_key))
				if not slots.has(s_int):
					continue
				var iid: String = str(raw_slots[s_key])
				if iid != "" and id_lookup.has(iid):
					slots[s_int] = id_lookup[iid]

	recalculate_stats()
	active_weapon_changed.emit(get_main_weapon())
	artifact_slots_changed.emit()
	selected_artifact_changed.emit(selected_artifact_slot_index, get_selected_artifact())
	equipment_changed.emit()
