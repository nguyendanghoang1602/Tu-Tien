class_name WeaponController
extends Node
## Executes combat attacks, combos, weapon skills, VFX, and SFX for all 8 primary weapon categories.
## Designed to cooperate cleanly with Player's existing AttackArea, AnimatedSprite2D, and SwordSlashEffect.

signal weapon_attack_executed(weapon: WeaponInstance, combo_step: int, damage: int)
signal weapon_skill_executed(weapon: WeaponInstance, skill_name: String, damage: int)

const COMBAT_PROJECTILE_SCENE: PackedScene = preload("res://scenes/weapons/combat_projectile.tscn")
const SWORD_SLASH_SCENE: PackedScene = preload("res://scenes/effects/sword_slash_effect.tscn")
const WEAPON_VFX_BURST_SCENE: PackedScene = preload("res://scenes/effects/weapon_vfx_burst.tscn")

var player: CharacterBody2D = null
var equipment: EquipmentManager = null
var energy_system: SpiritualEnergySystem = null

var combo_index: int = 0
var combo_reset_timer: float = 0.0
var skill_cooldown_timer: float = 0.0
var _sfx_player: AudioStreamPlayer = null


func _ready() -> void:
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "WeaponSfxPlayer"
	_sfx_player.volume_db = -5.0
	add_child(_sfx_player)


func setup(p_player: CharacterBody2D, p_equipment: EquipmentManager, p_energy: SpiritualEnergySystem) -> void:
	player = p_player
	equipment = p_equipment
	energy_system = p_energy


func _physics_process(delta: float) -> void:
	if combo_reset_timer > 0.0:
		combo_reset_timer = maxf(combo_reset_timer - delta, 0.0)
		if combo_reset_timer == 0.0:
			combo_index = 0
	if skill_cooldown_timer > 0.0:
		skill_cooldown_timer = maxf(skill_cooldown_timer - delta, 0.0)


func get_active_weapon() -> WeaponInstance:
	return equipment.get_main_weapon() if equipment != null else null


func get_effective_cooldown(fallback: float = 0.45) -> float:
	var w: WeaponInstance = get_active_weapon()
	var base_cd: float = w.data.base_cooldown if (w != null and w.data != null) else fallback
	var spd: float = equipment.total_stats.attack_speed if equipment != null else 0.0
	return clampf(base_cd / maxf(1.0 + spd, 0.45), 0.16, 1.50)


func get_effective_active_delay(fallback: float = 0.07) -> float:
	var w: WeaponInstance = get_active_weapon()
	return w.data.active_delay if (w != null and w.data != null) else fallback


func get_effective_active_duration(fallback: float = 0.20) -> float:
	var w: WeaponInstance = get_active_weapon()
	return w.data.active_duration if (w != null and w.data != null) else fallback


func get_effective_hitbox_params() -> Dictionary:
	var w: WeaponInstance = get_active_weapon()
	var bonus_range: float = equipment.total_stats.attack_range if equipment != null else 0.0
	if w == null or w.data == null:
		return {"reach": 38.0 + bonus_range, "width": 32.0, "depth": 28.0}
	var wd: WeaponData = w.data
	var width: float = wd.hitbox_width
	var depth: float = wd.hitbox_depth
	var reach: float = wd.reach + bonus_range * 0.5
	# Halberd alternates between wide sweep and long thrust!
	if wd.attack_pattern == WeaponData.AttackPattern.SWEEP_THRUST:
		if combo_index % 2 == 1:
			width = 24.0
			depth = 56.0
			reach += 12.0
		else:
			width = 58.0
			depth = 34.0
	return {"reach": reach, "width": width, "depth": depth}


func locks_movement_during_attack() -> bool:
	var w: WeaponInstance = get_active_weapon()
	if w != null and w.data != null:
		return w.data.locks_movement
	return true


func compute_attack_damage(skill_mult: float = 1.0, use_magic_weight: bool = false) -> int:
	if equipment == null:
		return int(roundf(25.0 * skill_mult))
	var st: EquipmentStats = equipment.total_stats
	var w: WeaponInstance = get_active_weapon()
	var raw: float = 25.0
	if w != null and w.data != null:
		if use_magic_weight or w.data.category in [WeaponData.WeaponCategory.FAN, WeaponData.WeaponCategory.STAFF]:
			raw = st.magical_damage * 1.05 + st.physical_damage * 0.35
		else:
			raw = st.physical_damage + st.magical_damage * 0.30
		raw = maxf(raw, 15.0)
	raw *= (1.0 + st.elemental_damage * 0.5 + st.skill_effectiveness * 0.25) * skill_mult
	# Deterministic-safe crit roll
	if randf() < st.crit_chance:
		raw *= (1.5 + st.crit_damage)
	return maxi(int(roundf(raw)), 1)


## Called by Player when starting a basic weapon attack. Plays distinct SFX, advances combo,
## spawns weapon-specific slash VFX & projectiles, and returns the damage value for the melee hitbox.
func execute_basic_attack(facing_vec: Vector2, facing_dir_name: String) -> int:
	var w: WeaponInstance = get_active_weapon()
	if w == null or w.data == null or player == null:
		return 25

	var wd: WeaponData = w.data
	combo_index = (combo_index % maxi(wd.combo_steps, 1)) + 1
	combo_reset_timer = 1.15

	_play_weapon_sfx(wd)

	var combo_mult: float = 1.0 + float(combo_index - 1) * 0.14
	var dmg: int = compute_attack_damage(combo_mult, wd.category in [WeaponData.WeaponCategory.FAN, WeaponData.WeaponCategory.STAFF])
	var dir: Vector2 = facing_vec.normalized() if facing_vec.length_squared() > 0.001 else Vector2.DOWN

	_spawn_slash_visual(wd, facing_dir_name, dir)
	_spawn_pattern_attack_effects(w, wd, dir, dmg)

	weapon_attack_executed.emit(w, combo_index, dmg)
	return dmg


func _play_weapon_sfx(wd: WeaponData) -> void:
	if _sfx_player != null and wd.attack_sfx != null:
		_sfx_player.stream = wd.attack_sfx
		_sfx_player.pitch_scale = randf_range(0.95, 1.08)
		_sfx_player.play()


func _spawn_slash_visual(wd: WeaponData, _facing_dir_name: String, dir: Vector2) -> void:
	if player == null or player.get_parent() == null:
		return

	# Spawn spectacular category-specific pixel-art arc/thrust/shockwave VFX
	var burst := WEAPON_VFX_BURST_SCENE.instantiate() as Node2D
	if burst != null:
		var burst_scale: float = 1.35
		var offset_dist: float = 24.0
		var is_radial: bool = false
		match wd.category:
			WeaponData.WeaponCategory.SWORD:
				burst_scale = 1.40
				offset_dist = 24.0
			WeaponData.WeaponCategory.SABER:
				burst_scale = 1.65
				offset_dist = 26.0
			WeaponData.WeaponCategory.SPEAR:
				burst_scale = 1.50
				offset_dist = 36.0
			WeaponData.WeaponCategory.HALBERD:
				burst_scale = 1.60
				offset_dist = 26.0
			WeaponData.WeaponCategory.FIST:
				burst_scale = 1.25
				offset_dist = 18.0
				is_radial = true
			WeaponData.WeaponCategory.FAN:
				burst_scale = 1.35
				offset_dist = 24.0
			WeaponData.WeaponCategory.STAFF:
				burst_scale = 1.40
				offset_dist = 26.0
			WeaponData.WeaponCategory.SICKLE:
				burst_scale = 1.45
				offset_dist = 24.0
		burst.global_position = player.global_position + Vector2(0.0, -14.0) + dir * offset_dist
		player.get_parent().add_child(burst)
		if burst.has_method(&"setup"):
			burst.call(&"setup", int(wd.category), dir, burst_scale, wd.vfx_tint, is_radial)

	# Keep classic layered Sword Qi arc on Sword & Saber attacks for extra Xianxia crispness
	if wd.category in [WeaponData.WeaponCategory.SWORD, WeaponData.WeaponCategory.SABER]:
		var fx := SWORD_SLASH_SCENE.instantiate() as Node2D
		if fx != null:
			fx.global_position = player.global_position + Vector2(0.0, -14.0) + dir * 24.0
			fx.modulate = wd.vfx_tint
			fx.scale = Vector2.ONE * (1.40 if wd.category == WeaponData.WeaponCategory.SABER else 1.20)
			player.get_parent().add_child(fx)
			if fx.has_method(&"setup"):
				fx.call(&"setup", dir)


func _spawn_pattern_attack_effects(w: WeaponInstance, wd: WeaponData, dir: Vector2, dmg: int) -> void:
	var origin: Vector2 = player.global_position + Vector2(0.0, -14.0) + dir * 18.0
	match wd.attack_pattern:
		WeaponData.AttackPattern.MELEE_COMBO:
			# Sword: 3rd combo finisher (or Lv>=10) unleashes a Sword Qi wave!
			if combo_index >= wd.combo_steps or w.level >= 10:
				_spawn_projectile(origin, dir, CombatProjectile.Behavior.LINEAR, wd.projectile_speed, wd.projectile_range, int(dmg * 0.75), wd.projectile_index, wd.vfx_tint, 16.0, 0.9)

		WeaponData.AttackPattern.HEAVY_ARC:
			# Saber: heavy blazing crescent arc wave
			_spawn_projectile(origin, dir, CombatProjectile.Behavior.PIERCING, wd.projectile_speed, 130.0, int(dmg * 0.65), wd.projectile_index, wd.vfx_tint, 24.0, 0.55)

		WeaponData.AttackPattern.PIERCING_THRUST:
			# Spear: fast piercing lightning lance streak
			_spawn_projectile(origin, dir, CombatProjectile.Behavior.PIERCING, wd.projectile_speed, wd.projectile_range * 0.72, int(dmg * 0.70), wd.projectile_index, wd.vfx_tint, 14.0, 0.52)

		WeaponData.AttackPattern.SWEEP_THRUST:
			# Halberd: 3rd combo unleashes a ground-splitting earth shockwave
			if combo_index >= wd.combo_steps:
				_spawn_aoe(origin + dir * 24.0, int(dmg * 0.85), 1, wd.vfx_tint, 44.0, 0.45, 0.55, 1.35)

		WeaponData.AttackPattern.RAPID_PUNCH:
			# Fist: 4th combo punch emits a golden martial qi shockwave
			if combo_index >= wd.combo_steps:
				_spawn_aoe(origin + dir * 12.0, int(dmg * 0.90), 1, wd.vfx_tint, 42.0, 0.42, 0.5, 1.3)

		WeaponData.AttackPattern.WIND_PROJECTILE:
			# Folding Fan: fires mobile wind blade projectiles
			_spawn_projectile(origin, dir, CombatProjectile.Behavior.LINEAR, wd.projectile_speed, wd.projectile_range, dmg, wd.projectile_index, wd.vfx_tint, 16.0, 1.0)
			if combo_index >= wd.combo_steps:
				_spawn_projectile(origin, dir.rotated(0.24), CombatProjectile.Behavior.LINEAR, wd.projectile_speed * 0.95, wd.projectile_range, int(dmg * 0.75), wd.projectile_index, wd.vfx_tint, 14.0, 0.95)
				_spawn_projectile(origin, dir.rotated(-0.24), CombatProjectile.Behavior.LINEAR, wd.projectile_speed * 0.95, wd.projectile_range, int(dmg * 0.75), wd.projectile_index, wd.vfx_tint, 14.0, 0.95)

		WeaponData.AttackPattern.SPIRIT_CAST:
			# Staff: fires homing-assisted luminous spirit orbs
			_spawn_projectile(origin, dir, CombatProjectile.Behavior.LINEAR, wd.projectile_speed, wd.projectile_range, dmg, wd.projectile_index, wd.vfx_tint, 16.0, 1.15)
			if combo_index >= wd.combo_steps:
				_spawn_projectile(origin, dir.rotated(0.28), CombatProjectile.Behavior.LINEAR, wd.projectile_speed, wd.projectile_range * 0.9, int(dmg * 0.7), wd.projectile_index, wd.vfx_tint, 14.0, 1.0)
				_spawn_projectile(origin, dir.rotated(-0.28), CombatProjectile.Behavior.LINEAR, wd.projectile_speed, wd.projectile_range * 0.9, int(dmg * 0.7), wd.projectile_index, wd.vfx_tint, 14.0, 1.0)

		WeaponData.AttackPattern.RETURNING_SICKLE:
			# Sickle: throws spinning returning boomerang sickle!
			var p := _spawn_projectile(origin, dir, CombatProjectile.Behavior.RETURNING, wd.projectile_speed, wd.projectile_range, int(dmg * 0.82), wd.projectile_index, wd.vfx_tint, 18.0, 1.8)
			if p != null:
				p.spin_speed = 16.0


## Executes the equipped weapon's active skill (bound to K) with Spiritual Energy & Cooldown.
func execute_active_skill(facing_vec: Vector2) -> Dictionary:
	var w: WeaponInstance = get_active_weapon()
	if w == null or w.data == null or player == null:
		return {"ok": false, "reason": "no_weapon"}
	if bool(player.get("is_dead")):
		return {"ok": false, "reason": "player_dead"}
	if skill_cooldown_timer > 0.0:
		return {"ok": false, "reason": "on_cooldown", "remaining": skill_cooldown_timer}

	var wd: WeaponData = w.data
	var tree: WeaponSkillTree = equipment.db.get_skill_tree(wd.category) if equipment != null else null
	var active_skill: WeaponSkillData = tree.get_skill(w.active_skill_id) if (tree != null and w.active_skill_id != &"") else null

	var cost: float = active_skill.spiritual_energy_cost if active_skill != null and active_skill.spiritual_energy_cost > 0.0 else wd.active_skill_energy_cost
	var base_cd: float = active_skill.cooldown if active_skill != null and active_skill.cooldown > 0.0 else wd.active_skill_cooldown
	var dmg_mult: float = active_skill.damage_coefficient if active_skill != null else wd.active_skill_damage_mult
	var skill_name: String = active_skill.display_name if active_skill != null else (wd.special_ability_names[0] if wd.special_ability_names.size() > 0 else "Weapon Skill")

	if energy_system != null and not energy_system.spend(cost):
		return {"ok": false, "reason": "insufficient_energy", "cost": cost}

	var cdr: float = equipment.total_stats.cooldown_reduction if equipment != null else 0.0
	skill_cooldown_timer = maxf(base_cd * (1.0 - cdr), 0.5)
	_play_weapon_sfx(wd)

	var dir: Vector2 = facing_vec.normalized() if facing_vec.length_squared() > 0.001 else Vector2.DOWN
	var dmg: int = compute_attack_damage(dmg_mult, wd.category in [WeaponData.WeaponCategory.FAN, WeaponData.WeaponCategory.STAFF])
	var origin: Vector2 = player.global_position + Vector2(0.0, -14.0)

	match wd.category:
		WeaponData.WeaponCategory.SWORD:
			# Sword Wave / Sword Rain: fan of 3 piercing sword waves
			for ang in [-0.26, 0.0, 0.26]:
				_spawn_projectile(origin + dir * 16.0, dir.rotated(ang), CombatProjectile.Behavior.PIERCING, 360.0, 290.0, dmg, 0, wd.vfx_tint, 18.0, 1.0)
		WeaponData.WeaponCategory.SABER:
			# Earth Cleaver: massive fiery shockwave + piercing saber wave
			_spawn_aoe(origin + dir * 48.0, dmg, 1, wd.vfx_tint, 62.0, 0.65, 0.6, 1.75)
			_spawn_projectile(origin + dir * 18.0, dir, CombatProjectile.Behavior.PIERCING, 300.0, 240.0, int(dmg * 0.85), 1, wd.vfx_tint, 26.0, 0.85)
		WeaponData.WeaponCategory.SPEAR:
			# Piercing Dragon: triple high-velocity piercing dragon lances
			for i in range(3):
				_spawn_projectile(origin + dir * float(18 + i * 16), dir, CombatProjectile.Behavior.PIERCING, 460.0, 340.0, int(dmg * 0.75), 2, wd.vfx_tint, 16.0, 0.8)
		WeaponData.WeaponCategory.HALBERD:
			# Heaven Splitter: full 360 crescent sweep formation + forward thrust
			_spawn_aoe(origin, dmg, 3, wd.vfx_tint, 78.0, 0.75, 0.7, 1.85)
			_spawn_projectile(origin + dir * 20.0, dir, CombatProjectile.Behavior.PIERCING, 350.0, 260.0, int(dmg * 0.8), 2, wd.vfx_tint, 22.0, 0.8)
		WeaponData.WeaponCategory.FIST:
			# Mountain Breaking Punch: explosive golden qi ring + 3 shockwaves
			_spawn_aoe(origin + dir * 36.0, dmg, 1, wd.vfx_tint, 72.0, 0.7, 0.6, 1.9)
			for ang in [-0.35, 0.0, 0.35]:
				_spawn_projectile(origin + dir * 14.0, dir.rotated(ang), CombatProjectile.Behavior.PIERCING, 320.0, 180.0, int(dmg * 0.65), 7, wd.vfx_tint, 18.0, 0.7)
		WeaponData.WeaponCategory.FAN:
			# Heavenly Tornado: pulsing wind vortex ahead + 4 wind blades
			_spawn_aoe(origin + dir * 84.0, int(dmg * 0.65), 2, wd.vfx_tint, 74.0, 2.2, 0.8, 1.6)
			for ang in [-0.4, -0.13, 0.13, 0.4]:
				_spawn_projectile(origin + dir * 16.0, dir.rotated(ang), CombatProjectile.Behavior.LINEAR, 380.0, 320.0, int(dmg * 0.6), 3, wd.vfx_tint, 15.0, 1.0)
		WeaponData.WeaponCategory.STAFF:
			# Spiritual Beam / Elemental Nova: piercing astral beam + protective nova ring
			_spawn_aoe(origin + dir * 68.0, dmg, 0, wd.vfx_tint, 82.0, 1.1, 0.75, 1.8)
			_spawn_projectile(origin + dir * 18.0, dir, CombatProjectile.Behavior.PIERCING, 420.0, 360.0, dmg, 4, wd.vfx_tint, 22.0, 0.95)
		WeaponData.WeaponCategory.SICKLE:
			# Reaping Storm: 3 spinning returning phantom sickles
			for ang in [-0.32, 0.0, 0.32]:
				var p := _spawn_projectile(origin + dir * 16.0, dir.rotated(ang), CombatProjectile.Behavior.RETURNING, 360.0, 250.0, int(dmg * 0.78), 5, wd.vfx_tint, 20.0, 2.0)
				if p != null:
					p.spin_speed = 18.0

	weapon_skill_executed.emit(w, skill_name, dmg)
	return {"ok": true, "skill_name": skill_name, "damage": dmg, "cooldown": skill_cooldown_timer}


func _spawn_projectile(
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
	field.pulse_interval = 0.42
	field.expand_scale_from = scale_from
	field.expand_scale_to = scale_to
	field.cancel_on_owner_death = true
	field.global_position = pos
	player.get_parent().add_child(field)
	return field
