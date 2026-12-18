class_name EquipmentStats
extends Resource
## Centralized 15-attribute stat block used across weapons, artifacts, spirits, skills, and synergies.

@export var physical_damage: float = 0.0
@export var magical_damage: float = 0.0
@export var attack_speed: float = 0.0         # Additive multiplier (e.g. +0.15 = +15% faster)
@export var crit_chance: float = 0.0          # 0.0 .. 1.0
@export var crit_damage: float = 0.0          # Additive bonus (base 1.5x + crit_damage)
@export var attack_range: float = 0.0         # Bonus pixels
@export var defense: float = 0.0
@export var hp_bonus: int = 0
@export var hp_regen: float = 0.0             # HP per second
@export var move_speed_bonus: float = 0.0     # Additive px/s
@export var elemental_damage: float = 0.0     # Additive multiplier (e.g. +0.20 = +20%)
@export var elemental_resistance: float = 0.0 # 0.0 .. 0.75
@export var cooldown_reduction: float = 0.0   # 0.0 .. 0.50
@export var max_spiritual_energy: float = 0.0
@export var skill_effectiveness: float = 0.0  # Additive multiplier


func reset() -> void:
	physical_damage = 0.0
	magical_damage = 0.0
	attack_speed = 0.0
	crit_chance = 0.0
	crit_damage = 0.0
	attack_range = 0.0
	defense = 0.0
	hp_bonus = 0
	hp_regen = 0.0
	move_speed_bonus = 0.0
	elemental_damage = 0.0
	elemental_resistance = 0.0
	cooldown_reduction = 0.0
	max_spiritual_energy = 0.0
	skill_effectiveness = 0.0


func add_from(other: EquipmentStats, scale: float = 1.0) -> void:
	if other == null:
		return
	physical_damage += other.physical_damage * scale
	magical_damage += other.magical_damage * scale
	attack_speed += other.attack_speed * scale
	crit_chance += other.crit_chance * scale
	crit_damage += other.crit_damage * scale
	attack_range += other.attack_range * scale
	defense += other.defense * scale
	hp_bonus += int(roundf(float(other.hp_bonus) * scale))
	hp_regen += other.hp_regen * scale
	move_speed_bonus += other.move_speed_bonus * scale
	elemental_damage += other.elemental_damage * scale
	elemental_resistance += other.elemental_resistance * scale
	cooldown_reduction += other.cooldown_reduction * scale
	max_spiritual_energy += other.max_spiritual_energy * scale
	skill_effectiveness += other.skill_effectiveness * scale


func clamp_safe_caps() -> void:
	crit_chance = clampf(crit_chance, 0.0, 0.95)
	elemental_resistance = clampf(elemental_resistance, 0.0, 0.75)
	cooldown_reduction = clampf(cooldown_reduction, 0.0, 0.50)
	attack_speed = clampf(attack_speed, -0.5, 2.0)


func to_dictionary() -> Dictionary:
	return {
		"physical_damage": snappedf(physical_damage, 0.1),
		"magical_damage": snappedf(magical_damage, 0.1),
		"attack_speed": snappedf(attack_speed, 0.01),
		"crit_chance": snappedf(crit_chance, 0.01),
		"crit_damage": snappedf(crit_damage, 0.01),
		"attack_range": snappedf(attack_range, 0.1),
		"defense": snappedf(defense, 0.1),
		"hp_bonus": hp_bonus,
		"hp_regen": snappedf(hp_regen, 0.1),
		"move_speed_bonus": snappedf(move_speed_bonus, 0.1),
		"elemental_damage": snappedf(elemental_damage, 0.01),
		"elemental_resistance": snappedf(elemental_resistance, 0.01),
		"cooldown_reduction": snappedf(cooldown_reduction, 0.01),
		"max_spiritual_energy": snappedf(max_spiritual_energy, 0.1),
		"skill_effectiveness": snappedf(skill_effectiveness, 0.01),
	}


## Returns per-attribute deltas (self - baseline) for Equipment Comparison UI.
func diff_against(baseline: EquipmentStats) -> Dictionary:
	var a: Dictionary = to_dictionary()
	var b: Dictionary = baseline.to_dictionary() if baseline != null else EquipmentStats.new().to_dictionary()
	var out: Dictionary = {}
	for k in a.keys():
		out[k] = snappedf(float(a[k]) - float(b[k]), 0.01)
	return out
