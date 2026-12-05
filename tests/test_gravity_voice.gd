extends TestCase

func test_planet_gravity_points_down_with_surface_strength() -> void:
	var g := Gravity.point_mass(Vector3.ZERO, Vector3(0, 60, 0), 60.0, 12.0)
	assert_near(g.length(), 12.0, 0.001)
	assert_true(g.normalized().dot(Vector3.DOWN) > 0.999, "points to center")
	var far := Gravity.point_mass(Vector3.ZERO, Vector3(0, 120, 0), 60.0, 12.0)
	assert_near(far.length(), 3.0, 0.001, "inverse square")


func test_black_hole_time_dilation_matches_physics() -> void:
	var hole := spawn("res://scenes/black_hole.tscn") as BlackHole
	var rs := hole.horizon_radius
	assert_near(hole.time_dilation(Vector3(rs * 2.0, 0, 0)), 0.7071, 0.001, "2 rs")
	assert_near(hole.time_dilation(Vector3(rs * 10.0, 0, 0)), 0.9487, 0.001, "10 rs")
	assert_near(hole.time_dilation(Vector3(rs * 0.5, 0, 0)), 0.0, 0.001, "inside")


func test_black_hole_pull_grows_closer() -> void:
	var hole := spawn("res://scenes/black_hole.tscn") as BlackHole
	var near := hole.gravity_at(Vector3(6, 0, 0)).length()
	var far := hole.gravity_at(Vector3(30, 0, 0)).length()
	assert_true(near > far, "stronger closer")
	assert_true(hole.gravity_at(Vector3(30, 0, 0)).x < 0.0, "pulls toward hole")
	assert_true(near <= hole.max_pull + 0.001, "capped")


func test_pcm_roundtrip() -> void:
	var s := PackedFloat32Array([0.0, 0.5, -0.5, 0.99, -1.0])
	var frames := VoiceCodec.decode_pcm16(VoiceCodec.encode_pcm16(s))
	assert_eq(frames.size(), s.size())
	for i in s.size():
		assert_near(frames[i].x, s[i], 0.001)


func test_resample_48k_to_16k() -> void:
	var f := PackedVector2Array()
	f.resize(4800)
	var out := VoiceCodec.downmix_resample(f, 48000.0)
	assert_eq(out.size(), 1600)


func test_dilation_pitch() -> void:
	assert_near(VoiceCodec.dilation_pitch(1.0, 1.0), 1.0)
	assert_true(VoiceCodec.dilation_pitch(0.7, 1.0) < 0.7, "slower near the hole, exaggerated")
	assert_near(VoiceCodec.dilation_pitch(0.0, 1.0), 0.35, 0.001, "clamped low")
	assert_near(VoiceCodec.dilation_pitch(1.0, 0.3), 1.6, 0.001, "clamped high")
