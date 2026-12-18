class_name CombinationData
extends Resource
## Weapon + Artifact Combination Special Technique (Ket Hop Chien Dau).

@export var combo_id: StringName = &"combo_heavenly_sword_formation"
@export var display_name: String = "Heavenly Sword Formation"
@export var vn_name: String = "Thiên Kiếm Trận"
@export var required_weapon_category: WeaponData.WeaponCategory = WeaponData.WeaponCategory.SWORD
@export var required_artifact_category: ArtifactData.ArtifactCategory = ArtifactData.ArtifactCategory.FLYING_SWORDS
@export var required_weapon_level: int = 1
@export var required_artifact_level: int = 1
@export var spiritual_energy_cost: float = 65.0
@export var cooldown: float = 10.0
@export var damage_coefficient: float = 2.8
@export var radius: float = 132.0
@export var projectile_count: int = 8
@export var projectile_index: int = 6
@export var formation_vfx_index: int = 3
@export var tint_color: Color = Color(0.45, 0.88, 1.0, 1.0)
@export_multiline var description: String = ""


func is_unlocked_for(weapon: WeaponInstance, artifacts: Array[ArtifactInstance]) -> bool:
	if weapon == null or weapon.data == null:
		return false
	if weapon.data.category != required_weapon_category or weapon.level < required_weapon_level:
		return false
	for a in artifacts:
		if a != null and a.data != null and a.data.category == required_artifact_category:
			if a.level >= required_artifact_level:
				return true
	return false
