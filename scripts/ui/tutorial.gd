class_name Tutorial
extends RefCounted
## First-time hints for Acts 0-1. Each step shows until its condition is met.
## Progress is per local profile (Profile.tutorial_step).

const STEPS: Array[Dictionary] = [
	{"text": "Look around (right stick / mouse) and walk (left stick / WASD).", "done": "moved"},
	{"text": "Aim at the ground and hold RT / LMB to mine a tile.", "done": "mined"},
	{"text": "Hold LT / RMB on a rock to grab it.", "done": "grabbed"},
	{"text": "Carry it to the Compressor Core (big ring) and throw it in with RT / LMB.", "done": "fed"},
	{"text": "Keep feeding until the core collapses. Tip: press Y / E on a rock to pocket it for building.", "done": "hole"},
	{"text": "Throw rocks UP into the black hole so it doesn't evaporate. Build machines with D-pad up / Tab.", "done": "built"},
]


static func current_text(step: int) -> String:
	return STEPS[step]["text"] if step < STEPS.size() else ""


## Returns the new step after checking the current condition.
static func advance(step: int, w: World, p: Player) -> int:
	if step >= STEPS.size() or p == null:
		return step
	var ok := false
	match String(STEPS[step]["done"]):
		"moved": ok = p.global_position.distance_to(p.spawn_point) > 4.0
		"mined": ok = w.planet.alive_count() < w.planet.tile_count()
		"grabbed": ok = p.held_rock_name != ""
		"fed": ok = w.compressor.mass_fed > 0.0
		"hole": ok = w.hole.active or w.compressor.state != Compressor.State.CHARGING
		"built": ok = w.buildings.get_child_count() > 0
	return step + 1 if ok else step
