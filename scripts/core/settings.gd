extends Node
## Global settings (autoload "Settings"), saved to user://settings.cfg.
## Quality presets scale the lensing ray-march steps (and shadows/glow).

signal quality_changed(quality: int)
signal changed

enum Quality { LOW, MEDIUM, HIGH }

const QUALITY_NAMES: Array[String] = ["Low", "Medium", "High"]
const LENSING_STEPS: Array[int] = [48, 96, 160]
const PATH := "user://settings.cfg"
const BUSES: Array[String] = ["Master", "Music", "SFX", "UI"]

var quality: int = Quality.HIGH:
	set(value):
		quality = clampi(value, Quality.LOW, Quality.HIGH)
		quality_changed.emit(quality)

## 0..1 per bus
var volumes: Dictionary = {"Master": 0.9, "Music": 0.7, "SFX": 0.9, "UI": 0.8}
var mouse_sensitivity: float = 1.0
var stick_sensitivity: float = 1.0
var invert_y: bool = false
var fov: float = 75.0
var fullscreen: bool = false
var reduce_motion: bool = false
var ui_scale: float = 1.0
## action -> {"key": physical keycode, "joy": joypad button} overrides
var bindings: Dictionary = {}


func _ready() -> void:
	load_settings()
	apply.call_deferred() # after InputSetup / AudioDirector created their bits


func lensing_steps() -> int:
	return LENSING_STEPS[quality]


func cycle_quality() -> void:
	quality = (quality + 1) % QUALITY_NAMES.size()
	save_settings()


func apply() -> void:
	for bus: String in volumes:
		var idx := AudioServer.get_bus_index(bus)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(float(volumes[bus]), 0.0001)))
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.window_get_mode()
		var is_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if fullscreen and not is_full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not fullscreen and is_full:
			# Leaving fullscreen: maximized fits any screen (13" Macs are < 1600 wide).
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	_apply_bindings()
	if is_inside_tree():
		get_tree().root.content_scale_factor = ui_scale
	changed.emit()


func set_value(key: String, value: Variant) -> void:
	set(key, value)
	apply()
	save_settings()


func set_volume(bus: String, v: float) -> void:
	volumes[bus] = clampf(v, 0.0, 1.0)
	apply()
	save_settings()


func rebind(action: String, event: InputEvent) -> void:
	var b: Dictionary = bindings.get(action, {})
	if event is InputEventKey:
		b["key"] = int((event as InputEventKey).physical_keycode)
	elif event is InputEventJoypadButton:
		b["joy"] = int((event as InputEventJoypadButton).button_index)
	elif event is InputEventMouseButton:
		b["mouse"] = int((event as InputEventMouseButton).button_index)
	bindings[action] = b
	apply()
	save_settings()


func reset_bindings() -> void:
	bindings.clear()
	for action: String in InputSetup.default_bindings():
		InputMap.action_erase_events(action)
	InputSetup.register_actions()
	save_settings()
	changed.emit()


## Replace the first key / joypad button / mouse event of each overridden action.
func _apply_bindings() -> void:
	for action: String in bindings:
		if not InputMap.has_action(action):
			continue
		var b: Dictionary = bindings[action]
		for ev in InputMap.action_get_events(action):
			if b.has("key") and ev is InputEventKey:
				InputMap.action_erase_event(action, ev)
			elif b.has("joy") and ev is InputEventJoypadButton:
				InputMap.action_erase_event(action, ev)
			elif b.has("mouse") and ev is InputEventMouseButton:
				InputMap.action_erase_event(action, ev)
		if b.has("key"):
			var k := InputEventKey.new()
			k.physical_keycode = int(b["key"])
			InputMap.action_add_event(action, k)
		if b.has("joy"):
			var j := InputEventJoypadButton.new()
			j.button_index = int(b["joy"])
			InputMap.action_add_event(action, j)
		if b.has("mouse"):
			var m := InputEventMouseButton.new()
			m.button_index = int(b["mouse"])
			InputMap.action_add_event(action, m)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "reduce_motion", reduce_motion)
	cfg.set_value("video", "ui_scale", ui_scale)
	cfg.set_value("audio", "volumes", volumes)
	cfg.set_value("input", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("input", "stick_sensitivity", stick_sensitivity)
	cfg.set_value("input", "invert_y", invert_y)
	cfg.set_value("input", "bindings", bindings)
	cfg.save(PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	quality = int(cfg.get_value("video", "quality", quality))
	fov = float(cfg.get_value("video", "fov", fov))
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	reduce_motion = bool(cfg.get_value("video", "reduce_motion", reduce_motion))
	ui_scale = float(cfg.get_value("video", "ui_scale", ui_scale))
	var v: Variant = cfg.get_value("audio", "volumes", volumes)
	if v is Dictionary:
		for k: String in v:
			volumes[k] = float(v[k])
	mouse_sensitivity = float(cfg.get_value("input", "mouse_sensitivity", mouse_sensitivity))
	stick_sensitivity = float(cfg.get_value("input", "stick_sensitivity", stick_sensitivity))
	invert_y = bool(cfg.get_value("input", "invert_y", invert_y))
	var b: Variant = cfg.get_value("input", "bindings", {})
	if b is Dictionary:
		bindings = b
