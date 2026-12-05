class_name Conveyor
extends Building
## A conveyor belt segment from `position` (start) to `end_point` (both world,
## both can float above the ground: belts go up and down ramps).
## Host: rocks on the belt ride along it (velocity is driven, so ramps are
## predictable); loose rocks near the start get sucked onto it (miners and
## players can drop rocks in). At the end they continue onto the next belt or
## drop off: into a Snack Cannon hopper or the Compressor if you aimed it there.

@export var end_point: Vector3 = Vector3.ZERO

## Visual belt surface (scrolling chevrons).
const BELT_SHADER := preload("res://shaders/conveyor_belt.gdshader")

var _belt_mat: ShaderMaterial
var _built_for: Array = []  ## [start, end] the current visuals were made for


func length() -> float:
	return global_position.distance_to(end_point)


func direction() -> Vector3:
	return (end_point - global_position).normalized()


## Speed (m/s), with the Greased Belts skill.
func speed() -> float:
	var w := world()
	return Balance.BELT_SPEED * (w.upgrades.mult("fast_belts", 1.6) if w else 1.0)


## Belts orient along themselves, not to the ground.
func align_to_surface() -> void:
	var w := world()
	var up := Vector3.UP
	if w:
		up = (global_position - w.planet.global_position).normalized()
	var fwd := end_point - global_position
	if fwd.length() < 0.05:
		return
	fwd = fwd.normalized()
	var side := fwd.cross(up)
	if side.length() < 0.01:
		side = fwd.cross(Vector3.RIGHT)
	side = side.normalized()
	var b_up := side.cross(fwd).normalized()
	global_basis = Basis(side, b_up, -fwd)
	if _built_for != [global_position, end_point]:
		_rebuild()


## Ghost/preview: move both ends and rebuild.
func set_points(a: Vector3, b: Vector3) -> void:
	global_position = a
	end_point = b
	align_to_surface()


func host_tick(delta: float) -> void:
	var w := world()
	var a := global_position
	var len := length()
	if len < 0.2:
		return
	var dir := direction()
	var up := global_basis.y
	var spd := speed()
	var moving := false
	var now := Time.get_ticks_msec()
	for n: Node in w.rocks.get_children():
		var r := n as Rock
		if r == null or r.holder != 0 or int(r.get_meta("launched_until", 0)) > now:
			continue
		var rel := r.global_position - a
		var t := rel.dot(dir)
		if t < -2.2 or t > len + 0.3:
			continue
		var on_line := a + dir * clampf(t, 0.0, len)
		var off := r.global_position - on_line
		var h := off.dot(up)
		var lateral := (off - up * h).length()
		if t < 0.0 or (t < 0.6 and lateral > 0.8):
			# Intake funnel: pull loose rocks near the start onto the belt.
			if rel.length() < Balance.BELT_INTAKE and h > -1.0 and h < 2.5:
				var to := (a + up * 0.5) - r.global_position
				r.linear_velocity = r.linear_velocity.lerp(to.normalized() * spd * 1.4, clampf(delta * 6.0, 0.0, 1.0))
				moving = true
			continue
		if lateral > 0.85 or h < -0.4 or h > 1.4:
			continue
		# Ride: along the belt + spring onto the belt surface (counters gravity).
		var target := on_line + up * (0.25 + r.size * 0.35)
		var v := dir * spd + (target - r.global_position) * 8.0
		r.linear_velocity = v
		r.angular_velocity = r.angular_velocity.lerp(Vector3.ZERO, clampf(delta * 4.0, 0.0, 1.0))
		r.set_meta("on_belt_until", now + 150)
		moving = true
		if t > len - 0.15 and _next_belt() == null:
			# Off the end: a little toss forward, then gravity does the rest.
			r.linear_velocity = dir * spd + up * 0.5
			r.set_meta("launched_until", now + 400)
	working = moving


func _next_belt() -> Conveyor:
	for b: Node in get_tree().get_nodes_in_group("buildings"):
		var c := b as Conveyor
		if c and c != self and c.global_position.distance_to(end_point) < 0.6:
			return c
	return null


func _build_visuals() -> void:
	# Built lazily by align_to_surface (needs both ends).
	pass


func _rebuild() -> void:
	for c in get_children():
		if c is MeshInstance3D:
			c.queue_free()
	_built_for = [global_position, end_point]
	var len := length()
	if len < 0.1:
		return
	var dark := _mat("graphite", PropModels.GRAPHITE, 0.0, 0.6)
	var orange := _mat("orange", PropModels.ORANGE)
	var cream := _mat("cream", PropModels.CREAM)
	# Local frame: -Z = along the belt, +Y = belt up, centered on the segment.
	var mid := Vector3(0, 0, -len * 0.5)
	# Belt surface.
	if _belt_mat == null and not preview:
		_belt_mat = ShaderMaterial.new()
		_belt_mat.shader = BELT_SHADER
	var surf := _mesh(self, box(Vector3(0.9, 0.06, len)), _belt_mat if not preview else _ghost_mat, mid + Vector3(0, 0.05, 0))
	if not preview:
		surf.set_instance_shader_parameter("belt_len", len)
	# Side rails + bed.
	for x: float in [-0.52, 0.52]:
		_mesh(self, box(Vector3(0.12, 0.22, len + 0.1)), orange, mid + Vector3(x, 0.08, 0))
	_mesh(self, box(Vector3(1.0, 0.12, len)), dark, mid + Vector3(0, -0.06, 0))
	# Rollers at both ends.
	for z: float in [0.0, -len]:
		_mesh(self, cyl(0.12, 0.12, 1.0), cream, Vector3(0, 0.02, z), Vector3(0, 0, PI / 2))
	# Support legs straight down to the ground (planet "down"), every ~1.8 m.
	var w := world()
	var steps := maxi(1, int(len / 1.8))
	var inv := global_transform.affine_inverse()
	for i in steps + 1:
		var tz := -len * float(i) / float(steps)
		var top := global_transform * Vector3(0, -0.12, tz)
		if w == null:
			break
		var g_up := (top - w.planet.global_position).normalized()
		var ground := w.ground_point(g_up)
		var h := (top - ground).dot(g_up)
		if h < 0.15:
			continue
		var side := g_up.cross(direction()).normalized()
		var basis_w := Basis(side, g_up, side.cross(g_up)).orthonormalized()
		var leg := _mesh(self, box(Vector3(0.12, h, 0.12)), dark, Vector3.ZERO)
		leg.transform = inv * Transform3D(basis_w, top - g_up * h * 0.5)
		var foot := _mesh(self, box(Vector3(0.4, 0.05, 0.4)), dark, Vector3.ZERO)
		foot.transform = inv * Transform3D(basis_w, ground)
	# Intake funnel lip at the start.
	var lip := _mesh(self, torus(0.55, 0.68), orange, Vector3(0, 0.25, 0.05), Vector3(PI / 2, 0, 0))
	lip.scale = Vector3(1, 1, 0.5)


func _animate(_delta: float) -> void:
	if _belt_mat:
		_belt_mat.set_shader_parameter("speed", speed())


## Where an end can snap to: other belts' ends/starts, machine intakes and the compressor.
static func snap_points(w: World, ends: bool) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for b: Node in w.buildings.get_children():
		var c := b as Conveyor
		if c:
			out.append(c.global_position if ends else c.end_point)
			continue
		var bld := b as Building
		if bld == null:
			continue
		var port := bld.belt_port(ends)
		if port != Vector3.INF:
			out.append(port)
	if ends and w.compressor:
		out.append(w.compressor.intake_point() + (w.compressor.intake_point() - w.planet.global_position).normalized() * 1.5)
	return out
