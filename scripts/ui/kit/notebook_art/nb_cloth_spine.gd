class_name NbClothSpine
extends Control
## NB1.3: the cloth spine of an open composition book: a dark vertical band between the two pages
## with woven thread, a centre crease and the stitched binding. Slot API: `NbClothSpine.new(size)`.
## View only.

const CLOTH := NbPalette.H_16151C
const THREAD := NbPalette.H_2D2B37
const STITCH := NbPalette.H_6A6676

var stitch_gap: float = 26.0


func _init(p_size: Vector2 = Vector2(46.0, 700.0)) -> void:
	name = "NbClothSpine"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = p_size
	custom_minimum_size = p_size


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), CLOTH)
	var y: float = 0.0
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), Color(THREAD, 0.55), 1.0)
		y += 3.0
	var x: float = 0.0
	while x < size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), Color(THREAD, 0.25), 1.0)
		x += 4.0
	# the crease, lit on its left shoulder
	draw_line(Vector2(size.x * 0.5, 0.0), Vector2(size.x * 0.5, size.y), NbPalette.N_0_0_0_0p7, 3.0)
	draw_line(Vector2(size.x * 0.5 - 3.0, 0.0), Vector2(size.x * 0.5 - 3.0, size.y), NbPalette.N_1_1_1_0p07, 1.0)
	# stitched binding down the middle
	var sy: float = stitch_gap * 0.5
	while sy < size.y:
		draw_line(Vector2(size.x * 0.5 + 5.0, sy), Vector2(size.x * 0.5 + 5.0, sy + stitch_gap * 0.45), STITCH, 1.5)
		sy += stitch_gap
	# the page edges' shadow
	draw_rect(Rect2(0.0, 0.0, 3.0, size.y), NbPalette.N_0_0_0_0p5)
	draw_rect(Rect2(size.x - 3.0, 0.0, 3.0, size.y), NbPalette.N_0_0_0_0p5)
