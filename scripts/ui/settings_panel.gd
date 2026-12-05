class_name SettingsPanel
extends PanelContainer
## Settings: audio volumes, controls (sensitivity, invert, rebinding), video.

signal closed

const REBINDABLE: Array[String] = [
	"move_forward", "move_back", "move_left", "move_right", "jump", "descend", "sprint",
	"tool_primary", "tool_secondary", "interact", "build_menu", "voice_mute", "emote_wave", "emote_dance", "pause",
]

var _waiting_action: String = ""
var _bind_buttons: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(760, 560)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var title := Label.new()
	title.theme_type_variation = "HeaderLabel"
	title.text = "Settings"
	v.add_child(title)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(tabs)
	tabs.add_child(_audio_tab())
	tabs.add_child(_controls_tab())
	tabs.add_child(_video_tab())
	var done := Button.new()
	done.text = "Done"
	done.custom_minimum_size = Vector2(0, 52)
	done.pressed.connect(func() -> void: closed.emit())
	v.add_child(done)


func focus_first() -> void:
	var b := find_children("*", "Slider", true, false)
	if b.size() > 0:
		(b[0] as Control).grab_focus()


func _audio_tab() -> Control:
	var v := _tab("Audio")
	for bus: String in Settings.BUSES:
		_slider(v, bus, 0.0, 1.0, float(Settings.volumes.get(bus, 1.0)), func(x: float) -> void: Settings.set_volume(bus, x))
	return v.get_parent()


func _controls_tab() -> Control:
	var v := _tab("Controls")
	_slider(v, "Mouse sensitivity", 0.2, 3.0, Settings.mouse_sensitivity, func(x: float) -> void: Settings.set_value("mouse_sensitivity", x))
	_slider(v, "Stick sensitivity", 0.2, 3.0, Settings.stick_sensitivity, func(x: float) -> void: Settings.set_value("stick_sensitivity", x))
	var inv := CheckBox.new()
	inv.text = "Invert look Y"
	inv.button_pressed = Settings.invert_y
	inv.toggled.connect(func(on: bool) -> void: Settings.set_value("invert_y", on))
	v.add_child(inv)
	var hint := Label.new()
	hint.text = "Click an action, then press a key, mouse button or controller button."
	hint.modulate.a = 0.7
	hint.add_theme_font_size_override("font_size", 15)
	v.add_child(hint)
	for action in REBINDABLE:
		var row := HBoxContainer.new()
		var l := Label.new()
		l.text = action.capitalize()
		l.custom_minimum_size = Vector2(240, 0)
		row.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(380, 40)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func() -> void:
			_waiting_action = action
			b.text = "Press something...")
		row.add_child(b)
		_bind_buttons[action] = b
		v.add_child(row)
	var reset := Button.new()
	reset.text = "Reset controls"
	reset.custom_minimum_size = Vector2(0, 44)
	reset.pressed.connect(func() -> void:
		Settings.reset_bindings()
		_refresh_bindings())
	v.add_child(reset)
	_refresh_bindings()
	return v.get_parent()


func _video_tab() -> Control:
	var v := _tab("Video")
	var q := OptionButton.new()
	for name_q in Settings.QUALITY_NAMES:
		q.add_item("Black hole quality: " + name_q)
	q.selected = Settings.quality
	q.item_selected.connect(func(i: int) -> void:
		Settings.quality = i
		Settings.save_settings())
	v.add_child(q)
	_slider(v, "Field of view", 60.0, 100.0, Settings.fov, func(x: float) -> void: Settings.set_value("fov", x))
	var fs := CheckBox.new()
	fs.text = "Fullscreen"
	fs.button_pressed = Settings.fullscreen
	fs.toggled.connect(func(on: bool) -> void: Settings.set_value("fullscreen", on))
	v.add_child(fs)
	return v.get_parent()


func _tab(name_t: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = name_t
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	return v


func _slider(parent: Control, label: String, lo: float, hi: float, value: float, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(240, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = (hi - lo) / 100.0
	s.value = value
	s.custom_minimum_size = Vector2(380, 32)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(on_change)
	row.add_child(s)
	parent.add_child(row)


func _refresh_bindings() -> void:
	for action: String in _bind_buttons:
		var parts: Array[String] = []
		for ev in InputMap.action_get_events(action):
			parts.append(_event_text(ev))
		(_bind_buttons[action] as Button).text = "  /  ".join(parts)


static func _event_text(ev: InputEvent) -> String:
	if ev is InputEventKey:
		return OS.get_keycode_string((ev as InputEventKey).physical_keycode)
	if ev is InputEventMouseButton:
		return "Mouse %d" % (ev as InputEventMouseButton).button_index
	if ev is InputEventJoypadButton:
		return "Pad button %d" % (ev as InputEventJoypadButton).button_index
	if ev is InputEventJoypadMotion:
		var m := ev as InputEventJoypadMotion
		return "Pad axis %d%s" % [m.axis, "+" if m.axis_value > 0 else "-"]
	return ev.as_text()


func _input(event: InputEvent) -> void:
	if _waiting_action == "":
		return
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.is_pressed():
		Settings.rebind(_waiting_action, event)
		_waiting_action = ""
		_refresh_bindings()
		get_viewport().set_input_as_handled()
