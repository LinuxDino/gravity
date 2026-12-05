class_name Player
extends CharacterBody3D
## First-person astronaut. Walks on round planets (gravity from Gravity.at),
## jumps, and has a small jetpack. Each player owns its own body (client-side
## movement, synced to others by the MultiplayerSynchronizer).

signal spaghettified(player: Player)

const COLORS: Array[Color] = [
	Color(1.0, 0.55, 0.15),  # orange
	Color(0.25, 0.75, 1.0),  # sky blue
	Color(0.55, 1.0, 0.35),  # lime
	Color(1.0, 0.35, 0.75),  # pink
]
const AVATAR_LAYER := 2

@export var peer_id: int = 1
@export var slot: int = 0
@export var display_name: String = "Snacker"
@export var talking: bool = false
@export var look_pitch: float = 0.0
@export var mining: bool = false
@export var beam_end: Vector3 = Vector3.ZERO
@export var jetting: bool = false
## JSON of the owner's cosmetics (Profile), synced so everyone sees the hat.
@export var cosmetics: String = "":
	set(v):
		cosmetics = v
		if is_node_ready():
			_apply_color()
## 0 none, 1 wave, 2 dance (synced).
@export var emote: int = 0
## Being stretched into spaghetti (synced so friends can laugh).
@export var spaghetti: bool = false
## Name of the rock this player carries ("" = none). Set by the host.
var held_rock_name: String = ""

@export_group("Movement")
@export var walk_speed: float = 6.0
@export var sprint_speed: float = 10.0
@export var ground_accel: float = 50.0
@export var air_accel: float = 8.0
@export var jump_speed: float = 7.0
@export var jetpack_accel: float = 22.0
@export var jetpack_fuel_max: float = 3.0
@export var mouse_sensitivity: float = 0.0025
@export var stick_sensitivity: float = 3.0

var jetpack_fuel: float = 3.0
var spawn_point: Vector3 = Vector3.ZERO
var up: Vector3 = Vector3.UP
var time_dilation: float = 1.0
var _shake: float = 0.0
var _spaghetti_t: float = 0.0
var _spaghetti_dir: Vector3 = Vector3.UP
var _flame: GPUParticles3D
var _emote_t: float = 0.0
var _step_dist: float = 0.0
var _was_on_floor: bool = true
var _feet: AudioStreamPlayer3D
const STEPS: Array[AudioStream] = [
	preload("res://audio/sfx/step_0.wav"), preload("res://audio/sfx/step_1.wav"),
	preload("res://audio/sfx/step_2.wav"), preload("res://audio/sfx/step_3.wav"),
]
const LAND := preload("res://audio/sfx/land.wav")
var build: BuildController
## Ship we're sitting in (null = on foot) and seat index (0 = pilot).
var vehicle: Ship = null
var seat: int = -1

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var avatar: Node3D = $Avatar
@onready var voice: VoiceChat = $Voice
@onready var name_label: Label3D = $Avatar/NameLabel
@onready var visor: MeshInstance3D = $Avatar/Helmet/Visor


func _enter_tree() -> void:
	set_multiplayer_authority(peer_id)


func _ready() -> void:
	var jet_stream := preload("res://audio/sfx/kenney/thrusterFire_000.ogg") as AudioStreamOggVorbis
	jet_stream.loop = true
	($Avatar/Backpack/Jet as AudioStreamPlayer3D).stream = jet_stream
	collision_layer = 2
	collision_mask = 1
	_build_flame()
	_feet = AudioStreamPlayer3D.new()
	_feet.unit_size = 4.0
	_feet.volume_db = -8.0
	add_child(_feet)
	build = BuildController.new()
	build.name = "Build"
	add_child(build)
	_apply_color()
	if is_local():
		add_to_group("local_player")
		display_name = Net.local_name()
		var mine: Dictionary = Profile.cosmetics.duplicate()
		if not Profile.hat_unlocked(int(mine["hat"])):
			mine["hat"] = 0
		cosmetics = JSON.stringify(mine)
		camera.current = true
		camera.cull_mask &= ~(1 << (AVATAR_LAYER - 1)) # don't see your own avatar
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		camera.current = false


func is_local() -> bool:
	return multiplayer.multiplayer_peer != null and is_multiplayer_authority()


func _apply_color() -> void:
	var parsed: Variant = JSON.parse_string(cosmetics) if cosmetics != "" else {}
	var c := AvatarStyle.apply(avatar, parsed if parsed is Dictionary else {}, slot)
	name_label.modulate = c.lightened(0.3)


func _process(delta: float) -> void:
	name_label.text = display_name
	if is_local():
		talking = voice.is_talking()
	# Silly talking bob + visor glow, visible to everyone else.
	var t := Time.get_ticks_msec() / 1000.0
	var vmat := visor.get_active_material(0) as StandardMaterial3D
	if vmat:
		vmat.emission_energy_multiplier = lerpf(vmat.emission_energy_multiplier, 2.5 if talking else 0.4, 10.0 * delta)
	avatar.get_node("Helmet").position.y = 1.65 + (sin(t * 22.0) * 0.03 if talking else 0.0)
	head.rotation.x = look_pitch
	if _flame:
		_flame.emitting = jetting
	_update_emote(delta)
	_footsteps(delta)
	# Spaghettification: stretch toward the hole.
	var stretch := 1.0
	if spaghetti:
		stretch = 1.0 + 4.0 * clampf(_spaghetti_t / 0.8, 0.0, 1.0)
		_spaghetti_t += delta
	else:
		_spaghetti_t = 0.0
	avatar.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch))
	if is_local():
		camera.fov = Settings.fov + (stretch - 1.0) * 18.0
		_shake = move_toward(_shake, 0.0, delta * 1.5)
		var s := _shake * _shake * 0.6
		camera.h_offset = randf_range(-s, s)
		camera.v_offset = randf_range(-s, s)
	var jet := $Avatar/Backpack/Jet as AudioStreamPlayer3D
	if jetting and not jet.playing:
		jet.play()
	elif not jetting and jet.playing:
		jet.stop()
	avatar.get_node("Helmet").rotation.x = look_pitch * 0.5


func _unhandled_input(event: InputEvent) -> void:
	if not is_local() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if is_pilot():
			return # the ship steers with the mouse
		_look(Vector2(mm.relative.x, mm.relative.y * (-1.0 if Settings.invert_y else 1.0)) * mouse_sensitivity * Settings.mouse_sensitivity)
	elif event.is_action_pressed("voice_mute"):
		voice.muted = not voice.muted
	elif build and build.active:
		return  # D-pad left/right raise/lower belts while building
	elif event.is_action_pressed("emote_wave"):
		_start_emote(1)
	elif event.is_action_pressed("emote_dance"):
		_start_emote(2)


func _start_emote(which: int) -> void:
	emote = which
	_emote_t = 0.0


func add_shake(amount: float) -> void:
	_shake = clampf(_shake + amount, 0.0, 1.5)


func _build_flame() -> void:
	_flame = GPUParticles3D.new()
	_flame.amount = 40
	_flame.lifetime = 0.35
	_flame.local_coords = false
	_flame.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.DOWN
	pm.spread = 12.0
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 8.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 0.9
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.5, 1.0))
	g.set_color(1, Color(1.0, 0.3, 0.05, 0.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = g
	pm.color_ramp = ramp
	_flame.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.35)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/trail_particle.gdshader")
	m.set_shader_parameter("energy", 4.0)
	q.material = m
	_flame.draw_pass_1 = q
	_flame.position = Vector3(0, -0.4, 0.05)
	$Avatar/Backpack.add_child(_flame)


func set_vehicle(ship: Ship, seat_index: int) -> void:
	vehicle = ship
	seat = seat_index
	seat_yaw = 0.0
	collision_layer = 0 if ship else 2
	collision_mask = 0 if ship else 1
	if ship and seat_index == 0:
		look_pitch = 0.0
	if ship and is_local() and build:
		build.set_active(false)


func is_pilot() -> bool:
	return vehicle != null and seat == 0


@rpc("any_peer", "call_local", "reliable")
func exit_vehicle(at: Vector3) -> void:
	set_vehicle(null, -1)
	global_position = at
	velocity = Vector3.ZERO


## Footsteps from movement (works for remote players too: uses synced position).
var _last_pos: Vector3 = Vector3.ZERO


func _footsteps(delta: float) -> void:
	if DisplayServer.get_name() == "headless" or vehicle != null:
		_last_pos = global_position
		return
	var moved := global_position - _last_pos
	_last_pos = global_position
	var grounded := is_on_floor() if is_local() else moved.dot(up) > -0.5 * delta and not jetting
	if is_local() and grounded and not _was_on_floor:
		_feet.stream = LAND
		_feet.play()
	_was_on_floor = grounded
	var horizontal := (moved - up * moved.dot(up)).length()
	if grounded and horizontal < 2.0:
		_step_dist += horizontal
		if _step_dist > 1.7:
			_step_dist = 0.0
			_feet.stream = STEPS[randi() % STEPS.size()]
			_feet.pitch_scale = randf_range(0.9, 1.15)
			_feet.play()


func _update_emote(delta: float) -> void:
	var arm := avatar.get_node("ArmR") as Node3D
	var prop := avatar.get_node_or_null("Helmet/Hat/Propeller") as Node3D
	if prop:
		prop.rotate_object_local(Vector3.UP, delta * (25.0 if jetting or emote == 2 else 3.0))
	if emote == 0:
		arm.rotation.z = lerpf(arm.rotation.z, -0.35, delta * 8.0)
		avatar.rotation.y = lerpf(avatar.rotation.y, 0.0, delta * 8.0)
		return
	_emote_t += delta
	if emote == 1:
		arm.rotation.z = -2.6 + sin(_emote_t * 12.0) * 0.5
	elif emote == 2:
		avatar.rotation.y = _emote_t * 9.0
		avatar.position.y = absf(sin(_emote_t * 10.0)) * 0.25
	if _emote_t > 2.2 and is_local():
		emote = 0
		avatar.position.y = 0.0


func aim_direction() -> Vector3:
	return -head.global_basis.z.normalized()


## Passengers turn their head inside the seat (the seat itself is fixed).
var seat_yaw: float = 0.0


func _look(delta_look: Vector2) -> void:
	if vehicle != null:
		if not is_pilot():
			seat_yaw = clampf(seat_yaw - delta_look.x, -2.6, 2.6)
		look_pitch = clampf(look_pitch - delta_look.y, -1.45, 1.45)
		return
	rotate_object_local(Vector3.UP, -delta_look.x)
	look_pitch = clampf(look_pitch - delta_look.y, -1.45, 1.45)


func _physics_process(delta: float) -> void:
	if vehicle != null:
		if not is_instance_valid(vehicle):
			set_vehicle(null, -1)
		else:
			global_transform = vehicle.seat_transform(seat) * Transform3D(Basis(Vector3.UP, seat_yaw if not is_pilot() else 0.0), Vector3.ZERO)
			velocity = vehicle.linear_velocity
			if is_local() and not is_pilot():
				var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
				if stick != Vector2.ZERO:
					_look(stick * stick_sensitivity * Settings.stick_sensitivity * delta)
			return
	if not is_local():
		return
	var w := get_tree().get_first_node_in_group("world") as World
	if w:
		jetpack_fuel_max = 3.0 * w.upgrades.factor("jetpack")
	var g := Gravity.at(get_tree(), global_position)
	time_dilation = Gravity.time_dilation(get_tree(), global_position)
	if g.length() > 0.01:
		up = -g.normalized()
	_align_to_up(delta)
	up_direction = up

	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if Settings.invert_y:
		stick.y = -stick.y
	if stick != Vector2.ZERO:
		_look(stick * stick_sensitivity * Settings.stick_sensitivity * delta)

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if spaghetti:
		input = Vector2.ZERO
	var basis_now := global_transform.basis
	var wish := (basis_now.x * input.x + basis_now.z * input.y)
	wish = (wish - up * wish.dot(up)).normalized() * input.length()
	var speed := (sprint_speed if Input.is_action_pressed("sprint") else walk_speed) * (w.upgrades.mult("moon_boots", 1.2) if w else 1.0)

	var v_up := up * velocity.dot(up)
	var v_tan := velocity - v_up
	var accel := ground_accel if is_on_floor() else air_accel
	v_tan = v_tan.move_toward(wish * speed, accel * delta)
	v_up += g * delta

	if is_on_floor():
		jetpack_fuel = minf(jetpack_fuel + delta * 1.5, jetpack_fuel_max)
		if Input.is_action_just_pressed("jump"):
			v_up = up * jump_speed * (w.upgrades.mult("moon_boots", 1.2) if w else 1.0)
	jetting = false
	if not is_on_floor() and Input.is_action_pressed("jump") and jetpack_fuel > 0.0:
		v_up += up * jetpack_accel * delta
		jetpack_fuel = maxf(jetpack_fuel - delta, 0.0)
		jetting = true

	velocity = v_tan + v_up
	move_and_slide()
	_check_horizon()


## Keep the body upright relative to local gravity, preserving facing.
func _align_to_up(delta: float) -> void:
	var b := global_transform.basis
	var cur_up := b.y.normalized()
	var target := cur_up.slerp(up, clampf(delta * 10.0, 0.0, 1.0)).normalized()
	var fwd := -b.z
	fwd = (fwd - target * fwd.dot(target))
	if fwd.length() < 0.01:
		fwd = target.cross(b.x)
	fwd = fwd.normalized()
	var x := fwd.cross(target).normalized()
	global_transform.basis = Basis(x, target, -fwd)


func _check_horizon() -> void:
	if spaghetti:
		if _spaghetti_t > 0.9:
			spaghetti = false
			respawn()
			spaghettified.emit(self)
		return
	for st: Node in get_tree().get_nodes_in_group("stars"):
		var star := st as Rock
		if star.global_position.distance_to(global_position) < star.size * Balance.STAR_BURN:
			respawn()
			spaghettified.emit(self)
			return
	for src in get_tree().get_nodes_in_group(Gravity.GROUP):
		var hole := src as BlackHole
		if hole and hole.active and hole.distance_to_horizon(global_position) < maxf(0.3, hole.horizon_radius * 0.6):
			spaghetti = true
			_spaghetti_t = 0.0
			add_shake(0.8)
			return


func respawn() -> void:
	velocity = Vector3.ZERO
	global_position = spawn_point
	jetpack_fuel = jetpack_fuel_max
