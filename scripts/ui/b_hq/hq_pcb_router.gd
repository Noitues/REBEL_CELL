class_name HqPcbRouter
extends RefCounted
## HQ1 (designer 2026-11-29: the circuitry from the side panels is routed like a PCB, not straight across): a deterministic
## trace router. A trace leaves a start point along a heading, runs in orthogonal and 45 degree legs (a bend turns by 45 degrees at
## a time, never a hard right angle), keeps clear of the given rects (the other panels) and of the wheel's disc, and ends at
## a goal. It is an A* over a coarse grid of (cell, heading) states; a cell's cost carries a hash of the cell and the panel's
## seed, so every panel's trace wanders its own way and the same panel always draws the same one (no RNG stream, no
## randomize()). Pure geometry: no node, no scene.

## The grid's cell (px), the clearance kept round a rect and the wheel's disc (px).
const CELL := 16.0
const CLEAR := 8.0
## A cell's cost wobble (share of its length, scaled by the hash), a 45 degree turn's cost (cells).
const JITTER := 0.45
const TURN_COST := 0.35
## The diagonal's length in cells.
const DIAG := 1.41421356
## A via sits on a corner after a run at least this long (px) when the corner's hash is under VIA_SHARE.
const VIA_RUN := 60.0
const VIA_SHARE := 0.55
## Headings, clockwise from east (grid y runs down).
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
	Vector2i(0, -1), Vector2i(1, -1)]


## A stable seed from a panel's name.
static func seed_of(id: String) -> int:
	var h: int = 7
	for b in id.to_utf8_buffer():
		h = (h * 31 + int(b)) % 1000003
	return h


## The route from `start` (leaving along `heading`) to `goal`: the corner list, or empty when no clear route exists.
## `rects` are kept clear by CLEAR, the disc at `disc_c` / `disc_r` likewise; `bounds` is the board.
static func route(start: Vector2, heading: Vector2, goal: Vector2, bounds: Rect2, rects: Array[Rect2], disc_c: Vector2,
		disc_r: float, seed: int) -> PackedVector2Array:
	var cols: int = int(bounds.size.x / CELL) + 1
	var rows: int = int(bounds.size.y / CELL) + 1
	if cols < 2 or rows < 2:
		return PackedVector2Array()
	var org: Vector2 = start
	var s_cell := Vector2i(0, 0)
	# the grid is anchored on the start so the trace's first point is a cell centre: shift it so the board's origin is a multiple
	var ox: float = fposmod(org.x - bounds.position.x, CELL)
	var oy: float = fposmod(org.y - bounds.position.y, CELL)
	var base: Vector2 = bounds.position + Vector2(ox, oy)
	s_cell = Vector2i(roundi((org.x - base.x) / CELL), roundi((org.y - base.y) / CELL))
	var g_cell := Vector2i(clampi(roundi((goal.x - base.x) / CELL), 0, cols - 1), clampi(roundi((goal.y - base.y) / CELL), 0, rows - 1))
	var blocked := PackedByteArray()
	blocked.resize(cols * rows)
	for cy in rows:
		for cx in cols:
			var p: Vector2 = base + Vector2(float(cx), float(cy)) * CELL
			var b: int = 0
			if p.distance_to(disc_c) < disc_r + CLEAR:
				b = 1
			for r in rects:
				if r.grow(CLEAR).has_point(p):
					b = 1
					break
			if not bounds.has_point(p):
				b = 1
			blocked[cy * cols + cx] = b
	# the ends are always open
	blocked[s_cell.y * cols + s_cell.x] = 0
	blocked[g_cell.y * cols + g_cell.x] = 0
	var d0: int = _dir_of(heading)
	var n: int = cols * rows * 8
	var g := PackedFloat32Array()
	g.resize(n)
	g.fill(INF)
	var parent := PackedInt32Array()
	parent.resize(n)
	parent.fill(-1)
	var heap_k := PackedFloat32Array()
	var heap_v := PackedInt32Array()
	var s0: int = (s_cell.y * cols + s_cell.x) * 8 + d0
	g[s0] = 0.0
	_push(heap_k, heap_v, _octile(s_cell, g_cell), s0)
	var found: int = -1
	while not heap_v.is_empty():
		var cur: int = _pop(heap_k, heap_v)
		var cd: int = cur % 8
		var cc: int = cur / 8
		var cell := Vector2i(cc % cols, cc / cols)
		if cell == g_cell:
			found = cur
			break
		for turn in [0, 1, -1]:
			var nd: int = (cd + turn + 8) % 8
			var nc: Vector2i = cell + DIRS[nd]
			if nc.x < 0 or nc.y < 0 or nc.x >= cols or nc.y >= rows or blocked[nc.y * cols + nc.x] == 1:
				continue
			# a diagonal does not squeeze between two blocked neighbours
			if nd % 2 == 1 and blocked[cell.y * cols + nc.x] == 1 and blocked[nc.y * cols + cell.x] == 1:
				continue
			var step: float = (DIAG if nd % 2 == 1 else 1.0) * (1.0 + JITTER * _hash(nc, seed)) + (TURN_COST if turn != 0 else 0.0)
			var ns: int = (nc.y * cols + nc.x) * 8 + nd
			var ng: float = g[cur] + step
			if ng < g[ns]:
				g[ns] = ng
				parent[ns] = cur
				_push(heap_k, heap_v, ng + _octile(nc, g_cell), ns)
	if found < 0:
		return PackedVector2Array()
	var cells: Array[Vector2i] = []
	var at: int = found
	while at >= 0:
		var cc2: int = at / 8
		cells.push_front(Vector2i(cc2 % cols, cc2 / cols))
		at = parent[at]
	var pts := PackedVector2Array([start])
	for k in range(1, cells.size()):
		pts.append(base + Vector2(cells[k]) * CELL)
	# the grid goal to the true goal: a 45 degree leg then an orthogonal one
	var tail: Vector2 = goal - pts[pts.size() - 1]
	var m: float = minf(absf(tail.x), absf(tail.y))
	if m > 0.5 and absf(tail.x) > 0.5 and absf(tail.y) > 0.5:
		pts.append(pts[pts.size() - 1] + Vector2(signf(tail.x), signf(tail.y)) * m)
	pts.append(goal)
	return simplify(pts)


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


## The vias along a route: hollow pads on corners that follow a long run (a trace changing layers).
static func vias(pts: PackedVector2Array, seed: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(1, pts.size() - 1):
		if pts[k - 1].distance_to(pts[k]) >= VIA_RUN and _hash(Vector2i(k, seed), seed) < VIA_SHARE:
			out.append(pts[k])
	return out


static func _dir_of(v: Vector2) -> int:
	var best: int = 0
	var bd: float = -2.0
	for i in 8:
		var d: float = Vector2(DIRS[i]).normalized().dot(v.normalized())
		if d > bd:
			bd = d
			best = i
	return best


static func _octile(a: Vector2i, b: Vector2i) -> float:
	var dx: float = absf(float(a.x - b.x))
	var dy: float = absf(float(a.y - b.y))
	return maxf(dx, dy) + (DIAG - 1.0) * minf(dx, dy)


static func _hash(c: Vector2i, seed: int) -> float:
	return fposmod(sin(float(c.x) * 12.9898 + float(c.y) * 78.233 + float(seed) * 3.1337) * 43758.5453, 1.0)


static func _push(hk: PackedFloat32Array, hv: PackedInt32Array, key: float, v: int) -> void:
	hk.append(key)
	hv.append(v)
	var i: int = hk.size() - 1
	while i > 0:
		var p: int = (i - 1) / 2
		if hk[p] < hk[i] or (hk[p] == hk[i] and hv[p] <= hv[i]):
			break
		var tk: float = hk[p]
		hk[p] = hk[i]
		hk[i] = tk
		var tv: int = hv[p]
		hv[p] = hv[i]
		hv[i] = tv
		i = p


static func _pop(hk: PackedFloat32Array, hv: PackedInt32Array) -> int:
	var top: int = hv[0]
	var last: int = hk.size() - 1
	hk[0] = hk[last]
	hv[0] = hv[last]
	hk.resize(last)
	hv.resize(last)
	var i: int = 0
	var n: int = hk.size()
	while true:
		var l: int = i * 2 + 1
		var r: int = l + 1
		var m: int = i
		if l < n and (hk[l] < hk[m] or (hk[l] == hk[m] and hv[l] < hv[m])):
			m = l
		if r < n and (hk[r] < hk[m] or (hk[r] == hk[m] and hv[r] < hv[m])):
			m = r
		if m == i:
			break
		var tk: float = hk[m]
		hk[m] = hk[i]
		hk[i] = tk
		var tv: int = hv[m]
		hv[m] = hv[i]
		hv[i] = tv
		i = m
	return top
