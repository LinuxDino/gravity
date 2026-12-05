class_name SkillTreePanel
extends PanelContainer
## The team skill tree (Upgrades.SKILLS): four branches side by side, cards
## linked by prerequisite lines. Buying is a host RPC (World.request_upgrade).
## Card states: locked (needs another skill), available, can't afford, maxed.

signal back

const ICONS := {
	"mining": preload("res://assets/icons/mining_lorc.svg"),
	"prospector": preload("res://assets/icons/emerald_lorc.svg"),
	"big_bore": preload("res://assets/icons/drill_delapouite.svg"),
	"turbo_miner": preload("res://assets/icons/auto-repair_lorc.svg"),
	"jetpack": preload("res://assets/icons/jetpack_lorc.svg"),
	"moon_boots": preload("res://assets/icons/astronaut-helmet_delapouite.svg"),
	"ship_thrust": preload("res://assets/icons/rocket_lorc.svg"),
	"tractor": preload("res://assets/icons/robot-grab_delapouite.svg"),
	"fast_belts": preload("res://assets/icons/gears_lorc.svg"),
	"overclock": preload("res://assets/icons/lightning-arc_lorc.svg"),
	"mega_magnet": preload("res://assets/icons/magnet_lorc.svg"),
	"lab_rat": preload("res://assets/icons/crystal-growth_lorc.svg"),
	"hole_whisperer": preload("res://assets/icons/vortex_lorc.svg"),
	"snack_science": preload("res://assets/icons/portal_lorc.svg"),
}
const BRANCH_COLORS: Array[Color] = [Color("#FF7A1A"), Color("#4CD3FF"), Color("#FFD15C"), Color("#C9A7FF")]
const CARD := Vector2(256, 166)
const ROW_GAP := 14

var _cards: Dictionary = {}  ## key -> {card, button, pips, cost, state}
var _lines: Control
var _research: Label
var _first: Button


func _ready() -> void:
	theme_type_variation = "MenuPanel"
	var v := UIKit.vbox(14)
	add_child(v)
	var head := UIKit.hbox(16)
	var tv := UIKit.vbox(2)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UIKit.label("Skill tree", "H1Label"))
	tv.add_child(UIKit.label("Team-wide. Research Data comes from milestones and gold at the Workbench.", "Body2Label"))
	head.add_child(tv)
	var pill := UIKit.panel("PillPanel")
	var ph := UIKit.hbox(8)
	ph.add_child(UIKit.icon(WorldHud.RES_ICONS["research"], 28, WorldHud.RES_COLORS["research"]))
	_research = UIKit.label("0", "BigDataLabel")
	ph.add_child(_research)
	ph.add_child(UIKit.caps("research"))
	pill.add_child(ph)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(pill)
	v.add_child(head)
	# Tree area: branch columns with absolutely placed cards + a line layer behind.
	var area := Control.new()
	var rows := 4
	area.custom_minimum_size = Vector2(4 * CARD.x + 3 * 26, 40 + rows * CARD.y + (rows - 1) * ROW_GAP)
	v.add_child(area)
	_lines = Control.new()
	_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)
	area.add_child(_lines)
	for b in Upgrades.BRANCHES.size():
		var title := UIKit.caps(Upgrades.BRANCHES[b])
		title.add_theme_color_override("font_color", BRANCH_COLORS[b])
		title.position = Vector2(b * (CARD.x + 26) + 6, 0)
		area.add_child(title)
	for key: String in Upgrades.SKILLS:
		var info: Dictionary = Upgrades.SKILLS[key]
		var card := _card(key, info)
		card.position = Vector2(int(info["col"]) * (CARD.x + 26), 34 + int(info["row"]) * (CARD.y + ROW_GAP))
		area.add_child(card)
	var foot := UIKit.hbox(12)
	foot.alignment = BoxContainer.ALIGNMENT_END
	var close := UIKit.button("Back", "ghost", 48)
	close.custom_minimum_size.x = 160
	close.pressed.connect(func() -> void: back.emit())
	foot.add_child(close)
	v.add_child(foot)


func _card(key: String, info: Dictionary) -> Control:
	var card := UIKit.panel("CardPanel")
	card.custom_minimum_size = CARD
	card.size = CARD
	card.clip_contents = true
	var v := UIKit.vbox(4)
	card.add_child(v)
	var top := UIKit.hbox(10)
	var col: Color = BRANCH_COLORS[int(info["col"])]
	top.add_child(UIKit.icon(ICONS.get(key, null), 34, col))
	var tv := UIKit.vbox(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_l := UIKit.label(String(info["name"]), "H2Label")
	name_l.add_theme_font_size_override("font_size", 21)
	tv.add_child(name_l)
	var pips := UIKit.label("", "DataLabel")
	pips.add_theme_color_override("font_color", col)
	tv.add_child(pips)
	top.add_child(tv)
	v.add_child(top)
	var desc := UIKit.label(String(info["desc"]), "SmallLabel")
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(CARD.x - 28, 0)
	desc.max_lines_visible = 2
	v.add_child(desc)
	var cost := UIKit.label("", "SmallLabel")
	cost.visible = false  # folded into the button label (keeps cards short)
	v.add_child(cost)
	var b := UIKit.button("Unlock", "secondary", 32)
	b.add_theme_font_size_override("font_size", 13)
	b.clip_text = true
	b.pressed.connect(func() -> void:
		var w := get_tree().get_first_node_in_group("world") as World
		if w:
			w.request_upgrade.rpc_id(1, key)
			UIKit.springy(card))
	b.focus_entered.connect(func() -> void: card.theme_type_variation = "CardSelected")
	b.focus_exited.connect(func() -> void: card.theme_type_variation = "CardPanel")
	b.mouse_entered.connect(b.grab_focus)
	v.add_child(b)
	if _first == null:
		_first = b
	_cards[key] = {"card": card, "button": b, "pips": pips, "cost": cost}
	return card


func refresh(w: World) -> void:
	_research.text = str(w.inventory.research)
	for key: String in _cards:
		var c: Dictionary = _cards[key]
		var lvl := w.upgrades.level(key)
		var mx := w.upgrades.max_level(key)
		(c["pips"] as Label).text = ("●".repeat(lvl) + "○".repeat(mx - lvl)) if mx > 1 else ("OWNED" if lvl > 0 else "")
		var blocker := w.upgrades.blocker(key)
		var b := c["button"] as Button
		var card := c["card"] as Control
		var cost_l := c["cost"] as Label
		if blocker == "Maxed":
			b.text = "Maxed" if mx > 1 else "Unlocked"
			b.disabled = true
			cost_l.text = ""
			card.modulate = Color(1, 1, 1, 1)
			continue
		var cost := w.upgrades.cost(key)
		var parts: Array[String] = []
		var afford := true
		for r: String in cost:
			parts.append("%d %s" % [int(cost[r]), r])
			if w.inventory.amount(r) < int(cost[r]):
				afford = false
		var price := "  ·  ".join(parts)
		if blocker != "":
			b.text = blocker
			b.disabled = true
			card.modulate = Color(1, 1, 1, 0.5)
		else:
			b.text = price
			b.disabled = not afford
			card.modulate = Color(1, 1, 1, 1)
	_lines.queue_redraw()


func _draw_lines() -> void:
	var w := get_tree().get_first_node_in_group("world") as World if is_inside_tree() else null
	for key: String in Upgrades.SKILLS:
		var req: Dictionary = Upgrades.SKILLS[key]["req"]
		for k: String in req:
			if not _cards.has(k) or not _cards.has(key):
				continue
			var a := _cards[k]["card"] as Control
			var b := _cards[key]["card"] as Control
			var p0 := a.position + Vector2(CARD.x * 0.5, CARD.y)
			var p1 := b.position + Vector2(CARD.x * 0.5, 0)
			var met := w != null and w.upgrades.level(k) >= int(req[k])
			var col: Color = BRANCH_COLORS[int(Upgrades.SKILLS[key]["col"])] if met else UIKit.TEXT_3
			if p0.x == p1.x:
				_lines.draw_line(p0, p1, col, 4.0, true)
			else:
				var mid_y := (p0.y + p1.y) * 0.5
				_lines.draw_polyline(PackedVector2Array([p0, Vector2(p0.x, mid_y), Vector2(p1.x, mid_y), p1]), col, 4.0, true)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		back.emit()
		get_viewport().set_input_as_handled()


func focus_first() -> void:
	if _first:
		_first.grab_focus()
