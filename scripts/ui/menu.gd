extends Control
## Main menu. The live black hole showcase renders behind it.
## Controller-navigable (focus starts on the first enabled button).

const SHOWCASE := preload("res://scenes/black_hole_showcase.tscn")

var _status: Label
var _ip: LineEdit


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioDirector.play_music("menu")
	_build_background()

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 64)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_theme_constant_override("separation", 14)
	margin.add_child(col)

	var title := Label.new()
	title.theme_type_variation = "TitleLabel"
	title.text = "SINGULARITY\nSNACKS"
	col.add_child(title)
	var sub := Label.new()
	sub.text = "Feed the void. Together."
	sub.add_theme_font_size_override("font_size", 24)
	col.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	col.add_child(spacer)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 0)
	col.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var cont := CheckBox.new()
	cont.text = "Continue saved planet"
	cont.button_pressed = SaveGame.exists()
	cont.disabled = not SaveGame.exists()
	cont.toggled.connect(func(on: bool) -> void: Net.load_save = on)
	Net.load_save = cont.button_pressed
	v.add_child(cont)

	var host_steam := _button(v, "Host co-op (Steam)", func() -> void:
		Net.prepare_steam_host()
		Net.go_to_world())
	host_steam.disabled = not Net.steam_ok
	var solo := _button(v, "Play solo", func() -> void:
		Net.prepare_solo()
		Net.go_to_world())
	_button(v, "Host LAN", func() -> void:
		Net.prepare_enet_host()
		Net.go_to_world())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_ip = LineEdit.new()
	_ip.text = "127.0.0.1"
	_ip.custom_minimum_size = Vector2(0, 52)
	_ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_ip)
	_button(row, "Join LAN", func() -> void:
		Net.prepare_enet_join(_ip.text.strip_edges())
		Net.go_to_world())
	var open_custom := func() -> void:
		margin.visible = false
		var c := Customizer.new()
		add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		c.grow_horizontal = Control.GROW_DIRECTION_BOTH
		c.grow_vertical = Control.GROW_DIRECTION_BOTH
		c.closed.connect(func() -> void:
			c.queue_free()
			margin.visible = true
			solo.grab_focus())
		c.focus_first.call_deferred()
	if "--dev-customizer" in OS.get_cmdline_user_args():
		open_custom.call_deferred()
	_button(v, "Customize astronaut", open_custom)
	var open_settings := func() -> void:
		margin.visible = false
		var sp := SettingsPanel.new()
		add_child(sp)
		sp.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		sp.grow_horizontal = Control.GROW_DIRECTION_BOTH
		sp.grow_vertical = Control.GROW_DIRECTION_BOTH
		sp.closed.connect(func() -> void:
			sp.queue_free()
			margin.visible = true
			solo.grab_focus())
		sp.focus_first.call_deferred()
	if "--dev-settings" in OS.get_cmdline_user_args():
		open_settings.call_deferred()
	_button(v, "Settings", open_settings)
	_button(v, "Quit", func() -> void: get_tree().quit())

	_status = Label.new()
	_status.modulate = Color(1, 0.8, 0.6)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(440, 0)
	col.add_child(_status)
	_status.text = ("Steam: signed in as " + Net.local_name()) if Net.steam_ok else "Steam isn't running. LAN and solo still work."
	Net.session_ended.connect(func(reason: String) -> void:
		if is_instance_valid(_status) and reason != "":
			_status.text = reason)

	var credits := Label.new()
	credits.text = "A Snack Corp production.  Game direction: Dino.  See CREDITS.md."
	credits.modulate.a = 0.5
	credits.add_theme_font_size_override("font_size", 14)
	add_child(credits)
	credits.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)

	var first := host_steam if not host_steam.disabled else solo
	(func() -> void:
		if first.is_inside_tree():
			first.grab_focus()).call_deferred()


func _build_background() -> void:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	svc.add_child(vp)
	var bg := SHOWCASE.instantiate()
	bg.set_script(null) # no showcase input/HUD handling in the menu
	vp.add_child(bg)
	(bg.get_node("HUD") as CanvasLayer).visible = false
	var rig := bg.get_node("CameraRig")
	rig.set("auto_orbit", true)
	rig.set("idle_resume_time", 0.0)
	rig.call_deferred("set_view", 2.4, -0.18, 62.0)
	# Shift the hole to the right side of the screen.
	var cam := bg.get_node("CameraRig/Camera3D") as Camera3D
	cam.h_offset = -16.0
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.material = _left_gradient()
	add_child(shade)


func _left_gradient() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment(){ COLOR = vec4(0.0, 0.0, 0.02, 0.75 * (1.0 - smoothstep(0.15, 0.6, UV.x))); }"
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 56)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
