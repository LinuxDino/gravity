class_name Crosshair
extends Control
## Minimal context crosshair (design brief §5): a small dot at rest, four
## ticks on drillable ground, a circle on interactables, a cyan ring while
## carrying. Red-ish on the protected foundation.

var state: int = 0:
	set(value):
		if value != state:
			state = value
			_kick = 1.0
			queue_redraw()
var _kick: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(64, 64)
	(func() -> void:
		set_anchors_preset(Control.PRESET_CENTER)
		offset_left = -32
		offset_top = -32
		offset_right = 32
		offset_bottom = 32).call_deferred()


func _process(delta: float) -> void:
	if _kick > 0.0:
		_kick = maxf(_kick - delta * 8.0, 0.0)
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var outline := Color(0, 0, 0, 0.55)
	var col := Color(UIKit.TEXT_1, 0.85)
	match state:
		MultiTool.Aim.TILE:
			var gap := 10.0 + _kick * 4.0
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c + d * gap, c + d * (gap + 6.0), outline, 4.0, true)
				draw_line(c + d * gap, c + d * (gap + 6.0), col, 2.0, true)
		MultiTool.Aim.ROCK:
			draw_arc(c, 13.0, 0.0, TAU, 40, outline, 4.0, true)
			draw_arc(c, 13.0, 0.0, TAU, 40, col, 2.0, true)
		MultiTool.Aim.HOLDING:
			draw_arc(c, 16.0, 0.0, TAU, 48, outline, 5.0, true)
			draw_arc(c, 16.0, 0.0, TAU, 48, UIKit.CYAN, 3.0, true)
		MultiTool.Aim.FOUNDATION:
			col = Color(UIKit.BAD, 0.8)
	draw_circle(c, 3.2, outline)
	draw_circle(c, 2.2, col)
