class_name DysonUplink
extends Building
## Launches Dyson panels (built from team parts) into the next free slot
## around the black hole.

var _cooldown: float = 0.0
var _dish: Node3D
var _shot: MeshInstance3D
var _shot_t: float = -1.0
var _shot_to: Vector3


func host_tick(delta: float) -> void:
	_cooldown -= delta
	var w := world()
	var swarm := w.dyson
	working = w.hole.active and swarm.segments < Balance.DYSON_RINGS * Balance.DYSON_SLOTS_PER_RING
	if not working or _cooldown > 0.0:
		return
	if not w.inventory.spend(Balance.SEGMENT_COST):
		working = false
		return
	_cooldown = Balance.SEGMENT_INTERVAL
	var target := swarm.slot_position(swarm.segments)
	_launch_fx.rpc(target)
	swarm.segments += 1
	w.effects.play_at.rpc("launch", global_position)


@rpc("authority", "call_local", "unreliable")
func _launch_fx(target: Vector3) -> void:
	_shot_t = 0.0
	_shot_to = target


func _build_visuals() -> void:
	const CREAM := PropModels.CREAM
	const ORANGE := PropModels.ORANGE
	const GRAPHITE := PropModels.GRAPHITE
	const CYAN := PropModels.CYAN
	var dark := _mat("graphite", GRAPHITE, 0.0, 0.6)
	_upright(self, _vloft("up_base", [[0.0, 1.900000], [0.22, 1.957000], [0.42, 1.672000], [0.55, 1.140000]],
		func(z: float, _x: float, _y: float) -> Color: return ORANGE if z > 0.18 and z < 0.3 else GRAPHITE), Vector3.ZERO)
	# Tapered tower with a hazard band and vents.
	_upright(self, _vloft("up_tower", [[0.5, 1.05], [0.9, 1.0], [1.9, 0.72], [2.1, 0.62], [2.3, 0.4]],
		func(z: float, _x: float, _y: float) -> Color:
			if z > 1.45 and z < 1.65:
				return ORANGE
			return GRAPHITE if z > 2.05 else CREAM), Vector3.ZERO)
	for i in 4:
		var a := i * TAU / 4.0
		var v := _mesh(self, box(Vector3(0.5, 0.08, 0.06)), dark, Vector3(cos(a) * 0.98, 1.05, sin(a) * 0.98))
		v.rotation.y = -a + PI / 2
	_mesh(self, torus(2.0, 2.12), _mat("ring", CYAN, 2.5), Vector3(0, 0.58, 0))
	_dish = Node3D.new()
	_dish.position = Vector3(0, 2.6, 0)
	add_child(_dish)
	var tilt := Node3D.new()
	tilt.rotation.x = -PI / 3.2
	_dish.add_child(tilt)
	# Big orange dish on a yoke, cream feed horn with a glowing tip.
	_mesh(tilt, _dish_mesh("up_dish", 1.75, 0.6, ORANGE), _painted_2s(), Vector3(0, 0, -0.1), Vector3(-PI / 2, 0, 0))
	_mesh(tilt, torus(1.65, 1.8), dark, Vector3(0, 0.5, 0))
	_mesh(tilt, cyl(0.06, 0.1, 1.3), _mat("cream", CREAM), Vector3(0, 0.75, 0))
	_mesh(tilt, sphere(0.16), _mat("emit", Color(0.4, 0.7, 1.0), 4.0), Vector3(0, 1.45, 0))
	if not preview:
		_shot = MeshInstance3D.new()
		_shot.mesh = box(Vector3(1.4, 0.15, 1.8))
		_shot.material_override = _mat("shot", Color(0.4, 0.7, 1.0), 4.0)
		_shot.top_level = true
		_shot.visible = false
		add_child(_shot)


func _animate(delta: float) -> void:
	_dish.rotate_object_local(Vector3.UP, delta * (1.5 if working else 0.2))
	if _shot == null:
		return
	if _shot_t >= 0.0:
		_shot_t += delta / 1.6
		_shot.visible = true
		var from := _dish.global_position
		var p := from.lerp(_shot_to, _shot_t) + surface_up() * sin(_shot_t * PI) * 12.0
		_shot.global_position = p
		_shot.rotate_y(delta * 6.0)
		if _shot_t >= 1.0:
			_shot_t = -1.0
			_shot.visible = false
