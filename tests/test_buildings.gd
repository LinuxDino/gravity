extends TestCase
## Tier-1 automation: build, mine, magnet, cannon, sinking.

func _world() -> World:
	Net.prepare_solo()
	var w := spawn("res://scenes/world.tscn") as World
	for i in 5:
		await tree.process_frame
	w.inventory.from_dict({"rock": 500, "metal": 500, "crystal": 500})
	return w


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


## A buildable ground point near the player, away from the foundation.
func _tile_near(w: World, dir: Vector3) -> Vector3:
	return w.ground_point(dir)


func _place(w: World, type: String, tile: Vector3) -> Building:
	var p := w.players.get_child(0) as Player
	p.global_position = tile + p.global_position.normalized() * 3.0
	assert_eq(w.build_problem(type, tile, p.global_position), "", "can build " + type)
	var before := w.buildings.get_child_count()
	w.request_build(type, tile)
	await _frames(2)
	assert_eq(w.buildings.get_child_count(), before + 1, type + " spawned")
	return w.buildings.get_child(w.buildings.get_child_count() - 1) as Building


func test_cannot_build_on_foundation_or_without_money() -> void:
	var w: World = await _world()
	var p := w.players.get_child(0) as Player
	var found := w.planet.surface_point(Vector3(0.03, 1, 0))
	assert_true(w.build_problem("miner", found, p.global_position) != "", "foundation blocked")
	w.inventory.from_dict({})
	var t := _tile_near(w, Vector3(0.3, 1, 0.3))
	p.global_position = t
	assert_eq(w.build_problem("miner", t, p.global_position), "Not enough resources")
	Net.end_session()


func test_auto_miner_digs_a_shaft_and_sinks() -> void:
	var w: World = await _world()
	var tile := _tile_near(w, Vector3(0.5, 1, -0.3))
	var m: Building = await _place(w, "miner", tile)
	var r0 := m.global_position.length()
	await _frames(60 * 8)
	assert_true(w.planet.removed_volume > 20.0, "miner dug (%f m3)" % w.planet.removed_volume)
	assert_true(w.rocks.get_child_count() > 0, "rocks produced")
	assert_true(m.global_position.length() < r0 - 1.0, "sank into its shaft (%f -> %f)" % [r0, m.global_position.length()])
	Net.end_session()


func test_cannon_fires_rocks_into_the_hole() -> void:
	var w: World = await _world()
	var tile := _tile_near(w, Vector3(0.25, 1, 0.25))
	var c := await _place(w, "cannon", tile) as SnackCannon
	w._activate_hole(w.compressor.intake_point() + Vector3(0, 22, 0), 0.8)
	await _frames(5)
	var m0 := w.hole.mass
	for i in 3:
		w.spawn_rocks(c.intake_point() + Vector3(0, 0.3, 0), Vector3.UP, 0, 4)
	# Drop them straight into the hopper.
	for r: Node in w.rocks.get_children():
		(r as Rock).global_position = c.intake_point()
		(r as Rock).linear_velocity = Vector3.ZERO
	await _frames(240)
	assert_true(w.hole.mass > m0, "hole grew from cannon shots (%f -> %f)" % [m0, w.hole.mass])
	Net.end_session()


func test_magnet_pulls_rocks_to_cannon() -> void:
	var w: World = await _world()
	var c := await _place(w, "cannon", _tile_near(w, Vector3(0.35, 1, 0.0))) as SnackCannon
	var mg := await _place(w, "magnet", _tile_near(w, Vector3(0.35, 1, 0.12)))
	w.compressor.state = Compressor.State.DONE # nothing to fire at: rocks pile up at the hopper
	w.spawn_rocks(mg.global_position + mg.surface_up() * 3.0 + Vector3(2, 0, 0), mg.surface_up(), 0, 4)
	await _frames(3)
	var r := w.rocks.get_child(0) as Rock
	var d0 := r.global_position.distance_to(c.intake_point())
	await _frames(180)
	assert_true(is_instance_valid(r) and r.global_position.distance_to(c.intake_point()) < d0, "rock moved toward the cannon")
	Net.end_session()


func test_workbench_crafts_near_a_bench_and_respects_skill_locks() -> void:
	Net.prepare_solo()
	var w := spawn("res://scenes/world.tscn") as World
	for i in 5:
		await tree.process_frame
	var p := w.players.get_child(0) as Player
	w.inventory.from_dict({"rock": 50, "metal": 20, "copper": 4, "gold": 10, "crystal": 10, "circuit": 1})
	# Far from any bench: refused.
	w.request_craft("wire")
	assert_eq(w.inventory.wire, 0, "no bench, no crafting")
	var spot := w.ground_point(Vector3(0.3, 1, 0.3))
	p.global_position = spot + spot.normalized() * 1.5
	w.request_build("workbench", w.ground_point(Vector3(0.3, 1, 0.35)))
	for i in 3:
		await tree.physics_frame
	assert_true(w.buildings.get_child_count() >= 1, "bench built")
	w.request_craft("wire")
	assert_eq(w.inventory.wire, 3, "2 copper -> 3 wire")
	assert_eq(w.inventory.copper, 2, "copper spent")
	w.request_craft("research")
	assert_eq(w.inventory.research, 1, "gold -> research data")
	w.request_craft("research_bulk")
	assert_eq(w.inventory.research, 1, "bulk research is locked without Lab Rat")
	w.inventory.add("research", 1)
	w.request_upgrade("lab_rat")
	assert_true(w.upgrades.has_skill("lab_rat"), "bought Lab Rat")
	w.request_craft("research_bulk")
	assert_true(w.inventory.research >= 3, "bulk research now works (%d)" % w.inventory.research)
	assert_true(w.upgrades.stat("crafted") >= 3, "craft counter (%d)" % w.upgrades.stat("crafted"))
	Net.end_session()


func test_conveyor_carries_a_rock_into_a_cannon_hopper() -> void:
	Net.prepare_solo()
	var w := spawn("res://scenes/world.tscn") as World
	for i in 5:
		await tree.process_frame
	var p := w.players.get_child(0) as Player
	w.inventory.from_dict({"rock": 200, "metal": 50, "wire": 10})
	var spot := w.ground_point(Vector3(0.35, 1, 0.1))
	p.global_position = spot + spot.normalized() * 1.5
	w.request_build("cannon", w.ground_point(Vector3(0.35, 1, 0.22)))
	for i in 3:
		await tree.physics_frame
	var cannon: SnackCannon = null
	for b: Node in w.buildings.get_children():
		if b is SnackCannon:
			cannon = b
	assert_true(cannon != null, "cannon built")
	var end := cannon.belt_port(true)
	var up := end.normalized()
	var side := up.cross(Vector3.RIGHT).normalized()
	var start := end - side * 6.0
	start = w.ground_point(start.normalized()) + up * 0.6
	assert_eq(w.belt_problem(start, end, p.global_position), "", "belt placement ok")
	w.request_belt(start, end)
	for i in 3:
		await tree.physics_frame
	var belt: Conveyor = null
	for b: Node in w.buildings.get_children():
		if b is Conveyor:
			belt = b
	assert_true(belt != null, "belt built")
	assert_true(belt.length() > 5.0, "belt is long (%f)" % belt.length())
	w.spawn_rocks(start + up * 0.8, up, 0, 1)
	await tree.physics_frame
	var r := w.rocks.get_child(w.rocks.get_child_count() - 1) as Rock
	r.linear_velocity = Vector3.ZERO
	var fired := false
	var best := INF
	for i in 400:
		await tree.physics_frame
		if not is_instance_valid(r):
			break
		best = minf(best, r.global_position.distance_to(cannon.intake_point()))
		if int(r.get_meta("launched_until", 0)) > 0 and r.global_position.distance_to(start) > 4.0:
			fired = true
			break
	assert_true(best < Balance.CANNON_INTAKE + 0.5, "rock reached the hopper (closest %.2f m)" % best)
	assert_true(fired, "the cannon (or belt end) launched it")
	Net.end_session()


func test_miner_to_belt_to_cannon_feeds_the_compressor() -> void:
	Net.prepare_solo()
	var w := spawn("res://scenes/world.tscn") as World
	for i in 5:
		await tree.process_frame
	var p := w.players.get_child(0) as Player
	w.inventory.from_dict({"rock": 300, "metal": 80, "wire": 20})
	var spot := w.ground_point(Vector3(0.38, 1, 0.16))
	p.global_position = spot + spot.normalized() * 1.5
	w.request_build("cannon", w.ground_point(Vector3(0.35, 1, 0.24)))
	w.request_build("miner", w.ground_point(Vector3(0.41, 1, 0.14)))
	for i in 3:
		await tree.physics_frame
	var cannon: SnackCannon = null
	var miner: AutoMiner = null
	for b: Node in w.buildings.get_children():
		if b is SnackCannon:
			cannon = b
		elif b is AutoMiner:
			miner = b
	assert_true(cannon != null and miner != null, "cannon + miner built")
	# Let the miner sink a bit first (the port must stay at the surface).
	for i in 60:
		await tree.physics_frame
	var start := miner.belt_port(false)
	var end := cannon.belt_port(true)
	var surf := (w.ground_point(start.normalized()) - w.planet.global_position).length()
	assert_true(absf((start - w.planet.global_position).length() - surf - 0.6) < 0.3, "port sits on the surface")
	assert_eq(w.belt_problem(start, end, p.global_position), "", "belt from miner to cannon is placeable (len %.1f)" % start.distance_to(end))
	w.request_belt(start, end)
	var fed0 := w.compressor.mass_fed
	for i in 900:
		await tree.physics_frame
		if w.compressor.mass_fed > fed0:
			break
	assert_true(w.compressor.mass_fed > fed0, "miner rocks rode the belt, the cannon fired them into the core (%.2f)" % w.compressor.mass_fed)
	Net.end_session()


func test_removing_a_machine_refunds_half_and_protects_story_buildings() -> void:
	Net.prepare_solo()
	var w := spawn("res://scenes/world.tscn") as World
	for i in 5:
		await tree.process_frame
	var p := w.players.get_child(0) as Player
	w.inventory.from_dict({"rock": 100, "metal": 60})
	var spot := w.ground_point(Vector3(0.3, 1, 0.3))
	p.global_position = spot + spot.normalized() * 1.5
	w.request_build("workbench", w.ground_point(Vector3(0.3, 1, 0.36)))
	w.request_build("launchpad", w.ground_point(Vector3(0.22, 1, 0.42)))
	for i in 3:
		await tree.physics_frame
	var bench: Building = null
	var pad: Building = null
	for b: Node in w.buildings.get_children():
		if b is Workbench:
			bench = b
		elif b is LaunchPad:
			pad = b
	assert_true(bench != null and pad != null, "built both")
	var rock_before := w.inventory.rock
	w.request_demolish(String(bench.name))
	await tree.physics_frame
	assert_true(not is_instance_valid(bench) or bench.is_queued_for_deletion(), "bench removed")
	assert_eq(w.inventory.rock, rock_before + 5, "half the rock back (10 -> 5)")
	w.request_demolish(String(pad.name))
	await tree.physics_frame
	assert_true(is_instance_valid(pad) and not pad.is_queued_for_deletion(), "launch pad can't be removed")
	Net.end_session()
