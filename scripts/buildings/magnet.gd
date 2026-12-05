class_name RockMagnet
extends Building
## Pulls loose rocks toward the nearest Snack Cannon in range (or itself).

var _ring: MeshInstance3D
var _ring2: MeshInstance3D


func host_tick(_delta: float) -> void:
	var w := world()
	var cannon := _nearest_cannon()
	var sink := cannon.intake_point() if cannon else global_position + surface_up() * 2.0
	var pulled := false
	var now := Time.get_ticks_msec()
	for n: Node in w.rocks.get_children():
		var r := n as Rock
		if r == null or r.holder != 0 or int(r.get_meta("launched_until", 0)) > now:
			continue
		var d := r.global_position.distance_to(global_position)
		if d > Balance.MAGNET_RADIUS * w.upgrades.mult("mega_magnet", 1.5):
			continue
		var to := sink - r.global_position
		var dist := to.length()
		if dist < 0.3:
			continue
		# Pull + damping so rocks glide in instead of orbiting forever.
		r.apply_central_force(to / dist * Balance.MAGNET_PULL * r.mass - r.linear_velocity * r.mass * 1.5)
		pulled = true
	working = pulled
	aim = sink


func _nearest_cannon() -> SnackCannon:
	var best: SnackCannon = null
	var best_d := Balance.MAGNET_RADIUS * 1.5
	for b: Node in get_tree().get_nodes_in_group("buildings"):
		if b is SnackCannon:
			var d := (b as Node3D).global_position.distance_to(global_position)
			if d < best_d:
				best_d = d
				best = b
	return best


func _build_visuals() -> void:
	const CREAM := PropModels.CREAM
	const ORANGE := PropModels.ORANGE
	const GRAPHITE := PropModels.GRAPHITE
	var dark := _mat("graphite", GRAPHITE, 0.0, 0.6)
	# Base + coil column (graphite with copper windings and an orange collar).
	_upright(self, _vloft("mag_base", [[0.0, 1.2], [0.2, 1.25], [0.4, 1.0], [0.55, 0.55]],
		func(z: float, _x: float, _y: float) -> Color: return ORANGE if z > 0.15 and z < 0.27 else GRAPHITE), Vector3.ZERO)
	_upright(self, _vloft("mag_col", [[0.5, 0.42], [1.0, 0.36], [2.4, 0.3], [2.75, 0.42], [2.95, 0.3]],
		func(z: float, _x: float, _y: float) -> Color:
			if z > 2.55:
				return ORANGE
			if z > 0.8 and z < 2.3 and fmod(z, 0.14) < 0.08:
				return Color("#C8743A")
			return GRAPHITE), Vector3.ZERO)
	# The big silly horseshoe: a red arch of segments with cream pole tips.
	var red := _mat("red", Color("#E8383D"), 0.0, 0.15)
	const R := 0.72
	for i in 11:
		var t := float(i) / 10.0 * PI
		_mesh(self, sphere(0.27), red, Vector3(cos(t) * R, 3.35 + sin(t) * R, 0))
	for x: float in [-R, R]:
		_mesh(self, cyl(0.27, 0.27, 0.5), red, Vector3(x, 3.1, 0))
		_mesh(self, cyl(0.28, 0.28, 0.3), _mat("tips", CREAM, 0.0, 0.9), Vector3(x, 2.72, 0))
	# Field rings.
	_ring = _mesh(self, torus(1.4, 1.52), _mat("glow", PropModels.CYAN, 3.0), Vector3(0, 1.0, 0))
	_ring2 = _mesh(self, torus(1.9, 1.98), _mat("glow", PropModels.CYAN, 3.0), Vector3(0, 0.6, 0))


func _animate(delta: float) -> void:
	var s := 1.0 + (0.15 * sin(Time.get_ticks_msec() * 0.008) if working else 0.0)
	_ring.scale = Vector3(s, 1, s)
	_ring.rotate_object_local(Vector3.UP, delta * (4.0 if working else 0.5))
	_ring2.visible = working
