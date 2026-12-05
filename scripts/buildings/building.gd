class_name Building
extends Node3D
## Base for placeable machines. Sits on the ground; when the ground under it
## is dug away the host slides it down onto the new ground.
## Logic runs on the host (host_tick); position/aim/working are synced.

const SCRIPTS := {
	"workbench": "res://scripts/buildings/workbench.gd",
	"belt": "res://scripts/buildings/conveyor.gd",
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
@export var aim: Vector3 = Vector3.ZERO
@export var working: bool = false

## Ghost previews have no logic and a see-through material.
var preview: bool = false
var preview_ok: bool = true:
	set(v):
		preview_ok = v
		if _ghost_mat:
			_ghost_mat.set_shader_parameter("tint", Color(0.37, 0.89, 0.48) if v else Color(1.0, 0.35, 0.37))

const GHOST_SHADER := preload("res://shaders/build_ghost.gdshader")
var _ghost_mat: ShaderMaterial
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
		_ghost_mat = ShaderMaterial.new()
		_ghost_mat.shader = GHOST_SHADER
	else:
		add_to_group("buildings")
		_add_sync()
	_build_visuals()
	align_to_surface()


func _add_sync() -> void:
	var sync := MultiplayerSynchronizer.new()
	sync.name = "Sync"
	var cfg := SceneReplicationConfig.new()
	for prop in [":position", ":aim", ":working"]:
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
	m.roughness = 0.4
	m.rim_enabled = true
	m.rim = 0.3
	m.rim_tint = 0.5
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	_mats[key] = m
	return m


## Where a conveyor can attach: ends=true -> a belt END that feeds this machine,
## ends=false -> a belt START that collects from it. Vector3.INF = no port.
func belt_port(_ends: bool) -> Vector3:
	return Vector3.INF


## Vertex-painted material for lofted parts (ghost while previewing).
func _painted() -> Material:
	if preview:
		return _ghost_mat
	if not _mats.has("_painted"):
		_mats["_painted"] = ShipModel.default_materials()["painted"]
	return _mats["_painted"]


## Same, but drawn from both sides (open shells like dishes).
func _painted_2s() -> Material:
	if preview:
		return _ghost_mat
	if not _mats.has("_painted2"):
		var m := (ShipModel.default_materials()["painted"] as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats["_painted2"] = m
	return _mats["_painted2"]


## Open parabolic dish along +Z (rim at z=depth), as a two-sided shell.
func _dish_mesh(key: String, radius: float, depth: float, color: Color) -> Mesh:
	var rings: Array = []
	for i in 7:
		var t := float(i) / 6.0
		rings.append([depth * t * t, lerpf(0.12, radius, t)])
	return _vloft(key, rings, func(_z: float, _x: float, _y: float) -> Color: return color)


static var _loft_cache: Dictionary = {}

## Round loft along +Y (rings [y, radius]), painted by height; cached per key.
func _vloft(key: String, rings: Array, paint: Callable) -> Mesh:
	if not _loft_cache.has(key):
		# Subdivide so painted stripes resolve (colours live on vertices).
		var dense: Array = []
		for i in rings.size() - 1:
			var a: Array = rings[i]
			var b: Array = rings[i + 1]
			var n := maxi(1, ceili(absf(float(b[0]) - float(a[0])) / 0.035))
			for k in n:
				var t := float(k) / n
				dense.append([lerpf(a[0], b[0], t), lerpf(a[1], b[1], t)])
		dense.append(rings[rings.size() - 1])
		_loft_cache[key] = PropModels.vloft(dense, paint)
	return _loft_cache[key]


## Rounded-box loft along Z (rings [z, w, h, cy, n]), cached per key.
func _loft(key: String, rings: Array, paint: Callable) -> Mesh:
	if not _loft_cache.has(key):
		_loft_cache[key] = ShipModel.loft(rings, paint, 0.0, 0.0)
	return _loft_cache[key]


## Place a +Y loft (built along Z) upright.
func _upright(parent: Node3D, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	return _mesh(parent, mesh, _painted(), pos, Vector3(-PI / 2, 0, 0))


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
