extends TestCase

func test_radius_follows_mass() -> void:
	var hole := spawn("res://scenes/black_hole.tscn") as BlackHole
	assert_near(hole.horizon_radius, BlackHole.RADIUS_PER_MASS)
	hole.mass = 3.0
	assert_near(hole.horizon_radius, 3.0 * BlackHole.RADIUS_PER_MASS)
	var sphere := (hole.get_node("Lensing") as MeshInstance3D).mesh as SphereMesh
	assert_near(sphere.radius, hole.influence_radius(), 0.001, "lens sphere matches")


func test_feed_adds_mass_and_signals() -> void:
	var hole := spawn("res://scenes/black_hole.tscn") as BlackHole
	var got := [0.0]
	hole.fed.connect(func(a: float) -> void: got[0] = a)
	hole.feed(0.5)
	assert_near(hole.mass, 1.5)
	assert_near(got[0], 0.5)


func test_distance_to_horizon() -> void:
	var hole := spawn("res://scenes/black_hole.tscn") as BlackHole
	assert_near(hole.distance_to_horizon(Vector3(10, 0, 0)), 10.0 - hole.horizon_radius)


func test_quality_sets_steps() -> void:
	var hole := spawn("res://scenes/black_hole.tscn") as BlackHole
	var mat := (hole.get_node("Lensing") as MeshInstance3D).material_override as ShaderMaterial
	var old: int = Settings.quality
	Settings.quality = Settings.Quality.LOW
	assert_eq(mat.get_shader_parameter("max_steps"), 48)
	Settings.quality = old
