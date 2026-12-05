class_name Rock
extends RigidBody3D
## A loose chunk of planet. Physics runs on the host; clients just follow the
## synced transform. Falls toward planets, gets sucked in by black holes and
## the compressor intake. Can be grabbed and thrown.

const COLORS: Array = [
	[Color(0.55, 0.48, 0.52), Color(0.32, 0.28, 0.34)], # crust
	[Color(0.66, 0.34, 0.18), Color(0.40, 0.17, 0.12)], # mantle
	[Color(0.20, 0.32, 0.40), Color(0.08, 0.12, 0.18)], # deep core
	[Color(0.50, 0.45, 0.40), Color(0.25, 0.22, 0.24)], # asteroid
	[Color(0.75, 0.75, 0.78), Color(0.40, 0.40, 0.45)], # moon
]
const LAYER_ASTEROID := 3
const LAYER_MOON := 4
const ROCK_SHADER := preload("res://shaders/asteroid.gdshader")
const LAYER_ROCK := 4
const MASK_ROCK := 1 | 4
static var _materials: Array[ShaderMaterial] = []

var layer: int = 0
var rock_mass: float = 1.0
var size: float = 1.0
var holder: int = 0 ## peer holding it (host side), 0 = free
var seed_value: float = 0.0

@onready var _mesh: MeshInstance3D = $Mesh
@onready var _shape: CollisionShape3D = $Collision


func _ready() -> void:
	add_to_group("rocks")
	collision_layer = LAYER_ROCK
	collision_mask = MASK_ROCK
	gravity_scale = 0.0
	mass = rock_mass * 5.0
	_mesh.scale = Vector3.ONE * size
	(_shape.shape as SphereShape3D).radius = size * 0.85
	if layer == LAYER_MOON:
		var smooth := (_mesh.mesh as SphereMesh).duplicate() as SphereMesh
		smooth.radial_segments = 40
		smooth.rings = 20
		_mesh.mesh = smooth
	_mesh.material_override = material_for(layer)
	_mesh.set_instance_shader_parameter("seed", seed_value)
	if layer >= LAYER_ASTEROID:
		linear_damp = 0.0 # keep orbiting
		angular_damp = 0.0
		add_to_group("space_rocks")
	if not multiplayer.is_server():
		freeze = true
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC


static func material_for(l: int) -> ShaderMaterial:
	if _materials.is_empty():
		for c: Array in COLORS:
			var m := ShaderMaterial.new()
			m.shader = ROCK_SHADER
			m.set_shader_parameter("rock_color", c[0])
			m.set_shader_parameter("rock_color_b", c[1])
			m.set_shader_parameter("bumpiness", 0.25)
			_materials.append(m)
	return _materials[clampi(l, 0, _materials.size() - 1)]


func set_heat(h: float) -> void:
	_mesh.set_instance_shader_parameter("heat", h)


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or holder != 0:
		return
	apply_central_force(Gravity.at(get_tree(), global_position) * mass)
