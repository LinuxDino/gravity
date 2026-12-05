extends Node
## Local player profile (autoload "Profile"): cosmetics, saved in user://.

signal changed

const PATH := "user://profile.cfg"
const SUIT_COLORS: Array[Color] = [
	Color(1.0, 0.55, 0.15), Color(0.25, 0.75, 1.0), Color(0.55, 1.0, 0.35), Color(1.0, 0.35, 0.75),
	Color(0.95, 0.85, 0.2), Color(0.6, 0.4, 1.0), Color(0.95, 0.25, 0.25), Color(0.9, 0.9, 0.92),
]
const VISOR_COLORS: Array[Color] = [Color(0.3, 0.9, 1.0), Color(1.0, 0.6, 0.2), Color(0.6, 1.0, 0.4), Color(1.0, 0.3, 0.8), Color(1.0, 0.95, 0.5)]
const HELMETS: Array[String] = ["Bobble", "Tall", "Squashed"]
const HATS: Array[String] = ["None", "Party Hat", "Chef Hat", "Propeller Cap", "Crown", "Traffic Cone"]

## Hats unlocked by milestones (index -> how to unlock). Others start unlocked.
const HAT_UNLOCKS := {3: "make your first black hole", 5: "eat 60% of a planet", 4: "finish a Dyson sphere"}

var unlocked_hats: Array = []
## Achievement ids this player has unlocked (local, per player; see Achievements).
var achievements: Array = []
var tutorial_step: int = 0

## -1 color = use the slot color.
var cosmetics: Dictionary = {"color": -1, "visor": 0, "helmet": 0, "hat": 1}


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k: String in cosmetics:
			cosmetics[k] = int(cfg.get_value("cosmetics", k, cosmetics[k]))
		unlocked_hats = cfg.get_value("unlocks", "hats", [])
		tutorial_step = int(cfg.get_value("tutorial", "step", 0))
		achievements = cfg.get_value("unlocks", "achievements", [])


func set_tutorial_step(step: int) -> void:
	tutorial_step = step
	_save()


func hat_unlocked(i: int) -> bool:
	return not HAT_UNLOCKS.has(i) or i in unlocked_hats


## Returns true if this was new.
func unlock_hat(i: int) -> bool:
	if hat_unlocked(i):
		return false
	unlocked_hats.append(i)
	_save()
	return true


## Returns true if this was new.
func unlock_achievement(id: String) -> bool:
	if id in achievements:
		return false
	achievements.append(id)
	_save()
	return true


func set_value(key: String, value: int) -> void:
	cosmetics[key] = value
	_save()
	changed.emit()


func _save() -> void:
	var cfg := ConfigFile.new()
	for k: String in cosmetics:
		cfg.set_value("cosmetics", k, cosmetics[k])
	cfg.set_value("unlocks", "hats", unlocked_hats)
	cfg.set_value("unlocks", "achievements", achievements)
	cfg.set_value("tutorial", "step", tutorial_step)
	cfg.save(PATH)


func encode() -> String:
	return JSON.stringify(cosmetics)
