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
	_mesh(self, cyl(1.3, 1.5, 0.5), _mat("base", Color(0.85, 0.85, 0.9)), Vector3(0, 0.25, 0))
	_turret = Node3D.new()
	_turret.position = Vector3(0, 1.4, 0)
	add_child(_turret)
	_mesh(_turret, sphere(0.9), _mat("body", Color(1.0, 0.45, 0.15)), Vector3.ZERO)
	_mesh(_turret, cyl(0.32, 0.42, 2.6), _mat("barrel", Color(0.3, 0.3, 0.35), 0.0, 0.8), Vector3(0, 0, -1.4), Vector3(PI / 2, 0, 0))
	_mesh(_turret, torus(0.32, 0.5), _mat("ring", Color(1.0, 0.8, 0.2), 2.0), Vector3(0, 0, -2.7), Vector3(PI / 2, 0, 0))
	_muzzle = Marker3D.new()
	_muzzle.position = Vector3(0, 0, -3.0)
	_turret.add_child(_muzzle)
	# Hopper (funnel) on the side.
	_mesh(self, cyl(1.0, 0.4, 1.0), _mat("hopper", Color(0.8, 0.8, 0.85), 0.0, 0.6), Vector3(1.9, 1.0, 0))
	_mesh(self, torus(0.85, 1.05), _mat("hopglow", Color(0.3, 0.8, 1.0), 2.5), Vector3(1.9, 1.5, 0))
	_hopper = Marker3D.new()
	_hopper.position = Vector3(1.9, 1.6, 0)
	add_child(_hopper)


func _animate(delta: float) -> void:
	if working and aim != Vector3.ZERO and _turret.global_position.distance_to(aim) > 1.0:
		var t := _turret.global_transform.looking_at(aim, surface_up())
		_turret.global_transform = _turret.global_transform.interpolate_with(t, clampf(delta * 4.0, 0.0, 1.0))
