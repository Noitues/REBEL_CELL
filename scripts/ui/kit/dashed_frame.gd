class_name DashedFrame
extends Control
## A place on a page of the notebook where a photo may hang one day: a dashed outline in grey pen.

const DASH := 5.0
const LINE := 1.6
const STRENGTH := 0.7


func _init(p_size: Vector2) -> void:
	size = p_size
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var ink := Color(NotebookLook.shared().grey_pen, STRENGTH)
	var at: Array[Vector2] = [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	for i in at.size():
		draw_dashed_line(at[i], at[(i + 1) % at.size()], ink, LINE, DASH, true, true)
