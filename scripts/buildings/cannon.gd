class_name SnackCannon
extends Building
## Rocks that land in the hopper get fired at the black hole (or lobbed into
## the compressor before the collapse).

var _cooldown: float = 0.0
var _turret: Node3D
var _hopper: Marker3D
var _muzzle: Marker3D


func intake_point() -> Vector3:
	return _hopper.global_position


## A belt ending just above the hopper drops rocks straight in.
func belt_port(ends: bool) -> Vector3:
	return _hopper.global_position + surface_up() * 1.0 if ends else Vector3.INF


func host_tick(delta: float) -> void:
	_cooldown -= delta
	var w := world()
	var target := Vector3.ZERO
	var has_target := false
	if w.hole.active:
		target = w.hole.global_position
		has_target = true
	elif w.compressor.state == Compressor.State.CHARGING:
		target = w.compressor.intake_point()
		has_target = true
	working = has_target
	if has_target:
		aim = target
	if not has_target or _cooldown > 0.0:
		return
	for n: Node in w.rocks.get_children():
		var r := n as Rock
		if r == null or r.holder != 0 or r.global_position.distance_to(intake_point()) > Balance.CANNON_INTAKE:
			continue
		_fire(r, target, w)
		_cooldown = Balance.CANNON_COOLDOWN / w.power_factor()
		return


func _fire(r: Rock, target: Vector3, w: World) -> void:
	var from := _muzzle.global_position
	r.global_position = from
	r.angular_velocity = Vector3(randf(), randf(), randf()) * 4.0
	var v: Vector3
	if w.hole.active:
		v = (target - from).normalized() * Balance.CANNON_SPEED
	else:
		# Ballistic lob under the local planet gravity.
		var g := Gravity.at(get_tree(), from)
		var t := clampf(from.distance_to(target) / 18.0, 0.7, 1.8)
		v = (target - from) / t - 0.5 * g * t
	r.linear_velocity = v
	r.set_meta("launched_until", Time.get_ticks_msec() + 2500)
	w.effects.play_at.rpc("launch", from)


func _build_visuals() -> void:
	const CREAM := PropModels.CREAM
	const ORANGE := PropModels.ORANGE
	const GRAPHITE := PropModels.GRAPHITE
	var dark := _mat("graphite", GRAPHITE, 0.0, 0.6)
	# Ring base with a hazard band.
	_upright(self, _vloft("can_base", [[0.0, 1.55], [0.25, 1.6], [0.5, 1.4], [0.7, 1.0]],
		func(z: float, _x: float, _y: float) -> Color: return ORANGE if z > 0.22 and z < 0.36 else GRAPHITE), Vector3.ZERO)
	_turret = Node3D.new()
	_turret.position = Vector3(0, 1.4, 0)
	add_child(_turret)
	# Dome housing (cream, graphite rim) on the turret.
	_upright(_turret, _vloft("can_dome", [[-0.7, 0.95], [-0.5, 1.05], [0.1, 1.0], [0.5, 0.75], [0.8, 0.3]],
		func(z: float, _x: float, _y: float) -> Color: return GRAPHITE if z < -0.45 else CREAM), Vector3.ZERO)
	# Barrel along -Z: breech, cooling rings, flared orange muzzle.
	var barrel := _vloft("can_barrel", [[0.0, 0.5], [0.4, 0.42], [0.6, 0.36], [2.3, 0.32], [2.5, 0.42], [2.75, 0.5], [2.85, 0.42], [2.88, 0.32], [2.5, 0.26]],
		func(z: float, x: float, y: float) -> Color:
			if z > 2.4 and Vector2(x, y).length() < 0.33:
				return GRAPHITE.darkened(0.6)
			if z > 2.35:
				return ORANGE
			if z > 0.8 and z < 2.1 and fmod(z, 0.4) < 0.1:
				return CREAM
			return GRAPHITE)
	_mesh(_turret, barrel, _painted(), Vector3(0, 0.1, -0.2), Vector3(0, PI, 0))
	_mesh(_turret, torus(0.28, 0.36), _mat("ring", ORANGE, 2.0), Vector3(0, 0.1, -3.02), Vector3(PI / 2, 0, 0))
	# Sight + side fins.
	_mesh(_turret, box(Vector3(0.12, 0.3, 0.5)), dark, Vector3(0, 1.0, -0.2))
	for x: float in [-1.0, 1.0]:
		_mesh(_turret, box(Vector3(0.1, 0.55, 0.9)), _mat("orange", ORANGE), Vector3(x * 0.98, 0.0, 0.2))
	_muzzle = Marker3D.new()
	_muzzle.position = Vector3(0, 0.1, -3.2)
	_turret.add_child(_muzzle)
	# Hopper funnel on the side, fed by a chute.
	_upright(self, _vloft("can_hopper", [[0.3, 0.3], [0.7, 0.4], [1.2, 0.95], [1.4, 1.05], [1.47, 0.95], [1.1, 0.72]],
		func(z: float, x: float, y: float) -> Color:
			if Vector2(x, y).length() < 0.9 and z > 1.0:
				return GRAPHITE.darkened(0.5)
			if z > 1.2:
				return ORANGE
			return CREAM if z > 0.6 else GRAPHITE), Vector3(1.9, 0.0, 0))
	_mesh(self, cyl(0.06, 0.06, 0.6), dark, Vector3(1.9, 0.15, 0))
	_mesh(self, torus(0.95, 1.05), _mat("hopglow", PropModels.CYAN, 2.5), Vector3(1.9, 1.45, 0))
	_hopper = Marker3D.new()
	_hopper.position = Vector3(1.9, 1.6, 0)
	add_child(_hopper)


func _animate(delta: float) -> void:
	if working and aim != Vector3.ZERO and _turret.global_position.distance_to(aim) > 1.0:
		var t := _turret.global_transform.looking_at(aim, surface_up())
		_turret.global_transform = _turret.global_transform.interpolate_with(t, clampf(delta * 4.0, 0.0, 1.0))
