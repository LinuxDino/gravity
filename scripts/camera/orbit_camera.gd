class_name OrbitCamera
extends Node3D
## Simple orbit camera around a target. Right stick / arrows / mouse drag to
## orbit, triggers / Q-E / wheel to zoom. Slowly auto-orbits when idle.

@export var target: Node3D
@export var distance: float = 75.0
@export var min_distance: float = 10.0
@export var max_distance: float = 220.0
@export var yaw: float = 0.6
@export var pitch: float = -0.22
@export var look_speed: float = 1.8
@export var zoom_speed: float = 1.2
@export var mouse_sensitivity: float = 0.005
@export var auto_orbit: bool = true
@export var auto_orbit_speed: float = 0.04
@export var idle_resume_time: float = 6.0
@export var smoothing: float = 8.0

var _yaw: float
var _pitch: float
var _distance: float
var _idle: float = 0.0

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	_yaw = yaw
	_pitch = pitch
	_distance = distance
	_apply()


## Jump straight to a view (used by screenshots/tests).
func set_view(new_yaw: float, new_pitch: float, new_distance: float) -> void:
	yaw = new_yaw
	pitch = clampf(new_pitch, -1.5, 1.5)
	distance = clampf(new_distance, min_distance, max_distance)
	_yaw = yaw
	_pitch = pitch
	_distance = distance
	_apply()


func _process(delta: float) -> void:
	var look := Input.get_vector("look_left", "look_right", "look_down", "look_up")
	var zoom := Input.get_action_strength("zoom_out") - Input.get_action_strength("zoom_in")
	if look != Vector2.ZERO or zoom != 0.0:
		_idle = 0.0
	else:
		_idle += delta
	yaw -= look.x * look_speed * delta
	pitch = clampf(pitch + look.y * look_speed * delta, -1.5, 1.5)
	distance = clampf(distance * exp(zoom * zoom_speed * delta), min_distance, max_distance)
	if auto_orbit and _idle > idle_resume_time:
		yaw += auto_orbit_speed * delta
	var k := 1.0 - exp(-smoothing * delta)
	_yaw = lerpf(_yaw, yaw, k)
	_pitch = lerpf(_pitch, pitch, k)
	_distance = lerpf(_distance, distance, k)
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
			yaw -= mm.relative.x * mouse_sensitivity
			pitch = clampf(pitch - mm.relative.y * mouse_sensitivity, -1.5, 1.5)
			_idle = 0.0
	elif event is InputEventMouseButton and event.is_pressed():
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = clampf(distance * 0.9, min_distance, max_distance)
			_idle = 0.0
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = clampf(distance * 1.1, min_distance, max_distance)
			_idle = 0.0
	elif event.is_action_pressed("toggle_auto_orbit"):
		auto_orbit = not auto_orbit
		_idle = idle_resume_time


func _apply() -> void:
	if not is_inside_tree():
		return
	var center := target.global_position if target and target.is_inside_tree() else Vector3.ZERO
	var b := Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	global_position = center
	if camera:
		camera.global_position = center + b * Vector3(0.0, 0.0, _distance)
		camera.look_at(center, Vector3.UP)
