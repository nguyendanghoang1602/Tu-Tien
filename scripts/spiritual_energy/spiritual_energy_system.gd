class_name SpiritualEnergySystem
extends Node
## Reusable Spiritual Energy (Linh Luc) resource system separate from Player HP.
## Manages max/current energy, skill & artifact consumption, and smooth regeneration.

signal energy_changed(current: float, maximum: float)
signal energy_insufficient(required: float, current: float)

@export_range(10.0, 9999.0, 10.0) var base_max_energy: float = 200.0
@export_range(0.0, 200.0, 1.0) var base_regen_per_second: float = 14.0

var max_energy: float = 200.0
var current_energy: float = 200.0
var bonus_max_energy: float = 0.0
var bonus_regen_per_second: float = 0.0
var regen_paused: bool = false


func _ready() -> void:
	max_energy = base_max_energy
	current_energy = max_energy
	energy_changed.emit(current_energy, max_energy)


func _physics_process(delta: float) -> void:
	if regen_paused or current_energy >= max_energy:
		return
	var rate: float = maxf(base_regen_per_second + bonus_regen_per_second, 0.0)
	if rate <= 0.0:
		return
	current_energy = minf(current_energy + rate * delta, max_energy)
	energy_changed.emit(current_energy, max_energy)


func apply_bonus(add_max_energy: float, add_regen: float = 0.0) -> void:
	bonus_max_energy = maxf(add_max_energy, 0.0)
	bonus_regen_per_second = maxf(add_regen, 0.0)
	var new_max: float = maxf(base_max_energy + bonus_max_energy, 10.0)
	if not is_equal_approx(max_energy, new_max):
		max_energy = new_max
		current_energy = clampf(current_energy, 0.0, max_energy)
		energy_changed.emit(current_energy, max_energy)


func can_spend(cost: float) -> bool:
	return cost <= 0.0 or current_energy >= cost


func spend(cost: float) -> bool:
	if cost <= 0.0:
		return true
	if current_energy < cost:
		energy_insufficient.emit(cost, current_energy)
		return false
	current_energy = maxf(current_energy - cost, 0.0)
	energy_changed.emit(current_energy, max_energy)
	return true


func restore(amount: float) -> float:
	if amount <= 0.0:
		return 0.0
	var prev: float = current_energy
	current_energy = minf(current_energy + amount, max_energy)
	var gained: float = current_energy - prev
	if gained > 0.0:
		energy_changed.emit(current_energy, max_energy)
	return gained


func reset_full() -> void:
	current_energy = max_energy
	energy_changed.emit(current_energy, max_energy)
