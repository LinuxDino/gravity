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
## Tiles per cube face edge (6 * N * N tiles per layer).
const TILES_PER_EDGE := 16
## Tiles closer than this to the compressor can't be mined ("Snack Corp foundation").
const FOUNDATION_RADIUS := 9.0

# --- Tools -------------------------------------------------------------------
const MINE_RANGE := 14.0
const MINE_DPS := 1.6
const GRAB_RANGE := 12.0
const HOLD_DISTANCE := 3.2
const THROW_SPEED := 26.0
const MAX_ROCKS := 160

# --- Compressor core -------------------------------------------------------
## Mass needed to collapse, per player count (solo, 2, 3, 4 players).
const COLLAPSE_MASS: Array[float] = [45.0, 65.0, 85.0, 100.0]
const INTAKE_RADIUS := 4.5
const INTAKE_PULL := 18.0

# --- Black hole ----------------------------------------------------------
const HOLE_START_MASS := 0.3
const HOLE_HOVER_HEIGHT := 22.0
## Hawking-style evaporation: dM/dt = -EVAPORATION / M^2 (small holes die fast).
const EVAPORATION := 0.00025
## Hole mass gained per unit of rock mass fed.
const FEED_EFFICIENCY := 0.012
## Below this the hole pops (setback: compressor keeps this share of its mass).
const POP_MASS := 0.12
const POP_REFUND := 0.35
## Extra pull on loose rocks so tossing them in feels good.
const ROCK_PULL_RADIUS_FACTOR := 3.0
const ROCK_PULL := 30.0


# --- Buildings (tier 1 automation) ------------------------------------------
const BUILDINGS := {
	"miner": {"name": "Auto-Miner", "cost": {"rock": 12, "metal": 4},
		"desc": "Drills tiles around it, then digs its own shaft."},
	"magnet": {"name": "Rock Magnet", "cost": {"rock": 8, "metal": 2},
		"desc": "Pulls loose rocks to the nearest Snack Cannon."},
	"cannon": {"name": "Snack Cannon", "cost": {"rock": 15, "metal": 8},
		"desc": "Fires rocks at the black hole (or into the compressor)."},
}
const BUILD_ORDER: Array[String] = ["miner", "magnet", "cannon"]
const BUILD_RANGE := 18.0
const BUILD_MIN_SPACING := 4.5
const MINER_RADIUS := 9.0
const MINER_DPS := 0.9
const MAGNET_RADIUS := 16.0
const MAGNET_PULL := 22.0
const CANNON_INTAKE := 2.6
const CANNON_COOLDOWN := 0.5
const CANNON_SPEED := 34.0


static func collapse_mass(players: int) -> float:
	return COLLAPSE_MASS[clampi(players, 1, COLLAPSE_MASS.size()) - 1]


## Mass change per second from evaporation (negative).
static func evaporation_rate(mass: float) -> float:
	return -EVAPORATION / maxf(mass * mass, 0.0001)
