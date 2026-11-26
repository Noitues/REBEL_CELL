class_name NbPhotoFrame
extends Control
## NB1.3: an instant-photo frame: white card, thick bottom margin, a drop shadow and a tilt-friendly
## square window. The window is left empty (or filled with `window_color`): the caller draws the
## portrait into `window_rect()` (global-safe: it is in this control's local px) or parents a
## TextureRect there. Optional dark tape across the top (`taped`). Slot API: `NbPhotoFrame.new(size)`.
## View only.

const CARD := Color("#F4F2EC")
const WINDOW_DEFAULT := Color("#17151E")
const SIDE_K := 0.07
const TOP_K := 0.07
const BOTTOM_K := 0.2

var window_color: Color = WINDOW_DEFAULT:
	set(v):
		window_color = v
		queue_redraw()
var taped: bool = false:
	set(v):
		taped = v
		queue_redraw()


func _init(p_size: Vector2 = Vector2(260.0, 310.0)) -> void:
	name = "NbPhotoFrame"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = p_size
	custom_minimum_size = p_size


## The picture window (local px).
func window_rect() -> Rect2:
	var sx: float = size.x * SIDE_K
	return Rect2(sx, size.y * TOP_K, size.x - sx * 2.0, size.y * (1.0 - TOP_K - BOTTOM_K))


func _draw() -> void:
	draw_rect(Rect2(Vector2(4.0, 6.0), size), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(Vector2.ZERO, size), CARD)
	# the card's soft age: a darker border line and a light fall-off at the bottom
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.5, 0.45, 0.35, 0.35), false, 1.0)
	draw_rect(Rect2(0.0, size.y * 0.9, size.x, size.y * 0.1), Color(0.6, 0.55, 0.45, 0.1))
	var w := window_rect()
	draw_rect(w, window_color)
	# the print's inner shadow and a faint sheen
	draw_rect(w, Color(0, 0, 0, 0.5), false, 2.0)
	draw_line(w.position + Vector2(4.0, 4.0), w.position + Vector2(w.size.x * 0.5, 4.0), Color(1, 1, 1, 0.12), 2.0)
	if taped:
		draw_set_transform(Vector2(size.x * 0.3, -14.0), 0.0, Vector2.ONE)
		draw_colored_polygon(NbTape.outline_for(Vector2(size.x * 0.4, 28.0), 7), NbTape.DARK_COLOR)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
