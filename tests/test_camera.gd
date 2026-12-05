extends TestCase

func test_set_view_positions_camera() -> void:
	var main := spawn("res://scenes/black_hole_showcase.tscn")
	var rig := main.get_node("CameraRig") as OrbitCamera
	rig.set_view(0.0, 0.0, 50.0)
	var cam := rig.get_node("Camera3D") as Camera3D
	assert_near(cam.global_position.distance_to(Vector3.ZERO), 50.0, 0.01)


func test_distance_is_clamped() -> void:
	var main := spawn("res://scenes/black_hole_showcase.tscn")
	var rig := main.get_node("CameraRig") as OrbitCamera
	rig.set_view(0.0, 0.0, 99999.0)
	assert_near(rig.distance, rig.max_distance)
	rig.set_view(0.0, 3.0, 1.0)
	assert_near(rig.distance, rig.min_distance)
	assert_true(rig.pitch <= 1.5, "pitch clamped")
