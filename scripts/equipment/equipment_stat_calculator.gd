class_name EquipmentStatCalculator
extends RefCounted
## Centralized 15-attribute stat aggregator.
## Recomputes total stats cleanly from scratch whenever equipment, skills, spirits,
## or synergies change — guaranteeing zero duplicate bonus stacking and exact unequip removal.


static func calculate_total_stats(
	main_weapon: WeaponInstance,
	equipped_artifacts: Array[ArtifactInstance],
	db: EquipmentDatabase,
	cultivation_path: StringName = &"sword_cultivation",
	active_synergies_out: Array[CultivationSynergyData] = []
) -> EquipmentStats:
	var total := EquipmentStats.new()
	active_synergies_out.clear()
	if db == null:
		return total
	db.ensure_loaded()

	# 1. Main Weapon (base + level + rarity + refinement + evolution + awakening + spirit + skill tree passives)
	if main_weapon != null and main_weapon.data != null:
		var w_rar: RarityData = db.get_rarity(main_weapon.rarity_tier)
		var w_sp: WeaponSpiritData = db.spirits.get(main_weapon.spirit_id, null) if main_weapon.spirit_id != &"" else null
		var w_tree: WeaponSkillTree = db.get_skill_tree(main_weapon.data.category)
		var w_stats: EquipmentStats = main_weapon.compute_stats(w_rar, w_sp, w_tree)
		total.add_from(w_stats, 1.0)

	# 2. Equipped Artifacts (deduplicated by instance_id so a duplicate reference can never double-stack)
	var seen_ids: Dictionary = {}
	for art in equipped_artifacts:
		if art == null or art.data == null:
			continue
		if seen_ids.has(art.instance_id):
			continue
		seen_ids[art.instance_id] = true
		var a_rar: RarityData = db.get_rarity(art.rarity_tier)
		var a_sp: WeaponSpiritData = db.spirits.get(art.spirit_id, null) if art.spirit_id != &"" else null
		var a_stats: EquipmentStats = art.compute_passive_stats(a_rar, a_sp)
		total.add_from(a_stats, 1.0)

	# 3. Matching Cultivation Synergies
	for syn in db.synergies:
		if syn != null and syn.matches(cultivation_path, main_weapon, equipped_artifacts):
			active_synergies_out.append(syn)
			if syn.bonus_stats != null:
				total.add_from(syn.bonus_stats, 1.0)

	total.clamp_safe_caps()
	return total
