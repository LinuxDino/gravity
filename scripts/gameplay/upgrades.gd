class_name Upgrades
extends Node
## Team upgrades (host changes, synced). factor(key) = 1 + 0.35 * level.

@export var mining: int = 0
@export var jetpack: int = 0
@export var ship_thrust: int = 0
@export var tractor: int = 0

const KEYS: Array[String] = ["mining", "jetpack", "ship_thrust", "tractor"]
const INFO := {
	"mining": {"name": "Mining Beam", "desc": "Mine faster.", "base": {"metal": 6, "crystal": 2}},
	"jetpack": {"name": "Jetpack Tank", "desc": "More jetpack fuel.", "base": {"rock": 10, "metal": 4}},
	"ship_thrust": {"name": "Ship Thrusters", "desc": "JUNK-01 goes zoom.", "base": {"plate": 2, "thruster": 1}},
	"tractor": {"name": "Tractor Beams", "desc": "Pull heavier things.", "base": {"circuit": 2, "crystal": 4}},
}
const MAX_LEVEL := 5


func level(key: String) -> int:
	return int(get(key))


func factor(key: String) -> float:
	return 1.0 + 0.35 * level(key)


func cost(key: String) -> Dictionary:
	var c := {}
	var base: Dictionary = INFO[key]["base"]
	for r: String in base:
		c[r] = int(base[r]) * (level(key) + 1)
	return c


func to_dict() -> Dictionary:
	var d := {}
	for k in KEYS:
		d[k] = level(k)
	return d


func from_dict(d: Dictionary) -> void:
	for k in KEYS:
		set(k, int(d.get(k, 0)))
