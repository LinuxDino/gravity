class_name AsteroidField
extends Node3D
## Spawns asteroids that spiral into the black hole.

const ASTEROID_SCENE: PackedScene = preload("res://scenes/asteroid.tscn")

@export var black_hole_path: NodePath
@export var count: int = 28
@export var rng_seed: int = 1234

var asteroids: Array[Asteroid] = []


func _ready() -> void:
	var hole := get_node(black_hole_path) as BlackHole
	for i in count:
		var a := ASTEROID_SCENE.instantiate() as Asteroid
		a.setup(hole, rng_seed + i * 7919, true)
		a.name = "Asteroid%d" % i
		add_child(a)
		asteroids.append(a)
