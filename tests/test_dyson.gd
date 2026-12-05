extends TestCase
## Act 4: accretion, collectors, Dyson panels, energy-powered machines.

func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


func _world() -> World:
	Net.prepare_solo()
	var w := spawn("res://scenes/world.tscn") as World
	await _frames(5)
	w.inventory.from_dict({"rock": 900, "metal": 900, "crystal": 900, "plate": 900, "circuit": 900})
	w._activate_hole(w.compressor.intake_point() + Vector3(0, 30, 0), 1.5)
	w.hole.evaporates = false
	return w


func _tile_near(w: World, dir: Vector3) -> int:
	var target := w.planet.surface_point(dir)
	var best := -1
	var best_d := INF
	for id in w.planet.tile_count():
		if w.planet.tile_layer(id) == 0 and not w.planet.is_foundation(id):
			var d := w.planet.to_global(w.planet.tile_top(id)).distance_to(target)
			if d < best_d:
				best_d = d
				best = id
	return best


func _build(w: World, type: String, dir: Vector3) -> Building:
	var t := _tile_near(w, dir)
	var p := w.players.get_child(0) as Player
	p.global_position = w.planet.to_global(w.planet.tile_top(t)) * 1.05
	w.request_build(type, t)
	await _frames(2)
	return w.buildings.get_child(w.buildings.get_child_count() - 1) as Building


func test_feeding_raises_accretion() -> void:
	var w: World = await _world()
	for i in 4:
		w._on_tile_broken(0, 0, w.hole.global_position + Vector3(0, 0.3, 0), Vector3.UP)
	await _frames(40)
	assert_true(w.hole.accretion > 0.0, "accretion %f" % w.hole.accretion)
	Net.end_session()


func test_uplink_builds_dyson_panels_that_make_energy() -> void:
	var w: World = await _world()
	var up := await _build(w, "uplink", Vector3(0.35, 1, -0.25))
	assert_true(up is DysonUplink, "uplink built")
	assert_true(w.build_problem("uplink", _tile_near(w, Vector3(-0.35, 1, 0.3)), w.players.get_child(0).global_position) != "", "only one uplink")
	await _frames(60 * 6)
	assert_true(w.dyson.segments >= 2, "panels launched (%d)" % w.dyson.segments)
	await _frames(120)
	assert_true(w.inventory.energy > 0, "energy produced (%d)" % w.inventory.energy)
	assert_near(w.power_factor(), Balance.POWERED_BOOST, 0.001, "machines powered")
	Net.end_session()


func test_collector_needs_the_hole() -> void:
	var w: World = await _world()
	var c := await _build(w, "collector", Vector3(0.3, 1, 0.3)) as AccretionCollector
	await _frames(3)
	assert_true(c.working, "beaming energy")
	w.hole.active = false
	await _frames(3)
	assert_true(not c.working, "no hole, no energy")
	Net.end_session()


func test_dyson_goal_milestone() -> void:
	var w: World = await _world()
	w.dyson.segments = Balance.DYSON_GOAL
	await _frames(40)
	assert_true(w.dyson_done, "Dyson sphere online")
	Net.end_session()
