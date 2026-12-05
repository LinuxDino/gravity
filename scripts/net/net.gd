extends Node
## Networking (autoload "Net").
## - Steam: lobbies + invites + SteamMultiplayerPeer (P2P), app ID 480 for now.
## - ENet: LAN / localhost. Used for dev, tests and when Steam isn't running.
## - Solo: OfflineMultiplayerPeer (we are the server, no network).
## Host-authoritative world; each player owns its own body (client-side movement).
##
## Flow: the menu calls Net.prepare_*(), then switches to the world scene.
## The world calls Net.start_session() in _ready and spawns players once
## `session_started` fires. Clients load the world BEFORE connecting so the
## MultiplayerSpawner exists when the host's spawns arrive.

signal session_started
signal session_failed(reason: String)
signal session_ended(reason: String)
signal lobby_ready(lobby_id: int)

enum Mode { NONE, SOLO, ENET_HOST, ENET_JOIN, STEAM_HOST, STEAM_JOIN }

const STEAM_APP_ID := 480
const ENET_PORT := 24680
const MAX_PLAYERS := 4
const WORLD_SCENE := "res://scenes/world.tscn"
const MENU_SCENE := "res://scenes/menu.tscn"
# Steam constants (avoid hard dependency on the Steam class at parse time).
const LOBBY_TYPE_FRIENDS_ONLY := 1
const RESULT_OK := 1
const CHAT_ROOM_ENTER_SUCCESS := 1

var mode: Mode = Mode.NONE
var steam: Object = null
var steam_ok: bool = false
var steam_id: int = 0
var lobby_id: int = 0
var enet_address: String = "127.0.0.1"
var enet_port: int = ENET_PORT
var _pending_steam_lobby: int = 0
## Host: continue from the save file when the world starts.
var load_save: bool = false


func _ready() -> void:
	_init_steam()
	multiplayer.connected_to_server.connect(func() -> void: session_started.emit())
	multiplayer.connection_failed.connect(func() -> void: _fail("Could not connect."))
	multiplayer.server_disconnected.connect(func() -> void: end_session("Host left."))
	_check_command_line.call_deferred()


func _process(_delta: float) -> void:
	if steam_ok:
		steam.call("run_callbacks")


# --- Public API -------------------------------------------------------------

func local_name() -> String:
	if steam_ok:
		return str(steam.call("getPersonaName"))
	var user := OS.get_environment("USER")
	return user if user != "" else "Snacker"


func prepare_solo() -> void:
	mode = Mode.SOLO


func prepare_enet_host(port: int = ENET_PORT) -> void:
	mode = Mode.ENET_HOST
	enet_port = port


func prepare_enet_join(address: String, port: int = ENET_PORT) -> void:
	mode = Mode.ENET_JOIN
	enet_address = address
	enet_port = port


func prepare_steam_host() -> void:
	mode = Mode.STEAM_HOST


func prepare_steam_join(lobby: int) -> void:
	mode = Mode.STEAM_JOIN
	_pending_steam_lobby = lobby


## Prepare + switch to the world scene.
func go_to_world() -> void:
	if DisplayServer.get_name() != "headless" and get_tree().root.get_node_or_null("Loader") == null:
		var layer := CanvasLayer.new()
		layer.name = "Loader"
		layer.layer = 50
		var bg := ColorRect.new()
		bg.color = Color("#07060F")
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(bg)
		var v := UIKit.vbox(10)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.add_child(v)
		var t := UIKit.label("Printing your planet…", "H1Label")
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		var sub := UIKit.label("Snack Corp Contractor Pod #42 is on approach.", "Body2Label")
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sub)
		get_tree().root.add_child(layer)
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().change_scene_to_file(WORLD_SCENE)


## Called by the world scene once it's loaded.
func start_session() -> void:
	match mode:
		Mode.SOLO, Mode.NONE:
			multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
			session_started.emit.call_deferred()
		Mode.ENET_HOST:
			var peer := ENetMultiplayerPeer.new()
			var err := peer.create_server(enet_port, MAX_PLAYERS - 1)
			if err != OK:
				_fail("Could not host on port %d (error %d)." % [enet_port, err])
				return
			multiplayer.multiplayer_peer = peer
			session_started.emit.call_deferred()
		Mode.ENET_JOIN:
			var peer := ENetMultiplayerPeer.new()
			var err := peer.create_client(enet_address, enet_port)
			if err != OK:
				_fail("Could not connect to %s:%d." % [enet_address, enet_port])
				return
			multiplayer.multiplayer_peer = peer
		Mode.STEAM_HOST:
			if not steam_ok:
				_fail("Steam is not running.")
				return
			steam.call("createLobby", LOBBY_TYPE_FRIENDS_ONLY, MAX_PLAYERS)
		Mode.STEAM_JOIN:
			if not steam_ok:
				_fail("Steam is not running.")
				return
			steam.call("joinLobby", _pending_steam_lobby)


func invite_friends() -> void:
	if steam_ok and lobby_id != 0:
		steam.call("activateGameOverlayInviteDialog", lobby_id)


func can_invite() -> bool:
	return steam_ok and lobby_id != 0


func describe() -> String:
	match mode:
		Mode.SOLO, Mode.NONE: return "Solo"
		Mode.ENET_HOST: return "LAN host (port %d)" % enet_port
		Mode.ENET_JOIN: return "LAN client (%s)" % enet_address
		Mode.STEAM_HOST: return "Steam host" + (" (lobby ready)" if lobby_id else " (creating lobby...)")
		Mode.STEAM_JOIN: return "Steam client"
	return "Solo"


func end_session(reason: String = "") -> void:
	var w := get_tree().get_first_node_in_group("world")
	if w and multiplayer.multiplayer_peer and multiplayer.is_server() and w.has_method("save_game"):
		w.call("save_game")
	if steam_ok and lobby_id != 0:
		steam.call("leaveLobby", lobby_id)
	lobby_id = 0
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.NONE
	session_ended.emit(reason)
	if _is_smoke_test():
		print("SMOKE_END ", reason)
		get_tree().quit()
		return
	if is_inside_tree() and get_tree().current_scene and get_tree().current_scene.scene_file_path != MENU_SCENE:
		get_tree().change_scene_to_file(MENU_SCENE)


# --- Steam ------------------------------------------------------------------

func _init_steam() -> void:
	if DisplayServer.get_name() == "headless" or "--no-steam" in OS.get_cmdline_user_args():
		return
	if not Engine.has_singleton("Steam"):
		return
	steam = Engine.get_singleton("Steam")
	OS.set_environment("SteamAppId", str(STEAM_APP_ID))
	OS.set_environment("SteamGameId", str(STEAM_APP_ID))
	var res: Dictionary = steam.call("steamInitEx", STEAM_APP_ID, false)
	steam_ok = int(res.get("status", -1)) == 0
	if not steam_ok:
		print("Steam not available: ", res.get("verbal", res))
		return
	steam_id = int(steam.call("getSteamID"))
	steam.connect("lobby_created", _on_lobby_created)
	steam.connect("lobby_joined", _on_lobby_joined)
	steam.connect("join_requested", _on_join_requested)
	print("Steam ready as ", local_name())


func _new_steam_peer() -> MultiplayerPeer:
	return ClassDB.instantiate("SteamMultiplayerPeer") as MultiplayerPeer


func _on_lobby_created(connect_result: int, new_lobby_id: int) -> void:
	if connect_result != RESULT_OK:
		_fail("Could not create a Steam lobby (%d)." % connect_result)
		return
	lobby_id = new_lobby_id
	steam.call("setLobbyJoinable", lobby_id, true)
	var peer := _new_steam_peer()
	var err: int = peer.call("host_with_lobby", lobby_id)
	if err != OK:
		_fail("Steam host failed (%d)." % err)
		return
	multiplayer.multiplayer_peer = peer
	lobby_ready.emit(lobby_id)
	session_started.emit()


func _on_lobby_joined(joined_lobby: int, _permissions: int, _locked: bool, response: int) -> void:
	if mode != Mode.STEAM_JOIN:
		return # the host also gets this after creating its own lobby
	if response != CHAT_ROOM_ENTER_SUCCESS:
		_fail("Could not join the lobby (%d)." % response)
		return
	lobby_id = joined_lobby
	var peer := _new_steam_peer()
	var err: int = peer.call("connect_to_lobby", lobby_id)
	if err != OK:
		_fail("Steam connect failed (%d)." % err)
		return
	multiplayer.multiplayer_peer = peer


## A friend accepted an invite / clicked "Join game" in Steam.
func _on_join_requested(requested_lobby: int, _friend_id: int) -> void:
	if mode != Mode.NONE:
		end_session()
	prepare_steam_join(requested_lobby)
	go_to_world()


# --- Command line (Steam invites when not running, dev/smoke tests) -----------

func _check_command_line() -> void:
	var args := OS.get_cmdline_args()
	var i := args.find("+connect_lobby")
	if i != -1 and i + 1 < args.size() and steam_ok:
		prepare_steam_join(int(args[i + 1]))
		go_to_world()
		return
	var user_args := OS.get_cmdline_user_args()
	if user_args.size() > 0:
		load_save = "--continue" in user_args
	for a in user_args:
		if a == "--host-enet":
			prepare_enet_host()
			go_to_world()
		elif a.begins_with("--join-enet="):
			prepare_enet_join(a.get_slice("=", 1))
			go_to_world()
		elif a == "--solo":
			prepare_solo()
			go_to_world()


func _is_smoke_test() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--smoke-seconds"):
			return true
	return false


func _fail(reason: String) -> void:
	push_warning("Network: " + reason)
	session_failed.emit(reason)
	end_session(reason)
