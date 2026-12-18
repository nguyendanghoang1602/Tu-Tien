class_name CultivationSynergyData
extends Resource
## Data-driven compatibility bonus between Weapons, Artifacts, Cultivation Paths, Elements, and Spirits.

@export var synergy_id: StringName = &"synergy_sword_cultivation"
@export var display_name: String = "Sword Cultivation Resonance"
@export var required_cultivation_path: StringName = &"sword_cultivation"
@export var use_weapon_category: bool = true
@export var required_weapon_category: WeaponData.WeaponCategory = WeaponData.WeaponCategory.SWORD
@export var use_artifact_category: bool = false
@export var required_artifact_category: ArtifactData.ArtifactCategory = ArtifactData.ArtifactCategory.JADE_PENDANT
@export var required_element: ElementData.ElementType = ElementData.ElementType.NONE
@export var requires_awakened_spirit: bool = false
@export var bonus_stats: EquipmentStats = null
@export_multiline var description: String = ""


func matches(
	cultivation_path: StringName,
	weapon: WeaponInstance,
	artifacts: Array[ArtifactInstance]
) -> bool:
	if required_cultivation_path != &"" and cultivation_path != required_cultivation_path:
		return false

	if use_weapon_category:
		if weapon == null or weapon.data == null or weapon.data.category != required_weapon_category:
			return false
		if required_element != ElementData.ElementType.NONE and weapon.element != required_element:
			return false
		if requires_awakened_spirit and not weapon.spirit_awakened:
			return false

	if use_artifact_category:
		var found := false
		for a in artifacts:
			if a != null and a.data != null and a.data.category == required_artifact_category:
				if required_element == ElementData.ElementType.NONE or a.element == required_element:
					found = true
					break
		if not found:
			return false

	return true
