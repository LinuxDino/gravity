extends TestCase

func _frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


func test_save_and_load_roundtrip() -> void:
	Net.prepare_solo()
	var w := spawn("res://scenes/world.tscn") as World
	await _frames(5)
	w.inventory.from_dict({"rock": 77, "metal": 5, "crystal": 1, "copper": 9, "wire": 4, "research": 3, "gold": 2})
	w.upgrades.raise("mining")
	w.upgrades.raise("fast_belts")
	w.upgrades.add_stat("belts", 1)
	var ba := w.ground_point(Vector3(0.3, 1, 0.3)) * 1.01
	var bb := w.ground_point(Vector3(0.3, 1, 0.38)) * 1.01
	w._next_building_id += 1
	w.building_spawner.spawn({"id": w._next_building_id, "type": "belt", "pos": ba, "end": bb})
	var spot := w.planet.surface_point(Vector3(1, 0.3, 0.2), -0.5)
	w.planet.dig(spot, 2.5)
	w.planet.flush_now()
	var removed := w.planet.removed_volume
	w._activate_hole(Vector3(0, 90, 0), 1.25)
	w.compressor.state = Compressor.State.DONE
	var data := w.save_data()
	assert_true(SaveGame.write(data), "written")
	Net.end_session()
	w.queue_free()
	await _frames(3)

	Net.prepare_solo()
	Net.load_save = true
	var w2 := spawn("res://scenes/world.tscn") as World
	await _frames(8)
	assert_near(w2.planet.removed_volume, removed, 0.01, "removed volume restored")
	var hit := w2.planet.ground_hit(Vector3(1, 0.3, 0.2))
	assert_true(hit and (hit["position"] as Vector3).length() < w2.planet.radius - 1.0, "the hole is still there")
	assert_eq(w2.inventory.rock, 77, "inventory")
	assert_eq(w2.inventory.copper, 9, "copper")
	assert_eq(w2.inventory.wire, 4, "wire")
	assert_eq(w2.inventory.research, 3, "research")
	assert_eq(w2.upgrades.level("mining"), 1, "levelled skill")
	assert_true(w2.upgrades.has_skill("fast_belts"), "tree skill")
	assert_eq(w2.upgrades.stat("belts"), 1, "stats")
	var belt: Conveyor = null
	for n: Node in w2.buildings.get_children():
		if n is Conveyor:
			belt = n
	assert_true(belt != null, "belt restored")
	if belt:
		assert_true(belt.end_point.distance_to(bb) < 0.01 and belt.global_position.distance_to(ba) < 0.01, "belt ends restored")
	assert_true(w2.hole.active, "hole back")
	assert_near(w2.hole.mass, 1.25, 0.01, "hole mass")
	assert_eq(w2.compressor.state, Compressor.State.DONE, "compressor state")
	Net.end_session()
	SaveGame.delete()
