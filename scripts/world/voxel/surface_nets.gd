class_name SurfaceNets
extends RefCounted
## Naive surface nets mesher over a padded density grid.
## Grid: (n+3)^3 samples, sample (i,j,k) sits at origin + (i-1,j-1,k-1)*voxel.
## Negative density = solid. Produces smooth, shared-vertex triangles for the
## n^3 cells of the chunk (padding lets faces on the chunk border close up).

## Returns {"vertices": PackedVector3Array, "normals": PackedVector3Array,
##          "indices": PackedInt32Array} in local chunk space.
static func build(d: PackedFloat32Array, n: int, voxel: float) -> Dictionary:
	var s := n + 3
	var s2 := s * s
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	# Vertex index per cell (cells 0..n+1 in each axis, cell c spans samples c..c+1).
	var c_n := n + 2
	var cell_vert := PackedInt32Array()
	cell_vert.resize(c_n * c_n * c_n)
	cell_vert.fill(-1)
	# Pass 1: one vertex per sign-changing cell, at the mean of edge crossings.
	for z in c_n:
		for y in c_n:
			var row := z * s2 + y * s
			for x in c_n:
				var i0 := row + x
				var v0 := d[i0]
				var v1 := d[i0 + 1]
				var v2 := d[i0 + s]
				var v3 := d[i0 + s + 1]
				var v4 := d[i0 + s2]
				var v5 := d[i0 + s2 + 1]
				var v6 := d[i0 + s2 + s]
				var v7 := d[i0 + s2 + s + 1]
				var mask := 0
				if v0 < 0.0: mask |= 1
				if v1 < 0.0: mask |= 2
				if v2 < 0.0: mask |= 4
				if v3 < 0.0: mask |= 8
				if v4 < 0.0: mask |= 16
				if v5 < 0.0: mask |= 32
				if v6 < 0.0: mask |= 64
				if v7 < 0.0: mask |= 128
				if mask == 0 or mask == 255:
					continue
				var p := Vector3.ZERO
				var cnt := 0
				# 12 edges: (a,b,offset_a,offset_b)
				if (v0 < 0.0) != (v1 < 0.0): p += Vector3(v0 / (v0 - v1), 0, 0); cnt += 1
				if (v2 < 0.0) != (v3 < 0.0): p += Vector3(v2 / (v2 - v3), 1, 0); cnt += 1
				if (v4 < 0.0) != (v5 < 0.0): p += Vector3(v4 / (v4 - v5), 0, 1); cnt += 1
				if (v6 < 0.0) != (v7 < 0.0): p += Vector3(v6 / (v6 - v7), 1, 1); cnt += 1
				if (v0 < 0.0) != (v2 < 0.0): p += Vector3(0, v0 / (v0 - v2), 0); cnt += 1
				if (v1 < 0.0) != (v3 < 0.0): p += Vector3(1, v1 / (v1 - v3), 0); cnt += 1
				if (v4 < 0.0) != (v6 < 0.0): p += Vector3(0, v4 / (v4 - v6), 1); cnt += 1
				if (v5 < 0.0) != (v7 < 0.0): p += Vector3(1, v5 / (v5 - v7), 1); cnt += 1
				if (v0 < 0.0) != (v4 < 0.0): p += Vector3(0, 0, v0 / (v0 - v4)); cnt += 1
				if (v1 < 0.0) != (v5 < 0.0): p += Vector3(1, 0, v1 / (v1 - v5)); cnt += 1
				if (v2 < 0.0) != (v6 < 0.0): p += Vector3(0, 1, v2 / (v2 - v6)); cnt += 1
				if (v3 < 0.0) != (v7 < 0.0): p += Vector3(1, 1, v3 / (v3 - v7)); cnt += 1
				p /= cnt
				# Gradient (points from solid to air = outward normal).
				var g := Vector3(
					(v1 + v3 + v5 + v7) - (v0 + v2 + v4 + v6),
					(v2 + v3 + v6 + v7) - (v0 + v1 + v4 + v5),
					(v4 + v5 + v6 + v7) - (v0 + v1 + v2 + v3))
				cell_vert[(z * c_n + y) * c_n + x] = verts.size()
				verts.append((Vector3(x, y, z) + p - Vector3.ONE) * voxel)
				norms.append(g.normalized())
	# Pass 2: quads across sign-changing edges owned by inner cells.
	for z in range(1, n + 1):
		for y in range(1, n + 1):
			for x in range(1, n + 1):
				var i0 := z * s2 + y * s + x
				var a := d[i0] < 0.0
				var ci := (z * c_n + y) * c_n + x
				# Edge along +x from sample (x,y,z): cells (x,y-1,z-1),(x,y,z-1),(x,y,z),(x,y-1,z)
				if a != (d[i0 + 1] < 0.0):
					_quad(idx, cell_vert, ci - c_n * c_n - c_n, ci - c_n * c_n, ci, ci - c_n, a)
				if a != (d[i0 + s] < 0.0):
					_quad(idx, cell_vert, ci - c_n * c_n - 1, ci - 1, ci, ci - c_n * c_n, a)
				if a != (d[i0 + s2] < 0.0):
					_quad(idx, cell_vert, ci - c_n - 1, ci - c_n, ci, ci - 1, a)
	return {"vertices": verts, "normals": norms, "indices": idx}


static func _quad(idx: PackedInt32Array, cv: PackedInt32Array, c0: int, c1: int, c2: int, c3: int, flip: bool) -> void:
	var a := cv[c0]
	var b := cv[c1]
	var c := cv[c2]
	var e := cv[c3]
	if a < 0 or b < 0 or c < 0 or e < 0:
		return
	if flip:
		idx.append_array(PackedInt32Array([a, c, b, a, e, c]))
	else:
		idx.append_array(PackedInt32Array([a, b, c, a, c, e]))
