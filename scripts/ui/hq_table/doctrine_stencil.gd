class_name DoctrineStencil
extends RefCounted
## Stencils for the doctrine wheel in the manner of DV8: one black shape, no outline, paint showing through the cuts. The five the kit has none
## for and LEAK's drop are here; the other six are the kit's (HqStickerKit.motif).


## Paints the stencil of doctrine `key` into the square `r`.
static func paint(ci: CanvasItem, key: String, r: Rect2, ink: Color) -> void:
	var own := shapes(key)
	if own.is_empty():
		HqStickerKit.motif(ci, key, r, Color(ink, 1.0), Color(ink, 1.0), ink.a)
	for s in own:
		ci.draw_colored_polygon(Transform2D(0.0, r.size, 0.0, r.position) * s, ink)


## The polygons of a stencil in a square of side 1; none for one the kit has. A cut never leaves a loose piece.
static func shapes(key: String) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	match key:
		"early_warning":  # a beacon that is on: dome, collar, foot and three rays
			out.append(_dome(0.5, 0.62, 0.24, 0.3))
			out.append(_box(0.2, 0.67, 0.6, 0.09))
			out.append(_box(0.12, 0.81, 0.76, 0.13))
			for d: float in [-58.0, 0.0, 58.0]:
				var v := Vector2.UP.rotated(deg_to_rad(d))
				var n := v.orthogonal() * 0.045
				var a := Vector2(0.5, 0.52) + v * 0.3
				var b := Vector2(0.5, 0.52) + v * 0.48
				out.append(PackedVector2Array([a - n, b - n * 1.3, b + n * 1.3, a + n]))
		"supply_lines":  # a crate under a parachute
			out.append_array(_cut(_dome(0.5, 0.36, 0.42, 0.32), _box(0.355, 0.0, 0.035, 0.4)))
			out = _cut_all(out, _box(0.61, 0.0, 0.035, 0.4))
			for x: float in [0.1, 0.9]:
				var to := 0.34 if x < 0.5 else 0.66
				out.append(PackedVector2Array([Vector2(x - 0.025, 0.4), Vector2(x + 0.025, 0.4), Vector2(to + 0.025, 0.62), Vector2(to - 0.025, 0.62)]))
			out.append(_box(0.28, 0.62, 0.44, 0.1))
			out.append(_box(0.28, 0.755, 0.2, 0.2))
			out.append(_box(0.52, 0.755, 0.2, 0.2))
		"black_budget":  # a closed case: handle, lid and body, the lock cut out
			out.append(_box(0.34, 0.14, 0.32, 0.08))
			out.append(_box(0.34, 0.14, 0.08, 0.16))
			out.append(_box(0.58, 0.14, 0.08, 0.16))
			out.append_array(_cut(_box(0.06, 0.28, 0.88, 0.26), _box(0.42, 0.44, 0.16, 0.2)))
			out.append_array(_cut(_box(0.06, 0.585, 0.88, 0.285), _box(0.42, 0.44, 0.16, 0.24)))
			out.append(_box(0.46, 0.47, 0.08, 0.17))
		"deep_bench":  # a long bench from the front, with room for one more
			out.append(_box(0.04, 0.24, 0.92, 0.12))
			out.append(_box(0.04, 0.4, 0.92, 0.12))
			out.append(PackedVector2Array([Vector2(0.08, 0.57), Vector2(0.92, 0.57), Vector2(1.0, 0.71), Vector2(0.0, 0.71)]))
			for x: float in [0.1, 0.45, 0.8]:
				out.append(_box(x, 0.7, 0.1, 0.2))
		"safehouse":  # a house, a keyhole for its door
			var house := PackedVector2Array([Vector2(0.5, 0.08), Vector2(0.97, 0.48), Vector2(0.84, 0.48), Vector2(0.84, 0.92), Vector2(0.16, 0.92), Vector2(0.16, 0.48), Vector2(0.03, 0.48)])
			var hole := PackedVector2Array()
			for i in 21:
				var a := deg_to_rad(115.0 + 310.0 * i / 20.0)
				hole.append(Vector2(0.5, 0.52) + Vector2(cos(a), sin(a)) * 0.115)
			hole.append(Vector2(0.59, 0.8))
			hole.append(Vector2(0.41, 0.8))
			out.append_array(_cut(house, hole))
		"leak":  # the drop alone (DV8)
			var drop := PackedVector2Array()
			for q in 28:
				var a := TAU * q / 28.0
				drop.append(Vector2(0.5, 0.5) + Vector2(sin(a) * pow(sin(a * 0.5), 1.4) * 0.5, -cos(a) * 0.46))
			out.append(drop)
	return out


static func _box(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])


static func _dome(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 21:
		var a := PI + PI * i / 20.0
		p.append(Vector2(x + cos(a) * w, y + sin(a) * h))
	return p


## `from` without `hole`, in two halves so that no piece carries a hole.
static func _cut(from: PackedVector2Array, hole: PackedVector2Array) -> Array[PackedVector2Array]:
	var mid := 0.0
	for p in hole:
		mid += p.x / hole.size()
	var out: Array[PackedVector2Array] = []
	for side in [_box(-1.0, -1.0, 1.0 + mid, 3.0), _box(mid, -1.0, 2.0, 3.0)]:
		for half in Geometry2D.intersect_polygons(from, side):
			out.append_array(Geometry2D.clip_polygons(half, hole))
	return out


static func _cut_all(from: Array[PackedVector2Array], hole: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for p in from:
		out.append_array(_cut(p, hole))
	return out
