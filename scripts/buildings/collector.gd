class_name AccretionCollector
extends Building
## A dish that beams energy out of the accretion disk (needs the hole nearby).

var _dish: Node3D
var _beam: MeshInstance3D


func host_tick(_delta: float) -> void:
	var w := world()
	working = w.hole.active and w.hole.global_position.distance_to(global_position) < Balance.COLLECTOR_RANGE
	aim = w.hole.global_position


func energy_rate(accretion: float) -> float:
	return Balance.COLLECTOR_ENERGY * Balance.accretion_multiplier(accretion) if working else 0.0


func _build_visuals() -> void:
	const CREAM := PropModels.CREAM
	const ORANGE := PropModels.ORANGE
	const GRAPHITE := PropModels.GRAPHITE
	const CYAN := PropModels.CYAN
	var dark := _mat("graphite", GRAPHITE, 0.0, 0.6)
	_upright(self, _vloft("col_base", [[0.0, 1.150000], [0.22, 1.184500], [0.42, 1.012000], [0.55, 0.690000]],
		func(z: float, _x: float, _y: float) -> Color: return ORANGE if z > 0.18 and z < 0.3 else GRAPHITE), Vector3.ZERO)
	# Neck with a cream yoke.
	_upright(self, _vloft("col_neck", [[0.5, 0.3], [1.6, 0.22], [2.1, 0.3], [2.35, 0.42]],
		func(z: float, _x: float, _y: float) -> Color: return CREAM if z > 1.9 else GRAPHITE), Vector3.ZERO)
	_dish = Node3D.new()
	_dish.position = Vector3(0, 2.6, 0)
	add_child(_dish)
	# Parabolic dish facing -Z, feed struts, violet emitter at the focus.
	_mesh(_dish, _dish_mesh("col_dish", 1.45, 0.55, CREAM), _painted_2s(), Vector3(0, 0, 0.1), Vector3(0, PI, 0))
	_mesh(_dish, torus(1.38, 1.5), _mat("orange", ORANGE), Vector3(0, 0, -0.45), Vector3(PI / 2, 0, 0))
	for i in 3:
		var a := i * TAU / 3.0
		var rim := Vector3(cos(a) * 1.3, sin(a) * 1.3, -0.42)
		var focus := Vector3(0, 0, -1.0)
		var strut := _mesh(_dish, cyl(0.035, 0.035, rim.distance_to(focus)), dark, (rim + focus) * 0.5)
		var yax := (focus - rim).normalized()
		var xax := yax.cross(Vector3(0, 0, 1)).normalized()
		strut.basis = Basis(xax, yax, xax.cross(yax))
	_mesh(_dish, sphere(0.2), _mat("emit", Color(0.7, 0.5, 1.0), 4.0), Vector3(0, 0, -1.0))
	_mesh(_dish, box(Vector3(0.5, 0.4, 0.3)), dark, Vector3(0, 0, 0.25))
	if not preview:
		_beam = MeshInstance3D.new()
		_beam.mesh = beam_mesh(Color(0.7, 0.45, 1.0, 0.6), 0.12)
		_beam.top_level = true
		add_child(_beam)


func _animate(delta: float) -> void:
	if working and aim != Vector3.ZERO:
		var t := _dish.global_transform.looking_at(aim, surface_up())
		_dish.global_transform = _dish.global_transform.interpolate_with(t, clampf(delta * 3.0, 0.0, 1.0))
	if _beam:
		place_beam(_beam, _dish.global_position, aim, working)
