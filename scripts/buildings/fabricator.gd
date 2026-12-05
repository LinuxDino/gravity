class_name Fabricator
extends Building
## Crafts whatever the ship blueprint still needs, from the team inventory.

@export var recipe: String = ""
@export var progress: float = 0.0

var _gears: Array[MeshInstance3D] = []
var _label: Label3D
var _light: OmniLight3D


func host_tick(delta: float) -> void:
	var inv := world().inventory
	if recipe == "":
		recipe = Fabricator.next_recipe(inv, world())
		if recipe == "":
			working = false
			return
		inv.spend(Balance.RECIPES[recipe]["in"])
		progress = 0.0
	working = true
	progress += delta * world().power_factor() * world().upgrades.mult("overclock", 1.4) / float(Balance.RECIPES[recipe]["time"])
	if progress >= 1.0:
		inv.add(recipe, 1)
		world().effects.play_at.rpc("build", global_position)
		recipe = ""
		progress = 0.0


## What to craft next for the ship (thrusters first), or "" if nothing/can't.
static func next_recipe(inv: Inventory, w: World) -> String:
	var built := w.ship_parts_delivered() if w else {}
	var need_thr := maxi(0, int(Balance.SHIP_COST["thruster"]) - int(built.get("thruster", 0)) - inv.thruster)
	var need_cir := maxi(0, int(Balance.SHIP_COST["circuit"]) - int(built.get("circuit", 0)) + need_thr - inv.circuit)
	var need_pla := maxi(0, int(Balance.SHIP_COST["plate"]) - int(built.get("plate", 0)) + need_thr * 2 - inv.plate)
	for r: String in ["thruster", "circuit", "plate"]:
		var need: int = {"thruster": need_thr, "circuit": need_cir, "plate": need_pla}[r]
		if need > 0 and inv.can_afford(Balance.RECIPES[r]["in"]):
			return r
	return ""


func _add_sync() -> void:
	super()
	var cfg := ($Sync as MultiplayerSynchronizer).replication_config
	for prop in [":recipe", ":progress"]:
		var path := NodePath("." + prop)
		cfg.add_property(path)
		cfg.property_set_spawn(path, true)
		cfg.property_set_replication_mode(path, SceneReplicationConfig.REPLICATION_MODE_ALWAYS)


func _build_visuals() -> void:
	const CREAM := PropModels.CREAM
	const ORANGE := PropModels.ORANGE
	const GRAPHITE := PropModels.GRAPHITE
	var dark := _mat("graphite", GRAPHITE, 0.0, 0.6)
	# Plinth + a chunky rounded "snack factory" body (lofted front to back).
	_mesh(self, box(Vector3(3.4, 0.35, 2.6)), dark, Vector3(0, 0.18, 0))
	var body := _loft("fab_body", [[-1.25, 2.7, 2.1, 1.4, 4.5], [-1.1, 3.0, 2.4, 1.4, 4.5],
		[1.1, 3.0, 2.4, 1.4, 4.5], [1.25, 2.7, 2.1, 1.4, 4.5]],
		func(_z: float, _y: float, _x: float) -> Color: return CREAM)
	_mesh(self, body, _painted(), Vector3.ZERO)
	# Orange roof panel + graphite skirt as real trim (crisp edges).
	_mesh(self, box(Vector3(2.0, 0.12, 1.7)), _mat("orange", ORANGE), Vector3(0, 2.62, 0))
	_mesh(self, box(Vector3(2.9, 0.3, 2.36)), dark, Vector3(0, 0.5, 0))
	# Rounded roof hood + chimney with an orange cap.
	_upright(self, _vloft("fab_chim", [[2.4, 0.32], [3.2, 0.26], [3.45, 0.36], [3.6, 0.3]],
		func(z: float, _x: float, _y: float) -> Color: return ORANGE if z > 3.3 else GRAPHITE), Vector3(0.85, 0, 0.45))
	_mesh(self, box(Vector3(1.0, 0.35, 0.8)), dark, Vector3(-0.5, 2.85, 0.3))
	# Front: glowing porthole, output chute and hazard trim.
	_mesh(self, torus(0.42, 0.56), dark, Vector3(0.7, 1.45, -1.3), Vector3(PI / 2, 0, 0))
	_mesh(self, cyl(0.43, 0.43, 0.05), _mat("window", PropModels.CYAN, 2.2), Vector3(0.7, 1.45, -1.28), Vector3(PI / 2, 0, 0))
	_mesh(self, box(Vector3(1.0, 0.7, 0.5)), dark, Vector3(-0.75, 0.85, -1.35))
	_mesh(self, box(Vector3(0.9, 0.08, 0.7)), _mat("orange", ORANGE), Vector3(-0.75, 0.48, -1.5), Vector3(0.25, 0, 0))
	for i in 5:
		_mesh(self, box(Vector3(0.22, 0.12, 0.04)), _mat("orange", ORANGE) if i % 2 == 0 else dark, Vector3(-1.2 + i * 0.22, 0.32, -1.32))
	# Side gears (spin while crafting), with orange hubs.
	for i in 2:
		var g := _mesh(self, cyl(0.5, 0.5, 0.16, 10), _mat("gear", CREAM, 0.0, 0.9), Vector3(1.52, 1.1 + i * 0.85, -0.4 + i * 0.75), Vector3(0, 0, PI / 2))
		_mesh(g, cyl(0.16, 0.16, 0.22), _mat("orange", ORANGE), Vector3.ZERO)
		_gears.append(g)
	if not preview:
		_label = Label3D.new()
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.pixel_size = 0.006
		_label.font_size = 40
		_label.outline_size = 10
		_label.position = Vector3(0, 3.6, 0)
		add_child(_label)
		_light = OmniLight3D.new()
		_light.light_color = Color(0.4, 0.7, 1.0)
		_light.omni_range = 6.0
		_light.position = Vector3(0, 2.8, -1.4)
		add_child(_light)


func _animate(delta: float) -> void:
	for i in _gears.size():
		if working:
			_gears[i].rotate_object_local(Vector3.UP, delta * (4.0 if i == 0 else -4.0))
	if _label:
		_label.text = ("Crafting %s  %d%%" % [recipe, int(progress * 100.0)]) if working and recipe != "" else "Fabricator: waiting for materials"
		_light.light_energy = 2.0 if working else 0.2
