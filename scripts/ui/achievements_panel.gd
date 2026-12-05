class_name AchievementsPanel
extends PanelContainer
## Pause menu → Achievements: every badge, unlocked ones in colour.

signal back

var _first: Button


func _ready() -> void:
	theme_type_variation = "MenuPanel"
	var v := UIKit.vbox(14)
	add_child(v)
	var all := Achievements.list()
	var got := 0
	for a: Array in all:
		if String(a[0]) in Profile.achievements:
			got += 1
	var head := UIKit.hbox(16)
	var tv := UIKit.vbox(2)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UIKit.label("Achievements", "H1Label"))
	tv.add_child(UIKit.label("Yours to keep, across every universe.", "Body2Label"))
	head.add_child(tv)
	var pill := UIKit.panel("PillPanel")
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var count := UIKit.label("%d / %d" % [got, all.size()], "BigDataLabel")
	pill.add_child(count)
	head.add_child(pill)
	v.add_child(head)
	var bar := ProgressBar.new()
	bar.theme_type_variation = "BarWarn"
	bar.max_value = all.size()
	bar.value = got
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	v.add_child(bar)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for a: Array in all:
		var have := String(a[0]) in Profile.achievements
		var card := UIKit.panel("CardSelected" if have else "CardPanel")
		card.custom_minimum_size = Vector2(330, 0)
		var h := UIKit.hbox(12)
		card.add_child(h)
		h.add_child(UIKit.icon(Achievements.icon_of(a), 40, UIKit.ORANGE if have else UIKit.TEXT_3))
		var col := UIKit.vbox(0)
		var n := UIKit.label(String(a[1]), "H2Label")
		n.add_theme_font_size_override("font_size", 20)
		col.add_child(n)
		var d := UIKit.label(String(a[2]), "SmallLabel")
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(250, 0)
		col.add_child(d)
		h.add_child(col)
		card.modulate = Color(1, 1, 1, 1.0 if have else 0.55)
		grid.add_child(card)
	var foot := UIKit.hbox(12)
	foot.alignment = BoxContainer.ALIGNMENT_END
	_first = UIKit.button("Back", "ghost", 48)
	_first.custom_minimum_size.x = 160
	_first.pressed.connect(func() -> void: back.emit())
	foot.add_child(_first)
	v.add_child(foot)


func focus_first() -> void:
	_first.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		back.emit()
		get_viewport().set_input_as_handled()
