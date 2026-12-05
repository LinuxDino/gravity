class_name Planet
extends StaticBody3D
## Smooth, diggable voxel planet (surface nets over per-chunk density grids).
## Digging carves spheres out of the density field: `density = max(density,
## r - |p - c|)`. That's idempotent, so the same edit can be applied by the
## digging client (instant feedback) and again by the host broadcast.
## Layers are just depth: crust, mantle, deep core, exotic core (indestructible).
## The host decides what really happened (removed volume -> rocks).

signal dug(center: Vector3, radius: float, removed: float, layer: int)

const CHUNK := 16
const VOXEL := 1.0
const GRID_MIN := -4             # chunk index range [-4, 3] covers -64..64 m
const GRID_MAX := 3
const PAD := 3                   # (CHUNK + 3)^3 samples per chunk
const LAYER_SHADER := preload("res://shaders/planet_layer.gdshader")
## Densities are clamped to this range (keeps snapshots small).
const D_CLAMP := 4.0

@export var radius: float = Balance.PLANET_RADIUS
@export var surface_gravity: float = Balance.PLANET_GRAVITY
## Direction (from the center) of the protected compressor foundation.
@export var foundation_dir: Vector3 = Vector3.UP
@export var build_collision: bool = true

## Solid volume removed so far (m^3), synced from the host.
var removed_volume: float = 0.0
var initial_volume: float = 1.0
var _base_gravity: float = Balance.PLANET_GRAVITY
var _noise: FastNoiseLite
var _buffers: Dictionary = {}      # Vector3i -> PackedFloat32Array
var _modified: Dictionary = {}     # Vector3i -> true (edited since start)
var _nodes: Dictionary = {}        # Vector3i -> MeshInstance3D
var _shapes: Dictionary = {}       # Vector3i -> CollisionShape3D
var _dirty: Dictionary = {}        # Vector3i -> true (needs remesh)
var _material: ShaderMaterial
## Copper / gold deposits (same on every peer: fixed seed).
var ores: OreDeposits
var _mounds: Array = []  ## [pos, r, 0, true] entries mixed into the crater lists
var _craters: Array = []           # [dir: Vector3, radius: float, depth: float]


## Collision layer bit used only by the planet (ground raycasts ignore ships etc).
const GROUND_LAYER := 16


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	add_to_group(Gravity.GROUP)
	collision_layer = 1 | GROUND_LAYER
	_base_gravity = surface_gravity
	_noise = FastNoiseLite.new()
	_noise.seed = 1337
	_noise.frequency = 0.035
	_noise.fractal_octaves = 3
	_material = ShaderMaterial.new()
	_material.shader = LAYER_SHADER
	ores = OreDeposits.generate(radius, foundation_dir)
	_material.set_shader_parameter("deposits", ores.shader_array())
	_material.set_shader_parameter("deposit_count", mini(ores.list.size(), OreDeposits.MAX))
	# Deposits that reach the surface bulge out as lumpy ore mounds.
	for dep in ores.list:
		if (dep["pos"] as Vector3).length() > radius - float(dep["r"]) * 0.6:
			_mounds.append([dep["pos"], float(dep["r"]), 0.0, true])
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in 26:
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if dir.dot(foundation_dir.normalized()) > 0.93:
			continue # keep the landing site flat
		var cr := rng.randf_range(4.0, 11.0)
		_craters.append([dir, cr, cr * rng.randf_range(0.18, 0.3)])
	initial_volume = 4.0 / 3.0 * PI * (pow(radius, 3.0) - pow(core_radius(), 3.0))
	_build_core()
	for cx in range(GRID_MIN, GRID_MAX + 1):
		for cy in range(GRID_MIN, GRID_MAX + 1):
			for cz in range(GRID_MIN, GRID_MAX + 1):
				var k := Vector3i(cx, cy, cz)
				if _chunk_touches_surface(k):
					_ensure_buffer(k)
					_dirty[k] = true
	_flush_dirty(INF)
	_scatter_pebbles()
	print("Planet built in %d ms (%d chunks, %d pebbles)" % [Time.get_ticks_msec() - t0, _nodes.size(), _pebble_pos.size()])


## Worst remesh frame seen (µs), for perf checks (--perf).
var worst_flush_us: int = 0
## Longest dirty queue seen and the longest time (ms) it took to drain.
var peak_dirty: int = 0
var worst_drain_ms: int = 0
var _backlog_since: int = -1


func _process(_delta: float) -> void:
	if _dirty.is_empty():
		if _backlog_since >= 0:
			worst_drain_ms = maxi(worst_drain_ms, Time.get_ticks_msec() - _backlog_since)
			_backlog_since = -1
		return
	if _backlog_since < 0:
		_backlog_since = Time.get_ticks_msec()
	peak_dirty = maxi(peak_dirty, _dirty.size())
	var t := Time.get_ticks_usec()
	_flush_dirty(INF, 4000, true)
	var dt := Time.get_ticks_usec() - t
	if dt > worst_flush_us:
		worst_flush_us = dt


# --- Queries ------------------------------------------------------------------

## Ore at a world point ("" = plain rock).
func ore_at(world_pos: Vector3) -> String:
	return ores.ore_at(to_local(world_pos)) if ores else ""


func core_radius() -> float:
	return float(Balance.LAYERS[Balance.LAYERS.size() - 1]["inner"])


## 0 crust, 1 mantle, 2 deep core, 3 exotic core.
func layer_at(world_pos: Vector3) -> int:
	var r := to_local(world_pos).length()
	for i in Balance.LAYERS.size():
		if r >= float(Balance.LAYERS[i]["inner"]):
			return i
	return Balance.LAYERS.size()


func eaten_fraction() -> float:
	return clampf(removed_volume / maxf(initial_volume, 1.0), 0.0, 1.0)


## Can this point be dug? (not the foundation, not the exotic core)
func is_diggable(world_pos: Vector3) -> bool:
	return not is_foundation_point(world_pos) and to_local(world_pos).length() > core_radius() + 1.0


func is_foundation_point(world_pos: Vector3) -> bool:
	var p := to_local(world_pos)
	var axis := foundation_dir.normalized()
	if p.dot(axis) <= 0.0:
		return false
	return (p - axis * p.dot(axis)).length() < Balance.FOUNDATION_RADIUS


func gravity_at(world_pos: Vector3) -> Vector3:
	return Gravity.point_mass(global_position, world_pos, radius, surface_gravity)


func surface_point(dir: Vector3, height: float = 0.0) -> Vector3:
	return global_position + dir.normalized() * (radius + height)


## Raycast from outside toward the center: where's the ground now?
func ground_hit(dir: Vector3, from_height: float = 40.0) -> Dictionary:
	var d := dir.normalized()
	var from := global_position + d * (radius + from_height)
	var q := PhysicsRayQueryParameters3D.create(from, global_position, GROUND_LAYER)
	return get_world_3d().direct_space_state.intersect_ray(q)


# --- Digging --------------------------------------------------------------------

## Host: dig and tell everyone. Returns removed volume (m^3).
func dig(center: Vector3, r: float) -> float:
	var removed := _apply_edit(center, r)
	removed_volume += removed
	_update_gravity()
	apply_edit.rpc(center, r, removed_volume)
	if removed > 0.0:
		dug.emit(center, r, removed, layer_at(center))
	return removed


## Everyone else: apply the host's edit (idempotent with a local prediction).
@rpc("authority", "call_remote", "reliable")
func apply_edit(center: Vector3, r: float, total_removed: float) -> void:
	_apply_edit(center, r)
	removed_volume = total_removed
	_update_gravity()


## Client-side prediction: carve now; the host's broadcast will match.
func predict_dig(center: Vector3, r: float) -> void:
	_apply_edit(center, r)


func _apply_edit(center_world: Vector3, r: float) -> float:
	var c := to_local(center_world)
	_clear_pebbles(c, r + 0.6)
	var lo := c - Vector3.ONE * (r + 2.0)
	var hi := c + Vector3.ONE * (r + 2.0)
	var removed := 0.0
	var axis := foundation_dir.normalized()
	var core := core_radius() + 1.0
	var s := CHUNK + PAD
	for cx in range(_chunk_of(lo.x), _chunk_of(hi.x) + 1):
		for cy in range(_chunk_of(lo.y), _chunk_of(hi.y) + 1):
			for cz in range(_chunk_of(lo.z), _chunk_of(hi.z) + 1):
				if cx < GRID_MIN or cx > GRID_MAX or cy < GRID_MIN or cy > GRID_MAX or cz < GRID_MIN or cz > GRID_MAX:
					continue
				var k := Vector3i(cx, cy, cz)
				var buf := _ensure_buffer(k)
				var origin := Vector3(k) * CHUNK * VOXEL
				var changed := false
				var x0 := maxi(int(floor((c.x - r - 2.0 - origin.x) / VOXEL)) + 1, 0)
				var x1 := mini(int(ceil((c.x + r + 2.0 - origin.x) / VOXEL)) + 1, s - 1)
				var y0 := maxi(int(floor((c.y - r - 2.0 - origin.y) / VOXEL)) + 1, 0)
				var y1 := mini(int(ceil((c.y + r + 2.0 - origin.y) / VOXEL)) + 1, s - 1)
				var z0 := maxi(int(floor((c.z - r - 2.0 - origin.z) / VOXEL)) + 1, 0)
				var z1 := mini(int(ceil((c.z + r + 2.0 - origin.z) / VOXEL)) + 1, s - 1)
				for z in range(z0, z1 + 1):
					for y in range(y0, y1 + 1):
						for x in range(x0, x1 + 1):
							var p := origin + Vector3(x - 1, y - 1, z - 1) * VOXEL
							var carve := r - p.distance_to(c)
							if carve <= -D_CLAMP:
								continue
							if p.length() < core:
								continue
							var along := p.dot(axis)
							if along > 0.0 and (p - axis * along).length() < Balance.FOUNDATION_RADIUS:
								continue
							var i := (z * s + y) * s + x
							var old := buf[i]
							var nv := clampf(maxf(old, carve), -D_CLAMP, D_CLAMP)
							if nv != old:
								buf[i] = nv
								changed = true
								# Count each sample once: only the chunk's own (unpadded) samples.
								if old < 0.0 and nv >= 0.0 and x >= 1 and x <= CHUNK and y >= 1 and y <= CHUNK and z >= 1 and z <= CHUNK:
									removed += VOXEL * VOXEL * VOXEL
				if changed:
					_buffers[k] = buf
					_modified[k] = true
					_dirty[k] = true
	return removed


func _chunk_of(v: float) -> int:
	return int(floor(v / (CHUNK * VOXEL)))


func _update_gravity() -> void:
	surface_gravity = _base_gravity * lerpf(1.0, Balance.MIN_GRAVITY_FRACTION, eaten_fraction())


# --- Pebbles (decoration) --------------------------------------------------------

var _pebbles: MultiMeshInstance3D
var _pebble_pos: PackedVector3Array = PackedVector3Array()
var _pebble_xf: Array[Transform3D] = []


## Clusters of small rocks on the surface (one MultiMesh, cheap). They are
## removed wherever someone digs, so nothing floats.
func _scatter_pebbles() -> void:
	if not is_inside_tree():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4321
	var xfs: Array[Transform3D] = []
	for c in 190:
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var cluster := rng.randi_range(4, 12)
		for i in cluster:
			var d := (dir + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.035).normalized()
			# Ground height from the density field (no physics needed yet).
			var r := _surface_radius(d)
			var p := d * (r - 0.05)
			if is_foundation_point(to_global(p)):
				continue
			var size := rng.randf_range(0.18, 0.85) * (1.8 if i == 0 else 1.0)
			var up := d
			var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
			var b := Basis(side, up, side.cross(up)).rotated(up, rng.randf() * TAU).scaled(Vector3.ONE * size)
			xfs.append(Transform3D(b, p))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 10
	sphere.rings = 6
	mm.mesh = sphere
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		_pebble_pos.append(xfs[i].origin)
	_pebble_xf = xfs
	_pebbles = MultiMeshInstance3D.new()
	_pebbles.name = "Pebbles"
	_pebbles.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/pebble.gdshader")
	_pebbles.material_override = mat
	add_child(_pebbles)


func _surface_radius(dir: Vector3) -> float:
	# March the base density along the ray (craters + noise included).
	var near := _craters_near(dir * radius - Vector3.ONE * CHUNK * VOXEL * 0.5)
	var r := radius + 4.0
	while r > radius - 8.0:
		if _base_density(dir * r, near) < 0.0:
			return r
		r -= 0.25
	return radius


func _clear_pebbles(c: Vector3, r: float) -> void:
	if _pebbles == null:
		return
	for i in _pebble_pos.size():
		if _pebble_pos[i].distance_to(c) < r:
			_pebbles.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), _pebble_pos[i]))
			_pebble_pos[i] = Vector3(1e6, 1e6, 1e6)


# --- Density field ---------------------------------------------------------------

func _base_density(p: Vector3, craters: Array = []) -> float:
	var r := p.length()
	var d := r - radius + _noise.get_noise_3dv(p) * 1.4
	if not craters.is_empty() and r > radius - 8.0:
		var dir := p / r
		for c: Array in craters:
			if c.size() == 4:
				# Ore mound: a lumpy boulder of the deposit poking out.
				var sd := p.distance_to(c[0]) - float(c[1]) + _noise.get_noise_3dv(p * 3.0) * 0.5
				d = minf(d, sd)
				continue
			# Distance along the surface from the crater center.
			var t := dir.distance_to(c[0]) * radius / float(c[1])
			if t < 1.35:
				# Bowl below 1, raised rim just outside.
				var bowl := float(c[2]) * (1.0 - t * t) if t < 1.0 else 0.0
				var rim := float(c[2]) * 0.35 * exp(-pow((t - 1.05) / 0.15, 2.0))
				d += bowl - rim
	return clampf(d, -D_CLAMP, D_CLAMP)


## Craters close enough to matter for a chunk.
func _craters_near(origin: Vector3) -> Array:
	var out: Array = []
	var center := origin + Vector3.ONE * CHUNK * VOXEL * 0.5
	var reach := sqrt(3.0) * 0.5 * CHUNK * VOXEL + 2.0
	for c: Array in _craters:
		var cp: Vector3 = (c[0] as Vector3) * radius
		if cp.distance_to(center) < reach + float(c[1]) * 1.4:
			out.append(c)
	for m: Array in _mounds:
		if (m[0] as Vector3).distance_to(center) < reach + float(m[1]) + 1.0:
			out.append(m)
	return out


func _chunk_touches_surface(k: Vector3i) -> bool:
	var center := (Vector3(k) + Vector3.ONE * 0.5) * CHUNK * VOXEL
	var half_diag := sqrt(3.0) * 0.5 * CHUNK * VOXEL + 2.0
	var r := center.length()
	return r - half_diag < radius + 2.5 and r + half_diag > radius - 2.5


func _ensure_buffer(k: Vector3i) -> PackedFloat32Array:
	if _buffers.has(k):
		return _buffers[k]
	var s := CHUNK + PAD
	var buf := PackedFloat32Array()
	buf.resize(s * s * s)
	var origin := Vector3(k) * CHUNK * VOXEL
	var near := _craters_near(origin)
	for z in s:
		for y in s:
			for x in s:
				buf[(z * s + y) * s + x] = _base_density(origin + Vector3(x - 1, y - 1, z - 1) * VOXEL, near)
	_buffers[k] = buf
	return buf


# --- Meshing ------------------------------------------------------------------------

## Remesh up to `budget` chunks; with time_us > 0, stop once that much time is spent
## (always at least one chunk, so backlogs still drain).
func _flush_dirty(budget: float, time_us: int = 0, nearest_first: bool = false) -> void:
	var done := 0
	var t0 := Time.get_ticks_usec()
	var keys: Array = _dirty.keys()
	# The player's own hole first: chunks nearest the camera remesh before
	# quake / tidal / miner backlog far away.
	var cam := get_viewport().get_camera_3d() if nearest_first and keys.size() > 1 else null
	if cam:
		var cp := to_local(cam.global_position) / (CHUNK * VOXEL)
		keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
			return (Vector3(a) + Vector3.ONE * 0.5).distance_squared_to(cp) < (Vector3(b) + Vector3.ONE * 0.5).distance_squared_to(cp))
	for k: Vector3i in keys:
		if done >= budget:
			break
		if time_us > 0 and done > 0 and Time.get_ticks_usec() - t0 > time_us:
			break
		_dirty.erase(k)
		_remesh(k)
		done += 1


## Remesh everything still pending right now (tests, loading).
func flush_now() -> void:
	_flush_dirty(INF)


func _remesh(k: Vector3i) -> void:
	var m := SurfaceNets.build(_buffers[k], CHUNK, VOXEL)
	var verts: PackedVector3Array = m["vertices"]
	var idx: PackedInt32Array = m["indices"]
	var mi := _nodes.get(k) as MeshInstance3D
	if idx.is_empty():
		if mi:
			mi.mesh = null
		if _shapes.has(k):
			(_shapes[k] as CollisionShape3D).shape = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = m["normals"]
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "C%d_%d_%d" % [k.x + 10, k.y + 10, k.z + 10]
		mi.material_override = _material
		mi.position = Vector3(k) * CHUNK * VOXEL
		add_child(mi)
		_nodes[k] = mi
	mi.mesh = mesh
	if build_collision:
		var cs := _shapes.get(k) as CollisionShape3D
		if cs == null:
			cs = CollisionShape3D.new()
			cs.position = mi.position
			add_child(cs)
			_shapes[k] = cs
		var faces := PackedVector3Array()
		faces.resize(idx.size())
		for i in idx.size():
			faces[i] = verts[idx[i]]
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		cs.shape = shape


func _build_core() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = core_radius() + 0.5
	mesh.height = mesh.radius * 2.0
	mesh.radial_segments = 48
	mesh.rings = 24
	var core := MeshInstance3D.new()
	core.name = "ExoticCore"
	core.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = LAYER_SHADER
	mat.set_shader_parameter("force_layer", 3)
	core.material_override = mat
	add_child(core)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = core_radius() + 0.5
	cs.shape = sh
	add_child(cs)


# --- Snapshots (saves, late joiners) -------------------------------------------

## Edited chunks as compressed int8 densities (base64 for JSON saves).
func snapshot() -> Dictionary:
	var out := {}
	for k: Vector3i in _modified:
		out["%d,%d,%d" % [k.x, k.y, k.z]] = Marshalls.raw_to_base64(encode_chunk(_buffers[k]))
	return {"removed": removed_volume, "chunks": out}


func restore(snap: Dictionary) -> void:
	var chunks: Dictionary = snap.get("chunks", {})
	for key: String in chunks:
		var parts := key.split(",")
		apply_chunk(Vector3i(int(parts[0]), int(parts[1]), int(parts[2])), Marshalls.base64_to_raw(chunks[key]))
	removed_volume = float(snap.get("removed", 0.0))
	_update_gravity()


static func encode_chunk(buf: PackedFloat32Array) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(buf.size())
	for i in buf.size():
		b.encode_s8(i, int(round(clampf(buf[i], -D_CLAMP, D_CLAMP) / D_CLAMP * 127.0)))
	return b.compress(FileAccess.COMPRESSION_ZSTD)


func apply_chunk(k: Vector3i, compressed: PackedByteArray) -> void:
	var s := CHUNK + PAD
	var raw := compressed.decompress(s * s * s, FileAccess.COMPRESSION_ZSTD)
	var buf := PackedFloat32Array()
	buf.resize(s * s * s)
	for i in buf.size():
		buf[i] = raw.decode_s8(i) / 127.0 * D_CLAMP
	_buffers[k] = buf
	_modified[k] = true
	_dirty[k] = true


## Host -> late joiner: one RPC per edited chunk (keeps messages small).
func send_state_to(peer: int) -> void:
	for k: Vector3i in _modified:
		receive_chunk.rpc_id(peer, k, encode_chunk(_buffers[k]))
	receive_removed.rpc_id(peer, removed_volume)


@rpc("authority", "call_remote", "reliable")
func receive_chunk(k: Vector3i, data: PackedByteArray) -> void:
	apply_chunk(k, data)


@rpc("authority", "call_remote", "reliable")
func receive_removed(total: float) -> void:
	removed_volume = total
	_update_gravity()
