class_name Achievements
extends Node
## Per-player achievements. Checked on each client from the shared world state
## (team stats, milestones); unlocks are saved in Profile (user://) and pop a
## toast. A Steam hook is in place for when the game has a real app ID
## (app 480 has no achievements of ours, so it's a no-op there).

signal unlocked(id: String)

## id -> [name, description, icon, check(World) -> bool]
static func list() -> Array:
	return [
		["snack_attack", "Snack Attack", "Pocket your first rock.", "rock_lorc", func(w: World) -> bool: return w.upgrades.stat("pocketed") >= 1],
		["its_alive", "It's Alive!", "Collapse the Compressor Core into a black hole.", "vortex_lorc", func(w: World) -> bool: return w.hole.active or w.dyson_done],
		["shiny", "Shiny!", "Dig out copper ore.", "stone-pile_delapouite", func(w: World) -> bool: return w.upgrades.stat("ore_copper") >= 1],
		["gold_rush", "Gold Rush", "Dig out gold ore.", "crystal-bars_lorc", func(w: World) -> bool: return w.upgrades.stat("ore_gold") >= 1],
		["hands_on", "Hands-On", "Craft 5 things at a Workbench.", "hammer-nails_lorc", func(w: World) -> bool: return w.upgrades.stat("crafted") >= 5],
		["belt_it_out", "Belt It Out", "Build a conveyor.", "robot-grab_delapouite", func(w: World) -> bool: return w.upgrades.stat("belts") >= 1],
		["spaghetti", "Spaghetti Logistics", "Build 12 conveyors.", "gears_lorc", func(w: World) -> bool: return w.upgrades.stat("belts") >= 12],
		["automation_nation", "Automation Nation", "Run 3 Auto-Miners at once.", "drill_lorc", func(w: World) -> bool: return _count(w, AutoMiner) >= 3],
		["book_smart", "Book Smart", "Unlock a skill.", "crystal-growth_lorc", func(w: World) -> bool: return w.upgrades.stat("skills") >= 1],
		["galaxy_brain", "Galaxy Brain", "Unlock 10 skill levels.", "portal_lorc", func(w: World) -> bool: return w.upgrades.stat("skills") >= 10],
		["snack_feeder", "Professional Feeder", "Feed 200 rocks to the core or the hole.", "chips-bag_delapouite", func(w: World) -> bool: return w.upgrades.stat("fed") >= 200],
		["shake_it_off", "Shake It Off", "Survive a planetquake.", "lightning-arc_lorc", func(w: World) -> bool: return w.quake_done],
		["duct_tape", "Duct Tape Aviation", "Finish building JUNK-01.", "spaceship_delapouite", func(w: World) -> bool: return w.ships.get_child_count() > 0],
		["eat_the_planet", "Planet? What Planet?", "Feed the hole most of the planet.", "ringed-planet_lorc", func(w: World) -> bool: return w.planet_goal_done],
		["dyson_do_good", "Dyson Do Good", "Bring the Dyson sphere online.", "sun_lorc", func(w: World) -> bool: return w.dyson_done],
		["holey_matrimony", "Hole-y Matrimony", "Merge two black holes.", "cubeforce_lorc", func(w: World) -> bool: return w.mergers >= 1],
		["big_bang", "The Big Bang", "Overload the hole and start a new universe.", "energise_lorc", func(w: World) -> bool: return w.ended or w.universe > 1],
	]


static func _count(w: World, cls: Variant) -> int:
	var n := 0
	for b: Node in w.buildings.get_children():
		if is_instance_of(b, cls):
			n += 1
	return n


static func icon_of(entry: Array) -> Texture2D:
	return load("res://assets/icons/%s.svg" % entry[3]) as Texture2D


var _t: float = 0.0


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	var w := get_parent() as World
	if w == null or not w.is_node_ready():
		return
	for a: Array in list():
		var id: String = a[0]
		if id in Profile.achievements:
			continue
		if (a[4] as Callable).call(w) and Profile.unlock_achievement(id):
			unlocked.emit(id)
			w.hud.toast("Achievement: " + String(a[1]), "memo", String(a[2]))
			AudioDirector.ui_sound(preload("res://audio/ui/confirmation_002.ogg"))
			_steam_unlock(id)


func _steam_unlock(id: String) -> void:
	if not Net.steam_ok or not Engine.has_singleton("Steam"):
		return
	var steam := Engine.get_singleton("Steam")
	if steam.has_method("setAchievement"):
		steam.call("setAchievement", id)
		steam.call("storeStats")
