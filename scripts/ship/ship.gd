class_name Ship
extends RigidBody3D
## JUNK-01, the co-op ship. Seat 0 is the pilot; seats 1-3 are passengers.
## The pilot's machine simulates the ship (multiplayer authority moves to the
## pilot when they sit down; the host owns it when nobody flies).
## Flight is "6DOF-light": move with the left stick, rise/sink with A/B,
## steer with the right stick or mouse. It auto-levels near planets.

## Hull scale: the model is designed ~10.5 m long; the flying ship is this much bigger.
const SCALE := 1.45
const HULL_CUTOUT := preload("res://shaders/hull_cutout.gdshader")
const CANOPY_GLASS := preload("res://shaders/canopy_glass.gdshader")
## Seat = where the player's feet go (ship-local metres); eyes are ~1.65 m above.
## (Same as ShipCabin.SEATS: pilot deck, then three cabin seats.)
const SEATS: Array[Vector3] = [Vector3(0, -0.65, -3.55), Vector3(-1.15, -1.7, -0.9), Vector3(1.15, -1.7, -0.9), Vector3(0, -1.7, 1.7)]
const EXIT_OFFSET := Vector3(3.4, -1.0, -1.2) * SCALE

@export var pilot_id: int = 0
@export var thrust: float = 26.0
@export var boost_mult: float = 2.0
@export var turn_speed: float = 1.6
@export var max_speed: float = 70.0

## Seat index per peer id (host decides, broadcast to all).
var seats: Dictionary = {}
var _steer: Vector2 = Vector2.ZERO
var _flames: Array[GPUParticles3D] = []
var _screens: Dictionary = {}
var _engine: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group("ships")
	gravity_scale = 0.0
	mass = 40.0
	linear_damp = 0.4
	angular_damp = 3.0
	can_sleep = false
	collision_layer = 1 | 8
	collision_mask = 1 | 4
	($Model as Node3D).scale = Vector3.ONE * SCALE
	_scale_collision()
	_screens = ShipCabin.build(self, SCALE)
	_rebuild_model()
	_build_flames()
	_engine = AudioStreamPlayer3D.new()
	var st: AudioStreamOggVorbis = load("res://audio/sfx/kenney/spaceEngine_000.ogg") if ResourceLoader.exists("res://audio/sfx/kenney/spaceEngine_000.ogg") else load("res://audio/sfx/kenney/engineCircular_000.ogg")
	st.loop = true
	_engine.stream = st
	_engine.unit_size = 10.0
	_engine.volume_db = -6.0
	add_child(_engine)
	_update_authority()


var _junk: float = -1.0


## How scrappy the ship looks (1 = level 0 junk, 0 = fully upgraded).
func junkness() -> float:
	var w := get_tree().get_first_node_in_group("world") as World if is_inside_tree() else null
	if w == null:
		return 1.0
	return clampf(1.0 - float(w.upgrades.ship_thrust + w.upgrades.tractor) / 6.0, 0.0, 1.0)


func _rebuild_model() -> void:
	var model := $Model as Node3D
	for c in model.get_children():
		c.queue_free()
	_junk = junkness()
	ShipModel.build(model, 1.0, {}, _junk)
	# Cut the cockpit opening (the cabin interior shows through the canopy).
	var hull := model.find_child("Hull", false, false) as MeshInstance3D
	if hull:
		var cut := ShaderMaterial.new()
		cut.shader = HULL_CUTOUT
		hull.material_override = cut
	var canopy := model.find_child("Canopy", false, false) as MeshInstance3D
	if canopy:
		var glass := ShaderMaterial.new()
		glass.shader = CANOPY_GLASS
		canopy.material_override = glass


## Collision shapes are authored for the 10.5 m model: scale them to match.
func _scale_collision() -> void:
	for c in get_children():
		var cs := c as CollisionShape3D
		if cs == null or cs.shape == null:
			continue
		cs.position *= SCALE
		var sh := cs.shape.duplicate() as Shape3D
		if sh is CapsuleShape3D:
			(sh as CapsuleShape3D).radius *= SCALE
			(sh as CapsuleShape3D).height *= SCALE
		elif sh is BoxShape3D:
			(sh as BoxShape3D).size *= SCALE
		cs.shape = sh


func seat_transform(index: int) -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, SEATS[clampi(index, 0, SEATS.size() - 1)])


## Distance from a point to the hull's long axis (nose to tail), so you can
## board from anywhere along the (big) ship, not just its middle.
func hull_distance(p: Vector3) -> float:
	var l := to_local(p)
	var z := clampf(l.z, -5.0 * SCALE, 4.5 * SCALE)
	return l.distance_to(Vector3(0, 0, z))


func exit_point() -> Vector3:
	return global_transform * EXIT_OFFSET


## Point in front of the ship where the tractor beam holds things.
func hold_point(distance: float) -> Vector3:
	return global_position - global_basis.z * (distance + 7.5 * (SCALE - 1.0))


func forward() -> Vector3:
	return -global_basis.z


func free_seat() -> int:
	for i in SEATS.size():
		if not i in seats.values():
			return i
	return -1


func set_seats(new_seats: Dictionary) -> void:
	seats = new_seats
	pilot_id = 0
	for id: int in seats:
		if int(seats[id]) == 0:
			pilot_id = id
	_update_authority()


func _update_authority() -> void:
	var owner_id := pilot_id if pilot_id != 0 else 1
	set_multiplayer_authority(owner_id)
	var simulate := multiplayer.multiplayer_peer != null and is_multiplayer_authority()
	freeze = not simulate
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC


func _physics_process(delta: float) -> void:
	if multiplayer.multiplayer_peer == null or not is_multiplayer_authority():
		return
	var g := Gravity.at(get_tree(), global_position)
	apply_central_force(g * mass)
	var flying := pilot_id != 0 and pilot_id == multiplayer.get_unique_id() and not WorldHud.menu_open
	var thrusting := false
	if flying:
		var mv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var lift := Input.get_action_strength("jump") - Input.get_action_strength("descend")
		var w := get_tree().get_first_node_in_group("world") as World
		var up_f := w.upgrades.factor("ship_thrust") if w else 1.0
		var power := thrust * up_f * (boost_mult if Input.is_action_pressed("sprint") else 1.0)
		var b := global_basis
		var dir := b.x * mv.x + b.z * mv.y + b.y * lift
		if dir.length() > 0.05:
			apply_central_force(dir.limit_length(1.0) * power * mass)
			thrusting = true
		# Hover assist: cancel gravity when nobody pushes up/down.
		if absf(lift) < 0.1:
			apply_central_force(-g * mass * 0.95)
		var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down") * Settings.stick_sensitivity
		if Settings.invert_y:
			stick.y = -stick.y
		_steer = _steer.lerp(stick + _mouse_steer(), clampf(delta * 10.0, 0.0, 1.0))
		angular_velocity = angular_velocity.lerp(
			b.y * -_steer.x * turn_speed + b.x * -_steer.y * turn_speed, clampf(delta * 6.0, 0.0, 1.0))
		_mouse_accum = Vector2.ZERO
	elif pilot_id == 0:
		# Parked: hold still above the ground.
		apply_central_force(-g * mass)
		linear_velocity = linear_velocity.lerp(Vector3.ZERO, clampf(delta * 2.0, 0.0, 1.0))
	_auto_level(delta, g)
	var wv := get_tree().get_first_node_in_group("world") as World
	var top := max_speed * (wv.upgrades.factor("ship_thrust") if wv else 1.0)
	if linear_velocity.length() > top:
		linear_velocity = linear_velocity.limit_length(top)
	_set_thrusting(thrusting)


var _mouse_accum: Vector2 = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and pilot_id == multiplayer.get_unique_id() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rel := (event as InputEventMouseMotion).relative * 0.02 * Settings.mouse_sensitivity
		if Settings.invert_y:
			rel.y = -rel.y
		_mouse_accum += rel


func _mouse_steer() -> Vector2:
	return _mouse_accum.limit_length(1.5)


## Stabiliser: near a planet, turn "up" toward away-from-gravity
## (roll always, pitch only when the pilot isn't steering).
func _auto_level(delta: float, g: Vector3) -> void:
	if g.length() < 0.5:
		return
	var want_up := -g.normalized()
	var b := global_basis
	var axis := b.y.cross(want_up)
	if absf(_steer.y) > 0.1:
		axis = b.z * axis.dot(b.z) # keep only the roll part while pitching
	angular_velocity += axis * 4.0 * delta


@export var thrusting: bool = false


func _set_thrusting(on: bool) -> void:
	thrusting = on


var _screen_t: float = 0.0


func _process(delta: float) -> void:
	if absf(junkness() - _junk) > 0.01:
		_rebuild_model()
	_screen_t -= delta
	if _screen_t <= 0.0:
		_screen_t = 0.2
		_update_screens()
	for f in _flames:
		f.emitting = thrusting or pilot_id != 0
		f.amount_ratio = 1.0 if thrusting else 0.3
	if DisplayServer.get_name() != "headless":
		if pilot_id != 0 and not _engine.playing:
			_engine.play()
		elif pilot_id == 0 and _engine.playing:
			_engine.stop()
		_engine.pitch_scale = 1.4 if thrusting else 0.8


func _build_flames() -> void:
	for p: Vector3 in [Vector3(-2.85, -0.35, 5.4), Vector3(2.85, -0.35, 5.4), Vector3(0, 0.15, 5.05)]:
		var pos := p * SCALE
		var f := GPUParticles3D.new()
		f.amount = 50
		f.lifetime = 0.4
		f.local_coords = false
		f.emitting = false
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 0, 1)
		pm.spread = 8.0
		pm.initial_velocity_min = 10.0
		pm.initial_velocity_max = 16.0
		pm.gravity = Vector3.ZERO
		pm.scale_min = 1.0
		pm.scale_max = 1.8
		var grad := Gradient.new()
		grad.set_color(0, Color(0.6, 0.95, 1.0, 1.0))
		grad.set_color(1, Color(0.2, 0.3, 1.0, 0.0))
		var ramp := GradientTexture1D.new()
		ramp.gradient = grad
		pm.color_ramp = ramp
		f.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.6, 0.6) * SCALE
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/trail_particle.gdshader")
		m.set_shader_parameter("energy", 4.0)
		q.material = m
		f.draw_pass_1 = q
		f.position = pos
		f.visibility_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
		add_child(f)
		_flames.append(f)


## Dash readouts (only worth updating while someone local is aboard).
func _update_screens() -> void:
	if _screens.is_empty() or not multiplayer.get_unique_id() in seats:
		return
	var w := get_tree().get_first_node_in_group("world") as World
	(_screens["left"] as Label3D).text = "SPEED\n%d m/s" % int(linear_velocity.length())
	var mid := "HOLE\nnot born yet"
	if w and w.hole.active:
		mid = "HOLE\n%d m · %.2f mass" % [int(global_position.distance_to(w.hole.global_position)), w.hole.mass]
	(_screens["mid"] as Label3D).text = mid
	var alt := 0.0
	if w:
		alt = global_position.distance_to(w.planet.global_position) - w.planet.radius
	(_screens["right"] as Label3D).text = "ALTITUDE\n%d m\nCREW %d/4" % [int(alt), seats.size()]
