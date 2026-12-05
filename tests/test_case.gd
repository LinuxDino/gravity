class_name TestCase
extends RefCounted
## Base class for headless tests. Methods named test_* are run by run_tests.gd.

var tree: SceneTree
var failures: Array[String] = []
var _current: String = ""
var _spawned: Array[Node] = []


func assert_true(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("%s: expected true. %s" % [_current, msg])


func assert_eq(a: Variant, b: Variant, msg: String = "") -> void:
	if a != b:
		failures.append("%s: expected %s == %s. %s" % [_current, str(a), str(b), msg])


func assert_near(a: float, b: float, eps: float = 0.0001, msg: String = "") -> void:
	if absf(a - b) > eps:
		failures.append("%s: expected %f ~= %f. %s" % [_current, a, b, msg])


## Instantiate a scene and add it to the tree so _ready runs.
func spawn(path: String) -> Node:
	var scene := load(path) as PackedScene
	var node := scene.instantiate()
	tree.root.add_child(node)
	_spawned.append(node)
	return node


func cleanup() -> void:
	for n in _spawned:
		if is_instance_valid(n):
			n.queue_free()
	_spawned.clear()
