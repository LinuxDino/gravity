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
		if d > Balance.MAGNET_RADIUS:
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
	_mesh(self, cyl(0.9, 1.1, 0.4), _mat("base", Color(0.85, 0.85, 0.9)), Vector3(0, 0.2, 0))
	_mesh(self, cyl(0.2, 0.3, 3.0), _mat("pole", Color(0.55, 0.55, 0.6), 0.0, 0.8), Vector3(0, 1.8, 0))
	# The silly horseshoe magnet on top.
	_mesh(self, torus(0.5, 0.85), _mat("red", Color(0.95, 0.15, 0.15)), Vector3(0, 3.7, 0), Vector3(PI / 2, 0, 0))
	_mesh(self, box(Vector3(0.36, 0.4, 0.36)), _mat("tips", Color(0.9, 0.9, 0.95), 0.0, 0.9), Vector3(-0.67, 3.25, 0))
	_mesh(self, box(Vector3(0.36, 0.4, 0.36)), _mat("tips", Color(0.9, 0.9, 0.95), 0.0, 0.9), Vector3(0.67, 3.25, 0))
	_ring = _mesh(self, torus(1.4, 1.55), _mat("glow", Color(0.3, 0.8, 1.0), 3.0), Vector3(0, 1.0, 0))
	_ring2 = _mesh(self, torus(1.9, 2.0), _mat("glow", Color(0.3, 0.8, 1.0), 3.0), Vector3(0, 0.6, 0))


func _animate(delta: float) -> void:
	var s := 1.0 + (0.15 * sin(Time.get_ticks_msec() * 0.008) if working else 0.0)
	_ring.scale = Vector3(s, 1, s)
	_ring.rotate_object_local(Vector3.UP, delta * (4.0 if working else 0.5))
	_ring2.visible = working
