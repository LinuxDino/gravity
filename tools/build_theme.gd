extends SceneTree
## Builds res://ui/theme.tres from the design tokens in docs/DESIGN_BRIEF.md.
##   godot --headless --path . -s res://tools/build_theme.gd
## "Snack Corp Field Kit": dark smoked glass, one orange accent, Fredoka for
## headlines, Space Grotesk for everything else.

const C := {
	"space_bg": Color("#07060F"),
	"glass": Color("#14111F", 0.86),
	"glass_raised": Color("#1E1A2E", 0.92),
	"glass_sunken": Color("#0B0914", 0.7),
	"stroke": Color(1, 1, 1, 0.10),
	"stroke_strong": Color(1, 1, 1, 0.22),
	"orange": Color("#FF7A1A"),
	"orange_hi": Color("#FFA04D"),
	"orange_lo": Color("#C2520A"),
	"ink": Color("#1A0F05"),
	"cyan": Color("#4CD3FF"),
	"violet": Color("#B79CFF"),
	"good": Color("#5EE27A"),
	"bad": Color("#FF5A5F"),
	"warn": Color("#FFC23D"),
	"text_1": Color("#F5F0E6"),
	"text_2": Color("#A9A3BF"),
	"text_3": Color("#6E6888"),
}


func _initialize() -> void:
	var t := Theme.new()
	var ts := TextServerManager.get_primary_interface()
	var wght := ts.name_to_tag("wght")
	var wdth := ts.name_to_tag("wdth")
	var grotesk: FontFile = load("res://assets/fonts/SpaceGrotesk-Variable.ttf")
	var fredoka: FontFile = load("res://assets/fonts/Fredoka-Variable.ttf")
	var body := _var(grotesk, {wght: 500})
	var semi := _var(grotesk, {wght: 600})
	var bold := _var(grotesk, {wght: 700})
	var data := _var(grotesk, {wght: 600})
	data.opentype_features = {ts.name_to_tag("tnum"): 1}
	var disp := _var(fredoka, {wght: 600})
	var logo := _var(fredoka, {wght: 700, wdth: 110})
	bold.spacing_glyph = 1
	semi.spacing_glyph = 1
	t.default_font = body
	t.default_font_size = 20

	# --- Labels (type scale at 1080p) ---------------------------------------
	t.set_color("font_color", "Label", C.text_1)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.0))
	_label(t, "LogoLabel", logo, 112, C.orange, C.ink, 10)
	_label(t, "DisplayLabel", disp, 72, C.text_1, Color(0, 0, 0, 0.75), 10)
	_label(t, "H1Label", disp, 44, C.text_1)
	_label(t, "H2Label", disp, 28, C.text_1)
	_label(t, "BodyLabel", body, 20, C.text_1)
	_label(t, "Body2Label", body, 20, C.text_2)
	_label(t, "CapsLabel", semi, 16, C.text_2)
	_label(t, "DataLabel", data, 20, C.text_1)
	_label(t, "BigDataLabel", data, 28, C.text_1)
	_label(t, "SmallLabel", body, 14, C.text_2)
	_label(t, "HintLabel", body, 14, C.text_3)
	# World-floating text (messages over the 3D view): outlined.
	_label(t, "FloatLabel", disp, 44, C.text_1, Color(0, 0, 0, 0.7), 8)
	# Back-compat names used around the code.
	_label(t, "TitleLabel", logo, 112, C.orange, C.ink, 10)
	_label(t, "HeaderLabel", disp, 28, C.text_1)
	_label(t, "HudLabel", semi, 18, C.text_1)

	# --- Panels --------------------------------------------------------------
	t.set_stylebox("panel", "PanelContainer", _box(C.glass, 16, C.stroke, 2, Vector2(16, 14), 16, 0.45))
	t.set_stylebox("panel", "Panel", _box(C.glass, 16, C.stroke, 2, Vector2(16, 14), 16, 0.45))
	_panel(t, "MenuPanel", _box(C.glass, 24, C.stroke, 2, Vector2(32, 32), 24, 0.45))
	_panel(t, "CardPanel", _box(C.glass_raised, 14, C.stroke_strong, 2, Vector2(16, 16), 10, 0.3))
	_panel(t, "CardSelected", _box(C.glass_raised, 14, C.orange, 2, Vector2(16, 16), 14, 0.35))
	_panel(t, "PillPanel", _box(C.glass, 22, C.stroke, 2, Vector2(20, 8), 12, 0.4))
	_panel(t, "ChipPanel", _box(C.glass, 20, C.stroke, 2, Vector2(14, 6), 8, 0.35))
	_panel(t, "SunkenPanel", _box(C.glass_sunken, 12, C.stroke, 1, Vector2(12, 10), 0, 0.0))
	_panel(t, "ToastPanel", _box(C.glass, 14, C.stroke, 2, Vector2(16, 12), 12, 0.4))
	_panel(t, "ClearPanel", _box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector2.ZERO, 0, 0.0))
	t.set_stylebox("panel", "TooltipPanel", _box(C.glass_raised, 10, C.stroke_strong, 2, Vector2(12, 10), 10, 0.4))
	t.set_color("font_color", "TooltipLabel", C.text_1)
	t.set_font("font", "TooltipLabel", body)

	# --- Buttons: Button = secondary; PrimaryButton; GhostButton ---------------
	var sec_n := _box(C.glass_raised, 14, C.stroke_strong, 2, Vector2(22, 12), 0, 0.0)
	var sec_h := _box(C.glass_raised, 14, C.orange, 2, Vector2(22, 12), 8, 0.3)
	var sec_p := _box(C.glass_sunken, 14, C.orange, 2, Vector2(22, 12), 0, 0.0)
	var sec_d := _box(Color(C.glass_raised, 0.5), 14, Color(1, 1, 1, 0.06), 2, Vector2(22, 12), 0, 0.0)
	_button(t, "Button", sec_n, sec_h, sec_p, sec_d, bold, C.text_1, C.text_1, C.text_3)
	var pri_n := _box(C.orange, 14, C.orange_lo, 0, Vector2(22, 12), 0, 0.0)
	pri_n.border_width_bottom = 4
	var pri_h := _box(C.orange_hi, 14, C.orange_lo, 0, Vector2(22, 12), 12, 0.35)
	pri_h.border_width_bottom = 5
	var pri_p := _box(C.orange_lo, 14, C.orange_lo, 0, Vector2(22, 14), 0, 0.0)
	var pri_d := _box(Color("#3A3548"), 14, Color(0, 0, 0, 0), 0, Vector2(22, 12), 0, 0.0)
	t.set_type_variation("PrimaryButton", "Button")
	_button(t, "PrimaryButton", pri_n, pri_h, pri_p, pri_d, bold, C.ink, C.ink, C.text_3)
	var ghost := _box(Color(0, 0, 0, 0), 14, Color(0, 0, 0, 0), 0, Vector2(22, 12), 0, 0.0)
	var ghost_h := _box(Color(1, 1, 1, 0.05), 14, Color(0, 0, 0, 0), 0, Vector2(22, 12), 0, 0.0)
	t.set_type_variation("GhostButton", "Button")
	_button(t, "GhostButton", ghost, ghost_h, ghost_h, ghost, bold, C.text_2, C.text_1, C.text_3)
	# Controller focus ring (all buttons).
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = C.orange
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(18)
	focus.set_expand_margin_all(4)
	for b in ["Button", "PrimaryButton", "GhostButton", "OptionButton", "CheckButton", "LineEdit", "HSlider", "TabBar"]:
		t.set_stylebox("focus", b, focus)
	# OptionButton like a secondary button.
	for st in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(st, "OptionButton", {"normal": sec_n, "hover": sec_h, "pressed": sec_p, "disabled": sec_d}[st])
	t.set_font("font", "OptionButton", semi)
	t.set_color("font_color", "OptionButton", C.text_1)
	t.set_color("font_hover_color", "OptionButton", C.text_1)
	t.set_stylebox("panel", "PopupMenu", _box(C.glass_raised, 12, C.stroke_strong, 2, Vector2(10, 10), 12, 0.4))
	t.set_stylebox("hover", "PopupMenu", _box(Color(C.orange, 0.85), 8, Color(0, 0, 0, 0), 0, Vector2(8, 4), 0, 0.0))
	t.set_color("font_color", "PopupMenu", C.text_1)
	t.set_color("font_hover_color", "PopupMenu", C.ink)

	# --- Progress bars ---------------------------------------------------------
	var track := _box(C.glass_sunken, 6, C.stroke, 1, Vector2.ZERO, 0, 0.0)
	t.set_stylebox("background", "ProgressBar", track)
	t.set_stylebox("fill", "ProgressBar", _fill(C.orange))
	t.set_font("font", "ProgressBar", data)
	t.set_color("font_color", "ProgressBar", C.text_1)
	for v: Array in [["BarViolet", C.violet], ["BarCyan", C.cyan], ["BarGood", C.good], ["BarBad", C.bad], ["BarWarn", C.warn]]:
		t.set_type_variation(v[0], "ProgressBar")
		t.set_stylebox("fill", v[0], _fill(v[1]))
		t.set_stylebox("background", v[0], track)

	# --- Sliders ---------------------------------------------------------------
	var s_track := _box(C.glass_sunken, 3, C.stroke, 1, Vector2(0, 3), 0, 0.0)
	var s_fill := _box(C.orange, 3, Color(0, 0, 0, 0), 0, Vector2(0, 3), 0, 0.0)
	t.set_stylebox("slider", "HSlider", s_track)
	t.set_stylebox("grabber_area", "HSlider", s_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", s_fill)
	t.set_icon("grabber", "HSlider", _circle_tex("res://ui/grabber.png", 22, C.text_1, C.ink, 0.0))
	t.set_icon("grabber_highlight", "HSlider", _circle_tex("res://ui/grabber_hi.png", 26, C.text_1, C.ink, 6.0))

	# --- Toggles (CheckButton) + checkbox ---------------------------------------
	t.set_icon("checked", "CheckButton", _toggle_tex("res://ui/toggle_on.png", true))
	t.set_icon("unchecked", "CheckButton", _toggle_tex("res://ui/toggle_off.png", false))
	t.set_icon("checked", "CheckBox", _toggle_tex("res://ui/toggle_on.png", true))
	t.set_icon("unchecked", "CheckBox", _toggle_tex("res://ui/toggle_off.png", false))
	for cls in ["CheckButton", "CheckBox"]:
		var clear := _box(Color(0, 0, 0, 0), 12, Color(0, 0, 0, 0), 0, Vector2(4, 8), 0, 0.0)
		var hov := _box(Color(1, 1, 1, 0.04), 12, Color(0, 0, 0, 0), 0, Vector2(4, 8), 0, 0.0)
		for st in ["normal", "pressed", "disabled", "hover_pressed"]:
			t.set_stylebox(st, cls, clear)
		t.set_stylebox("hover", cls, hov)
		t.set_font("font", cls, body)
		t.set_color("font_color", cls, C.text_1)
		t.set_color("font_hover_color", cls, C.text_1)
		t.set_color("font_pressed_color", cls, C.text_1)
		t.set_color("font_hover_pressed_color", cls, C.text_1)

	# --- Text input ---------------------------------------------------------------
	t.set_stylebox("normal", "LineEdit", _box(C.glass_sunken, 12, C.stroke_strong, 2, Vector2(14, 10), 0, 0.0))
	t.set_stylebox("focus", "LineEdit", _box(C.glass_sunken, 12, C.orange, 2, Vector2(14, 10), 0, 0.0))
	t.set_color("font_color", "LineEdit", C.text_1)
	t.set_color("caret_color", "LineEdit", C.orange)
	t.set_color("selection_color", "LineEdit", Color(C.orange, 0.35))
	t.set_font("font", "LineEdit", data)

	# --- Tabs: pill strip ---------------------------------------------------------
	var tab_sel := _box(C.orange, 12, Color(0, 0, 0, 0), 0, Vector2(20, 8), 0, 0.0)
	var tab_un := _box(Color(0, 0, 0, 0), 12, Color(0, 0, 0, 0), 0, Vector2(20, 8), 0, 0.0)
	var tab_hov := _box(C.glass_raised, 12, Color(0, 0, 0, 0), 0, Vector2(20, 8), 0, 0.0)
	for cls in ["TabContainer", "TabBar"]:
		t.set_stylebox("tab_selected", cls, tab_sel)
		t.set_stylebox("tab_unselected", cls, tab_un)
		t.set_stylebox("tab_hovered", cls, tab_hov)
		t.set_stylebox("tab_focus", cls, focus)
		t.set_font("font", cls, bold)
		t.set_font_size("font_size", cls, 18)
		t.set_color("font_selected_color", cls, C.ink)
		t.set_color("font_unselected_color", cls, C.text_2)
		t.set_color("font_hovered_color", cls, C.text_1)
	t.set_stylebox("tabbar_background", "TabContainer", _box(C.glass_sunken, 14, C.stroke, 1, Vector2(6, 6), 0, 0.0))
	t.set_stylebox("panel", "TabContainer", _box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, Vector2(4, 16), 0, 0.0))
	t.set_constant("side_margin", "TabContainer", 0)

	# --- Scrollbars: slim ----------------------------------------------------------
	t.set_stylebox("scroll", "VScrollBar", _box(Color(0, 0, 0, 0), 4, Color(0, 0, 0, 0), 0, Vector2(4, 0), 0, 0.0))
	t.set_stylebox("grabber", "VScrollBar", _box(C.stroke_strong, 4, Color(0, 0, 0, 0), 0, Vector2(4, 0), 0, 0.0))
	t.set_stylebox("grabber_highlight", "VScrollBar", _box(C.orange, 4, Color(0, 0, 0, 0), 0, Vector2(4, 0), 0, 0.0))

	var err := ResourceSaver.save(t, "res://ui/theme.tres")
	print("theme saved: ", err)
	quit(err)


func _var(f: FontFile, axes: Dictionary) -> FontVariation:
	var v := FontVariation.new()
	v.base_font = f
	v.variation_opentype = axes
	return v


func _label(t: Theme, name: String, font: Font, size: int, color: Color, outline: Color = Color(0, 0, 0, 0), outline_size: int = 0) -> void:
	t.set_type_variation(name, "Label")
	t.set_font("font", name, font)
	t.set_font_size("font_size", name, size)
	t.set_color("font_color", name, color)
	t.set_color("font_outline_color", name, outline)
	t.set_constant("outline_size", name, outline_size)


func _panel(t: Theme, name: String, sb: StyleBox) -> void:
	t.set_type_variation(name, "PanelContainer")
	t.set_stylebox("panel", name, sb)


func _button(t: Theme, name: String, n: StyleBox, h: StyleBox, p: StyleBox, d: StyleBox, font: Font, fc: Color, fhc: Color, fdc: Color) -> void:
	t.set_stylebox("normal", name, n)
	t.set_stylebox("hover", name, h)
	t.set_stylebox("pressed", name, p)
	t.set_stylebox("hover_pressed", name, p)
	t.set_stylebox("disabled", name, d)
	t.set_font("font", name, font)
	t.set_font_size("font_size", name, 20)
	for c in ["font_color", "font_focus_color"]:
		t.set_color(c, name, fc)
	for c in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(c, name, fhc)
	t.set_color("font_disabled_color", name, fdc)
	t.set_constant("h_separation", name, 10)


func _box(bg: Color, radius: int, border: Color, bw: int, margin: Vector2, shadow: int, shadow_a: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = margin.x
	sb.content_margin_right = margin.x
	sb.content_margin_top = margin.y
	sb.content_margin_bottom = margin.y
	sb.anti_aliasing = true
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, shadow_a)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, shadow * 0.35)
	return sb


func _fill(c: Color) -> StyleBoxFlat:
	var sb := _box(c, 6, c.lightened(0.35), 0, Vector2.ZERO, 0, 0.0)
	sb.border_width_top = 1
	return sb


func _circle_tex(path: String, px: int, fill: Color, ring: Color, halo: float) -> Texture2D:
	var size := px + int(halo * 2.0) + 2
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var r := px * 0.5
			var col := Color(0, 0, 0, 0)
			if halo > 0.0 and d < r + halo:
				col = Color(C.orange, 0.35 * clampf(r + halo - d, 0.0, 1.0))
			if d < r:
				col = ring
			if d < r - 2.0:
				col = fill
			col.a *= clampf(r - d + 1.0, 0.0, 1.0) if d >= r - 1.0 and halo <= 0.0 else 1.0
			img.set_pixel(x, y, col)
	img.save_png(path)
	if ResourceLoader.exists(path):
		return load(path)
	return ImageTexture.create_from_image(img)


func _toggle_tex(path: String, on: bool) -> Texture2D:
	var w := 48
	var h := 26
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var track := C.orange if on else Color("#0B0914")
	var knob := Color.WHITE if on else C.text_3
	var kx := w - h * 0.5 if on else h * 0.5
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			# Rounded track = distance to the segment between the end caps.
			var q := Vector2(clampf(p.x, h * 0.5, w - h * 0.5), h * 0.5)
			var dt := p.distance_to(q)
			var col := Color(0, 0, 0, 0)
			if dt < h * 0.5:
				col = Color(track, clampf(h * 0.5 - dt, 0.0, 1.0) if not on else clampf(h * 0.5 - dt, 0.0, 1.0))
				if not on:
					col.a *= 0.9
			var dk := p.distance_to(Vector2(kx, h * 0.5))
			if dk < h * 0.5 - 4.0:
				col = Color(knob, clampf(h * 0.5 - 4.0 - dk, 0.0, 1.0))
			img.set_pixel(x, y, col)
	img.save_png(path)
	if ResourceLoader.exists(path):
		return load(path)
	return ImageTexture.create_from_image(img)
