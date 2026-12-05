extends Node3D
## M1 visual test scene: black hole, starfield, asteroids, orbit camera.

@onready var _hud: Label = $HUD/Help


func _ready() -> void:
	Settings.quality_changed.connect(func(_q: int) -> void: _update_hud())
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
	elif event.is_action_pressed("cycle_quality"):
		Settings.cycle_quality()
	elif event.is_action_pressed("take_screenshot"):
		var path := "user://screenshot_%d.png" % Time.get_unix_time_from_system()
		get_viewport().get_texture().get_image().save_png(path)
		print("Saved ", ProjectSettings.globalize_path(path))


func _update_hud() -> void:
	_hud.text = "Right stick / drag: orbit   Triggers / wheel: zoom   X / O: auto-orbit   Back / F1: quality (%s)   Start / Esc: menu" \
		% Settings.QUALITY_NAMES[Settings.quality]
