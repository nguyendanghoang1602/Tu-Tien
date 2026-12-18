class_name ElementData
extends Resource
## Reusable elemental definition for Cultivation_Game's 10-element architecture.

enum ElementType {
	NONE,
	FIRE,      # Hoa
	ICE,       # Bang
	LIGHTNING, # Loi
	WIND,      # Phong
	EARTH,     # Tho
	WATER,     # Thuy
	LIGHT,     # Quang
	DARK,      # Am
	SPIRIT,    # Linh Luc
	SPACE,     # Khong Gian
}

enum StatusEffect {
	NONE,
	BURN_DOT,
	CHILL_SLOW,
	CHAIN_BURST,
	WIND_KNOCKBACK,
	EARTH_STAGGER,
	WATER_CONTROL,
	LIGHT_PURIFY,
	DARK_CURSE,
	SPIRIT_AMP,
	SPACE_DISTORT,
}

@export var element_type: ElementType = ElementType.SPIRIT
@export var display_name: String = "Spirit"
@export var vn_name: String = "Linh Lực"
@export var color: Color = Color(0.42, 0.86, 1.0, 1.0)
@export var status_effect: StatusEffect = StatusEffect.SPIRIT_AMP
@export var bonus_damage_ratio: float = 0.15
@export var status_potency: float = 1.0
@export var status_duration: float = 2.5
@export var strong_against: ElementType = ElementType.NONE
@export var weak_against: ElementType = ElementType.NONE
@export_multiline var description: String = ""


## Computes elemental interaction multiplier against a target element.
func get_interaction_multiplier(target_element: ElementType) -> float:
	if target_element == ElementType.NONE or element_type == ElementType.NONE:
		return 1.0
	if target_element == strong_against:
		return 1.25
	if target_element == weak_against:
		return 0.85
	return 1.0
