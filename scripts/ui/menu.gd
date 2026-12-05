extends Control
## Main menu. Controller-navigable (focus starts on the first button).

var _status: Label
var _ip: LineEdit


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.01, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.custom_minimum_size = Vector2(420, 0)
	v.add_theme_constant_override("separation", 12)
	add_child(v)

	var title := Label.new()
	title.text = "SINGULARITY SNACKS"
	title.add_theme_font_size_override("font_size", 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := Label.new()
	sub.text = "Feed the void. Together.   (M2 co-op test)"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate.a = 0.6
	v.add_child(sub)

	var host_steam := _button(v, "Host co-op (Steam)", func() -> void:
		Net.prepare_steam_host()
		Net.go_to_world())
	host_steam.disabled = not Net.steam_ok
	if not Net.steam_ok:
		host_steam.text += "  - Steam not running"
	_button(v, "Play solo", func() -> void:
		Net.prepare_solo()
		Net.go_to_world())
	_button(v, "Host LAN", func() -> void:
		Net.prepare_enet_host()
		Net.go_to_world())
	var row := HBoxContainer.new()
	v.add_child(row)
	_ip = LineEdit.new()
	_ip.text = "127.0.0.1"
	_ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_ip)
	_button(row, "Join LAN", func() -> void:
		Net.prepare_enet_join(_ip.text.strip_edges())
		Net.go_to_world())
	_button(v, "Black hole showcase (M1)", func() -> void:
		get_tree().change_scene_to_file("res://scenes/black_hole_showcase.tscn"))
	_button(v, "Quit", func() -> void: get_tree().quit())

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.modulate = Color(1, 0.7, 0.5)
	v.add_child(_status)
	_status.text = "Steam: " + ("ready as " + Net.local_name() if Net.steam_ok else "not running (LAN and solo still work)")
	Net.session_ended.connect(func(reason: String) -> void:
		if is_instance_valid(_status) and reason != "":
			_status.text = reason)
	(v.get_child(2) as Button).grab_focus()
	if host_steam.disabled:
		(v.get_child(3) as Button).grab_focus()


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
