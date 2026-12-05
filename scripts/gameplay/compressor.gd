class_name Compressor
extends Node3D
## Snack Corp Compressor Core. Feed it rock; when it's dense enough it
## collapses into a black hole. Host decides; state syncs to everyone.

signal collapse_started
signal collapsed

enum State { CHARGING, COLLAPSING, DONE }

@export var mass_fed: float = 0.0
@export var target_mass: float = 45.0
@export var state: int = State.CHARGING:
	set(value):
		if value != state and value == State.COLLAPSING:
			_collapse_t = 0.0
			collapse_started.emit()
		state = value

var _collapse_t: float = 0.0
const COLLAPSE_TIME := 3.0

@onready var core: MeshInstance3D = $Core
@onready var core_light: OmniLight3D = $Core/Light
@onready var label: Label3D = $Label
@onready var ring: Node3D = $Ring


func _ready() -> void:
	PropModels.build_compressor(self, ring)
	label.position.y = 8.2
	var hum := AudioStreamPlayer3D.new()
	var st: AudioStreamOggVorbis = load("res://audio/sfx/kenney/spaceEngineLow_000.ogg")
	st.loop = true
	hum.stream = st
	hum.unit_size = 4.0
	hum.volume_db = -10.0
	hum.name = "Hum"
	core.add_child(hum)
	if DisplayServer.get_name() != "headless":
		hum.play()


func density() -> float:
	return clampf(mass_fed / maxf(target_mass, 0.001), 0.0, 1.0)


func intake_point() -> Vector3:
	return core.global_position


## Host: a rock went in.
func feed(amount: float) -> void:
	amount *= Upgrades.team_mult(get_tree(), "snack_science", 1.25)
	if state != State.CHARGING:
		return
	mass_fed += amount
	if mass_fed >= target_mass:
		state = State.COLLAPSING


## Host: after a pop, get some of the mass back and start charging again.
func reset_after_pop() -> void:
	mass_fed = target_mass * Balance.POP_REFUND
	state = State.CHARGING


func _process(delta: float) -> void:
	var d := density()
	var t := Time.get_ticks_msec() / 1000.0
	ring.rotate_object_local(Vector3.UP, delta * (0.4 + d * 3.0))
	match state:
		State.CHARGING:
			# Denser = smaller, brighter, angrier.
			var s := lerpf(1.6, 0.7, d) * (1.0 + sin(t * (2.0 + d * 10.0)) * 0.04 * d)
			core.scale = Vector3.ONE * s
			core_light.light_energy = 1.0 + d * 5.0
			core.set_instance_shader_parameter("heat", d)
			($Core/Hum as AudioStreamPlayer3D).pitch_scale = 0.7 + d * 0.9
			label.text = "COMPRESSOR CORE\nDENSITY %d%%\n%s" % [int(d * 100.0), _quip(d)]
		State.COLLAPSING:
			_collapse_t += delta
			var k := clampf(_collapse_t / COLLAPSE_TIME, 0.0, 1.0)
			core.scale = Vector3.ONE * lerpf(0.7, 0.02, k * k)
			core_light.light_energy = 6.0 + k * 40.0
			label.text = "!!! CRITICAL DENSITY !!!\nSTAND BACK (OR DON'T)"
			if _collapse_t >= COLLAPSE_TIME and multiplayer.is_server():
				state = State.DONE
				collapsed.emit()
		State.DONE:
			($Core/Hum as AudioStreamPlayer3D).stop()
			core.visible = false
			core_light.light_energy = 0.0
			label.text = "COMPRESSOR CORE\nOUTPUT: ONE (1) BLACK HOLE\nKEEP IT FED"
	if state != State.DONE:
		core.visible = true


func _quip(d: float) -> String:
	if d < 0.1:
		return "Feed me rocks."
	if d < 0.4:
		return "More. MORE."
	if d < 0.7:
		return "Getting dense in here."
	if d < 0.9:
		return "Spacetime is complaining."
	return "Any second now..."
