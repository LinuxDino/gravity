class_name Customizer
extends PanelContainer
## Astronaut customizer: live preview + left/right pickers. Saves to Profile.

signal closed

const PLAYER_SCENE := preload("res://scenes/player.tscn")

var _preview: Player
var _pivot: Node3D
var _labels: Dictionary = {}


func _ready() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	add_child(h)

	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(300, 380)
	svc.stretch = true
	h.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	svc.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = preload("res://scenes/space_environment.tres")
	vp.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.7, 0.6, 0)
	light.light_energy = 1.5
	vp.add_child(light)
	_pivot = Node3D.new()
	vp.add_child(_pivot)
	_preview = PLAYER_SCENE.instantiate() as Player
	_preview.peer_id = 999 # not us: no camera, no input
	_preview.display_name = Net.local_name()
	_preview.cosmetics = Profile.encode()
	_pivot.add_child(_preview)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.45, 5.4)
	cam.rotation.x = -0.05
	cam.fov = 45.0
	vp.add_child(cam)
	cam.make_current()

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(380, 0)
	h.add_child(v)
	var title := Label.new()
	title.theme_type_variation = "HeaderLabel"
	title.text = "Customize your astronaut"
	v.add_child(title)
	_row(v, "color", "Suit", Profile.SUIT_COLORS.size() + 1)
	_row(v, "visor", "Visor", Profile.VISOR_COLORS.size())
	_row(v, "helmet", "Helmet", Profile.HELMETS.size())
	_row(v, "hat", "Hat", Profile.HATS.size())
	var emotes := HBoxContainer.new()
	emotes.add_theme_constant_override("separation", 10)
	v.add_child(emotes)
	for e: Array in [["Wave", 1], ["Dance", 2]]:
		var b := Button.new()
		b.text = e[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 48)
		var which: int = e[1]
		b.pressed.connect(func() -> void:
			_preview.emote = which
			_preview.set("_emote_t", 0.0)
			get_tree().create_timer(2.2).timeout.connect(func() -> void:
				if is_instance_valid(_preview):
					_preview.emote = 0))
		emotes.add_child(b)
	var done := Button.new()
	done.text = "Done"
	done.custom_minimum_size = Vector2(0, 52)
	done.pressed.connect(func() -> void: closed.emit())
	v.add_child(done)
	_refresh()


func _row(parent: Control, key: String, title: String, count: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var name_l := Label.new()
	name_l.text = title
	name_l.custom_minimum_size = Vector2(80, 0)
	row.add_child(name_l)
	var prev := Button.new()
	prev.text = "<"
	prev.custom_minimum_size = Vector2(56, 48)
	row.add_child(prev)
	var val := Label.new()
	val.custom_minimum_size = Vector2(160, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(val)
	var next := Button.new()
	next.text = ">"
	next.custom_minimum_size = Vector2(56, 48)
	row.add_child(next)
	_labels[key] = val
	var step := func(d: int) -> void:
		var cur := int(Profile.cosmetics[key])
		if key == "color":
			cur = posmod(cur + 1 + d, count) - 1 # -1 = team color
		else:
			cur = posmod(cur + d, count)
		Profile.set_value(key, cur)
		_refresh()
	prev.pressed.connect(step.bind(-1))
	next.pressed.connect(step.bind(1))


func _refresh() -> void:
	# Locked hats can be previewed but you don't wear them in game.
	_preview.cosmetics = Profile.encode()
	var c := int(Profile.cosmetics["color"])
	(_labels["color"] as Label).text = "Team color" if c < 0 else "Color %d" % (c + 1)
	(_labels["visor"] as Label).text = "Tint %d" % (int(Profile.cosmetics["visor"]) + 1)
	(_labels["helmet"] as Label).text = Profile.HELMETS[int(Profile.cosmetics["helmet"])]
	var hat := int(Profile.cosmetics["hat"])
	if Profile.hat_unlocked(hat):
		(_labels["hat"] as Label).text = Profile.HATS[hat]
	else:
		(_labels["hat"] as Label).text = "Locked: " + String(Profile.HAT_UNLOCKS[hat])


func _process(delta: float) -> void:
	if _pivot:
		_pivot.rotate_y(delta * 0.6)


func focus_first() -> void:
	var b := find_children("*", "Button", true, false)
	if b.size() > 0:
		(b[0] as Button).grab_focus()
