class_name PropModels
extends RefCounted
## Hero props built like the ship (lofted shapes, Snack Corp palette):
## the Compressor Core housing + cage, and the contractor drop pod.

const CREAM := Color("#EDE6D6")
const ORANGE := Color("#FF7A1A")
const GRAPHITE := Color("#2E2B38")
const CYAN := Color("#4CD3FF")

## Loft along +Y: rings [height, radius] (round).
static func vloft(rings: Array, paint: Callable) -> ArrayMesh:
	var r3: Array = []
	for r: Array in rings:
		r3.append([r[0], r[1] * 2.0, r[1] * 2.0, 0.0, 2.0])
	return ShipModel.loft(r3, func(z: float, y: float, x: float) -> Color: return paint.call(z, x, y), 0.0, 0.0)


static func _place(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


## Lofted along Z, stood up along +Y.
static func _upright(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	return _place(parent, mesh, mat, pos, Vector3(-PI / 2, 0, 0))


static func build_compressor(parent: Node3D, ring: Node3D) -> void:
	var m := ShipModel.default_materials()
	# Ribbed housing: cream body, graphite ribs + hazard band.
	var housing := vloft([[0.0, 4.6], [0.25, 4.7], [0.7, 4.55], [1.1, 4.2], [1.3, 3.6], [1.36, 2.2]],
		func(z: float, _x: float, _y: float) -> Color:
			if z > 0.95 and z < 1.12:
				return ORANGE
			if fmod(z, 0.35) < 0.06:
				return GRAPHITE
			return CREAM)
	_upright(parent, housing, m["painted"], Vector3.ZERO)
	# Hazard chevrons around the rim.
	for i in 16:
		var a := i * TAU / 16.0
		var chev := _place(parent, ShipModel._box(Vector3(0.5, 0.06, 0.18)), m["trim"] if i % 2 == 0 else m["orange"],
			Vector3(cos(a) * 4.35, 1.17, sin(a) * 4.35), Vector3(0, -a + PI / 2, 0))
		chev.rotation.x = 0.35
	# Intake funnel on top.
	var funnel := vloft([[1.3, 2.4], [1.7, 2.1], [2.2, 1.6]],
		func(z: float, _x: float, _y: float) -> Color: return GRAPHITE if z < 1.5 else ORANGE)
	_upright(parent, funnel, m["painted"], Vector3.ZERO)
	# Glow ring where the core sits.
	_place(parent, ShipModel._torus(1.55, 1.7), m["glow"], Vector3(0, 2.25, 0))
	# The cage around the core: 6 curved ribs (on the rotating ring node).
	for i in 6:
		var a := i * TAU / 6.0
		var rib := Node3D.new()
		rib.rotation.y = a
		ring.add_child(rib)
		for k in 5:
			var t := float(k) / 4.0
			var y := lerpf(-1.4, 1.6, t)
			var rr := 2.1 + sin(t * PI) * 0.6
			_place(rib, ShipModel._sphere(0.14), m["trim"], Vector3(rr, y, 0))
		_place(rib, ShipModel._cyl(0.07, 0.07, 3.2), m["trim"], Vector3(2.45, 0.1, 0), Vector3(0, 0, 0.05))
	_place(ring, ShipModel._torus(2.0, 2.25), m["orange"], Vector3(0, 1.7, 0))
	_place(ring, ShipModel._torus(2.1, 2.3), m["trim"], Vector3(0, -1.45, 0))


static func build_drop_pod(parent: Node3D) -> void:
	var m := ShipModel.default_materials()
	var body := vloft([[0.25, 1.35], [0.7, 1.45], [1.6, 1.3], [2.5, 1.0], [3.1, 0.6], [3.35, 0.25]],
		func(z: float, _x: float, _y: float) -> Color:
			if z > 0.85 and z < 1.15:
				return ORANGE
			if z < 0.45:
				return GRAPHITE
			return CREAM)
	_upright(parent, body, m["painted"], Vector3.ZERO)
	# Heat shield + 3 fins + legs.
	_place(parent, ShipModel._cyl(1.38, 1.2, 0.3), m["trim"], Vector3(0, 0.15, 0))
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		var fin := _place(parent, ShipModel._sphere(1.0), m["orange"], Vector3(cos(a) * 1.35, 1.0, sin(a) * 1.35),
			Vector3(0, -a, 0), Vector3(0.08, 0.75, 0.42))
		fin.rotation.y = -a
		_place(parent, ShipModel._cyl(0.06, 0.08, 1.0), m["trim"], Vector3(cos(a) * 1.15, 0.0, sin(a) * 1.15), Vector3(cos(a + PI / 2) * 0.4, 0, sin(a + PI / 2) * 0.4))
		_place(parent, ShipModel._cyl(0.25, 0.3, 0.08), m["trim"], Vector3(cos(a) * 1.35, -0.45, sin(a) * 1.35))
	# Hatch (dark, orange frame) + a porthole + a tip beacon.
	_place(parent, ShipModel._box(Vector3(0.95, 1.25, 0.12)), m["trim"], Vector3(0, 1.7, 1.3), Vector3(-0.12, 0, 0))
	_place(parent, ShipModel._box(Vector3(1.05, 0.08, 0.14)), m["orange"], Vector3(0, 2.36, 1.22), Vector3(-0.12, 0, 0))
	_place(parent, ShipModel._torus(0.16, 0.24), m["warm_glow"], Vector3(0.95, 2.1, 0.75), Vector3(0, 0.9, PI / 2))
	_place(parent, ShipModel._sphere(0.12), m["orange_glow"], Vector3(0, 3.45, 0))
