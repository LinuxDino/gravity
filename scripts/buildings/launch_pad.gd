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
	return Transform3D(global_basis, global_position + surface_up() * 3.2)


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
	_mesh(self, cyl(5.0, 5.4, 0.5, 32), _mat("pad", Color(0.35, 0.35, 0.4), 0.0, 0.6), Vector3(0, 0.25, 0))
	_mesh(self, torus(4.3, 4.7), _mat("ring", Color(1.0, 0.75, 0.1), 2.0), Vector3(0, 0.52, 0))
	for i in 4:
		var a := i * TAU / 4.0 + PI / 4.0
		_mesh(self, box(Vector3(0.35, 6.0, 0.35)), _mat("scaffold", Color(1.0, 0.55, 0.15)), Vector3(cos(a) * 4.6, 3.2, sin(a) * 4.6))
	if not preview:
		_ship_root = Node3D.new()
		_ship_root.position = Vector3(0, 3.2, 0)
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
