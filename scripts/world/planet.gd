class_name Planet
extends StaticBody3D
## A small round planet with its own gravity. Scatters some boulders so you
## can feel the curvature and movement. (Destruction comes in M3.)

const ROCK_SHADER := preload("res://shaders/asteroid.gdshader")

@export var radius: float = 60.0
@export var surface_gravity: float = 12.0
@export var boulder_count: int = 70
@export var rng_seed: int = 7


func _ready() -> void:
	add_to_group(Gravity.GROUP)
	_scatter_boulders()


func gravity_at(world_pos: Vector3) -> Vector3:
	return Gravity.point_mass(global_position, world_pos, radius, surface_gravity)


func surface_point(dir: Vector3, height: float = 0.0) -> Vector3:
	return global_position + dir.normalized() * (radius + height)


func _scatter_boulders() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var mat := ShaderMaterial.new()
	mat.shader = ROCK_SHADER
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	for i in boulder_count:
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if dir.y > 0.985:
			continue # keep the landing zone clear
		var size := rng.randf_range(0.6, 3.2)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = dir * (radius + size * 0.3)
		mi.scale = Vector3.ONE * size
		mi.set_instance_shader_parameter("seed", rng.randf() * 100.0)
		add_child(mi)
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = size * 0.85
		cs.shape = sh
		cs.position = mi.position
		add_child(cs)
