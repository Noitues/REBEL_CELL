class_name RaidCityCut
extends RefCounted
## Cuts a raid layout out of the real city street plan (PORT_SPEC 7.1: "we are going to lay our raid paths over the
## real city streets"). Reads the city plan's own format (`content/city/city_A2.json` `roads`: polylines in metres,
## +x east, +y north) and returns a layout in the page's plain form, for `RaidLayoutValidator.check`:
## 1. a `w` x `h` window of `cell_m`-metre cells centered on `center` (grid y runs south, as the raid grid);
## 2. every road polyline is rasterized into 4-connected road cells (a diagonal raster step gets the x-first corner);
## 3. the HQ is the road cell nearest `hq_at`;
## 4. entries are border road cells, farthest from the HQ first (by road steps, then cell id), at most `max_paths`,
##    two entries never closer than `entry_gap` cells (Chebyshev); with `avoid_shared_entries` an entry that lies on
##    a kept path (or a kept entry on its walk) is skipped;
## 5. each path is the shortest road walk from its entry to the HQ (breadth first; neighbors in the order N, W, E, S
##    of increasing cell id, so ties break by cell id).
## The cut never edits the plan; it may produce a layout the validator refuses, and the validator says why.


## The layout cut from `roads` (Array of {id, polyline: [[x_m, y_m], ...], closed?}).
static func cut(roads: Array, center: Vector2, cell_m: float, w: int, h: int, hq_at: Vector2, max_paths: int, entry_gap: int, cut_id: String, avoid_shared_entries: bool = false) -> Dictionary:
	var origin := Vector2(center.x - cell_m * w * 0.5, center.y + cell_m * h * 0.5)  # north-west corner
	var road: Dictionary = {}
	for r in roads:
		var pl: Array = (r as Dictionary).get("polyline", [])
		if pl.size() < 2:
			continue
		var pts: Array = pl.duplicate()
		if bool((r as Dictionary).get("closed", false)):
			pts.append(pl[0])
		var prev: Vector2i = Vector2i(-1, -1)
		for k in range(pts.size() - 1):
			var a := Vector2(float(pts[k][0]), float(pts[k][1]))
			var b := Vector2(float(pts[k + 1][0]), float(pts[k + 1][1]))
			var steps: int = maxi(1, int(ceil(a.distance_to(b) / (cell_m * 0.25))))
			for s in steps + 1:
				var p: Vector2 = a.lerp(b, float(s) / float(steps))
				var c := Vector2i(int(floor((p.x - origin.x) / cell_m)), int(floor((origin.y - p.y) / cell_m)))
				var inside: bool = c.x >= 0 and c.y >= 0 and c.x < w and c.y < h
				if not inside:
					prev = Vector2i(-1, -1)
					continue
				if prev.x >= 0 and prev != c and absi(prev.x - c.x) + absi(prev.y - c.y) == 2 and prev.x != c.x and prev.y != c.y:
					road[(prev.y) * w + c.x] = true
				road[c.y * w + c.x] = true
				prev = c
	var hq_cell := Vector2i(int(floor((hq_at.x - origin.x) / cell_m)), int(floor((origin.y - hq_at.y) / cell_m)))
	var hq: int = -1
	var best: int = 1 << 30
	var keys: Array = road.keys()
	IdSort.sort_ids(keys)
	for c in keys:
		var d: int = absi(c % w - hq_cell.x) + absi(c / w - hq_cell.y)
		if d < best:
			best = d
			hq = c
	var out: Dictionary = {"id": cut_id, "name": "City cut " + cut_id, "W": w, "H": h, "paths": [], "sites": [], "noBuild": [], "spur": []}
	if hq < 0:
		out["hq"] = [-1, -1]
		return out
	out["hq"] = [hq % w, hq / w]
	var dist: Dictionary = _bfs(road, hq, w, h)
	var border: Array = []
	for c in keys:
		var x: int = c % w
		var y: int = c / w
		if (x == 0 or y == 0 or x == w - 1 or y == h - 1) and dist.has(c) and c != hq:
			border.append(c)
	border.sort_custom(func(a: int, b: int) -> bool: return dist[a] > dist[b] or (dist[a] == dist[b] and a < b))
	var entries: Array[int] = []
	var paths: Array = []
	var on_road: Dictionary = {}  # cells of the paths kept so far
	for c in border:
		if entries.size() >= max_paths:
			break
		var far: bool = true
		for e in entries:
			if maxi(absi(e % w - c % w), absi(e / w - c / w)) < entry_gap:
				far = false
		if not far:
			continue
		var walk: Array[int] = _walk(c, hq, dist, w, h)
		if avoid_shared_entries:
			var clash: bool = on_road.has(c)
			for e in entries:
				if walk.find(e) > 0:
					clash = true
			if clash:
				continue
		entries.append(c)
		var cells: Array = []
		for x in walk:
			cells.append([x % w, x / w])
			on_road[x] = true
		paths.append({"cells": cells})
	out["paths"] = paths
	return out


## RC1 (designer 2026-11-16, "Real city lots. Raid graph should be built from the real city lots between our HQ and
## corp HQ."): a raid layout cut from the seeded city's street LOTS (CityA2Builder.lots_for, plain data). `street`
## marks the street lots of `rect` (row order, 1 = a street lot of the city's main network). The window is `w` x `h`
## cells of `cl` x `cl` lots from lot `origin` (its north-west corner; grid y runs south as lot j does). Two cells are
## linked only where a real street crosses from one into the other (a street lot of one with a street lot 4-adjacent in
## the other), so every path is a walk along real streets. The HQ is the cell of lot `hq_lot`. Path A goes through the
## cells of `stops` in order (the route's stations, source first) and ends at the HQ, loop-erased; with no stops path A
## is the farthest entry's. Further paths (up to `lanes`) start at the cells farthest from the HQ by street steps (then
## cell id), never closer than `entry_gap` cells (Chebyshev) to another entry or the HQ (path A too), never on a kept path, never walking
## through another entry. A cell of a stop that is not on the window's street graph is skipped. Returns the page form
## plus `"stop_cells"` (the cell index of each stop, -1 when skipped).
static func cut_lots(street: PackedByteArray, rect: Rect2i, origin: Vector2i, cl: int, w: int, h: int, hq_lot: Vector2i, stops: Array, lanes: int, entry_gap: int, cut_id: String, border_only: bool = false) -> Dictionary:
	var adj: Dictionary = {}  # cell -> {cell: true}
	for j in range(origin.y, origin.y + h * cl):
		for i in range(origin.x, origin.x + w * cl):
			if not _street_at(street, rect, i, j):
				continue
			var c: int = ((j - origin.y) / cl) * w + (i - origin.x) / cl
			if not adj.has(c):
				adj[c] = {}
			for nb in [Vector2i(i + 1, j), Vector2i(i, j + 1)]:
				if nb.x >= origin.x + w * cl or nb.y >= origin.y + h * cl or not _street_at(street, rect, nb.x, nb.y):
					continue
				var c2: int = ((nb.y - origin.y) / cl) * w + (nb.x - origin.x) / cl
				if c2 == c:
					continue
				if not adj.has(c2):
					adj[c2] = {}
				(adj[c] as Dictionary)[c2] = true
				(adj[c2] as Dictionary)[c] = true
	var out: Dictionary = {"id": cut_id, "name": "City cut " + cut_id, "W": w, "H": h, "paths": [], "sites": [], "noBuild": [], "spur": [], "stop_cells": []}
	var hq: int = _lot_cell(hq_lot, origin, cl, w, h)
	if hq < 0 or not adj.has(hq):
		out["hq"] = [-1, -1]
		return out
	out["hq"] = [hq % w, hq / w]
	var dist: Dictionary = _graph_bfs(adj, hq)
	var stop_cells: Array = []
	for s in stops:
		var sc: int = _lot_cell(s as Vector2i, origin, cl, w, h)
		stop_cells.append(sc if sc >= 0 and dist.has(sc) else -1)
	out["stop_cells"] = stop_cells
	var paths: Array = []  # Array of Array[int]
	var entries: Array[int] = []
	var on_path: Dictionary = {}
	var chain: Array[int] = []
	for sc in stop_cells:
		if int(sc) >= 0 and int(sc) != hq and (chain.is_empty() or chain[-1] != int(sc)):
			chain.append(int(sc))
	if not chain.is_empty():
		chain.append(hq)
		var walk: Array[int] = [chain[0]]
		for k in range(1, chain.size()):
			var seg: Array[int] = _graph_walk(chain[k - 1], chain[k], _graph_bfs(adj, chain[k]), adj)
			for x in range(1, seg.size()):
				walk.append(seg[x])
		walk = _loop_erase(walk)
		if walk.size() >= 2 and walk[-1] == hq and _cheb(walk[0], hq, w) >= entry_gap:
			paths.append(walk)
			entries.append(walk[0])
			for x in walk:
				on_path[x] = true
	var cands: Array = dist.keys()
	cands.sort_custom(func(a: int, b: int) -> bool: return dist[a] > dist[b] or (dist[a] == dist[b] and a < b))
	for c in cands:
		if paths.size() >= lanes:
			break
		if c == hq or on_path.has(c) or _cheb(c, hq, w) < entry_gap or (border_only and not _on_border(c, w, h)):
			continue
		var far: bool = true
		for e in entries:
			if maxi(absi(e % w - c % w), absi(e / w - c / w)) < entry_gap:
				far = false
		if not far:
			continue
		var walk2: Array[int] = _graph_walk(c, hq, dist, adj)
		var clash: bool = false
		for e in entries:
			if walk2.find(e) > 0:
				clash = true
		if clash or walk2.size() < 2:
			continue
		paths.append(walk2)
		entries.append(c)
		for x in walk2:
			on_path[x] = true
	var ps: Array = []
	for p in paths:
		var cells: Array = []
		for x in p:
			cells.append([int(x) % w, int(x) / w])
		ps.append({"cells": cells})
	out["paths"] = ps
	return out


static func _on_border(c: int, w: int, h: int) -> bool:
	return c % w == 0 or c / w == 0 or c % w == w - 1 or c / w == h - 1


static func _cheb(a: int, b: int, w: int) -> int:
	return maxi(absi(a % w - b % w), absi(a / w - b / w))


## The cell of lot `l` in the window (-1 when outside).
static func _lot_cell(l: Vector2i, origin: Vector2i, cl: int, w: int, h: int) -> int:
	var x: int = l.x - origin.x
	var y: int = l.y - origin.y
	if x < 0 or y < 0 or x >= w * cl or y >= h * cl:
		return -1
	return (y / cl) * w + x / cl


static func _street_at(street: PackedByteArray, rect: Rect2i, i: int, j: int) -> bool:
	if not rect.has_point(Vector2i(i, j)):
		return false
	return street[(j - rect.position.y) * rect.size.x + (i - rect.position.x)] == 1


## Street steps from `from` over the cell graph `adj` (neighbors in increasing cell id).
static func _graph_bfs(adj: Dictionary, from: int) -> Dictionary:
	var dist: Dictionary = {from: 0}
	var queue: Array[int] = [from]
	var head: int = 0
	while head < queue.size():
		var c: int = queue[head]
		head += 1
		var ns: Array = (adj[c] as Dictionary).keys()
		IdSort.sort_ids(ns)
		for n in ns:
			if not dist.has(n):
				dist[n] = int(dist[c]) + 1
				queue.append(n)
	return dist


## The shortest walk from `from` to the BFS root of `dist` (lowest-id neighbor first on ties); [from] when unreachable.
static func _graph_walk(from: int, to: int, dist: Dictionary, adj: Dictionary) -> Array[int]:
	var out: Array[int] = [from]
	if not dist.has(from):
		return out
	var at: int = from
	while at != to:
		var ns: Array = (adj[at] as Dictionary).keys()
		IdSort.sort_ids(ns)
		var nxt: int = -1
		for n in ns:
			if dist.has(n) and int(dist[n]) == int(dist[at]) - 1:
				nxt = n
				break
		if nxt < 0:
			break
		at = nxt
		out.append(at)
	return out


## `walk` with every loop cut out (a cell seen again drops the cells between), so no cell repeats.
static func _loop_erase(walk: Array[int]) -> Array[int]:
	var out: Array[int] = []
	var at: Dictionary = {}
	for c in walk:
		if at.has(c):
			var k: int = int(at[c])
			for x in range(k + 1, out.size()):
				at.erase(out[x])
			out.resize(k + 1)
			continue
		at[c] = out.size()
		out.append(c)
	return out


## The shortest road walk from `from` to `hq` (lowest-id neighbor first on ties).
static func _walk(from: int, hq: int, dist: Dictionary, w: int, h: int) -> Array[int]:
	var out: Array[int] = [from]
	var at: int = from
	while at != hq:
		var nxt: int = -1
		for n in _nbrs(at, w, h):
			if dist.has(n) and int(dist[n]) == int(dist[at]) - 1:
				nxt = n
				break
		if nxt < 0:
			break
		at = nxt
		out.append(at)
	return out


static func _bfs(road: Dictionary, from: int, w: int, h: int) -> Dictionary:
	var dist: Dictionary = {from: 0}
	var queue: Array[int] = [from]
	var head: int = 0
	while head < queue.size():
		var c: int = queue[head]
		head += 1
		for n in _nbrs(c, w, h):
			if road.has(n) and not dist.has(n):
				dist[n] = int(dist[c]) + 1
				queue.append(n)
	return dist


## 4-neighbors in increasing cell id order (N, W, E, S).
static func _nbrs(c: int, w: int, h: int) -> Array[int]:
	var x: int = c % w
	var y: int = c / w
	var out: Array[int] = []
	if y > 0:
		out.append(c - w)
	if x > 0:
		out.append(c - 1)
	if x < w - 1:
		out.append(c + 1)
	if y < h - 1:
		out.append(c + w)
	return out
