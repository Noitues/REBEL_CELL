class_name HqStrip
extends Control
## A label-maker strip on the desk of HQ: white letters pressed into black tape. `say` slaps a new one on when the words change.

const LOOK: HqTableLook = preload("res://content/config/hq_table_look.tres")
const PAD := 12.0
const EDGE := 3.0

var words := ""


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


## Shows `now`; true when that is something new.
func say(now: String) -> bool:
	if now == words:
		return false
	words = now
	size = Vector2(ceilf(Palette.display().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.strip_px).x) + PAD * 2.0, LOOK.strip_high)
	pivot_offset = size * 0.5
	queue_redraw()
	return true


func _draw() -> void:
	draw_rect(Rect2(Vector2(2, 4), size), Color(Palette.SHADOW, 0.5))
	draw_rect(Rect2(Vector2.ZERO, size), LOOK.strip_tape)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-EDGE), LOOK.strip_edge, false, 1.5)
	var font := Palette.display()
	var base := (size.y + font.get_ascent(LOOK.strip_px) - font.get_descent(LOOK.strip_px)) * 0.5
	draw_string(font, Vector2(PAD, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.strip_px, LOOK.strip_ink)
