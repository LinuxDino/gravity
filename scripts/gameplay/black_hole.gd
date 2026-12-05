class_name BlackHole
extends Node3D
## The black hole. Owns the lensing/disk shader sphere and the disk light.
## Size follows mass: horizon radius = RADIUS_PER_MASS * mass (rs = 2GM/c^2).

signal fed(amount: float)

const RADIUS_PER_MASS := 2.0
## Gravity strength used by scripted orbits (GM in world units).
const GM := 2800.0

@export var mass: float = 1.0:
	set(value):
		mass = maxf(value, 0.01)
		if is_inside_tree():
			_apply_size()
## Influence sphere radius in horizon radii (where lensing is computed).
@export var influence_factor: float = 14.0

var horizon_radius: float = RADIUS_PER_MASS
var _feed_glow: float = 0.0

@onready var _lens: MeshInstance3D = $Lensing
@onready var _light: OmniLight3D = $DiskLight


func _ready() -> void:
	_apply_size()
	_apply_quality(Settings.quality)
	Settings.quality_changed.connect(_apply_quality)


func _process(delta: float) -> void:
	if _feed_glow > 0.0:
		_feed_glow = move_toward(_feed_glow, 0.0, delta * 1.5)
		_material().set_shader_parameter("feed_glow", _feed_glow)
		_light.light_energy = _base_light_energy() * (1.0 + _feed_glow)


## Something fell in. Adds mass and flashes the disk.
func feed(amount: float) -> void:
	mass += amount
	_feed_glow = minf(_feed_glow + 0.5, 2.0)
	fed.emit(amount)


func influence_radius() -> float:
	return horizon_radius * influence_factor


## Distance from the event horizon (negative = inside).
func distance_to_horizon(world_pos: Vector3) -> float:
	return world_pos.distance_to(global_position) - horizon_radius


func _material() -> ShaderMaterial:
	return _lens.material_override as ShaderMaterial


func _apply_size() -> void:
	horizon_radius = RADIUS_PER_MASS * mass
	var r := influence_radius()
	var sphere := _lens.mesh as SphereMesh
	sphere.radius = r
	sphere.height = r * 2.0
	var mat := _material()
	mat.set_shader_parameter("horizon_radius", horizon_radius)
	mat.set_shader_parameter("influence_radius", r)
	_light.omni_range = horizon_radius * 40.0
	_light.light_energy = _base_light_energy()


func _base_light_energy() -> float:
	return 6.0


func _apply_quality(_q: int) -> void:
	_material().set_shader_parameter("max_steps", Settings.lensing_steps())
