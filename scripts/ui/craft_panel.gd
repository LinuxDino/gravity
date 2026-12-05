class_name CraftPanel
extends PanelContainer
## Workbench recipes (Balance.CRAFT). Cards with what you get, what it costs
## (missing inputs in red) and a Craft button. Crafting is a host RPC.

signal closed

var _world: World
var _cards: Dictionary = {}  ## recipe -> {button, chips: {type: Label}, lock: Label}
var _first: Button


static func create(w: World) -> CraftPanel:
	var p := CraftPanel.new()
	p._world = w
	return p


func _ready() -> void:
	theme_type_variation = "MenuPanel"
	custom_minimum_size = Vector2(1040, 0)
	var v := UIKit.vbox(16)
	add_child(v)
	var head := UIKit.hbox(14)
	head.add_child(UIKit.icon(preload("res://assets/icons/hammer-nails_lorc.svg"), 44, UIKit.ORANGE))
	var tv := UIKit.vbox(2)
	tv.add_child(UIKit.label("Workbench", "H1Label"))
	tv.add_child(UIKit.label("Hand-crafted, Snack Corp-approved. Everything goes into the team pile.", "Body2Label"))
	head.add_child(tv)
	v.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	v.add_child(grid)
	for key: String in Balance.CRAFT:
		grid.add_child(_card(key))
	var foot := UIKit.hbox(12)
	foot.alignment = BoxContainer.ALIGNMENT_END
	var close := UIKit.button("Close", "ghost", 48)
	close.custom_minimum_size.x = 160
	close.pressed.connect(func() -> void: closed.emit())
	foot.add_child(close)
	v.add_child(foot)
	_world.inventory.changed.connect(_refresh)
	_refresh()


var _t: float = 0.0


func _process(delta: float) -> void:
	# Skills can unlock while the panel is open (a teammate buys one).
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_refresh()


func _card(key: String) -> Control:
	var r: Dictionary = Balance.CRAFT[key]
	var card := UIKit.panel("CardPanel")
	card.custom_minimum_size = Vector2(320, 0)
	var v := UIKit.vbox(8)
	card.add_child(v)
	var out_type: String = (r["out"] as Dictionary).keys()[0]
	var top := UIKit.hbox(10)
	top.add_child(UIKit.icon(WorldHud.RES_ICONS.get(out_type, null), 36, WorldHud.RES_COLORS.get(out_type, UIKit.TEXT_1)))
	var tv := UIKit.vbox(0)
	tv.add_child(UIKit.label(String(r["name"]), "H2Label"))
	tv.add_child(UIKit.caps("makes %d %s" % [int(r["out"][out_type]), out_type]))
	top.add_child(tv)
	v.add_child(top)
	var desc := UIKit.label(String(r["desc"]), "SmallLabel")
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(290, 0)
	v.add_child(desc)
	var chips_row := UIKit.hbox(8)
	var chips := {}
	for t: String in r["in"]:
		var chip := UIKit.panel("ChipPanel")
		var h := UIKit.hbox(4)
		h.add_child(UIKit.icon(WorldHud.RES_ICONS.get(t, null), 20, WorldHud.RES_COLORS.get(t, UIKit.TEXT_1)))
		var l := UIKit.label("%d" % int(r["in"][t]), "SmallLabel")
		h.add_child(l)
		chip.add_child(h)
		chips_row.add_child(chip)
		chips[t] = l
	v.add_child(chips_row)
	var lock := UIKit.label("", "SmallLabel")
	lock.add_theme_color_override("font_color", UIKit.WARN)
	v.add_child(lock)
	var b := UIKit.button("Craft", "primary", 48)
	b.pressed.connect(func() -> void:
		_world.request_craft.rpc_id(1, key)
		UIKit.springy(b))
	v.add_child(b)
	if _first == null:
		_first = b
	_cards[key] = {"button": b, "chips": chips, "lock": lock}
	return card


func _refresh() -> void:
	if not is_inside_tree():
		return
	var inv := _world.inventory
	for key: String in _cards:
		var r: Dictionary = Balance.CRAFT[key]
		var c: Dictionary = _cards[key]
		for t: String in c["chips"]:
			var have := inv.amount(t)
			var need := int(r["in"][t])
			var l := c["chips"][t] as Label
			l.text = "%d/%d" % [mini(have, 999), need]
			l.add_theme_color_override("font_color", UIKit.TEXT_1 if have >= need else UIKit.BAD)
		var unlock := String(r["unlock"])
		var locked := not _world.has_skill(unlock)
		(c["lock"] as Label).text = ("Needs skill: %s" % Upgrades.SKILLS[unlock]["name"]) if locked else ""
		(c["lock"] as Label).visible = locked
		var b := c["button"] as Button
		b.disabled = locked or not inv.can_afford(r["in"])
		b.text = "Locked" if locked else ("Craft" if not b.disabled else "Missing stuff")


func focus_first() -> void:
	if _first:
		_first.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		closed.emit()
		get_viewport().set_input_as_handled()
