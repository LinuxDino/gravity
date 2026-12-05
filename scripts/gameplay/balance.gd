class_name Balance
extends RefCounted
## All gameplay tuning numbers in one place. Tweak these after playtests.

# --- Planet ------------------------------------------------------------------
const PLANET_RADIUS := 60.0
const PLANET_GRAVITY := 12.0
## Layers from the outside in: [outer radius, inner radius, hit points, rocks per tile]
const LAYERS: Array = [
	{"name": "Crust", "outer": 60.0, "inner": 54.0, "hp": 2.0, "rocks": 4, "rock_mass": 1.0},
	{"name": "Mantle", "outer": 54.0, "inner": 45.0, "hp": 3.5, "rocks": 5, "rock_mass": 1.6},
	{"name": "Deep Core", "outer": 45.0, "inner": 36.0, "hp": 5.0, "rocks": 5, "rock_mass": 2.5},
]
## Ground closer than this to the compressor axis can't be dug ("Snack Corp foundation").
const FOUNDATION_RADIUS := 9.0
## Dug volume (m3) per ore chunk inside a copper/gold deposit (plain rock: ROCK_VOLUME).
const ORE_VOLUME := 9.0

# --- Digging (smooth voxel planet) -----------------------------------------------
## The drill carves a sphere this big every DIG_INTERVAL seconds.
const MINE_RADIUS := 1.15
const DIG_INTERVAL := 0.12
const DIG_RADIUS_MAX := 2.6
## Deeper layers are harder: drill radius multiplier per layer.
const LAYER_DIG_SCALE: Array[float] = [1.0, 0.85, 0.7]
## Every this many m^3 dug out becomes one loose rock.
const ROCK_VOLUME := 14.0
const MINER_INTERVAL := 0.45
const MINER_RADIUS_DIG := 1.4
const TIDAL_DIGS := 3
const TIDAL_RADIUS := 1.6
const QUAKE_DIGS := 30

# --- Tools -------------------------------------------------------------------
const MINE_RANGE := 14.0
const MINE_DPS := 1.6
const GRAB_RANGE := 12.0
const HOLD_DISTANCE := 3.2
const THROW_SPEED := 26.0
const MAX_ROCKS := 220

# --- Compressor core -------------------------------------------------------
## Mass needed to collapse, per player count (solo, 2, 3, 4 players).
const COLLAPSE_MASS: Array[float] = [45.0, 65.0, 85.0, 100.0]
const INTAKE_RADIUS := 4.5
const INTAKE_PULL := 18.0

# --- Black hole ----------------------------------------------------------
const HOLE_START_MASS := 0.3
const HOLE_HOVER_HEIGHT := 22.0
## Hawking-style evaporation: dM/dt = -EVAPORATION / M^2 (small holes die fast).
## Unfed, a fresh 0.3 hole lasts ~3.5 min.
const EVAPORATION := 0.00004
## Growth: dM = FEED_EFFICIENCY * rock_mass / M (bigger holes need more food).
## Eating ~60% of the planet takes a fresh hole to roughly the cap.
const FEED_EFFICIENCY := 0.001
## Snack Corp containment limit while it hovers over the planet (Act 2).
const HOLE_MAX_MASS := 3.0
## The hole floats higher as it grows so its disk never clips the planet.
const HOLE_HOVER_PER_RS := 13.0
## Below this the hole pops (setback: compressor keeps this share of its mass).
const POP_MASS := 0.12
const POP_REFUND := 0.35
## Extra pull on loose rocks so tossing them in feels good.
const ROCK_PULL_RADIUS_FACTOR := 3.0
const ROCK_PULL := 30.0


# --- Buildings (tier 1 automation) ------------------------------------------
const BUILDINGS := {
	"workbench": {"name": "Workbench", "cost": {"rock": 10, "metal": 3},
		"desc": "Craft by hand: wire, plates, circuits and Research Data."},
	"belt": {"name": "Conveyor", "cost": {"rock": 4, "wire": 1},
		"desc": "Click a start, then an end. Ends snap to belts and machines. R/F (D-pad) raise and lower."},
	"miner": {"name": "Auto-Miner", "cost": {"rock": 12, "metal": 4},
		"desc": "Drills a shaft straight down and spits out rocks."},
	"magnet": {"name": "Rock Magnet", "cost": {"rock": 8, "metal": 2},
		"desc": "Pulls loose rocks to the nearest Snack Cannon."},
	"cannon": {"name": "Snack Cannon", "cost": {"rock": 15, "metal": 8},
		"desc": "Fires rocks at the black hole (or into the compressor)."},
	"fabricator": {"name": "Fabricator", "cost": {"rock": 20, "metal": 12, "crystal": 4},
		"desc": "Crafts plates, circuits and thrusters for the ship."},
	"launchpad": {"name": "Launch Pad", "cost": {"rock": 30, "metal": 20},
		"desc": "Assembles the ship from parts. One per planet."},
	"collector": {"name": "Accretion Collector", "cost": {"metal": 15, "crystal": 8, "circuit": 2},
		"desc": "Beams energy out of the accretion disk."},
	"uplink": {"name": "Dyson Uplink", "cost": {"plate": 6, "circuit": 4, "crystal": 10},
		"desc": "Launches Dyson panels around the hole. One per planet."},
	"dronebay": {"name": "Drone Bay", "cost": {"plate": 8, "circuit": 6, "thruster": 3},
		"desc": "3 drones tow asteroids and rocks into the hole."},
	"beacon": {"name": "Delivery Beacon", "cost": {"plate": 10, "circuit": 10, "crystal": 20},
		"desc": "Orders planets, stars (and worse) from across the galaxy. Uses energy."},
}
## Ghost/placement keeps at least this far (m) from the builder.
const BUILD_MIN_DISTANCE := 5.0
const BUILD_ORDER: Array[String] = ["miner", "magnet", "cannon", "workbench", "belt", "fabricator", "launchpad", "collector", "uplink", "dronebay", "beacon"]

# --- Galaxy (Act 5-6) ----------------------------------------------------------
const DRONES_PER_BAY := 3
const DRONE_SPEED := 30.0
const DRONE_RANGE := 600.0
const DRONE_TOW_MASS := 120.0
const DELIVERY_INTERVAL := 40.0
const DELIVERY_ENERGY := 120
const DELIVERY_DISTANCE := 900.0
## What Snack Corp can deliver: [layer, mass, size, weight]
const DELIVERIES := {
	"planetoid": {"layer": 5, "mass": 1500.0, "size": 16.0, "weight": 5},
	"star": {"layer": 6, "mass": 5000.0, "size": 22.0, "weight": 3},
	"rogue_hole": {"layer": 7, "mass": 3000.0, "size": 2.0, "weight": 1},
}
## Galaxy-fed goal (rock mass swallowed after the Dyson sphere is online).
const GALAXY_GOAL := 20000.0
const HOLE_MAX_MASS_GALAXY := 9.0
const MERGER_MASS := 1.5
const MERGER_SHOCK := 40.0
const OVERLOAD_TIME := 45.0
## A star burns players who get this close (in star radii).
const STAR_BURN := 2.2

# --- Energy + Dyson sphere (Act 4) -------------------------------------------------
## Accretion rate = rock mass fed per second, averaged over this window.
const ACCRETION_WINDOW := 15.0
const COLLECTOR_ENERGY := 1.0
const COLLECTOR_RANGE := 160.0
const SEGMENT_ENERGY := 2.0
## Energy multiplier per unit of accretion rate (feed it faster = more power).
const ACCRETION_BONUS := 0.25
## Accretion counted for energy is capped (a swallowed star would break the economy).
const ACCRETION_BONUS_CAP := 20.0


static func accretion_multiplier(accretion: float) -> float:
	return 1.0 + minf(accretion, ACCRETION_BONUS_CAP) * ACCRETION_BONUS
## Machines run this much faster while the team has energy, and burn it.
const POWERED_BOOST := 2.0
const MACHINE_ENERGY := 0.4
const SEGMENT_COST := {"plate": 3, "circuit": 2, "crystal": 4}
const SEGMENT_INTERVAL := 2.5
const DYSON_RINGS := 3
const DYSON_SLOTS_PER_RING := 12
const DYSON_GOAL := 24
## Ring radius in horizon radii.
const DYSON_RADIUS_RS := 10.5

# --- Manufacturing (Act 3) ------------------------------------------------------
const RECIPES := {
	"plate": {"in": {"rock": 4, "metal": 2}, "time": 3.0},
	"circuit": {"in": {"metal": 3, "crystal": 2}, "time": 4.0},
	"thruster": {"in": {"plate": 2, "circuit": 1}, "time": 6.0},
}
## Workbench (hand crafting). One table for the UI and the host check.
## out: what you get, in: what it costs, unlock: skill needed ("" = always).
const CRAFT := {
	"wire": {"name": "Copper Wire", "in": {"copper": 2}, "out": {"wire": 3}, "unlock": "",
		"desc": "Spools of wire. Conveyors and cheap circuits need it."},
	"plate": {"name": "Hull Plate", "in": {"rock": 4, "metal": 2}, "out": {"plate": 1}, "unlock": "",
		"desc": "Bent, bolted, good enough for space."},
	"circuit": {"name": "Circuit (wired)", "in": {"metal": 1, "wire": 2, "crystal": 1}, "out": {"circuit": 1}, "unlock": "",
		"desc": "Cheaper than the Fabricator's recipe if you have wire."},
	"thruster": {"name": "Thruster", "in": {"plate": 2, "circuit": 1}, "out": {"thruster": 1}, "unlock": "",
		"desc": "Points fire the other way."},
	"research": {"name": "Research Data", "in": {"gold": 2, "crystal": 2}, "out": {"research": 1}, "unlock": "",
		"desc": "Gold-plated science. Spend it in the skill tree."},
	"research_bulk": {"name": "Research Data x3", "in": {"gold": 5, "crystal": 4, "circuit": 1}, "out": {"research": 3}, "unlock": "lab_rat",
		"desc": "Bulk science. Needs the Lab Rat skill."},
}
## Machines you can't remove (story-critical).
const UNREMOVABLE: Array[String] = ["launchpad", "uplink"]
## Share of the cost you get back when removing a machine.
const DEMOLISH_REFUND := 0.5
## Conveyors
const BELT_SPEED := 3.5        ## m/s
const BELT_MAX_LEN := 12.0
const BELT_MIN_LEN := 1.5
const BELT_SNAP := 1.8         ## ends snap to belts/ports this close
const BELT_INTAKE := 2.2       ## loose rocks this close to a belt start get pulled on
const BELT_HEIGHT_STEP := 0.5
const BELT_MAX_HEIGHT := 5.0
## How close you must stand to use a workbench.
const WORKBENCH_RANGE := 4.5
const SHIP_GRAB_RANGE := 45.0
const SHIP_HOLD_DISTANCE := 10.0
const SHIP_THROW_SPEED := 45.0
## Distance to the ship's hull axis (Ship.hull_distance), not its center.
const BOARD_RANGE := 6.0
## Tractor "power": rocks heavier than this get carried slower (help each other!).
const TOOL_POWER := 6.0
const SHIP_POWER := 120.0
## Extra pulling power each helper adds when grabbing something heavy together.
const HELPER_POWER := 60.0

# --- Space around the planet (Act 3) ------------------------------------------
const BELT_COUNT := 64
const BELT_RADIUS_MIN := 170.0
const BELT_RADIUS_MAX := 250.0
const BELT_INCLINATION := 0.18
const ASTEROID_MASS_MIN := 15.0
const ASTEROID_MASS_MAX := 90.0
const MOON_ORBIT := 420.0
const MOON_MASS := 600.0
const MOON_SIZE := 11.0
## Hole mass cap once the planet goal is reached (it's allowed to get scary).
const HOLE_MAX_MASS_SPACE := 6.0
## The junk ship's blueprint (parts delivered to the Launch Pad).
const SHIP_COST := {"plate": 24, "circuit": 10, "thruster": 4}
const BUILD_RANGE := 18.0
const BUILD_MIN_SPACING := 4.5
const MINER_RADIUS := 9.0
const MINER_DPS := 0.9
const MAGNET_RADIUS := 16.0
const MAGNET_PULL := 22.0
const CANNON_INTAKE := 2.6
const CANNON_COOLDOWN := 0.5
const CANNON_SPEED := 34.0


# --- Eating the planet (Act 2) ---------------------------------------------
## Tiles within (horizon radius * TIDAL_FACTOR) of the hole get torn off.
const TIDAL_FACTOR := 16.0
const TIDAL_MAX_REACH := 90.0
const TIDAL_DPS := 0.25
const TIDAL_INTERVAL := 0.5
## Share of the planet eaten that triggers the big quake / the Act 2 goal.
const QUAKE_AT := 0.3
const QUAKE_TILES := 40
const PLANET_GOAL := 0.6
## Surface gravity at 0% left (fraction of the original).
const MIN_GRAVITY_FRACTION := 0.45


static func feed_gain(rock_mass: float, hole_mass: float) -> float:
	return FEED_EFFICIENCY * rock_mass / maxf(hole_mass, HOLE_START_MASS)


static func hover_height(horizon_radius: float) -> float:
	return maxf(HOLE_HOVER_HEIGHT, horizon_radius * HOLE_HOVER_PER_RS)


static func collapse_mass(players: int) -> float:
	return COLLAPSE_MASS[clampi(players, 1, COLLAPSE_MASS.size()) - 1]


## Mass change per second from evaporation (negative).
static func evaporation_rate(mass: float) -> float:
	return -EVAPORATION / maxf(mass * mass, 0.0001)
