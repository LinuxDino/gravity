class_name Customizer
extends PanelContainer
## Astronaut customizer: turntable preview on a lit disc + stepper rows.

signal closed

const PLAYER_SCENE := preload("res://scenes/player.tscn")

var _preview: Player
var _pivot: Node3D
var _values: Dictionary = {}
var _first: Control


func _ready() -> void:
	theme_type_variation = "MenuPanel"
	var h := UIKit.hbox(28)
	add_child(h)

	var stage := UIKit.panel("SunkenPanel")
	stage.custom_minimum_size = Vector2(360, 480)
	h.add_child(stage)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	stage.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var env := WorldEnvironment.new()
	var e := (preload("res://scenes/space_environment.tres") as Environment).duplicate() as Environment
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_energy = 0.6
	env.environment = e
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.6, 0.7, 0)
	key.light_energy = 1.4
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(-0.3, PI + 0.6, 0)
	rim.light_color = Color("#4CD3FF")
	rim.light_energy = 1.2
	vp.add_child(rim)
	# Lit disc to stand on.
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.3
	cm.bottom_radius = 1.4
	cm.height = 0.12
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color("#1E1A2E")
	dm.emission_enabled = true
	dm.emission = Color("#FF7A1A")
	dm.emission_energy_multiplier = 0.15
	cm.material = dm
	disc.mesh = cm
	disc.position.y = -0.06
	vp.add_child(disc)
	_pivot = Node3D.new()
	vp.add_child(_pivot)
	_preview = PLAYER_SCENE.instantiate() as Player
	_preview.peer_id = 999 # not us: no camera, no input
	_preview.display_name = Net.local_name()
	_preview.cosmetics = Profile.encode()
	_pivot.add_child(_preview)
	# The turntable shows the outfit; the name tag would sit on the hat.
	_preview.name_label.visible = false
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.55, 5.2)
	cam.rotation.x = -0.06
	cam.fov = 42.0
	vp.add_child(cam)
	cam.make_current()

	var v := UIKit.vbox(12)
	v.custom_minimum_size = Vector2(500, 0)
	h.add_child(v)
	v.add_child(UIKit.label("Customize", "H1Label"))
	v.add_child(UIKit.label("Snack Corp-approved fashion.", "Body2Label"))
	_first = _row(v, "color", "Suit", Profile.SUIT_COLORS.size() + 1)
	_row(v, "visor", "Visor", Profile.VISOR_COLORS.size())
	_row(v, "helmet", "Helmet", Profile.HELMETS.size())
	_row(v, "hat", "Hat", Profile.HATS.size())
	var emotes := UIKit.hbox(10)
	v.add_child(emotes)
	for e2: Array in [["Wave", 1], ["Dance", 2]]:
		var b := UIKit.button(e2[0], "secondary", 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var which: int = e2[1]
		b.pressed.connect(func() -> void:
			_preview.emote = which
			_preview.set("_emote_t", 0.0)
			get_tree().create_timer(2.2).timeout.connect(func() -> void:
				if is_instance_valid(_preview):
					_preview.emote = 0))
		emotes.add_child(b)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	var done := UIKit.button("Done", "primary", 60)
	done.pressed.connect(func() -> void: closed.emit())
	v.add_child(done)
	_refresh()


func _row(parent: Control, key: String, title: String, count: int) -> Control:
	var st := UIKit.stepper(title, func(d: int) -> void:
		var cur := int(Profile.cosmetics[key])
		if key == "color":
			cur = posmod(cur + 1 + d, count) - 1 # -1 = team color
		else:
			cur = posmod(cur + d, count)
		Profile.set_value(key, cur)
		_refresh())
	parent.add_child(st["row"])
	_values[key] = st["value"]
	return st["row"]


func _refresh() -> void:
	_preview.cosmetics = Profile.encode()
	var c := int(Profile.cosmetics["color"])
	(_values["color"] as Label).text = "Team color" if c < 0 else "Color %d" % (c + 1)
	if c >= 0:
		(_values["color"] as Label).add_theme_color_override("font_color", Profile.SUIT_COLORS[c])
	else:
		(_values["color"] as Label).remove_theme_color_override("font_color")
	(_values["visor"] as Label).text = "Tint %d" % (int(Profile.cosmetics["visor"]) + 1)
	(_values["visor"] as Label).add_theme_color_override("font_color", Profile.VISOR_COLORS[int(Profile.cosmetics["visor"])])
	(_values["helmet"] as Label).text = Profile.HELMETS[int(Profile.cosmetics["helmet"])]
	var hat := int(Profile.cosmetics["hat"])
	var hl := _values["hat"] as Label
	if Profile.hat_unlocked(hat):
		hl.text = Profile.HATS[hat]
		hl.remove_theme_color_override("font_color")
	else:
		hl.text = "Locked"
		hl.add_theme_color_override("font_color", UIKit.TEXT_3)
		hl.tooltip_text = String(Profile.HAT_UNLOCKS[hat])


func _process(delta: float) -> void:
	if _pivot:
		_pivot.rotate_y(delta * 0.6)


func focus_first() -> void:
	if _first:
		_first.grab_focus()
