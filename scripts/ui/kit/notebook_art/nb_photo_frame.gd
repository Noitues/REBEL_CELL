class_name NbPhotoFrame
extends Control
## NB1.3: an instant-photo frame: white card, thick bottom margin, a drop shadow and a tilt-friendly
## square window. The window is left empty (or filled with `window_color`): the caller draws the
## portrait into `window_rect()` (global-safe: it is in this control's local px) or parents a
## TextureRect there. Optional dark tape across the top (`taped`). Slot API: `NbPhotoFrame.new(size)`.
## View only.

const CARD := NbPalette.H_F4F2EC
const WINDOW_DEFAULT := NbPalette.H_17151E
const SIDE_K := 0.07
const TOP_K := 0.07
const BOTTOM_K := 0.2

## The margins (share of the size); the baker sets them to NotebookPieces.photo's layout.
var side_k: float = SIDE_K
var top_k: float = TOP_K
var bottom_k: float = BOTTOM_K
## Flat = no drop shadow, no tape (the baked texture slot: the build draws its own shadow and tape).
var flat: bool = false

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
	var sx: float = size.x * side_k
	return Rect2(sx, size.y * top_k, size.x - sx * 2.0, size.y * (1.0 - top_k - bottom_k))


func _draw() -> void:
	if not flat:
		draw_rect(Rect2(Vector2(4.0, 6.0), size), NbPalette.N_0_0_0_0p35)
	draw_rect(Rect2(Vector2.ZERO, size), CARD)
	# the card's soft age: a darker border line and a light fall-off at the bottom
	draw_rect(Rect2(Vector2.ZERO, size), NbPalette.N_0p5_0p45_0p35_0p35, false, 1.0)
	draw_rect(Rect2(0.0, size.y * 0.9, size.x, size.y * 0.1), NbPalette.N_0p6_0p55_0p45_0p1)
	var w := window_rect()
	draw_rect(w, window_color)
	# the print's inner shadow and a faint sheen
	draw_rect(w, NbPalette.N_0_0_0_0p5, false, 2.0)
	draw_line(w.position + Vector2(4.0, 4.0), w.position + Vector2(w.size.x * 0.5, 4.0), NbPalette.N_1_1_1_0p12, 2.0)
	if taped and not flat:
		draw_set_transform(Vector2(size.x * 0.3, -14.0), 0.0, Vector2.ONE)
		draw_colored_polygon(NbTape.outline_for(Vector2(size.x * 0.4, 28.0), 7), NbTape.DARK_COLOR)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
