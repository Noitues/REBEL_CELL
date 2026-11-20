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
## With the camera's `eye` (world), every tower between it and what must read (the legs, the node buildings and the
## world XZ points `keep`, the board's cells) is capped low enough not to cover it (cap_heights; the concept's
## ray cap, "nothing covers information").
static func make(m: BCityMap, cfg: CityConfig, lk: RaidNoirStageLook, focus: Vector2, legs: Array, nodes: Array,
		eye: Vector3 = Vector3.INF, keep: PackedVector2Array = PackedVector2Array(), flat: Array[Rect2] = []) -> Dictionary:
	var win := Rect2i(Vector2i(focus.floor()) - Vector2i.ONE * lk.window_lots, Vector2i.ONE * (lk.window_lots * 2 + 1))
	win = win.intersection(m.rect)
	var out_legs: Array[Dictionary] = []
	var segs: Array[Vector4] = []
	for lg: Dictionary in legs:
		var w := PackedVector2Array()
		for lp: Vector2 in simplify(lg["lots"], lk.leg_simplify_lots):
			var wp: Vector3 = CityIsoCamera.lot_to_world(cfg, lp)
			w.append(Vector2(wp.x, wp.z))
		# legs that share a street (the corp's approach runs the street the raid leaves by) keep side by side: each
		# kind in its own lane across the street
		w = offset(w, lk.bu(float(lk.leg_lane_m.get(String(lg.get("kind", "")), 0.0))))
		w = fillet(w, lk.bu(lk.leg_corner_m), lk.leg_corner_steps)
		if w.size() < 2:
			continue
		out_legs.append({"pts": w, "ink": lg["ink"], "k": float(lg["k"]), "kind": String(lg.get("kind", "")),
			"active": bool(lg.get("active", false))})
		for i in range(1, w.size()):
			segs.append(Vector4(w[i - 1].x, w[i - 1].y, w[i].x, w[i].y))
	var towers: Array[Dictionary] = _towers(m, cfg, lk, win, nodes, focus)
	if eye != Vector3.INF:
		var samples: PackedVector2Array = keep.duplicate()
		for lg3 in out_legs:
			samples.append_array(resample(lg3["pts"], lk.bu(lk.cap_sample_m)))
		for tw0 in towers:
			if bool(tw0["node"]):
				var nr: Rect2 = tw0["rect"]
				samples.append_array(PackedVector2Array([nr.position, Vector2(nr.end.x, nr.position.y), nr.end, Vector2(nr.position.x, nr.end.y), nr.get_center()]))
		cap_heights(towers, eye, samples, lk.bu(lk.cap_floor_m), lk.bu(lk.cap_margin_m))
	# the placement cells lie on open ground: a tower under one is a low plinth
	for tw1 in towers:
		if bool(tw1["node"]):
			continue
		for fr: Rect2 in flat:
			if (tw1["rect"] as Rect2).intersects(fr):
				tw1["h"] = minf(float(tw1["h"]), lk.bu(lk.cell_floor_m))
				break
	var mask: Dictionary = _street_mask(m, win)
	var skel: Dictionary = thin(mask, win)
	var chains_lots: Array[PackedVector2Array] = strokes(chains(skel), lk.stroke_merge_lots, lk.stroke_dot)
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
		if not lk.sigils_off_route and out_legs.is_empty():
			break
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
		if on_route or lk.sigils_off_route:
			juncs.append({"p": p, "ink": ink, "route": on_route})
	var fw: Vector3 = CityIsoCamera.lot_to_world(cfg, focus)
	return {"towers": towers, "chains": chains_w, "junctions": juncs, "legs": out_legs, "segs": segs,
		"focus": Vector2(fw.x, fw.z), "window": win, "props": props(towers, lk, Vector2(fw.x, fw.z))}


## A deterministic share in [0, 1) for id `id` and salt `salt`. Pure.
static func h01(id: String, salt: String) -> float:
	return float(hash(id + ":" + salt) & 0xFFFF) / 65536.0


## The fillers' rooftop units and blade signs (world): [{rect, y0, y1, ink, kind (0 wall, 4 sign)}]. A unit sits on a
## filler the caps left whole; a sign hangs off a face of a filler near `focus` (world XZ) tall enough for it. Pure.
static func props(towers: Array, lk: RaidNoirStageLook, focus: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for tw: Dictionary in towers:
		if bool(tw["node"]):
			continue
		var id: String = String(tw["id"])
		var r: Rect2 = tw["rect"]
		var h: float = float(tw["h"])
		var whole: bool = h >= float(tw.get("h0", h)) - 0.001
		if whole and h >= lk.bu(lk.min_h_m) and h01(id, "r") < lk.roof_unit_share:
			var us: Vector2 = r.size * lk.roof_unit_k
			var up: Vector2 = r.position + (r.size - us) * Vector2(h01(id, "x"), h01(id, "y"))
			out.append({"rect": Rect2(up, us), "y0": h, "y1": h + lk.bu(lerpf(lk.roof_unit_m.x, lk.roof_unit_m.y, h01(id, "h"))),
				"ink": Palette.NOIR_WALL, "kind": 0.0})
		var sh: float = lk.bu(lerpf(lk.sign_h_m.x, lk.sign_h_m.y, h01(id, "gh")))
		if lk.sign_inks.is_empty() or r.get_center().distance_to(focus) > lk.bu(lk.sign_near_m):
			continue
		if h < sh * 1.4 or h01(id, "g") >= lk.sign_share:
			continue
		var f: int = int(h01(id, "f") * 4.0) % 4
		var o: float = lk.bu(lk.sign_out_m)
		var th: float = lk.bu(lk.sign_thick_m)
		var u: float = lerpf(0.2, 0.8, h01(id, "u"))
		var cx: float = lerpf(r.position.x, r.end.x, u)
		var cz: float = lerpf(r.position.y, r.end.y, u)
		var sr: Rect2 = [Rect2(cx - th * 0.5, r.position.y - o, th, o), Rect2(r.end.x, cz - th * 0.5, o, th),
			Rect2(cx - th * 0.5, r.end.y, th, o), Rect2(r.position.x - o, cz - th * 0.5, o, th)][f]
		var y0: float = lerpf(h * 0.25, h - sh * 1.2, h01(id, "gy"))
		out.append({"rect": sr, "y0": y0, "y1": y0 + sh,
			"ink": lk.sign_inks[int(h01(id, "gi") * lk.sign_inks.size()) % lk.sign_inks.size()], "kind": 4.0})
	return out


## The building cells of `m` inside `win` as towers: {rect (world XZ), h (BU), node, ink, id}; a node's cell is grown
## into its block to `node_min_lots` and drawn once (the cells it covers are not drawn again).
static func _towers(m: BCityMap, cfg: CityConfig, lk: RaidNoirStageLook, win: Rect2i, nodes: Array, focus: Vector2) -> Array[Dictionary]:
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
		var nh: float = maxf(lk.bu(lk.node_min_h_m), top * lk.height_k)
		if String(nd.get("id", "")) == RaidRoute.HQ:
			nh *= lk.hq_h_k
		out.append({"rect": _world_rect(cfg, Rect2(r), lk.inset_k), "h": nh,
			"node": true, "ink": nd["ink"], "id": String(nd.get("id", "")), "lost": bool(nd.get("lost", false))})
	for k in m.cells.size():
		if covered.has(k):
			continue
		var c: Rect2i = m.cells[k]
		if not win.intersects(c):
			continue
		var top2: float = m.tops[k] if k < m.tops.size() else 0.0
		if top2 <= 0.0:
			continue
		# the plan's bowl: the blocks round the focus stand lower, so its streets and wet ground read; the city
		# rises to its full height past `bowl_far_m`
		var dm: float = (Vector2(c.position) + Vector2(c.size) * 0.5).distance_to(focus) * cfg.lot_bu * lk.m_per_bu
		var bowl: float = lerpf(lk.bowl_k, 1.0, smoothstep(lk.bowl_near_m, lk.bowl_far_m, dm))
		var jit: float = 1.0 + lk.height_jit * (h01(str(k), "j") * 2.0 - 1.0)
		if dm > lk.bowl_near_m and h01(str(k), "s") < lk.spire_share:
			jit *= lk.spire_k
		var h2: float = maxf(lk.bu(lk.min_h_m), top2 * lk.height_k) * bowl * jit
		out.append({"rect": _world_rect(cfg, Rect2(c), lk.inset_k), "h": h2, "h0": h2,
			"node": false, "ink": Palette.NOIR_WALL, "id": str(k)})
	return out


## Every tower of `towers` (not the nodes) lowered so it hides none of the ground points `pts` (world XZ) from the
## eye `eye`: for each point, the ray to the eye crosses the tower's footprint at horizontal distance t, where it is
## t x eye height / point distance high; the tower is capped there (less `margin`), never under `floor_h`. Pure
## (changes the towers' "h").
static func cap_heights(towers: Array, eye: Vector3, pts: PackedVector2Array, floor_h: float, margin: float) -> void:
	var e2 := Vector2(eye.x, eye.z)
	for tw: Dictionary in towers:
		if bool(tw["node"]):
			continue
		var r: Rect2 = tw["rect"]
		var c: Vector2 = r.get_center()
		var rad: float = r.size.length() * 0.5
		var h: float = float(tw["h"])
		for q in pts:
			var dq: Vector2 = e2 - q
			var dist: float = dq.length()
			if dist < 0.001:
				continue
			var u: Vector2 = dq / dist
			var along: float = (c - q).dot(u)
			if along < -rad or along > dist:
				continue
			if absf((c - q).cross(u)) > rad:
				continue
			var t: float = _slab(q, u, r)
			if t < 0.0 or t > dist:
				continue
			h = minf(h, t * eye.y / dist - margin)
		tw["h"] = maxf(floor_h, h)


## The distance along ray `o` + `u` t where it enters rect `r` (0 when `o` is inside; -1 when it misses). Pure.
static func _slab(o: Vector2, u: Vector2, r: Rect2) -> float:
	var t0: float = -INF
	var t1: float = INF
	for ax in 2:
		var lo: float = r.position[ax]
		var hi: float = r.end[ax]
		if absf(u[ax]) < 0.000001:
			if o[ax] < lo or o[ax] > hi:
				return -1.0
			continue
		var a: float = (lo - o[ax]) / u[ax]
		var b: float = (hi - o[ax]) / u[ax]
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
	if t1 < maxf(t0, 0.0):
		return -1.0
	return maxf(t0, 0.0)


## Polyline `pts` resampled every `step` (its points kept). Pure.
static func resample(pts: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var n: int = maxi(1, ceili(a.distance_to(b) / maxf(step, 0.01)))
		for k in n:
			out.append(a.lerp(b, float(k) / float(n)))
	if not pts.is_empty():
		out.append(pts[pts.size() - 1])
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
			IdSort.sort_ids(keys)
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
	IdSort.sort_ids(keys)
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


## Chains `ch` (lot points) linked through their junctions into long strokes: chain ends within `merge` lots are one
## node; at each node the incident chains are paired, most opposite first, while their directions out of the node
## are at least `dot` opposite (a street running straight on through a crossing); chains with both ends on one node
## (crumbs inside a junction blob) are dropped. Deterministic (chain order, then pair order). Pure.
static func strokes(ch: Array[PackedVector2Array], merge: float, dot: float) -> Array[PackedVector2Array]:
	var nodes: Array[Vector2] = []
	var ends: Array = []  # per chain: [node a, node b]
	for c in ch:
		var pair: Array = []
		for p: Vector2 in [c[0], c[c.size() - 1]]:
			var k: int = -1
			for i in nodes.size():
				if nodes[i].distance_to(p) <= merge:
					k = i
					break
			if k < 0:
				nodes.append(p)
				k = nodes.size() - 1
			pair.append(k)
		ends.append(pair)
	var inc: Dictionary = {}  # node -> [[chain, end (0 head / 1 tail)]]
	for i in ch.size():
		if int(ends[i][0]) == int(ends[i][1]) and _length(ch[i]) <= merge * 2.0:
			continue
		for en in 2:
			var nd: int = int(ends[i][en])
			if not inc.has(nd):
				inc[nd] = []
			inc[nd].append([i, en])
	var link: Dictionary = {}  # "chain:end" -> [chain, end]
	var nks: Array = inc.keys()
	IdSort.sort_ids(nks)
	for nd2 in nks:
		var list: Array = inc[nd2]
		var cand: Array = []
		for a in list.size():
			for b in range(a + 1, list.size()):
				var da: Vector2 = _out_dir(ch[int(list[a][0])], int(list[a][1]))
				var db: Vector2 = _out_dir(ch[int(list[b][0])], int(list[b][1]))
				var d: float = da.dot(db)
				if d <= -dot and int(list[a][0]) != int(list[b][0]):
					cand.append([d, a, b])
		cand.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0] or (x[0] == y[0] and (x[1] < y[1] or (x[1] == y[1] and x[2] < y[2]))))
		var used: Dictionary = {}
		for cd in cand:
			if used.has(cd[1]) or used.has(cd[2]):
				continue
			used[cd[1]] = true
			used[cd[2]] = true
			var ea: Array = list[int(cd[1])]
			var eb: Array = list[int(cd[2])]
			link["%d:%d" % [ea[0], ea[1]]] = eb
			link["%d:%d" % [eb[0], eb[1]]] = ea
	var seen: Dictionary = {}
	var out: Array[PackedVector2Array] = []
	for i in ch.size():
		if seen.has(i) or (int(ends[i][0]) == int(ends[i][1]) and _length(ch[i]) <= merge * 2.0):
			continue
		# walk back to the stroke's start from chain i's head
		var start: int = i
		var start_end: int = 0
		var guard: int = 0
		while link.has("%d:%d" % [start, start_end]) and guard < ch.size():
			var nx: Array = link["%d:%d" % [start, start_end]]
			if int(nx[0]) == i:
				break
			start = int(nx[0])
			start_end = 1 - int(nx[1])
			guard += 1
		# then forward, gluing chains end to end
		var pts := PackedVector2Array()
		var cur: int = start
		var head: int = start_end
		guard = 0
		while guard <= ch.size():
			if seen.has(cur):
				break
			seen[cur] = true
			var c2: PackedVector2Array = ch[cur]
			if head == 1:
				c2 = c2.duplicate()
				c2.reverse()
			for k2 in c2.size():
				if pts.is_empty() or k2 > 0:
					pts.append(c2[k2])
			var tail_key: String = "%d:%d" % [cur, 1 - head]
			if not link.has(tail_key):
				break
			var nx2: Array = link[tail_key]
			cur = int(nx2[0])
			head = int(nx2[1])
			guard += 1
		if pts.size() > 1:
			out.append(pts)
	return out


## The direction chain `c` leaves its end `en` (0 head, 1 tail) along, read a few points in.
static func _out_dir(c: PackedVector2Array, en: int) -> Vector2:
	var n: int = c.size()
	var k: int = mini(3, n - 1)
	var d: Vector2 = (c[k] - c[0]) if en == 0 else (c[n - 1 - k] - c[n - 1])
	return d.normalized() if d.length() > 0.0001 else Vector2.RIGHT


## The skeleton's junctions (3+ neighbours) merged within `merge` lots (lot points, cluster means). Pure.
static func junctions(s: Dictionary, merge: float) -> Array[Vector2]:
	var keys: Array = s.keys()
	IdSort.sort_ids(keys)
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


## Polyline `pts` moved `d` to its left (mitred corners, the miter capped at twice `d`). Pure.
static func offset(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	if absf(d) < 0.000001 or pts.size() < 2:
		return pts
	var out := PackedVector2Array()
	for i in pts.size():
		var d_in: Vector2 = (pts[i] - pts[i - 1]).normalized() if i > 0 else (pts[1] - pts[0]).normalized()
		var d_out: Vector2 = (pts[i + 1] - pts[i]).normalized() if i < pts.size() - 1 else d_in
		var t: Vector2 = (d_in + d_out).normalized()
		if t.length() < 0.001:
			t = d_out
		var n := Vector2(-t.y, t.x)
		var k: float = clampf(1.0 / maxf(n.dot(Vector2(-d_out.y, d_out.x)), 0.5), 1.0, 2.0)
		out.append(pts[i] + n * d * k)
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
