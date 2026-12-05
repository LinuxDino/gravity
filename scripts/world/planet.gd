class_name Planet
extends StaticBody3D
## Destructible planet: layers (crust, mantle, deep core) made of cube-sphere
## tiles. Each tile is a little prism with its own convex collision. Mining a
## tile breaks it into loose rocks. The host owns tile state and broadcasts
## removals; late joiners get the list of removed tiles.

signal tile_broken(tile_id: int, layer: int, center: Vector3, normal: Vector3)

const FACE_NORMALS: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
const FACE_A: Array[Vector3] = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.LEFT]
const FACE_B: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.BACK, Vector3.FORWARD, Vector3.UP, Vector3.UP]
const LAYER_SHADER := preload("res://shaders/planet_layer.gdshader")
const CORE_RADIUS_FACTOR := 1.0

@export var radius: float = Balance.PLANET_RADIUS
@export var surface_gravity: float = Balance.PLANET_GRAVITY
## Direction (from the center) of the protected compressor foundation.
@export var foundation_dir: Vector3 = Vector3.UP
@export var build_collision: bool = true

var n: int = Balance.TILES_PER_EDGE
var alive: PackedByteArray
var damage: Dictionary = {}           # tile id -> damage taken
var _owner_to_tile: Dictionary = {}   # shape owner -> tile id
var _tile_to_owner: PackedInt32Array
var _meshes: Array[MeshInstance3D] = []
var _materials: Array[ShaderMaterial] = []
var _core_mesh: MeshInstance3D
var _base_gravity: float = Balance.PLANET_GRAVITY
var _alive_count: int = 0


func _ready() -> void:
	add_to_group(Gravity.GROUP)
	var total := Balance.LAYERS.size() * 6 * n * n
	alive.resize(total)
	alive.fill(1)
	_alive_count = total
	_base_gravity = surface_gravity
	_tile_to_owner.resize(total)
	_tile_to_owner.fill(-1)
	for l in Balance.LAYERS.size():
		var mat := ShaderMaterial.new()
		mat.shader = LAYER_SHADER
		mat.set_shader_parameter("layer", l)
		_materials.append(mat)
		for f in 6:
			var mi := MeshInstance3D.new()
			mi.name = "L%dF%d" % [l, f]
			mi.material_override = mat
			add_child(mi)
			_meshes.append(mi)
	_build_core()
	for l in Balance.LAYERS.size():
		for f in 6:
			_rebuild_mesh(l, f)
	if build_collision:
		for id in total:
			_add_tile_collision(id)


# --- Queries -------------------------------------------------------------------

func tile_count() -> int:
	return alive.size()


func alive_count() -> int:
	return _alive_count


## Share of the planet's tiles that are gone (0..1).
func eaten_fraction() -> float:
	return 1.0 - float(_alive_count) / float(maxi(alive.size(), 1))


func tile_id(layer: int, face: int, i: int, j: int) -> int:
	return ((layer * 6 + face) * n + i) * n + j


func tile_coords(id: int) -> Vector4i:
	var j := id % n
	var i := (id / n) % n
	var f := (id / (n * n)) % 6
	var l := id / (n * n * 6)
	return Vector4i(l, f, i, j)


func tile_layer(id: int) -> int:
	return id / (n * n * 6)


func is_alive(id: int) -> bool:
	return id >= 0 and id < alive.size() and alive[id] == 1


## Tile hit by a ray (from a physics result's shape index), or -1.
func tile_from_shape(shape_index: int) -> int:
	if shape_index < 0:
		return -1
	var owner_id := shape_find_owner(shape_index)
	return int(_owner_to_tile.get(owner_id, -1))


## Alive and nothing on top of it (outermost layer, or the tile above is gone).
func is_exposed(id: int) -> bool:
	if not is_alive(id):
		return false
	var c := tile_coords(id)
	return c.x == 0 or not is_alive(tile_id(c.x - 1, c.y, c.z, c.w))


## The tile directly underneath (next layer in), or -1.
func tile_below(id: int) -> int:
	var c := tile_coords(id)
	if c.x + 1 >= Balance.LAYERS.size():
		return -1
	return tile_id(c.x + 1, c.y, c.z, c.w)


func is_foundation(id: int) -> bool:
	var c := tile_coords(id)
	var dir := _dir(c.y, (c.z + 0.5) / n * 2.0 - 1.0, (c.w + 0.5) / n * 2.0 - 1.0)
	return dir.distance_to(foundation_dir.normalized()) * radius < Balance.FOUNDATION_RADIUS


## Center of the tile's top surface (local space) and its outward normal.
func tile_top(id: int) -> Vector3:
	var c := tile_coords(id)
	var dir := _dir(c.y, (c.z + 0.5) / n * 2.0 - 1.0, (c.w + 0.5) / n * 2.0 - 1.0)
	return dir * float(Balance.LAYERS[c.x]["outer"])


func gravity_at(world_pos: Vector3) -> Vector3:
	return Gravity.point_mass(global_position, world_pos, radius, surface_gravity)


func surface_point(dir: Vector3, height: float = 0.0) -> Vector3:
	return global_position + dir.normalized() * (radius + height)


## List of removed tiles (for late joiners / saves).
func removed_tiles() -> PackedInt32Array:
	var out := PackedInt32Array()
	for id in alive.size():
		if alive[id] == 0:
			out.append(id)
	return out


# --- Host-side mining ------------------------------------------------------------

## Apply mining damage. Returns true if the tile broke. Host only.
func damage_tile(id: int, amount: float) -> bool:
	if not is_alive(id) or is_foundation(id):
		return false
	var hp: float = Balance.LAYERS[tile_layer(id)]["hp"]
	damage[id] = float(damage.get(id, 0.0)) + amount
	if damage[id] >= hp:
		damage.erase(id)
		remove_tile.rpc(id)
		return true
	return false


@rpc("authority", "call_local", "reliable")
func remove_tile(id: int) -> void:
	if not is_alive(id):
		return
	alive[id] = 0
	_alive_count -= 1
	# Less planet, less gravity (but keep it walkable).
	surface_gravity = _base_gravity * lerpf(1.0, Balance.MIN_GRAVITY_FRACTION, eaten_fraction())
	var c := tile_coords(id)
	_rebuild_mesh(c.x, c.y)
	var owner_id := _tile_to_owner[id]
	if owner_id != -1:
		remove_shape_owner(owner_id)
		_owner_to_tile.erase(owner_id)
		_tile_to_owner[id] = -1
	var top := tile_top(id)
	tile_broken.emit(id, c.x, to_global(top), (global_basis * top).normalized())


## Remove many tiles at once, locally (loading a save). Rebuilds meshes once.
func apply_removed(ids: PackedInt32Array) -> void:
	var dirty := {}
	for id in ids:
		if not is_alive(id):
			continue
		alive[id] = 0
		_alive_count -= 1
		var owner_id := _tile_to_owner[id]
		if owner_id != -1:
			remove_shape_owner(owner_id)
			_owner_to_tile.erase(owner_id)
			_tile_to_owner[id] = -1
		var c := tile_coords(id)
		dirty[Vector2i(c.x, c.y)] = true
	for k: Vector2i in dirty:
		_rebuild_mesh(k.x, k.y)
	surface_gravity = _base_gravity * lerpf(1.0, Balance.MIN_GRAVITY_FRACTION, eaten_fraction())


@rpc("authority", "call_remote", "reliable")
func sync_removed(ids: PackedInt32Array) -> void:
	apply_removed(ids)



# --- Geometry -----------------------------------------------------------------

func _dir(face: int, u: float, v: float) -> Vector3:
	# Tangent warp makes cube-sphere tiles roughly equal in size.
	var uu := tan(u * PI / 4.0)
	var vv := tan(v * PI / 4.0)
	return (FACE_NORMALS[face] + FACE_A[face] * uu + FACE_B[face] * vv).normalized()


func _corners(face: int, i: int, j: int) -> Array[Vector3]:
	var u0 := float(i) / n * 2.0 - 1.0
	var u1 := float(i + 1) / n * 2.0 - 1.0
	var v0 := float(j) / n * 2.0 - 1.0
	var v1 := float(j + 1) / n * 2.0 - 1.0
	return [_dir(face, u0, v0), _dir(face, u1, v0), _dir(face, u1, v1), _dir(face, u0, v1)]


func _rebuild_mesh(layer: int, face: int) -> void:
	var outer: float = Balance.LAYERS[layer]["outer"]
	var inner: float = Balance.LAYERS[layer]["inner"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	for i in n:
		for j in n:
			var id := tile_id(layer, face, i, j)
			if alive[id] == 0:
				continue
			any = true
			var d := _corners(face, i, j)
			var shade := 0.85 + 0.3 * fposmod(sin(float(id) * 12.9898) * 43758.5453, 1.0)
			var top: Array[Vector3] = [d[0] * outer, d[1] * outer, d[2] * outer, d[3] * outer]
			var bot: Array[Vector3] = [d[0] * inner, d[1] * inner, d[2] * inner, d[3] * inner]
			var center := (top[0] + top[2]) * 0.5
			_quad(st, top[0], top[1], top[2], top[3], center.normalized(), Color(shade, shade, shade, 1.0))
			_quad(st, bot[3], bot[2], bot[1], bot[0], -center.normalized(), Color(0.4, 0.4, 0.4, 0.0))
			for k in 4:
				var k2 := (k + 1) % 4
				var mid := (top[k] + top[k2] + bot[k] + bot[k2]) * 0.25
				var out_n := (mid - center.normalized() * mid.dot(center.normalized())).normalized()
				_quad(st, top[k], bot[k], bot[k2], top[k2], out_n, Color(shade * 0.6, shade * 0.6, shade * 0.6, 0.0))
	var mi := _meshes[layer * 6 + face]
	mi.mesh = st.commit() if any else null


## Adds a flat quad, fixing winding so the face points along `normal`.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, col: Color) -> void:
	var tri_n := (b - a).cross(c - a)
	if tri_n.dot(normal) > 0.0:
		# Godot's front faces are clockwise: flip.
		var t := b
		b = d
		d = t
	st.set_normal(normal)
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)


func _add_tile_collision(id: int) -> void:
	var c := tile_coords(id)
	var d := _corners(c.y, c.z, c.w)
	var outer: float = Balance.LAYERS[c.x]["outer"]
	var inner: float = Balance.LAYERS[c.x]["inner"]
	var pts := PackedVector3Array()
	for k in 4:
		pts.append(d[k] * outer)
		pts.append(d[k] * inner)
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var owner_id := create_shape_owner(self)
	shape_owner_add_shape(owner_id, shape)
	_owner_to_tile[owner_id] = id
	_tile_to_owner[id] = owner_id


func _build_core() -> void:
	var inner: float = Balance.LAYERS[Balance.LAYERS.size() - 1]["inner"]
	var mesh := SphereMesh.new()
	mesh.radius = inner
	mesh.height = inner * 2.0
	_core_mesh = MeshInstance3D.new()
	_core_mesh.name = "ExoticCore"
	_core_mesh.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = LAYER_SHADER
	mat.set_shader_parameter("layer", 3)
	_core_mesh.material_override = mat
	add_child(_core_mesh)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = inner
	cs.shape = sh
	add_child(cs)
