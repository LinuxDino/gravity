class_name Crosshair
extends Control
## Small procedural crosshair. Color/shape follows what you aim at.

var state: int = 0:
	set(value):
		if value != state:
			state = value
			queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(40, 40)
	position -= Vector2(20, 20)
	size = Vector2(40, 40)


func _draw() -> void:
	var c := Vector2(20, 20)
	var col := Color(1, 1, 1, 0.85)
	var gap := 6.0
	match state:
		MultiTool.Aim.TILE:
			col = Color(1.0, 0.65, 0.25)
			gap = 4.0
		MultiTool.Aim.ROCK:
			col = Color(0.35, 0.85, 1.0)
			draw_arc(c, 12.0, 0.0, TAU, 32, Color(col, 0.7), 2.0, true)
		MultiTool.Aim.HOLDING:
			col = Color(0.35, 0.85, 1.0)
			draw_arc(c, 15.0, 0.0, TAU, 32, Color(col, 0.9), 3.0, true)
		MultiTool.Aim.FOUNDATION:
			col = Color(1, 0.35, 0.3, 0.8)
	draw_circle(c, 2.2, Color(0, 0, 0, 0.6))
	draw_circle(c, 1.6, col)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(c + d * gap, c + d * (gap + 6.0), Color(0, 0, 0, 0.5), 4.0, true)
		draw_line(c + d * gap, c + d * (gap + 6.0), col, 2.0, true)
