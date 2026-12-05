extends Node
## Registers the default input map at startup (autoload "InputSetup").
## Kept in code so bindings stay readable text and testable.
## Controller first; keyboard + mouse also work.

const DEADZONE := 0.2

## action -> list of events
static func default_bindings() -> Dictionary:
	return {
		"look_left": [_axis(JOY_AXIS_RIGHT_X, -1.0), _key(KEY_LEFT), _key(KEY_A)],
		"look_right": [_axis(JOY_AXIS_RIGHT_X, 1.0), _key(KEY_RIGHT), _key(KEY_D)],
		"look_up": [_axis(JOY_AXIS_RIGHT_Y, -1.0), _key(KEY_UP), _key(KEY_W)],
		"look_down": [_axis(JOY_AXIS_RIGHT_Y, 1.0), _key(KEY_DOWN), _key(KEY_S)],
		"zoom_in": [_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0), _key(KEY_E)],
		"zoom_out": [_axis(JOY_AXIS_TRIGGER_LEFT, 1.0), _key(KEY_Q)],
		"cycle_quality": [_button(JOY_BUTTON_BACK), _key(KEY_F1)],
		"take_screenshot": [_key(KEY_F12)],
		"toggle_auto_orbit": [_button(JOY_BUTTON_Y), _key(KEY_SPACE)],
	}


static func register_actions() -> void:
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


static func _key(keycode: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	return ev


func _init() -> void:
	register_actions()
