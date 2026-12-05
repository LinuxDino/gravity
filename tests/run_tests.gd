extends SceneTree
## Headless test runner.
##   godot --headless --path . -s res://tests/run_tests.gd
## Runs every test_*() method in res://tests/test_*.gd. Exit code 1 on failure.

const TEST_DIR := "res://tests"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.set_meta("no_space", true) # tests: no asteroid belt unless a test asks
	var files := DirAccess.get_files_at(TEST_DIR)
	var total := 0
	var failed := 0
	for file in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")) or file == "test_case.gd":
			continue
		var script := load(TEST_DIR.path_join(file)) as GDScript
		if script == null:
			printerr("FAIL  could not load ", file)
			failed += 1
			continue
		for m in script.get_script_method_list():
			var method: String = m["name"]
			if not method.begins_with("test_"):
				continue
			var t: TestCase = script.new()
			t.tree = self
			t._current = "%s::%s" % [file, method]
			await t.call(method) # works for both plain and async (await-ing) tests
			t.cleanup()
			await process_frame
			total += 1
			if t.failures.is_empty():
				print("PASS  ", t._current)
			else:
				failed += 1
				for f in t.failures:
					printerr("FAIL  ", f)
	print("\n%d tests, %d failed" % [total, failed])
	quit(1 if failed > 0 else 0)
