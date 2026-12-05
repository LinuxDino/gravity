extends TestCase
## Act 3: fabricator, launch pad, the ship, boarding and flying.

func _world() -> World:
	Net.prepare_solo()
	var w := spawn("res://scenes/world.tscn") as World
	for i in 5:
		await tree.process_frame
	w.inventory.from_dict({"rock": 900, "metal": 900, "crystal": 900})
	return w


func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


func _tile_near(w: World, dir: Vector3) -> Vector3:
	return w.ground_point(dir)


func _build(w: World, type: String, dir: Vector3) -> Building:
	var t := _tile_near(w, dir)
	var p := w.players.get_child(0) as Player
	p.global_position = t + t.normalized() * 3.0
	w.request_build(type, t)
	await _frames(2)
	return w.buildings.get_child(w.buildings.get_child_count() - 1) as Building


func test_fabricator_crafts_parts_for_the_ship() -> void:
	var w: World = await _world()
	await _build(w, "fabricator", Vector3(0.4, 1, 0.4))
	await _frames(60 * 8)
	var parts := w.inventory.plate + w.inventory.circuit + w.inventory.thruster
	assert_true(parts > 0, "crafted something (%s)" % str(w.inventory.to_dict()))
	assert_eq(Fabricator.next_recipe(w.inventory, w) in ["thruster", "circuit", "plate"], true, "still needs parts")
	Net.end_session()


func test_launch_pad_builds_ship_then_board_and_fly() -> void:
	var w: World = await _world()
	var pad := await _build(w, "launchpad", Vector3(-0.45, 1, 0.3)) as LaunchPad
	w.inventory.from_dict({"plate": 99, "circuit": 99, "thruster": 99})
	var t := 0
	while not pad.complete and t < 1200:
		await tree.physics_frame
		t += 1
	assert_true(pad.complete, "pad finished (%f)" % pad.fraction())
	await _frames(3)
	assert_eq(w.ships.get_child_count(), 1, "ship spawned")
	var ship := w.ships.get_child(0) as Ship
	var p := w.players.get_child(0) as Player
	p.global_position = ship.global_position + Vector3(2, 0, 0)
	w.request_board()
	await _frames(3)
	assert_true(p.is_pilot(), "pilot seat")
	assert_eq(ship.pilot_id, p.peer_id, "ship knows its pilot")
	var start := ship.global_position
	Input.action_press("move_forward")
	await _frames(90)
	Input.action_release("move_forward")
	assert_true(ship.global_position.distance_to(start) > 3.0, "flew (%f m)" % ship.global_position.distance_to(start))
	assert_true(p.global_position.distance_to(ship.seat_transform(0).origin) < 0.5, "pilot rides along")
	w.request_unboard()
	await _frames(3)
	assert_true(p.vehicle == null, "left the ship")
	assert_eq(ship.pilot_id, 0, "no pilot")
	Net.end_session()


func test_asteroid_belt_orbits_and_moon_needs_teamwork() -> void:
	Engine.remove_meta("no_space")
	var w: World = await _world()
	Engine.set_meta("no_space", true)
	var space := tree.get_nodes_in_group("space_rocks")
	assert_eq(space.size(), Balance.BELT_COUNT + 1, "belt + moon")
	var a := space[0] as Rock
	var r0 := a.global_position.length()
	await _frames(120)
	var r1 := a.global_position.length()
	assert_true(absf(r1 - r0) < 8.0, "stays roughly in orbit (%f -> %f)" % [r0, r1])
	assert_true(a.linear_velocity.length() > 5.0, "moving")
	var moon: Rock = null
	for n: Node in space:
		if (n as Rock).layer == Rock.LAYER_MOON:
			moon = n
	assert_true(moon != null and moon.rock_mass >= 500.0, "a heavy moon")
	Net.end_session()


func test_upgrades_cost_and_level() -> void:
	var w: World = await _world()
	var lvl := w.upgrades.level("mining")
	var metal := w.inventory.metal
	w.request_upgrade("mining")
	await _frames(2)
	assert_eq(w.upgrades.level("mining"), lvl + 1, "leveled")
	assert_true(w.inventory.metal < metal, "paid")
	assert_true(w.upgrades.factor("mining") > 1.0, "faster mining")
	w.inventory.from_dict({})
	w.request_upgrade("mining")
	await _frames(2)
	assert_eq(w.upgrades.level("mining"), lvl + 1, "can't buy when broke")
	Net.end_session()


func test_cosmetics_apply_hat() -> void:
	var p := (load("res://scenes/player.tscn") as PackedScene).instantiate() as Player
	p.peer_id = 4242
	p.cosmetics = JSON.stringify({"color": 2, "visor": 1, "helmet": 1, "hat": 4})
	tree.root.add_child(p)
	_spawned.append(p)
	await _frames(1)
	assert_true(p.get_node_or_null("Avatar/Helmet/Hat") != null, "has a hat (crown)")
	p.cosmetics = JSON.stringify({"hat": 0})
	assert_true(p.get_node_or_null("Avatar/Helmet/Hat") == null, "hat removed")


func test_skill_tree_prerequisites_costs_and_achievement_checks() -> void:
	Net.prepare_solo()
	var w := spawn("res://scenes/world.tscn") as World
	for i in 5:
		await tree.process_frame
	w.inventory.from_dict({"research": 20, "copper": 40, "metal": 60, "crystal": 20, "rock": 50})
	assert_true(w.upgrades.blocker("prospector") != "", "Prospector needs Mining Beam first")
	w.request_upgrade("prospector")
	assert_true(not w.upgrades.has_skill("prospector"), "blocked purchase does nothing")
	w.request_upgrade("mining")
	assert_eq(w.upgrades.level("mining"), 1, "mining level 1")
	w.request_upgrade("prospector")
	assert_true(w.upgrades.has_skill("prospector"), "now Prospector unlocks")
	assert_near(w.upgrades.mult("prospector", 1.65), 1.65, 0.001, "effect multiplier active")
	assert_eq(w.upgrades.blocker("prospector"), "Maxed", "one-level skill is maxed")
	assert_eq(w.upgrades.stat("skills"), 2, "skill counter")
	# Saves keep the tree.
	var d := w.upgrades.to_dict()
	var u2 := Upgrades.new()
	u2.from_dict(d)
	assert_true(u2.has_skill("prospector") and u2.level("mining") == 1, "tree survives save/load")
	u2.free()
	# Achievement checks read the same state.
	var by_id := {}
	for a: Array in Achievements.list():
		by_id[a[0]] = a
	assert_true((by_id["book_smart"][4] as Callable).call(w), "Book Smart condition met")
	assert_true(not (by_id["galaxy_brain"][4] as Callable).call(w), "Galaxy Brain not yet")
	Net.end_session()
