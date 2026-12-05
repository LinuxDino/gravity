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
var _send_t: float = 0.0
var _accum: float = 0.0
var _tile: int = -1
var _grab_cooldown: float = 0.0
## What the crosshair is on (local player only, for the HUD).
var aim_state: int = Aim.NONE

@onready var viewmodel: Node3D = $Viewmodel
@onready var muzzle: Marker3D = $Viewmodel/Muzzle
@onready var beam: MeshInstance3D = $Beam
@onready var tractor: MeshInstance3D = $Tractor
@onready var hum: AudioStreamPlayer3D = $Hum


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
	await get_tree().process_frame
	viewmodel.visible = player.is_local()


func world() -> World:
	if _world == null:
		_world = get_tree().get_first_node_in_group("world") as World
	return _world


func _physics_process(delta: float) -> void:
	if player.is_local() and world() != null and not WorldHud.menu_open and not (player.build and player.build.active):
		_local_input(delta)
	elif player.is_local():
		player.mining = false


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
			player.beam_end = hit["position"]
			var tile := (collider as Planet).tile_from_shape(int(hit["shape"]))
			if tile != _tile:
				_flush_mining()
				_tile = tile
			_accum += delta * Balance.MINE_DPS * world().upgrades.factor("mining")
			_send_t -= delta
			if _send_t <= 0.0:
				_flush_mining()
		else:
			player.beam_end = hit["position"] if hit else from + dir * Balance.MINE_RANGE
	else:
		player.mining = false
		_flush_mining()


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
		var tile := (collider as Planet).tile_from_shape(int(hit["shape"]))
		return Aim.FOUNDATION if (collider as Planet).is_foundation(tile) else Aim.TILE
	if _rock_in_aim(hit, from, dir):
		return Aim.ROCK
	return Aim.NONE


func _flush_mining() -> void:
	if _tile >= 0 and _accum > 0.0:
		world().request_mine.rpc_id(1, _tile, _accum)
	_accum = 0.0
	_send_t = 0.1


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


func _update_visuals() -> void:
	if player.is_local():
		viewmodel.visible = not player.is_pilot()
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
