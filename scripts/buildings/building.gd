class_name Building
extends Node3D
## Base for placeable machines. Sits on a planet tile (anchor_tile); when that
## tile breaks it sinks to the tile below, or is destroyed if there is none.
## Logic runs on the host (host_tick); position/aim/working are synced.

const SCRIPTS := {
	"miner": "res://scripts/buildings/miner.gd",
	"magnet": "res://scripts/buildings/magnet.gd",
	"cannon": "res://scripts/buildings/cannon.gd",
	"fabricator": "res://scripts/buildings/fabricator.gd",
	"launchpad": "res://scripts/buildings/launch_pad.gd",
	"collector": "res://scripts/buildings/collector.gd",
	"uplink": "res://scripts/buildings/uplink.gd",
	"dronebay": "res://scripts/buildings/drone_bay.gd",
	"beacon": "res://scripts/buildings/beacon.gd",
}

@export var building_id: int = 0
@export var type: String = ""
@export var anchor_tile: int = -1
@export var aim: Vector3 = Vector3.ZERO
@export var working: bool = false

## Ghost previews have no logic and a see-through material.
var preview: bool = false
var preview_ok: bool = true:
	set(v):
		preview_ok = v
		if _ghost_mat:
			_ghost_mat.albedo_color = Color(0.3, 1.0, 0.5, 0.35) if v else Color(1.0, 0.3, 0.3, 0.35)

var _ghost_mat: StandardMaterial3D
var _mats: Dictionary = {}


static func create(building_type: String, as_preview: bool = false) -> Building:
	var b := (load(SCRIPTS[building_type]) as GDScript).new() as Building
	b.type = building_type
	b.preview = as_preview
	return b


func world() -> World:
	return get_tree().get_first_node_in_group("world") as World


func _ready() -> void:
	if preview:
		_ghost_mat = StandardMaterial3D.new()
		_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost_mat.albedo_color = Color(0.3, 1.0, 0.5, 0.35)
		_ghost_mat.no_depth_test = false
	else:
		add_to_group("buildings")
		_add_sync()
	_build_visuals()
	align_to_surface()


func _add_sync() -> void:
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	var cfg := SceneReplicationConfig.new()
	for prop in [":position", ":anchor_tile", ":aim", ":working"]:
		var path := NodePath("." + prop)
		cfg.add_property(path)
		cfg.property_set_spawn(path, true)
		cfg.property_set_replication_mode(path, SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	sync.replication_config = cfg
	add_child(sync)


## Up = away from the planet center (planet sits at the origin).
func surface_up() -> Vector3:
	var u := global_position.normalized() if is_inside_tree() else position.normalized()
	return u if u.length() > 0.1 else Vector3.UP


func align_to_surface() -> void:
	var u := position.normalized()
	if u.length() < 0.1:
		return
	var f := u.cross(Vector3.RIGHT if absf(u.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD).normalized()
	basis = Basis(u.cross(f).normalized(), u, f).orthonormalized()


func _process(_delta: float) -> void:
	if not preview:
		align_to_surface()
		_animate(_delta)


## Host only.
func host_tick(_delta: float) -> void:
	pass


## Override: build meshes with _mesh().
func _build_visuals() -> void:
	pass


func _animate(_delta: float) -> void:
	pass


func _mat(key: String, color: Color, emission: float = 0.0, metallic: float = 0.3) -> Material:
	if preview:
		return _ghost_mat
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = 0.45
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	_mats[key] = m
	return m


func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func cyl(top: float, bottom: float, h: float, seg: int = 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	return c


static func box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


static func torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	return t


static func sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


## Unshaded additive beam between two world points.
static func place_beam(mi: MeshInstance3D, a: Vector3, b: Vector3, on: bool, width: float = 1.0) -> void:
	var len := a.distance_to(b)
	mi.visible = on and len > 0.05
	if not mi.visible:
		return
	var y := (b - a) / len
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized() * width
	var z := x.cross(y).normalized() * width
	mi.global_transform = Transform3D(Basis(x, y * len, z), (a + b) * 0.5)


static func beam_mesh(color: Color, radius: float) -> CylinderMesh:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	var c := cyl(radius, radius, 1.0, 8)
	c.material = m
	return c
