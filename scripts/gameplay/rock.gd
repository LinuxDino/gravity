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
	[Color(0.35, 0.55, 0.75), Color(0.25, 0.45, 0.30)], # planetoid
	[Color(1.0, 0.85, 0.5), Color(1.0, 0.5, 0.15)], # star
	[Color(0.05, 0.05, 0.05), Color(0.0, 0.0, 0.0)], # rogue hole (hidden mesh)
]
const LAYER_ASTEROID := 3
const LAYER_MOON := 4
const LAYER_PLANETOID := 5
const LAYER_STAR := 6
const LAYER_ROGUE := 7
const ROCK_SHADER := preload("res://shaders/asteroid.gdshader")
const LAYER_ROCK := 4
const MASK_ROCK := 1 | 4
## Per layer (same order as COLORS): [vein colour, vein amount, glow, specks].
const LAYER_LOOK: Array = [
	[Color(0.93, 0.9, 0.84), 0.0, 0.0, 0.8], # crust: pale specks
	[Color(1.0, 0.55, 0.15), 1.0, 1.6, 0.0], # mantle: glowing orange veins
	[Color(0.3, 0.85, 1.0), 1.0, 3.0, 0.3], # deep core: cyan crystal seams
	[Color(0.85, 0.8, 0.72), 0.0, 0.0, 0.5], # asteroid
	[Color(0.9, 0.9, 0.95), 0.0, 0.0, 0.4], # moon
	[Color(0.5, 0.9, 0.6), 0.6, 0.5, 0.0], # planetoid
	[Color(1.0, 0.9, 0.6), 0.0, 0.0, 0.0], # star
	[Color(0.0, 0.0, 0.0), 0.0, 0.0, 0.0], # rogue hole
]

static var _materials: Array[ShaderMaterial] = []

var layer: int = 0
## "" = plain layer rock; "copper" / "gold" = ore chunk (different look + pocket type).
var ore: String = ""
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
	if layer == LAYER_STAR:
		_mesh.set_instance_shader_parameter("heat", 1.0)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.8, 0.5)
		light.light_energy = 8.0
		light.omni_range = size * 12.0
		add_child(light)
		add_to_group("stars")
	if layer == LAYER_ROGUE:
		_mesh.visible = false
		var rogue := (load("res://scenes/black_hole.tscn") as PackedScene).instantiate() as BlackHole
		rogue.name = "RogueHole"
		rogue.mass = 1.0
		add_child(rogue)
		rogue.remove_from_group(Gravity.GROUP) # visual only
	if layer >= LAYER_PLANETOID:
		add_to_group("deliveries")
	if layer == LAYER_MOON or layer == LAYER_PLANETOID or layer == LAYER_STAR:
		var smooth := (_mesh.mesh as SphereMesh).duplicate() as SphereMesh
		smooth.radial_segments = 40
		smooth.rings = 20
		_mesh.mesh = smooth
	_mesh.material_override = material_for_ore(ore) if ore != "" else material_for(layer)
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
			var look: Array = LAYER_LOOK[mini(_materials.size(), LAYER_LOOK.size() - 1)]
			m.set_shader_parameter("vein_color", look[0])
			m.set_shader_parameter("vein_amount", look[1])
			m.set_shader_parameter("vein_glow", look[2])
			m.set_shader_parameter("speck_amount", look[3])
			_materials.append(m)
	return _materials[clampi(l, 0, _materials.size() - 1)]


static var _ore_materials: Dictionary = {}

## Ore chunks: copper = green patina with copper flecks, gold = pale quartz with glinting gold.
static func material_for_ore(o: String) -> ShaderMaterial:
	if not _ore_materials.has(o):
		var m := ShaderMaterial.new()
		m.shader = ROCK_SHADER
		var gold := o == "gold"
		m.set_shader_parameter("rock_color", Color(0.8, 0.78, 0.72) if gold else Color(0.3, 0.62, 0.52))
		m.set_shader_parameter("rock_color_b", Color(0.5, 0.48, 0.45) if gold else Color(0.14, 0.34, 0.3))
		m.set_shader_parameter("bumpiness", 0.25)
		m.set_shader_parameter("vein_color", Color(1.0, 0.78, 0.25) if gold else Color(0.9, 0.48, 0.2))
		m.set_shader_parameter("vein_amount", 1.0)
		m.set_shader_parameter("vein_glow", 1.4 if gold else 0.5)
		m.set_shader_parameter("speck_amount", 1.0)
		_ore_materials[o] = m
	return _ore_materials[o]


func set_heat(h: float) -> void:
	_mesh.set_instance_shader_parameter("heat", h)


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or holder != 0:
		return
	apply_central_force(Gravity.at(get_tree(), global_position) * mass)
