class_name EquipmentDatabase
extends RefCounted
## Central loader and index for all data-driven Weapon, Artifact, Element, Rarity,
## Evolution, Spirit, Skill Tree, Synergy, and Combination .tres resources.

var rarities: Dictionary = {}            # RarityData.Tier -> RarityData
var elements: Dictionary = {}            # ElementData.ElementType -> ElementData
var weapons: Dictionary = {}             # StringName(weapon_id) -> WeaponData
var weapons_by_category: Dictionary = {} # WeaponData.WeaponCategory -> WeaponData
var artifacts: Dictionary = {}           # StringName(artifact_id) -> ArtifactData
var artifacts_by_category: Dictionary = {} # ArtifactData.ArtifactCategory -> ArtifactData
var weapon_evolutions: Dictionary = {}   # WeaponData.WeaponCategory -> EvolutionData
var artifact_evolutions: Dictionary = {} # ArtifactData.ArtifactCategory -> EvolutionData
var spirits: Dictionary = {}             # StringName(spirit_id) -> WeaponSpiritData
var skill_trees: Dictionary = {}         # WeaponData.WeaponCategory -> WeaponSkillTree
var synergies: Array[CultivationSynergyData] = []
var combinations: Array[CombinationData] = []

var _loaded: bool = false


func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_load_dir_into("res://resources/rarities", func(res: Resource) -> void:
		if res is RarityData:
			rarities[(res as RarityData).tier] = res
	)
	_load_dir_into("res://resources/elements", func(res: Resource) -> void:
		if res is ElementData:
			elements[(res as ElementData).element_type] = res
	)
	_load_dir_into("res://resources/weapons", func(res: Resource) -> void:
		if res is WeaponData:
			var w: WeaponData = res
			weapons[w.weapon_id] = w
			weapons_by_category[w.category] = w
	)
	_load_dir_into("res://resources/artifacts", func(res: Resource) -> void:
		if res is ArtifactData:
			var a: ArtifactData = res
			artifacts[a.artifact_id] = a
			artifacts_by_category[a.category] = a
	)
	_load_dir_into("res://resources/weapon_evolution", func(res: Resource) -> void:
		if res is EvolutionData:
			var ev: EvolutionData = res
			if ev.is_artifact_chain:
				artifact_evolutions[ev.target_category_id] = ev
			else:
				weapon_evolutions[ev.target_category_id] = ev
	)
	_load_dir_into("res://resources/weapon_spirits", func(res: Resource) -> void:
		if res is WeaponSpiritData:
			spirits[(res as WeaponSpiritData).spirit_id] = res
	)
	_load_dir_into("res://resources/weapon_skills", func(res: Resource) -> void:
		if res is WeaponSkillTree:
			skill_trees[(res as WeaponSkillTree).weapon_category] = res
	)
	_load_dir_into("res://resources/synergies", func(res: Resource) -> void:
		if res is CultivationSynergyData:
			synergies.append(res)
		elif res is CombinationData:
			combinations.append(res)
	)


func _load_dir_into(dir_path: String, handler: Callable) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".tres"):
			var res: Resource = load("%s/%s" % [dir_path, fname])
			if res != null:
				handler.call(res)
		fname = dir.get_next()
	dir.list_dir_end()


func get_rarity(tier: RarityData.Tier) -> RarityData:
	ensure_loaded()
	return rarities.get(tier, null)


func get_element(elem: ElementData.ElementType) -> ElementData:
	ensure_loaded()
	return elements.get(elem, null)


func get_weapon_evolution(category: WeaponData.WeaponCategory) -> EvolutionData:
	ensure_loaded()
	return weapon_evolutions.get(int(category), null)


func get_artifact_evolution(category: ArtifactData.ArtifactCategory) -> EvolutionData:
	ensure_loaded()
	return artifact_evolutions.get(int(category), null)


func get_skill_tree(category: WeaponData.WeaponCategory) -> WeaponSkillTree:
	ensure_loaded()
	return skill_trees.get(category, null)


func get_default_spirit_for_weapon(category: WeaponData.WeaponCategory) -> WeaponSpiritData:
	ensure_loaded()
	var map: Dictionary = {
		WeaponData.WeaponCategory.SWORD: &"spirit_azure_sword",
		WeaponData.WeaponCategory.SABER: &"spirit_crimson_saber",
		WeaponData.WeaponCategory.SPEAR: &"spirit_thunder_spear",
		WeaponData.WeaponCategory.HALBERD: &"spirit_sky_halberd",
		WeaponData.WeaponCategory.FIST: &"spirit_mountain_fist",
		WeaponData.WeaponCategory.FAN: &"spirit_gale_fan",
		WeaponData.WeaponCategory.STAFF: &"spirit_dao_staff",
		WeaponData.WeaponCategory.SICKLE: &"spirit_nether_sickle",
	}
	var sid: StringName = map.get(category, &"spirit_azure_sword")
	return spirits.get(sid, null)


func get_default_spirit_for_artifact(category: ArtifactData.ArtifactCategory) -> WeaponSpiritData:
	ensure_loaded()
	if category in [ArtifactData.ArtifactCategory.JADE_PENDANT, ArtifactData.ArtifactCategory.SPIRITUAL_GOURD, ArtifactData.ArtifactCategory.MAGICAL_PAGODA, ArtifactData.ArtifactCategory.SPIRITUAL_BELL]:
		return spirits.get(&"spirit_jade_lotus", null)
	return spirits.get(&"spirit_void_wheel", null)
