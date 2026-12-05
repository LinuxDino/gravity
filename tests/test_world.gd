extends TestCase

func test_solo_world_spawns_local_player_that_lands() -> void:
	Net.prepare_solo()
	var world := spawn("res://scenes/world.tscn") as World
	for i in 5:
		await tree.process_frame
	assert_eq(world.players.get_child_count(), 1, "one player")
	var p := world.players.get_child(0) as Player
	assert_true(p.is_local(), "local")
	p.global_position = world.planet.surface_point(Vector3(0.3, 1, 0), 4.0)
	for i in 120:
		await tree.physics_frame
	var alt := p.global_position.length() - world.planet.radius
	assert_true(alt < 1.0 and alt > -0.5, "standing on the surface (altitude %f)" % alt)
	assert_true(p.is_on_floor(), "on floor")
	assert_true(p.global_transform.basis.y.dot(p.global_position.normalized()) > 0.95, "upright on the sphere")
	Net.end_session()


func test_horizon_respawns_player() -> void:
	Net.prepare_solo()
	var world := spawn("res://scenes/world.tscn") as World
	for i in 5:
		await tree.process_frame
	var p := world.players.get_child(0) as Player
	var hole := world.get_node("BlackHole") as BlackHole
	hole.active = true
	var got := [false]
	p.spaghettified.connect(func(_x: Player) -> void: got[0] = true)
	p.global_position = hole.global_position + Vector3(0.5, 0, 0)
	await tree.physics_frame
	await tree.physics_frame
	await tree.physics_frame
	assert_true(p.spaghetti, "being stretched")
	var t := 0
	while not got[0] and t < 400:
		await tree.process_frame
		t += 1
	assert_true(got[0], "spaghettified")
	assert_true(p.global_position.distance_to(p.spawn_point) < 1.0, "back at spawn")
	Net.end_session()
