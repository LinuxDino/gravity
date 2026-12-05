class_name Upgrades
extends Node
## The team skill tree (host changes, synced to everyone).
## Four "levelled" skills keep their old properties (mining, jetpack,
## ship_thrust, tractor) so saves and older code still work: factor(key) =
## 1 + 0.35 * level. Everything else lives in `skills` (key -> level).
## `stats` holds team counters (crafted, ore mined, ...) for achievements.

@export var mining: int = 0
@export var jetpack: int = 0
@export var ship_thrust: int = 0
@export var tractor: int = 0
## Unlocked tree skills: key -> level. Replaced (not edited in place) so it syncs.
@export var skills: Dictionary = {}
## Team counters for achievements. Replaced on change so it syncs.
@export var stats: Dictionary = {}

## Legacy levelled upgrades (stored in their own properties).
const KEYS: Array[String] = ["mining", "jetpack", "ship_thrust", "tractor"]
const MAX_LEVEL := 5

## The tree. col = branch (0 Mining, 1 Mobility, 2 Industry, 3 Science), row = tier.
## max: levels; base: cost per level (x level); req: {skill: level needed}.
const SKILLS := {
	# --- Mining
	"mining": {"name": "Mining Beam", "desc": "Drill faster.", "col": 0, "row": 0, "max": 5,
		"base": {"metal": 6, "crystal": 2}, "req": {}},
	"prospector": {"name": "Prospector", "desc": "Ore deposits give +65% ore chunks.", "col": 0, "row": 1, "max": 1,
		"base": {"research": 2, "copper": 6}, "req": {"mining": 1}},
	"big_bore": {"name": "Big Bore", "desc": "Drill hole 30% wider.", "col": 0, "row": 2, "max": 1,
		"base": {"research": 3, "metal": 10}, "req": {"mining": 2}},
	"turbo_miner": {"name": "Turbo Miners", "desc": "Auto-Miners dig 60% faster.", "col": 0, "row": 3, "max": 1,
		"base": {"research": 5, "gold": 4}, "req": {"big_bore": 1}},
	# --- Mobility
	"jetpack": {"name": "Jetpack Tank", "desc": "More jetpack fuel.", "col": 1, "row": 0, "max": 5,
		"base": {"rock": 10, "metal": 4}, "req": {}},
	"moon_boots": {"name": "Moon Boots", "desc": "Run 20% faster, jump higher.", "col": 1, "row": 1, "max": 1,
		"base": {"research": 1, "rock": 20}, "req": {"jetpack": 1}},
	"ship_thrust": {"name": "Ship Thrusters", "desc": "JUNK-01 goes zoom.", "col": 1, "row": 2, "max": 5,
		"base": {"plate": 2, "thruster": 1}, "req": {}},
	"tractor": {"name": "Tractor Beams", "desc": "Pull heavier things.", "col": 1, "row": 3, "max": 5,
		"base": {"circuit": 2, "crystal": 4}, "req": {}},
	# --- Industry
	"fast_belts": {"name": "Greased Belts", "desc": "Conveyors run 60% faster.", "col": 2, "row": 0, "max": 1,
		"base": {"research": 1, "wire": 4}, "req": {}},
	"overclock": {"name": "Overclock", "desc": "Fabricators and miners work 40% faster.", "col": 2, "row": 1, "max": 1,
		"base": {"research": 3, "circuit": 2}, "req": {"fast_belts": 1}},
	"mega_magnet": {"name": "Mega Magnets", "desc": "Rock Magnets reach 50% further.", "col": 2, "row": 2, "max": 1,
		"base": {"research": 3, "copper": 10}, "req": {"overclock": 1}},
	# --- Science
	"lab_rat": {"name": "Lab Rat", "desc": "Unlocks bulk Research Data at the workbench.", "col": 3, "row": 0, "max": 1,
		"base": {"research": 1, "crystal": 4}, "req": {}},
	"hole_whisperer": {"name": "Hole Whisperer", "desc": "The black hole evaporates 25% slower.", "col": 3, "row": 1, "max": 1,
		"base": {"research": 4, "gold": 4}, "req": {"lab_rat": 1}},
	"snack_science": {"name": "Snack Science", "desc": "Everything you feed the hole counts 25% more.", "col": 3, "row": 2, "max": 1,
		"base": {"research": 6, "gold": 6}, "req": {"hole_whisperer": 1}},
}
const BRANCHES: Array[String] = ["Mining", "Mobility", "Industry", "Science"]
## Old name, still used by a few callers.
const INFO := SKILLS


func level(key: String) -> int:
	if key in KEYS:
		return int(get(key))
	return int(skills.get(key, 0))


func max_level(key: String) -> int:
	return int(SKILLS[key]["max"]) if SKILLS.has(key) else 0


func has_skill(key: String) -> bool:
	return level(key) > 0


## value if the skill is unlocked, else 1.0 (for multiplier-style effects).
func mult(key: String, value: float) -> float:
	return value if has_skill(key) else 1.0


## Team skill multiplier from anywhere (1.0 when there's no World, e.g. the showcase).
static func team_mult(tree: SceneTree, key: String, value: float) -> float:
	var w := tree.get_first_node_in_group("world") as World if tree else null
	return w.upgrades.mult(key, value) if w else 1.0


func factor(key: String) -> float:
	return 1.0 + 0.35 * level(key)


func cost(key: String) -> Dictionary:
	var c := {}
	var base: Dictionary = SKILLS[key]["base"]
	for r: String in base:
		c[r] = int(base[r]) * (level(key) + 1)
	return c


## Prerequisites met?
func requirements_met(key: String) -> bool:
	var req: Dictionary = SKILLS[key]["req"]
	for k: String in req:
		if level(k) < int(req[k]):
			return false
	return true


## Why `key` can't be bought right now ("" = it can, ignoring cost).
func blocker(key: String) -> String:
	if not SKILLS.has(key):
		return "Unknown skill"
	if level(key) >= max_level(key):
		return "Maxed"
	if not requirements_met(key):
		var req: Dictionary = SKILLS[key]["req"]
		var names := []
		for k: String in req:
			names.append(String(SKILLS[k]["name"]))
		return "Needs " + ", ".join(names)
	return ""


## Host: raise a skill one level (caller checks blocker + pays).
func raise(key: String) -> void:
	if key in KEYS:
		set(key, level(key) + 1)
	else:
		var s := skills.duplicate()
		s[key] = level(key) + 1
		skills = s


func stat(key: String) -> int:
	return int(stats.get(key, 0))


## Host: bump a team counter.
func add_stat(key: String, n: int) -> void:
	var s := stats.duplicate()
	s[key] = int(s.get(key, 0)) + n
	stats = s


func to_dict() -> Dictionary:
	var d := {}
	for k in KEYS:
		d[k] = level(k)
	d["skills"] = skills.duplicate()
	d["stats"] = stats.duplicate()
	return d


func from_dict(d: Dictionary) -> void:
	for k in KEYS:
		set(k, int(d.get(k, 0)))
	skills = (d.get("skills", {}) as Dictionary).duplicate()
	stats = (d.get("stats", {}) as Dictionary).duplicate()
