class_name ArtifactController
extends Node2D
## Manages Single-Active-Artifact selection, Quick-Bar triggers, cooldowns, Qi costs,
## temporary summoned artifact visuals, and controlled combat abilities for all 8 Artifact categories.
## Zero permanent orbiting objects are ever attached to the player.

signal artifact_selected(slot_index: int, artifact: ArtifactInstance)
signal artifact_activated(artifact: ArtifactInstance, slot: EquipmentManager.Slot)
signal artifact_activation_failed(slot: EquipmentManager.Slot, reason: String)
signal barrier_changed(active: bool, damage_reduction: float)

const COMBAT_PROJECTILE_SCENE: PackedScene = preload("res://scenes/weapons/combat_projectile.tscn")
const ARTIFACT_SUMMON_VFX_SCENE: PackedScene = preload("res://scenes/effects/artifact_summon_vfx.tscn")

var player: CharacterBody2D = null
var equipment: EquipmentManager = null
var energy_system: SpiritualEnergySystem = null

var _cooldowns: Dictionary = {}       # instance_id -> remaining_seconds
var _cooldown_max: Dictionary = {}    # instance_id -> max_seconds
var _active_barriers: Dictionary = {} # source_key -> {"time": float, "dr": float, "reflect": bool}
var _barrier_ring: Sprite2D = null
var _spawned_effects: Array[Node] = []

var _active_artifact_id: String = ""
var _active_effect_remaining: float = 0.0


func _ready() -> void:
	_barrier_ring = Sprite2D.new()
	_barrier_ring.name = "ArtifactBarrierRing"
	_barrier_ring.texture = load("res://assets/effects/combat/formation_circles_sheet.png")
	_barrier_ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_barrier_ring.hframes = 4
	_barrier_ring.vframes = 1
	_barrier_ring.frame = 2
	_barrier_ring.position = Vector2(0.0, -14.0)
	_barrier_ring.scale = Vector2(0.90, 0.90)
	_barrier_ring.z_index = 1
	_barrier_ring.visible = false
	add_child(_barrier_ring)


func setup(p_player: CharacterBody2D, p_equipment: EquipmentManager, p_energy: SpiritualEnergySystem) -> void:
	player = p_player
	equipment = p_equipment
	energy_system = p_energy
	if equipment != null:
		if not equipment.artifact_slots_changed.is_connected(refresh_floating_visuals):
			equipment.artifact_slots_changed.connect(refresh_floating_visuals)
		if not equipment.selected_artifact_changed.is_connected(_on_selected_artifact_changed):
			equipment.selected_artifact_changed.connect(_on_selected_artifact_changed)
	refresh_floating_visuals()


func _physics_process(delta: float) -> void:
	# Tick independent artifact cooldowns
	for k in _cooldowns.keys():
		var rem: float = float(_cooldowns[k]) - delta
		if rem <= 0.0:
			_cooldowns.erase(k)
		else:
			_cooldowns[k] = rem

	# Tick single active artifact duration
	if _active_effect_remaining > 0.0:
		_active_effect_remaining = maxf(_active_effect_remaining - delta, 0.0)
		if _active_effect_remaining <= 0.0:
			_active_artifact_id = ""

	# Tick temporary defensive barriers
	if not _active_barriers.is_empty():
		var changed := false
		for bk in _active_barriers.keys():
			var entry: Dictionary = _active_barriers[bk]
			entry["time"] = float(entry["time"]) - delta
			if float(entry["time"]) <= 0.0:
				_active_barriers.erase(bk)
				changed = true
		if changed:
			_update_barrier_visual()
		if _barrier_ring != null and _barrier_ring.visible:
			_barrier_ring.rotation += 1.6 * delta


## Intentionally spawns ZERO permanent orbiting artifacts around the player.
func refresh_floating_visuals() -> void:
	for child in get_children():
		if child != _barrier_ring and is_instance_valid(child):
			child.queue_free()


## Explicit verification helper confirming 0 permanent orbiting artifacts exist on Player.
func get_permanent_orbiting_count() -> int:
	var count: int = 0
	for child in get_children():
		if child != _barrier_ring and is_instance_valid(child):
			count += 1
	return count


func get_active_summon_count() -> int:
	var count: int = 0
	for fx in _spawned_effects:
		if is_instance_valid(fx):
			count += 1
	return count


func is_any_artifact_effect_active() -> bool:
	return _active_artifact_id != "" and _active_effect_remaining > 0.0


func get_active_artifact_id() -> String:
	return _active_artifact_id


func _on_selected_artifact_changed(slot_index: int, artifact: ArtifactInstance) -> void:
	# Switching selected artifact cleanly terminates any prior active artifact effect!
	cancel_active_effects()
	artifact_selected.emit(slot_index, artifact)


func get_cooldown_remaining(inst: ArtifactInstance) -> float:
	if inst == null:
		return 0.0
	return float(_cooldowns.get(inst.instance_id, 0.0))


func get_slot_cooldown_remaining(slot_index: int) -> float:
	if equipment == null:
		return 0.0
	return get_cooldown_remaining(equipment.get_quick_slot_artifact(slot_index))


func get_slot_cooldown_max(slot_index: int) -> float:
	if equipment == null:
		return 1.0
	var inst: ArtifactInstance = equipment.get_quick_slot_artifact(slot_index)
	if inst == null:
		return 1.0
	return maxf(float(_cooldown_max.get(inst.instance_id, inst.data.active_cooldown if inst.data != null else 1.0)), 0.1)


func get_active_damage_reduction() -> float:
	var best: float = 0.0
	for entry in _active_barriers.values():
		best = maxf(best, float(entry.get("dr", 0.0)))
	return clampf(best, 0.0, 0.75)


func is_mirror_reflect_active() -> bool:
	for entry in _active_barriers.values():
		if bool(entry.get("reflect", false)):
			return true
	return false


func cancel_active_effects() -> void:
	_active_barriers.clear()
	_active_artifact_id = ""
	_active_effect_remaining = 0.0
	_update_barrier_visual()
	for fx in _spawned_effects:
		if is_instance_valid(fx):
			fx.queue_free()
	_spawned_effects.clear()


func _update_barrier_visual() -> void:
	var dr: float = get_active_damage_reduction()
	var active: bool = dr > 0.0
	if _barrier_ring != null:
		_barrier_ring.visible = active
		_barrier_ring.modulate = Color(0.42, 0.96, 0.82, 0.76) if not is_mirror_reflect_active() else Color(0.60, 0.90, 1.0, 0.84)
	barrier_changed.emit(active, dr)


## Handles Quick-Bar slot presses (Keys 1..5 or mouse click):
## - If unselected -> selects that artifact (replacing previous selection; keeps Main Weapon untouched).
## - If already selected -> activates its active ability (respecting cooldown & Qi).
func handle_quick_slot_press(slot_index: int, facing_vec: Vector2) -> Dictionary:
	if equipment == null or player == null:
		return {"ok": false, "reason": "not_initialized"}
	if bool(player.get("is_dead")):
		return {"ok": false, "reason": "player_dead"}
	if slot_index < 0 or slot_index >= EquipmentManager.QUICK_ARTIFACT_SLOTS.size():
		return {"ok": false, "reason": "invalid_slot_index"}

	if equipment.selected_artifact_slot_index != slot_index:
		var sel_res: Dictionary = equipment.select_artifact_slot(slot_index)
		if bool(sel_res.get("ok", false)):
			sel_res["action"] = "selected"
		return sel_res

	var act_res: Dictionary = activate_selected_artifact(facing_vec)
	act_res["action"] = "activated"
	return act_res


## Activates ONLY the currently selected artifact. Rejects if another artifact is currently executing.
func activate_selected_artifact(facing_vec: Vector2) -> Dictionary:
	if equipment == null or player == null:
		return {"ok": false, "reason": "not_initialized"}
	if bool(player.get("is_dead")):
		return {"ok": false, "reason": "player_dead"}

	var idx: int = equipment.selected_artifact_slot_index
	var slot: EquipmentManager.Slot = EquipmentManager.QUICK_ARTIFACT_SLOTS[clampi(idx, 0, 4)]
	if not equipment.is_slot_unlocked(slot):
		artifact_activation_failed.emit(slot, "slot_locked")
		return {"ok": false, "reason": "slot_locked"}

	var inst: ArtifactInstance = equipment.get_selected_artifact()
	if inst == null or inst.data == null:
		artifact_activation_failed.emit(slot, "empty_slot")
		return {"ok": false, "reason": "empty_slot"}

	if is_any_artifact_effect_active() and _active_artifact_id != inst.instance_id:
		artifact_activation_failed.emit(slot, "another_artifact_active")
		return {"ok": false, "reason": "another_artifact_active"}

	return activate_artifact_instance(inst, slot, facing_vec)


## Legacy/direct slot activation helper: selects slot cleanly first, then activates.
func activate_artifact_slot(slot_index: int, facing_vec: Vector2) -> Dictionary:
	if equipment == null or player == null:
		return {"ok": false, "reason": "not_initialized"}
	if bool(player.get("is_dead")):
		return {"ok": false, "reason": "player_dead"}

	if slot_index >= 0 and slot_index < EquipmentManager.QUICK_ARTIFACT_SLOTS.size():
		if equipment.selected_artifact_slot_index != slot_index:
			var sr: Dictionary = equipment.select_artifact_slot(slot_index)
			if not bool(sr.get("ok", false)):
				return sr
		return activate_selected_artifact(facing_vec)

	# Support extra slots (Spiritual Accessory / Special Artifact)
	var extra_map: Dictionary = {
		5: EquipmentManager.Slot.SPIRITUAL_ACCESSORY,
		6: EquipmentManager.Slot.SPECIAL_ARTIFACT,
	}
	if not extra_map.has(slot_index):
		return {"ok": false, "reason": "invalid_slot_index"}
	var slot: EquipmentManager.Slot = extra_map[slot_index]
	var inst := equipment.get_slot_item(slot) as ArtifactInstance
	if inst == null or inst.data == null:
		return {"ok": false, "reason": "empty_slot"}
	return activate_artifact_instance(inst, slot, facing_vec)


func activate_artifact_instance(inst: ArtifactInstance, slot: EquipmentManager.Slot, facing_vec: Vector2) -> Dictionary:
	if inst == null or inst.data == null or player == null:
		return {"ok": false, "reason": "invalid_artifact"}
	if bool(player.get("is_dead")):
		return {"ok": false, "reason": "player_dead"}

	var rem: float = get_cooldown_remaining(inst)
	if rem > 0.0:
		artifact_activation_failed.emit(slot, "on_cooldown")
		return {"ok": false, "reason": "on_cooldown", "remaining": rem}

	if is_any_artifact_effect_active() and _active_artifact_id != inst.instance_id:
		artifact_activation_failed.emit(slot, "another_artifact_active")
		return {"ok": false, "reason": "another_artifact_active"}

	var ad: ArtifactData = inst.data
	if energy_system != null and not energy_system.spend(ad.active_energy_cost):
		artifact_activation_failed.emit(slot, "insufficient_energy")
		return {"ok": false, "reason": "insufficient_energy", "cost": ad.active_energy_cost}

	var cdr: float = equipment.total_stats.cooldown_reduction if equipment != null else 0.0
	var final_cd: float = maxf(ad.active_cooldown * (1.0 - cdr), 0.8)
	_cooldowns[inst.instance_id] = final_cd
	_cooldown_max[inst.instance_id] = final_cd

	var rarity: RarityData = equipment.db.get_rarity(inst.rarity_tier) if equipment != null else null
	var power: float = inst.get_effective_active_power(rarity) * (1.0 + (equipment.total_stats.skill_effectiveness if equipment != null else 0.0) * 0.4)
	var dmg: int = maxi(int(roundf(power)), 1)
	var dir: Vector2 = facing_vec.normalized() if facing_vec.length_squared() > 0.001 else Vector2.DOWN
	var origin: Vector2 = player.global_position + Vector2(0.0, -14.0)

	# Purge any stale prior effect nodes before manifesting the single active artifact effect
	for fx in _spawned_effects:
		if is_instance_valid(fx):
			fx.queue_free()
	_spawned_effects.clear()

	var effect_life: float = minf(ad.active_duration, 3.0)
	_active_artifact_id = inst.instance_id

	match ad.active_behavior:
		ArtifactData.ActiveBehavior.PROTECTIVE_BARRIER:
			# Jade Pendant: temporary protective spiritual seal around player + heal
			effect_life = ad.active_duration
			_active_barriers[inst.instance_id] = {"time": effect_life, "dr": maxf(ad.damage_reduction_ratio, 0.40), "reflect": false}
			_update_barrier_visual()
			_spawn_summon_vfx(inst, player.global_position + Vector2(0.0, -40.0), 1.35, player, Vector2(0.0, -40.0), 0.0, 1.05)
			if player.has_method(&"heal"):
				player.call(&"heal", 45)

		ArtifactData.ActiveBehavior.MIRROR_LIGHT_BEAM:
			# Mystical Mirror: temporary mirror barrier in front of player + piercing light beam
			effect_life = ad.active_duration
			_active_barriers[inst.instance_id] = {"time": effect_life, "dr": maxf(ad.damage_reduction_ratio, 0.25), "reflect": true}
			_update_barrier_visual()
			_spawn_summon_vfx(inst, origin + dir * 24.0, 1.45, player, Vector2(0.0, -14.0) + dir * 24.0, 0.0, 1.25)
			_spawn_effect(origin + dir * 20.0, dir, CombatProjectile.Behavior.PIERCING, 460.0, 340.0, dmg, 4, ad.aura_color, 20.0, 0.9)

		ArtifactData.ActiveBehavior.TRACKING_SWORDS:
			# Flying Swords: temporary controlled attack volley of 3 homing swords (vanish cleanly!)
			effect_life = 1.65
			_spawn_summon_vfx(inst, player.global_position + Vector2(0.0, -44.0), 0.95, player, Vector2(0.0, -44.0), 0.0, 1.1)
			for ang in [-0.45, 0.0, 0.45]:
				_spawn_effect(origin + dir.rotated(ang) * 20.0, dir.rotated(ang), CombatProjectile.Behavior.HOMING, 340.0, 360.0, dmg, 6, ad.aura_color, 16.0, 1.65)

		ArtifactData.ActiveBehavior.SUPPRESSION_FIELD:
			# Magical Pagoda: temporary hovering pagoda formation above target AoE
			effect_life = minf(ad.active_duration, 3.2)
			var target_pos: Vector2 = origin + dir * 74.0
			_spawn_aoe(target_pos, dmg, 3, ad.aura_color, ad.active_radius * 0.85, effect_life, 0.8, 1.55)
			_spawn_summon_vfx(inst, target_pos + Vector2(0.0, -28.0), effect_life, null, Vector2.ZERO, 0.0, 1.55)

		ArtifactData.ActiveBehavior.SPIRIT_RELEASE_VOLLEY:
			# Spiritual Gourd: temporary gourd absorption/release burst + restore 20 Qi
			effect_life = 1.15
			_spawn_summon_vfx(inst, origin + dir * 18.0, 1.05, null, Vector2.ZERO, 0.0, 1.25)
			for ang in [-0.25, 0.0, 0.25]:
				_spawn_effect(origin + dir * 18.0, dir.rotated(ang), CombatProjectile.Behavior.LINEAR, 350.0, 290.0, dmg, 4, ad.aura_color, 16.0, 1.0)
			if energy_system != null:
				energy_system.restore(20.0)

		ArtifactData.ActiveBehavior.TALISMAN_SEAL_BLAST:
			# Talismans: temporary crimson talisman seal formation burst
			effect_life = 2.0
			var seal_pos: Vector2 = origin + dir * 64.0
			_spawn_aoe(seal_pos, dmg, 0, ad.aura_color, ad.active_radius * 0.85, effect_life, 0.75, 1.6)
			_spawn_summon_vfx(inst, seal_pos + Vector2(0.0, -14.0), 1.45, null, Vector2.ZERO, 0.0, 1.3)

		ArtifactData.ActiveBehavior.RESONANT_SHOCKWAVE:
			# Spiritual Bell: brief overhead bell manifestation + golden sound shockwave ring
			effect_life = 1.25
			_active_barriers[inst.instance_id] = {"time": effect_life, "dr": maxf(ad.damage_reduction_ratio, 0.20), "reflect": false}
			_update_barrier_visual()
			_spawn_summon_vfx(inst, player.global_position + Vector2(0.0, -46.0), 1.1, player, Vector2(0.0, -46.0), 0.0, 1.3)
			_spawn_aoe(origin, dmg, 1, ad.aura_color, ad.active_radius * 0.95, 0.9, 0.65, 2.2)

		ArtifactData.ActiveBehavior.ORBITING_WHEEL_BLADES:
			# Magical Wheel: temporary rotating energy wheel summon + 4 short-lived spinning wheel blades
			effect_life = minf(ad.active_duration, 2.6)
			_spawn_summon_vfx(inst, origin, effect_life, player, Vector2(0.0, -14.0), 6.5, 1.35)
			for i in range(4):
				var p := _spawn_effect(origin, Vector2.RIGHT, CombatProjectile.Behavior.ORBITING, 0.0, 0.0, dmg, 5, ad.aura_color, 18.0, effect_life)
				if p != null:
					p.orbit_radius = ad.active_radius * 0.72
					p.orbit_angle = (TAU / 4.0) * float(i)
					p.orbit_angular_speed = 5.4
					p.spin_speed = 14.0

	_active_effect_remaining = effect_life
	artifact_activated.emit(inst, slot)
	return {"ok": true, "artifact": ad.display_name, "active_name": ad.active_name, "damage": dmg, "lifetime": effect_life}


func _spawn_summon_vfx(
	inst: ArtifactInstance,
	world_pos: Vector2,
	life: float,
	follow: Node2D,
	offset: Vector2,
	rot_spd: float,
	sc: float
) -> ArtifactSummonVfx:
	if player == null or player.get_parent() == null:
		return null
	var vfx := ARTIFACT_SUMMON_VFX_SCENE.instantiate() as ArtifactSummonVfx
	if vfx == null:
		return null
	vfx.global_position = world_pos
	player.get_parent().add_child(vfx)
	vfx.setup(inst, life, follow, offset, rot_spd, sc)
	_spawned_effects.append(vfx)
	return vfx


func _spawn_effect(
	pos: Vector2,
	dir: Vector2,
	beh: CombatProjectile.Behavior,
	spd: float,
	rng: float,
	dmg: int,
	p_idx: int,
	tint: Color,
	rad: float,
	life: float
) -> CombatProjectile:
	if player == null or player.get_parent() == null:
		return null
	var proj := COMBAT_PROJECTILE_SCENE.instantiate() as CombatProjectile
	if proj == null:
		return null
	proj.behavior = beh
	proj.owner_node = player
	proj.direction = dir.normalized()
	proj.speed = spd
	proj.max_distance = rng
	proj.damage = dmg
	proj.sprite_index = p_idx
	proj.tint_color = tint
	proj.hit_radius = rad
	proj.lifetime = life
	proj.cancel_on_owner_death = true
	proj.global_position = pos
	player.get_parent().add_child(proj)
	_spawned_effects.append(proj)
	return proj


func _spawn_aoe(
	pos: Vector2,
	dmg: int,
	f_idx: int,
	tint: Color,
	rad: float,
	life: float,
	scale_from: float,
	scale_to: float
) -> CombatProjectile:
	if player == null or player.get_parent() == null:
		return null
	var field := COMBAT_PROJECTILE_SCENE.instantiate() as CombatProjectile
	if field == null:
		return null
	field.behavior = CombatProjectile.Behavior.AOE_FIELD
	field.owner_node = player
	field.damage = dmg
	field.sprite_index = f_idx
	field.tint_color = tint
	field.hit_radius = rad
	field.lifetime = life
	field.pulse_interval = 0.50
	field.expand_scale_from = scale_from
	field.expand_scale_to = scale_to
	field.cancel_on_owner_death = true
	field.global_position = pos
	player.get_parent().add_child(field)
	_spawned_effects.append(field)
	return field
