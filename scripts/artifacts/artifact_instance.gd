class_name ArtifactInstance
extends RefCounted
## Runtime instance of an owned Artifact carrying level, refinement, evolution, awakening, and spirit state.

var instance_id: String = ""
var data: ArtifactData
var rarity_tier: RarityData.Tier = RarityData.Tier.SPIRIT
var element: ElementData.ElementType = ElementData.ElementType.SPIRIT

var level: int = 1
var refinement_level: int = 0
var evolution_stage: int = 0
var is_awakened: bool = false

var spirit_id: StringName = &""
var spirit_level: int = 0
var spirit_bond: int = 0
var spirit_awakened: bool = false


func _init(p_data: ArtifactData = null, p_instance_id: String = "") -> void:
	data = p_data
	if p_data != null:
		rarity_tier = p_data.base_rarity
		element = p_data.element
		instance_id = p_instance_id if p_instance_id != "" else "%s_%d" % [String(p_data.artifact_id), Time.get_ticks_usec()]
	else:
		instance_id = p_instance_id


func get_display_title(rarity_db: Dictionary = {}) -> String:
	var base_name: String = data.display_name if data != null else "Unknown Artifact"
	var prefix: String = ""
	if rarity_db.has(rarity_tier):
		prefix = "[%s] " % (rarity_db[rarity_tier] as RarityData).vn_name
	var ref_txt: String = " +%d" % refinement_level if refinement_level > 0 else ""
	var awk_txt: String = " ★" if is_awakened else ""
	return "%s%s Lv.%d%s%s" % [prefix, base_name, level, ref_txt, awk_txt]


func compute_passive_stats(rarity_data: RarityData = null, spirit_data: Resource = null) -> EquipmentStats:
	var total := EquipmentStats.new()
	if data == null:
		return total

	var rarity_mult: float = rarity_data.stat_multiplier if rarity_data != null else 1.0
	var evo_mult: float = 1.0 + float(evolution_stage) * 0.20
	var ref_mult: float = 1.0 + float(refinement_level) * 0.06
	var awk_mult: float = 1.25 if is_awakened else 1.0
	var combined: float = rarity_mult * evo_mult * ref_mult * awk_mult

	if data.passive_stats != null:
		total.add_from(data.passive_stats, combined)
	if data.growth_per_level != null and level > 1:
		total.add_from(data.growth_per_level, float(level - 1) * rarity_mult)

	if spirit_data != null and spirit_level > 0:
		if spirit_data.get("passive_bonus") is EquipmentStats:
			var sp_scale: float = (1.0 + float(spirit_level - 1) * 0.14) * (1.30 if spirit_awakened else 1.0)
			total.add_from(spirit_data.get("passive_bonus"), sp_scale)

	total.clamp_safe_caps()
	return total


func get_effective_active_power(rarity_data: RarityData = null) -> float:
	if data == null:
		return 0.0
	var rarity_mult: float = rarity_data.stat_multiplier if rarity_data != null else 1.0
	return data.active_power * rarity_mult * (1.0 + float(level - 1) * 0.05 + float(refinement_level) * 0.06 + float(evolution_stage) * 0.25) * (1.3 if is_awakened else 1.0)


func serialize() -> Dictionary:
	return {
		"instance_id": instance_id,
		"artifact_id": String(data.artifact_id) if data != null else "",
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
	}


static func deserialize(dict: Dictionary, artifact_lookup: Dictionary) -> ArtifactInstance:
	var aid := StringName(str(dict.get("artifact_id", "artifact_jade_pendant")))
	var adata: ArtifactData = artifact_lookup.get(aid, null)
	if adata == null and not artifact_lookup.is_empty():
		adata = artifact_lookup.values()[0]
	var inst := ArtifactInstance.new(adata, str(dict.get("instance_id", "")))
	inst.rarity_tier = clampi(int(dict.get("rarity_tier", int(adata.base_rarity) if adata != null else 1)), 0, 6) as RarityData.Tier
	inst.element = clampi(int(dict.get("element", int(adata.element) if adata != null else 0)), 0, 10) as ElementData.ElementType
	inst.level = maxi(int(dict.get("level", 1)), 1)
	inst.refinement_level = maxi(int(dict.get("refinement_level", 0)), 0)
	inst.evolution_stage = maxi(int(dict.get("evolution_stage", 0)), 0)
	inst.is_awakened = bool(dict.get("is_awakened", false))
	inst.spirit_id = StringName(str(dict.get("spirit_id", "")))
	inst.spirit_level = maxi(int(dict.get("spirit_level", 0)), 0)
	inst.spirit_bond = clampi(int(dict.get("spirit_bond", 0)), 0, 100)
	inst.spirit_awakened = bool(dict.get("spirit_awakened", false))
	return inst
