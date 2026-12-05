class_name AsteroidBelt
extends Node3D
## Decorative asteroid belt + a halo of near-orbit debris: thousands of rocks in
## two MultiMeshes. Pure visuals: no physics, no networking, fixed seed so every
## player sees the same sky. The catchable asteroids are Rock bodies (World).

const BELT_SHADER := preload("res://shaders/belt_rock.gdshader")

## [count, inner radius, outer radius, thickness, min size, max size, spin rad/s, tilt x, tilt z]
## thickness < 0 = a spherical shell (rocks in every direction) instead of a flat band.
const RINGS: Array = [
	# Big rocks stay OUT of flying/tractor range (the real, catchable asteroids
	# orbit at 170-250 m); anything near you is dust-sized so it never looks catchable.
	[2400, 290.0, 440.0, 18.0, 1.5, 11.0, 0.003, 0.18, 0.0],  # outer belt behind the real one
	[1400, 95.0, 140.0, 6.0, 0.1, 0.55, 0.011, 1.05, 0.35],   # dusty debris ring arcing over the spawn
	[700, 470.0, 680.0, -1.0, 3.0, 16.0, 0.002, 0.0, 0.0],    # sparse far field all around
]


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7777
	var count_scale := 0.5 if Settings.quality == Settings.Quality.LOW else 1.0
	for spec: Array in RINGS:
		add_child(_ring(spec, rng, count_scale))


func _ring(spec: Array, rng: RandomNumberGenerator, count_scale: float) -> Node3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 10
	mesh.rings = 5
	mesh.radius = 1.0
	mesh.height = 2.0
	var mat := ShaderMaterial.new()
	mat.shader = BELT_SHADER
	mat.set_shader_parameter("rock_color", Color(0.5, 0.46, 0.44))
	mat.set_shader_parameter("rock_color_b", Color(0.24, 0.21, 0.24))
	mat.set_shader_parameter("bumpiness", 0.3)
	mat.set_shader_parameter("speck_amount", 0.4)
	mesh.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = int(int(spec[0]) * count_scale)
	for i in mm.instance_count:
		# Denser toward the middle of the band.
		var t := (rng.randf() + rng.randf()) * 0.5
		var r := lerpf(spec[1], spec[2], t)
		var a := rng.randf() * TAU
		var y := rng.randfn(0.0, float(spec[3]) * 0.4)
		var pos := Vector3(cos(a) * r, y, sin(a) * r)
		if float(spec[3]) < 0.0:
			pos = Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized() * r
		var size := lerpf(spec[4], spec[5], pow(rng.randf(), 3.0))
		var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU))
		b = b.scaled(Vector3(size, size * rng.randf_range(0.6, 1.0), size * rng.randf_range(0.7, 1.1)))
		mm.set_instance_transform(i, Transform3D(b, pos))
		mm.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("spin", spec[6])
	# Each ring spins about its own tilted axis: wrap it in a tilted pivot.
	var pivot := Node3D.new()
	pivot.rotation = Vector3(spec[7], 0.0, spec[8])
	pivot.add_child(mmi)
	pivot.set_meta("ring", mmi)
	return pivot


func _process(delta: float) -> void:
	for c in get_children():
		var ring := c.get_meta("ring") as Node3D
		ring.rotate_y(float(ring.get_meta("spin")) * delta)
