extends TestCase
## Act 5-6: drones, deliveries, merger, overload, Big Bang + New Universe+.

func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


func _world() -> World:
	Net.prepare_solo()
	var w := spawn("res://scenes/world.tscn") as World
	await _frames(5)
	w.inventory.from_dict({"rock": 900, "metal": 900, "crystal": 900, "plate": 900, "circuit": 900, "thruster": 900, "energy": 900})
	w._activate_hole(w.compressor.intake_point() + Vector3(0, 40, 0), 3.0)
	w.hole.evaporates = false
	w.planet_goal_done = true
	w.dyson.segments = Balance.DYSON_GOAL
	w.dyson_done = true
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


func test_drones_tow_rocks_into_the_hole() -> void:
	var w: World = await _world()
	var t := _tile_near(w, Vector3(0.4, 1, 0.3))
	(w.players.get_child(0) as Player).global_position = w.planet.to_global(w.planet.tile_top(t)) * 1.05
	w.request_build("dronebay", t)
	await _frames(2)
	# A loose rock out in space.
	w._spawn_space_rock(w.hole.global_position + Vector3(70, 0, 0), Vector3.ZERO, Rock.LAYER_ASTEROID, 20.0, 2.0)
	await _frames(2)
	var m0 := w.hole.mass
	var fed0 := w.galaxy_fed
	await _frames(60 * 10)
	assert_true(w.galaxy_fed > fed0, "drones delivered (galaxy fed %f)" % w.galaxy_fed)
	Net.end_session()


func test_delivery_arrives_and_rogue_hole_merges() -> void:
	var w: World = await _world()
	var m0 := w.hole.mass
	w.order_delivery("rogue_hole")
	await _frames(2)
	assert_eq(tree.get_nodes_in_group("deliveries").size(), 1, "incoming")
	var d := tree.get_nodes_in_group("deliveries")[0] as Rock
	d.global_position = w.hole.global_position + Vector3(30, 0, 0)
	await _frames(240)
	assert_eq(w.mergers, 1, "merged")
	assert_true(w.hole.mass > m0, "heavier after merger")
	Net.end_session()


func test_overload_then_big_bang_writes_new_universe() -> void:
	var w: World = await _world()
	w.galaxy_fed = Balance.GALAXY_GOAL
	await _frames(10)
	assert_true(w.overload_left > 0.0, "overloading")
	w.overload_left = 0.05
	await _frames(20)
	assert_true(w.ended, "big bang")
	var save := SaveGame.read()
	assert_eq(int(save.get("universe", 0)), 2, "next universe saved")
	assert_true(int((save.get("upgrades", {}) as Dictionary).get("mining", 0)) >= 1, "upgrade bonus")
	Net.end_session()
	SaveGame.delete()
