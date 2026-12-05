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


## A buildable crust tile near the player, away from the foundation.
func _tile_near(w: World, dir: Vector3) -> int:
	var target := w.planet.surface_point(dir)
	var best := -1
	var best_d := INF
	for id in w.planet.tile_count():
		if w.planet.tile_layer(id) != 0 or w.planet.is_foundation(id):
			continue
		var d := w.planet.to_global(w.planet.tile_top(id)).distance_to(target)
		if d < best_d:
			best_d = d
			best = id
	return best


func _place(w: World, type: String, tile: int) -> Building:
	var p := w.players.get_child(0) as Player
	p.global_position = w.planet.to_global(w.planet.tile_top(tile)) + p.global_position.normalized() * 3.0
	assert_eq(w.build_problem(type, tile, p.global_position), "", "can build " + type)
	var before := w.buildings.get_child_count()
	w.request_build(type, tile)
	await _frames(2)
	assert_eq(w.buildings.get_child_count(), before + 1, type + " spawned")
	return w.buildings.get_child(w.buildings.get_child_count() - 1) as Building


func test_cannot_build_on_foundation_or_without_money() -> void:
	var w: World = await _world()
	var p := w.players.get_child(0) as Player
	var found := -1
	for id in w.planet.tile_count():
		if w.planet.is_foundation(id):
			found = id
			break
	assert_true(w.build_problem("miner", found, p.global_position) != "", "foundation blocked")
	w.inventory.from_dict({})
	var t := _tile_near(w, Vector3(0.3, 1, 0.3))
	p.global_position = w.planet.to_global(w.planet.tile_top(t))
	assert_eq(w.build_problem("miner", t, p.global_position), "Not enough resources")
	Net.end_session()


func test_auto_miner_mines_and_sinks() -> void:
	var w: World = await _world()
	var tile := _tile_near(w, Vector3(0.5, 1, -0.3))
	var m: Building = await _place(w, "miner", tile)
	var before := w.planet.alive_count()
	await _frames(400)
	assert_true(w.planet.alive_count() < before, "miner broke tiles (%d -> %d)" % [before, w.planet.alive_count()])
	assert_true(w.rocks.get_child_count() > 0, "rocks produced")
	# Break its anchor: it must sink one layer.
	var anchor := m.anchor_tile
	w.planet.damage_tile(anchor, 999.0)
	await _frames(2)
	if is_instance_valid(m):
		assert_eq(w.planet.tile_layer(m.anchor_tile), w.planet.tile_layer(anchor) + 1, "sank a layer")
	Net.end_session()


func test_cannon_fires_rocks_into_the_hole() -> void:
	var w: World = await _world()
	var tile := _tile_near(w, Vector3(0.25, 1, 0.25))
	var c := await _place(w, "cannon", tile) as SnackCannon
	w._activate_hole(w.compressor.intake_point() + Vector3(0, 22, 0), 0.8)
	await _frames(5)
	var m0 := w.hole.mass
	for i in 3:
		w._on_tile_broken(0, 0, c.intake_point() + Vector3(0, 0.3, 0), Vector3.UP)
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
	w._on_tile_broken(0, 0, mg.global_position + mg.surface_up() * 3.0 + Vector3(2, 0, 0), mg.surface_up())
	await _frames(3)
	var r := w.rocks.get_child(0) as Rock
	var d0 := r.global_position.distance_to(c.intake_point())
	await _frames(180)
	assert_true(is_instance_valid(r) and r.global_position.distance_to(c.intake_point()) < d0, "rock moved toward the cannon")
	Net.end_session()
