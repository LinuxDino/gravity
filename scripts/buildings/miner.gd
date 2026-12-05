class_name AutoMiner
extends Building
## Drills the nearest exposed tile within range. When nothing is left nearby
## it drills its own tile and sinks a layer: a self-digging shaft.

var _target: int = -1
var _drill: MeshInstance3D
var _beam: MeshInstance3D
var _tip: Marker3D


func host_tick(delta: float) -> void:
	var w := world()
	var planet := w.planet
	if _target < 0 or not planet.is_alive(_target):
		_target = _find_target(planet, w)
	if _target < 0:
		working = false
		return
	working = true
	aim = planet.to_global(planet.tile_top(_target))
	planet.damage_tile(_target, Balance.MINER_DPS * delta * w.power_factor())


func _find_target(planet: Planet, w: World) -> int:
	var best := -1
	var best_d := Balance.MINER_RADIUS
	var taken := {}
	for b: Node in get_tree().get_nodes_in_group("buildings"):
		taken[(b as Building).anchor_tile] = true
	for id in planet.tile_count():
		if not planet.is_exposed(id) or planet.is_foundation(id) or taken.has(id):
			continue
		var d := planet.to_global(planet.tile_top(id)).distance_to(global_position)
		if d < best_d:
			best_d = d
			best = id
	if best == -1 and planet.is_alive(anchor_tile) and not planet.is_foundation(anchor_tile):
		best = anchor_tile # dig down
	return best


func _build_visuals() -> void:
	_mesh(self, cyl(1.0, 1.2, 0.4), _mat("base", Color(0.85, 0.85, 0.9)), Vector3(0, 0.2, 0))
	_mesh(self, box(Vector3(1.2, 1.4, 1.2)), _mat("body", Color(1.0, 0.75, 0.1)), Vector3(0, 1.1, 0))
	_mesh(self, box(Vector3(1.3, 0.25, 1.3)), _mat("stripe", Color(0.15, 0.15, 0.18)), Vector3(0, 1.5, 0))
	_mesh(self, cyl(0.12, 0.12, 1.6), _mat("arm", Color(0.5, 0.5, 0.55)), Vector3(0, 2.4, 0))
	_mesh(self, sphere(0.25), _mat("lamp", Color(1.0, 0.5, 0.1), 3.0), Vector3(0, 3.25, 0))
	_drill = _mesh(self, cyl(0.0, 0.45, 1.1), _mat("drill", Color(0.7, 0.72, 0.78), 0.0, 0.9), Vector3(0, 2.0, 0.9), Vector3(PI / 2, 0, 0))
	_tip = Marker3D.new()
	_tip.position = Vector3(0, 2.0, 1.5)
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
