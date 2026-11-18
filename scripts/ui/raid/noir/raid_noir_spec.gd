class_name RaidNoirSpec
extends RefCounted
## A-196 raid noir stage (integration): what the stage draws, read from the real game (pure, no nodes; never
## writes). From the campaign's city map (BCityMap: its main street network and building cells with their roofs) in
## a window round the plan's focus: the dark towers and the lit node buildings, the street skeleton as smooth chains
## (thinned, staircase jogs smoothed), the junctions, and the raid's legs (lot walks from the view) in world XZ (BU,
## CityIsoCamera.lot_to_world). The stage meshes this; the view projects the board through the same camera.

## Zhang-Suen passes at most (a street is a few lots wide).
const THIN_PASSES := 24
## 8-neighbour offsets, clockwise from north (Zhang-Suen's P2..P9 order).
const N8: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1),
	Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]


## The spec for map `m` round lot point `focus`: `legs` = [{lots: PackedVector2Array (lot centres), ink, k, kind}],
## `nodes` = [{cell: Rect2i (lots), ink, id}]. {towers, chains, junctions, legs, segs, focus (world XZ)}.
static func make(m: BCityMap, cfg: CityConfig, lk: RaidNoirStageLook, focus: Vector2, legs: Array, nodes: Array) -> Dictionary:
	var win := Rect2i(Vector2i(focus.floor()) - Vector2i.ONE * lk.window_lots, Vector2i.ONE * (lk.window_lots * 2 + 1))
	win = win.intersection(m.rect)
	var out_legs: Array[Dictionary] = []
	var segs: Array[Vector4] = []
	for lg: Dictionary in legs:
		var w := PackedVector2Array()
		for lp: Vector2 in simplify(lg["lots"], lk.simplify_lots):
			var wp: Vector3 = CityIsoCamera.lot_to_world(cfg, lp)
			w.append(Vector2(wp.x, wp.z))
		w = fillet(w, lk.bu(lk.leg_corner_m), lk.leg_corner_steps)
		if w.size() < 2:
			continue
		out_legs.append({"pts": w, "ink": lg["ink"], "k": float(lg["k"]), "kind": String(lg.get("kind", ""))})
		for i in range(1, w.size()):
			segs.append(Vector4(w[i - 1].x, w[i - 1].y, w[i].x, w[i].y))
	var towers: Array[Dictionary] = _towers(m, cfg, lk, win, nodes)
	var mask: Dictionary = _street_mask(m, win)
	var skel: Dictionary = thin(mask, win)
	var chains_lots: Array[PackedVector2Array] = chains(skel)
	var chains_w: Array[PackedVector2Array] = []
	for ch in chains_lots:
		var s: PackedVector2Array = simplify(ch, lk.simplify_lots)
		if _length(s) < lk.min_chain_lots:
			continue
		var w2 := PackedVector2Array()
		for lp in s:
			var wp2: Vector3 = CityIsoCamera.lot_to_world(cfg, lp)
			w2.append(Vector2(wp2.x, wp2.z))
		chains_w.append(fillet(w2, lk.bu(lk.leg_corner_m), lk.leg_corner_steps))
	var juncs: Array[Dictionary] = []
	for jp: Vector2 in junctions(skel, lk.sigil_merge_lots):
		var wj: Vector3 = CityIsoCamera.lot_to_world(cfg, jp)
		var p := Vector2(wj.x, wj.z)
		var best: float = lk.bu(lk.route_dim_m)
		var ink: Color = Palette.NOIR_STRAND_MID
		var on_route: bool = false
		for lg2 in out_legs:
			var d: float = dist_to(lg2["pts"], p)
			if d < best:
				best = d
				ink = lg2["ink"]
				on_route = true
		juncs.append({"p": p, "ink": ink, "route": on_route})
	var fw: Vector3 = CityIsoCamera.lot_to_world(cfg, focus)
	return {"towers": towers, "chains": chains_w, "junctions": juncs, "legs": out_legs, "segs": segs,
		"focus": Vector2(fw.x, fw.z), "window": win}


## The building cells of `m` inside `win` as towers: {rect (world XZ), h (BU), node, ink, id}; a node's cell is grown
## into its block to `node_min_lots` and drawn once (the cells it covers are not drawn again).
static func _towers(m: BCityMap, cfg: CityConfig, lk: RaidNoirStageLook, win: Rect2i, nodes: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var covered: Dictionary = {}
	for nd: Dictionary in nodes:
		var r: Rect2i = grow_node(m, nd["cell"], lk.node_min_lots)
		for j in range(r.position.y, r.end.y):
			for i in range(r.position.x, r.end.x):
				var k: int = m.cell_index_at(Vector2i(i, j))
				if k >= 0:
					covered[k] = true
		var top: float = 0.0
		for k2 in covered:
			if int(k2) < m.tops.size():
				top = maxf(top, m.tops[int(k2)])
		out.append({"rect": _world_rect(cfg, Rect2(r), lk.inset_k), "h": maxf(lk.bu(lk.node_min_h_m), top * lk.height_k),
			"node": true, "ink": nd["ink"], "id": String(nd.get("id", ""))})
	for k in m.cells.size():
		if covered.has(k):
			continue
		var c: Rect2i = m.cells[k]
		if not win.intersects(c):
			continue
		var top2: float = m.tops[k] if k < m.tops.size() else 0.0
		if top2 <= 0.0:
			continue
		out.append({"rect": _world_rect(cfg, Rect2(c), lk.inset_k), "h": maxf(lk.bu(lk.min_h_m), top2 * lk.height_k),
			"node": false, "ink": Palette.NOIR_WALL, "id": str(k)})
	return out


## Building cell `cell` grown (one lot a side at a time, in a fixed side order) while it is under `n` lots across and
## the lots it would take are not street; the cell itself when it cannot grow.
static func grow_node(m: BCityMap, cell: Rect2i, n: int) -> Rect2i:
	var r: Rect2i = cell
	for guard in n * 4:
		if r.size.x >= n and r.size.y >= n:
			break
		var grew: bool = false
		for side in 4:
			if (side < 2 and r.size.x >= n) or (side >= 2 and r.size.y >= n):
				continue
			var t: Rect2i = r
			match side:
				0: t = Rect2i(r.position + Vector2i(-1, 0), r.size + Vector2i(1, 0))
				1: t = Rect2i(r.position, r.size + Vector2i(1, 0))
				2: t = Rect2i(r.position + Vector2i(0, -1), r.size + Vector2i(0, 1))
				3: t = Rect2i(r.position, r.size + Vector2i(0, 1))
			if _no_street(m, t):
				r = t
				grew = true
				break
		if not grew:
			break
	return r


static func _no_street(m: BCityMap, r: Rect2i) -> bool:
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			if is_street(m, Vector2i(i, j)):
				return false
	return true


## True when lot `l` is on the map's main street network.
static func is_street(m: BCityMap, l: Vector2i) -> bool:
	if not m.rect.has_point(l):
		return false
	return m.street[(l.y - m.rect.position.y) * m.rect.size.x + (l.x - m.rect.position.x)] == 1


static func _world_rect(cfg: CityConfig, r: Rect2, inset: float) -> Rect2:
	var a: Vector3 = CityIsoCamera.lot_to_world(cfg, r.position + Vector2.ONE * inset)
	var b: Vector3 = CityIsoCamera.lot_to_world(cfg, r.end - Vector2.ONE * inset)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(b.x - a.x), absf(b.z - a.z)))


static func _street_mask(m: BCityMap, win: Rect2i) -> Dictionary:
	var out: Dictionary = {}
	for j in range(win.position.y, win.end.y):
		for i in range(win.position.x, win.end.x):
			if is_street(m, Vector2i(i, j)):
				out[Vector2i(i, j)] = true
	return out


## Zhang-Suen thinning of lot set `mask` (Vector2i -> true) inside `win`: the street network one lot wide. Pure.
static func thin(mask: Dictionary, win: Rect2i) -> Dictionary:
	var s: Dictionary = mask.duplicate()
	for pass_i in THIN_PASSES:
		var changed: bool = false
		for sub in 2:
			var drop: Array[Vector2i] = []
			var keys: Array = s.keys()
			keys.sort()
			for p: Vector2i in keys:
				var nb: Array[bool] = []
				for o in N8:
					nb.append(s.has(p + o))
				var b: int = nb.count(true)
				if b < 2 or b > 6:
					continue
				var a: int = 0
				for k in 8:
					if not nb[k] and nb[(k + 1) % 8]:
						a += 1
				if a != 1:
					continue
				if sub == 0:
					if (nb[0] and nb[2] and nb[4]) or (nb[2] and nb[4] and nb[6]):
						continue
				else:
					if (nb[0] and nb[2] and nb[6]) or (nb[0] and nb[4] and nb[6]):
						continue
				drop.append(p)
			for p2 in drop:
				s.erase(p2)
			changed = changed or not drop.is_empty()
		if not changed:
			break
	return s


static func _nbs(s: Dictionary, p: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for o in N8:
		if s.has(p + o):
			out.append(p + o)
	return out


## The skeleton `s` cut into chains of lot centres between its ends and junctions (8-connected; a junction is a
## lot with 3 or more skeleton neighbours), loops included once. Deterministic (lots in sorted order). Pure.
static func chains(s: Dictionary) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var keys: Array = s.keys()
	keys.sort()
	var seen_edge: Dictionary = {}
	var stops: Dictionary = {}
	for p: Vector2i in keys:
		if _nbs(s, p).size() != 2:
			stops[p] = true
	var starts: Array = []
	for p: Vector2i in keys:
		if stops.has(p):
			starts.append(p)
	for p: Vector2i in keys:
		if not stops.has(p):
			starts.append(p)
	for p0: Vector2i in starts:
		for n0: Vector2i in _nbs(s, p0):
			if seen_edge.has(_ek(p0, n0)):
				continue
			var ch := PackedVector2Array([Vector2(p0) + Vector2(0.5, 0.5)])
			var prev: Vector2i = p0
			var cur: Vector2i = n0
			seen_edge[_ek(prev, cur)] = true
			while true:
				ch.append(Vector2(cur) + Vector2(0.5, 0.5))
				if stops.has(cur) or cur == p0:
					break
				var nxt: Vector2i = Vector2i(2147483647, 0)
				for q: Vector2i in _nbs(s, cur):
					if q != prev and not seen_edge.has(_ek(cur, q)):
						nxt = q
						break
				if nxt.x == 2147483647:
					break
				seen_edge[_ek(cur, nxt)] = true
				prev = cur
				cur = nxt
			if ch.size() > 1:
				out.append(ch)
	return out


static func _ek(a: Vector2i, b: Vector2i) -> String:
	return "%d,%d|%d,%d" % [a.x, a.y, b.x, b.y] if (a.x < b.x or (a.x == b.x and a.y < b.y)) else "%d,%d|%d,%d" % [b.x, b.y, a.x, a.y]


## The skeleton's junctions (3+ neighbours) merged within `merge` lots (lot points, cluster means). Pure.
static func junctions(s: Dictionary, merge: float) -> Array[Vector2]:
	var keys: Array = s.keys()
	keys.sort()
	var groups: Array = []
	for p: Vector2i in keys:
		if _nbs(s, p).size() < 3:
			continue
		var c := Vector2(p) + Vector2(0.5, 0.5)
		var put: bool = false
		for g: Dictionary in groups:
			if (g["sum"] / float(g["n"]) as Vector2).distance_to(c) <= merge:
				g["sum"] = g["sum"] + c
				g["n"] = int(g["n"]) + 1
				put = true
				break
		if not put:
			groups.append({"sum": c, "n": 1})
	var out: Array[Vector2] = []
	for g2: Dictionary in groups:
		out.append(g2["sum"] / float(g2["n"]))
	return out


## Ramer-Douglas-Peucker on `pts` within `tol` (the staircase jogs of a lot walk straightened). Pure.
static func simplify(pts: PackedVector2Array, tol: float) -> PackedVector2Array:
	if pts.size() < 3:
		return pts
	var keep: Array[bool] = []
	keep.resize(pts.size())
	keep.fill(false)
	keep[0] = true
	keep[pts.size() - 1] = true
	var stack: Array[Vector2i] = [Vector2i(0, pts.size() - 1)]
	while not stack.is_empty():
		var seg: Vector2i = stack.pop_back()
		var best: float = -1.0
		var bi: int = -1
		for i in range(seg.x + 1, seg.y):
			var d: float = _seg_dist(pts[i], pts[seg.x], pts[seg.y])
			if d > best:
				best = d
				bi = i
		if bi >= 0 and best > tol:
			keep[bi] = true
			stack.append(Vector2i(seg.x, bi))
			stack.append(Vector2i(bi, seg.y))
	var out := PackedVector2Array()
	for i in pts.size():
		if keep[i]:
			out.append(pts[i])
	return out


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## The shortest distance from `p` to polyline `pts`. Pure.
static func dist_to(pts: PackedVector2Array, p: Vector2) -> float:
	var best: float = INF
	for i in range(1, pts.size()):
		best = minf(best, _seg_dist(p, pts[i - 1], pts[i]))
	return best


static func _length(pts: PackedVector2Array) -> float:
	var l: float = 0.0
	for i in range(1, pts.size()):
		l += pts[i - 1].distance_to(pts[i])
	return l


## `pts` with every corner rounded by an arc of radius up to `r` (`steps` points; shorter where the legs are
## short). Pure.
static func fillet(pts: PackedVector2Array, r: float, steps: int) -> PackedVector2Array:
	if pts.size() < 3 or r <= 0.0 or steps < 1:
		return pts
	var out := PackedVector2Array([pts[0]])
	for i in range(1, pts.size() - 1):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[i + 1]
		var d0: Vector2 = (a - b)
		var d1: Vector2 = (c - b)
		var cut: float = minf(r, minf(d0.length(), d1.length()) * 0.45)
		if d0.length() < 0.0001 or d1.length() < 0.0001 or absf(d0.normalized().dot(d1.normalized())) > 0.995:
			out.append(b)
			continue
		var p0: Vector2 = b + d0.normalized() * cut
		var p1: Vector2 = b + d1.normalized() * cut
		for k in steps + 1:
			var t: float = float(k) / float(steps)
			out.append(p0.lerp(b, t).lerp(b.lerp(p1, t), t))
	out.append(pts[pts.size() - 1])
	return out
