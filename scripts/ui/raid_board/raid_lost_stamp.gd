class_name RaidLostStamp
extends Control
## Their stamp on a line of the raid's order: LOST, for a place that fell while the raid goes on.

const WORD := "LOST"
const WIDE := 46.0
const HIGH := 18.0
const TILT := -5.0
const LANDS_FROM := 2.2

## How much of its landing is done (0: it is not there).
var share: float = 0.0:
	set(v):
		share = v
		visible = v > 0.0
		scale = Vector2.ONE * lerpf(LANDS_FROM, 1.0, v * v)
		modulate.a = v


func _init() -> void:
	name = "Lost"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE, HIGH)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	rotation_degrees = TILT
	share = 0.0


func _draw() -> void:
	var font := Palette.display()
	var px := UiTheme.font_px(UiTheme.CAPTION)
	var w := font.get_string_size(WORD, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), Palette.HARM_INK, false, 2.0)
	draw_string(font, Vector2((size.x - w.x) * 0.5, size.y * 0.5 + font.get_ascent(px) * 0.38), WORD, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.HARM_INK)
