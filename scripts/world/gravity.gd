class_name Gravity
extends RefCounted
## One gravity system for everything. Any node in the "gravity_source" group
## with `gravity_at(world_pos) -> Vector3` contributes.

const GROUP := "gravity_source"


static func at(tree: SceneTree, world_pos: Vector3) -> Vector3:
	var g := Vector3.ZERO
	for src in tree.get_nodes_in_group(GROUP):
		g += src.call("gravity_at", world_pos)
	return g


## Time-dilation factor (dτ/dt) at a position: product over black holes.
## 1.0 = normal time, 0.0 = frozen at the horizon.
static func time_dilation(tree: SceneTree, world_pos: Vector3) -> float:
	var f := 1.0
	for src in tree.get_nodes_in_group(GROUP):
		if src.has_method("time_dilation"):
			f *= float(src.call("time_dilation", world_pos))
	return f


## Planet-style gravity: g_surface at the surface, 1/r^2 outside, linear inside.
static func point_mass(center: Vector3, world_pos: Vector3, radius: float, g_surface: float) -> Vector3:
	var d := center - world_pos
	var r := d.length()
	if r < 0.001:
		return Vector3.ZERO
	var mag := g_surface * (radius * radius) / (r * r) if r > radius else g_surface * r / radius
	return d / r * mag
