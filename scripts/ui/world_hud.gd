class_name WorldHud
extends CanvasLayer
## In-game HUD: crosshair, context hints, objective panel (compressor density /
## black hole mass + time left), crew list, jetpack gauge, messages, pause menu.

const ICON_HOLE := preload("res://assets/icons/vortex_lorc.svg")
const ICON_ROCK := preload("res://assets/icons/rock_lorc.svg")
const ICON_JET := preload("res://assets/icons/jetpack_lorc.svg")
const ICON_HELMET := preload("res://assets/icons/astronaut-helmet_delapouite.svg")
const RES_ICONS := {
	"rock": preload("res://assets/icons/rock_lorc.svg"),
	"metal": preload("res://assets/icons/metal-bar_lorc.svg"),
	"crystal": preload("res://assets/icons/crystal-growth_lorc.svg"),
	"plate": preload("res://assets/icons/anvil_lorc.svg"),
	"circuit": preload("res://assets/icons/gears_lorc.svg"),
	"thruster": preload("res://assets/icons/rocket_lorc.svg"),
	"energy": preload("res://assets/icons/energise_lorc.svg"),
}
const RES_COLORS := {"rock": Color(0.85, 0.78, 0.8), "metal": Color(1.0, 0.6, 0.35), "crystal": Color(0.4, 0.95, 1.0),
	"plate": Color(0.8, 0.85, 0.95), "circuit": Color(0.5, 1.0, 0.5), "thruster": Color(1.0, 0.85, 0.3),
	"energy": Color(0.75, 0.55, 1.0)}
const BUILD_ICONS := {
	"miner": preload("res://assets/icons/drill_lorc.svg"),
	"magnet": preload("res://assets/icons/magnet_lorc.svg"),
	"cannon": preload("res://assets/icons/laser-blast_lorc.svg"),
	"fabricator": preload("res://assets/icons/factory_delapouite.svg"),
	"launchpad": preload("res://assets/icons/crane_delapouite.svg"),
	"collector": preload("res://assets/icons/lightning-arc_lorc.svg"),
	"uplink": preload("res://assets/icons/sun_lorc.svg"),
	"dronebay": preload("res://assets/icons/delivery-drone_delapouite.svg"),
	"beacon": preload("res://assets/icons/defense-satellite_delapouite.svg"),
}
const MSG_SOUND := preload("res://audio/ui/confirmation_002.ogg")

static var menu_open: bool = false

var _crosshair: Crosshair
var _hint: Label
var _message: Label
var _message_tween: Tween
var _obj_icon: TextureRect
var _obj_title: Label
var _obj_text: Label
var _obj_bar: ProgressBar
var _obj_bar2: ProgressBar
var _crew: VBoxContainer
var _jet_bar: ProgressBar
var _jet_box: Control
var _pause: PanelContainer
var _invite_btn: Button
var _net_label: Label
var _res_labels: Dictionary = {}
var _tip: Label
var _tip_check: float = 0.0
var _upg_panel: PanelContainer
var _upg_rows: Dictionary = {}
var _build_bar: HBoxContainer
var _build_cards: Array[PanelContainer] = []


func _ready() -> void:
	menu_open = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_crosshair = Crosshair.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	root.add_child(_crosshair)

	_hint = Label.new()
	_hint.theme_type_variation = "HudLabel"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_WIDTH, 70)
	_hint.offset_left = -500
	_hint.offset_right = 500

	_message = Label.new()
	_message.theme_type_variation = "HeaderLabel"
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_font_size_override("font_size", 40)
	_message.add_theme_constant_override("outline_size", 12)
	root.add_child(_message)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_KEEP_WIDTH, 110)
	_message.offset_left = -700
	_message.offset_right = 700
	_message.modulate.a = 0.0

	_build_resources(root)
	_tip = Label.new()
	_tip.theme_type_variation = "HudLabel"
	_tip.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_tip)
	_tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_WIDTH, 150)
	_tip.offset_left = -420
	_tip.offset_right = 420
	_build_objective(root)
	_build_crew(root)
	_build_jetpack(root)
	_build_build_bar(root)
	_build_pause_menu()
	_build_upgrades_panel()


func _build_objective(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	_obj_icon = _icon(ICON_ROCK, 40, Color(1, 0.65, 0.3))
	head.add_child(_obj_icon)
	_obj_title = Label.new()
	_obj_title.theme_type_variation = "HeaderLabel"
	_obj_title.add_theme_font_size_override("font_size", 26)
	head.add_child(_obj_title)
	_obj_text = Label.new()
	_obj_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_obj_text.custom_minimum_size = Vector2(320, 0)
	_obj_text.add_theme_font_size_override("font_size", 17)
	v.add_child(_obj_text)
	_obj_bar = _bar(v)
	_obj_bar2 = _bar(v)


func _build_resources(root: Control) -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.08, 0.7)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	root.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 14)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	panel.add_child(h)
	for t: String in Inventory.TYPES:
		h.add_child(_icon(RES_ICONS[t], 22, RES_COLORS[t]))
		var l := Label.new()
		l.theme_type_variation = "HudLabel"
		l.custom_minimum_size = Vector2(30, 0)
		l.text = "0"
		h.add_child(l)
		_res_labels[t] = l


func _build_build_bar(root: Control) -> void:
	_build_bar = HBoxContainer.new()
	_build_bar.add_theme_constant_override("separation", 12)
	root.add_child(_build_bar)
	_build_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 110)
	_build_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_build_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for i in Balance.BUILD_ORDER.size():
		var t: String = Balance.BUILD_ORDER[i]
		var info: Dictionary = Balance.BUILDINGS[t]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(230, 0)
		var v := VBoxContainer.new()
		card.add_child(v)
		var h := HBoxContainer.new()
		h.add_child(_icon(BUILD_ICONS[t], 34, Color(1, 0.75, 0.3)))
		var name_l := Label.new()
		name_l.theme_type_variation = "HeaderLabel"
		name_l.add_theme_font_size_override("font_size", 20)
		name_l.text = "%d  %s" % [i + 1, info["name"]]
		h.add_child(name_l)
		v.add_child(h)
		var desc := Label.new()
		desc.text = info["desc"]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(200, 0)
		desc.add_theme_font_size_override("font_size", 14)
		v.add_child(desc)
		var cost := Label.new()
		cost.name = "Cost"
		cost.add_theme_font_size_override("font_size", 15)
		v.add_child(cost)
		_build_bar.add_child(card)
		_build_cards.append(card)
	_build_bar.visible = false


func _update_build_bar(world: World, local: Player) -> void:
	var on := local != null and local.build != null and local.build.active
	_build_bar.visible = on
	if not on:
		return
	for i in _build_cards.size():
		var t: String = Balance.BUILD_ORDER[i]
		var cost: Dictionary = Balance.BUILDINGS[t]["cost"]
		var parts: Array[String] = []
		for r: String in cost:
			parts.append("%d %s" % [cost[r], r])
		var l := _build_cards[i].get_node("VBoxContainer/Cost") as Label
		if l == null:
			l = _build_cards[i].find_child("Cost", true, false) as Label
		l.text = "Cost: " + ", ".join(parts)
		l.modulate = Color.WHITE if world.inventory.can_afford(cost) else Color(1, 0.45, 0.4)
		_build_cards[i].modulate = Color.WHITE if i == local.build.index else Color(1, 1, 1, 0.45)
		_build_cards[i].scale = Vector2.ONE


func _build_crew(root: Control) -> void:
	_crew = VBoxContainer.new()
	_crew.add_theme_constant_override("separation", 4)
	root.add_child(_crew)
	_crew.position = Vector2(20, 18)
	_net_label = Label.new()
	_net_label.theme_type_variation = "HudLabel"
	_net_label.modulate.a = 0.6
	_net_label.add_theme_font_size_override("font_size", 14)
	root.add_child(_net_label)
	_net_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)


func _build_jetpack(root: Control) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	root.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 28)
	h.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h.add_child(_icon(ICON_JET, 28, Color(0.7, 0.9, 1.0)))
	_jet_bar = _bar(h)
	_jet_bar.custom_minimum_size = Vector2(220, 18)
	_jet_box = h


func _icon(tex: Texture2D, px: int, tint: Color) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.modulate = tint
	return r


func _bar(parent: Control) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(320, 18)
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.001
	parent.add_child(b)
	return b


func show_message(text: String, seconds: float) -> void:
	_message.text = text
	if _message_tween:
		_message_tween.kill()
	_message.scale = Vector2.ONE * 1.15
	_message.pivot_offset = _message.size * 0.5
	_message_tween = create_tween()
	_message_tween.tween_property(_message, "modulate:a", 1.0, 0.2)
	_message_tween.parallel().tween_property(_message, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	_message_tween.tween_interval(seconds)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.6)
	if DisplayServer.get_name() != "headless":
		AudioDirector.ui_sound(MSG_SOUND)


func _process(_delta: float) -> void:
	var world := get_parent() as World
	if world == null:
		return
	var local := get_tree().get_first_node_in_group("local_player") as Player
	_update_objective(world)
	_tip_check -= _delta
	if _tip_check <= 0.0 and local:
		_tip_check = 0.25
		var step := Tutorial.advance(Profile.tutorial_step, world, local)
		if step != Profile.tutorial_step:
			Profile.set_tutorial_step(step)
		_tip.text = ("TIP: " + Tutorial.current_text(step)) if step < Tutorial.STEPS.size() else ""
	for t: String in _res_labels:
		var l := _res_labels[t] as Label
		l.text = str(world.inventory.amount(t))
		var show := t in Inventory.RAW_TYPES or world.inventory.amount(t) > 0 or (t != "energy" and world.launch_pad() != null)
		l.visible = show
		(l.get_parent().get_child(l.get_index() - 1) as Control).visible = show
	_update_crew(world, local)
	_net_label.text = "Universe #%d   ·   %s   ·   Start / Esc: menu" % [world.universe, Net.describe()]
	if local:
		_jet_bar.value = local.jetpack_fuel / local.jetpack_fuel_max
		_jet_box.modulate.a = 1.0 if local.jetpack_fuel < local.jetpack_fuel_max - 0.01 else 0.35
		_update_aim(local)
	_update_build_bar(world, local)
	_update_upgrades_panel(world)


func _update_objective(world: World) -> void:
	var c := world.compressor
	var hole := world.hole
	if hole.active:
		_obj_icon.texture = ICON_HOLE
		_obj_icon.modulate = Color(0.75, 0.5, 1.0)
		_obj_title.text = "Keep it fed!"
		var left := hole.seconds_left()
		var mood := "Starving!" if left < 30.0 else ("Hungry" if left < 120.0 else "Content")
		var eaten := world.planet.eaten_fraction()
		_obj_title.text = "Eat the planet!" if hole.mass > 0.8 else "Keep it fed!"
		if world.dyson_done:
			if world.overload_left >= 0.0:
				_obj_title.text = "OVERLOAD"
				_obj_text.text = "The singularity is unstable.\nBig Bang in %d s.\nEnjoy the view." % int(world.overload_left)
				_obj_bar.value = 1.0 - world.overload_left / Balance.OVERLOAD_TIME
				_obj_bar2.visible = false
				return
			_obj_title.text = "Feed it the galaxy"
			_obj_text.text = "Galaxy fed: %d / %d t\nMergers: %d  ·  energy %+.1f/s\nDrones and the Delivery Beacon help. Hole mass %.2f" % [
				int(world.galaxy_fed), int(Balance.GALAXY_GOAL), world.mergers, world.energy_rate, hole.mass]
			_obj_bar.value = clampf(world.galaxy_fed / Balance.GALAXY_GOAL, 0.0, 1.0)
			_obj_bar2.visible = false
			return
		if world.planet_goal_done:
			_obj_title.text = "Build a Dyson sphere" if not world.dyson_done else "Dyson sphere online"
			_obj_text.text = "Dyson panels: %d / %d  (Uplink + parts)\nAccretion: %.1f t/s  ·  energy %+.1f/s\nHole mass %.2f · %s" % [
				world.dyson.segments, Balance.DYSON_GOAL, hole.accretion, world.energy_rate, hole.mass, mood]
			_obj_bar.value = clampf(float(world.dyson.segments) / Balance.DYSON_GOAL, 0.0, 1.0)
			_obj_bar2.visible = true
			_obj_bar2.value = clampf(left / 300.0, 0.0, 1.0)
			return
		_obj_text.text = "Black hole mass %.2f  ·  horizon %.1f m\n%s - pops in ~%s without food.\nPlanet eaten: %d%% (goal %d%%)" % [
			hole.mass, hole.horizon_radius, mood, _fmt_time(left), int(eaten * 100.0), int(Balance.PLANET_GOAL * 100.0)]
		_obj_bar.value = clampf(hole.mass / Balance.HOLE_MAX_MASS, 0.0, 1.0)
		_obj_bar2.visible = true
		_obj_bar2.value = clampf(left / 300.0, 0.0, 1.0)
		_obj_bar2.modulate = Color(1, 0.35, 0.3) if left < 30.0 else Color.WHITE
	elif c.state == Compressor.State.CHARGING:
		_obj_icon.texture = ICON_ROCK
		_obj_icon.modulate = Color(1, 0.65, 0.3)
		_obj_title.text = "Build a black hole"
		_obj_text.text = "Mine the planet (RT / LMB), carry rocks (hold LT / RMB) and feed the Compressor Core.\nDensity: %d%%  (%.0f / %.0f t)" % [
			int(c.density() * 100.0), c.mass_fed, c.target_mass]
		_obj_bar.value = c.density()
		_obj_bar2.visible = false
	else:
		_obj_title.text = "CRITICAL DENSITY"
		_obj_text.text = "Something is about to go very right."
		_obj_bar.value = 1.0
		_obj_bar2.visible = false


func _fmt_time(s: float) -> String:
	if s == INF or s > 5999.0:
		return "a long time"
	return "%d:%02d" % [int(s) / 60, int(s) % 60]


func _update_crew(world: World, local: Player) -> void:
	var ps := world.players.get_children()
	while _crew.get_child_count() < ps.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(_icon(ICON_HELMET, 26, Color.WHITE))
		var l := Label.new()
		l.theme_type_variation = "HudLabel"
		row.add_child(l)
		_crew.add_child(row)
	while _crew.get_child_count() > ps.size():
		var last := _crew.get_child(_crew.get_child_count() - 1)
		_crew.remove_child(last)
		last.queue_free()
	for i in ps.size():
		var p := ps[i] as Player
		var row := _crew.get_child(i)
		(row.get_child(0) as TextureRect).modulate = Player.COLORS[p.slot % Player.COLORS.size()]
		var text := p.display_name + (" (you)" if p == local else "")
		if world.hole.active:
			text += "   time ×%.2f" % Gravity.time_dilation(get_tree(), p.global_position)
		if p.talking:
			text += "   (talking)"
		if p == local and p.voice.muted:
			text += "   [muted]"
		(row.get_child(1) as Label).text = text


func _update_aim(local: Player) -> void:
	if local.is_pilot():
		_crosshair.state = MultiTool.Aim.HOLDING if local.held_rock_name != "" else MultiTool.Aim.NONE
		_hint.text = "Move: left stick / WASD   Up / down: A / B (Space / C)   Steer: right stick / mouse   Boost: L3 / Shift\nTractor: hold LT / RMB   Fling: RT / LMB   Leave: Y / E"
		return
	if local.vehicle:
		_hint.text = "Passenger: you can still mine and grab.   Leave: Y / E"
	var tool_near := local.get_node("Head/MultiTool") as MultiTool
	if local.vehicle == null and tool_near.near_ship() != null and tool_near.aim_state != MultiTool.Aim.ROCK:
		_hint.text = "Y / E  Board JUNK-01"
		_crosshair.state = tool_near.aim_state
		return
	if local.build and local.build.active:
		_crosshair.state = MultiTool.Aim.NONE
		var p := local.build.problem
		_hint.text = ("RT / LMB  Build      " if p == "" else p + "      ") + "LB / RB  Switch      LT / RMB  Cancel"
		return
	var tool := local.get_node("Head/MultiTool") as MultiTool
	var state := tool.aim_state
	_crosshair.state = state
	match state:
		MultiTool.Aim.HOLDING:
			_hint.text = "RT / LMB  Throw      Y / E  Pocket      Release LT / RMB  Drop"
		MultiTool.Aim.ROCK:
			_hint.text = "Hold LT / RMB  Grab rock      Y / E  Pocket it"
		MultiTool.Aim.TILE:
			_hint.text = "Hold RT / LMB  Mine"
		MultiTool.Aim.FOUNDATION:
			_hint.text = "Snack Corp foundation - unmineable (legally)"
		_:
			_hint.text = "D-pad up / Tab  Build machines"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _upg_panel.visible:
			_upg_panel.visible = false
			_set_paused_menu(false)
		else:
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
	_pause.visible = false
	add_child(_pause)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_pause.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.name = "V"
	v.custom_minimum_size = Vector2(380, 0)
	v.add_theme_constant_override("separation", 12)
	_pause.add_child(v)
	var title := Label.new()
	title.theme_type_variation = "HeaderLabel"
	title.text = "Paused (the universe isn't)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var resume := Button.new()
	resume.text = "Resume"
	resume.custom_minimum_size = Vector2(0, 52)
	resume.pressed.connect(func() -> void: _set_paused_menu(false))
	v.add_child(resume)
	var upg := Button.new()
	upg.text = "Upgrades"
	upg.custom_minimum_size = Vector2(0, 52)
	upg.pressed.connect(func() -> void:
		_pause.visible = false
		_upg_panel.visible = true
		(_upg_rows[Upgrades.KEYS[0]]["button"] as Button).grab_focus())
	v.add_child(upg)
	var sett := Button.new()
	sett.text = "Settings"
	sett.custom_minimum_size = Vector2(0, 52)
	sett.pressed.connect(func() -> void:
		_pause.visible = false
		var sp := SettingsPanel.new()
		add_child(sp)
		sp.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		sp.grow_horizontal = Control.GROW_DIRECTION_BOTH
		sp.grow_vertical = Control.GROW_DIRECTION_BOTH
		sp.closed.connect(func() -> void:
			sp.queue_free()
			_set_paused_menu(true))
		sp.focus_first.call_deferred())
	v.add_child(sett)
	_invite_btn = Button.new()
	_invite_btn.text = "Invite Steam friends"
	_invite_btn.custom_minimum_size = Vector2(0, 52)
	_invite_btn.pressed.connect(Net.invite_friends)
	v.add_child(_invite_btn)
	var lan := Label.new()
	lan.text = "LAN IP: " + ", ".join(_lan_addresses())
	lan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lan.modulate.a = 0.7
	v.add_child(lan)
	var help := Label.new()
	help.text = "Move: left stick / WASD   Look: right stick / mouse\nJump + jetpack: A / Space   Sprint: L3 / Shift\nMine: RT / LMB   Grab: hold LT / RMB   Throw: RT while holding\nPocket rock / board ship: Y / E   Build: D-pad up / Tab\nWave: D-pad left / G   Dance: D-pad right / H   Mute mic: D-pad down / V"
	help.add_theme_font_size_override("font_size", 15)
	help.modulate.a = 0.8
	v.add_child(help)
	var leave := Button.new()
	leave.text = "Leave to menu"
	leave.custom_minimum_size = Vector2(0, 52)
	leave.pressed.connect(func() -> void: Net.end_session("Left."))
	v.add_child(leave)


func _build_upgrades_panel() -> void:
	_upg_panel = PanelContainer.new()
	_upg_panel.visible = false
	add_child(_upg_panel)
	_upg_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_upg_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_upg_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(620, 0)
	_upg_panel.add_child(v)
	var title := Label.new()
	title.theme_type_variation = "HeaderLabel"
	title.text = "Snack Corp Upgrade Catalog"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	for k: String in Upgrades.KEYS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var info := Label.new()
		info.custom_minimum_size = Vector2(400, 0)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(info)
		var b := Button.new()
		b.text = "Buy"
		b.custom_minimum_size = Vector2(150, 50)
		b.pressed.connect(func() -> void:
			var w := get_parent() as World
			w.request_upgrade.rpc_id(1, k))
		row.add_child(b)
		v.add_child(row)
		_upg_rows[k] = {"label": info, "button": b}
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(0, 50)
	back.pressed.connect(func() -> void:
		_upg_panel.visible = false
		_set_paused_menu(true))
	v.add_child(back)


func _update_upgrades_panel(world: World) -> void:
	if not _upg_panel.visible:
		return
	for k: String in Upgrades.KEYS:
		var info: Dictionary = Upgrades.INFO[k]
		var lvl := world.upgrades.level(k)
		var c := world.upgrades.cost(k)
		var parts: Array[String] = []
		for r: String in c:
			parts.append("%d %s" % [c[r], r])
		var row: Dictionary = _upg_rows[k]
		(row["label"] as Label).text = "%s  (level %d/%d)\n%s  Cost: %s" % [info["name"], lvl, Upgrades.MAX_LEVEL, info["desc"], ", ".join(parts)]
		var b := row["button"] as Button
		b.disabled = lvl >= Upgrades.MAX_LEVEL or not world.inventory.can_afford(c)
		b.text = "MAXED" if lvl >= Upgrades.MAX_LEVEL else "Buy"


## The Big Bang: white-out, then the credits.
func show_ending(universe: int) -> void:
	menu_open = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var white := ColorRect.new()
	white.color = Color(1, 1, 1, 0)
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(white)
	var dark := ColorRect.new()
	dark.color = Color(0.01, 0.0, 0.03, 0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dark)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 16)
	v.modulate.a = 0.0
	layer.add_child(v)
	var title := Label.new()
	title.theme_type_variation = "TitleLabel"
	title.text = "THE BIG BANG"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var body := Label.new()
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 22)
	body.text = "You fed a black hole an entire galaxy.\nIt got indigestion. A new universe was born.\n\nSnack Corp thanks you for your service.\nYour paycheck is in the old universe.\n\nGame direction: Dino  ·  Built with Claude\nArt & sound: Kenney, game-icons.net, Synth-thetic, Centurion_of_war (see CREDITS.md)\n\nUniverse #%d is ready: \"Continue saved planet\" starts it with your upgrades." % (universe + 1)
	v.add_child(body)
	var btn := Button.new()
	btn.text = "Back to the menu"
	btn.custom_minimum_size = Vector2(320, 56)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func() -> void: Net.end_session("A new universe awaits."))
	v.add_child(btn)
	var tw := create_tween()
	tw.tween_property(white, "color:a", 1.0, 1.5).set_ease(Tween.EASE_IN)
	tw.tween_interval(1.0)
	tw.tween_property(dark, "color:a", 1.0, 2.5)
	tw.parallel().tween_property(white, "color:a", 0.0, 2.5)
	tw.tween_property(v, "modulate:a", 1.0, 1.5)
	tw.tween_callback(btn.grab_focus)


func _lan_addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			out.append(a)
	return out if not out.is_empty() else PackedStringArray(["127.0.0.1"])
