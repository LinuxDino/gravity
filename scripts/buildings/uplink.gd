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
	_mesh(self, cyl(1.6, 1.9, 0.5), _mat("base", Color(0.85, 0.85, 0.9)), Vector3(0, 0.25, 0))
	_mesh(self, box(Vector3(1.4, 1.6, 1.4)), _mat("body", Color(0.6, 0.4, 1.0)), Vector3(0, 1.3, 0))
	_dish = Node3D.new()
	_dish.position = Vector3(0, 2.6, 0)
	add_child(_dish)
	_mesh(_dish, cyl(1.6, 0.3, 0.5), _mat("dish", Color(1.0, 0.8, 0.3), 1.0, 0.7), Vector3.ZERO, Vector3(-PI / 2.5, 0, 0))
	_mesh(self, torus(1.9, 2.1), _mat("ring", Color(0.6, 0.4, 1.0), 2.5), Vector3(0, 0.55, 0))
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
