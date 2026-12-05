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
	return Balance.COLLECTOR_ENERGY * (1.0 + accretion * Balance.ACCRETION_BONUS) if working else 0.0


func _build_visuals() -> void:
	_mesh(self, cyl(0.9, 1.1, 0.4), _mat("base", Color(0.85, 0.85, 0.9)), Vector3(0, 0.2, 0))
	_mesh(self, cyl(0.15, 0.2, 2.2), _mat("pole", Color(0.5, 0.5, 0.55), 0.0, 0.8), Vector3(0, 1.4, 0))
	_dish = Node3D.new()
	_dish.position = Vector3(0, 2.6, 0)
	add_child(_dish)
	_mesh(_dish, cyl(1.3, 0.2, 0.5), _mat("dish", Color(0.95, 0.95, 1.0), 0.0, 0.7), Vector3(0, 0, -0.1), Vector3(-PI / 2, 0, 0))
	_mesh(_dish, sphere(0.18), _mat("emit", Color(0.7, 0.5, 1.0), 4.0), Vector3(0, 0, -0.9))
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
