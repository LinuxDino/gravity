class_name Inventory
extends Node
## Shared team inventory (co-op friendly: everyone builds from one pile).
## Host changes it; a MultiplayerSynchronizer copies it to clients.

signal changed

const RAW_TYPES: Array[String] = ["rock", "metal", "crystal"]
const ORE_TYPES: Array[String] = ["copper", "gold"]
const PART_TYPES: Array[String] = ["plate", "circuit", "thruster", "wire"]
const TYPES: Array[String] = ["rock", "metal", "crystal", "plate", "circuit", "thruster", "energy", "copper", "gold", "wire", "research"]
## Which resource each planet layer gives.
const LAYER_RESOURCE: Array[String] = ["rock", "metal", "crystal", "metal", "crystal"]

@export var rock: int = 0:
	set(v):
		rock = v
		changed.emit()
@export var metal: int = 0:
	set(v):
		metal = v
		changed.emit()
@export var crystal: int = 0:
	set(v):
		crystal = v
		changed.emit()
@export var plate: int = 0:
	set(v):
		plate = v
		changed.emit()
@export var circuit: int = 0:
	set(v):
		circuit = v
		changed.emit()
@export var thruster: int = 0:
	set(v):
		thruster = v
		changed.emit()
@export var energy: int = 0:
	set(v):
		energy = v
		changed.emit()
@export var copper: int = 0:
	set(v):
		copper = v
		changed.emit()
@export var gold: int = 0:
	set(v):
		gold = v
		changed.emit()
@export var wire: int = 0:
	set(v):
		wire = v
		changed.emit()
## Skill-tree currency (crafted from gold at the workbench, also earned by milestones).
@export var research: int = 0:
	set(v):
		research = v
		changed.emit()


func amount(type: String) -> int:
	return int(get(type))


func add(type: String, n: int) -> void:
	set(type, amount(type) + n)


func can_afford(cost: Dictionary) -> bool:
	for t: String in cost:
		if amount(t) < int(cost[t]):
			return false
	return true


func spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for t: String in cost:
		add(t, -int(cost[t]))
	return true


func to_dict() -> Dictionary:
	var d := {}
	for t in TYPES:
		d[t] = amount(t)
	return d


func from_dict(d: Dictionary) -> void:
	for t in TYPES:
		set(t, int(d.get(t, 0)))


static func resource_for_layer(layer: int) -> String:
	return LAYER_RESOURCE[clampi(layer, 0, LAYER_RESOURCE.size() - 1)]


static func units_for(rock_mass: float) -> int:
	return maxi(1, ceili(rock_mass))
