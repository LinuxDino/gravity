class_name DysonSwarm
extends Node3D
## Dyson panels on three gyroscope rings around the black hole.
## `segments` is synced; panels are drawn locally from it. Each panel makes
## energy (more when the hole is well fed).

@export var segments: int = 0:
	set(v):
		segments = clampi(v, 0, Balance.DYSON_RINGS * Balance.DYSON_SLOTS_PER_RING)
		_dirty = true

const RING_TILTS: Array[Vector3] = [Vector3(0.44, 0, 0), Vector3(1.48, 0.6, 0), Vector3(-0.96, -0.9, 0)]

var hole: BlackHole
var _rings: Array[Node3D] = []
var _dirty: bool = true
var _panel_mesh: BoxMesh
var _panel_mat: StandardMaterial3D
var _frame_mat: StandardMaterial3D


func _ready() -> void:
	_panel_mesh = BoxMesh.new()
	_panel_mesh.size = Vector3(1.0, 0.08, 1.4)
	_panel_mat = StandardMaterial3D.new()
	_panel_mat.albedo_color = Color(0.04, 0.06, 0.14)
	_panel_mat.metallic = 1.0
	_panel_mat.roughness = 0.1
	_panel_mat.emission_enabled = true
	_panel_mat.emission = Color(0.2, 0.45, 1.0)
	_panel_mat.emission_energy_multiplier = 0.25
	_frame_mat = StandardMaterial3D.new()
	_frame_mat.albedo_color = Color(1.0, 0.75, 0.2)
	_frame_mat.emission_enabled = true
	_frame_mat.emission = Color(1.0, 0.6, 0.15)
	_frame_mat.emission_energy_multiplier = 1.5
	for i in Balance.DYSON_RINGS:
		var r := Node3D.new()
		r.rotation = RING_TILTS[i]
		add_child(r)
		_rings.append(r)


func ring_radius() -> float:
	return (hole.horizon_radius if hole else 1.0) * Balance.DYSON_RADIUS_RS


## World position of a slot (where the next panel goes).
func slot_position(index: int) -> Vector3:
	var ring := index % Balance.DYSON_RINGS
	var k := index / Balance.DYSON_RINGS
	var a := float(k) / Balance.DYSON_SLOTS_PER_RING * TAU
	var b := _rings[ring].global_basis.orthonormalized()
	return global_position + b * (Vector3(cos(a), 0, sin(a)) * ring_radius())


func energy_rate(accretion: float) -> float:
	return segments * Balance.SEGMENT_ENERGY * (1.0 + accretion * Balance.ACCRETION_BONUS)


func _process(delta: float) -> void:
	if hole == null:
		return
	visible = hole.active and segments > 0
	global_position = hole.global_position
	for i in _rings.size():
		_rings[i].rotate_object_local(Vector3.UP, delta * (0.05 + i * 0.03))
	if _dirty:
		_dirty = false
		_rebuild()
	var s := ring_radius() / Balance.DYSON_RADIUS_RS
	scale = Vector3.ONE * maxf(s, 0.01) / maxf(_built_scale, 0.01)


var _built_scale: float = 1.0


func _rebuild() -> void:
	for r in _rings:
		for c in r.get_children():
			c.queue_free()
	scale = Vector3.ONE
	_built_scale = ring_radius() / Balance.DYSON_RADIUS_RS
	var rad := ring_radius()
	for i in segments:
		var ring := _rings[i % Balance.DYSON_RINGS]
		var k := i / Balance.DYSON_RINGS
		var a := float(k) / Balance.DYSON_SLOTS_PER_RING * TAU
		var p := Vector3(cos(a), 0, sin(a)) * rad
		var panel := MeshInstance3D.new()
		panel.mesh = _panel_mesh
		panel.material_override = _panel_mat
		var size := rad * 0.16
		panel.transform = Transform3D(Basis.looking_at(-p.normalized(), Vector3.UP).scaled(Vector3(size, size, size)), p)
		panel.rotate_object_local(Vector3.RIGHT, PI / 2)
		ring.add_child(panel)
		for edge in [-0.7, 0.7]:
			var frame := MeshInstance3D.new()
			var fm := BoxMesh.new()
			fm.size = Vector3(1.1, 0.1, 0.06)
			frame.mesh = fm
			frame.material_override = _frame_mat
			frame.transform = panel.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, edge))
			ring.add_child(frame)
	# Thin guide rings so the structure reads even when half built.
	for r in _rings:
		var t := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = rad * 0.995
		tm.outer_radius = rad * 1.005
		tm.rings = 96
		t.mesh = tm
		t.material_override = _frame_mat
		r.add_child(t)
