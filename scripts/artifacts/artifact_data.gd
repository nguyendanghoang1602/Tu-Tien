class_name ArtifactData
extends Resource
## Static data blueprint for a Chinese Cultivation Artifact (Phap Bao).

enum ArtifactCategory {
	JADE_PENDANT,    # Ngoc Boi (Passive defense, barrier, HP bonuses)
	MYSTICAL_MIRROR, # Bao Kinh (Reflect projectiles, light beam)
	FLYING_SWORDS,   # Phi Kiem (Autonomous tracking flying swords, orbit)
	MAGICAL_PAGODA,  # Bao Thap (Area suppression, spiritual pressure)
	SPIRITUAL_GOURD, # Ho Lo (Absorb/release spiritual energy bolts)
	TALISMANS,       # Phu Luc (Elemental seal formation & summoning burst)
	SPIRITUAL_BELL,  # Phap Chuong (Sound shockwave, stun, resonance)
	MAGICAL_WHEEL,   # Phap Luan (Orbiting rotating energy blades)
}

enum ActiveBehavior {
	PROTECTIVE_BARRIER,
	MIRROR_LIGHT_BEAM,
	TRACKING_SWORDS,
	SUPPRESSION_FIELD,
	SPIRIT_RELEASE_VOLLEY,
	TALISMAN_SEAL_BLAST,
	RESONANT_SHOCKWAVE,
	ORBITING_WHEEL_BLADES,
}

@export var artifact_id: StringName = &"artifact_jade_pendant"
@export var display_name: String = "Azure Jade Pendant"
@export var vn_name: String = "Ngọc Bội"
@export var category: ArtifactCategory = ArtifactCategory.JADE_PENDANT
@export var active_behavior: ActiveBehavior = ActiveBehavior.PROTECTIVE_BARRIER
@export var base_rarity: RarityData.Tier = RarityData.Tier.SPIRIT
@export var element: ElementData.ElementType = ElementData.ElementType.SPIRIT
@export var allowed_special_slot_only: bool = false
@export var required_realm_level: int = 1

@export_group("Passive & Active Parameters")
@export var passive_stats: EquipmentStats = null
@export var growth_per_level: EquipmentStats = null
@export var active_name: String = "Jade Spiritual Barrier"
@export var active_energy_cost: float = 35.0
@export var active_cooldown: float = 6.0
@export var active_duration: float = 4.0
@export var active_power: float = 35.0
@export var active_radius: float = 96.0
@export var damage_reduction_ratio: float = 0.0

@export_group("Visuals & Orbit")
@export var icon_texture: Texture2D
@export var spritesheet_texture: Texture2D
@export var aura_color: Color = Color(0.42, 0.88, 0.68, 1.0)
@export var orbit_radius: float = 28.0
@export var orbit_speed: float = 2.2
@export_multiline var passive_description: String = ""
@export_multiline var active_description: String = ""
