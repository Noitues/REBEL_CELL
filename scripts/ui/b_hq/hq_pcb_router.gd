class_name HqPcbRouter
extends RefCounted
## HQ2 (designer 2026-11-29): the circuitry from the side panels runs DOWN to the grouping point under the wheel (the bus: a row of
## lanes just below the rim), then UP into the wheel. Each trace is straight runs with plain right-angle turns: from a panel's lead
## it runs along to a drop column in the gap beside the wheel, down (or up) the column to its lane on the bus, along the lane to its
## foot under the wheel and up into the rim. Columns nest (the outermost column takes the deepest lane and the foot nearest the
## centre) so no two traces cross. Pure geometry: deterministic (no RNG, no hash), no node, no scene.

## The first lane's gap under the rim (px), the lanes' step (px), the gap kept to a rect (px), the gap kept to the wheel and the
## columns' step (px).
const LANE_GAP := 10.0
const LANE_STEP := 9.0
const CLEAR := 3.0
const COL_GAP := 14.0
const COL_STEP := 9.0
## The feet's range under the wheel (shares of the radius from its centre line) and their widest step (share).
const FOOT_MIN := 0.1
const FOOT_MAX := 0.8
const FOOT_STEP := 0.09
## An entry whose normal points this far up (dot with up) rises straight into the wheel from the bus (no column, no lane).
const RISE_DOT := 0.5


## The bus's first lane y: the grouping point's height under the wheel.
static func bus_y(core: Vector2, r: float) -> float:
	return core.y + r + LANE_GAP


## The point on the rim's lower arc above x.
static func rim_at(core: Vector2, r: float, x: float) -> Vector2:
	var dx: float = clampf(x - core.x, -r * FOOT_MAX, r * FOOT_MAX)
	return Vector2(core.x + dx, core.y + sqrt(r * r - dx * dx))


## The routes of `entries` (each a Dictionary {at: Vector2, normal: Vector2, lead: float}: where the trace enters its panel, the
## panel edge's outward normal and the lead's length), as corner lists from the rim to `at`, in the entries' order. `obstacles` are the
## panels' rects, which no column crosses above the bus.
static func routes(core: Vector2, r: float, entries: Array, obstacles: Array[Rect2]) -> Array:
	var out: Array = []
	out.resize(entries.size())
	var groups: Array = [[], []]
	for i in entries.size():
		var e: Dictionary = entries[i]
		var nrm: Vector2 = e["normal"]
		var at: Vector2 = e["at"]
		if nrm.dot(Vector2.UP) >= RISE_DOT:
			out[i] = _rise(core, r, at, at + nrm * float(e["lead"]))
		else:
			(groups[0 if at.x < core.x else 1] as Array).append(i)
	for g in 2:
		var idx: Array = groups[g]
		if idx.is_empty():
			continue
		var sgn: float = -1.0 if g == 0 else 1.0
		# a trace that rises from a plug under the wheel on this side stands in the way of lanes above that plug: the lanes run below it
		var y0: float = bus_y(core, r)
		for i in entries.size():
			var e2: Dictionary = entries[i]
			if (e2["normal"] as Vector2).dot(Vector2.UP) >= RISE_DOT and ((e2["at"] as Vector2).x - core.x) * sgn >= 0.0:
				y0 = maxf(y0, (e2["at"] as Vector2).y + LANE_GAP)
		var cols: Array[float] = _columns(core, r, entries, idx, sgn, obstacles, y0)
		# outermost column first: deepest lane, nearest foot
		var order: Array = range(idx.size())
		order.sort_custom(func(a: int, b: int) -> bool:
			var ca: float = cols[a] * sgn
			var cb: float = cols[b] * sgn
			return ca > cb or (ca == cb and int(idx[a]) < int(idx[b])))
		var n: int = idx.size()
		var step: float = minf(FOOT_STEP, (FOOT_MAX - FOOT_MIN) / maxf(1.0, float(n - 1)))
		for rank in n:
			var k: int = int(order[rank])
			var e: Dictionary = entries[int(idx[k])]
			var at: Vector2 = e["at"]
			var lead: Vector2 = at + (e["normal"] as Vector2) * float(e["lead"])
			var lane_y: float = y0 + float(n - 1 - rank) * LANE_STEP
			var foot_x: float = core.x + sgn * r * (FOOT_MIN + float(rank) * step)
			var cx: float = cols[k]
			var pts := PackedVector2Array([rim_at(core, r, foot_x), Vector2(foot_x, lane_y), Vector2(cx, lane_y), Vector2(cx, lead.y), lead, at])
			out[int(idx[k])] = simplify(pts)
	return out


## The corner list of a trace that rises straight from `at` into the wheel (a jog at the lead's height when the rim is not above it).
static func _rise(core: Vector2, r: float, at: Vector2, lead: Vector2) -> PackedVector2Array:
	var rim: Vector2 = rim_at(core, r, at.x)
	if absf(rim.x - at.x) < 0.5:
		return simplify(PackedVector2Array([rim, at]))
	return simplify(PackedVector2Array([rim, Vector2(rim.x, lead.y), Vector2(at.x, lead.y), at]))


## The drop column of every entry of `idx` on side `sgn` (HQ3, designer 2026-11-29: right beside its own panel, not out in the open
## space): the lead's own x, or the first x from there toward the wheel (a COL_STEP at a time) whose run along the lead's height and
## whose climb to the bus are clear of the rects and of the other columns. The lowest lead takes the column nearest its panel, so
## the columns nest and no climb crosses a lower lead.
static func _columns(core: Vector2, r: float, entries: Array, idx: Array, sgn: float, obstacles: Array[Rect2], y0: float) -> Array[float]:
	var out: Array[float] = []
	out.resize(idx.size())
	var leads: Array[Vector2] = []
	for i in idx:
		var e: Dictionary = entries[int(i)]
		leads.append((e["at"] as Vector2) + (e["normal"] as Vector2) * float(e["lead"]))
	var order: Array = range(idx.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		return leads[a].y > leads[b].y or (leads[a].y == leads[b].y and int(idx[a]) < int(idx[b])))
	var taken: Array[float] = []
	var x_near: float = core.x + sgn * (r + COL_GAP)
	for k in order:
		var lead: Vector2 = leads[int(k)]
		var best: float = lead.x
		var steps: int = int(absf(lead.x - x_near) / COL_STEP)
		for s in steps + 1:
			var x: float = lead.x - sgn * float(s) * COL_STEP
			var free: bool = true
			for t in taken:
				if absf(t - x) < COL_STEP * 0.99:
					free = false
					break
			if free and _clear(Vector2(x, lead.y), lead, obstacles) and _clear(Vector2(x, lead.y), Vector2(x, minf(y0, bus_y(core, r))), obstacles):
				best = x
				break
		taken.append(best)
		out[int(k)] = best
	return out


## True when the axis-aligned run a-b keeps CLEAR off every rect.
static func _clear(a: Vector2, b: Vector2, obstacles: Array[Rect2]) -> bool:
	var box := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (a - b).abs()).grow(0.5)
	for rc in obstacles:
		if rc.grow(CLEAR).intersects(box):
			return false
	return true


## Drops the collinear and the repeated points.
static func simplify(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		if not out.is_empty() and out[out.size() - 1].distance_to(p) < 0.5:
			continue
		while out.size() >= 2:
			var a: Vector2 = out[out.size() - 2]
			var b: Vector2 = out[out.size() - 1]
			if (b - a).normalized().dot((p - b).normalized()) > 0.9999:
				out.remove_at(out.size() - 1)
			else:
				break
		out.append(p)
	return out


## The vias along a route: a hollow pad on the bus corner where a trace turns up into the wheel.
static func vias(pts: PackedVector2Array, core: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() >= 3 and pts[1].y >= bus_y(core, r) - 0.5:
		out.append(pts[1])
	return out
