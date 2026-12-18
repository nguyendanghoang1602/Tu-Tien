class_name WeaponSkillData
extends Resource
## Modular skill node definition for a weapon category skill tree.

enum SkillType {
	BASIC_UPGRADE,
	ACTIVE,
	PASSIVE,
	ADVANCED,
	ULTIMATE,
	AWAKENING,
}

@export var skill_id: StringName = &"sword_qi_mastery"
@export var display_name: String = "Sword Qi Mastery"
@export var skill_type: SkillType = SkillType.BASIC_UPGRADE
@export var weapon_category: WeaponData.WeaponCategory = WeaponData.WeaponCategory.SWORD
@export var prerequisite_skill_id: StringName = &""
@export var required_weapon_level: int = 1
@export var required_awakening: bool = false
@export var max_rank: int = 5
@export var spiritual_energy_cost: float = 0.0
@export var cooldown: float = 0.0
@export var damage_coefficient: float = 1.0
@export var passive_stats_per_rank: EquipmentStats = null
@export var animation_ref: StringName = &"attack_down"
@export var vfx_type: StringName = &"sword_wave"
@export_multiline var description: String = ""
