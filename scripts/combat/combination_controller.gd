class_name CombinationController
extends Node
## Executes unlocked Weapon + Artifact Combination Techniques (Ket Hop Chien Dau)
## such as Heavenly Sword Formation, Infinite Wind Domain, Elemental Catastrophe,
## Piercing Wheel Formation, and Heaven-Shaking Fist.

signal combination_executed(combo: CombinationData, damage: int)
signal combination_failed(reason: String)

const COMBAT_PROJECTILE_SCENE: PackedScene = preload("res://scenes/weapons/combat_projectile.tscn")

var player: CharacterBody2D = null
var equipment: EquipmentManager = null
var energy_system: SpiritualEnergySystem = null
var weapon_controller: WeaponController = null

var _cooldowns: Dictionary = {} # StringName(combo_id) -> remaining_seconds
var _spawned_effects: Array[Node] = []


func setup(
	p_player: CharacterBody2D,
	p_equipment: EquipmentManager,
	p_energy: SpiritualEnergySystem,
	p_weapon_ctrl: WeaponController
) -> void:
	player = p_player
	equipment = p_equipment
	energy_system = p_energy
	weapon_controller = p_weapon_ctrl


func _physics_process(delta: float) -> void:
	for k in _cooldowns.keys():
		var rem: float = float(_cooldowns[k]) - delta
		if rem <= 0.0:
			_cooldowns.erase(k)
		else:
			_cooldowns[k] = rem


func get_cooldown_remaining(combo_id: StringName) -> float:
	return float(_cooldowns.get(combo_id, 0.0))


func cancel_active_effects() -> void:
	for fx in _spawned_effects:
		if is_instance_valid(fx):
			fx.queue_free()
	_spawned_effects.clear()


## Executes the first unlocked Combination Technique (or a specific combo_id if passed).
func execute_combination(facing_vec: Vector2, requested_combo_id: StringName = &"") -> Dictionary:
	if player == null or equipment == null:
		return {"ok": false, "reason": "not_initialized"}
	if bool(player.get("is_dead")):
		return {"ok": false, "reason": "player_dead"}

	var unlocked: Array[CombinationData] = equipment.get_unlocked_combinations()
	if unlocked.is_empty():
		combination_failed.emit("no_unlocked_combination")
		return {"ok": false, "reason": "no_unlocked_combination"}

	var combo: CombinationData = unlocked[0]
	if requested_combo_id != &"":
		var found := false
		for c in unlocked:
			if c.combo_id == requested_combo_id:
				combo = c
				found = true
				break
		if not found:
			combination_failed.emit("combination_not_unlocked")
			return {"ok": false, "reason": "combination_not_unlocked"}

	if get_cooldown_remaining(combo.combo_id) > 0.0:
		combination_failed.emit("on_cooldown")
		return {"ok": false, "reason": "on_cooldown", "remaining": get_cooldown_remaining(combo.combo_id)}

	if energy_system != null and not energy_system.spend(combo.spiritual_energy_cost):
		combination_failed.emit("insufficient_energy")
		return {"ok": false, "reason": "insufficient_energy", "cost": combo.spiritual_energy_cost}

	var cdr: float = equipment.total_stats.cooldown_reduction
	_cooldowns[combo.combo_id] = maxf(combo.cooldown * (1.0 - cdr), 1.5)

	var dmg: int = weapon_controller.compute_attack_damage(combo.damage_coefficient, false) if weapon_controller != null else int(roundf(65.0 * combo.damage_coefficient))
	var dir: Vector2 = facing_vec.normalized() if facing_vec.length_squared() > 0.001 else Vector2.DOWN
	var origin: Vector2 = player.global_position + Vector2(0.0, -14.0)

	# 1. Grand formation circle AoE
	var formation := COMBAT_PROJECTILE_SCENE.instantiate() as CombatProjectile
	if formation != null and player.get_parent() != null:
		formation.behavior = CombatProjectile.Behavior.AOE_FIELD
		formation.owner_node = player
		formation.damage = int(roundf(float(dmg) * 0.65))
		formation.sprite_index = combo.formation_vfx_index
		formation.tint_color = combo.tint_color
		formation.hit_radius = combo.radius * 0.75
		formation.lifetime = 1.85
		formation.pulse_interval = 0.45
		formation.expand_scale_from = 0.85
		formation.expand_scale_to = 2.25
		formation.cancel_on_owner_death = true
		formation.global_position = origin + dir * 24.0
		player.get_parent().add_child(formation)
		_spawned_effects.append(formation)

	# 2. Radial burst of signature combination projectiles (swords / wind / orbs / lances / fists)
	var count: int = maxi(combo.projectile_count, 4)
	for i in range(count):
		var ang: float = (TAU / float(count)) * float(i)
		var pdir: Vector2 = Vector2(cos(ang), sin(ang))
		var proj := COMBAT_PROJECTILE_SCENE.instantiate() as CombatProjectile
		if proj != null and player.get_parent() != null:
			proj.behavior = CombatProjectile.Behavior.HOMING if combo.combo_id == &"combo_heavenly_sword_formation" else CombatProjectile.Behavior.PIERCING
			proj.owner_node = player
			proj.direction = pdir
			proj.speed = 310.0
			proj.max_distance = combo.radius * 2.0
			proj.damage = int(roundf(float(dmg) * 0.55))
			proj.sprite_index = combo.projectile_index
			proj.tint_color = combo.tint_color
			proj.hit_radius = 18.0
			proj.lifetime = 1.45
			proj.cancel_on_owner_death = true
			proj.global_position = origin + pdir * 26.0
			player.get_parent().add_child(proj)
			_spawned_effects.append(proj)

	combination_executed.emit(combo, dmg)
	return {"ok": true, "combo_id": combo.combo_id, "display_name": combo.display_name, "damage": dmg}
