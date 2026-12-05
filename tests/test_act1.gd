extends TestCase
## Integration: the whole Act 1 loop in a solo world.

func _world() -> World:
	Net.prepare_solo()
	var w := spawn("res://scenes/world.tscn") as World
	for i in 5:
		await tree.process_frame
	return w


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


func test_drilling_with_the_tool_digs_smoothly_and_makes_rocks() -> void:
	var w: World = await _world()
	var p := w.players.get_child(0) as Player
	# Stand away from the foundation and look at the ground.
	p.global_position = w.planet.surface_point(Vector3(0.45, 1, 0.2), 1.0)
	await _frames(20)
	p.look_pitch = -1.3
	var down := -p.global_position.normalized()
	var before := w.planet.removed_volume
	Input.action_press("tool_primary")
	await _frames(300)
	Input.action_release("tool_primary")
	await _frames(5)
	assert_true(w.planet.removed_volume > before + 10.0, "dug a hole (%f m3)" % w.planet.removed_volume)
	assert_true(w.rocks.get_child_count() >= 1, "rocks spawned: %d" % w.rocks.get_child_count())
	Net.end_session()


func test_foundation_and_core_cannot_be_dug() -> void:
	var w: World = await _world()
	var pole := w.planet.surface_point(Vector3.UP, -0.5)
	assert_true(w.planet.is_foundation_point(pole), "pole is foundation")
	assert_near(w.planet.dig(pole, 2.0), 0.0, 0.001, "foundation is indestructible")
	var deep := w.planet.surface_point(Vector3(1, 0, 0), -(w.planet.radius - w.planet.core_radius()) - 0.5)
	assert_true(not w.planet.is_diggable(deep), "exotic core is off limits")
	assert_true(w.planet.dig(w.planet.surface_point(Vector3(1, 0.2, 0), -0.5), 2.0) > 5.0, "normal ground digs")
	Net.end_session()


func test_rocks_feed_compressor_and_it_collapses_into_a_hole() -> void:
	var w: World = await _world()
	var c := w.compressor
	c.mass_fed = c.target_mass - 0.5
	w.spawn_rocks(c.intake_point() + Vector3(0, 3, 0), Vector3.UP, 0, 4)
	await _frames(120)
	assert_true(c.state != Compressor.State.CHARGING, "collapse started (mass %f / %f)" % [c.mass_fed, c.target_mass])
	var t := 0
	while not w.hole.active and t < 600:
		await tree.process_frame
		t += 1
	assert_true(w.hole.active, "black hole formed")
	assert_true(w.hole.global_position.distance_to(c.intake_point()) > 10.0, "hovering above the compressor")
	Net.end_session()


func test_hole_eats_rocks_and_evaporates_then_pops() -> void:
	var w: World = await _world()
	w._activate_hole(w.compressor.intake_point() + Vector3(0, 22, 0), 0.5)
	var m0 := w.hole.mass
	w.spawn_rocks(w.hole.global_position + Vector3(0, 0.5, 0), Vector3.UP, 1, 4)
	await _frames(60)
	assert_true(w.hole.mass > m0 - 0.01, "fed (%f -> %f)" % [m0, w.hole.mass])
	# Starve it.
	w.hole.mass = Balance.POP_MASS + 0.0005
	await _frames(30)
	assert_true(not w.hole.active, "popped")
	assert_eq(w.compressor.state, Compressor.State.CHARGING, "compressor recharging")
	assert_true(w.compressor.mass_fed > 0.0, "refund kept")
	Net.end_session()


func test_evaporation_is_faster_for_small_holes() -> void:
	assert_true(absf(Balance.evaporation_rate(0.3)) > absf(Balance.evaporation_rate(1.0)) * 5.0)


func test_pocketing_rocks_fills_team_inventory() -> void:
	var w: World = await _world()
	var p := w.players.get_child(0) as Player
	w.spawn_rocks(p.global_position + Vector3(0, 3, 0), Vector3.UP, 1, 4)
	await _frames(2)
	var r := w.rocks.get_child(0) as Rock
	w.request_pocket(String(r.name))
	await _frames(2)
	assert_true(w.inventory.metal > 0, "mantle rock gives metal (%d)" % w.inventory.metal)
	assert_true(w.inventory.spend({"metal": 1}), "can spend")
	assert_true(not w.inventory.spend({"crystal": 99}), "can't overspend")
	Net.end_session()


func test_big_hole_tears_ground_off_the_planet() -> void:
	var w: World = await _world()
	w._activate_hole(w.compressor.intake_point() + Vector3(0, 22, 0), 2.0)
	w.hole.evaporates = false
	var before := w.planet.removed_volume
	await _frames(300)
	assert_true(w.planet.removed_volume > before, "tidal stripping (%f m3)" % w.planet.removed_volume)
	Net.end_session()


func test_quake_rips_ground_and_gravity_weakens() -> void:
	var w: World = await _world()
	var g0 := w.planet.surface_gravity
	var before := w.planet.removed_volume
	w._quake()
	await _frames(2)
	assert_true(w.planet.removed_volume - before > 300.0, "quake ripped out ground (%f m3)" % w.planet.removed_volume)
	assert_true(w.planet.surface_gravity < g0, "gravity weaker")
	assert_true(w.quake_done, "milestone recorded")
	Net.end_session()


func test_ore_deposits_are_deterministic_and_dig_out_as_ore() -> void:
	var a := OreDeposits.generate(60.0, Vector3.UP)
	var b := OreDeposits.generate(60.0, Vector3.UP)
	assert_true(a.list.size() >= 30, "plenty of deposits (%d)" % a.list.size())
	assert_eq(a.list.size(), b.list.size(), "same count on every peer")
	assert_true((a.list[0]["pos"] as Vector3).is_equal_approx(b.list[0]["pos"]), "same positions on every peer")
	var w: World = await _world()
	var dep: Dictionary = {}
	for d: Dictionary in w.planet.ores.list:
		if d["ore"] == "copper":
			dep = d
			break
	assert_true(not dep.is_empty(), "there is copper")
	var c: Vector3 = w.planet.to_global(dep["pos"])
	assert_eq(w.planet.ore_at(c), "copper", "center reads as copper")
	var before := w.rocks.get_child_count()
	for i in 6:
		w.planet.dig(c + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)), 1.6)
	await _frames(3)
	var ore_rocks := 0
	for n: Node in w.rocks.get_children():
		if (n as Rock).ore == "copper":
			ore_rocks += 1
	assert_true(ore_rocks >= 1, "digging a deposit spits copper chunks (%d, rocks %d -> %d)" % [ore_rocks, before, w.rocks.get_child_count()])
	for n: Node in w.rocks.get_children():
		if (n as Rock).ore == "copper":
			(w.players.get_child(0) as Player).global_position = (n as Rock).global_position + Vector3(0, 1, 0)
			w.request_pocket(String(n.name))
			break
	await _frames(2)
	assert_true(w.inventory.copper > 0, "pocketing copper ore adds copper (%d)" % w.inventory.copper)
	Net.end_session()
