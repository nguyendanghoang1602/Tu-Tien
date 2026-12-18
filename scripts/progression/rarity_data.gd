class_name RarityData
extends Resource
## Equipment rarity tier configuration (6 active tiers + configurable 7th future tier).

enum Tier {
	COMMON = 0,   # Pham Pham
	SPIRIT = 1,   # Linh Pham
	MYSTIC = 2,   # Huyen Pham
	EARTH = 3,    # Dia Pham
	HEAVEN = 4,   # Thien Pham
	IMMORTAL = 5, # Tien Pham
	DIVINE = 6,   # Than Pham (configurable 7th future tier)
}

@export var tier: Tier = Tier.COMMON
@export var display_name: String = "Common"
@export var vn_name: String = "Phàm Phẩm"
@export var name_prefix: String = "Ordinary"
@export var color: Color = Color(0.76, 0.80, 0.84, 1.0)
@export var frame_color: Color = Color(0.54, 0.58, 0.64, 1.0)
@export var stat_multiplier: float = 1.0
@export var max_level: int = 20
@export var max_refinement: int = 5
@export var refinement_base_success_rate: float = 0.90
@export var spirit_eligible: bool = false
@export var aura_intensity: float = 0.0
@export var enabled_in_current_version: bool = true
