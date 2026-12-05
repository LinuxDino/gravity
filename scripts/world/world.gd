class_name World
extends Node3D
## M2 test world: a small planet, a test black hole, co-op players.
## Host spawns players through the MultiplayerSpawner; clients receive them.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")

@onready var players: Node3D = $Players
@onready var spawner: MultiplayerSpawner = $PlayerSpawner
@onready var planet: Planet = $Planet
@onready var hud: WorldHud = $HUD

var _slots: Dictionary = {} # peer id -> slot
var _smoke_seconds: float = -1.0
var _smoke_tick: float = 1.0


func _ready() -> void:
	spawner.spawn_function = _spawn_player
	Net.session_started.connect(_on_session_started)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--smoke-seconds="):
			_smoke_seconds = float(a.get_slice("=", 1))
	Net.start_session()


func _on_session_started() -> void:
	hud.show_message("Connected: " + Net.describe(), 3.0)
	if multiplayer.is_server():
		multiplayer.peer_connected.connect(add_player)
		multiplayer.peer_disconnected.connect(remove_player)
		add_player(multiplayer.get_unique_id())
		for id in multiplayer.get_peers():
			add_player(id)


func add_player(id: int) -> void:
	if players.has_node(str(id)):
		return
	var slot := 0
	while slot in _slots.values():
		slot += 1
	_slots[id] = slot
	spawner.spawn({"id": id, "slot": slot})


func remove_player(id: int) -> void:
	_slots.erase(id)
	var n := players.get_node_or_null(str(id))
	if n:
		n.queue_free()


func _spawn_player(data: Variant) -> Node:
	var d: Dictionary = data
	var p := PLAYER_SCENE.instantiate() as Player
	p.name = str(d["id"])
	p.peer_id = int(d["id"])
	p.slot = int(d["slot"])
	p.spawn_point = spawn_point(p.slot)
	p.position = p.spawn_point
	p.spaghettified.connect(func(pl: Player) -> void:
		if pl.is_local():
			hud.show_message("SPAGHETTIFIED!  (respawned)", 2.5))
	return p


func spawn_point(slot: int) -> Vector3:
	var a := slot * TAU / 4.0 + 0.4
	return planet.surface_point(Vector3(cos(a) * 0.08, 1.0, sin(a) * 0.08), 1.2)


func _process(delta: float) -> void:
	if _smoke_seconds > 0.0:
		_smoke_seconds -= delta
		_smoke_tick -= delta
		if _smoke_tick <= 0.0:
			_smoke_tick = 1.0
			_print_smoke_report()
		if _smoke_seconds <= 0.0:
			_print_smoke_report()
			get_tree().quit()


## Machine-readable state for tools/net_smoke.sh.
func _print_smoke_report() -> void:
	var voice_frames := 0
	var names: Array[String] = []
	for p: Player in players.get_children():
		names.append(p.display_name)
		if not p.is_local():
			voice_frames += p.voice.frames_received
	print("SMOKE ", JSON.stringify({
		"id": multiplayer.get_unique_id(),
		"server": multiplayer.is_server(),
		"players": players.get_child_count(),
		"names": names,
		"voice_frames": voice_frames,
	}))
