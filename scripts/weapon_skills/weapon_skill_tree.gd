class_name WeaponSkillTree
extends Resource
## Complete modular skill tree for a single primary weapon category (12+ skills per category).

@export var weapon_category: WeaponData.WeaponCategory = WeaponData.WeaponCategory.SWORD
@export var tree_name: String = "Sword Cultivation Tree"
@export var skills: Array[WeaponSkillData] = []


func get_skill(skill_id: StringName) -> WeaponSkillData:
	for s in skills:
		if s != null and s.skill_id == skill_id:
			return s
	return null


func can_unlock_or_upgrade(weapon: WeaponInstance, skill_id: StringName) -> Dictionary:
	var skill: WeaponSkillData = get_skill(skill_id)
	if weapon == null or skill == null:
		return {"ok": false, "reason": "invalid_skill"}

	var current_rank: int = int(weapon.unlocked_skills.get(skill_id, 0))
	if current_rank >= skill.max_rank:
		return {"ok": false, "reason": "max_rank_reached"}

	if weapon.level < skill.required_weapon_level:
		return {"ok": false, "reason": "weapon_level_too_low"}

	if skill.required_awakening and not weapon.is_awakened:
		return {"ok": false, "reason": "awakening_required"}

	if skill.prerequisite_skill_id != &"" and int(weapon.unlocked_skills.get(skill.prerequisite_skill_id, 0)) <= 0:
		return {"ok": false, "reason": "prerequisite_missing"}

	return {"ok": true, "next_rank": current_rank + 1}


func unlock_or_upgrade_skill(weapon: WeaponInstance, skill_id: StringName) -> Dictionary:
	var check: Dictionary = can_unlock_or_upgrade(weapon, skill_id)
	if not bool(check.get("ok", false)):
		return check

	var next_rank: int = int(check["next_rank"])
	weapon.unlocked_skills[skill_id] = next_rank
	var skill: WeaponSkillData = get_skill(skill_id)
	if skill != null and skill.skill_type in [WeaponSkillData.SkillType.ACTIVE, WeaponSkillData.SkillType.ADVANCED, WeaponSkillData.SkillType.ULTIMATE]:
		if weapon.active_skill_id == &"":
			weapon.active_skill_id = skill_id
	return {"ok": true, "rank": next_rank, "skill": skill}


func apply_passive_bonuses(unlocked_skills: Dictionary, target_stats: EquipmentStats) -> void:
	if target_stats == null:
		return
	for skill_id in unlocked_skills.keys():
		var rank: int = int(unlocked_skills[skill_id])
		if rank <= 0:
			continue
		var s: WeaponSkillData = get_skill(skill_id)
		if s != null and s.passive_stats_per_rank != null:
			target_stats.add_from(s.passive_stats_per_rank, float(rank))
