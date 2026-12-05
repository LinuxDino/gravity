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
		_t = Balance.MINER_INTERVAL
		planet.dig(target, Balance.MINER_RADIUS_DIG)


func _build_visuals() -> void:
	_mesh(self, cyl(1.0, 1.2, 0.4), _mat("base", Color(0.85, 0.85, 0.9)), Vector3(0, 0.6, 0))
	_mesh(self, box(Vector3(1.2, 1.4, 1.2)), _mat("body", Color(1.0, 0.75, 0.1)), Vector3(0, 1.5, 0))
	_mesh(self, box(Vector3(1.3, 0.25, 1.3)), _mat("stripe", Color(0.15, 0.15, 0.18)), Vector3(0, 1.9, 0))
	_mesh(self, cyl(0.12, 0.12, 1.6), _mat("arm", Color(0.5, 0.5, 0.55)), Vector3(0, 2.8, 0))
	_mesh(self, sphere(0.25), _mat("lamp", Color(1.0, 0.5, 0.1), 3.0), Vector3(0, 3.65, 0))
	_drill = _mesh(self, cyl(0.45, 0.0, 1.3), _mat("drill", Color(0.7, 0.72, 0.78), 0.0, 0.9), Vector3(0, -0.1, 0))
	_tip = Marker3D.new()
	_tip.position = Vector3(0, -0.6, 0)
	add_child(_tip)
	if not preview:
		_beam = MeshInstance3D.new()
		_beam.mesh = beam_mesh(Color(1.0, 0.55, 0.2, 0.9), 0.08)
		_beam.top_level = true
		add_child(_beam)


func _animate(delta: float) -> void:
	if working:
		_drill.rotate_object_local(Vector3.UP, delta * 18.0)
	place_beam(_beam, _tip.global_position, aim, working)
