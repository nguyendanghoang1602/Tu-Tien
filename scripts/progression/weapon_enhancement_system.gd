class_name WeaponEnhancementSystem
extends RefCounted
## Modular leveling, refinement, evolution, awakening, and weapon spirit advancement engine.
## Deterministic material cost calculations; safe refinement failure never destroys equipment.

signal weapon_leveled_up(item: Object, new_level: int)
signal item_refined(item: Object, success: bool, new_refinement: int)
signal item_evolved(item: Object, new_stage: int, new_rarity: RarityData.Tier)
signal item_awakened(item: Object)
signal spirit_bonded(item: Object, spirit_level: int, bond: int, awakened: bool)


## Computes balanced spirit stone / material cost for next level (non-grind curve).
func get_level_up_cost(current_level: int, rarity_tier: RarityData.Tier) -> int:
	return int(roundf((25.0 + float(current_level) * 12.0) * (1.0 + float(rarity_tier) * 0.25)))


func get_refinement_cost(current_refinement: int, rarity_tier: RarityData.Tier) -> int:
	return int(roundf((40.0 + float(current_refinement) * 30.0) * (1.0 + float(rarity_tier) * 0.30)))


func get_refinement_success_rate(current_refinement: int, rarity: RarityData) -> float:
	var base_rate: float = rarity.refinement_base_success_rate if rarity != null else 0.90
	return clampf(base_rate - float(current_refinement) * 0.05, 0.35, 1.0)


func level_up_weapon(weapon: WeaponInstance, rarity_db: Dictionary, available_materials: int = 999999) -> Dictionary:
	if weapon == null or weapon.data == null:
		return {"ok": false, "reason": "invalid_weapon"}
	var rarity: RarityData = rarity_db.get(weapon.rarity_tier, null)
	var max_lv: int = rarity.max_level if rarity != null else 20
	if weapon.level >= max_lv:
		return {"ok": false, "reason": "max_level_reached", "max_level": max_lv}

	var cost: int = get_level_up_cost(weapon.level, weapon.rarity_tier)
	if available_materials < cost:
		return {"ok": false, "reason": "insufficient_materials", "cost": cost}

	weapon.level += 1
	weapon_leveled_up.emit(weapon, weapon.level)
	return {"ok": true, "new_level": weapon.level, "cost": cost, "milestone": weapon.level in [10, 20, 30, 40]}


func level_up_artifact(artifact: ArtifactInstance, rarity_db: Dictionary, available_materials: int = 999999) -> Dictionary:
	if artifact == null or artifact.data == null:
		return {"ok": false, "reason": "invalid_artifact"}
	var rarity: RarityData = rarity_db.get(artifact.rarity_tier, null)
	var max_lv: int = rarity.max_level if rarity != null else 20
	if artifact.level >= max_lv:
		return {"ok": false, "reason": "max_level_reached", "max_level": max_lv}

	var cost: int = get_level_up_cost(artifact.level, artifact.rarity_tier)
	if available_materials < cost:
		return {"ok": false, "reason": "insufficient_materials", "cost": cost}

	artifact.level += 1
	weapon_leveled_up.emit(artifact, artifact.level)
	return {"ok": true, "new_level": artifact.level, "cost": cost}


## Refines a WeaponInstance or ArtifactInstance.
## Pass `roll_override` in [0.0, 1.0] for deterministic testing of both success & safe failure paths.
func refine_item(item: Object, rarity_db: Dictionary, available_materials: int = 999999, roll_override: float = -1.0) -> Dictionary:
	if item == null:
		return {"ok": false, "reason": "invalid_item"}
	var tier: RarityData.Tier = item.get("rarity_tier")
	var cur_ref: int = int(item.get("refinement_level"))
	var rarity: RarityData = rarity_db.get(tier, null)
	var max_ref: int = rarity.max_refinement if rarity != null else 5
	if cur_ref >= max_ref:
		return {"ok": false, "reason": "max_refinement_reached", "max_refinement": max_ref}

	var cost: int = get_refinement_cost(cur_ref, tier)
	if available_materials < cost:
		return {"ok": false, "reason": "insufficient_materials", "cost": cost}

	var rate: float = get_refinement_success_rate(cur_ref, rarity)
	var roll: float = roll_override if roll_override >= 0.0 else randf()
	var succeeded: bool = roll <= rate
	if succeeded:
		item.set("refinement_level", cur_ref + 1)
	# Safe failure: refinement level NEVER drops and item is NEVER destroyed!
	item_refined.emit(item, succeeded, int(item.get("refinement_level")))
	return {
		"ok": true,
		"success": succeeded,
		"new_refinement": int(item.get("refinement_level")),
		"rate": rate,
		"cost": cost,
	}


func evolve_item(
	item: Object,
	evo: EvolutionData,
	cultivation_realm: int = 5,
	available_materials: int = 999999,
	completed_flags: PackedStringArray = PackedStringArray()
) -> Dictionary:
	if item == null or evo == null:
		return {"ok": false, "reason": "invalid_evolution"}
	var cur_stage: int = int(item.get("evolution_stage"))
	var next_stage: int = cur_stage + 1
	if next_stage > evo.get_max_stage():
		return {"ok": false, "reason": "max_evolution_reached"}

	var req_lv: int = evo.stage_required_levels[next_stage] if next_stage < evo.stage_required_levels.size() else 10
	var req_ref: int = evo.stage_required_refinements[next_stage] if next_stage < evo.stage_required_refinements.size() else 0
	var req_realm: int = evo.stage_required_realms[next_stage] if next_stage < evo.stage_required_realms.size() else 1
	var cost: int = evo.stage_material_costs[next_stage] if next_stage < evo.stage_material_costs.size() else 100
	var req_flag: String = evo.stage_required_quest_flags[next_stage] if next_stage < evo.stage_required_quest_flags.size() else ""

	if int(item.get("level")) < req_lv:
		return {"ok": false, "reason": "level_too_low", "required_level": req_lv}
	if int(item.get("refinement_level")) < req_ref:
		return {"ok": false, "reason": "refinement_too_low", "required_refinement": req_ref}
	if cultivation_realm < req_realm:
		return {"ok": false, "reason": "realm_too_low", "required_realm": req_realm}
	if available_materials < cost:
		return {"ok": false, "reason": "insufficient_materials", "cost": cost}
	if req_flag != "" and not completed_flags.has(req_flag):
		return {"ok": false, "reason": "quest_flag_missing", "required_flag": req_flag}

	item.set("evolution_stage", next_stage)
	var new_tier: RarityData.Tier = item.get("rarity_tier")
	if next_stage < evo.stage_rarities.size():
		new_tier = evo.stage_rarities[next_stage] as RarityData.Tier
		item.set("rarity_tier", new_tier)

	item_evolved.emit(item, next_stage, new_tier)
	return {
		"ok": true,
		"new_stage": next_stage,
		"stage_name": evo.get_stage_name(next_stage),
		"new_rarity": new_tier,
		"cost": cost,
	}


func awaken_item(item: Object, evo: EvolutionData, cultivation_realm: int = 5, available_materials: int = 999999) -> Dictionary:
	if item == null or evo == null:
		return {"ok": false, "reason": "invalid_awakening"}
	if bool(item.get("is_awakened")):
		return {"ok": false, "reason": "already_awakened"}
	if int(item.get("level")) < evo.awakening_required_level:
		return {"ok": false, "reason": "level_too_low", "required_level": evo.awakening_required_level}
	if int(item.get("evolution_stage")) < evo.awakening_required_stage:
		return {"ok": false, "reason": "evolution_stage_too_low", "required_stage": evo.awakening_required_stage}
	if int(item.get("refinement_level")) < evo.awakening_required_refinement:
		return {"ok": false, "reason": "refinement_too_low", "required_refinement": evo.awakening_required_refinement}
	if cultivation_realm < evo.awakening_required_realm:
		return {"ok": false, "reason": "realm_too_low", "required_realm": evo.awakening_required_realm}
	if available_materials < evo.awakening_material_cost:
		return {"ok": false, "reason": "insufficient_materials", "cost": evo.awakening_material_cost}

	item.set("is_awakened", true)
	item_awakened.emit(item)
	return {"ok": true, "awakening_skill": evo.awakening_skill_name, "cost": evo.awakening_material_cost}


func nurture_spirit(item: Object, spirit: WeaponSpiritData, bond_gain: int = 25) -> Dictionary:
	if item == null or spirit == null:
		return {"ok": false, "reason": "invalid_spirit"}
	if int(item.get("rarity_tier")) < int(RarityData.Tier.MYSTIC):
		return {"ok": false, "reason": "rarity_too_low_for_spirit"}

	if item.get("spirit_id") == &"":
		item.set("spirit_id", spirit.spirit_id)
	var new_bond: int = clampi(int(item.get("spirit_bond")) + bond_gain, 0, 100)
	item.set("spirit_bond", new_bond)
	var new_sp_lv: int = maxi(int(item.get("spirit_level")), 1 + new_bond / 20)
	item.set("spirit_level", new_sp_lv)
	if new_bond >= spirit.awakening_bond_required:
		item.set("spirit_awakened", true)

	spirit_bonded.emit(item, new_sp_lv, new_bond, bool(item.get("spirit_awakened")))
	return {
		"ok": true,
		"spirit_level": new_sp_lv,
		"spirit_bond": new_bond,
		"spirit_awakened": bool(item.get("spirit_awakened")),
	}
