class_name SegmentToken
extends RefCounted
## Reward r3 (critic reward_ig2: the over-cap icons read as a muddy orange cluster): one held segment over the raid-asset
## cap as a small die-cut amber token on the notebook page: a white die-cut border with a soft shadow, the amber fill
## keylined, and the segment wedge (a ring arc) marked on it. Pure drawing on the caller's CanvasItem. Look: NotebookLook.

## The wedge: its arc's start and sweep (radians), its radius and stroke as shares of the token's height.
const WEDGE_FROM := -2.4
const WEDGE_SWEEP := 1.7
const WEDGE_R := 0.3
const WEDGE_W := 0.14
const SHADOW := Vector2(1.0, 1.5)
const SHADOW_A := 0.22


## Paints token `i` (its index on the row) in `r` on `ci`.
static func paint(ci: CanvasItem, r: Rect2, i: int) -> void:
	var L: NotebookLook = NotebookLook.shared()
	var b: float = L.token_border_px
	var outer: Rect2 = r
	var inner: Rect2 = r.grow(-b)
	var shadow: Color = L.chip_shadow
	shadow.a = SHADOW_A
	ci.draw_colored_polygon(DefaceDraw.rect_poly(Rect2(outer.position + SHADOW, outer.size), L.token_corner_r + b), shadow)
	ci.draw_colored_polygon(DefaceDraw.rect_poly(outer, L.token_corner_r + b), L.peek_stock.lightened(0.6))
	var fill := DefaceDraw.rect_poly(inner, L.token_corner_r)
	ci.draw_colored_polygon(fill, L.token_fill)
	var ring := PackedVector2Array(fill)
	ring.append(fill[0])
	ci.draw_polyline(ring, L.token_keyline, 1.2, true)
	var c: Vector2 = inner.get_center()
	var rad: float = inner.size.y * WEDGE_R * 1.4
	var from: float = WEDGE_FROM + float(i % 3) * 0.35
	ci.draw_arc(c, rad, from, from + WEDGE_SWEEP, 12, L.token_mark, maxf(1.5, inner.size.y * WEDGE_W), true)
