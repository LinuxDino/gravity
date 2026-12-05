class_name WorldHud
extends CanvasLayer
## In-game HUD: session info, players + their time dilation and voice pitch,
## jetpack fuel, center messages, and a pause menu (Invite / Leave).

var _info: Label
var _message: Label
var _help: Label
var _pause: PanelContainer
var _invite_btn: Button
var _message_time: float = 0.0
static var menu_open: bool = false


func _ready() -> void:
	_info = _label(Vector2(16, 12), 16)
	_help = _label(Vector2(16, 0), 14)
	_help.anchor_top = 1.0
	_help.anchor_bottom = 1.0
	_help.offset_top = -34
	_help.modulate.a = 0.6
	_help.text = "Move: left stick / WASD   Look: right stick / mouse   Jump + jetpack: A / Space   Sprint: L3 / Shift   Mute: D-pad down / V   Menu: Start / Esc"
	_message = _label(Vector2.ZERO, 34)
	_message.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message.offset_top = 120
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_build_pause_menu()


func _label(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	add_child(l)
	return l


func show_message(text: String, seconds: float) -> void:
	_message.text = text
	_message_time = seconds


func _process(delta: float) -> void:
	_message_time -= delta
	_message.visible = _message_time > 0.0
	var lines: Array[String] = [Net.describe()]
	var local := get_tree().get_first_node_in_group("local_player") as Player
	var world := get_parent() as World
	if world:
		for p: Player in world.players.get_children():
			var d := Gravity.time_dilation(get_tree(), p.global_position)
			var line := "%s%s  time x%.2f" % ["> " if p == local else "  ", p.display_name, d]
			if p != local:
				line += "  voice pitch x%.2f" % p.voice.current_pitch
			if p.talking:
				line += "  (talking)"
			lines.append(line)
	if local:
		lines.append("Jetpack " + "|".repeat(int(local.jetpack_fuel / local.jetpack_fuel_max * 20.0)))
		if local.voice.muted:
			lines.append("MIC MUTED")
	_info.text = "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_set_paused_menu(not _pause.visible)
		get_viewport().set_input_as_handled()


func _set_paused_menu(open: bool) -> void:
	_pause.visible = open
	menu_open = open
	_invite_btn.visible = Net.can_invite()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		(_pause.get_node("V").get_child(1) as Button).grab_focus()


func _build_pause_menu() -> void:
	_pause = PanelContainer.new()
	_pause.set_anchors_preset(Control.PRESET_CENTER)
	_pause.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause.visible = false
	add_child(_pause)
	var v := VBoxContainer.new()
	v.name = "V"
	v.custom_minimum_size = Vector2(320, 0)
	v.add_theme_constant_override("separation", 10)
	_pause.add_child(v)
	var title := Label.new()
	title.text = "Paused (the universe isn't)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var resume := Button.new()
	resume.text = "Resume"
	resume.pressed.connect(func() -> void: _set_paused_menu(false))
	v.add_child(resume)
	_invite_btn = Button.new()
	_invite_btn.text = "Invite Steam friends"
	_invite_btn.pressed.connect(Net.invite_friends)
	v.add_child(_invite_btn)
	var lan := Label.new()
	lan.text = "LAN IP: " + ", ".join(_lan_addresses())
	lan.modulate.a = 0.7
	v.add_child(lan)
	var leave := Button.new()
	leave.text = "Leave to menu"
	leave.pressed.connect(func() -> void: Net.end_session("Left."))
	v.add_child(leave)


func _lan_addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			out.append(a)
	return out if not out.is_empty() else PackedStringArray(["127.0.0.1"])
