class_name ShopC2Counter
extends Control
## r5 shop C2: the stall's counter (on SeamCounter, under everything on it): a dark face lit from the top, faint brushed
## lines across it, and the steel lip along its top edge with its rivets. Fills its own rect. View only. Look: ShopC2Look.

var look: ShopC2Look = ShopC2Look.shared()


func _init() -> void:
	name = "ShopC2Counter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var L := look
	var w: float = size.x
	var h: float = size.y
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([L.counter_top, L.counter_top, L.counter_foot, L.counter_foot]))
	for i in L.brush_lines:
		var y: float = L.lip_px + (h - L.lip_px) * (float(i) + 0.5) / float(maxi(1, L.brush_lines))
		draw_line(Vector2(0, y), Vector2(w, y), L.brush_ink, 1.0)
	draw_rect(Rect2(0, 0, w, L.lip_px), L.lip_ink)
	draw_line(Vector2(0, 0.5), Vector2(w, 0.5), L.lip_light, 1.0)
	draw_line(Vector2(0, L.lip_px - 0.5), Vector2(w, L.lip_px - 0.5), L.counter_foot, 1.0)
	var x: float = L.rivet_pitch * 0.5
	while x < w:
		var c := Vector2(x, L.lip_px * 0.5)
		draw_circle(c, L.rivet_px, L.rivet_ink)
		draw_circle(c - Vector2.ONE * L.rivet_px * 0.3, L.rivet_px * 0.4, L.rivet_light)
		x += L.rivet_pitch
