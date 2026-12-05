extends Node
## Registers the default input map at startup (autoload "InputSetup").
## Kept in code so bindings stay readable text and testable.
## Controller first; keyboard + mouse also work.

const DEADZONE := 0.2

signal device_changed(using_pad: bool)

## True when the last real input came from a controller (drives glyph chips).
var using_pad: bool = false

## action -> list of events
static func default_bindings() -> Dictionary:
	return {
		# Movement (first person)
		"move_left": [_axis(JOY_AXIS_LEFT_X, -1.0), _key(KEY_A)],
		"move_right": [_axis(JOY_AXIS_LEFT_X, 1.0), _key(KEY_D)],
		"move_forward": [_axis(JOY_AXIS_LEFT_Y, -1.0), _key(KEY_W)],
		"move_back": [_axis(JOY_AXIS_LEFT_Y, 1.0), _key(KEY_S)],
		"jump": [_button(JOY_BUTTON_A), _key(KEY_SPACE)],
		"descend": [_button(JOY_BUTTON_B), _key(KEY_C), _key(KEY_CTRL)],
		"sprint": [_button(JOY_BUTTON_LEFT_STICK), _key(KEY_SHIFT)],
		"tool_primary": [_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0), _mouse(MOUSE_BUTTON_LEFT)],
		"tool_secondary": [_axis(JOY_AXIS_TRIGGER_LEFT, 1.0), _mouse(MOUSE_BUTTON_RIGHT)],
		"build_menu": [_button(JOY_BUTTON_DPAD_UP), _key(KEY_TAB), _key(KEY_B)],
		"build_next": [_button(JOY_BUTTON_RIGHT_SHOULDER), _key(KEY_BRACKETRIGHT), _wheel(MOUSE_BUTTON_WHEEL_DOWN)],
		"build_prev": [_button(JOY_BUTTON_LEFT_SHOULDER), _key(KEY_BRACKETLEFT), _wheel(MOUSE_BUTTON_WHEEL_UP)],
		"interact": [_button(JOY_BUTTON_Y), _key(KEY_E)],
		# Build mode only (D-pad left/right are emotes otherwise).
		"build_raise": [_button(JOY_BUTTON_DPAD_RIGHT), _key(KEY_R)],
		"build_lower": [_button(JOY_BUTTON_DPAD_LEFT), _key(KEY_F)],
		"pause": [_button(JOY_BUTTON_START), _key(KEY_ESCAPE)],
		"emote_wave": [_button(JOY_BUTTON_DPAD_LEFT), _key(KEY_G)],
		"emote_dance": [_button(JOY_BUTTON_DPAD_RIGHT), _key(KEY_H)],
		"voice_mute": [_button(JOY_BUTTON_DPAD_DOWN), _key(KEY_V)],
		# Look (mouse look is handled separately)
		"look_left": [_axis(JOY_AXIS_RIGHT_X, -1.0), _key(KEY_LEFT)],
		"look_right": [_axis(JOY_AXIS_RIGHT_X, 1.0), _key(KEY_RIGHT)],
		"look_up": [_axis(JOY_AXIS_RIGHT_Y, -1.0), _key(KEY_UP)],
		"look_down": [_axis(JOY_AXIS_RIGHT_Y, 1.0), _key(KEY_DOWN)],
		# Black hole showcase camera
		"zoom_in": [_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0), _key(KEY_EQUAL)],
		"zoom_out": [_axis(JOY_AXIS_TRIGGER_LEFT, 1.0), _key(KEY_MINUS)],
		"toggle_auto_orbit": [_button(JOY_BUTTON_X), _key(KEY_O)],
		# Global
		"cycle_quality": [_button(JOY_BUTTON_BACK), _key(KEY_F1)],
		"take_screenshot": [_key(KEY_F12)],
	}


static func register_actions() -> void:
	# Menus: make sure A / B confirm and go back on every pad.
	for pair: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var jb := InputEventJoypadButton.new()
		jb.button_index = pair[1]
		jb.device = -1
		if InputMap.has_action(pair[0]) and not InputMap.action_has_event(pair[0], jb):
			InputMap.action_add_event(pair[0], jb)
	var bindings := default_bindings()
	for action: String in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action, DEADZONE)
		for ev: InputEvent in bindings[action]:
			if not InputMap.action_has_event(action, ev):
				InputMap.action_add_event(action, ev)


static func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	return ev


static func _button(button: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	return ev


static func _mouse(button: MouseButton) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	return ev


static func _wheel(button: MouseButton) -> InputEventMouseButton:
	return _mouse(button)


static func _key(keycode: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	return ev


func _init() -> void:
	register_actions()
	# Dev/screenshots: show controller glyphs (--dev-pad).
	if "--dev-pad" in OS.get_cmdline_user_args():
		using_pad = true


func _input(event: InputEvent) -> void:
	if "--dev-pad" in OS.get_cmdline_user_args():
		return
	var pad := using_pad
	if event is InputEventJoypadButton:
		pad = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 4.0:
		pad = false
	if pad != using_pad:
		using_pad = pad
		device_changed.emit(pad)
