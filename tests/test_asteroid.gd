extends TestCase

func _make() -> Array:
	var hole := spawn("res://scenes/black_hole.tscn") as BlackHole
	var a := (load("res://scenes/asteroid.tscn") as PackedScene).instantiate() as Asteroid
	a.setup(hole, 42, false)
	tree.root.add_child(a)
	_spawned.append(a)
	a.set_physics_process(false)
	return [hole, a]


func test_spiral_in_and_get_swallowed() -> void:
	var parts := _make()
	var hole: BlackHole = parts[0]
	var a: Asteroid = parts[1]
	var start := a.orbit_radius
	var eaten := [false]
	a.swallowed.connect(func(_x: Asteroid) -> void: eaten[0] = true)
	var fed := [false]
	hole.fed.connect(func(_m: float) -> void: fed[0] = true)
	a.simulate(1.0)
	assert_true(a.orbit_radius < start, "radius shrinks")
	for i in 3000: # up to 5 minutes at 10 Hz
		a.simulate(0.1)
		if eaten[0]:
			break
	assert_true(eaten[0], "eventually swallowed")
	assert_true(fed[0], "black hole was fed")
	assert_true(a.orbit_radius > hole.horizon_radius * 10.0, "respawned far out")


func test_heats_up_near_hole() -> void:
	var parts := _make()
	var hole: BlackHole = parts[0]
	var a: Asteroid = parts[1]
	a.simulate(0.0)
	assert_near(a.heat, 0.0, 0.001, "cold far away")
	a.orbit_radius = hole.horizon_radius * 2.5
	a.simulate(0.0)
	assert_true(a.heat > 0.8, "hot near the hole")


func test_deterministic_with_seed() -> void:
	var p1 := _make()
	var p2 := _make()
	var a1: Asteroid = p1[1]
	var a2: Asteroid = p2[1]
	assert_near(a1.orbit_radius, a2.orbit_radius)
	assert_near(a1.angle, a2.angle)
