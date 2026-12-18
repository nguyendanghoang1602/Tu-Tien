class_name WeaponData
extends Resource
## Static data blueprint for a Chinese Cultivation Weapon category/item.

enum WeaponCategory {
	SWORD,   # Kiem
	SABER,   # Dao
	SPEAR,   # Thuong
	HALBERD, # Kich
	FIST,    # Dam Tay
	FAN,     # Quat
	STAFF,   # Truong
	SICKLE,  # Liem
}

enum AttackPattern {
	MELEE_COMBO,      # Sword: fast directional slash + Sword Qi wave on finisher
	HEAVY_ARC,        # Saber: heavy wide cleave + burst + knockback
	PIERCING_THRUST,  # Spear: long narrow piercing line thrust
	SWEEP_THRUST,     # Halberd: alternating sweep and thrust crowd control
	RAPID_PUNCH,      # Fist: rapid close combo + shockwave burst
	WIND_PROJECTILE,  # Fan: mobile wind blades + tornado skill
	SPIRIT_CAST,      # Staff: magical spirit orbs + spiritual beam / barrier
	RETURNING_SICKLE, # Sickle: curved slash + returning spinning boomerang sickle
}

@export var weapon_id: StringName = &"sword_ordinary"
@export var display_name: String = "Ordinary Sword"
@export var vn_name: String = "Kiếm Thường"
@export var category: WeaponCategory = WeaponCategory.SWORD
@export var attack_pattern: AttackPattern = AttackPattern.MELEE_COMBO
@export var base_rarity: RarityData.Tier = RarityData.Tier.COMMON
@export var element: ElementData.ElementType = ElementData.ElementType.SPIRIT
@export var required_realm_level: int = 1

@export_group("Combat Timing & Geometry")
@export var base_cooldown: float = 0.42
@export var active_delay: float = 0.07
@export var active_duration: float = 0.20
@export var reach: float = 38.0
@export var hitbox_width: float = 32.0
@export var hitbox_depth: float = 28.0
@export var knockback_force: float = 60.0
@export var combo_steps: int = 3
@export var locks_movement: bool = true
@export var projectile_index: int = 0
@export var projectile_speed: float = 290.0
@export var projectile_range: float = 240.0

@export_group("Attributes & Growth")
@export var base_stats: EquipmentStats = null
@export var growth_per_level: EquipmentStats = null
@export var refinement_bonus_ratio: float = 0.08

@export_group("Special Abilities & Visuals")
@export var special_ability_names: PackedStringArray = PackedStringArray()
@export var active_skill_energy_cost: float = 30.0
@export var active_skill_cooldown: float = 4.0
@export var active_skill_damage_mult: float = 1.85
@export var icon_texture: Texture2D
@export var spritesheet_texture: Texture2D
@export var attack_sfx: AudioStream
@export var vfx_tint: Color = Color(0.45, 0.88, 1.0, 1.0)
@export_multiline var description: String = ""
