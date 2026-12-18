class_name WeaponSpiritData
extends Resource
## Spiritual intelligence definition for high-tier weapons and artifacts.

@export var spirit_id: StringName = &"spirit_azure_sword"
@export var spirit_name: String = "Thanh Vân Kiếm Linh"
@export var title: String = "Azure Cloud Sword Spirit"
@export var affinity_element: ElementData.ElementType = ElementData.ElementType.SPIRIT
@export var passive_bonus: EquipmentStats = null
@export var special_ability_name: String = "Spirit Sword Resonance"
@export var awakening_bond_required: int = 80
@export var awakening_aura_tint: Color = Color(0.55, 0.92, 1.0, 1.0)
@export_multiline var greeting_dialogue: String = "The Dao of the blade flows with your spirit."
@export_multiline var awakened_dialogue: String = "My true form awakens — let heaven and earth bear witness!"


## Future dialogue/interaction interface (no full companion/NPC dialogue tree yet).
func can_interact(bond_level: int) -> bool:
	return bond_level >= 10


func get_spirit_greeting(is_awakened: bool) -> String:
	return awakened_dialogue if is_awakened else greeting_dialogue
