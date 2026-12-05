class_name Tutorial
extends RefCounted
## First-time hints for Acts 0-1 and the factory tools (ore, workbench, belts, skills). Each step shows until its condition is met.
## Progress is per local profile (Profile.tutorial_step).

## "action" is shown as a glyph chip for the active device.
const STEPS: Array[Dictionary] = [
	{"action": "move_forward", "text": "Walk around and look at your new planet.", "done": "moved"},
	{"action": "tool_primary", "text": "Hold to drill into the ground.", "done": "mined"},
	{"action": "tool_secondary", "text": "Hold on a rock to grab it.", "done": "grabbed"},
	{"action": "tool_primary", "text": "Throw it into the Compressor Core (the big ring).", "done": "fed"},
	{"action": "interact", "text": "Pocket rocks for building. Keep feeding until the core collapses.", "done": "hole"},
	{"action": "build_menu", "text": "Build machines. Fling rocks up so the hole doesn't evaporate.", "done": "built"},
	{"action": "tool_primary", "text": "Green mounds are copper, glinting ones are gold. Drill them for ore.", "done": "ore"},
	{"action": "build_menu", "text": "Build a Workbench and press Interact at it to craft wire.", "done": "crafted"},
	{"action": "build_menu", "text": "Conveyors: click a start, then an end. They snap to cannons and miners.", "done": "belt"},
	{"action": "pause", "text": "Spend Research Data in the skill tree (pause menu).", "done": "skill"},
]


static func current_action(step: int) -> String:
	return STEPS[step]["action"] if step < STEPS.size() else ""


static func current_text(step: int) -> String:
	return STEPS[step]["text"] if step < STEPS.size() else ""


## Returns the new step after checking the current condition.
static func advance(step: int, w: World, p: Player) -> int:
	if step >= STEPS.size() or p == null:
		return step
	var ok := false
	match String(STEPS[step]["done"]):
		"moved": ok = p.global_position.distance_to(p.spawn_point) > 4.0
		"mined": ok = w.planet.removed_volume > 0.0
		"grabbed": ok = p.held_rock_name != ""
		"fed": ok = w.compressor.mass_fed > 0.0
		"hole": ok = w.hole.active or w.compressor.state != Compressor.State.CHARGING
		"built": ok = w.buildings.get_child_count() > 0
		"ore": ok = w.upgrades.stat("ore_copper") + w.upgrades.stat("ore_gold") > 0
		"crafted": ok = w.upgrades.stat("crafted") > 0
		"belt": ok = w.upgrades.stat("belts") > 0
		"skill": ok = w.upgrades.stat("skills") > 0
	return step + 1 if ok else step
