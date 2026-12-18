class_name WeaponInstance
extends RefCounted
## Runtime instance of an owned weapon carrying independent progression, spirit, skills, and evolution state.

var instance_id: String = ""
var data: WeaponData
var rarity_tier: RarityData.Tier = RarityData.Tier.COMMON
var element: ElementData.ElementType = ElementData.ElementType.SPIRIT

var level: int = 1
var refinement_level: int = 0
var evolution_stage: int = 0
var is_awakened: bool = false

# Weapon Spirit progression
var spirit_id: StringName = &""
var spirit_level: int = 0
var spirit_bond: int = 0
var spirit_awakened: bool = false

# Unlocked skill IDs -> skill upgrade level (1..5)
var unlocked_skills: Dictionary = {}
var active_skill_id: StringName = &""


func _init(p_data: WeaponData = null, p_instance_id: String = "") -> void:
	data = p_data
	if p_data != null:
		rarity_tier = p_data.base_rarity
		element = p_data.element
		instance_id = p_instance_id if p_instance_id != "" else "%s_%d" % [String(p_data.weapon_id), Time.get_ticks_usec()]
	else:
		instance_id = p_instance_id


func get_display_title(rarity_db: Dictionary = {}) -> String:
	var base_name: String = data.display_name if data != null else "Unknown Weapon"
	var prefix: String = ""
	if rarity_db.has(rarity_tier):
		var rd: RarityData = rarity_db[rarity_tier]
		prefix = "[%s] " % rd.vn_name
	var ref_txt: String = " +%d" % refinement_level if refinement_level > 0 else ""
	var awk_txt: String = " ★" if is_awakened else ""
	return "%s%s Lv.%d%s%s" % [prefix, base_name, level, ref_txt, awk_txt]


## Computes total EquipmentStats for this weapon instance (base + level + rarity + refinement + evolution + awakening + spirit + passive skills).
func compute_stats(rarity_data: RarityData = null, spirit_data: Resource = null, skill_tree: Resource = null) -> EquipmentStats:
	var total := EquipmentStats.new()
	if data == null:
		return total

	var rarity_mult: float = rarity_data.stat_multiplier if rarity_data != null else 1.0
	var evo_mult: float = 1.0 + float(evolution_stage) * 0.22
	var ref_mult: float = 1.0 + float(refinement_level) * data.refinement_bonus_ratio
	var awk_mult: float = 1.30 if is_awakened else 1.0
	var combined_mult: float = rarity_mult * evo_mult * ref_mult * awk_mult

	if data.base_stats != null:
		total.add_from(data.base_stats, combined_mult)
	if data.growth_per_level != null and level > 1:
		total.add_from(data.growth_per_level, float(level - 1) * rarity_mult * evo_mult)

	# Level milestones (Lv 10, 20, 30, 40)
	if level >= 10:
		total.skill_effectiveness += 0.08
	if level >= 20:
		total.crit_chance += 0.04
	if level >= 30:
		total.elemental_damage += 0.12
	if level >= 40:
		total.crit_damage += 0.20

	# Awakening flat combat bonus
	if is_awakened:
		total.crit_chance += 0.06
		total.skill_effectiveness += 0.15

	# Weapon Spirit passive bonuses
	if spirit_data != null and spirit_level > 0:
		if spirit_data.get("passive_bonus") is EquipmentStats:
			var sp_scale: float = (1.0 + float(spirit_level - 1) * 0.15) * (1.35 if spirit_awakened else 1.0)
			total.add_from(spirit_data.get("passive_bonus"), sp_scale)

	# Passive skill bonuses from unlocked weapon skills
	if skill_tree != null and skill_tree.has_method(&"apply_passive_bonuses"):
		skill_tree.call(&"apply_passive_bonuses", unlocked_skills, total)

	total.clamp_safe_caps()
	return total


func serialize() -> Dictionary:
	var skills_ser: Dictionary = {}
	for k in unlocked_skills.keys():
		skills_ser[String(k)] = int(unlocked_skills[k])
	return {
		"instance_id": instance_id,
		"weapon_id": String(data.weapon_id) if data != null else "",
		"rarity_tier": int(rarity_tier),
		"element": int(element),
		"level": level,
		"refinement_level": refinement_level,
		"evolution_stage": evolution_stage,
		"is_awakened": is_awakened,
		"spirit_id": String(spirit_id),
		"spirit_level": spirit_level,
		"spirit_bond": spirit_bond,
		"spirit_awakened": spirit_awakened,
		"unlocked_skills": skills_ser,
		"active_skill_id": String(active_skill_id),
	}


static func deserialize(dict: Dictionary, weapon_lookup: Dictionary) -> WeaponInstance:
	var wid := StringName(str(dict.get("weapon_id", "sword_ordinary")))
	var wdata: WeaponData = weapon_lookup.get(wid, null)
	if wdata == null and not weapon_lookup.is_empty():
		wdata = weapon_lookup.values()[0]
	var inst := WeaponInstance.new(wdata, str(dict.get("instance_id", "")))
	inst.rarity_tier = clampi(int(dict.get("rarity_tier", int(wdata.base_rarity) if wdata != null else 0)), 0, 6) as RarityData.Tier
	inst.element = clampi(int(dict.get("element", int(wdata.element) if wdata != null else 0)), 0, 10) as ElementData.ElementType
	inst.level = maxi(int(dict.get("level", 1)), 1)
	inst.refinement_level = maxi(int(dict.get("refinement_level", 0)), 0)
	inst.evolution_stage = maxi(int(dict.get("evolution_stage", 0)), 0)
	inst.is_awakened = bool(dict.get("is_awakened", false))
	inst.spirit_id = StringName(str(dict.get("spirit_id", "")))
	inst.spirit_level = maxi(int(dict.get("spirit_level", 0)), 0)
	inst.spirit_bond = clampi(int(dict.get("spirit_bond", 0)), 0, 100)
	inst.spirit_awakened = bool(dict.get("spirit_awakened", false))
	inst.active_skill_id = StringName(str(dict.get("active_skill_id", "")))
	var raw_skills: Variant = dict.get("unlocked_skills", {})
	if raw_skills is Dictionary:
		for k in (raw_skills as Dictionary).keys():
			inst.unlocked_skills[StringName(str(k))] = maxi(int(raw_skills[k]), 1)
	return inst
