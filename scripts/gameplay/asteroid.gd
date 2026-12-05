class_name Asteroid
extends Node3D
## A rock spiralling into the black hole on a scripted, decaying orbit.
## (Real physics/gravity arrives with the core loop in M3.)

signal swallowed(asteroid: Asteroid)

var black_hole: BlackHole
var orbit_radius: float = 40.0
var angle: float = 0.0
var inclination: float = 0.0
var node_angle: float = 0.0       ## orientation of the orbit plane
var inspiral_rate: float = 0.6    ## world units / s at r = 40
var size: float = 1.0
var spin_axis: Vector3 = Vector3.UP
var spin_speed: float = 1.0
var heat: float = 0.0

var _start_radius: float = 40.0
var _start_inclination: float = 0.0
var _rng := RandomNumberGenerator.new()

@onready var _mesh: MeshInstance3D = $Mesh
@onready var _trail: GPUParticles3D = $Trail


func setup(hole: BlackHole, rng_seed: int, spread: bool = true) -> void:
	black_hole = hole
	_rng.seed = rng_seed
	_randomize_orbit(spread)


func _ready() -> void:
	_mesh.set_instance_shader_parameter("seed", float(_rng.seed % 1000) * 0.137)
	_update_transform()


func _physics_process(delta: float) -> void:
	simulate(delta)


func simulate(delta: float) -> void:
	if black_hole == null:
		return
	var rs := black_hole.horizon_radius
	var r := maxf(orbit_radius, 0.001)
	# Keplerian angular speed; inspiral speeds up close to the hole.
	angle += sqrt(BlackHole.GM / (r * r * r)) * delta
	orbit_radius -= inspiral_rate * sqrt(40.0 / r) * delta
	# Orbits flatten into the disk plane as they fall.
	inclination = _start_inclination * clampf((orbit_radius - rs * 3.0) / _start_radius, 0.0, 1.0)
	heat = 1.0 - smoothstep(rs * 2.0, rs * 9.0, orbit_radius)
	rotate_object_local(spin_axis, spin_speed * delta)
	if orbit_radius <= rs * 1.05:
		_on_swallowed()
		return
	_update_transform()


func _update_transform() -> void:
	if black_hole == null:
		return
	var flat := Vector3(cos(angle), 0.0, sin(angle)) * orbit_radius
	var tilt := Basis(Vector3.UP, node_angle) * Basis(Vector3.RIGHT, inclination)
	position = black_hole.position + tilt * flat
	_mesh.scale = Vector3.ONE * size
	_mesh.set_instance_shader_parameter("heat", heat)


func _on_swallowed() -> void:
	black_hole.feed(0.0)
	swallowed.emit(self)
	_randomize_orbit(false)
	_update_transform()
	if is_inside_tree():
		_trail.restart()


func _randomize_orbit(spread: bool) -> void:
	var rs := black_hole.horizon_radius
	_start_radius = _rng.randf_range(rs * 14.0, rs * 30.0)
	orbit_radius = _start_radius
	if spread:
		# Initial population: anywhere along the spiral.
		orbit_radius = _rng.randf_range(rs * 4.0, _start_radius)
	angle = _rng.randf() * TAU
	node_angle = _rng.randf() * TAU
	_start_inclination = deg_to_rad(_rng.randf_range(-25.0, 25.0))
	inclination = _start_inclination
	inspiral_rate = _rng.randf_range(0.4, 1.0)
	size = _rng.randf_range(0.35, 1.5)
	spin_axis = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)).normalized()
	if spin_axis.is_zero_approx():
		spin_axis = Vector3.UP
	spin_speed = _rng.randf_range(0.2, 1.5)
