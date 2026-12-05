class_name MultiTool
extends Node3D
## The Snack-o-Matic multi-tool. Lives under the player's Head.
## RT / LMB: mining beam (or throw while carrying).
## LT / RMB (hold): tractor-grab a rock and carry it. Release to drop.
## The owner sends requests to the host (World.request_*); everyone draws beams
## from the synced player state (mining, beam_end, held_rock_name).

enum Aim { NONE, TILE, FOUNDATION, ROCK, HOLDING }

const MINE_SOUND := preload("res://audio/sfx/kenney/engineCircular_000.ogg")
const GRAB_SOUND := preload("res://audio/sfx/kenney/forceField_000.ogg")

var player: Player
var _world: World
var _dig_t: float = 0.0
var _grab_cooldown: float = 0.0
## What the crosshair is on (local player only, for the HUD).
var aim_state: int = Aim.NONE

@onready var viewmodel: Node3D = $Viewmodel
@onready var muzzle: Marker3D = $Viewmodel/Muzzle
@onready var beam: MeshInstance3D = $Beam
@onready var tractor: MeshInstance3D = $Tractor
@onready var hum: AudioStreamPlayer3D = $Hum
var _dust: GPUParticles3D
var _sparks: GPUParticles3D
var _glow: OmniLight3D


func _ready() -> void:
	player = get_parent().get_parent() as Player
	beam.top_level = true
	tractor.top_level = true
	beam.visible = false
	tractor.visible = false
	var hum_stream: AudioStreamOggVorbis = MINE_SOUND
	hum_stream.loop = true
	hum.stream = hum_stream
	var c := Player.COLORS[player.slot % Player.COLORS.size()]
	var bm := (beam.mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	bm.albedo_color = c.lightened(0.3)
	beam.material_override = bm
	_build_viewmodel()
	_dust = _particles(28, 0.9, Color(0.75, 0.68, 0.72, 0.8), Color(0.5, 0.45, 0.5, 0.0), 1.2, 2.5, 4.0, 0.9)
	_sparks = _particles(40, 0.45, Color(1.0, 0.85, 0.5, 1.0), Color(1.0, 0.35, 0.05, 0.0), 6.0, 12.0, 6.0, 0.18)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.55, 0.2)
	_glow.light_energy = 0.0
	_glow.omni_range = 4.0
	_glow.top_level = true
	add_child(_glow)
	await get_tree().process_frame
	viewmodel.visible = player.is_local()


func world() -> World:
	if _world == null:
		_world = get_tree().get_first_node_in_group("world") as World
	return _world


func _physics_process(delta: float) -> void:
	var online := multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
	if online and player.is_local() and world() != null and not WorldHud.menu_open and not (player.build and player.build.active):
		_local_input(delta)
	elif player.is_local():
		player.mining = false
		_dig_t = 0.0


func _process(_delta: float) -> void:
	_update_visuals()


## Point the tool is fired from (viewmodel tip locally, glove for others).
func muzzle_position() -> Vector3:
	if player.is_local():
		return muzzle.global_position
	return player.avatar.get_node("ArmR/GloveR").global_position


func _local_input(delta: float) -> void:
	if world() == null:
		return
	_grab_cooldown -= delta
	var from := player.camera.global_position
	var dir := player.aim_direction()
	var grab_range := Balance.SHIP_GRAB_RANGE if player.is_pilot() else Balance.GRAB_RANGE
	var reach := maxf(Balance.MINE_RANGE, grab_range)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach, 1 | Rock.LAYER_ROCK, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	var primary := Input.is_action_pressed("tool_primary")
	var secondary := Input.is_action_pressed("tool_secondary")
	aim_state = _classify(hit, from, dir)

	# Passengers ride along: no drill in the cabin (viewmodel hidden in _process).
	if player.vehicle != null and not player.is_pilot():
		aim_state = Aim.NONE
		if Input.is_action_just_pressed("interact"):
			world().request_unboard.rpc_id(1)
		return
	if Input.is_action_just_pressed("interact"):
		if player.vehicle != null:
			world().request_unboard.rpc_id(1)
			return
		var target := player.held_rock_name
		if target == "":
			var r := _rock_in_aim(hit, from, dir)
			if r and r.rock_mass <= Balance.TOOL_POWER * 2.0:
				target = String(r.name)
		if target != "":
			world().request_pocket.rpc_id(1, target)
			return
		if near_ship() != null:
			world().request_board.rpc_id(1)
			return
		if Workbench.usable_near(get_tree(), player) != null:
			world().hud.open_craft(world())
			return

	if player.held_rock_name != "":
		player.mining = false
		if Input.is_action_just_pressed("tool_primary"):
			world().request_throw.rpc_id(1)
		elif not secondary:
			world().request_release.rpc_id(1)
		return

	if secondary and _grab_cooldown <= 0.0:
		var rock := _rock_in_aim(hit, from, dir)
		if rock:
			world().request_grab.rpc_id(1, String(rock.name))
			_grab_cooldown = 0.4
			player.mining = false
			return

	if primary and player.is_pilot():
		player.mining = false
	elif primary:
		player.mining = true
		var collider: Object = hit.get("collider")
		if collider is Planet and from.distance_to(hit["position"]) <= Balance.MINE_RANGE:
			var planet := collider as Planet
			var at: Vector3 = hit["position"]
			player.beam_end = at
			_dig_t -= delta
			if _dig_t <= 0.0:
				_dig_t = Balance.DIG_INTERVAL
				var center := at + dir * 0.35
				if planet.is_diggable(center):
					var layer := clampi(planet.layer_at(center), 0, 2)
					var r := Balance.MINE_RADIUS * Balance.LAYER_DIG_SCALE[layer] * sqrt(world().upgrades.factor("mining")) * world().upgrades.mult("big_bore", 1.3)
					if not multiplayer.is_server():
						planet.predict_dig(center, r) # instant, the host's edit will match
					world().request_dig.rpc_id(1, center, r)
		else:
			player.beam_end = hit["position"] if hit else from + dir * Balance.MINE_RANGE
	else:
		player.mining = false


var _ground_check_t: float = 0.0
var _ground_cached: bool = false


## Is the beam end touching the planet? (cheap check, refreshed 10x/s)
func _hits_ground() -> bool:
	_ground_check_t -= get_process_delta_time()
	if _ground_check_t <= 0.0:
		_ground_check_t = 0.1
		var w := world()
		_ground_cached = false
		if w:
			var r := (player.beam_end - w.planet.global_position).length()
			_ground_cached = r < w.planet.radius + 2.5
	return _ground_cached


func near_ship() -> Ship:
	for s: Node in get_tree().get_nodes_in_group("ships"):
		if (s as Node3D).global_position.distance_to(player.global_position) < Balance.BOARD_RANGE:
			return s
	return null


func _classify(hit: Dictionary, from: Vector3, dir: Vector3) -> int:
	if player.held_rock_name != "":
		return Aim.HOLDING
	var collider: Object = hit.get("collider")
	if collider is Planet and from.distance_to(hit["position"]) <= Balance.MINE_RANGE:
		var at: Vector3 = hit["position"]
		return Aim.TILE if (collider as Planet).is_diggable(at + dir * 0.35) else Aim.FOUNDATION
	if _rock_in_aim(hit, from, dir):
		return Aim.ROCK
	return Aim.NONE


## Rock under the crosshair, or the closest one roughly in front of you.
func _rock_in_aim(hit: Dictionary, from: Vector3, dir: Vector3) -> Rock:
	var grab_range := Balance.SHIP_GRAB_RANGE if player.is_pilot() else Balance.GRAB_RANGE
	var collider: Object = hit.get("collider")
	if collider is Rock and from.distance_to((collider as Rock).global_position) <= grab_range:
		return collider as Rock
	var best: Rock = null
	var best_score := 0.93 if not player.is_pilot() else 0.97
	for r: Node in get_tree().get_nodes_in_group("rocks"):
		var rock := r as Rock
		var to := rock.global_position - from
		var dist := to.length()
		if dist > grab_range or dist < 0.01:
			continue
		var score := to.normalized().dot(dir)
		if score > best_score:
			best_score = score
			best = rock
	return best


var _bit: Node3D
var _heat_mat: StandardMaterial3D


## The Snack-o-Matic: chunky toy drill (cream body, orange shroud, graphite
## grip, cyan energy cell, glowing nozzle rings). Replaces the scene's blocks.
func _build_viewmodel() -> void:
	for c in viewmodel.get_children():
		if c != muzzle:
			c.queue_free()
	var cream := _vm_mat(Color("#EDE6D6"), 0.05, 0.45)
	var orange := _vm_mat(Color("#FF7A1A"), 0.05, 0.35)
	var graphite := _vm_mat(Color("#2E2B38"), 0.6, 0.4)
	var cyan := _vm_mat(Color("#4CD3FF"), 0.0, 0.2)
	cyan.emission_enabled = true
	cyan.emission = Color("#4CD3FF")
	cyan.emission_energy_multiplier = 2.5
	_heat_mat = _vm_mat(Color("#FF7A1A"), 0.0, 0.3)
	_heat_mat.emission_enabled = true
	_heat_mat.emission = Color("#FF8A2A")
	_heat_mat.emission_energy_multiplier = 0.5
	var body := CapsuleMesh.new()
	body.radius = 0.11
	body.height = 0.52
	_vm(body, cream, Vector3(0, 0.0, 0.02), Vector3(PI / 2, 0, 0))
	var shroud := CylinderMesh.new()
	shroud.top_radius = 0.095
	shroud.bottom_radius = 0.125
	shroud.height = 0.2
	_vm(shroud, orange, Vector3(0, 0.0, -0.22), Vector3(PI / 2, 0, 0))
	var grip := CapsuleMesh.new()
	grip.radius = 0.045
	grip.height = 0.24
	_vm(grip, graphite, Vector3(0, -0.14, 0.12), Vector3(-0.35, 0, 0))
	var cell := CapsuleMesh.new()
	cell.radius = 0.05
	cell.height = 0.2
	_vm(cell, cyan, Vector3(0, 0.12, 0.08), Vector3(PI / 2, 0, 0))
	for i in 3:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.06
		ring.outer_radius = 0.085
		_vm(ring, _heat_mat if i > 0 else graphite, Vector3(0, 0, -0.33 - i * 0.045), Vector3(PI / 2, 0, 0))
	_bit = Node3D.new()
	_bit.position = Vector3(0, 0, -0.44)
	viewmodel.add_child(_bit)
	var bit := CylinderMesh.new()
	bit.top_radius = 0.0
	bit.bottom_radius = 0.05
	bit.height = 0.14
	var bm := MeshInstance3D.new()
	bm.mesh = bit
	bm.material_override = graphite
	bm.rotation = Vector3(-PI / 2, 0, 0)
	bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bit.add_child(bm)
	muzzle.position = Vector3(0, 0, -0.52)
	viewmodel.scale = Vector3.ONE * 0.62
	viewmodel.position = Vector3(0.27, -0.24, -0.5)
	viewmodel.rotation = Vector3(0.05, 0.1, 0)


func _vm_mat(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.3
	return m


func _vm(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	viewmodel.add_child(mi)


func _particles(amount: int, life: float, c0: Color, c1: Color, vmin: float, vmax: float, energy: float, size: float) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = amount
	gp.lifetime = life
	gp.local_coords = false
	gp.top_level = true
	gp.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0, 1)
	pm.spread = 55.0
	pm.initial_velocity_min = vmin
	pm.initial_velocity_max = vmax
	pm.gravity = Vector3.ZERO
	pm.damping_min = 2.0
	pm.damping_max = 5.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var g := Gradient.new()
	g.set_color(0, c0)
	g.set_color(1, c1)
	var ramp := GradientTexture1D.new()
	ramp.gradient = g
	pm.color_ramp = ramp
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/trail_particle.gdshader")
	m.set_shader_parameter("energy", energy)
	q.material = m
	gp.draw_pass_1 = q
	gp.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	add_child(gp)
	return gp


func _update_visuals() -> void:
	if _bit and player.is_local():
		_bit.rotate_object_local(Vector3.FORWARD, get_process_delta_time() * (30.0 if player.mining else 0.0))
		_heat_mat.emission_energy_multiplier = lerpf(_heat_mat.emission_energy_multiplier, 4.0 if player.mining else 0.4, 0.15)
		# Little kick while drilling.
		viewmodel.position.z = -0.5 + (sin(Time.get_ticks_msec() * 0.07) * 0.006 if player.mining else 0.0)
	# Drill contact: dust + sparks + a hot glow where the beam meets the ground.
	var drilling := player.mining and muzzle_position().distance_to(player.beam_end) < Balance.MINE_RANGE + 1.0 and _hits_ground()
	if _dust:
		_dust.emitting = drilling
		_sparks.emitting = drilling
		if drilling:
			var back := (muzzle_position() - player.beam_end).normalized()
			for gp: GPUParticles3D in [_dust, _sparks]:
				gp.global_position = player.beam_end + back * 0.2
				gp.global_basis = Basis.looking_at(-back, Vector3.UP if absf(back.y) < 0.95 else Vector3.RIGHT)
			_glow.global_position = player.beam_end + back * 0.5
		_glow.light_energy = lerpf(_glow.light_energy, 3.0 if drilling else 0.0, 0.3)
	if player.is_local():
		viewmodel.visible = player.vehicle == null
	var start := muzzle_position()
	_place_beam(beam, start, player.beam_end, player.mining)
	if player.mining and not hum.playing:
		hum.play()
	elif not player.mining and hum.playing:
		hum.stop()
	var held: Rock = null
	if player.held_rock_name != "" and world():
		held = world().rocks.get_node_or_null(player.held_rock_name) as Rock
	_place_beam(tractor, start, held.global_position if held else start, held != null)


func _place_beam(mi: MeshInstance3D, a: Vector3, b: Vector3, on: bool) -> void:
	var len := a.distance_to(b)
	mi.visible = on and len > 0.05
	if not mi.visible:
		return
	var y := (b - a) / len
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var wobble := 1.0 + 0.25 * sin(Time.get_ticks_msec() * 0.03)
	mi.global_transform = Transform3D(Basis(x * wobble, y * len, z * wobble), (a + b) * 0.5)
