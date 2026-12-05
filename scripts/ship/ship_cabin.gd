class_name ShipCabin
extends RefCounted
## The inside of JUNK-01: what you see from the seats. Built in real metres
## (not hull units) so chairs and the dash are human-sized; `s` is the hull scale.
## The shell is the hull loft again, slightly smaller and drawn from the inside
## (cull_front), so passengers sit in a real cabin instead of seeing through it.
## Layout: raised pilot deck under the bubble canopy, dashboard with three
## screens + stick + throttle; three passenger seats in the main cabin; a rear
## bulkhead with the airlock door.

const CREAM := Color("#EDE6D6")
const ORANGE := Color("#FF7A1A")
const GRAPHITE := Color("#2E2B38")
const CYAN := Color("#4CD3FF")
const DECK_Y := -0.65  ## pilot deck height (eyes at ~1.0, over the hood)
const FLOOR_Y := -1.7  ## main cabin floor

## Feet positions (ship-local metres). 0 = pilot.
const SEATS: Array[Vector3] = [Vector3(0, DECK_Y, -3.55), Vector3(-1.15, FLOOR_Y, -0.9), Vector3(1.15, FLOOR_Y, -0.9), Vector3(0, FLOOR_Y, 1.7)]


## Builds the cabin under `parent`. Returns the dash screens: {"left","mid","right"} Label3Ds.
static func build(parent: Node3D, s: float) -> Dictionary:
	var root := Node3D.new()
	root.name = "Cabin"
	parent.add_child(root)
	var m := ShipModel.default_materials()
	var inner := ShaderMaterial.new()
	inner.shader = preload("res://shaders/cabin_shell.gdshader")
	inner.set_shader_parameter("hull_scale", s)
	# Shell: hull rings at 94 %, cream walls, graphite lower band, orange waist stripe.
	var rings: Array = []
	for r: Array in ShipModel.HULL:
		rings.append([r[0] * s, r[1] * s * 0.94, r[2] * s * 0.94, r[3] * s, r[4]])
	var shell := ShipModel.loft(rings, func(_z: float, y: float, _x: float) -> Color:
		if y < -1.35:
			return GRAPHITE
		if y > -0.15 and y < 0.05:
			return ORANGE
		return CREAM.darkened(0.12))
	_mi(root, shell, inner, Vector3.ZERO)
	var dark := _mat(GRAPHITE, 0.3, 0.6)
	var cream := _mat(CREAM, 0.0, 0.5)
	var orange := _mat(ORANGE, 0.0, 0.45)
	# Floors: main cabin, step, pilot deck.
	_mi(root, _box(Vector3(3.3, 0.12, 6.6)), dark, Vector3(0, FLOOR_Y - 0.06, 0.6))
	_mi(root, _box(Vector3(2.4, 0.12, 2.8)), dark, Vector3(0, DECK_Y - 0.06, -4.2))
	_mi(root, _box(Vector3(2.4, DECK_Y - FLOOR_Y, 0.1)), orange, Vector3(0, (DECK_Y + FLOOR_Y) * 0.5, -2.8))
	for i in 3:  # grip strips on the floor
		_mi(root, _box(Vector3(2.6, 0.02, 0.08)), _mat(ORANGE, 0.6, 0.4), Vector3(0, FLOOR_Y + 0.01, -0.2 + i * 1.4))
	# Dashboard: sloped console under the sill, three screens, buttons.
	var dash := Node3D.new()
	dash.position = Vector3(0, 0.62, -4.75)
	dash.rotation.x = 0.6
	root.add_child(dash)
	_mi(dash, _box(Vector3(2.2, 0.08, 0.9)), dark, Vector3.ZERO)
	_mi(dash, _box(Vector3(2.3, 0.1, 0.06)), orange, Vector3(0, 0.02, 0.46))
	var screens := {}
	var spec := [["left", -0.68, Color("#FFB347")], ["mid", 0.0, CYAN], ["right", 0.68, Color("#7CF29A")]]
	for sp: Array in spec:
		var col: Color = sp[2]
		var bezel := _mi(dash, _box(Vector3(0.6, 0.03, 0.42)), _mat(GRAPHITE.darkened(0.4), 0.0, 0.3), Vector3(sp[1], 0.05, -0.05))
		_mi(bezel, _box(Vector3(0.54, 0.01, 0.36)), _glow(col.darkened(0.75), 0.6), Vector3(0, 0.02, 0))
		var l := Label3D.new()
		l.text = "--"
		l.font_size = 30
		l.pixel_size = 0.0021
		l.modulate = col
		l.outline_size = 0
		l.width = 240.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.double_sided = false
		l.position = Vector3(0, 0.04, 0)
		l.rotation.x = -PI / 2
		bezel.add_child(l)
		screens[sp[0]] = l
	for i in 6:  # button row
		var c: Color = [ORANGE, CYAN, Color("#7CF29A"), ORANGE, Color("#FF4D6D"), CYAN][i]
		_mi(dash, _cyl(0.035, 0.035, 0.03), _glow(c, 2.5), Vector3(-0.5 + i * 0.2, 0.05, 0.32))
	# Flight stick + throttle.
	_mi(root, _cyl(0.05, 0.07, 0.6), dark, Vector3(0, DECK_Y + 0.3, -4.35), Vector3(-0.25, 0, 0))
	_mi(root, _sphere(0.08), orange, Vector3(0, DECK_Y + 0.62, -4.43))
	_mi(root, _box(Vector3(0.12, 0.5, 0.3)), dark, Vector3(-0.62, DECK_Y + 0.25, -4.1))
	_mi(root, _box(Vector3(0.18, 0.08, 0.12)), orange, Vector3(-0.62, DECK_Y + 0.55, -4.2))
	# Seats: pilot (orange) + three passengers (cream).
	_chair(root, SEATS[0], orange, dark)
	for i in range(1, 4):
		_chair(root, SEATS[i], cream, dark)
	# Rear bulkhead with the airlock door + warning stripes.
	_mi(root, _box(Vector3(4.2, 3.4, 0.1)), dark, Vector3(0, -0.05, 4.4))
	_mi(root, _box(Vector3(1.1, 2.1, 0.05)), _mat(GRAPHITE.lightened(0.15), 0.4, 0.5), Vector3(0, FLOOR_Y + 1.05, 4.33))
	_mi(root, _box(Vector3(1.25, 0.12, 0.06)), orange, Vector3(0, FLOOR_Y + 2.15, 4.32))
	_mi(root, _cyl(0.05, 0.05, 0.03), _glow(Color("#7CF29A"), 3.0), Vector3(0.75, FLOOR_Y + 1.3, 4.32), Vector3(PI / 2, 0, 0))
	var plate := Label3D.new()
	plate.text = "AIRLOCK  ·  KEEP SNACKS INSIDE"
	plate.font_size = 26
	plate.pixel_size = 0.004
	plate.modulate = CREAM
	plate.position = Vector3(0, FLOOR_Y + 2.45, 4.32)
	plate.rotation.y = PI
	root.add_child(plate)
	# Portholes: real holes through cabin + hull (shaders), clear glass, cyan rims.
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.6, 0.85, 1.0, 0.12)
	glass.roughness = 0.05
	glass.metallic = 0.5
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side: float in [-1.0, 1.0]:
		for hz: float in [-0.4, 0.6]:
			var wpos := Vector3(side * 1.79, 0.2, hz) * s
			_mi(root, _cyl(0.19 * s, 0.19 * s, 0.02), glass, wpos, Vector3(0, 0, PI / 2))
			_mi(root, _torus(0.19 * s, 0.25 * s), _glow(CYAN, 1.2), wpos + Vector3(-side * 0.04, 0, 0), Vector3(0, 0, PI / 2))
		# Grab rail along the wall.
		_mi(root, _cyl(0.035, 0.035, 5.2), cream, Vector3(side * 2.15, -0.55, 0.4), Vector3(PI / 2, 0, 0))
	# Ceiling: a light strip + warm cabin light (no shadows: cheap).
	_mi(root, _box(Vector3(0.5, 0.05, 4.8)), _glow(Color(1.0, 0.92, 0.8), 1.4), Vector3(0, 2.05, 0.5))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.86, 0.7)
	light.light_energy = 1.6
	light.omni_range = 5.5
	light.position = Vector3(0, 1.3, 0.4)
	root.add_child(light)
	var cockpit_light := OmniLight3D.new()
	cockpit_light.light_color = CYAN
	cockpit_light.light_energy = 0.6
	cockpit_light.omni_range = 2.2
	cockpit_light.position = Vector3(0, 0.2, -4.6)
	root.add_child(cockpit_light)
	# Inner canopy struts (the frame you look through).
	for x: float in [-0.9, 0.9]:
		_mi(root, _box(Vector3(0.05, 0.05, 2.6)), dark, Vector3(x, 2.25, -4.0), Vector3(-0.3, 0, 0))
	# Console body under the dash (fills the gap down to the deck).
	_mi(root, _box(Vector3(2.0, 1.25, 0.5)), dark, Vector3(0, DECK_Y + 0.62, -5.05))
	return screens


static func _chair(root: Node3D, feet: Vector3, seat_mat: Material, frame: Material) -> void:
	var c := Node3D.new()
	c.position = feet
	root.add_child(c)
	_mi(c, _box(Vector3(0.7, 0.14, 0.65)), seat_mat, Vector3(0, 0.48, 0.15))
	_mi(c, _box(Vector3(0.7, 0.9, 0.14)), seat_mat, Vector3(0, 0.95, 0.5), Vector3(-0.12, 0, 0))
	_mi(c, _box(Vector3(0.42, 0.24, 0.12)), seat_mat, Vector3(0, 1.55, 0.58), Vector3(-0.12, 0, 0))
	_mi(c, _cyl(0.06, 0.08, 0.42), frame, Vector3(0, 0.21, 0.15))
	for x: float in [-0.38, 0.38]:
		_mi(c, _box(Vector3(0.08, 0.08, 0.55)), frame, Vector3(x, 0.72, 0.15))


# --- tiny mesh helpers ---------------------------------------------------------------

static func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _mat(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m


static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := _mat(c, 0.0, 0.3)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


static func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b


static func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 16
	return c


static func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


static func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	return t
