class_name ShopC2Counter
extends Control
## r5 shop C2: the stall's counter (on SeamCounter, under everything on it): a dark face lit from the top, faint brushed
## lines across it, and the steel lip along its top edge with its rivets. Fills its own rect. View only. Look: ShopC2Look.

## A pool of light: its height per width as it lies on the counter, and its picture's size (px).
const POOL_FLAT := 0.5
const POOL_PX := 128.0

static var _light: GradientTexture2D = null

var look: ShopC2Look = ShopC2Look.shared()


func _init() -> void:
	name = "ShopC2Counter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func _pool() -> GradientTexture2D:
	if _light == null:
		_light = GradientTexture2D.new()
		_light.width = int(POOL_PX)
		_light.height = int(POOL_PX)
		_light.fill = GradientTexture2D.FILL_RADIAL
		_light.fill_from = Vector2(0.5, 0.5)
		_light.fill_to = Vector2(1.0, 0.5)
		_light.gradient = Gradient.new()
		_light.gradient.colors = PackedColorArray([Palette.NO_TINT, Color(Palette.NO_TINT, 0.35), Color(Palette.NO_TINT, 0.0)])
		_light.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	return _light


func _draw() -> void:
	var L := look
	var w: float = size.x + L.counter_past.x
	var h: float = size.y + L.counter_past.y
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([L.counter_top, L.counter_top, L.counter_foot, L.counter_foot]))
	for i in L.pools.size():
		var p := L.pools[i]
		var r := p.z * size.x
		var box := Rect2(p.x * size.x - r, p.y * size.y - r * POOL_FLAT, r * 2.0, r * 2.0 * POOL_FLAT)
		var seen := box.intersection(Rect2(0, 0, w, h))
		draw_texture_rect_region(_pool(), seen, Rect2((seen.position - box.position) / box.size * POOL_PX, seen.size / box.size * POOL_PX), L.pool_inks[i])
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
