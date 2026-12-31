class_name CityInterchangeKit
extends RefCounted
## G1 round 10: visual interchanges where two elevated highways meet. Pure geometry in A2 metres (no nodes, no RNG): the same plan always gives the same ramps.
## Every crossing of two highway polylines (or an end that comes within `snap_m` of another highway: a T) gets up to four turn ramps, one per quadrant between the two roads. A ramp leaves one
## deck `reach_m` short of the crossing, heading toward it, and curves (a cubic Bezier tangent to both decks) onto the other deck `reach_m` past it, so it joins deck to deck. Its height blends from
## the first road's deck to the second's. A quadrant whose roads do not run that far (a T end, a tunnel) gets no ramp. The two roads keep their own decks (the lower one passes under the higher).

const CURVE_SAMPLES := 20
## How long the Bezier handles are, as a share of the reach.
const HANDLE := 0.45


## The crossings of `roads` ({"id": StringName, "pl": PackedVector2Array (m), "closed": bool, "lift": float, "tunnels": Array}): {"a", "b" road indices (a < b), "x" (m), "sa", "sb" segment indices, "end_a" / "end_b": the road
## ends here (a T; -1 none, 0 start, 1 end)}. Roads with a lift under `min_lift` are not highways. Sorted by (a, b, x) so nothing depends on dictionary order.
static func crossings(roads: Array, min_lift: float, snap_m: float, merge_m: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in roads.size():
		var ra: Dictionary = roads[i]
		if float(ra["lift"]) < min_lift:
			continue
		for j in range(i + 1, roads.size()):
			var rb: Dictionary = roads[j]
			if float(rb["lift"]) < min_lift:
				continue
			var found: Array[Dictionary] = []
			var pa: PackedVector2Array = ra["pl"]
			var pb: PackedVector2Array = rb["pl"]
			for p in pa.size() - 1:
				for q in pb.size() - 1:
					var x: Variant = Geometry2D.segment_intersects_segment(pa[p], pa[p + 1], pb[q], pb[q + 1])
					if x != null and not _near(found, x as Vector2, merge_m):
						found.append({"a": i, "b": j, "x": x, "sa": p, "sb": q, "end_a": -1, "end_b": -1})
			if found.is_empty():
				# A road that ends just short of the other joins it as a T.
				for end_pair: Array in [[i, j, 0], [i, j, 1], [j, i, 0], [j, i, 1]]:
					var from_i: int = end_pair[0]
					var to_i: int = end_pair[1]
					var which: int = end_pair[2]
					var fr: Dictionary = roads[from_i]
					if bool(fr["closed"]):
						continue
					var fp: PackedVector2Array = fr["pl"]
					var tp: PackedVector2Array = roads[to_i]["pl"]
					var e: Vector2 = fp[0] if which == 0 else fp[fp.size() - 1]
					var best := INF
					var bq := 0
					var bx := Vector2.ZERO
					for q in tp.size() - 1:
						var c := Geometry2D.get_closest_point_to_segment(e, tp[q], tp[q + 1])
						if c.distance_to(e) < best:
							best = c.distance_to(e)
							bq = q
							bx = c
					if best <= snap_m:
						var rec := {"a": i, "b": j, "x": bx, "sa": 0, "sb": 0, "end_a": -1, "end_b": -1}
						var seg_end := 0 if which == 0 else fp.size() - 2
						if from_i == i:
							rec["sa"] = seg_end
							rec["sb"] = bq
							rec["end_a"] = which
						else:
							rec["sb"] = seg_end
							rec["sa"] = bq
							rec["end_b"] = which
						found.append(rec)
						break
			out.append_array(found)
	out.sort_custom(func(m: Dictionary, n: Dictionary) -> bool:
		if m["a"] != n["a"]:
			return m["a"] < n["a"]
		if m["b"] != n["b"]:
			return m["b"] < n["b"]
		var mx: Vector2 = m["x"]
		var nx: Vector2 = n["x"]
		return mx.x < nx.x or (mx.x == nx.x and mx.y < nx.y))
	return out


static func _near(found: Array[Dictionary], x: Vector2, d: float) -> bool:
	for f in found:
		if (f["x"] as Vector2).distance_to(x) < d:
			return true
	return false


## The point `dist` metres from `start` (on segment `seg`) walking along `pl` in direction `sign` (+1 up the indices, -1 down; a closed polyline wraps). Returns {"p", "dir" (travel direction),
## "got" (the distance actually walked; under `dist` at an open end)}.
static func walk(pl: PackedVector2Array, closed: bool, seg: int, start: Vector2, sign: int, dist: float) -> Dictionary:
	var segs := pl.size() - 1
	var cur := start
	var s := seg
	var left := dist
	var dir := (pl[seg + 1] - pl[seg]).normalized() * float(sign)
	var guard := 0
	while guard < segs * 2 + 4:
		guard += 1
		var a := pl[s]
		var b := pl[s + 1]
		var target := b if sign > 0 else a
		dir = (b - a).normalized() * float(sign)
		var d := cur.distance_to(target)
		if d >= left:
			return {"p": cur + dir * left, "dir": dir, "got": dist}
		left -= d
		cur = target
		s += sign
		if s < 0 or s >= segs:
			if not closed:
				return {"p": cur, "dir": dir, "got": dist - left}
			s = (s + segs) % segs
	return {"p": cur, "dir": dir, "got": dist - left}


## The ramps of one crossing as {"points": PackedVector2Array (m, first on road a, last on road b), "from": road index, "to": road index}. `reach_m` is the distance from the crossing to the deck joins,
## `min_sin` the smallest sine of the angle between the roads that still gets ramps (near-parallel roads get none), `tunnel_tol_m` how close a join may come to a tunnel.
static func ramps(roads: Array, cr: Dictionary, reach_m: float, min_sin: float, tunnel_tol_m: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ra: Dictionary = roads[cr["a"]]
	var rb: Dictionary = roads[cr["b"]]
	var pa: PackedVector2Array = ra["pl"]
	var pb: PackedVector2Array = rb["pl"]
	var x: Vector2 = cr["x"]
	var sa: int = cr["sa"]
	var sb: int = cr["sb"]
	var da := (pa[sa + 1] - pa[sa]).normalized()
	var db := (pb[sb + 1] - pb[sb]).normalized()
	if absf(da.cross(db)) < min_sin:
		return out
	var start_a: Vector2 = x
	var start_b: Vector2 = x
	if int(cr["end_a"]) >= 0:
		start_a = pa[0] if int(cr["end_a"]) == 0 else pa[pa.size() - 1]
	if int(cr["end_b"]) >= 0:
		start_b = pb[0] if int(cr["end_b"]) == 0 else pb[pb.size() - 1]
	for sgn_a in [1, -1]:
		for sgn_b in [1, -1]:
			# A T end only runs away from the other road: its other side does not exist.
			var wa := walk(pa, bool(ra["closed"]), sa, start_a, sgn_a, reach_m)
			var wb := walk(pb, bool(rb["closed"]), sb, start_b, sgn_b, reach_m)
			if float(wa["got"]) < reach_m * 0.98 or float(wb["got"]) < reach_m * 0.98:
				continue
			var qa: Vector2 = wa["p"]
			var qb: Vector2 = wb["p"]
			if _in_tunnel(qa, ra["tunnels"], tunnel_tol_m) or _in_tunnel(qb, rb["tunnels"], tunnel_tol_m):
				continue
			var k := reach_m * HANDLE
			var p1: Vector2 = qa - (wa["dir"] as Vector2) * k
			var p2: Vector2 = qb - (wb["dir"] as Vector2) * k
			var pts := PackedVector2Array()
			for s in CURVE_SAMPLES + 1:
				var t := float(s) / float(CURVE_SAMPLES)
				var u := 1.0 - t
				pts.append(qa * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + qb * (t * t * t))
			out.append({"points": pts, "from": int(cr["a"]), "to": int(cr["b"])})
	return out


static func _in_tunnel(p: Vector2, tunnels: Array, tol: float) -> bool:
	for t: PackedVector2Array in tunnels:
		for k in t.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, t[k], t[k + 1]).distance_to(p) <= tol:
				return true
	return false


## Every ramp of `roads`, in the sorted crossing order: the plan's whole interchange set.
static func all_ramps(roads: Array, min_lift: float, reach_m: float, min_sin: float, snap_m: float, tunnel_tol_m: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cr in crossings(roads, min_lift, snap_m, reach_m * 0.5):
		out.append_array(ramps(roads, cr, reach_m, min_sin, tunnel_tol_m))
	return out


## The deck height (BU over the ground) at parameter `t` (0..1) of a ramp that goes from `lift_a` to `lift_b`: level at both ends, a smooth blend between.
static func lift_at(lift_a: float, lift_b: float, t: float) -> float:
	var s := clampf(t, 0.0, 1.0)
	return lerpf(lift_a, lift_b, s * s * (3.0 - 2.0 * s))
