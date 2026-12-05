extends Control
## Main menu: live black hole on the right, a clean text column on the left.
## Layout + styles follow docs/DESIGN_BRIEF.md (1920x1080 reference).

const SHOWCASE := preload("res://scenes/black_hole_showcase.tscn")
const ICON_PLAY := preload("res://assets/icons/rocket_lorc.svg")

var _column: VBoxContainer
var _status: Label
var _status_chip: PanelContainer
var _modal: Control
var _first: Button


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioDirector.play_music("menu")
	_build_background()
	_build_column()
	_build_footer()
	if "--dev-customizer" in OS.get_cmdline_user_args():
		_open_customizer.call_deferred()
	if "--dev-settings" in OS.get_cmdline_user_args():
		_open_settings.call_deferred()
	if "--dev-join" in OS.get_cmdline_user_args():
		_open_join.call_deferred()
	Net.session_ended.connect(func(reason: String) -> void:
		if is_instance_valid(_status) and reason != "":
			_set_status(reason))


func _build_background() -> void:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	svc.add_child(vp)
	var bg := SHOWCASE.instantiate()
	bg.set_script(null)
	vp.add_child(bg)
	(bg.get_node("HUD") as CanvasLayer).visible = false
	var rig := bg.get_node("CameraRig")
	rig.set("auto_orbit", true)
	rig.set("auto_orbit_speed", 0.035)
	rig.set("idle_resume_time", 0.0)
	rig.call_deferred("set_view", 2.4, -0.16, 70.0)
	(bg.get_node("CameraRig/Camera3D") as Camera3D).h_offset = -14.0
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	// Soft left gradient (space_bg) so text reads without a box; slight vignette.
	float g = 1.0 - smoothstep(0.0, 0.47, UV.x);
	float v = smoothstep(0.55, 1.0, length((UV - 0.5) * vec2(1.6, 1.0)));
	COLOR = vec4(0.027, 0.024, 0.059, clamp(g * 0.85 + v * 0.45, 0.0, 0.92));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	shade.material = m
	add_child(shade)


func _build_column() -> void:
	_column = UIKit.vbox(12)
	_column.custom_minimum_size = Vector2(460, 0)
	add_child(_column)
	_column.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_column.offset_left = 120
	_column.offset_right = 640
	_column.offset_top = -400
	_column.offset_bottom = 400
	_column.alignment = BoxContainer.ALIGNMENT_CENTER

	var logo := UIKit.label("SINGULARITY\nSNACKS", "LogoLabel")
	logo.add_theme_font_size_override("font_size", 96)
	logo.add_theme_constant_override("line_spacing", -22)
	_column.add_child(logo)
	var tag := UIKit.label("Feed the void. Together.", "Body2Label")
	tag.add_theme_font_size_override("font_size", 24)
	_column.add_child(tag)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 36)
	_column.add_child(gap)

	var cont := CheckButton.new()
	cont.text = "CONTINUE SAVED PLANET"
	cont.add_theme_font_size_override("font_size", 16)
	cont.button_pressed = SaveGame.exists()
	cont.disabled = not SaveGame.exists()
	cont.toggled.connect(func(on: bool) -> void: Net.load_save = on)
	Net.load_save = cont.button_pressed
	_column.add_child(cont)

	_first = UIKit.button("Play", "primary", 64, ICON_PLAY)
	_first.pressed.connect(func() -> void:
		Net.prepare_solo()
		Net.go_to_world())
	_column.add_child(_first)
	var host := UIKit.button("Host co-op")
	host.pressed.connect(_open_host)
	_column.add_child(host)
	var join := UIKit.button("Join")
	join.pressed.connect(_open_join)
	_column.add_child(join)
	var custom := UIKit.button("Customize")
	custom.pressed.connect(_open_customizer)
	_column.add_child(custom)
	var sett := UIKit.button("Settings")
	sett.pressed.connect(_open_settings)
	_column.add_child(sett)
	var quit := UIKit.button("Quit", "ghost", 48)
	quit.pressed.connect(func() -> void: get_tree().quit())
	_column.add_child(quit)

	_status_chip = UIKit.panel("ChipPanel")
	_status_chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var sh := UIKit.hbox(8)
	var dot := UIKit.label("●", "SmallLabel")
	sh.add_child(dot)
	_status = UIKit.label("", "SmallLabel")
	sh.add_child(_status)
	_status_chip.add_child(sh)
	_column.add_child(_status_chip)
	if Net.steam_ok:
		_set_status("Steam: signed in as " + Net.local_name(), UIKit.GOOD)
	else:
		_set_status("Steam isn't running. Solo and LAN still work.")
	UIKit.stagger_in(_column)
	(func() -> void:
		if _first.is_inside_tree():
			_first.grab_focus()).call_deferred()


func _set_status(text: String, color: Color = UIKit.WARN) -> void:
	_status.text = text
	((_status_chip.get_child(0) as HBoxContainer).get_child(0) as Label).add_theme_color_override("font_color", color)


func _build_footer() -> void:
	var f := UIKit.label("A Snack Corp production  ·  Game direction: Dino  ·  Credits in CREDITS.md", "HintLabel")
	add_child(f)
	f.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 32)
	f.offset_left = 120
	# Console-style hints (device-aware chips) + build tag.
	var right := UIKit.hbox(24)
	right.add_child(UIKit.prompt("ui_accept", "Select"))
	right.add_child(UIKit.prompt("ui_cancel", "Back"))
	right.add_child(UIKit.label("build M8  ·  universe-grade snacks", "HintLabel"))
	add_child(right)
	right.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 32)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.grow_vertical = Control.GROW_DIRECTION_BEGIN
	InputSetup.device_changed.connect(func(_pad: bool) -> void:
		if is_instance_valid(right):
			UIKit.refresh_chips(right))


# --- Modals -------------------------------------------------------------------------

func _open_modal(content: Control) -> void:
	if _modal and is_instance_valid(_modal):
		_modal.queue_free()
	_column.visible = false
	_modal = content
	add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE)
	content.offset_left = 120
	content.grow_vertical = Control.GROW_DIRECTION_BOTH
	UIKit.pop_in(content)


func _close_modal() -> void:
	if _modal and is_instance_valid(_modal):
		_modal.queue_free()
	_modal = null
	_column.visible = true
	if _first and _first.is_inside_tree():
		_first.grab_focus()


func _modal_panel(title: String, sub: String) -> Dictionary:
	var p := UIKit.panel("MenuPanel")
	p.custom_minimum_size = Vector2(560, 0)
	var v := UIKit.vbox(14)
	p.add_child(v)
	v.add_child(UIKit.label(title, "H1Label"))
	if sub != "":
		var s := UIKit.label(sub, "Body2Label")
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(s)
	return {"panel": p, "box": v}


func _back_button(v: VBoxContainer) -> Button:
	var back := UIKit.button("Back", "ghost", 48)
	back.pressed.connect(_close_modal)
	v.add_child(back)
	return back


func _open_host() -> void:
	var m := _modal_panel("Host co-op", "Up to 4 Snack Corp contractors. Friends join from Steam invites or over your local network.")
	var v: VBoxContainer = m["box"]
	var steam := UIKit.button("Host on Steam", "primary", 60)
	steam.disabled = not Net.steam_ok
	steam.pressed.connect(func() -> void:
		Net.prepare_steam_host()
		Net.go_to_world())
	v.add_child(steam)
	if not Net.steam_ok:
		var why := UIKit.label("Start Steam to host online.", "SmallLabel")
		why.add_theme_color_override("font_color", UIKit.WARN)
		v.add_child(why)
	var lan := UIKit.button("Host on local network")
	lan.pressed.connect(func() -> void:
		Net.prepare_enet_host()
		Net.go_to_world())
	v.add_child(lan)
	_back_button(v)
	_open_modal(m["panel"])
	(steam if not steam.disabled else lan).grab_focus.call_deferred()


func _open_join() -> void:
	var m := _modal_panel("Join a crew", "Online: accept a Steam invite from a friend and the game opens right away.\nLocal network: type the host's IP address.")
	var v: VBoxContainer = m["box"]
	v.add_child(UIKit.caps("Host IP address"))
	var row := UIKit.hbox(10)
	var ip := LineEdit.new()
	ip.text = "127.0.0.1"
	ip.custom_minimum_size = Vector2(0, 56)
	ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ip)
	var go := UIKit.button("Join", "primary", 56)
	go.custom_minimum_size = Vector2(150, 56)
	go.pressed.connect(func() -> void:
		Net.prepare_enet_join(ip.text.strip_edges())
		Net.go_to_world())
	row.add_child(go)
	v.add_child(row)
	_back_button(v)
	_open_modal(m["panel"])
	ip.grab_focus.call_deferred()


func _open_customizer() -> void:
	var c := Customizer.new()
	c.closed.connect(_close_modal)
	_open_modal(c)
	c.focus_first.call_deferred()


func _open_settings() -> void:
	var sp := SettingsPanel.new()
	sp.closed.connect(_close_modal)
	_open_modal(sp)
	sp.focus_first.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if _modal and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		_close_modal()
		get_viewport().set_input_as_handled()
