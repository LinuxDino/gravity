class_name ShipModel
extends RefCounted
## JUNK-01, "a flying lunchbox with a bubble nose" (docs/DESIGN_BRIEF.md §7).
## A smooth lofted superellipse hull, bubble canopy, two engine pods on stub
## wings, dorsal fin, squat legs and a belly tractor dish.
## Ship-local axes: -Z nose, +Y up. ~10.5 m long.
## `junk` (0..1) adds the scrappy level-0 look: mismatched primer pod, patches,
## a bent antenna; upgrades clean it up.

const CREAM := Color("#EDE6D6")
const ORANGE := Color("#FF7A1A")
const GRAPHITE := Color("#2E2B38")
const PRIMER := Color("#9FB8D6")
const CYAN := Color("#4CD3FF")

## Hull rings: z, width, height, center y, roundness n (brief §7 table)
const HULL := [
	[-5.00, 0.70, 0.55, -0.40, 2.0],
	[-4.40, 2.00, 1.60, -0.45, 2.2],
	[-3.40, 3.00, 1.90, -0.58, 2.4],   # hood: top at the cockpit sill (y ~0.37)
	[-2.20, 3.45, 2.30, -0.52, 2.6],
	[-1.30, 3.62, 3.30, -0.05, 2.7],
	[-0.50, 3.70, 3.40, 0.00, 2.8],
	[1.00, 3.60, 3.20, 0.00, 2.8],
	[2.40, 3.20, 2.70, 0.10, 2.6],
	[3.60, 2.60, 2.10, 0.15, 2.4],
	[4.50, 1.90, 1.50, 0.15, 2.2],
]
const SEG := 28


## Builds parts in assembly order; `fraction` < 1 shows a partial build.
static func build(parent: Node3D, fraction: float = 1.0, mats: Dictionary = {}, junk: float = 1.0) -> Array[Node3D]:
	var m := mats if not mats.is_empty() else default_materials()
	var ghost := not mats.is_empty()
	var parts: Array[Node3D] = []
	var steps: Array[Callable] = [
		func() -> void: _legs(parent, m, parts),
		func() -> void: _hull(parent, m, parts, junk, ghost),
		func() -> void: _belly(parent, m, parts),
		func() -> void: _nacelles(parent, m, parts, junk, ghost),
		func() -> void: _wings(parent, m, parts),
		func() -> void: _fin(parent, m, parts),
		func() -> void: _canopy(parent, m, parts),
		func() -> void: _cockpit(parent, m, parts),
		func() -> void: _details(parent, m, parts, junk, ghost),
	]
	var n := int(ceil(clampf(fraction, 0.0, 1.0) * steps.size()))
	for i in n:
		steps[i].call()
	return parts


# --- Geometry helpers ---------------------------------------------------------------

## Superellipse ring point (angle a, 0 = right).
static func _ring_point(a: float, w: float, h: float, cy: float, n: float) -> Vector2:
	var c := cos(a)
	var s := sin(a)
	var x := pow(absf(c), 2.0 / n) * signf(c) * w * 0.5
	var y := pow(absf(s), 2.0 / n) * signf(s) * h * 0.5 + cy
	return Vector2(x, y)


## Lofts rings [z, w, h, cy, n] (+ optional x offset) into one smooth mesh with
## end caps. `color_fn(z, y) -> Color` paints vertex colors.
static func loft(rings: Array, color_fn: Callable, x_off: float = 0.0, nose_push: float = 0.25) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var pts: Array = []
	for r: Array in rings:
		var ring := PackedVector3Array()
		for i in SEG:
			var a := float(i) / SEG * TAU
			var p := _ring_point(a, r[1], r[2], r[3], r[4])
			ring.append(Vector3(p.x + x_off, p.y, r[0]))
		pts.append(ring)
	for ri in pts.size() - 1:
		var a: PackedVector3Array = pts[ri]
		var b: PackedVector3Array = pts[ri + 1]
		var ra: Array = rings[ri]
		var rb: Array = rings[ri + 1]
		var axis := Vector3(x_off, (float(ra[3]) + float(rb[3])) * 0.5, (float(ra[0]) + float(rb[0])) * 0.5)
		for i in SEG:
			var j := (i + 1) % SEG
			_tri(st, a[i], b[i], b[j], color_fn, ((a[i] + b[j]) * 0.5 - axis) * Vector3(1, 1, 0))
			_tri(st, a[i], b[j], a[j], color_fn, ((a[i] + b[j]) * 0.5 - axis) * Vector3(1, 1, 0))
	# Caps (nose pushed forward for a rounded tip, tail flat).
	var first: PackedVector3Array = pts[0]
	var last: PackedVector3Array = pts[pts.size() - 1]
	var r0: Array = rings[0]
	var r1: Array = rings[rings.size() - 1]
	var nose := Vector3(x_off, r0[3], r0[0] - nose_push)
	var tail := Vector3(x_off, r1[3], r1[0])
	for i in SEG:
		var j := (i + 1) % SEG
		_tri(st, nose, first[i], first[j], color_fn, Vector3(0, 0, -1))
		_tri(st, tail, last[j], last[i], color_fn, Vector3(0, 0, 1))
	st.generate_normals()
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color_fn: Callable, outward: Vector3) -> void:
	# Godot front faces are clockwise: the face cross product must point inward.
	if (b - a).cross(c - a).dot(outward) > 0.0:
		var t := b
		b = c
		c = t
	for p: Vector3 in [a, b, c]:
		st.set_color(color_fn.call(p.z, p.y, p.x))
		st.add_vertex(p)


static func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	if name != "":
		mi.name = name
	parent.add_child(mi)
	return mi


static func _cyl(top: float, bottom: float, h: float, seg: int = 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	return c


static func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 32
	s.rings = 16
	return s


static func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 32
	t.ring_segments = 12
	return t


static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


# --- Parts -----------------------------------------------------------------------------

static func _hull(parent: Node3D, m: Dictionary, parts: Array[Node3D], junk: float, ghost: bool) -> void:
	var paint := func(z: float, y: float, _x: float) -> Color:
		if ghost:
			return Color.WHITE
		if z < -4.0:
			return ORANGE                       # orange snout "cap"
		if y < -0.78 and y > -1.05:
			return GRAPHITE                     # waterline band
		if absf(z + 1.2) < 0.04 or absf(z - 1.7) < 0.04 or absf(z - 3.2) < 0.04:
			return CREAM.darkened(0.35)         # panel lines
		return CREAM
	var mesh := loft(HULL, paint)
	parts.append(_mi(parent, mesh, m["painted"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Hull"))


static func _canopy(parent: Node3D, m: Dictionary, parts: Array[Node3D]) -> void:
	parts.append(_mi(parent, _sphere(1.0), m["glass"], Vector3(0, 0.45, -2.75), Vector3.ZERO, Vector3(1.2, 1.35, 1.55), "Canopy"))
	# Frame around the canopy base + a centre spine (the ship's "face").
	parts.append(_mi(parent, _torus(0.93, 1.05), m["trim"], Vector3(0, 0.4, -2.75), Vector3.ZERO, Vector3(1.24, 1.6, 1.56)))


static func _cockpit(parent: Node3D, m: Dictionary, parts: Array[Node3D]) -> void:
	var dash := _mi(parent, _box(Vector3(1.4, 0.28, 0.45)), m["trim"], Vector3(0, -0.05, -3.62), Vector3(0.52, 0, 0), Vector3.ONE, "Dash")
	parts.append(dash)
	for b: Array in [[-0.42, "orange_glow"], [-0.22, "glow"], [-0.02, "green_glow"]]:
		parts.append(_mi(parent, _sphere(0.035), m[b[1]], Vector3(b[0], 0.11, -3.58)))
	parts.append(_mi(parent, _cyl(0.07, 0.08, 0.05), m["red_glow"], Vector3(0.38, 0.12, -3.56), Vector3(0.52, 0, 0)))


static func _nacelles(parent: Node3D, m: Dictionary, parts: Array[Node3D], junk: float, ghost: bool) -> void:
	for side: float in [-1.0, 1.0]:
		var spare: bool = side < 0.0 and junk > 0.5 # level 0: the port pod is a primer-blue spare
		var length := 1.0 if junk > 0.4 else 1.08
		var rings := [
			[0.4, 0.9, 0.9, -0.35, 2.0],
			[1.0, 1.25, 1.25, -0.35, 2.0],
			[3.0 * length, 1.36, 1.36, -0.35, 2.0],
			[4.5 * length, 1.2, 1.2, -0.35, 2.0],
			[4.9 * length, 1.1, 1.1, -0.35, 2.0],
		]
		if spare:
			for r: Array in rings:
				r[1] *= 0.86
				r[2] *= 0.86
		var paint := func(z: float, _y: float, _x: float) -> Color:
			if ghost:
				return Color.WHITE
			if spare:
				return PRIMER
			if z < 1.3:
				return ORANGE
			return CREAM
		var pod := _mi(parent, loft(rings, paint, side * 2.85, 0.12), m["painted"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Pod")
		parts.append(pod)
		var zn: float = rings[4][0]
		parts.append(_mi(parent, _cyl(0.5, 0.62, 0.45), m["trim"], Vector3(side * 2.85, -0.35, zn + 0.2), Vector3(PI / 2, 0, 0)))
		parts.append(_mi(parent, _cyl(0.46, 0.46, 0.04), m["glow"], Vector3(side * 2.85, -0.35, zn + 0.43), Vector3(PI / 2, 0, 0)))
		parts.append(_mi(parent, _torus(0.36, 0.48), m["trim"], Vector3(side * 2.85, -0.35, 0.36), Vector3(PI / 2, 0, 0)))
	# Main thruster on the tail plate.
	parts.append(_mi(parent, _cyl(0.38, 0.48, 0.45), m["trim"], Vector3(0, 0.15, 4.75), Vector3(PI / 2, 0, 0)))
	parts.append(_mi(parent, _cyl(0.34, 0.34, 0.04), m["glow"], Vector3(0, 0.15, 4.98), Vector3(PI / 2, 0, 0)))


static func _wings(parent: Node3D, m: Dictionary, parts: Array[Node3D]) -> void:
	for side: float in [-1.0, 1.0]:
		var w := _mi(parent, _box(Vector3(2.6, 0.22, 2.0)), m["cream"], Vector3(side * 2.6, -0.5, 1.4), Vector3(0, 0, side * -0.1), Vector3.ONE, "Wing")
		parts.append(w)
		var tip := _mi(parent, _sphere(0.42), m["orange"], Vector3(side * 3.95, -0.62, 1.4), Vector3.ZERO, Vector3(0.6, 0.35, 2.1))
		parts.append(tip)
		var nav := _mi(parent, _sphere(0.1), m["red_glow"] if side < 0.0 else m["green_glow"], Vector3(side * 4.2, -0.6, 1.0))
		parts.append(nav)


static func _fin(parent: Node3D, m: Dictionary, parts: Array[Node3D]) -> void:
	var orange_paint := func(_z: float, _y: float, _x: float) -> Color: return ORANGE
	# Swept dorsal fin: thin rings, rising and shrinking toward the tail.
	var rings := [
		[2.1, 0.12, 0.3, 1.25, 2.0],
		[2.6, 0.2, 1.4, 1.55, 2.2],
		[3.3, 0.2, 1.6, 1.75, 2.2],
		[4.0, 0.16, 1.2, 1.85, 2.2],
		[4.45, 0.1, 0.55, 2.05, 2.0],
	]
	parts.append(_mi(parent, loft(rings, orange_paint, 0.0, 0.05), m["painted"], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Fin"))
	parts.append(_mi(parent, _sphere(0.09), m["white_glow"], Vector3(0, 2.48, 4.1)))


static func _legs(parent: Node3D, m: Dictionary, parts: Array[Node3D]) -> void:
	for p: Vector3 in [Vector3(-1.4, 0, -2.8), Vector3(1.4, 0, -2.8), Vector3(-2.85, 0, 3.2), Vector3(2.85, 0, 3.2)]:
		var top_y := -1.2 if absf(p.x) < 2.0 else -0.8
		var h := top_y + 2.85
		parts.append(_mi(parent, _cyl(0.1, 0.13, h), m["trim"], Vector3(p.x, top_y - h * 0.5, p.z), Vector3(0, 0, signf(p.x) * -0.12)))
		parts.append(_mi(parent, _cyl(0.42, 0.46, 0.14), m["trim"], Vector3(p.x - signf(p.x) * 0.15, -2.88, p.z)))


static func _belly(parent: Node3D, m: Dictionary, parts: Array[Node3D]) -> void:
	parts.append(_mi(parent, _cyl(0.8, 0.7, 0.18), m["trim"], Vector3(0, -1.66, 0.6)))
	parts.append(_mi(parent, _torus(0.5, 0.64), m["glow"], Vector3(0, -1.76, 0.6), Vector3.ZERO, Vector3.ONE, "Tractor"))


static func _details(parent: Node3D, m: Dictionary, parts: Array[Node3D], junk: float, ghost: bool) -> void:
	# Portholes (warm glow) for the passengers.
	for side: float in [-1.0, 1.0]:
		for z in [-0.4, 0.6]:
			parts.append(_mi(parent, _torus(0.18, 0.26), m["warm_glow"], Vector3(side * 1.83, 0.35, z), Vector3(0, 0, PI / 2)))
	if ghost:
		return
	for side: float in [-1.0, 1.0]:
		var sign_l := Label3D.new()
		sign_l.text = "SNACK CORP"
		sign_l.font = preload("res://assets/fonts/Fredoka-Variable.ttf")
		sign_l.font_size = 64
		sign_l.pixel_size = 0.006
		sign_l.outline_size = 0
		sign_l.modulate = ORANGE
		sign_l.position = Vector3(side * 1.86, -0.35, -0.2)
		sign_l.rotation = Vector3(0, side * PI / 2, 0)
		parent.add_child(sign_l)
		parts.append(sign_l)
	var fin_l := Label3D.new()
	fin_l.text = "J-01"
	fin_l.font = preload("res://assets/fonts/SpaceGrotesk-Variable.ttf")
	fin_l.font_size = 56
	fin_l.pixel_size = 0.006
	fin_l.modulate = GRAPHITE
	fin_l.position = Vector3(0.1, 1.55, 3.4)
	fin_l.rotation = Vector3(0, PI / 2, 0)
	parent.add_child(fin_l)
	parts.append(fin_l)
	if junk > 0.5:
		# Scrappy level 0: primer patches, duct tape X on the snout, bent antenna + dish.
		parts.append(_mi(parent, _box(Vector3(0.05, 0.7, 0.9)), m["primer"], Vector3(1.86, 0.5, 1.4), Vector3(0, 0, -0.08)))
		parts.append(_mi(parent, _box(Vector3(0.05, 0.5, 0.6)), m["green"], Vector3(-1.8, -0.4, 2.2), Vector3(0, 0, 0.1)))
		parts.append(_mi(parent, _box(Vector3(0.9, 0.04, 0.14)), m["tape"], Vector3(0, 0.2, -4.55), Vector3(0.4, 0.7, 0)))
		parts.append(_mi(parent, _box(Vector3(0.9, 0.04, 0.14)), m["tape"], Vector3(0, 0.2, -4.55), Vector3(0.4, -0.7, 0)))
		parts.append(_mi(parent, _cyl(0.03, 0.03, 1.4), m["trim"], Vector3(-0.6, 2.2, 1.0), Vector3(0.25, 0, 0.45)))
		parts.append(_mi(parent, _sphere(0.1), m["orange_glow"], Vector3(-0.92, 2.82, 1.17)))
		parts.append(_mi(parent, _cyl(0.55, 0.08, 0.2), m["cream"], Vector3(0.7, 1.75, 1.9), Vector3(0.6, 0, -0.4)))
	else:
		parts.append(_mi(parent, _box(Vector3(0.12, 0.7, 0.9)), m["trim"], Vector3(0, 1.75, 1.2), Vector3(-0.3, 0, 0)))


# --- Materials ---------------------------------------------------------------------------

static func default_materials() -> Dictionary:
	var painted := StandardMaterial3D.new()
	painted.vertex_color_use_as_albedo = true
	painted.roughness = 0.42
	painted.metallic = 0.05
	painted.rim_enabled = true
	painted.rim = 0.35
	painted.rim_tint = 0.6
	return {
		"painted": painted,
		"cream": _mat(CREAM, 0.05, 0.45),
		"orange": _mat(ORANGE, 0.05, 0.35),
		"trim": _mat(GRAPHITE, 0.6, 0.4),
		"primer": _mat(PRIMER, 0.0, 0.8),
		"green": _mat(Color("#7FC28A"), 0.0, 0.8),
		"tape": _mat(Color("#9C9C9C"), 0.0, 0.6),
		"glass": _glass(),
		"glow": _glow(CYAN, 4.0),
		"orange_glow": _glow(ORANGE, 3.0),
		"green_glow": _glow(Color("#5EE27A"), 3.0),
		"red_glow": _glow(Color("#FF4D4D"), 3.0),
		"white_glow": _glow(Color.WHITE, 4.0),
		"warm_glow": _glow(Color("#FFD7A0"), 2.0),
	}


static func ghost_materials(ok: bool) -> Dictionary:
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g.albedo_color = Color(0.4, 0.9, 1.0, 0.16) if ok else Color(1, 0.3, 0.3, 0.2)
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	var d := {}
	for k: String in default_materials():
		d[k] = g
	return d


static func _mat(c: Color, metallic: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.25
	return m


static func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.5, 0.85, 1.0, 0.22)
	m.metallic = 0.6
	m.roughness = 0.05
	m.rim_enabled = true
	m.rim = 0.8
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m
