class_name DeliveryBeacon
extends Building
## Snack Corp Galactic Delivery Beacon: once the Dyson sphere is online it
## spends energy to order planetoids, stars and the odd rogue black hole.

@export var next_in: float = 0.0
@export var last_order: String = ""

var _ring: MeshInstance3D
var _lamp: MeshInstance3D
var _label: Label3D
var _t: float = 0.0


func host_tick(delta: float) -> void:
	var w := world()
	working = w.hole.active and w.dyson_done
	if not working:
		next_in = Balance.DELIVERY_INTERVAL
		return
	_t += delta
	next_in = maxf(Balance.DELIVERY_INTERVAL - _t, 0.0)
	if _t < Balance.DELIVERY_INTERVAL or w.inventory.energy < Balance.DELIVERY_ENERGY:
		return
	_t = 0.0
	w.inventory.energy -= Balance.DELIVERY_ENERGY
	last_order = _choose(w)
	w.order_delivery(last_order)


func _choose(w: World) -> String:
	var pool: Array[String] = []
	for k: String in Balance.DELIVERIES:
		if k == "rogue_hole" and w.mergers >= 2:
			continue
		for i in int(Balance.DELIVERIES[k]["weight"]):
			pool.append(k)
	return pool[randi() % pool.size()]


func _add_sync() -> void:
	super()
	var cfg := ($Sync as MultiplayerSynchronizer).replication_config
	for prop in [":next_in", ":last_order"]:
		var path := NodePath("." + prop)
		cfg.add_property(path)
		cfg.property_set_spawn(path, true)
		cfg.property_set_replication_mode(path, SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)


func _build_visuals() -> void:
	const CREAM := PropModels.CREAM
	const ORANGE := PropModels.ORANGE
	const GRAPHITE := PropModels.GRAPHITE
	const CYAN := PropModels.CYAN
	var dark := _mat("graphite", GRAPHITE, 0.0, 0.6)
	_upright(self, _vloft("bea_base", [[0.0, 1.700000], [0.22, 1.751000], [0.42, 1.496000], [0.55, 1.020000]],
		func(z: float, _x: float, _y: float) -> Color: return ORANGE if z > 0.18 and z < 0.3 else GRAPHITE), Vector3.ZERO)
	# Striped tapered mast (orange / cream bands) with a dark cap.
	_upright(self, _vloft("bea_mast", [[0.5, 0.55], [1.0, 0.42], [6.9, 0.22], [7.2, 0.3], [7.35, 0.2]],
		func(z: float, _x: float, _y: float) -> Color:
			if z > 6.85:
				return GRAPHITE
			return ORANGE if fmod(z, 1.1) < 0.55 else CREAM), Vector3.ZERO)
	# Guy wires.
	for i in 3:
		var a := i * TAU / 3.0
		var foot := Vector3(cos(a) * 1.55, 0.5, sin(a) * 1.55)
		var top := Vector3(0, 4.5, 0)
		var w := _mesh(self, cyl(0.025, 0.025, foot.distance_to(top)), dark, (foot + top) * 0.5)
		var yax := (top - foot).normalized()
		var xax := yax.cross(Vector3(cos(a), 0, sin(a))).normalized()
		w.basis = Basis(xax, yax, xax.cross(yax))
	_ring = _mesh(self, torus(1.15, 1.3), _mat("ring", CYAN, 3.0), Vector3(0, 6.0, 0))
	_lamp = _mesh(self, sphere(0.42), _mat("lamp", Color(1.0, 0.3, 0.6), 4.0), Vector3(0, 7.75, 0))
	for i in 4:
		var a := i * TAU / 4.0
		_mesh(self, cyl(0.03, 0.03, 0.9), dark, Vector3(cos(a) * 0.45, 7.75, sin(a) * 0.45))
	if not preview:
		_label = Label3D.new()
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.pixel_size = 0.008
		_label.font_size = 40
		_label.outline_size = 10
		_label.position = Vector3(0, 9.2, 0)
		add_child(_label)


func _animate(delta: float) -> void:
	_ring.rotate_object_local(Vector3.RIGHT, delta * (3.0 if working else 0.3))
	_lamp.visible = not working or fmod(Time.get_ticks_msec() / 500.0, 2.0) < 1.0
	if _label:
		if not working:
			_label.text = "DELIVERY BEACON\n(needs the Dyson sphere online)"
		else:
			_label.text = "DELIVERY BEACON\nnext order in %ds (%d energy)\nlast: %s" % [int(next_in), Balance.DELIVERY_ENERGY, last_order.replace("_", " ")]
