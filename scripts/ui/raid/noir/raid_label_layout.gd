class_name RaidLabelLayout
extends RefCounted
## A-203 pass 5: the one label layout pass the noir views share (holoboard, city view, briefing): each label tries its
## candidate rects in order and takes the first that stays inside `safe` and clear of every rect already taken (the
## zone's own marks first, then the labels laid before it); a label with no clear candidate is dropped, never
## overprinted. Callers lay labels in priority order with a deterministic tie-break (id). Pure.

var safe: Rect2 = Rect2()
var taken: Array[Rect2] = []
## Pass 7: an area no label may enter (the zone ring on the holoboard: its interior belongs to the cells, the core and
## the posts); empty = none.
var keep_out: PackedVector2Array = PackedVector2Array()


## Sets the safe rect and the rects already taken (copied); returns nothing so callers hold the instance they made.
func setup(p_safe: Rect2, blocked: Array[Rect2]) -> void:
	safe = p_safe
	taken = blocked.duplicate()


## The first of `cands` (rects) that fits, taken (grown by `gap` for the next ones); Rect2() = none fits (dropped).
func place(cands: Array[Rect2], gap: float = 4.0) -> Rect2:
	for c in cands:
		if safe.has_area() and not safe.encloses(c):
			continue
		var hit: bool = false
		if keep_out.size() > 2:
			var poly := PackedVector2Array([c.position, Vector2(c.end.x, c.position.y), c.end, Vector2(c.position.x, c.end.y)])
			if not Geometry2D.intersect_polygons(poly, keep_out).is_empty():
				continue
		for t in taken:
			if t.intersects(c):
				hit = true
				break
		if not hit:
			taken.append(c.grow(gap))
			return c
	return Rect2()


## Candidate rects of size `sz` round anchor `at`: up-right, up-left, right, left, down-right, down-left, then the
## same `rings` more times stepping out by `step` px.
static func around(at: Vector2, sz: Vector2, off: Vector2, rings: int = 4, step: float = 22.0) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for k in rings + 1:
		var o: Vector2 = off + Vector2(step, step) * k
		out.append(Rect2(at + Vector2(o.x, -o.y - sz.y), sz))
		out.append(Rect2(at + Vector2(-o.x - sz.x, -o.y - sz.y), sz))
		out.append(Rect2(at + Vector2(o.x, -sz.y * 0.5), sz))
		out.append(Rect2(at + Vector2(-o.x - sz.x, -sz.y * 0.5), sz))
		out.append(Rect2(at + Vector2(o.x, o.y), sz))
		out.append(Rect2(at + Vector2(-o.x - sz.x, o.y), sz))
	return out
