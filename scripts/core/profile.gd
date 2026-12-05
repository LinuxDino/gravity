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

## -1 color = use the slot color.
var cosmetics: Dictionary = {"color": -1, "visor": 0, "helmet": 0, "hat": 1}


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k: String in cosmetics:
			cosmetics[k] = int(cfg.get_value("cosmetics", k, cosmetics[k]))


func set_value(key: String, value: int) -> void:
	cosmetics[key] = value
	var cfg := ConfigFile.new()
	for k: String in cosmetics:
		cfg.set_value("cosmetics", k, cosmetics[k])
	cfg.save(PATH)
	changed.emit()


func encode() -> String:
	return JSON.stringify(cosmetics)
