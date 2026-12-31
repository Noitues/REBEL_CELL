class_name ShopC2Strip
extends Control
## r5 shop C2: the selected sticker's action strip as a paper strip laid on the counter: its soft shadow, the paper with
## its edge, and a strip of tape at each end. Fills its own rect (under the strip's sticker and buttons). View only.
## Look: ShopC2Look.

var look: ShopC2Look = ShopC2Look.shared()


func _init() -> void:
	name = "ShopC2Strip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var L := look
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(r.position + L.strip_shadow_offset, r.size), L.strip_shadow)
	draw_rect(r, L.strip_paper)
	draw_rect(r, L.strip_edge, false, 1.0)
	for side in [-1.0, 1.0]:
		var at := Vector2(size.x * 0.5 + side * (size.x * 0.5 - L.strip_tape.x * 0.3), L.strip_tape.y * 0.1)
		draw_set_transform(at, deg_to_rad(L.strip_tape_tilt * side), Vector2.ONE)
		draw_rect(Rect2(-L.strip_tape * 0.5, L.strip_tape), L.strip_tape_ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
