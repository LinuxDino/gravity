class_name DroneBay
extends Building
## Tier-2 automation: drones fly out, tow asteroids / loose rocks into the
## hole and come back. Simulated on the host; positions are synced as one
## packed array and drawn on every machine.

@export var drone_positions: PackedVector3Array = PackedVector3Array()
@export var drone_towing: PackedByteArray = PackedByteArray()

var _drones: Array[Dictionary] = []   # host: {pos, target(Rock), state}
var _meshes: Array[Node3D] = []
var _tethers: Array[MeshInstance3D] = []


func home() -> Vector3:
	return global_position + surface_up() * 4.0


func host_tick(delta: float) -> void:
	var w := world()
	if _drones.is_empty():
		for i in Balance.DRONES_PER_BAY:
			_drones.append({"pos": home() + Vector3(i - 1, 0, 0) * 1.5, "target": null, "state": "idle"})
	var speed := Balance.DRONE_SPEED * w.power_factor()
	var positions := PackedVector3Array()
	var towing := PackedByteArray()
	working = false
	for d: Dictionary in _drones:
		var r: Rock = d["target"] if is_instance_valid(d["target"]) else null
		match String(d["state"]):
			"idle":
				if w.hole.active:
					r = _pick_target(w)
					if r:
						d["target"] = r
						r.holder = -1 # claimed by a drone
						d["state"] = "fetch"
			"fetch":
				if r == null:
					d["state"] = "home"
				else:
					d["pos"] = (d["pos"] as Vector3).move_toward(r.global_position, speed * delta)
					if (d["pos"] as Vector3).distance_to(r.global_position) < r.size + 2.0:
						d["state"] = "tow"
			"tow":
				if r == null or not w.hole.active:
					if r:
						r.holder = 0
					d["target"] = null
					d["state"] = "home"
				else:
					var to_hole := w.hole.global_position - (d["pos"] as Vector3)
					d["pos"] = (d["pos"] as Vector3) + to_hole.normalized() * minf(speed * 0.6 * delta, to_hole.length())
					r.linear_velocity = ((d["pos"] as Vector3) - to_hole.normalized() * (r.size + 1.5) - r.global_position) * 6.0
					if to_hole.length() < w.hole.horizon_radius * 6.0 + r.size:
						# Let go and let gravity finish the job.
						r.linear_velocity = to_hole.normalized() * 25.0
						r.holder = 0
						d["target"] = null
						d["state"] = "home"
			"home":
				d["pos"] = (d["pos"] as Vector3).move_toward(home(), speed * delta)
				if (d["pos"] as Vector3).distance_to(home()) < 1.0:
					d["state"] = "idle"
		if String(d["state"]) != "idle":
			working = true
		positions.append(d["pos"])
		towing.append(1 if String(d["state"]) == "tow" else 0)
	drone_positions = positions
	drone_towing = towing


func _pick_target(w: World) -> Rock:
	var best: Rock = null
	var best_d := Balance.DRONE_RANGE
	for n: Node in w.rocks.get_children():
		var r := n as Rock
		if r == null or r.holder != 0 or r.rock_mass > Balance.DRONE_TOW_MASS or r.layer >= Rock.LAYER_PLANETOID:
			continue
		if r.global_position.distance_to(w.hole.global_position) < w.hole.horizon_radius * 8.0:
			continue
		var d := r.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = r
	return best


func _add_sync() -> void:
	super()
	var cfg := ($Sync as MultiplayerSynchronizer).replication_config
	for prop in [":drone_positions", ":drone_towing"]:
		var path := NodePath("." + prop)
		cfg.add_property(path)
		cfg.property_set_spawn(path, true)
		cfg.property_set_replication_mode(path, SceneReplicationConfig.REPLICATION_MODE_ALWAYS)


func _build_visuals() -> void:
	_mesh(self, cyl(2.2, 2.5, 0.5), _mat("base", Color(0.85, 0.85, 0.9)), Vector3(0, 0.25, 0))
	_mesh(self, cyl(1.6, 2.0, 1.4), _mat("hangar", Color(0.95, 0.75, 0.15)), Vector3(0, 1.2, 0))
	_mesh(self, sphere(1.6), _mat("dome", Color(0.4, 0.8, 1.0), 0.6, 0.6), Vector3(0, 1.9, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
	for i in 3:
		var a := i * TAU / 3.0
		_mesh(self, sphere(0.2), _mat("lamp", Color(0.3, 1.0, 0.5), 3.0), Vector3(cos(a) * 2.2, 0.6, sin(a) * 2.2))
	if not preview:
		for i in Balance.DRONES_PER_BAY:
			var d := Node3D.new()
			d.top_level = true
			add_child(d)
			_mesh(d, box(Vector3(1.0, 0.35, 1.0)), _mat("drone", Color(0.95, 0.95, 1.0)), Vector3.ZERO)
			_mesh(d, sphere(0.22), _mat("eye", Color(0.3, 1.0, 0.5), 3.0), Vector3(0, 0, -0.5))
			for k in 4:
				var off := Vector3(0.6 if k % 2 == 0 else -0.6, 0.2, 0.6 if k < 2 else -0.6)
				_mesh(d, cyl(0.35, 0.35, 0.04, 10), _mat("rotor", Color(0.3, 0.3, 0.35), 0.0, 0.8), off)
			d.visible = false
			_meshes.append(d)
			var t := MeshInstance3D.new()
			t.mesh = beam_mesh(Color(0.3, 1.0, 0.5, 0.6), 0.06)
			t.top_level = true
			add_child(t)
			_tethers.append(t)


func _animate(delta: float) -> void:
	for i in _meshes.size():
		var m := _meshes[i]
		if i >= drone_positions.size():
			m.visible = false
			_tethers[i].visible = false
			continue
		var target := drone_positions[i]
		if not m.visible:
			m.global_position = target
		m.visible = true
		var prev := m.global_position
		m.global_position = prev.lerp(target, clampf(delta * 10.0, 0.0, 1.0))
		var vel := m.global_position - prev
		if vel.length() > 0.01:
			m.look_at(m.global_position + vel, surface_up())
		var towing := i < drone_towing.size() and drone_towing[i] == 1
		var w := world()
		var hole_dir := (w.hole.global_position - m.global_position).normalized() if w else Vector3.FORWARD
		place_beam(_tethers[i], m.global_position, m.global_position - hole_dir * 3.0, towing)
