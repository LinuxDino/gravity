class_name World
extends Node3D
## The planet site (Acts 0-1): destructible planet, compressor core, the
## black hole it makes, and co-op players. Host-authoritative: clients send
## requests (mine / grab / release / throw); the host simulates and replicates.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const ROCK_SCENE: PackedScene = preload("res://scenes/rock.tscn")
const SHIP_SCENE: PackedScene = preload("res://scenes/ship.tscn")

@onready var players: Node3D = $Players
@onready var rocks: Node3D = $Rocks
@onready var spawner: MultiplayerSpawner = $PlayerSpawner
@onready var rock_spawner: MultiplayerSpawner = $RockSpawner
@onready var buildings: Node3D = $Buildings
@onready var building_spawner: MultiplayerSpawner = $BuildingSpawner
@onready var ships: Node3D = $Ships
@onready var ship_spawner: MultiplayerSpawner = $ShipSpawner
@onready var planet: Planet = $Planet
@onready var compressor: Compressor = $Compressor
@onready var hole: BlackHole = $BlackHole
@onready var hud: WorldHud = $HUD
@onready var effects: Effects = $Effects
@onready var inventory: Inventory = $Inventory
@onready var upgrades: Upgrades = $Upgrades
@onready var dyson: DysonSwarm = $DysonSwarm

var _slots: Dictionary = {} # peer id -> slot
var _held: Dictionary = {}  # peer id -> Rock
var _next_rock_id: int = 0
var _next_building_id: int = 0
var _tidal_t: float = 0.0
## Host-tracked milestones (synced via _milestone RPC).
var quake_done: bool = false
var planet_goal_done: bool = false
var _autosave_t: float = 60.0
var dyson_done: bool = false
## Galaxy act (host-authoritative, mirrored to clients through _galaxy_state).
var galaxy_fed: float = 0.0
var mergers: int = 0
var overload_left: float = -1.0
var ended: bool = false
var universe: int = 1
var _fed_log: Array = []      # [time, rock mass] of recent meals (host)
var _energy_frac: float = 0.0
## Energy per second right now (host computes, HUD shows on the host;
## clients estimate from synced state).
var energy_rate: float = 0.0
var _smoke_seconds: float = -1.0
var _smoke_tick: float = 1.0


func _ready() -> void:
	add_to_group("world")
	AudioDirector.play_music("planet")
	PropModels.build_drop_pod($DropPod)
	var ach := Achievements.new()
	ach.name = "Achievements"
	add_child(ach)
	if not (Engine.has_meta("no_space") or "--no-space" in OS.get_cmdline_user_args()):
		var belt := AsteroidBelt.new()
		belt.name = "AsteroidBelt"
		add_child(belt)
	(func() -> void:
		var loader := get_tree().root.get_node_or_null("Loader")
		if loader:
			var tw := loader.create_tween()
			tw.tween_property(loader.get_child(0), "modulate:a", 0.0, 0.4)
			tw.tween_callback(loader.queue_free)).call_deferred()
	var env := ($WorldEnvironment as WorldEnvironment).environment
	var apply_quality := func(q: int) -> void: env.ssao_enabled = q >= Settings.Quality.MEDIUM
	apply_quality.call(Settings.quality)
	Settings.quality_changed.connect(apply_quality)
	dyson.hole = $BlackHole
	spawner.spawn_function = _spawn_player
	rock_spawner.spawn_function = _spawn_rock
	building_spawner.spawn_function = _spawn_building
	ship_spawner.spawn_function = _spawn_ship
	Net.session_started.connect(_on_session_started)
	planet.dug.connect(_on_dug)
	compressor.collapse_started.connect(_on_collapse_started)
	compressor.collapsed.connect(_on_collapsed)
	hole.popped.connect(_on_hole_popped)
	hole.active = false
	hole.evaporates = true
	hole.max_mass = Balance.HOLE_MAX_MASS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--smoke-seconds="):
			_smoke_seconds = float(a.get_slice("=", 1))
	Net.start_session()


func _on_session_started() -> void:
	if not "--no-intro" in OS.get_cmdline_user_args():
		hud.show_message("Welcome to Snack Corp Site #42.\nBuild us a black hole.", 5.0)
	if multiplayer.is_server():
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(remove_player)
		add_player(multiplayer.get_unique_id())
		for id in multiplayer.get_peers():
			_on_peer_connected(id)
		_update_target_mass()
		if Net.load_save:
			Net.load_save = false
			load_game(SaveGame.read())
		_spawn_space()
		if "--dev-hole" in OS.get_cmdline_user_args():
			_dev_hole.call_deferred()
		if "--dev-machines" in OS.get_cmdline_user_args():
			_dev_machines.call_deferred()
		if "--dev-drill" in OS.get_cmdline_user_args():
			(func() -> void:
				await get_tree().create_timer(0.3).timeout
				var lp := player_by_peer(multiplayer.get_unique_id())
				if lp:
					lp.global_position = planet.surface_point(Vector3(0.45, 1, 0.25), 1.0)
					lp.look_pitch = -0.75
				Input.action_press("tool_primary")).call()
		if "--dev-quake" in OS.get_cmdline_user_args():
			(func() -> void:
				await get_tree().create_timer(1.0).timeout
				_quake()).call()
		if "--dev-pause" in OS.get_cmdline_user_args():
			(func() -> void: hud.call("_set_paused_menu", true)).call_deferred()
		if "--dev-achievements" in OS.get_cmdline_user_args():
			(func() -> void:
				for id: String in ["snack_attack", "shiny", "belt_it_out", "book_smart", "its_alive"]:
					Profile.unlock_achievement(id)
				hud.open_achievements()).call_deferred()
		if "--dev-upgrades" in OS.get_cmdline_user_args():
			(func() -> void:
				inventory.from_dict({"rock": 80, "metal": 40, "crystal": 12, "plate": 4, "circuit": 3, "thruster": 1, "research": 6, "copper": 8, "wire": 6})
				upgrades.raise("mining")
				upgrades.raise("mining")
				upgrades.raise("fast_belts")
				hud.open_skill_tree()).call_deferred()
		if "--dev-build" in OS.get_cmdline_user_args():
			(func() -> void:
				await get_tree().create_timer(0.3).timeout
				inventory.from_dict({"rock": 60, "metal": 20, "crystal": 6})
				var lp := player_by_peer(multiplayer.get_unique_id())
				if lp:
					lp.look_pitch = -0.4
					lp.build.set_active(true)
					lp.build.index = int(_dev_arg("--dev-build-index=", "2"))).call()
		if "--dev-ore" in OS.get_cmdline_user_args():
			# Print the surface outcrops nearest spawn (for screenshots/tests).
			var sp := spawn_point(0)
			var outs: Array = planet.ores.list.filter(func(d: Dictionary) -> bool:
				return (d["pos"] as Vector3).length() > planet.radius - float(d["r"]))
			outs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return (a["pos"] as Vector3).distance_to(sp) < (b["pos"] as Vector3).distance_to(sp))
			outs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ore"] == "gold" and b["ore"] != "gold")
			for d: Dictionary in outs.slice(0, 3):
				print("DEV ore %s at %s r=%.1f" % [d["ore"], d["pos"], d["r"]])
		if "--dev-craft" in OS.get_cmdline_user_args():
			(func() -> void:
				await get_tree().create_timer(0.3).timeout
				inventory.from_dict({"rock": 60, "metal": 30, "crystal": 12, "copper": 9, "gold": 3, "wire": 2})
				var lp := player_by_peer(multiplayer.get_unique_id())
				var spot := ground_point(Vector3(0.22, 1, 0.22))
				lp.global_position = spot + spot.normalized() * 2.0
				request_build("workbench", ground_point(Vector3(0.22, 1, 0.3)))
				await get_tree().create_timer(0.3).timeout
				if "--dev-craft-open" in OS.get_cmdline_user_args():
					hud.open_craft(self)).call()
		if "--dev-belts" in OS.get_cmdline_user_args():
			(func() -> void:
				# A cannon fed by a little two-segment ramp belt, rocks riding it.
				await get_tree().create_timer(0.3).timeout
				inventory.from_dict({"rock": 300, "metal": 60, "wire": 20})
				var lp := player_by_peer(multiplayer.get_unique_id())
				var spot := ground_point(Vector3(0.35, 1, 0.1))
				lp.global_position = spot + spot.normalized() * 1.5
				request_build("cannon", ground_point(Vector3(0.35, 1, 0.22)))
				await get_tree().create_timer(0.2).timeout
				var cannon: SnackCannon = null
				for b: Node in buildings.get_children():
					if b is SnackCannon:
						cannon = b
				var end := cannon.belt_port(true)
				var up := end.normalized()
				var side := up.cross(Vector3.RIGHT).normalized()
				var mid := ground_point((end - side * 5.0).normalized()) + up * 2.0
				var start := ground_point((end - side * 11.0).normalized()) + up * 0.6
				request_belt(start, mid)
				request_belt(mid, end)
				print("DEV belts start %s mid %s end %s" % [start, mid, end])
				for i in 6:
					await get_tree().create_timer(0.5).timeout
					spawn_rocks(start + up * 0.8, up, i % 3, 1)
				if "--dev-belt-ghost" in OS.get_cmdline_user_args():
					lp.build.set_active(true)
					lp.build.index = Balance.BUILD_ORDER.find("belt")).call()
		if "--dev-rich" in OS.get_cmdline_user_args():
			var rich := {}
			for t: String in Inventory.TYPES:
				rich[t] = 1234 + Inventory.TYPES.find(t) * 1111
			inventory.from_dict(rich)
		if "--dev-rocks" in OS.get_cmdline_user_args():
			(func() -> void:
				# One rock from each planet layer, side by side in front of spawn.
				await get_tree().create_timer(0.3).timeout
				for l in 3:
					var g := ground_point(Vector3(0.5, 1, 0.3 + l * 0.06))
					spawn_rocks(g + g.normalized() * 1.0, g.normalized(), l, 1)).call()
		if "--dev-dig" in OS.get_cmdline_user_args():
			(func() -> void:
				# A crater down to the mantle and a sloped tunnel next to spawn.
				var c := planet.surface_point(Vector3(0.35, 1, -0.3), -1.0)
				for i in 14:
					planet.dig(c - c.normalized() * i * 0.9, 4.5 - i * 0.12)
				var t := planet.surface_point(Vector3(0.05, 1, -0.32), -1.0)
				var down := -t.normalized()
				var fwd := down.cross(Vector3.RIGHT).normalized()
				for i in 16:
					planet.dig(t + down * i * 0.6 + fwd * i * 0.5, 1.6)
				planet.flush_now()).call_deferred()
		if "--dev-dyson" in OS.get_cmdline_user_args():
			(func() -> void:
				planet_goal_done = true
				hole.max_mass = Balance.HOLE_MAX_MASS_SPACE
				_activate_hole(compressor.intake_point() + compressor.global_basis.y * Balance.hover_height(6.0), 3.0)
				hole.global_position = compressor.intake_point() + compressor.global_basis.y * Balance.hover_height(hole.horizon_radius)
				dyson.segments = 30).call_deferred()
		if "--dev-galaxy" in OS.get_cmdline_user_args():
			(func() -> void:
				planet_goal_done = true
				dyson_done = true
				hole.max_mass = Balance.HOLE_MAX_MASS_GALAXY
				_activate_hole(compressor.intake_point() + compressor.global_basis.y * Balance.hover_height(6.0), 3.0)
				hole.global_position = compressor.intake_point() + compressor.global_basis.y * Balance.hover_height(hole.horizon_radius)
				dyson.segments = 30
				order_delivery("star")
				var st := rocks.get_child(rocks.get_child_count() - 1) as Rock
				st.global_position = hole.global_position + Vector3(120, 30, 60)).call_deferred()
		if "--dev-ending" in OS.get_cmdline_user_args():
			(func() -> void:
				await get_tree().create_timer(0.5).timeout
				_big_bang()).call()
		if "--dev-ship" in OS.get_cmdline_user_args():
			_dev_ship.call_deferred()
		if "--dev-pilot" in OS.get_cmdline_user_args():
			_dev_ship.call_deferred(true)


## Dev/screenshot shortcut: skip to the black hole with some rocks around.
func _dev_hole() -> void:
	var m := 0.6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dev-hole-mass="):
			m = float(a.get_slice("=", 1))
	_activate_hole.rpc(compressor.intake_point() + compressor.global_basis.y * Balance.HOLE_HOVER_HEIGHT, m)
	compressor.state = Compressor.State.DONE
	for i in 4:
		var dir := Vector3(randf_range(-0.3, 0.3), 1.0, randf_range(-0.3, 0.3)).normalized()
		spawn_rocks(planet.surface_point(dir, 2.0), dir, i % 3, 4)


## Dev/screenshot shortcut: a half-built pad plus a finished ship next to it.
func _dev_ship(board: bool = false) -> void:
	inventory.from_dict({"rock": 300, "metal": 300, "crystal": 100, "plate": 10, "circuit": 4})
	var target := ground_point(Vector3(-0.3, 1, 0.25))
	var p := player_by_peer(multiplayer.get_unique_id())
	if p:
		p.global_position = target + target.normalized() * 2.0
	request_build("launchpad", target)
	var up := target.normalized()
	var side := up.cross(Vector3.FORWARD).normalized()
	var fwd := side.cross(up).normalized()
	spawn_ship(Transform3D(Basis(side, up, -fwd), target + up * 6.0 + side * 14.0))
	if p:
		p.global_position = target + up * 2.0 + side * 9.0 + fwd * 6.0
	if board and p:
		await get_tree().create_timer(0.3).timeout
		p.global_position = ships.get_child(0).global_position + up * 1.0
		request_board()
		var seat_arg := int(_dev_arg("--dev-seat=", "0"))
		if seat_arg > 0:
			await get_tree().create_timer(0.3).timeout
			p.set_vehicle(ships.get_child(0) as Ship, seat_arg)
			p.seat_yaw = float(_dev_arg("--dev-seat-yaw=", "0"))


## Dev/screenshot shortcut: resources + one of each machine near spawn.
func _dev_machines() -> void:
	inventory.from_dict({"rock": 200, "metal": 120, "crystal": 40})
	var p := player_by_peer(multiplayer.get_unique_id())
	inventory.from_dict({"rock": 400, "metal": 200, "crystal": 120, "plate": 60, "circuit": 60, "thruster": 20})
	var spots := [Vector3(0.12, 1, -0.32), Vector3(0.28, 1, -0.3), Vector3(0.2, 1, -0.45), Vector3(-0.05, 1, -0.5), Vector3(0.45, 1, -0.6)]
	var types := ["magnet", "cannon", "miner", "fabricator", "launchpad"]
	if "--dev-machines-late" in OS.get_cmdline_user_args():
		types = ["collector", "uplink", "dronebay", "beacon"]
	for i in types.size():
		var target := ground_point(spots[i])
		if p:
			p.global_position = target + target.normalized() * 2.0
		request_build(types[i], target)
		print("DEV machine %s at %s" % [types[i], target])
	if p:
		p.global_position = spawn_point(0)


# --- Save / load (host) -------------------------------------------------------

func save_data() -> Dictionary:
	var bs: Array = []
	for n: Node in buildings.get_children():
		var b := n as Building
		var entry := {"type": b.type, "pos": SaveGame.vec_to_array(b.global_position)}
		if b is Conveyor:
			entry["end"] = SaveGame.vec_to_array((b as Conveyor).end_point)
		bs.append(entry)
	return {
		"planet": planet.snapshot(),
		"compressor": {"mass_fed": compressor.mass_fed, "target_mass": compressor.target_mass, "state": compressor.state},
		"hole": {"active": hole.active, "mass": hole.mass, "position": SaveGame.vec_to_array(hole.global_position)},
		"inventory": inventory.to_dict(),
		"upgrades": upgrades.to_dict(),
		"dyson": dyson.segments,
		"galaxy": {"fed": galaxy_fed, "mergers": mergers},
		"universe": universe,
		"ship": SaveGame.vec_to_array(ships.get_child(0).global_position) if ships.get_child_count() > 0 else [],
		"buildings": bs,
		"milestones": {"quake": quake_done, "planet_goal": planet_goal_done},
	}


func save_game() -> bool:
	if not multiplayer.is_server() or ended:
		return false
	return SaveGame.write(save_data())


func load_game(d: Dictionary) -> void:
	if d.is_empty() or not multiplayer.is_server():
		return
	planet.restore(d.get("planet", {}))
	planet.flush_now()
	for id in multiplayer.get_peers():
		planet.send_state_to(id)
	var c: Dictionary = d.get("compressor", {})
	compressor.mass_fed = float(c.get("mass_fed", 0.0))
	compressor.target_mass = float(c.get("target_mass", compressor.target_mass))
	var st := int(c.get("state", Compressor.State.CHARGING))
	compressor.state = Compressor.State.DONE if st == Compressor.State.COLLAPSING else st
	inventory.from_dict(d.get("inventory", {}))
	upgrades.from_dict(d.get("upgrades", {}))
	dyson.segments = int(d.get("dyson", 0))
	universe = int(d.get("universe", 1))
	var gx: Dictionary = d.get("galaxy", {})
	galaxy_fed = float(gx.get("fed", 0.0))
	mergers = int(gx.get("mergers", 0))
	if mergers > 0:
		hole.max_mass = Balance.HOLE_MAX_MASS_GALAXY
	dyson_done = dyson.segments >= Balance.DYSON_GOAL
	var ship_pos: Array = d.get("ship", [])
	if ship_pos.size() == 3:
		var at := SaveGame.array_to_vec(ship_pos)
		var up := at.normalized()
		var side := up.cross(Vector3.FORWARD).normalized()
		spawn_ship(Transform3D(Basis(side, up, side.cross(up)), at))
	var m: Dictionary = d.get("milestones", {})
	quake_done = bool(m.get("quake", false))
	planet_goal_done = bool(m.get("planet_goal", false))
	if planet_goal_done:
		hole.max_mass = Balance.HOLE_MAX_MASS_SPACE
	var h: Dictionary = d.get("hole", {})
	if bool(h.get("active", false)):
		_activate_hole.rpc(SaveGame.array_to_vec(h.get("position")), float(h.get("mass", Balance.HOLE_START_MASS)))
	for b: Dictionary in d.get("buildings", []):
		var pos_arr: Array = b.get("pos", [])
		if pos_arr.size() == 3:
			_next_building_id += 1
			var spawn := {"id": _next_building_id, "type": String(b.get("type")),
				"pos": SaveGame.array_to_vec(pos_arr)}
			if b.has("end"):
				spawn["end"] = SaveGame.array_to_vec(b["end"])
			building_spawner.spawn(spawn)
	if universe > 1 and (d.get("planet", {}) as Dictionary).is_empty():
		hud.show_message("UNIVERSE #%d\nSame job, new planet. Snack Corp kept your upgrades." % universe, 6.0)
	else:
		hud.show_message("Welcome back. The void missed you.", 4.0)


# --- Players ----------------------------------------------------------------

func _on_peer_connected(id: int) -> void:
	add_player(id)
	planet.send_state_to(id)


func add_player(id: int) -> void:
	if players.has_node(str(id)):
		return
	var slot := 0
	while slot in _slots.values():
		slot += 1
	_slots[id] = slot
	spawner.spawn({"id": id, "slot": slot})
	_update_target_mass()


func remove_player(id: int) -> void:
	_release(id)
	for sh: Node in ships.get_children():
		var ship := sh as Ship
		if ship.seats.has(id):
			var seats_copy := ship.seats.duplicate()
			seats_copy.erase(id)
			_set_seats.rpc(ship.name, seats_copy)
	_slots.erase(id)
	var n := players.get_node_or_null(str(id))
	if n:
		n.queue_free()
	_update_target_mass()


func _update_target_mass() -> void:
	if compressor.state == Compressor.State.CHARGING:
		compressor.target_mass = Balance.collapse_mass(maxi(_slots.size(), 1))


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
			hud.show_message("SPAGHETTIFIED!\n(Snack Corp has printed you a new body.)", 3.0))
	return p


func spawn_point(slot: int) -> Vector3:
	var a := slot * TAU / 4.0 + 0.8
	return planet.surface_point(Vector3(cos(a) * 0.2, 1.0, sin(a) * 0.2), 1.2)


func player_by_peer(id: int) -> Player:
	return players.get_node_or_null(str(id)) as Player


# --- Requests from players (run on the host) -----------------------------------

func _sender() -> int:
	var s := multiplayer.get_remote_sender_id()
	return s if s != 0 else multiplayer.get_unique_id()


## A player's drill: carve a sphere (the digging client already predicted it).
@rpc("any_peer", "call_local", "reliable")
func request_dig(center: Vector3, r: float) -> void:
	if not multiplayer.is_server():
		return
	var p := player_by_peer(_sender())
	if p == null or p.global_position.distance_to(center) > Balance.MINE_RANGE + 6.0:
		return
	planet.dig(center, clampf(r, 0.2, Balance.DIG_RADIUS_MAX))


@rpc("any_peer", "call_local", "reliable")
func request_grab(rock_name: String) -> void:
	if not multiplayer.is_server():
		return
	var id := _sender()
	var p := player_by_peer(id)
	var r := rocks.get_node_or_null(rock_name) as Rock
	if p == null or r == null or _held.has(id):
		return
	if r.holder != 0:
		# Help pull a heavy rock someone else is holding.
		if r.rock_mass > Balance.TOOL_POWER:
			var helpers: Array = r.get_meta("helpers", [])
			if not id in helpers:
				helpers.append(id)
				r.set_meta("helpers", helpers)
				_held[id] = r
				_set_holding.rpc(id, r.name)
		return
	var reach := Balance.SHIP_GRAB_RANGE if is_pilot(id) else Balance.GRAB_RANGE
	if p.global_position.distance_to(r.global_position) > reach + 3.0:
		return
	r.holder = id
	r.collision_mask = 1 # don't bump into other rocks while carried
	_held[id] = r
	_set_holding.rpc(id, r.name)


@rpc("any_peer", "call_local", "reliable")
func request_release() -> void:
	if multiplayer.is_server():
		_release(_sender())


@rpc("any_peer", "call_local", "reliable")
func request_throw() -> void:
	if not multiplayer.is_server():
		return
	var id := _sender()
	var r := _held.get(id) as Rock
	var p := player_by_peer(id)
	_release(id)
	if r and p:
		var ship := ship_of(id)
		if ship and is_pilot(id):
			r.linear_velocity = ship.forward() * Balance.SHIP_THROW_SPEED + ship.linear_velocity
		else:
			r.linear_velocity = p.aim_direction() * Balance.THROW_SPEED + p.velocity
		effects.play_at.rpc("throw", r.global_position)


## Hand-craft at a workbench (host checks distance, unlock and cost).
@rpc("any_peer", "call_local", "reliable")
func request_craft(recipe: String) -> void:
	if not multiplayer.is_server():
		return
	var id := _sender()
	var p := player_by_peer(id)
	if p == null or not Balance.CRAFT.has(recipe):
		return
	var r: Dictionary = Balance.CRAFT[recipe]
	if Workbench.usable_near(get_tree(), p) == null and not _bench_within(p, Balance.WORKBENCH_RANGE + 2.0):
		return
	if not has_skill(String(r["unlock"])) or not inventory.spend(r["in"]):
		effects.play_at.rpc("deny", p.global_position)
		return
	for t: String in r["out"]:
		inventory.add(t, int(r["out"][t]))
	stats_add("crafted", 1)
	effects.play_at.rpc("build", p.global_position)
	if id == multiplayer.get_unique_id():
		_crafted(recipe)
	else:
		_crafted.rpc_id(id, recipe)


@rpc("authority", "call_local", "reliable")
func _crafted(recipe: String) -> void:
	var r: Dictionary = Balance.CRAFT[recipe]
	var outs := []
	for t: String in r["out"]:
		outs.append("+%d %s" % [int(r["out"][t]), t])
	hud.toast("Crafted %s" % r["name"], "good", ", ".join(outs))


func _bench_within(p: Player, dist: float) -> bool:
	for b: Node in buildings.get_children():
		if b is Workbench and (b as Node3D).global_position.distance_to(p.global_position) < dist:
			return true
	return false


## Team skill unlocked? ("" always counts as unlocked.)
func has_skill(key: String) -> bool:
	return key == "" or upgrades.has_skill(key)


## Team-wide counters for achievements (host adds; synced through Upgrades).
func stats_add(key: String, n: int) -> void:
	upgrades.add_stat(key, n)


## Put a rock in the team inventory (the one you hold, or the one you aim at).
@rpc("any_peer", "call_local", "reliable")
func request_pocket(rock_name: String) -> void:
	if not multiplayer.is_server():
		return
	var id := _sender()
	var p := player_by_peer(id)
	var r := rocks.get_node_or_null(rock_name) as Rock
	if p == null or r == null:
		return
	if p.global_position.distance_to(r.global_position) > Balance.GRAB_RANGE + 3.0:
		return
	if r.holder != 0 and r.holder != id:
		return
	var type := r.ore if r.ore != "" else Inventory.resource_for_layer(r.layer)
	inventory.add(type, Inventory.units_for(r.rock_mass))
	stats_add("pocketed", 1)
	if r.ore != "":
		stats_add("ore_" + r.ore, 1)
	effects.play_at.rpc("pocket", r.global_position)
	_free_rock(r)


func _release(id: int) -> void:
	var r := _held.get(id) as Rock
	_held.erase(id)
	if r and is_instance_valid(r):
		var helpers: Array = r.get_meta("helpers", [])
		if r.holder == id:
			if helpers.is_empty():
				r.holder = 0
				r.collision_mask = Rock.MASK_ROCK
			else:
				r.holder = int(helpers.pop_front()) # a helper takes over
		else:
			helpers.erase(id)
		r.set_meta("helpers", helpers)
	if multiplayer.is_server() and player_by_peer(id):
		_set_holding.rpc(id, "")


## Tell everyone who holds what (for beams/UI).
@rpc("authority", "call_local", "reliable")
func _set_holding(peer: int, rock_name: String) -> void:
	var p := player_by_peer(peer)
	if p:
		p.held_rock_name = rock_name
		if rock_name != "":
			effects.play_at("grab", p.global_position)


# --- Upgrades -------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func request_upgrade(key: String) -> void:
	if not multiplayer.is_server() or not Upgrades.SKILLS.has(key):
		return
	if upgrades.blocker(key) != "" or not inventory.spend(upgrades.cost(key)):
		var p := player_by_peer(_sender())
		if p:
			effects.play_at.rpc("deny", p.global_position)
		return
	upgrades.raise(key)
	stats_add("skills", 1)
	effects.play_at.rpc("build", compressor.global_position)


# --- Buildings ----------------------------------------------------------------

func launch_pad() -> LaunchPad:
	for b: Node in buildings.get_children():
		if b is LaunchPad:
			return b
	return null


func ship_parts_delivered() -> Dictionary:
	var pad := launch_pad()
	return pad.delivered() if pad else {}


# --- Space: asteroid belt and a moon (host) -------------------------------------

func _spawn_space() -> void:
	if Engine.has_meta("no_space") or "--no-space" in OS.get_cmdline_user_args():
		return
	var gm := planet.surface_gravity * planet.radius * planet.radius
	var tilt := Basis(Vector3.RIGHT, Balance.BELT_INCLINATION)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in Balance.BELT_COUNT:
		var r := rng.randf_range(Balance.BELT_RADIUS_MIN, Balance.BELT_RADIUS_MAX)
		var a := rng.randf() * TAU
		var pos := tilt * Vector3(cos(a) * r, rng.randf_range(-6.0, 6.0), sin(a) * r)
		var vel := tilt * Vector3(-sin(a), 0.0, cos(a)) * sqrt(gm / r)
		var m := rng.randf_range(Balance.ASTEROID_MASS_MIN, Balance.ASTEROID_MASS_MAX)
		_spawn_space_rock(pos, vel, Rock.LAYER_ASTEROID, m, 1.4 + m / 30.0)
	var ma := 2.2
	var mpos := Vector3(cos(ma), 0.25, sin(ma)).normalized() * Balance.MOON_ORBIT
	var mvel := Vector3(-sin(ma), 0.0, cos(ma)).normalized() * sqrt(gm / Balance.MOON_ORBIT)
	_spawn_space_rock(mpos, mvel, Rock.LAYER_MOON, Balance.MOON_MASS, Balance.MOON_SIZE)


func _spawn_space_rock(pos: Vector3, vel: Vector3, layer: int, m: float, sz: float) -> void:
	_next_rock_id += 1
	rock_spawner.spawn({"id": _next_rock_id, "pos": pos, "vel": vel, "layer": layer, "mass": m, "size": sz})


# --- Ship ------------------------------------------------------------------------

func spawn_ship(xform: Transform3D) -> void:
	if not multiplayer.is_server():
		return
	ship_spawner.spawn({"name": "JUNK%d" % (ships.get_child_count() + 1), "origin": xform.origin,
		"basis": xform.basis.get_rotation_quaternion()})


func _spawn_ship(data: Variant) -> Node:
	var d: Dictionary = data
	var sh := SHIP_SCENE.instantiate() as Ship
	sh.name = String(d["name"])
	sh.transform = Transform3D(Basis(d["basis"] as Quaternion), d["origin"])
	return sh


func ship_of(peer: int) -> Ship:
	for sh: Node in ships.get_children():
		if (sh as Ship).seats.has(peer):
			return sh
	return null


func is_pilot(peer: int) -> bool:
	var sh := ship_of(peer)
	return sh != null and int(sh.seats[peer]) == 0


@rpc("any_peer", "call_local", "reliable")
func request_board() -> void:
	if not multiplayer.is_server():
		return
	var id := _sender()
	var p := player_by_peer(id)
	if p == null or ship_of(id) != null:
		return
	for sh: Node in ships.get_children():
		var ship := sh as Ship
		if ship.hull_distance(p.global_position) > Balance.BOARD_RANGE + 2.0:
			continue
		var seat := ship.free_seat()
		if seat < 0:
			continue
		_release(id)
		var seats_copy := ship.seats.duplicate()
		seats_copy[id] = seat
		_set_seats.rpc(ship.name, seats_copy)
		effects.play_at.rpc("grab", ship.global_position)
		return


@rpc("any_peer", "call_local", "reliable")
func request_unboard() -> void:
	if not multiplayer.is_server():
		return
	var id := _sender()
	var ship := ship_of(id)
	if ship == null:
		return
	_release(id)
	var seats_copy := ship.seats.duplicate()
	seats_copy.erase(id)
	_set_seats.rpc(ship.name, seats_copy)
	var p := player_by_peer(id)
	if p:
		p.exit_vehicle.rpc_id(id, ship.exit_point())


@rpc("authority", "call_local", "reliable")
func _set_seats(ship_name: String, new_seats: Dictionary) -> void:
	var ship := ships.get_node_or_null(ship_name) as Ship
	if ship == null:
		return
	for p: Node in players.get_children():
		var pl := p as Player
		if pl.vehicle == ship and not new_seats.has(pl.peer_id):
			pl.set_vehicle(null, -1)
	ship.set_seats(new_seats)
	for id: int in new_seats:
		var pl := player_by_peer(id)
		if pl:
			pl.set_vehicle(ship, int(new_seats[id]))


## Host: the pad finished the ship.
func on_ship_complete(pad: LaunchPad) -> void:
	spawn_ship(pad.spawn_transform())
	_milestone.rpc("ship")

## Why a building can't go at this ground point ("" = it can).
func build_problem(type: String, point: Vector3, from: Vector3) -> String:
	if not Balance.BUILDINGS.has(type) or type == "belt":
		return "Unknown building"
	if planet.is_foundation_point(point):
		return "Snack Corp foundation (no building)"
	if from.distance_to(point) > Balance.BUILD_RANGE + 4.0:
		return "Too far"
	for b: Node in buildings.get_children():
		if b is Conveyor:
			continue
		if (b as Node3D).global_position.distance_to(point) < Balance.BUILD_MIN_SPACING:
			return "Too close to another machine"
	if type == "launchpad" and launch_pad() != null:
		return "Only one Launch Pad"
	if type == "uplink":
		for b: Node in buildings.get_children():
			if b is DysonUplink:
				return "Only one Dyson Uplink"
	if not inventory.can_afford(Balance.BUILDINGS[type]["cost"]):
		return "Not enough resources"
	return ""


@rpc("any_peer", "call_local", "reliable")
func request_build(type: String, point: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var p := player_by_peer(_sender())
	if p == null:
		return
	if build_problem(type, point, p.global_position) != "":
		effects.play_at.rpc("deny", p.global_position)
		return
	inventory.spend(Balance.BUILDINGS[type]["cost"])
	_next_building_id += 1
	building_spawner.spawn({"id": _next_building_id, "type": type, "pos": point})
	effects.play_at.rpc("build", point)


func _spawn_building(data: Variant) -> Node:
	var d: Dictionary = data
	var b := Building.create(String(d["type"]))
	b.name = "B%d" % int(d["id"])
	b.building_id = int(d["id"])
	b.position = d["pos"]
	if b is Conveyor and d.has("end"):
		(b as Conveyor).end_point = d["end"]
	return b


## Remove a machine (build mode + Interact). Half the cost comes back.
@rpc("any_peer", "call_local", "reliable")
func request_demolish(building_name: String) -> void:
	if not multiplayer.is_server():
		return
	var p := player_by_peer(_sender())
	var b := buildings.get_node_or_null(building_name) as Building
	if p == null or b == null or b.type in Balance.UNREMOVABLE:
		return
	if b.global_position.distance_to(p.global_position) > Balance.BUILD_RANGE + 14.0:
		return
	var cost: Dictionary = Balance.BUILDINGS[b.type]["cost"]
	for t: String in cost:
		inventory.add(t, int(floor(int(cost[t]) * Balance.DEMOLISH_REFUND)))
	effects.play_at.rpc("deny", b.global_position)
	b.queue_free()


## Why a belt from a to b can't be placed ("" = fine).
func belt_problem(a: Vector3, b: Vector3, from: Vector3) -> String:
	var len := a.distance_to(b)
	if len < Balance.BELT_MIN_LEN:
		return "Too short"
	if len > Balance.BELT_MAX_LEN:
		return "Too long (max %d m)" % int(Balance.BELT_MAX_LEN)
	if from.distance_to(a) > Balance.BUILD_RANGE + 6.0 and from.distance_to(b) > Balance.BUILD_RANGE + 6.0:
		return "Too far"
	var up := (a - planet.global_position).normalized()
	if absf((b - a).normalized().dot(up)) > 0.75:
		return "Too steep"
	if not inventory.can_afford(Balance.BUILDINGS["belt"]["cost"]):
		return "Not enough resources"
	return ""


@rpc("any_peer", "call_local", "reliable")
func request_belt(a: Vector3, b: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var p := player_by_peer(_sender())
	if p == null:
		return
	if belt_problem(a, b, p.global_position) != "":
		effects.play_at.rpc("deny", p.global_position)
		return
	inventory.spend(Balance.BUILDINGS["belt"]["cost"])
	stats_add("belts", 1)
	_next_building_id += 1
	building_spawner.spawn({"id": _next_building_id, "type": "belt", "pos": a, "end": b})
	effects.play_at.rpc("build", (a + b) * 0.5)


## Ground under the surface point in this direction (or the nominal surface).
func ground_point(dir: Vector3) -> Vector3:
	var hit := planet.ground_hit(dir)
	return hit["position"] if hit else planet.surface_point(dir)


## Host: machines whose ground got dug away slide down to the new ground.
func _settle_buildings() -> void:
	for n: Node in buildings.get_children():
		var b := n as Building
		if b == null or b.is_queued_for_deletion() or b is Conveyor:
			continue
		var dir := (b.global_position - planet.global_position).normalized()
		var hit := planet.ground_hit(dir)
		if hit.is_empty():
			continue
		var ground: Vector3 = hit["position"]
		var gap := (b.global_position - planet.global_position).length() - (ground - planet.global_position).length()
		if gap > 0.6:
			b.position = ground
		elif gap < -3.0:
			b.position = ground # buried by something? pop back on top


# --- Rocks -------------------------------------------------------------------

var _dig_acc: Array[float] = [0.0, 0.0, 0.0]
var _settle_t: float = 0.0


## Host: the planet lost volume. Every ROCK_VOLUME of it becomes a rock.
func _on_dug(center: Vector3, r: float, removed: float, layer: int) -> void:
	if not multiplayer.is_server():
		return
	layer = clampi(layer, 0, 2)
	var ore := planet.ore_at(center)
	if ore != "":
		# Inside a deposit: ore chunks come out faster than plain rock.
		_ore_acc[ore] = float(_ore_acc.get(ore, 0.0)) + removed
		var k := 0
		var ore_vol := Balance.ORE_VOLUME / upgrades.mult("prospector", 1.65)
		while float(_ore_acc[ore]) >= ore_vol and k < 4:
			_ore_acc[ore] = float(_ore_acc[ore]) - ore_vol
			k += 1
		if k > 0:
			var up_o := (center - planet.global_position).normalized()
			spawn_rocks(center + up_o * (r * 0.6), up_o, layer, k, ore)
		_settle_t = minf(_settle_t, 0.2)
		return
	_dig_acc[layer] += removed
	var n := 0
	while _dig_acc[layer] >= Balance.ROCK_VOLUME and n < 4:
		_dig_acc[layer] -= Balance.ROCK_VOLUME
		n += 1
	if n > 0:
		var up := (center - planet.global_position).normalized()
		spawn_rocks(center + up * (r * 0.6), up, layer, n)
	_settle_t = minf(_settle_t, 0.2)


## Host: spawn loose rocks of a layer, popping out along `normal`.
var _ore_acc: Dictionary = {}


func spawn_rocks(center: Vector3, normal: Vector3, layer: int, count: int, ore: String = "") -> void:
	if not multiplayer.is_server():
		return
	var info: Dictionary = Balance.LAYERS[clampi(layer, 0, 2)]
	var free_slots := Balance.MAX_ROCKS - rocks.get_child_count()
	var spawn_n := clampi(count, 0, maxi(free_slots, 1))
	if spawn_n <= 0:
		return
	var mass_each: float = float(info["rock_mass"]) * count / spawn_n
	for i in spawn_n:
		var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.6
		var pos := center + normal * 0.8 + jitter
		var vel := normal * randf_range(3.0, 6.0) + jitter * 2.0
		if hole.active and center.distance_to(hole.global_position) < minf(hole.horizon_radius * Balance.TIDAL_FACTOR, Balance.TIDAL_MAX_REACH):
			vel += (hole.global_position - center).normalized() * 8.0
		_next_rock_id += 1
		rock_spawner.spawn({
			"id": _next_rock_id, "pos": pos, "vel": vel, "layer": layer,
			"mass": mass_each, "size": clampf(0.55 + mass_each * 0.25, 0.55, 1.6), "ore": ore,
		})


func _spawn_rock(data: Variant) -> Node:
	var d: Dictionary = data
	var r := ROCK_SCENE.instantiate() as Rock
	r.name = "Rock%d" % int(d["id"])
	r.layer = int(d["layer"])
	r.ore = String(d.get("ore", ""))
	r.rock_mass = float(d["mass"])
	r.size = float(d["size"])
	r.seed_value = float(int(d["id"]) % 97) * 0.31
	r.position = d["pos"]
	r.linear_velocity = d["vel"]
	return r


func _dev_arg(prefix: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return fallback


## Dev/screenshots: machines stand still (--dev-freeze).
var _dev_freeze := "--dev-freeze" in OS.get_cmdline_user_args()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_update_held(delta)
	_update_rock_sinks()
	if not _dev_freeze:
		for b: Node in buildings.get_children():
			if not b.is_queued_for_deletion():
				(b as Building).host_tick(delta)
	_settle_t -= delta
	if _settle_t <= 0.0:
		_settle_t = 0.5
		_settle_buildings()
	if hole.active:
		# Float higher as it grows (smoothly).
		var up := compressor.global_basis.y
		var want := compressor.intake_point() + up * Balance.hover_height(hole.horizon_radius)
		hole.global_position = hole.global_position.lerp(want, clampf(delta * 0.5, 0.0, 1.0))
	_autosave_t -= delta
	if _autosave_t <= 0.0:
		_autosave_t = 60.0
		save_game()
	_update_energy(delta)
	_update_galaxy(delta)
	_tidal_t -= delta
	if _tidal_t <= 0.0:
		_tidal_t = Balance.TIDAL_INTERVAL
		_tidal_strip(Balance.TIDAL_INTERVAL)
		_check_milestones()


## The hole tears ground off the planet when it gets big enough.
func _tidal_strip(_dt: float) -> void:
	if not hole.active:
		return
	var reach := minf(hole.horizon_radius * Balance.TIDAL_FACTOR, Balance.TIDAL_MAX_REACH)
	var hp := hole.global_position
	var below := (hp - planet.global_position).normalized()
	if (hp - planet.global_position).length() - planet.radius > reach:
		return
	for i in Balance.TIDAL_DIGS:
		var dir := (below + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.35).normalized()
		var hit := planet.ground_hit(dir)
		if hit.is_empty():
			continue
		var at: Vector3 = hit["position"]
		var d := at.distance_to(hp)
		if d < reach and planet.is_diggable(at):
			planet.dig(at, Balance.TIDAL_RADIUS * (1.0 + (reach - d) / reach))


## Machines run faster while the team has energy.
func power_factor() -> float:
	return Balance.POWERED_BOOST if inventory.energy > 0 else 1.0


func _update_energy(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	while not _fed_log.is_empty() and now - float(_fed_log[0][0]) > Balance.ACCRETION_WINDOW:
		_fed_log.pop_front()
	var fed := 0.0
	for e: Array in _fed_log:
		fed += float(e[1])
	hole.accretion = fed / Balance.ACCRETION_WINDOW if hole.active else 0.0
	var produce := dyson.energy_rate(hole.accretion) if hole.active else 0.0
	var use := 0.0
	for n: Node in buildings.get_children():
		if n is AccretionCollector:
			produce += (n as AccretionCollector).energy_rate(hole.accretion)
		elif (n is AutoMiner or n is SnackCannon or n is Fabricator) and (n as Building).working:
			use += Balance.MACHINE_ENERGY
	if inventory.energy <= 0:
		use = 0.0
	energy_rate = produce - use
	_energy_frac += energy_rate * delta
	if absf(_energy_frac) >= 1.0:
		var units := int(_energy_frac)
		_energy_frac -= units
		inventory.energy = maxi(inventory.energy + units, 0)


## Unlock a hat in the local profile; returns a line for the message.
func _unlock_text(hat: int) -> String:
	if Profile.unlock_hat(hat):
		return "\nNew hat unlocked: %s!" % Profile.HATS[hat]
	return ""


# --- Galaxy act ---------------------------------------------------------------

## Host: a Delivery Beacon ordered something.
func order_delivery(kind: String) -> void:
	var info: Dictionary = Balance.DELIVERIES[kind]
	var dir := Vector3(randf_range(-1, 1), randf_range(-0.4, 0.6), randf_range(-1, 1)).normalized()
	var pos := hole.global_position + dir * Balance.DELIVERY_DISTANCE
	var vel := -dir * 14.0
	_next_rock_id += 1
	rock_spawner.spawn({"id": _next_rock_id, "pos": pos, "vel": vel, "layer": int(info["layer"]),
		"mass": float(info["mass"]), "size": float(info["size"])})
	_milestone.rpc("order_" + kind)


@rpc("authority", "call_local", "reliable")
func _galaxy_state(fed: float, merged: int, overload: float) -> void:
	galaxy_fed = fed
	mergers = merged
	overload_left = overload


@rpc("authority", "call_local", "reliable")
func _merger_fx(at: Vector3) -> void:
	_research_reward("merger")
	hole.flash(4.0)
	effects.play_at("collapse", at)
	effects.play_at("boom", at)
	var lp := get_tree().get_first_node_in_group("local_player") as Player
	if lp:
		lp.add_shake(1.5)
		if lp.vehicle == null:
			lp.velocity += (lp.global_position - at).normalized() * Balance.MERGER_SHOCK
	hud.show_message("BLACK HOLE MERGER!\nGravitational waves detected. Somewhere, a physicist is crying happy tears.", 6.0)


func _update_galaxy(delta: float) -> void:
	if ended:
		return
	if overload_left < 0.0 and galaxy_fed >= Balance.GALAXY_GOAL:
		overload_left = Balance.OVERLOAD_TIME
		_galaxy_state.rpc(galaxy_fed, mergers, overload_left)
		_milestone.rpc("overload")
	if overload_left >= 0.0:
		var before := int(overload_left)
		overload_left -= delta
		hole.flash(delta * 2.0 * (1.0 + (Balance.OVERLOAD_TIME - overload_left) / 10.0))
		if int(overload_left) != before:
			_galaxy_state.rpc(galaxy_fed, mergers, overload_left)
		if overload_left <= 0.0:
			_big_bang.rpc()


@rpc("authority", "call_local", "reliable")
func _big_bang() -> void:
	ended = true
	if multiplayer.is_server():
		_write_new_universe_save()
	effects.play_at("collapse", hole.global_position)
	hud.show_ending(universe)


## The next universe: fresh planet, keep some progress as a bonus.
func _write_new_universe_save() -> void:
	var bonus := {}
	for k: String in Upgrades.KEYS:
		bonus[k] = mini(upgrades.level(k) + 1, Upgrades.MAX_LEVEL)
	bonus["skills"] = upgrades.skills.duplicate()  # the tree carries over
	bonus["stats"] = upgrades.stats.duplicate()
	SaveGame.write({"universe": universe + 1, "upgrades": bonus,
		"inventory": {"rock": 40 * universe, "metal": 20 * universe, "crystal": 10 * universe}})


func _check_milestones() -> void:
	if not dyson_done and dyson.segments >= Balance.DYSON_GOAL:
		dyson_done = true
		_milestone.rpc("dyson")
	var eaten := planet.eaten_fraction()
	if not quake_done and eaten >= Balance.QUAKE_AT:
		quake_done = true
		_quake()
	if not planet_goal_done and eaten >= Balance.PLANET_GOAL:
		planet_goal_done = true
		_milestone.rpc("planet_goal")


## The crust gives way: big chunks collapse at once.
func _quake() -> void:
	_milestone.rpc("quake")
	for i in Balance.QUAKE_DIGS:
		var dir := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		var hit := planet.ground_hit(dir)
		if hit and planet.is_diggable(hit["position"]):
			planet.dig(hit["position"], randf_range(2.5, 4.5))


## Story milestones pay Research Data into the team pile (skill tree currency).
const MILESTONE_RESEARCH := {"hole": 3, "quake": 2, "planet_goal": 3, "ship": 3, "dyson": 5, "merger": 4}


func _research_reward(what: String) -> void:
	var n := int(MILESTONE_RESEARCH.get(what, 0))
	if n <= 0:
		return
	if multiplayer.is_server():
		inventory.add("research", n)
	hud.toast("+%d Research Data" % n, "memo", "Spend it in the skill tree (pause menu).")


@rpc("authority", "call_local", "reliable")
func _milestone(what: String) -> void:
	_research_reward(what)
	match what:
		"quake":
			quake_done = true
			effects.play_at("rumble", planet.global_position + Vector3.UP * planet.radius)
			effects.play_at("boom", planet.global_position + Vector3.UP * planet.radius)
			for p: Node in players.get_children():
				(p as Player).add_shake(1.2)
			hud.show_message("PLANETQUAKE!\nThe crust is giving up. Snack Corp calls this 'progress'.", 5.0)
		"ship":
			hud.show_message("THE SHIP IS READY!\nIt's held together with tape and optimism.\nWalk up and press Y / E to board.", 6.0)
		"overload":
			hud.show_message("WARNING: SINGULARITY OVERLOAD\nThe hole has eaten too much galaxy. Snack Corp recommends: panic, gracefully.", 7.0)
		"order_planetoid":
			hud.show_message("Delivery incoming: one (1) planet. Please sign here.", 4.0)
		"order_star":
			hud.show_message("Delivery incoming: a STAR. Do not touch. Seriously.", 4.0)
		"order_rogue_hole":
			hud.show_message("Delivery incoming: ...another black hole?! Brace for merger.", 5.0)
		"dyson":
			dyson_done = true
			_unlock_text(4)
			hud.show_message("DYSON SPHERE ONLINE!\nSnack Corp's stock price just tripled.\nNext: feed it the galaxy. Build a Drone Bay and a Delivery Beacon.", 7.0)
		"planet_goal":
			planet_goal_done = true
			hole.max_mass = Balance.HOLE_MAX_MASS_SPACE
			_unlock_text(5)
			hud.show_message("%d%% OF THE PLANET EATEN!\nBuild a Fabricator and a Launch Pad, then go catch asteroids.\nThe hole may now grow bigger. Gulp." % int(Balance.PLANET_GOAL * 100.0), 7.0)


func _update_held(_delta: float) -> void:
	for id: int in _held.keys():
		var r := _held[id] as Rock
		var p := player_by_peer(id)
		if r == null or not is_instance_valid(r) or p == null:
			_held.erase(id)
			continue
		if r.holder != id:
			continue # helpers add power; the main holder steers
		var ship := ship_of(id)
		var power := Balance.TOOL_POWER * upgrades.factor("tractor")
		var target := p.head.global_position + p.aim_direction() * Balance.HOLD_DISTANCE
		if ship and is_pilot(id):
			target = ship.hold_point(Balance.SHIP_HOLD_DISTANCE + r.size)
			power = Balance.SHIP_POWER * upgrades.factor("tractor")
		# Heavy things follow slowly: grab them together (or use the ship).
		var helpers: Array = r.get_meta("helpers", [])
		for h: int in helpers:
			power += Balance.SHIP_POWER if is_pilot(h) else Balance.HELPER_POWER
		var follow := clampf(power / maxf(r.rock_mass, 0.01), 0.05, 1.0)
		var vel := (target - r.global_position) * 14.0 * follow
		if ship and is_pilot(id):
			vel += ship.linear_velocity
		r.linear_velocity = vel
		r.angular_velocity *= 0.9


## Compressor intake and black hole pull/eat loose rocks.
func _update_rock_sinks() -> void:
	var intake := compressor.intake_point()
	var charging := compressor.state == Compressor.State.CHARGING
	for node in rocks.get_children():
		var r := node as Rock
		if r == null or r.is_queued_for_deletion():
			continue
		if hole.active:
			var to_hole := hole.global_position - r.global_position
			var dist := to_hole.length()
			var reach := hole.influence_radius() * Balance.ROCK_PULL_RADIUS_FACTOR
			if dist < reach and r.holder == 0:
				r.apply_central_force(to_hole / dist * Balance.ROCK_PULL * r.mass * (1.0 - dist / reach + 0.2))
			r.set_heat(1.0 - clampf(dist / (hole.horizon_radius * 8.0), 0.0, 1.0))
			if dist < maxf(hole.horizon_radius * 1.5, 1.2) + (r.size * 0.5 if r.layer >= Rock.LAYER_PLANETOID else 0.0):
				_eat_rock(r)
				continue
			if r.layer >= Rock.LAYER_PLANETOID:
				# Snack Corp's delivery tractor steers orders into the hole.
				var lateral := r.linear_velocity - to_hole / dist * r.linear_velocity.dot(to_hole / dist)
				r.apply_central_force((to_hole / dist * 4.0 - lateral * 0.5) * r.mass)
		if charging and r.holder == 0:
			var to_core := intake - r.global_position
			var dc := to_core.length()
			if dc < Balance.INTAKE_RADIUS * 2.0:
				r.apply_central_force(to_core / dc * Balance.INTAKE_PULL * r.mass)
			if dc < 1.6:
				compressor.feed(r.rock_mass)
				stats_add("fed", 1)
				effects.play_at.rpc("crunch", r.global_position)
				_free_rock(r)


func _eat_rock(r: Rock) -> void:
	hole.feed(Balance.feed_gain(r.rock_mass, hole.mass))
	stats_add("fed", 1)
	_fed_log.append([Time.get_ticks_msec() / 1000.0, r.rock_mass])
	if dyson_done and not ended:
		galaxy_fed += r.rock_mass
		_galaxy_state.rpc(galaxy_fed, mergers, overload_left)
	if r.layer == Rock.LAYER_ROGUE:
		mergers += 1
		hole.max_mass = Balance.HOLE_MAX_MASS_GALAXY
		hole.mass = minf(hole.mass + Balance.MERGER_MASS, hole.max_mass)
		_merger_fx.rpc(hole.global_position)
		for n: Node in rocks.get_children():
			var rr := n as Rock
			if rr and rr != r:
				var away := (rr.global_position - hole.global_position).normalized()
				rr.linear_velocity += away * Balance.MERGER_SHOCK * 0.5
	elif r.layer == Rock.LAYER_STAR:
		_flash_hole.rpc(3.0)
		effects.play_at.rpc("boom", hole.global_position)
	effects.play_at.rpc("gulp", r.global_position)
	_flash_hole.rpc(0.4)
	_free_rock(r)


func _free_rock(r: Rock) -> void:
	for id: int in _held.keys():
		if _held[id] == r:
			_release(id)
	r.queue_free()


# --- Collapse and the hole ------------------------------------------------------

func _on_collapse_started() -> void:
	hud.show_message("CRITICAL DENSITY", 3.0)
	effects.play_at("rumble", compressor.intake_point())


func _on_collapsed() -> void:
	# Host only (Compressor emits on the server). The first hole pays research.
	stats_add("holes", 1)
	if upgrades.stat("holes") == 1:
		_research_note.rpc("hole")
	_activate_hole.rpc(compressor.intake_point() + compressor.global_basis.y * Balance.HOLE_HOVER_HEIGHT,
		Balance.HOLE_START_MASS)


@rpc("authority", "call_local", "reliable")
func _research_note(what: String) -> void:
	_research_reward(what)


@rpc("authority", "call_local", "reliable")
func _activate_hole(pos: Vector3, start_mass: float) -> void:
	hole.global_position = pos
	hole.mass = start_mass
	hole.active = true
	hole.flash(3.0)
	effects.play_at("collapse", pos)
	effects.play_at("boom", pos)
	hud.show_message("YOU MADE A BLACK HOLE!\nIt's tiny and it's starving. Feed it!" + _unlock_text(3), 5.0)


func _on_hole_popped() -> void:
	# Host only (evaporation runs on the server).
	compressor.reset_after_pop()
	_hole_popped_fx.rpc(hole.global_position)


@rpc("authority", "call_local", "reliable")
func _hole_popped_fx(pos: Vector3) -> void:
	hole.active = false
	effects.play_at("pop", pos)
	hud.show_message("POP! The black hole evaporated.\nSnack Corp is disappointed. Recharge the compressor.", 5.0)


@rpc("authority", "call_local", "unreliable")
func _flash_hole(amount: float) -> void:
	hole.flash(amount)


# --- Smoke test reporting -----------------------------------------------------

func _process(delta: float) -> void:
	if _smoke_seconds > 0.0 and "--smoke-mine" in OS.get_cmdline_user_args():
		_smoke_mine()
	if _smoke_seconds > 0.0 and "--smoke-board" in OS.get_cmdline_user_args():
		_smoke_board()
	if _smoke_seconds > 0.0 and "--smoke-stock" in OS.get_cmdline_user_args() and not has_meta("smoke_stocked") and multiplayer.is_server():
		set_meta("smoke_stocked", true)
		inventory.from_dict({"rock": 200, "metal": 80, "crystal": 30, "copper": 20, "gold": 10, "wire": 4})
		_next_building_id += 1
		building_spawner.spawn({"id": _next_building_id, "type": "workbench", "pos": ground_point(Vector3(0.3, 1, 0.3))})
	if _smoke_seconds > 0.0 and "--smoke-factory" in OS.get_cmdline_user_args():
		_smoke_factory()
	if _smoke_seconds > 0.0:
		_smoke_seconds -= delta
		_smoke_tick -= delta
		if _smoke_tick <= 0.0:
			_smoke_tick = 1.0
			_print_smoke_report()
		if _smoke_seconds <= 0.0:
			_print_smoke_report()
			get_tree().quit()


## Smoke test: walk off the foundation, look down and hold the mining beam.
func _smoke_mine() -> void:
	var p := get_tree().get_first_node_in_group("local_player") as Player
	if p == null or p.has_meta("smoke_mining"):
		return
	p.set_meta("smoke_mining", true)
	p.global_position = planet.surface_point(Vector3(-0.4, 1, 0.35), 1.0)
	p.look_pitch = -1.3
	Input.action_press("tool_primary")


## Smoke test (client): walk to the host's workbench, craft wire, lay a belt, buy a skill.
func _smoke_factory() -> void:
	var p := get_tree().get_first_node_in_group("local_player") as Player
	if p == null or p.has_meta("smoke_factory") or buildings.get_child_count() == 0:
		return
	p.set_meta("smoke_factory", true)
	var bench := buildings.get_child(0) as Node3D
	p.global_position = bench.global_position + bench.global_position.normalized() * 1.2
	await get_tree().create_timer(0.6).timeout
	request_craft.rpc_id(1, "wire")
	var a := ground_point(Vector3(0.36, 1, 0.3)) + ground_point(Vector3(0.36, 1, 0.3)).normalized() * 0.6
	var b := ground_point(Vector3(0.36, 1, 0.38)) + ground_point(Vector3(0.36, 1, 0.38)).normalized() * 0.6
	request_belt.rpc_id(1, a, b)
	request_upgrade.rpc_id(1, "mining")


## Smoke test: get in the host's ship and fly forward.
func _smoke_board() -> void:
	var p := get_tree().get_first_node_in_group("local_player") as Player
	if p == null or ships.get_child_count() == 0:
		return
	var ship := ships.get_child(0) as Ship
	if p.vehicle == null and not p.has_meta("smoke_boarding"):
		p.set_meta("smoke_boarding", true)
		p.global_position = ship.global_position + ship.global_basis.y * 1.0
		await get_tree().create_timer(0.5).timeout
		request_board.rpc_id(1)
	elif p.is_pilot():
		Input.action_press("move_forward")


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
		"planet_removed": snappedf(planet.removed_volume, 0.1),
		"worst_remesh_ms": planet.worst_flush_us / 1000.0,
		"peak_dirty": planet.peak_dirty,
		"worst_drain_ms": planet.worst_drain_ms,
		"crater_r": snappedf((planet.ground_hit(Vector3(0.35, 1, -0.3)).get("position", Vector3.ZERO) as Vector3).length(), 0.1),
		"rocks": rocks.get_child_count(),
		"compressor_mass": compressor.mass_fed,
		"ship_pos": SaveGame.vec_to_array(ships.get_child(0).global_position) if ships.get_child_count() > 0 else [],
		"pilot": (ships.get_child(0) as Ship).pilot_id if ships.get_child_count() > 0 else 0,
		"inv": inventory.to_dict(),
		"mining": upgrades.level("mining"),
		"skills": upgrades.skills,
		"stats": upgrades.stats,
		"belts": buildings.get_children().filter(func(n: Node) -> bool: return n is Conveyor).map(
			func(n: Node) -> Array: return SaveGame.vec_to_array((n as Conveyor).end_point)),
	}))
