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
