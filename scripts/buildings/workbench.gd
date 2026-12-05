class_name Workbench
extends Building
## Hand-crafting station. Walk up and press Interact to open the recipe panel
## (CraftPanel); crafting itself is a host-checked RPC (World.request_craft).
## No host logic of its own: it just has to exist near you.

var _holo: MeshInstance3D
var _holo_ring: MeshInstance3D


## Is `p` close enough (and roughly facing it) to use this bench?
func usable_by(p: Player) -> bool:
	var to := global_position + surface_up() * 1.0 - p.camera.global_position
	if to.length() > Balance.WORKBENCH_RANGE:
		return false
	return p.aim_direction().dot(to.normalized()) > 0.55


## Nearest workbench `p` can use right now (null = none).
static func usable_near(tree: SceneTree, p: Player) -> Workbench:
	var best: Workbench = null
	var best_d := INF
	for b: Node in tree.get_nodes_in_group("buildings"):
		var wb := b as Workbench
		if wb and wb.usable_by(p):
			var d := wb.global_position.distance_to(p.global_position)
			if d < best_d:
				best_d = d
				best = wb
	return best


func _build_visuals() -> void:
	const CREAM := PropModels.CREAM
	const ORANGE := PropModels.ORANGE
	const GRAPHITE := PropModels.GRAPHITE
	const CYAN := PropModels.CYAN
	var dark := _mat("graphite", GRAPHITE, 0.0, 0.6)
	var cream := _mat("cream", CREAM)
	var orange := _mat("orange", ORANGE)
	# Rounded table top (lofted) on four splayed legs.
	_mesh(self, _loft("bench_top", [[-0.8, 2.6, 0.18, 1.05, 4.0], [0.8, 2.6, 0.18, 1.05, 4.0]],
		func(_z: float, _y: float, _x: float) -> Color: return CREAM), _painted(), Vector3.ZERO)
	_mesh(self, box(Vector3(2.62, 0.06, 0.12)), orange, Vector3(0, 1.08, -0.8))
	for sx: float in [-1.1, 1.1]:
		for sz: float in [-0.6, 0.6]:
			var leg := _mesh(self, box(Vector3(0.12, 1.0, 0.12)), dark, Vector3(sx, 0.48, sz))
			leg.rotation = Vector3(sz * 0.12, 0, -sx * 0.06)
	_mesh(self, box(Vector3(2.2, 0.08, 1.0)), dark, Vector3(0, 0.28, 0))  # lower shelf
	# Back panel with a tool rack.
	_mesh(self, box(Vector3(2.5, 1.3, 0.08)), dark, Vector3(0, 1.8, 0.8))
	_mesh(self, box(Vector3(2.5, 0.08, 0.1)), orange, Vector3(0, 2.48, 0.78))
	for i in 5:
		var x := -0.9 + i * 0.45
		_mesh(self, box(Vector3(0.05, 0.42 + (i % 2) * 0.18, 0.05)), cream, Vector3(x, 1.95, 0.72))
		_mesh(self, box(Vector3(0.16, 0.08, 0.06)), orange if i % 2 == 0 else cream, Vector3(x, 2.2 + (i % 2) * 0.09, 0.72))
	# Vice on the left, crate of copper on the shelf, a little lamp.
	_mesh(self, box(Vector3(0.35, 0.22, 0.3)), dark, Vector3(-0.85, 1.25, -0.25))
	_mesh(self, box(Vector3(0.12, 0.28, 0.3)), orange, Vector3(-0.67, 1.3, -0.25))
	_mesh(self, box(Vector3(0.6, 0.35, 0.45)), _mat("crate", Color("#7A5A3A")), Vector3(0.7, 0.5, 0.05))
	for i in 4:
		_mesh(self, sphere(0.09), _mat("copper", Color("#E08A4C"), 0.4, 0.8), Vector3(0.55 + i * 0.1, 0.72, (i % 2) * 0.12))
	_mesh(self, cyl(0.03, 0.03, 0.5), dark, Vector3(1.05, 1.35, 0.55), Vector3(0.4, 0, 0))
	_mesh(self, cyl(0.14, 0.06, 0.12), orange, Vector3(1.05, 1.58, 0.42), Vector3(0.9, 0, 0))
	# Holo display hovering over the bench (spins, brighter when someone's close).
	_mesh(self, cyl(0.24, 0.3, 0.08), dark, Vector3(0.15, 1.18, -0.1))
	_holo = _mesh(self, sphere(0.2), _mat("holo", CYAN, 2.5), Vector3(0.15, 1.62, -0.1), Vector3.ZERO, Vector3(1, 0.6, 1))
	_holo_ring = _mesh(self, torus(0.3, 0.34), _mat("holo", CYAN, 2.5), Vector3(0.15, 1.62, -0.1))


func _animate(delta: float) -> void:
	if _holo_ring:
		_holo_ring.rotate_object_local(Vector3.RIGHT, delta * 1.3)
		_holo_ring.rotate_object_local(Vector3.UP, delta * 0.8)
	if _holo:
		_holo.rotate_object_local(Vector3.UP, delta * 2.0)
