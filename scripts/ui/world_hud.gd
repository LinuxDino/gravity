class_name WorldHud
extends CanvasLayer
## In-game HUD (docs/DESIGN_BRIEF.md §5-6). 1920x1080 reference, safe area 64/48.
## Top-left: you + crew. Top-centre: resources + toasts. Top-right: objective +
## black hole widget. Centre: crosshair + context prompt. Bottom: glyph prompts,
## build cards, jetpack. Plus pause menu, upgrade catalog and the ending.

const ICON_TOOL := preload("res://assets/icons/laser-blast_lorc.svg")
const ICON_SHIP := preload("res://assets/icons/spaceship_delapouite.svg")
const RES_ICONS := {
	"rock": preload("res://assets/icons/rock_lorc.svg"),
	"metal": preload("res://assets/icons/metal-bar_lorc.svg"),
	"crystal": preload("res://assets/icons/crystal-growth_lorc.svg"),
	"plate": preload("res://assets/icons/anvil_lorc.svg"),
	"circuit": preload("res://assets/icons/gears_lorc.svg"),
	"thruster": preload("res://assets/icons/rocket_lorc.svg"),
	"energy": preload("res://assets/icons/energise_lorc.svg"),
	"copper": preload("res://assets/icons/stone-pile_delapouite.svg"),
	"gold": preload("res://assets/icons/crystal-bars_lorc.svg"),
	"wire": preload("res://assets/icons/lightning-arc_lorc.svg"),
	"research": preload("res://assets/icons/cubeforce_lorc.svg"),
}
const RES_COLORS := {
	"rock": Color("#C2B6AE"), "metal": Color("#9FB8D6"), "crystal": Color("#6FF2D6"),
	"plate": Color("#E6C38A"), "circuit": Color("#9BE564"), "thruster": Color("#FF9B6A"),
	"energy": Color("#B79CFF"),
	"copper": Color("#E08A4C"), "gold": Color("#FFD15C"), "wire": Color("#F2A65A"),
	"research": Color("#C9A7FF"),
}
const BUILD_ICONS := {
	"workbench": preload("res://assets/icons/hammer-nails_lorc.svg"),
	"belt": preload("res://assets/icons/robot-grab_delapouite.svg"),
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
const UPGRADE_ICONS := {
	"mining": preload("res://assets/icons/mining_lorc.svg"),
	"jetpack": preload("res://assets/icons/jetpack_lorc.svg"),
	"ship_thrust": preload("res://assets/icons/rocket_lorc.svg"),
	"tractor": preload("res://assets/icons/magnet_lorc.svg"),
}
const MSG_SOUND := preload("res://audio/ui/confirmation_002.ogg")
const TOAST_SOUND := preload("res://audio/ui/tap-a.ogg")
const SAFE := Vector2(64, 48)

static var menu_open: bool = false

var _root: Control
var _crosshair: Crosshair
var _center_prompt: HBoxContainer
var _prompts: HBoxContainer
var _big: VBoxContainer
var _big_title: Label
var _big_sub: Label
var _big_tween: Tween
var _toasts: VBoxContainer
var _tip_panel: PanelContainer
var _tip_label: Label
var _tip_check: float = 0.0
var _me_dot: Label
var _me_name: Label
var _me_time: Label
var _roster: VBoxContainer
var _res_pill: PanelContainer
var _res_items: Dictionary = {}
var _res_last: Dictionary = {}
var _res_seen: Dictionary = {}
var _obj_act: Label
var _obj_title: Label
var _obj_text: Label
var _obj_bar1: UIKit.LabelledBar
var _obj_bar2: UIKit.LabelledBar
var _obj_dot: Label
var _hole_widget: HoleWidget
var _tool_label: Label
var _jet: UIKit.LabelledBar
var _jet_box: PanelContainer
var _pilot_card: PanelContainer
var _pilot_card_t: float = 0.0
var _was_pilot: bool = false
var _build_strip: HBoxContainer
var _build_cards: Array[PanelContainer] = []
var _build_desc: Label
var _build_wrap: VBoxContainer
var _pause: PanelContainer
var _pause_first: Button
var _invite_btn: Button
var _session_label: Label
var _upg_panel: PanelContainer
var _upg_rows: Dictionary = {}
var _dim: ColorRect


func _ready() -> void:
	menu_open = false
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_center()
	_build_top_left()
	_build_resources()
	_build_objective()
	_build_bottom()
	_build_build_strip()
	_dim = ColorRect.new()
	_dim.color = Color(0.027, 0.024, 0.059, 0.55)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.visible = false
	add_child(_dim)
	_build_pause()
	_build_upgrades()
	InputSetup.device_changed.connect(func(_p: bool) -> void:
		UIKit.refresh_chips(self)
		for box: Control in [_prompts, _center_prompt]:
			box.set_meta("key", ""))


# =============================================================================
# Building blocks
# =============================================================================

func _build_center() -> void:
	_crosshair = Crosshair.new()
	_root.add_child(_crosshair)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_center_prompt = UIKit.hbox(8)
	_root.add_child(_center_prompt)
	_center_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_center_prompt.position = Vector2(-60, 44)

	_big = UIKit.vbox(6)
	_big.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(_big)
	_big.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_KEEP_WIDTH)
	_big.offset_left = -760
	_big.offset_right = 760
	_big.offset_top = 210
	_big_title = UIKit.label("", "FloatLabel")
	_big_title.add_theme_font_size_override("font_size", 56)
	_big_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.add_child(_big_title)
	_big_sub = UIKit.label("", "BodyLabel")
	_big_sub.add_theme_font_size_override("font_size", 24)
	_big_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_big_sub.add_theme_constant_override("outline_size", 8)
	_big_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_big.add_child(_big_sub)
	_big.modulate.a = 0.0


func _build_top_left() -> void:
	var col := UIKit.vbox(10)
	_root.add_child(col)
	col.position = SAFE
	var chip := UIKit.panel("PillPanel")
	var h := UIKit.hbox(10)
	_me_dot = UIKit.label("●", "DataLabel")
	h.add_child(_me_dot)
	_me_name = UIKit.label("", "DataLabel")
	h.add_child(_me_name)
	_me_time = UIKit.label("", "DataLabel")
	_me_time.add_theme_color_override("font_color", UIKit.VIOLET)
	h.add_child(_me_time)
	chip.add_child(h)
	col.add_child(chip)
	_roster = UIKit.vbox(6)
	col.add_child(_roster)


func _build_resources() -> void:
	var wrap := UIKit.vbox(10)
	_root.add_child(wrap)
	wrap.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	wrap.offset_top = SAFE.y
	wrap.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_res_pill = UIKit.panel("PillPanel")
	_res_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := UIKit.hbox(22)
	_res_pill.add_child(h)
	for t: String in Inventory.TYPES:
		var item := UIKit.hbox(8)
		item.add_child(UIKit.icon(RES_ICONS[t], 26, RES_COLORS[t]))
		var l := UIKit.label("0", "DataLabel")
		l.custom_minimum_size = Vector2(40, 0)
		item.add_child(l)
		item.visible = t in Inventory.RAW_TYPES
		h.add_child(item)
		_res_items[t] = {"box": item, "label": l}
	wrap.add_child(_res_pill)
	_toasts = UIKit.vbox(8)
	_toasts.custom_minimum_size = Vector2(440, 0)
	_toasts.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wrap.add_child(_toasts)


func _build_objective() -> void:
	var col := UIKit.vbox(12)
	_root.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	col.offset_right = -SAFE.x
	col.offset_top = SAFE.y
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var p := UIKit.panel()
	p.custom_minimum_size = Vector2(400, 0)
	var v := UIKit.vbox(8)
	p.add_child(v)
	var head := UIKit.hbox(8)
	_obj_dot = UIKit.label("●", "SmallLabel")
	_obj_dot.add_theme_color_override("font_color", UIKit.ORANGE)
	head.add_child(_obj_dot)
	_obj_act = UIKit.caps("Act 1 · The Forge")
	head.add_child(_obj_act)
	v.add_child(head)
	_obj_title = UIKit.label("", "H2Label")
	v.add_child(_obj_title)
	_obj_text = UIKit.label("", "Body2Label")
	_obj_text.add_theme_font_size_override("font_size", 18)
	_obj_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_obj_text.custom_minimum_size = Vector2(368, 0)
	v.add_child(_obj_text)
	_obj_bar1 = UIKit.LabelledBar.new("Density")
	v.add_child(_obj_bar1)
	_obj_bar2 = UIKit.LabelledBar.new("", "BarCyan")
	v.add_child(_obj_bar2)
	col.add_child(p)
	_hole_widget = HoleWidget.new()
	col.add_child(_hole_widget)


func _build_bottom() -> void:
	_prompts = UIKit.hbox(28)
	_root.add_child(_prompts)
	_prompts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	_prompts.offset_bottom = -SAFE.y - 60
	_prompts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompts.grow_vertical = Control.GROW_DIRECTION_BEGIN

	_tip_panel = UIKit.panel("ChipPanel")
	_root.add_child(_tip_panel)
	_tip_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	_tip_panel.offset_bottom = -SAFE.y - 130
	_tip_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tip_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var th := UIKit.hbox(10)
	th.name = "Row"
	var tag := UIKit.caps("Tip")
	tag.add_theme_color_override("font_color", UIKit.ORANGE)
	th.add_child(tag)
	var tip_chip := UIKit.chip("move_forward")
	tip_chip.name = "Chip"
	th.add_child(tip_chip)
	_tip_label = UIKit.label("", "BodyLabel")
	_tip_label.add_theme_font_size_override("font_size", 18)
	th.add_child(_tip_label)
	_tip_panel.add_child(th)
	_tip_panel.visible = false

	var tool := UIKit.panel("PillPanel")
	_root.add_child(tool)
	tool.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE)
	tool.offset_left = SAFE.x
	tool.offset_bottom = -SAFE.y
	tool.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var tb := UIKit.hbox(10)
	tb.add_child(UIKit.icon(ICON_TOOL, 26, UIKit.ORANGE))
	_tool_label = UIKit.caps("Snack-o-Matic")
	_tool_label.add_theme_color_override("font_color", UIKit.TEXT_1)
	tb.add_child(_tool_label)
	tool.add_child(tb)

	_jet_box = UIKit.panel("PillPanel")
	_root.add_child(_jet_box)
	_jet_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	_jet_box.offset_right = -SAFE.x
	_jet_box.offset_bottom = -SAFE.y
	_jet_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_jet_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_jet = UIKit.LabelledBar.new("Jetpack", "BarCyan")
	_jet.custom_minimum_size = Vector2(240, 0)
	_jet_box.add_child(_jet)

	_pilot_card = UIKit.panel()
	_root.add_child(_pilot_card)
	_pilot_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE)
	_pilot_card.offset_left = SAFE.x
	_pilot_card.offset_bottom = -SAFE.y - 70
	_pilot_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var pv := UIKit.vbox(10)
	var ph := UIKit.hbox(10)
	ph.add_child(UIKit.icon(ICON_SHIP, 28, UIKit.CYAN))
	ph.add_child(UIKit.label("JUNK-01 controls", "H2Label"))
	pv.add_child(ph)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 10)
	for pr: Array in [["move_forward", "Fly"], ["look_left", "Steer"], ["jump", "Up"], ["descend", "Down"],
			["sprint", "Boost"], ["tool_secondary", "Tractor"], ["tool_primary", "Fling"], ["interact", "Leave"]]:
		grid.add_child(UIKit.prompt(pr[0], pr[1]))
	pv.add_child(grid)
	_pilot_card.add_child(pv)
	_pilot_card.visible = false


func _build_build_strip() -> void:
	_build_wrap = UIKit.vbox(10)
	_root.add_child(_build_wrap)
	_build_wrap.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	_build_wrap.offset_bottom = -SAFE.y - 64
	_build_wrap.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_build_wrap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var desc_panel := UIKit.panel("ChipPanel")
	desc_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_build_desc = UIKit.label("", "BodyLabel")
	_build_desc.add_theme_font_size_override("font_size", 18)
	desc_panel.add_child(_build_desc)
	_build_wrap.add_child(desc_panel)
	_build_strip = UIKit.hbox(12)
	_build_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_build_wrap.add_child(_build_strip)
	for t: String in Balance.BUILD_ORDER:
		var info: Dictionary = Balance.BUILDINGS[t]
		var card := UIKit.panel("CardPanel")
		card.custom_minimum_size = Vector2(150, 172)
		var v := UIKit.vbox(6)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(v)
		var ic := UIKit.icon(BUILD_ICONS[t], 52, UIKit.TEXT_1)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		var n := UIKit.label(String(info["name"]), "BodyLabel")
		n.add_theme_font_size_override("font_size", 17)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(n)
		var costs := UIKit.vbox(2)
		v.add_child(costs)
		for r: String in info["cost"]:
			var row := UIKit.hbox(6)
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_child(UIKit.icon(RES_ICONS[r], 16, RES_COLORS[r]))
			var cl := UIKit.label(str(info["cost"][r]), "DataLabel")
			cl.add_theme_font_size_override("font_size", 15)
			cl.name = "C_" + r
			row.add_child(cl)
			costs.add_child(row)
		card.pivot_offset = Vector2(75, 86)
		_build_strip.add_child(card)
		_build_cards.append(card)
	_build_wrap.visible = false


# =============================================================================
# Messages
# =============================================================================

## Big centred moment: first line = title, the rest = subtitle.
func show_message(text: String, seconds: float) -> void:
	var lines := text.split("\n", false)
	_big_title.text = lines[0] if lines.size() > 0 else ""
	_big_sub.text = "\n".join(lines.slice(1)) if lines.size() > 1 else ""
	if _big_tween:
		_big_tween.kill()
	_big.pivot_offset = Vector2(760, 40)
	_big.scale = Vector2.ONE * 1.25
	_big_tween = create_tween()
	_big_tween.set_parallel(true)
	_big_tween.tween_property(_big, "modulate:a", 1.0, 0.25)
	_big_tween.tween_property(_big, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_big_tween.chain().tween_interval(seconds)
	_big_tween.chain().tween_property(_big, "modulate:a", 0.0, 0.5)
	if DisplayServer.get_name() != "headless":
		AudioDirector.ui_sound(MSG_SOUND)


## Small notification card under the resource pill. kind: info|good|bad|warn|memo
func toast(text: String, kind: String = "info", sub: String = "") -> void:
	var color: Color = {"good": UIKit.GOOD, "bad": UIKit.BAD, "warn": UIKit.WARN, "memo": UIKit.ORANGE}.get(kind, UIKit.CYAN)
	var card := UIKit.panel("ToastPanel")
	var h := UIKit.hbox(12)
	var bar := ColorRect.new()
	bar.color = color
	bar.custom_minimum_size = Vector2(4, 0)
	h.add_child(bar)
	var v := UIKit.vbox(2)
	var t := UIKit.label(text, "BodyLabel")
	t.add_theme_font_size_override("font_size", 18)
	v.add_child(t)
	if sub != "":
		v.add_child(UIKit.label(sub, "SmallLabel"))
	h.add_child(v)
	card.add_child(h)
	_toasts.add_child(card)
	while _toasts.get_child_count() > 3:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	card.modulate.a = 0.0
	var tw := card.create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.18)
	tw.tween_interval(3.5)
	tw.tween_property(card, "modulate:a", 0.0, 0.22)
	tw.tween_callback(card.queue_free)
	if DisplayServer.get_name() != "headless":
		AudioDirector.ui_sound(TOAST_SOUND, 1.2)


# =============================================================================
# Per-frame
# =============================================================================

func _process(delta: float) -> void:
	var world := get_parent() as World
	if world == null:
		return
	var local := get_tree().get_first_node_in_group("local_player") as Player
	_update_resources(world)
	_update_objective(world)
	_update_people(world, local)
	_update_bottom(world, local, delta)
	_update_tip(world, local, delta)
	var menu := _pause.visible or _upg_panel.visible or menu_open
	_dim.visible = menu
	_root.modulate.a = move_toward(_root.modulate.a, 0.25 if menu else 1.0, delta * 6.0)
	if _upg_panel.visible:
		_update_upgrades(world)
	if _pause.visible:
		_session_label.text = "%s  ·  Universe #%d" % [Net.describe(), world.universe]


func _update_resources(world: World) -> void:
	for t: String in _res_items:
		var amount := world.inventory.amount(t)
		var item: Dictionary = _res_items[t]
		var l := item["label"] as Label
		if amount > 0:
			_res_seen[t] = true
		(item["box"] as Control).visible = t in Inventory.RAW_TYPES or _res_seen.has(t)
		var last := int(_res_last.get(t, amount))
		if amount != last:
			l.text = str(amount)
			if amount > last and (item["box"] as Control).is_visible_in_tree():
				_pop(l, "+%d" % (amount - last), UIKit.GOOD)
		elif l.text != str(amount):
			l.text = str(amount)
		_res_last[t] = amount


func _pop(l: Label, text: String, color: Color) -> void:
	l.pivot_offset = l.size * 0.5
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE * 1.18, 0.08)
	tw.tween_property(l, "scale", Vector2.ONE, 0.12)
	var f := UIKit.label(text, "DataLabel")
	f.add_theme_color_override("font_color", color)
	f.add_theme_font_size_override("font_size", 16)
	_root.add_child(f)
	f.global_position = l.global_position + Vector2(0, 30)
	var fw := f.create_tween().set_parallel(true)
	fw.tween_property(f, "global_position:y", f.global_position.y + 18.0, 0.6)
	fw.tween_property(f, "modulate:a", 0.0, 0.6)
	fw.chain().tween_callback(f.queue_free)


func _update_objective(world: World) -> void:
	var c := world.compressor
	var hole := world.hole
	_obj_dot.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.005)
	_hole_widget.visible = hole.active
	if hole.active:
		_hole_widget.mass = hole.mass
		_hole_widget.seconds_left = hole.seconds_left()
		_hole_widget.accretion = hole.accretion
	var eaten := world.planet.eaten_fraction()
	if world.overload_left >= 0.0:
		_set_obj("Act 6 · Overload", "It's unstable", "Big Bang in %d s. Enjoy the view." % int(world.overload_left),
			"Overload", 1.0 - world.overload_left / Balance.OVERLOAD_TIME, "%d s" % int(world.overload_left), "BarBad", "", 0.0, "")
	elif world.dyson_done:
		_set_obj("Act 5 · Galaxy", "Feed it the galaxy", "Drones and the Delivery Beacon bring snacks from far away.",
			"Galaxy fed", world.galaxy_fed / Balance.GALAXY_GOAL, "%d / %d t" % [int(world.galaxy_fed), int(Balance.GALAXY_GOAL)], "BarViolet",
			"", 0.0, "")
	elif world.planet_goal_done:
		_set_obj("Act 4 · Dyson sphere", "Wrap it in panels", "Build a Dyson Uplink. Feeding faster makes more energy.",
			"Dyson panels", float(world.dyson.segments) / Balance.DYSON_GOAL, "%d / %d" % [world.dyson.segments, Balance.DYSON_GOAL], "BarCyan",
			"Energy", clampf(world.inventory.energy / 500.0, 0.0, 1.0), "%+.1f / s" % world.energy_rate)
	elif hole.active:
		_set_obj("Act 2 · Eat the planet", "Feed it the planet", "Drill, carry and fling rocks into the hole. Machines help.",
			"Planet eaten", eaten / Balance.PLANET_GOAL, "%d%% of %d%%" % [int(eaten * 100.0), int(Balance.PLANET_GOAL * 100.0)], "",
			"", 0.0, "")
	elif c.state == Compressor.State.CHARGING:
		_set_obj("Act 1 · The Forge", "Build a black hole", "Drill the ground, carry rocks to the Compressor Core and throw them in.",
			"Core density", c.density(), "%d%%" % int(c.density() * 100.0), "", "", 0.0, "")
	else:
		_set_obj("Act 1 · The Forge", "Critical density", "Something is about to go very right.",
			"Core density", 1.0, "100%", "BarWarn", "", 0.0, "")


func _set_obj(act: String, title: String, text: String, b1: String, v1: float, t1: String, var1: String,
		b2: String, v2: float, t2: String) -> void:
	_obj_act.text = act.to_upper()
	_obj_title.text = title
	_obj_text.text = text
	_obj_bar1.caption.text = b1.to_upper()
	_obj_bar1.set_value(v1, t1)
	_obj_bar1.set_color(var1)
	_obj_bar2.visible = b2 != ""
	if b2 != "":
		_obj_bar2.caption.text = b2.to_upper()
		_obj_bar2.set_value(v2, t2)


func _update_people(world: World, local: Player) -> void:
	if local:
		_me_dot.add_theme_color_override("font_color", Player.COLORS[local.slot % Player.COLORS.size()])
		_me_name.text = local.display_name + ("  · mic muted" if local.voice.muted else "")
		var d := Gravity.time_dilation(get_tree(), local.global_position)
		_me_time.text = ("time ×%.2f" % d) if absf(d - 1.0) > 0.02 else ""
	var others: Array[Player] = []
	for p: Node in world.players.get_children():
		if p != local:
			others.append(p as Player)
	while _roster.get_child_count() < others.size():
		var row := UIKit.hbox(8)
		row.add_child(UIKit.label("●", "SmallLabel"))
		row.add_child(UIKit.label("", "SmallLabel"))
		_roster.add_child(row)
	while _roster.get_child_count() > others.size():
		var last := _roster.get_child(_roster.get_child_count() - 1)
		_roster.remove_child(last)
		last.queue_free()
	for i in others.size():
		var row := _roster.get_child(i) as HBoxContainer
		(row.get_child(0) as Label).add_theme_color_override("font_color", Player.COLORS[others[i].slot % Player.COLORS.size()])
		var txt := others[i].display_name
		if others[i].talking:
			txt += "  ◉ talking"
		if others[i].vehicle:
			txt += "  · in the ship"
		(row.get_child(1) as Label).text = txt


func _update_bottom(world: World, local: Player, delta: float) -> void:
	if local == null:
		return
	var fuel := local.jetpack_fuel / local.jetpack_fuel_max
	_jet.set_value(fuel, "%d%%" % int(fuel * 100.0))
	_jet_box.modulate.a = move_toward(_jet_box.modulate.a, 1.0 if fuel < 0.99 and local.vehicle == null else 0.0, delta * 3.0)
	if local.is_pilot() and not _was_pilot:
		_pilot_card_t = 10.0
		UIKit.refresh_chips(_pilot_card)
	_was_pilot = local.is_pilot()
	_pilot_card_t -= delta
	_pilot_card.visible = local.is_pilot() and _pilot_card_t > 0.0
	var mode := "Snack-o-Matic"
	if local.is_pilot():
		mode = "JUNK-01  ·  tractor ready"
	elif local.build and local.build.active:
		mode = "Build mode"
	_tool_label.text = mode.to_upper()
	_update_build_strip(world, local)
	_update_aim(local)


func _update_tip(world: World, local: Player, delta: float) -> void:
	_tip_check -= delta
	if _tip_check > 0.0 or local == null:
		return
	_tip_check = 0.25
	var step := Tutorial.advance(Profile.tutorial_step, world, local)
	if step != Profile.tutorial_step:
		Profile.set_tutorial_step(step)
	var txt := Tutorial.current_text(step)
	_tip_panel.visible = txt != "" and not (local.build and local.build.active) and local.vehicle == null
	_tip_label.text = txt
	var chip := _tip_panel.get_node("Row/Chip") as PanelContainer
	if txt != "" and String(chip.get_meta("action")) != Tutorial.current_action(step):
		chip.set_meta("action", Tutorial.current_action(step))
		UIKit.refresh_chip(chip)


## Context prompts (bottom centre + under the crosshair) and the crosshair state.
func _update_aim(local: Player) -> void:
	var tool := local.get_node("Head/MultiTool") as MultiTool
	var prompts: Array = []
	var center: Array = []
	if local.is_pilot():
		_crosshair.state = MultiTool.Aim.HOLDING if local.held_rock_name != "" else MultiTool.Aim.NONE
		if not _pilot_card.visible:
			prompts = [["tool_secondary", "Tractor"], ["tool_primary", "Fling"], ["interact", "Leave"]]
	elif local.build and local.build.active:
		_crosshair.state = MultiTool.Aim.NONE
		prompts = [["tool_primary", "Build"], ["build_next", "Next"], ["tool_secondary", "Cancel"]]
		if local.build.selected_type() == "belt":
			prompts = [["tool_primary", "Place point"], ["build_raise", "Up"], ["build_lower", "Down"], ["tool_secondary", "Cancel"]]
	else:
		_crosshair.state = tool.aim_state
		match tool.aim_state:
			MultiTool.Aim.HOLDING:
				prompts = [["tool_primary", "Throw"], ["interact", "Pocket"]]
			MultiTool.Aim.ROCK:
				center = [["tool_secondary", "Grab"], ["interact", "Pocket"]]
			MultiTool.Aim.TILE:
				prompts = [["tool_primary", "Drill"], ["build_menu", "Build"]]
			_:
				prompts = [["build_menu", "Build"]]
		if local.vehicle:
			prompts = [["interact", "Leave seat"]]
		elif tool.near_ship() != null and tool.aim_state != MultiTool.Aim.ROCK:
			center = [["interact", "Board JUNK-01"]]
		elif Workbench.usable_near(get_tree(), local) != null and tool.aim_state != MultiTool.Aim.ROCK:
			center = [["interact", "Craft"]]
	_set_prompts(_prompts, prompts)
	_set_prompts(_center_prompt, center)


func _set_prompts(box: HBoxContainer, list: Array) -> void:
	var key := str(list) + str(InputSetup.using_pad)
	if box.get_meta("key", "") == key:
		return
	box.set_meta("key", key)
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	for pr: Array in list:
		box.add_child(UIKit.prompt(pr[0], pr[1]))
	if box == _center_prompt:
		_center_prompt.position = Vector2(-_center_prompt.get_combined_minimum_size().x * 0.5, 40)


func _update_build_strip(world: World, local: Player) -> void:
	var on := local.build != null and local.build.active
	if on != _build_wrap.visible:
		_build_wrap.visible = on
		if on:
			UIKit.pop_in(_build_wrap)
			# The card strip sits where big messages show: clear the message.
			if _big_tween:
				_big_tween.kill()
			_big.modulate.a = 0.0
	_prompts.visible = not on or true
	if not on:
		return
	# Show a window of 7 cards around the selection; keep the strip low so the ghost stays visible.
	var n_cards := _build_cards.size()
	var first := clampi(local.build.index - 3, 0, maxi(0, n_cards - 7))
	for i in n_cards:
		_build_cards[i].visible = i >= first and i < first + 7
	_build_wrap.reset_size()
	var vp := _root.size
	_build_wrap.position = Vector2((vp.x - _build_wrap.size.x) * 0.5, vp.y - _build_wrap.size.y - SAFE.y - 110)
	for i in _build_cards.size():
		var t: String = Balance.BUILD_ORDER[i]
		var card := _build_cards[i]
		var sel := i == local.build.index
		card.theme_type_variation = "CardSelected" if sel else "CardPanel"
		card.scale = card.scale.lerp(Vector2.ONE * (1.06 if sel else 1.0), 0.3)
		card.position.y = lerpf(card.position.y, -10.0 if sel else 0.0, 0.3)
		card.modulate.a = 1.0 if sel else 0.7
		var cost: Dictionary = Balance.BUILDINGS[t]["cost"]
		for r: String in cost:
			var cl := card.find_child("C_" + r, true, false) as Label
			if cl:
				cl.add_theme_color_override("font_color", UIKit.TEXT_1 if world.inventory.amount(r) >= int(cost[r]) else UIKit.BAD)
		if sel:
			var p := local.build.problem
			var h := local.build.hint
			_build_desc.text = (h if h != "" else String(Balance.BUILDINGS[t]["desc"])) + ("" if p == "" else "   ·   " + p)
			_build_desc.add_theme_color_override("font_color", UIKit.TEXT_1 if p == "" else UIKit.WARN)


# =============================================================================
# Pause menu (left column) + upgrades
# =============================================================================

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _upg_panel.visible:
			_upg_panel.visible = false
			_set_paused_menu(true)
		else:
			_set_paused_menu(not _pause.visible)
		get_viewport().set_input_as_handled()


var _craft: CraftPanel


## Workbench recipes (opened by Interact near a bench).
func open_craft(world: World) -> void:
	if menu_open or (_craft and is_instance_valid(_craft)):
		return
	_craft = CraftPanel.create(world)
	add_child(_craft)
	_craft.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_craft.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_craft.grow_vertical = Control.GROW_DIRECTION_BOTH
	menu_open = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	UIKit.pop_in(_craft)
	_craft.closed.connect(func() -> void:
		_craft.queue_free()
		_craft = null
		menu_open = false
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	_craft.focus_first.call_deferred()


func _set_paused_menu(open: bool) -> void:
	_pause.visible = open
	menu_open = open or _upg_panel.visible
	_invite_btn.visible = Net.can_invite()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu_open else Input.MOUSE_MODE_CAPTURED
	if open:
		UIKit.pop_in(_pause)
		_pause_first.grab_focus()


func _build_pause() -> void:
	_pause = UIKit.panel("MenuPanel")
	_pause.visible = false
	add_child(_pause)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE)
	_pause.offset_left = 120
	_pause.grow_vertical = Control.GROW_DIRECTION_BOTH
	_pause.custom_minimum_size = Vector2(520, 0)
	var v := UIKit.vbox(12)
	_pause.add_child(v)
	v.add_child(UIKit.label("Paused", "H1Label"))
	var note := UIKit.label("The universe doesn't pause. Neither does the hole.", "Body2Label")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(460, 0)
	v.add_child(note)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	v.add_child(gap)
	_pause_first = UIKit.button("Resume", "primary", 60)
	_pause_first.pressed.connect(func() -> void: _set_paused_menu(false))
	v.add_child(_pause_first)
	var upg := UIKit.button("Upgrades")
	upg.pressed.connect(func() -> void:
		_pause.visible = false
		_upg_panel.visible = true
		menu_open = true
		UIKit.pop_in(_upg_panel)
		(_upg_rows[Upgrades.KEYS[0]]["button"] as Button).grab_focus())
	v.add_child(upg)
	var sett := UIKit.button("Settings")
	sett.pressed.connect(func() -> void:
		_pause.visible = false
		var sp := SettingsPanel.new()
		add_child(sp)
		sp.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		sp.grow_horizontal = Control.GROW_DIRECTION_BOTH
		sp.grow_vertical = Control.GROW_DIRECTION_BOTH
		UIKit.pop_in(sp)
		sp.closed.connect(func() -> void:
			sp.queue_free()
			_set_paused_menu(true))
		sp.focus_first.call_deferred())
	v.add_child(sett)
	_invite_btn = UIKit.button("Invite Steam friends")
	_invite_btn.pressed.connect(Net.invite_friends)
	v.add_child(_invite_btn)
	var leave := UIKit.button("Leave to menu", "ghost", 52)
	leave.pressed.connect(func() -> void: Net.end_session("Left."))
	v.add_child(leave)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	v.add_child(UIKit.caps("Session"))
	_session_label = UIKit.label("", "SmallLabel")
	v.add_child(_session_label)
	v.add_child(UIKit.label("LAN IP: " + ", ".join(_lan_addresses()), "HintLabel"))


func _build_upgrades() -> void:
	_upg_panel = UIKit.panel("MenuPanel")
	_upg_panel.visible = false
	add_child(_upg_panel)
	_upg_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_upg_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_upg_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := UIKit.vbox(14)
	v.custom_minimum_size = Vector2(760, 0)
	_upg_panel.add_child(v)
	v.add_child(UIKit.label("Upgrade catalog", "H1Label"))
	v.add_child(UIKit.label("Snack Corp invests in you. Using your materials.", "Body2Label"))
	for k: String in Upgrades.KEYS:
		var card := UIKit.panel("CardPanel")
		var h := UIKit.hbox(16)
		card.add_child(h)
		h.add_child(UIKit.icon(UPGRADE_ICONS[k], 48, UIKit.ORANGE))
		var info := UIKit.vbox(4)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := UIKit.label(String(Upgrades.INFO[k]["name"]), "H2Label")
		title.add_theme_font_size_override("font_size", 24)
		info.add_child(title)
		var desc := UIKit.label("", "Body2Label")
		desc.add_theme_font_size_override("font_size", 17)
		info.add_child(desc)
		var pips := UIKit.label("", "DataLabel")
		pips.add_theme_color_override("font_color", UIKit.ORANGE)
		info.add_child(pips)
		h.add_child(info)
		var b := UIKit.button("Buy", "secondary", 52)
		b.custom_minimum_size = Vector2(190, 52)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void:
			var w := get_parent() as World
			w.request_upgrade.rpc_id(1, k))
		h.add_child(b)
		v.add_child(card)
		_upg_rows[k] = {"desc": desc, "pips": pips, "button": b}
	var back := UIKit.button("Back", "ghost", 48)
	back.pressed.connect(func() -> void:
		_upg_panel.visible = false
		_set_paused_menu(true))
	v.add_child(back)


func _update_upgrades(world: World) -> void:
	for k: String in Upgrades.KEYS:
		var lvl := world.upgrades.level(k)
		var c := world.upgrades.cost(k)
		var parts: Array[String] = []
		for r: String in c:
			parts.append("%d %s" % [c[r], r])
		var row: Dictionary = _upg_rows[k]
		(row["desc"] as Label).text = "%s   Cost: %s" % [Upgrades.INFO[k]["desc"], ", ".join(parts)]
		(row["pips"] as Label).text = "●".repeat(lvl) + "○".repeat(Upgrades.MAX_LEVEL - lvl)
		var b := row["button"] as Button
		b.disabled = lvl >= Upgrades.MAX_LEVEL or not world.inventory.can_afford(c)
		b.text = "MAXED" if lvl >= Upgrades.MAX_LEVEL else ("BUY" if not b.disabled else "CAN'T AFFORD")


func _lan_addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			out.append(a)
	return out if not out.is_empty() else PackedStringArray(["127.0.0.1"])


# =============================================================================
# Ending
# =============================================================================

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
	dark.color = Color(0.027, 0.024, 0.059, 0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	# A new universe: warm core glow, violet haze, newborn stars (fades in with COLOR.a).
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = (UV - 0.5) * vec2(1.78, 1.0);
	float r = length(uv);
	vec3 col = COLOR.rgb;
	col += vec3(0.45, 0.16, 0.6) * exp(-r * 2.2) * 0.55;
	col += vec3(1.0, 0.48, 0.1) * exp(-r * 6.0) * (0.55 + 0.08 * sin(TIME * 1.3));
	vec2 cells = vec2(160.0, 90.0);
	vec2 g = floor(UV * cells);
	vec2 f = fract(UV * cells) - vec2(h(g + 7.0), h(g + 13.0)) * 0.6 - 0.2;
	float star = step(0.985, h(g)) * smoothstep(0.12, 0.0, length(f * vec2(1.78, 1.0)));
	star *= (0.55 + 0.45 * sin(TIME * 2.0 + h(g + 3.0) * 30.0)) * smoothstep(0.15, 0.45, r);
	col += vec3(1.0, 0.92, 0.85) * star * 0.9;
	COLOR = vec4(col, COLOR.a);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	dark.material = mat
	layer.add_child(dark)
	var v := UIKit.vbox(18)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	layer.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.modulate.a = 0.0
	var title := UIKit.label("THE BIG BANG", "LogoLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	for line: Array in [
		["You fed a black hole an entire galaxy. It got indigestion.", "BodyLabel"],
		["A new universe was born.", "BodyLabel"],
		["Snack Corp thanks you for your service. Your paycheck is in the old universe.", "Body2Label"],
		["", "SmallLabel"],
		["GAME DIRECTION  ·  DINO", "CapsLabel"],
		["BUILT WITH CLAUDE", "CapsLabel"],
		["ART & SOUND  ·  KENNEY · GAME-ICONS.NET · SYNTH-THETIC · CENTURION_OF_WAR", "CapsLabel"],
		["", "SmallLabel"],
		["Universe #%d is ready: \"Continue saved planet\" starts it with your upgrades." % (universe + 1), "Body2Label"],
	]:
		var l := UIKit.label(line[0], line[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var btn := UIKit.button("Back to the menu", "primary", 60)
	btn.custom_minimum_size = Vector2(380, 60)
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


# =============================================================================
# Black hole widget: violet ring gauge
# =============================================================================

class HoleWidget:
	extends PanelContainer
	var mass: float = 0.0
	var seconds_left: float = INF
	var accretion: float = 0.0
	var _ring: Control
	var _mass_l: Label
	var _mood_l: Label
	var _time_l: Label

	func _init() -> void:
		custom_minimum_size = Vector2(400, 0)
		var h := UIKit.hbox(16)
		add_child(h)
		_ring = Control.new()
		_ring.custom_minimum_size = Vector2(72, 72)
		_ring.draw.connect(_draw_ring)
		h.add_child(_ring)
		var v := UIKit.vbox(2)
		var top := UIKit.hbox(8)
		top.add_child(UIKit.icon(preload("res://assets/icons/vortex_lorc.svg"), 22, UIKit.VIOLET))
		top.add_child(UIKit.caps("Black hole"))
		v.add_child(top)
		_mass_l = UIKit.label("", "BigDataLabel")
		_mass_l.add_theme_color_override("font_color", UIKit.VIOLET)
		v.add_child(_mass_l)
		_mood_l = UIKit.label("", "SmallLabel")
		v.add_child(_mood_l)
		h.add_child(v)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(spacer)
		_time_l = UIKit.label("", "DataLabel")
		_time_l.add_theme_font_size_override("font_size", 16)
		_time_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(_time_l)

	func _process(_delta: float) -> void:
		if not visible:
			return
		_mass_l.text = "%.2f mass" % mass
		var mood := "Content"
		var col := UIKit.TEXT_2
		if seconds_left < 60.0:
			mood = "STARVING"
			col = UIKit.BAD
		elif seconds_left < 300.0:
			mood = "Hungry"
			col = UIKit.WARN
		_mood_l.text = "%s  ·  eating %.1f t/s" % [mood, accretion]
		_mood_l.add_theme_color_override("font_color", col)
		_time_l.text = "POPS IN\n" + _fmt(seconds_left)
		_time_l.add_theme_color_override("font_color", col if seconds_left < 300.0 else UIKit.TEXT_2)
		_time_l.modulate.a = (0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.012)) if seconds_left < 60.0 else 1.0
		_ring.queue_redraw()

	func _fmt(s: float) -> String:
		if s == INF or s > 5999.0:
			return "a long time"
		return "%d:%02d" % [int(s) / 60, int(s) % 60]

	func _draw_ring() -> void:
		var c := _ring.size * 0.5
		var r := minf(c.x, c.y) - 6.0
		_ring.draw_arc(c, r, 0.0, TAU, 64, Color("#0B0914", 0.8), 8.0, true)
		var f := clampf(seconds_left / 600.0, 0.0, 1.0)
		var col := UIKit.VIOLET
		if seconds_left < 60.0:
			col = UIKit.BAD
		elif seconds_left < 300.0:
			col = UIKit.WARN
		_ring.draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * f, 64, col, 8.0, true)
		_ring.draw_circle(c, r * 0.42, Color(0, 0, 0, 1))
		_ring.draw_arc(c, r * 0.42 + 2.0, 0.0, TAU, 48, Color(col, 0.7), 2.0, true)
