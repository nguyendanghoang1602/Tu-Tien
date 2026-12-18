class_name EquipmentSaveSystem
extends RefCounted
## Versioned JSON Save/Load compatibility layer for the Cultivation Weapon & Artifact System.
## Safely migrates older or partial save files by supplying defaults without crashing or corrupting state.

const SAVE_VERSION: int = 1
const DEFAULT_SAVE_PATH: String = "user://cultivation_equipment_save.json"


static func build_save_payload(equipment: EquipmentManager, energy: SpiritualEnergySystem = null) -> Dictionary:
	var payload: Dictionary = {
		"save_version": SAVE_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"equipment": equipment.serialize_state() if equipment != null else {},
		"spiritual_energy": {
			"current_energy": energy.current_energy if energy != null else 200.0,
		},
	}
	return payload


static func save_to_file(
	equipment: EquipmentManager,
	energy: SpiritualEnergySystem = null,
	path: String = DEFAULT_SAVE_PATH
) -> Dictionary:
	if equipment == null:
		return {"ok": false, "reason": "missing_equipment_manager"}
	var payload: Dictionary = build_save_payload(equipment, energy)
	var json_text: String = JSON.stringify(payload, "\t")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "reason": "file_open_failed", "error": FileAccess.get_open_error()}
	file.store_string(json_text)
	file.close()
	return {"ok": true, "path": path, "save_version": SAVE_VERSION}


static func load_from_file(
	equipment: EquipmentManager,
	energy: SpiritualEnergySystem = null,
	path: String = DEFAULT_SAVE_PATH
) -> Dictionary:
	if equipment == null:
		return {"ok": false, "reason": "missing_equipment_manager"}
	if not FileAccess.file_exists(path):
		return {"ok": false, "reason": "file_not_found"}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "reason": "file_open_failed"}
	var text: String = file.get_as_text()
	file.close()
	return load_from_json_string(text, equipment, energy)


static func load_from_json_string(
	json_text: String,
	equipment: EquipmentManager,
	energy: SpiritualEnergySystem = null
) -> Dictionary:
	if equipment == null:
		return {"ok": false, "reason": "missing_equipment_manager"}
	var parsed: Variant = JSON.parse_string(json_text)
	if not (parsed is Dictionary):
		return {"ok": false, "reason": "invalid_json"}

	var root: Dictionary = _migrate_payload(parsed as Dictionary)
	var eq_data: Variant = root.get("equipment", {})
	if eq_data is Dictionary:
		equipment.deserialize_state(eq_data as Dictionary)
	else:
		equipment.deserialize_state({})

	if energy != null:
		var se: Variant = root.get("spiritual_energy", {})
		if se is Dictionary and (se as Dictionary).has("current_energy"):
			energy.current_energy = clampf(float((se as Dictionary)["current_energy"]), 0.0, energy.max_energy)
			energy.energy_changed.emit(energy.current_energy, energy.max_energy)

	return {"ok": true, "save_version": int(root.get("save_version", SAVE_VERSION)), "migrated": bool(root.get("_migrated", false))}


## Migrates legacy (v0 / partial) save payloads cleanly to SAVE_VERSION with safe defaults.
static func _migrate_payload(raw: Dictionary) -> Dictionary:
	var ver: int = int(raw.get("save_version", 0))
	var out: Dictionary = raw.duplicate(true)
	if ver < SAVE_VERSION:
		out["_migrated"] = true
		# Legacy format might store equipment fields directly at root instead of under "equipment"
		if not out.has("equipment"):
			var eq: Dictionary = {}
			for k in ["owned_weapons", "owned_artifacts", "slots", "unlocked_artifact_slots", "cultivation_realm", "cultivation_path", "enhancement_materials"]:
				if out.has(k):
					eq[k] = out[k]
			out["equipment"] = eq
		var eq_dict: Dictionary = out["equipment"] as Dictionary
		if not eq_dict.has("unlocked_artifact_slots"):
			eq_dict["unlocked_artifact_slots"] = 5
		if not eq_dict.has("selected_artifact_slot_index"):
			eq_dict["selected_artifact_slot_index"] = 0
		if not eq_dict.has("cultivation_realm"):
			eq_dict["cultivation_realm"] = 5
		if not eq_dict.has("cultivation_path"):
			eq_dict["cultivation_path"] = "sword_cultivation"
		if not eq_dict.has("enhancement_materials"):
			eq_dict["enhancement_materials"] = 5000
		if not out.has("spiritual_energy"):
			out["spiritual_energy"] = {"current_energy": 200.0}
		out["save_version"] = SAVE_VERSION
	else:
		out["_migrated"] = false
	return out
