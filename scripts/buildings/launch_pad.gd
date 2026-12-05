class_name LaunchPad
extends Building
## Takes ship parts from the team inventory and assembles the junk ship.
## When complete the World spawns a flyable Ship here.

@export var delivered_plate: int = 0
@export var delivered_circuit: int = 0
@export var delivered_thruster: int = 0
@export var complete: bool = false

var _deliver_t: float = 0.0
var _ship_root: Node3D
var _shown_fraction: float = -1.0
var _label: Label3D


func delivered() -> Dictionary:
	return {"plate": delivered_plate, "circuit": delivered_circuit, "thruster": delivered_thruster}


func fraction() -> float:
	var total := 0.0
	var have := 0.0
	for k: String in Balance.SHIP_COST:
		total += float(Balance.SHIP_COST[k])
		have += float(delivered()[k])
	return have / maxf(total, 1.0)


func spawn_transform() -> Transform3D:
	return Transform3D(global_basis, global_position + surface_up() * 3.2 * Ship.SCALE)


func host_tick(delta: float) -> void:
	if complete:
		working = false
		return
	_deliver_t -= delta
	if _deliver_t > 0.0:
		return
	_deliver_t = 0.25
	var inv := world().inventory
	working = false
	for k: String in Balance.SHIP_COST:
		var prop := "delivered_" + k
		if int(get(prop)) < int(Balance.SHIP_COST[k]) and inv.amount(k) > 0:
			inv.add(k, -1)
			set(prop, int(get(prop)) + 1)
			working = true
			break
	if fraction() >= 1.0:
		complete = true
		world().on_ship_complete(self)


func _add_sync() -> void:
	super()
	var cfg := ($Sync as MultiplayerSynchronizer).replication_config
	for prop in [":delivered_plate", ":delivered_circuit", ":delivered_thruster", ":complete"]:
		var path := NodePath("." + prop)
		cfg.add_property(path)
		cfg.property_set_spawn(path, true)
		cfg.property_set_replication_mode(path, SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)


func _build_visuals() -> void:
	const CREAM := PropModels.CREAM
	const ORANGE := PropModels.ORANGE
	const GRAPHITE := PropModels.GRAPHITE
	var dark := _mat("graphite", GRAPHITE, 0.0, 0.6)
	# Everything sized for the 10.5 m model; the rig scales it to the real ship.
	var rig := Node3D.new()
	rig.scale = Vector3.ONE * Ship.SCALE
	add_child(rig)
	# Bevelled pad with a cream landing ring painted on top.
	_upright(rig, _vloft("pad_disc", [[0.0, 5.5], [0.35, 5.45], [0.52, 5.1], [0.55, 3.3], [0.555, 3.0], [0.56, 2.6], [0.565, 2.3]],
		func(z: float, x: float, y: float) -> Color:
			var r := Vector2(x, y).length()
			if z > 0.5 and r > 2.55 and r < 3.1:
				return CREAM
			return GRAPHITE), Vector3.ZERO)
	_mesh(rig, torus(4.55, 4.8), _mat("ring", ORANGE, 2.0), Vector3(0, 0.57, 0))
	# Hazard chevrons around the rim.
	for i in 24:
		var a := i * TAU / 24.0
		_mesh(rig, box(Vector3(0.9, 0.05, 0.3)), _mat("orange", ORANGE) if i % 2 == 0 else _mat("cream", CREAM),
			Vector3(cos(a) * 5.05, 0.5, sin(a) * 5.05), Vector3(-0.38, -a + PI / 2, 0))
	# Four lattice gantry towers with warning lamps.
	for i in 4:
		var a := i * TAU / 4.0 + PI / 4.0
		var tower := Node3D.new()
		tower.position = Vector3(cos(a) * 4.7, 0.5, sin(a) * 4.7)
		tower.rotation.y = -a
		rig.add_child(tower)
		for side: float in [-0.35, 0.35]:
			_mesh(tower, box(Vector3(0.14, 6.0, 0.14)), dark, Vector3(0, 3.0, side))
		for k in 6:
			_mesh(tower, box(Vector3(0.08, 0.95, 0.08)), _mat("orange", ORANGE), Vector3(0, 0.55 + k * 0.95, 0), Vector3(0.82 if k % 2 == 0 else -0.82, 0, 0))
		_mesh(tower, box(Vector3(0.5, 0.18, 0.95)), dark, Vector3(0, 6.05, 0))
		_mesh(tower, sphere(0.16), _mat("lamp", Color(1.0, 0.45, 0.1), 3.0), Vector3(0, 6.3, 0))
		# Arm reaching toward the ship cradle.
		_mesh(tower, box(Vector3(1.6, 0.14, 0.14)), dark, Vector3(-0.8, 4.2, 0))
	if not preview:
		_ship_root = Node3D.new()
		_ship_root.position = Vector3(0, 3.2 * Ship.SCALE, 0)
		_ship_root.scale = Vector3.ONE * Ship.SCALE
		add_child(_ship_root)
		_label = Label3D.new()
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.pixel_size = 0.008
		_label.font_size = 44
		_label.outline_size = 12
		_label.position = Vector3(0, 7.5, 0)
		add_child(_label)


func _animate(_delta: float) -> void:
	if preview or _ship_root == null:
		return
	var f := 0.0 if complete else fraction()
	if not is_equal_approx(f, _shown_fraction):
		_shown_fraction = f
		for c in _ship_root.get_children():
			c.queue_free()
		if not complete:
			ShipModel.build(_ship_root, f, ShipModel.ghost_materials(true) if f < 0.05 else {})
	if complete:
		_label.text = "JUNK-01 READY\n(it's outside)"
	else:
		_label.text = "LAUNCH PAD\nplates %d/%d  circuits %d/%d  thrusters %d/%d" % [
			delivered_plate, Balance.SHIP_COST["plate"], delivered_circuit, Balance.SHIP_COST["circuit"],
			delivered_thruster, Balance.SHIP_COST["thruster"]]
