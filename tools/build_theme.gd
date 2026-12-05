extends SceneTree
## Builds res://ui/theme.tres from the Kenney UI pack + fonts.
##   godot --headless --path . -s res://tools/build_theme.gd

const K := "res://assets/ui/kenney/"
const INK := Color(0.23, 0.13, 0.06)        # dark brown text on yellow buttons
const CREAM := Color(1.0, 0.95, 0.86)
const ORANGE := Color(1.0, 0.55, 0.2)


func _initialize() -> void:
	var t := Theme.new()
	var body := FontVariation.new()
	body.base_font = load("res://assets/fonts/Nunito-Variable.ttf")
	body.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	var bold := FontVariation.new()
	bold.base_font = load("res://assets/fonts/Nunito-Variable.ttf")
	bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 850}
	var title: FontFile = load("res://assets/fonts/LilitaOne-Regular.ttf")
	t.default_font = body
	t.default_font_size = 20

	# Buttons: chunky yellow Kenney buttons.
	t.set_stylebox("normal", "Button", _tex("button_rectangle_depth_flat.png", 12, 10, 12, 16, Vector4(18, 8, 18, 14)))
	t.set_stylebox("hover", "Button", _tex("button_rectangle_depth_gloss.png", 12, 10, 12, 16, Vector4(18, 8, 18, 14)))
	t.set_stylebox("pressed", "Button", _tex("button_rectangle_flat.png", 12, 10, 12, 10, Vector4(18, 12, 18, 10)))
	t.set_stylebox("focus", "Button", _focus())
	t.set_stylebox("disabled", "Button", _tex("grey_button_rectangle_depth_flat.png", 12, 10, 12, 16, Vector4(18, 8, 18, 14)))
	t.set_font("font", "Button", bold)
	t.set_font_size("font_size", "Button", 22)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(0.35, 0.35, 0.38))

	# Panels: dark glass with an orange rim (no panel in the Kenney pack).
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.06, 0.05, 0.1, 0.88)
	panel.border_color = ORANGE
	panel.set_border_width_all(3)
	panel.set_corner_radius_all(18)
	panel.set_content_margin_all(22)
	panel.shadow_color = Color(0, 0, 0, 0.5)
	panel.shadow_size = 12
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)

	# Labels.
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("outline_size", "Label", 6)
	t.set_type_variation("TitleLabel", "Label")
	t.set_font("font", "TitleLabel", title)
	t.set_font_size("font_size", "TitleLabel", 64)
	t.set_color("font_color", "TitleLabel", ORANGE)
	t.set_constant("outline_size", "TitleLabel", 14)
	t.set_color("font_outline_color", "TitleLabel", Color(0.15, 0.05, 0.0))
	t.set_type_variation("HeaderLabel", "Label")
	t.set_font("font", "HeaderLabel", title)
	t.set_font_size("font_size", "HeaderLabel", 30)
	t.set_type_variation("HudLabel", "Label")
	t.set_font("font", "HudLabel", bold)
	t.set_font_size("font_size", "HudLabel", 18)

	# Progress bars: Kenney sliders.
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.0, 0.0, 0.0, 0.55)
	bar_bg.border_color = Color(1, 1, 1, 0.18)
	bar_bg.set_border_width_all(2)
	bar_bg.set_corner_radius_all(9)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(1.0, 0.78, 0.0)
	bar_fill.set_corner_radius_all(9)
	bar_fill.border_color = Color(1.0, 0.95, 0.6)
	bar_fill.border_width_top = 2
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fill)
	t.set_font("font", "ProgressBar", bold)
	t.set_color("font_color", "ProgressBar", CREAM)

	# Text input.
	t.set_stylebox("normal", "LineEdit", _tex("extra_input_rectangle.png", 12, 12, 12, 12, Vector4(14, 6, 14, 6)))
	t.set_stylebox("focus", "LineEdit", _tex("extra_input_outline_rectangle.png", 12, 12, 12, 12, Vector4(14, 6, 14, 6)))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", INK)

	# Sliders / checkboxes for the settings menu.
	t.set_icon("grabber", "HSlider", load(K + "slide_hangle.png"))
	t.set_icon("grabber_highlight", "HSlider", load(K + "slide_hangle.png"))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.55)
	track.set_corner_radius_all(6)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	var track_fill := StyleBoxFlat.new()
	track_fill.bg_color = Color(1.0, 0.78, 0.0)
	track_fill.set_corner_radius_all(6)
	track_fill.content_margin_top = 5
	track_fill.content_margin_bottom = 5
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", track_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", track_fill)
	t.set_icon("checked", "CheckBox", load(K + "check_square_color_checkmark.png"))
	t.set_icon("unchecked", "CheckBox", load(K + "check_square_grey.png"))

	var err := ResourceSaver.save(t, "res://ui/theme.tres")
	print("theme saved: ", err)
	quit(err)


func _tex(file: String, l: int, tp: int, r: int, b: int, content: Vector4) -> StyleBoxTexture:
	var path := K + file
	if not ResourceLoader.exists(path):
		path = K + file.trim_prefix("grey_")
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.texture_margin_left = l
	sb.texture_margin_top = tp
	sb.texture_margin_right = r
	sb.texture_margin_bottom = b
	sb.content_margin_left = content.x
	sb.content_margin_top = content.y
	sb.content_margin_right = content.z
	sb.content_margin_bottom = content.w
	return sb


func _focus() -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.draw_center = false
	f.border_color = Color(1, 1, 1, 0.9)
	f.set_border_width_all(3)
	f.set_corner_radius_all(12)
	f.set_expand_margin_all(4)
	return f
