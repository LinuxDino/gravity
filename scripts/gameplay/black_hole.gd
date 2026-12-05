class_name BlackHole
extends Node3D
## The black hole. Owns the lensing/disk shader sphere and the disk light.
## Size follows mass: horizon radius = RADIUS_PER_MASS * mass (rs = 2GM/c^2).

signal fed(amount: float)
signal popped

## Inactive holes are invisible and have no gravity (e.g. before the collapse).
@export var active: bool = true:
	set(value):
		active = value
		if is_inside_tree():
			visible = value
## Lose mass over time (Hawking evaporation, see Balance). Host only.
@export var evaporates: bool = false
## Rock mass swallowed per second (recent average). Brighter disk when high.
@export var accretion: float = 0.0
## Base disk brightness (the material's value at start).
var _base_disk: float = -1.0

const RADIUS_PER_MASS := 2.0
## Gravity strength used by scripted orbits (GM in world units).
const GM := 2800.0

@export var mass: float = 1.0:
	set(value):
		mass = maxf(value, 0.01)
		if is_inside_tree():
			_apply_size()
## Influence sphere radius in horizon radii (where lensing is computed).
@export var influence_factor: float = 16.0
## Pull on players/loose objects: Paczynski-Wiita gravity, a = k*mass/(r - rs)^2.
## (Game-tuned; scripted asteroid orbits use GM above.)
@export var pull_per_mass: float = 600.0
## Cap so the pull stays playable right at the horizon.
@export var max_pull: float = 80.0

var horizon_radius: float = RADIUS_PER_MASS
var _feed_glow: float = 0.0

@onready var _lens: MeshInstance3D = $Lensing
@onready var _light: OmniLight3D = $DiskLight


var _hum: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(Gravity.GROUP)
	_hum = AudioStreamPlayer3D.new()
	var st: AudioStreamOggVorbis = load("res://audio/sfx/kenney/spaceEngineLow_002.ogg")
	st.loop = true
	_hum.stream = st
	_hum.unit_size = 10.0
	_hum.volume_db = -4.0
	add_child(_hum)
	visible = active
	_apply_size()
	_apply_quality(Settings.quality)
	Settings.quality_changed.connect(_apply_quality)


func _process(delta: float) -> void:
	if _hum and DisplayServer.get_name() != "headless":
		if visible and not _hum.playing:
			_hum.play()
		elif not visible and _hum.playing:
			_hum.stop()
		_hum.pitch_scale = clampf(1.2 / sqrt(maxf(mass, 0.05)), 0.4, 2.0)
	if active and evaporates and multiplayer.is_server():
		mass += Balance.evaporation_rate(mass) * delta * Upgrades.team_mult(get_tree(), "hole_whisperer", 0.75)
		if mass < Balance.POP_MASS:
			active = false
			popped.emit()
	if _base_disk < 0.0:
		var v: Variant = _material().get_shader_parameter("disk_brightness")
		_base_disk = float(v) if v != null else 2.5
	var heat := clampf(accretion * 0.4, 0.0, 3.0)
	_material().set_shader_parameter("disk_brightness", _base_disk * (1.0 + heat))
	if _feed_glow > 0.0:
		_feed_glow = move_toward(_feed_glow, 0.0, delta * 1.5)
		_material().set_shader_parameter("feed_glow", _feed_glow)
		_light.light_energy = _base_light_energy() * (1.0 + _feed_glow)


## Seconds until it pops if nobody feeds it (rough, for the HUD).
func seconds_left() -> float:
	if not evaporates:
		return INF
	# Integrate dM/dt = -E/M^2 from M to POP_MASS: t = (M^3 - P^3) / (3E)
	return (pow(mass, 3.0) - pow(Balance.POP_MASS, 3.0)) / (3.0 * Balance.EVAPORATION)


## Cap for mass (INF = none).
var max_mass: float = INF


## Something fell in. Adds mass and flashes the disk.
func feed(amount: float) -> void:
	amount *= Upgrades.team_mult(get_tree(), "snack_science", 1.25)
	mass = minf(mass + amount, max_mass)
	_feed_glow = minf(_feed_glow + 0.5, 2.0)
	fed.emit(amount)


func influence_radius() -> float:
	return horizon_radius * influence_factor


## Distance from the event horizon (negative = inside).
func flash(amount: float) -> void:
	_feed_glow = minf(_feed_glow + amount, 4.0)


func distance_to_horizon(world_pos: Vector3) -> float:
	return world_pos.distance_to(global_position) - horizon_radius


## Paczynski-Wiita pseudo-Newtonian pull (ISCO at 3 rs, like the real thing).
func gravity_at(world_pos: Vector3) -> Vector3:
	if not active:
		return Vector3.ZERO
	var d := global_position - world_pos
	var r := d.length()
	if r < 0.001:
		return Vector3.ZERO
	var x := maxf(r - horizon_radius, horizon_radius * 0.1)
	return d / r * minf(pull_per_mass * mass / (x * x), max_pull)


## Static-observer time dilation sqrt(1 - rs/r): 1 far away, 0 at the horizon.
func time_dilation(world_pos: Vector3) -> float:
	if not active:
		return 1.0
	var r := world_pos.distance_to(global_position)
	return sqrt(clampf(1.0 - horizon_radius / maxf(r, 0.0001), 0.0, 1.0))


func _material() -> ShaderMaterial:
	return _lens.material_override as ShaderMaterial


func _apply_size() -> void:
	horizon_radius = RADIUS_PER_MASS * mass
	var r := influence_radius()
	var sphere := _lens.mesh as SphereMesh
	sphere.radius = r
	sphere.height = r * 2.0
	var mat := _material()
	mat.set_shader_parameter("horizon_radius", horizon_radius)
	mat.set_shader_parameter("influence_radius", r)
	_light.omni_range = horizon_radius * 40.0
	_light.light_energy = _base_light_energy()


func _base_light_energy() -> float:
	return 6.0


func _apply_quality(_q: int) -> void:
	_material().set_shader_parameter("max_steps", Settings.lensing_steps())
