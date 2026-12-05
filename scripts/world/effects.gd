class_name Effects
extends Node3D
## One-shot sounds and particle bursts. `play_at` can be called locally or as
## an RPC from the host so everyone hears it.

const SOUNDS := {
	"break": preload("res://audio/sfx/kenney/explosionCrunch_000.ogg"),
	"throw": preload("res://audio/sfx/throw.wav"),
	"crunch": preload("res://audio/sfx/kenney/impactMetal_000.ogg"),
	"gulp": preload("res://audio/sfx/kenney/slime_000.ogg"),
	"rumble": preload("res://audio/sfx/rumble.wav"),
	"collapse": preload("res://audio/sfx/collapse.wav"),
	"boom": preload("res://audio/sfx/kenney/lowFrequency_explosion_000.ogg"),
	"pop": preload("res://audio/sfx/pop.wav"),
	"grab": preload("res://audio/sfx/kenney/forceField_000.ogg"),
	"pocket": preload("res://audio/ui/select_002.ogg"),
	"build": preload("res://audio/sfx/kenney/impactMetal_002.ogg"),
	"launch": preload("res://audio/sfx/kenney/laserSmall_002.ogg"),
	"deny": preload("res://audio/ui/error_002.ogg"),
}
## Camera shake strength (at the source) per sound.
const SHAKE := {"collapse": 1.0, "boom": 0.8, "pop": 0.6, "break": 0.12, "rumble": 0.3}
const VOLUME := {"collapse": 6.0, "pop": 4.0, "rumble": 4.0, "gulp": 0.0, "break": -2.0}
const LAYER_DUST: Array[Color] = [Color(0.75, 0.65, 0.7), Color(1.0, 0.5, 0.2), Color(0.3, 0.9, 1.0)]

var _dust_materials: Array[ParticleProcessMaterial] = []
var _dust_mesh: QuadMesh


func _ready() -> void:
	for c in LAYER_DUST:
		_dust_materials.append(_make_dust(c))
	_dust_mesh = QuadMesh.new()
	_dust_mesh.size = Vector2(1.2, 1.2)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/trail_particle.gdshader")
	m.set_shader_parameter("energy", 1.2)
	_dust_mesh.material = m


func _make_dust(c: Color) -> ParticleProcessMaterial:
	var _dust_material := ParticleProcessMaterial.new()
	_dust_material.direction = Vector3.UP
	_dust_material.spread = 70.0
	_dust_material.initial_velocity_min = 3.0
	_dust_material.initial_velocity_max = 9.0
	_dust_material.gravity = Vector3.ZERO
	_dust_material.damping_min = 2.0
	_dust_material.damping_max = 4.0
	_dust_material.scale_min = 0.8
	_dust_material.scale_max = 2.0
	var grad := Gradient.new()
	grad.set_color(0, Color(c, 0.9))
	grad.set_color(1, Color(c, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = grad
	_dust_material.color_ramp = ramp
	return _dust_material


@rpc("authority", "call_local", "unreliable")
func play_at(sound: String, pos: Vector3) -> void:
	if not SOUNDS.has(sound):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = SOUNDS[sound]
	p.volume_db = VOLUME.get(sound, 0.0)
	p.unit_size = 12.0
	p.max_distance = 300.0
	p.pitch_scale = randf_range(0.9, 1.1)
	add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)
	if SHAKE.has(sound):
		var lp := get_tree().get_first_node_in_group("local_player") as Player
		if lp:
			var falloff := clampf(1.0 - lp.global_position.distance_to(pos) / 80.0, 0.0, 1.0)
			lp.add_shake(float(SHAKE[sound]) * falloff)


## Dust burst when a tile breaks (local, every peer runs it from the signal).
func burst(pos: Vector3, normal: Vector3, layer: int) -> void:
	play_at("break", pos)
	if DisplayServer.get_name() == "headless":
		return
	var gp := GPUParticles3D.new()
	gp.one_shot = true
	gp.amount = 48
	gp.lifetime = 1.4
	gp.explosiveness = 0.95
	gp.local_coords = false
	gp.process_material = _dust_materials[clampi(layer, 0, 2)]
	gp.draw_pass_1 = _dust_mesh
	add_child(gp)
	gp.global_position = pos
	gp.look_at(pos + normal, normal.cross(Vector3.RIGHT).normalized() if absf(normal.dot(Vector3.RIGHT)) < 0.9 else Vector3.UP)
	gp.rotate_object_local(Vector3.RIGHT, -PI / 2.0)
	gp.emitting = true
	gp.finished.connect(gp.queue_free)
