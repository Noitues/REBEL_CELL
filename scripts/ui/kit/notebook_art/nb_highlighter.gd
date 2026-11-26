class_name NbHighlighter
extends Control
## NB1.3: a highlighter swipe behind a heading or a line: a wide translucent marker band with a
## slanted, slightly ragged start and end, a darker overlap where the pen went twice, and streaks.
## Put it under the text. Slot API: `NbHighlighter.new(size, colour, seed)`. View only.

const YELLOW := NbPalette.N_0p93_1p0_0p1_0p62
const PINK := NbPalette.N_1p0_0p35_0p7_0p5
const CYAN := NbPalette.N_0p2_0p9_1p0_0p5

var swipe_color: Color = YELLOW:
	set(v):
		swipe_color = v
		queue_redraw()
var swipe_seed: int = 1:
	set(v):
		swipe_seed = v
		queue_redraw()


func _init(p_size: Vector2 = Vector2(240.0, 44.0), p_color: Color = YELLOW, p_seed: int = 1) -> void:
	name = "NbHighlighter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = p_size
	custom_minimum_size = p_size
	swipe_color = p_color
	swipe_seed = p_seed


## The band outline (slanted ends, wobbling top and bottom edge). Pure per (seed, size).
func band() -> PackedVector2Array:
	var pts := PackedVector2Array()
	var slant: float = size.y * 0.3
	var n: int = 6
	for i in n + 1:
		var t: float = float(i) / float(n)
		pts.append(Vector2(slant + (size.x - slant) * t, NbHash.range_f(swipe_seed, i, 0.0, size.y * 0.08)))
	for i in range(n, -1, -1):
		var t2: float = float(i) / float(n)
		pts.append(Vector2((size.x - slant) * t2, size.y - NbHash.range_f(swipe_seed, 20 + i, 0.0, size.y * 0.08)))
	return pts


func _draw() -> void:
	draw_colored_polygon(band(), swipe_color)
	# the second pass: a thinner darker band where the pen overlapped at the start
	draw_rect(Rect2(size.x * 0.02, size.y * 0.2, size.x * 0.16, size.y * 0.6), Color(swipe_color.r, swipe_color.g, swipe_color.b, 0.16))
	for i in 3:
		var y: float = size.y * (0.25 + 0.25 * float(i))
		draw_line(Vector2(size.x * 0.06, y), Vector2(size.x * 0.94, y), NbPalette.N_1_1_1_0p12, 1.0)
