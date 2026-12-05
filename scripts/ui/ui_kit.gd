class_name UIKit
extends RefCounted
## Small component library on top of ui/theme.tres (see docs/DESIGN_BRIEF.md).
## Buttons with springy motion, glyph chips for the active device, labelled
## bars, icons, panels. Build every screen from these so it all matches.

const ORANGE := Color("#FF7A1A")
const CYAN := Color("#4CD3FF")
const VIOLET := Color("#B79CFF")
const GOOD := Color("#5EE27A")
const BAD := Color("#FF5A5F")
const WARN := Color("#FFC23D")
const TEXT_1 := Color("#F5F0E6")
const TEXT_2 := Color("#A9A3BF")
const TEXT_3 := Color("#6E6888")
const INK := Color("#1A0F05")
const GLASS := Color("#14111F", 0.86)
const GLASS_RAISED := Color("#1E1A2E", 0.92)

static var _chip_pad: StyleBoxFlat
static var _chip_key: StyleBoxFlat


# --- Basics ---------------------------------------------------------------------

static func label(text: String, variation: String = "BodyLabel") -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	return l


static func caps(text: String, variation: String = "CapsLabel") -> Label:
	return label(text.to_upper(), variation)


static func vbox(sep: int = 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func panel(variation: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	if variation != "":
		p.theme_type_variation = variation
	return p


static func icon(tex: Texture2D, px: int, tint: Color = TEXT_1) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.modulate = tint
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## kind: "primary" | "secondary" | "ghost". Text is shown in caps.
static func button(text: String, kind: String = "secondary", height: int = 56, tex: Texture2D = null) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.theme_type_variation = {"primary": "PrimaryButton", "ghost": "GhostButton"}.get(kind, "")
	b.custom_minimum_size = Vector2(0, height)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if tex:
		b.icon = tex
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 26)
	springy(b)
	return b


## Hover/focus grow, press squash (120 ms back-out / 70 ms).
static func springy(c: Control, grow: float = 1.04) -> void:
	c.resized.connect(func() -> void: c.pivot_offset = c.size * 0.5)
	var to := func(s: float, dur: float) -> void:
		if not c.is_inside_tree() or Settings.get("reduce_motion"):
			return
		var tw := c.create_tween()
		tw.tween_property(c, "scale", Vector2.ONE * s, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	c.mouse_entered.connect(func() -> void: to.call(grow, 0.12))
	c.mouse_exited.connect(func() -> void: if not c.has_focus(): to.call(1.0, 0.12))
	c.focus_entered.connect(func() -> void: to.call(grow, 0.12))
	c.focus_exited.connect(func() -> void: to.call(1.0, 0.12))
	if c is BaseButton:
		(c as BaseButton).button_down.connect(func() -> void: to.call(0.97, 0.07))
		(c as BaseButton).button_up.connect(func() -> void: to.call(grow if c.has_focus() else 1.0, 0.14))


## Fade + rise + slight scale-in (220 ms back-out).
static func pop_in(c: Control, delay: float = 0.0) -> void:
	c.modulate.a = 0.0
	var start := c.position
	c.position.y += 12.0
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ONE * 0.96
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.22).set_delay(delay)
	tw.tween_property(c, "position:y", start.y, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	tw.tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)


## Children appear one after another (30 ms stagger).
static func stagger_in(parent: Control) -> void:
	var i := 0
	for c in parent.get_children():
		if c is Control and (c as Control).visible:
			(c as Control).modulate.a = 0.0
			var tw := (c as Control).create_tween()
			tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(0.03 * i)
			i += 1


# --- Labelled bar ------------------------------------------------------------------

class LabelledBar:
	extends VBoxContainer
	var caption: Label
	var value_label: Label
	var bar: ProgressBar
	var _target: float = 0.0

	func _init(text: String, variation: String = "") -> void:
		add_theme_constant_override("separation", 4)
		var row := HBoxContainer.new()
		caption = UIKit.caps(text)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		value_label = UIKit.label("", "DataLabel")
		value_label.add_theme_font_size_override("font_size", 18)
		row.add_child(value_label)
		add_child(row)
		bar = ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.step = 0.0001
		bar.custom_minimum_size = Vector2(0, 10)
		if variation != "":
			bar.theme_type_variation = variation
		add_child(bar)

	func set_value(v: float, text: String) -> void:
		value_label.text = text
		v = clampf(v, 0.0, 1.0)
		if absf(v - _target) > 0.0005:
			_target = v
			var tw := create_tween()
			tw.tween_property(bar, "value", v, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	func set_color(variation: String) -> void:
		bar.theme_type_variation = variation


# --- Glyph chips (only the active device) -------------------------------------------

static func chip_text(action: String) -> String:
	var pad := InputSetup.using_pad
	for ev in InputMap.action_get_events(action):
		if pad and (ev is InputEventJoypadButton or ev is InputEventJoypadMotion):
			return _pad_name(ev)
		if not pad and (ev is InputEventKey or ev is InputEventMouseButton):
			return _key_name(ev)
	return "?"


static func _pad_name(ev: InputEvent) -> String:
	if ev is InputEventJoypadButton:
		match (ev as InputEventJoypadButton).button_index:
			JOY_BUTTON_A: return "A"
			JOY_BUTTON_B: return "B"
			JOY_BUTTON_X: return "X"
			JOY_BUTTON_Y: return "Y"
			JOY_BUTTON_LEFT_SHOULDER: return "LB"
			JOY_BUTTON_RIGHT_SHOULDER: return "RB"
			JOY_BUTTON_LEFT_STICK: return "L3"
			JOY_BUTTON_RIGHT_STICK: return "R3"
			JOY_BUTTON_START: return "☰"
			JOY_BUTTON_BACK: return "⧉"
			JOY_BUTTON_DPAD_UP: return "▲"
			JOY_BUTTON_DPAD_DOWN: return "▼"
			JOY_BUTTON_DPAD_LEFT: return "◀"
			JOY_BUTTON_DPAD_RIGHT: return "▶"
	if ev is InputEventJoypadMotion:
		match (ev as InputEventJoypadMotion).axis:
			JOY_AXIS_TRIGGER_LEFT: return "LT"
			JOY_AXIS_TRIGGER_RIGHT: return "RT"
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y: return "LS"
			JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y: return "RS"
	return "?"


static func _key_name(ev: InputEvent) -> String:
	if ev is InputEventMouseButton:
		match (ev as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT: return "LMB"
			MOUSE_BUTTON_RIGHT: return "RMB"
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN: return "WHEEL"
		return "MOUSE"
	var key := ev as InputEventKey
	var k := OS.get_keycode_string(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode).to_upper()
	return {"ESCAPE": "ESC", "BRACKETLEFT": "[", "BRACKETRIGHT": "]"}.get(k, k)


## A glyph chip for an action: round light chip on pad, keycap on keyboard.
static func chip(action: String) -> PanelContainer:
	if _chip_pad == null:
		_chip_pad = StyleBoxFlat.new()
		_chip_pad.bg_color = TEXT_1
		_chip_pad.set_corner_radius_all(15)
		_chip_pad.content_margin_left = 8
		_chip_pad.content_margin_right = 8
		_chip_pad.content_margin_top = 2
		_chip_pad.content_margin_bottom = 2
		_chip_key = StyleBoxFlat.new()
		_chip_key.bg_color = GLASS_RAISED
		_chip_key.border_color = Color(1, 1, 1, 0.22)
		_chip_key.set_border_width_all(2)
		_chip_key.border_width_bottom = 4
		_chip_key.set_corner_radius_all(7)
		_chip_key.content_margin_left = 8
		_chip_key.content_margin_right = 8
		_chip_key.content_margin_top = 1
		_chip_key.content_margin_bottom = 1
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(34, 34)
	var l := Label.new()
	l.theme_type_variation = "DataLabel"
	l.add_theme_font_size_override("font_size", 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.set_meta("action", action)
	refresh_chip(p)
	return p


static func refresh_chip(p: PanelContainer) -> void:
	var l := p.get_child(0) as Label
	l.text = chip_text(String(p.get_meta("action")))
	var pad := InputSetup.using_pad
	p.add_theme_stylebox_override("panel", _chip_pad if pad else _chip_key)
	l.add_theme_color_override("font_color", INK if pad else TEXT_1)


## Chip + caps label, e.g. [RT] MINE.
static func prompt(action: String, text: String) -> HBoxContainer:
	var h := hbox(8)
	h.add_child(chip(action))
	var l := caps(text, "CapsLabel")
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", TEXT_1)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 6)
	h.add_child(l)
	return h


## Re-read all chips under a node (after a device switch or rebinding).
static func refresh_chips(root: Node) -> void:
	for p in root.find_children("*", "PanelContainer", true, false):
		if p.has_meta("action"):
			refresh_chip(p)


## Stepper row: LABEL   ‹  value  ›  (one focusable item, left/right change it)
static func stepper(text: String, on_step: Callable) -> Dictionary:
	var row := Button.new()
	row.custom_minimum_size = Vector2(0, 56)
	row.flat = false
	var h := hbox(10)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 20
	h.offset_right = -14
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_l := caps(text)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(name_l)
	var prev := button("‹", "ghost", 40)
	prev.custom_minimum_size = Vector2(40, 40)
	prev.focus_mode = Control.FOCUS_NONE
	h.add_child(prev)
	var val := label("", "DataLabel")
	val.custom_minimum_size = Vector2(190, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(val)
	var next := button("›", "ghost", 40)
	next.custom_minimum_size = Vector2(40, 40)
	next.focus_mode = Control.FOCUS_NONE
	h.add_child(next)
	row.add_child(h)
	prev.pressed.connect(func() -> void: on_step.call(-1))
	next.pressed.connect(func() -> void: on_step.call(1))
	row.gui_input.connect(func(ev: InputEvent) -> void:
		if ev.is_action_pressed("ui_left"):
			on_step.call(-1)
			row.accept_event()
		elif ev.is_action_pressed("ui_right"):
			on_step.call(1)
			row.accept_event())
	springy(row, 1.02)
	return {"row": row, "value": val}
