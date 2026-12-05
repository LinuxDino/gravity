extends TestCase
## Project-level smoke tests.

func test_main_scene_loads() -> void:
	var main := spawn("res://scenes/black_hole_showcase.tscn")
	assert_true(main.get_node_or_null("BlackHole") is BlackHole, "BlackHole node")
	assert_true(main.get_node_or_null("CameraRig/Camera3D") is Camera3D, "camera")
	var field := main.get_node("AsteroidField") as AsteroidField
	assert_eq(field.asteroids.size(), field.count, "asteroid count")


func test_input_actions_registered() -> void:
	InputSetup.register_actions()
	for action: String in InputSetup.default_bindings():
		assert_true(InputMap.has_action(action), action)
		assert_true(InputMap.action_get_events(action).size() > 0, action + " has events")


func test_controller_bindings_exist() -> void:
	InputSetup.register_actions()
	var has_joy := false
	for ev in InputMap.action_get_events("look_left"):
		if ev is InputEventJoypadMotion:
			has_joy = true
	assert_true(has_joy, "look_left has a stick binding")


func test_shaders_load() -> void:
	for path in [
		"res://shaders/black_hole_lensing.gdshader",
		"res://shaders/starfield_sky.gdshader",
		"res://shaders/asteroid.gdshader",
		"res://shaders/trail_particle.gdshader",
	]:
		var sh := load(path) as Shader
		assert_true(sh != null and sh.code.length() > 0, path)


func test_quality_presets() -> void:
	var old: int = Settings.quality
	Settings.quality = Settings.Quality.LOW
	assert_eq(Settings.lensing_steps(), 48)
	Settings.cycle_quality()
	assert_eq(Settings.quality, Settings.Quality.MEDIUM)
	Settings.quality = 99
	assert_eq(Settings.quality, Settings.Quality.HIGH, "clamped")
	Settings.quality = old


## Every script must parse (an autoload with a parse error fails silently otherwise).
func test_all_scripts_parse() -> void:
	var dirs: Array[String] = ["res://scripts", "res://tools", "res://tests"]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			dirs.append(dir.path_join(sub))
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var script := load(dir.path_join(f)) as GDScript
				assert_true(script != null and script.can_instantiate(), dir.path_join(f))


func test_autoloads_present() -> void:
	for n in ["Settings", "InputSetup", "Net", "AudioDirector", "Profile"]:
		assert_true(tree.root.has_node(n), n)
