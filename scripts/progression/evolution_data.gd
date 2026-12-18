class_name EvolutionData
extends Resource
## Data-driven multi-stage Evolution and Awakening chain for a weapon or artifact category.

@export var chain_id: StringName = &"evo_sword"
@export var is_artifact_chain: bool = false
@export var target_category_id: int = 0 # WeaponData.WeaponCategory or ArtifactData.ArtifactCategory

## Ordered stage names (e.g. ["Ordinary Sword", "Spirit Sword", "Mystic Sword", "Heavenly Sword", "Immortal Sword"])
@export var stage_names: PackedStringArray = PackedStringArray()
@export var stage_vn_names: PackedStringArray = PackedStringArray()
@export var stage_rarities: PackedInt32Array = PackedInt32Array()
@export var stage_required_levels: PackedInt32Array = PackedInt32Array()
@export var stage_required_refinements: PackedInt32Array = PackedInt32Array()
@export var stage_required_realms: PackedInt32Array = PackedInt32Array()
@export var stage_material_costs: PackedInt32Array = PackedInt32Array()
@export var stage_required_quest_flags: PackedStringArray = PackedStringArray()

@export_group("Awakening")
@export var awakening_required_level: int = 40
@export var awakening_required_stage: int = 3
@export var awakening_required_refinement: int = 8
@export var awakening_required_realm: int = 4
@export var awakening_material_cost: int = 500
@export var awakening_skill_name: String = "Awakened Sword Domain"
@export var awakening_aura_color: Color = Color(1.0, 0.86, 0.42, 1.0)


func get_max_stage() -> int:
	return maxi(stage_names.size() - 1, 0)


func get_stage_name(stage: int) -> String:
	if stage >= 0 and stage < stage_names.size():
		return stage_names[stage]
	return ""
