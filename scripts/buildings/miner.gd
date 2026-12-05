class_name AutoMiner
extends Building
## Drills a shaft straight down, sinking into it as it goes. Spits out rocks.
## Stops at the exotic core.

var _t: float = 0.0
var _spin: float = 0.0
var _drill: MeshInstance3D
var _beam: MeshInstance3D
var _tip: Marker3D


func host_tick(delta: float) -> void:
	var w := world()
	var planet := w.planet
	_t -= delta * w.power_factor()
	var up := surface_up()
	# Wander a little around the shaft so it's wide enough to sink into.
	_spin += 2.1
	var side := up.cross(Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD).normalized()
	var off := (side.rotated(up, _spin)) * 0.9
	var target := global_position - up * 0.9 + off
	working = planet.is_diggable(target)
	aim = target
	if working and _t <= 0.0:
		_t = Balance.MINER_INTERVAL / (w.upgrades.mult("turbo_miner", 1.6) * w.upgrades.mult("overclock", 1.4))
		planet.dig(target, Balance.MINER_RADIUS_DIG)


## Belts start beside the miner: rocks it spits out get sucked onto them.
var _home: Vector3 = Vector3.INF


func belt_port(ends: bool) -> Vector3:
	if ends:
		return Vector3.INF
	if _home == Vector3.INF:
		_home = global_position
	var up := surface_up()
	var side := up.cross(Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD).normalized()
	return _home + side * 2.2 + up * 0.4


func _build_visuals() -> void:
	const CREAM := PropModels.CREAM
	const ORANGE := PropModels.ORANGE
	const GRAPHITE := PropModels.GRAPHITE
	var dark := _mat("graphite", GRAPHITE, 0.0, 0.6)
	# Skirted base + cream drill housing with a hazard band.
	_upright(self, _vloft("miner_base", [[0.0, 1.35], [0.25, 1.4], [0.45, 1.2], [0.6, 0.95]],
		func(z: float, _x: float, _y: float) -> Color: return ORANGE if z > 0.2 and z < 0.32 else GRAPHITE), Vector3.ZERO)
	_upright(self, _vloft("miner_body", [[0.55, 0.85], [0.8, 0.95], [1.6, 0.9], [2.0, 0.75], [2.2, 0.45]],
		func(z: float, _x: float, _y: float) -> Color:
			if z > 1.15 and z < 1.4:
				return ORANGE
			if z > 1.95:
				return GRAPHITE
			return CREAM), Vector3.ZERO)
	# Four splayed stabiliser legs with feet.
	for i in 4:
		var ang := i * TAU / 4.0 + PI / 4.0
		var dir := Vector3(cos(ang), 0, sin(ang))
		_mesh(self, box(Vector3(0.22, 0.22, 1.3)), dark, dir * 1.25 + Vector3(0, 0.45, 0), Vector3(0.45, -ang + PI / 2, 0))
		_mesh(self, cyl(0.28, 0.32, 0.12), dark, dir * 1.75 + Vector3(0, 0.08, 0))
	# Derrick: four struts leaning into an orange crown with a beacon.
	for i in 4:
		var ang := i * TAU / 4.0
		var off := Vector3(cos(ang), 0, sin(ang)) * 0.42
		var bottom := off + Vector3(0, 2.1, 0)
		var top := Vector3(0, 3.95, 0)
		var strut := _mesh(self, cyl(0.06, 0.08, bottom.distance_to(top)), dark, (bottom + top) * 0.5)
		var yax := (top - bottom).normalized()
		var xax := yax.cross(off.normalized()).normalized()
		strut.basis = Basis(xax, yax, xax.cross(yax))
	_mesh(self, cyl(0.3, 0.38, 0.22), _mat("orange", ORANGE), Vector3(0, 4.0, 0))
	_mesh(self, sphere(0.2), _mat("lamp", Color(1.0, 0.5, 0.1), 3.0), Vector3(0, 4.25, 0))
	# Exhaust pipe + side panel lights.
	_mesh(self, cyl(0.1, 0.12, 1.0), dark, Vector3(0.62, 2.3, -0.35))
	for i in 3:
		_mesh(self, box(Vector3(0.05, 0.1, 0.18)), _mat("cyan", PropModels.CYAN, 2.5), Vector3(0.9, 0.95 + i * 0.16, 0.0))
	# Screw drill (spiral stripes) under a collar.
	_mesh(self, cyl(0.62, 0.62, 0.18), _mat("orange", ORANGE), Vector3(0, 0.05, 0))
	_drill = _upright(self, _vloft("miner_bit", [[-1.4, 0.05], [-1.1, 0.2], [-0.5, 0.4], [0.0, 0.5]],
		func(z: float, x: float, y: float) -> Color:
			return ORANGE if fmod(z * 3.0 + atan2(y, x) / TAU + 10.0, 1.0) < 0.22 else GRAPHITE), Vector3.ZERO)
	_tip = Marker3D.new()
	_tip.position = Vector3(0, -1.2, 0)
	add_child(_tip)
	if not preview:
		_beam = MeshInstance3D.new()
		_beam.mesh = beam_mesh(Color(1.0, 0.55, 0.2, 0.9), 0.08)
		_beam.top_level = true
		add_child(_beam)


func _animate(delta: float) -> void:
	if working:
		_drill.rotate_object_local(Vector3.FORWARD, delta * 18.0)
	place_beam(_beam, _tip.global_position, aim, working)
