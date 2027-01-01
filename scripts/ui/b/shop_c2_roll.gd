class_name ShopC2Roll
extends Control
## r5 shop C2: the deck's sticker roll's backing paper (under DeckRoll's stickers): the paper, curling a little at its
## top and foot, a perforation between its two rows, and the roll's core shading its left end. Fills its own rect.
## View only. Look: ShopC2Look.

## The roll's rows (a perforation runs between each two; PTE1: three in the SLAP STACK).
const ROWS := 3

var look: ShopC2Look = ShopC2Look.shared()


func _init() -> void:
	name = "ShopC2Roll"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var L := look
	var w: float = size.x
	var h: float = size.y
	draw_rect(Rect2(Vector2.ZERO, size), L.roll_paper)
	var clear := Color(L.roll_curl, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, L.roll_curl_px), Vector2(0, L.roll_curl_px)]),
		PackedColorArray([L.roll_curl, L.roll_curl, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, h - L.roll_curl_px), Vector2(w, h - L.roll_curl_px), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([clear, clear, L.roll_curl, L.roll_curl]))
	var core_clear := Color(L.core_shade, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(L.core_px, 0), Vector2(L.core_px, h), Vector2(0, h)]),
		PackedColorArray([L.core_shade, core_clear, core_clear, L.core_shade]))
	for r in range(1, ROWS):
		var y: float = h * float(r) / float(ROWS)
		var x: float = L.core_px
		while x < w:
			draw_line(Vector2(x, y), Vector2(minf(w, x + L.perf_dash), y), L.perf_ink, 1.0)
			x += L.perf_dash + L.perf_gap
