class_name RaidHoloKeep
extends RefCounted
## RV5 (A-211): which buildings of the live procgen city get a stop-coloured outline on the raid planning board (the v3
## keep rule, RECIPE.md v3 "Keep rule", on the city's own prisms). Pure and deterministic: ties by distance, then building
## key, then prism index (rule 7). A building is the prisms sharing a `key` (its massing parts); its footprint distance is
## the nearest of its parts' polygons (0 inside).
##   1. Stop buildings: every building within `keep_stop_lots` of the stop's road point; if that is fewer than `keep_min_n`
##      or under `keep_min_area_lots2` of footprint, the next nearest within `keep_reach_lots`, up to `keep_max_n` in all.
##   2. Cell buildings: each legal cell keeps its one nearest building within `keep_cell_lots`, in its stop's colour.
## Numbers: RaidHoloLook. View only.


## The kept prisms by colour: [{prisms: PackedInt32Array (sorted), color: Color}], one entry per stop then one for the
## cells. `stops` = [{at: Vector2 (world X/Z, the stop's road point), color: Color}] in draw order (the last wins where two
## stops keep the same building); `cells` = world X/Z centres of the active stop's legal cells, kept in `cell_color`.
static func groups(prisms: Array[Dictionary], stops: Array[Dictionary], cells: PackedVector2Array, cell_color: Color,
		lot_bu: float, look: RaidHoloLook) -> Array[Dictionary]:
	var reach: float = maxf(look.keep_reach_lots, look.keep_cell_lots) * lot_bu
	var owner: Dictionary = {}  # prism -> colour (later stops overwrite: the active stop is passed last)
	for s: Dictionary in stops:
		var at: Vector2 = s["at"]
		var near: Array = _buildings_near(prisms, at, reach + lot_bu * 2.0)
		var kept: Array = []
		var area: float = 0.0
		for b: Array in near:
			if float(b[0]) <= look.keep_stop_lots * lot_bu:
				kept.append(b)
				area += float(b[3])
		if kept.size() < look.keep_min_n or area < look.keep_min_area_lots2 * lot_bu * lot_bu:
			for b2: Array in near:
				if kept.size() >= look.keep_max_n:
					break
				if float(b2[0]) <= look.keep_reach_lots * lot_bu and not kept.has(b2):
					kept.append(b2)
		for b3: Array in kept:
			for n: int in b3[2]:
				owner[n] = s["color"]
	for c: Vector2 in cells:
		var nb: Array = _buildings_near(prisms, c, look.keep_cell_lots * lot_bu + lot_bu * 2.0)
		if not nb.is_empty() and float(nb[0][0]) <= look.keep_cell_lots * lot_bu:
			for n2: int in nb[0][2]:
				if not owner.has(n2):
					owner[n2] = cell_color
	# one group per colour, in a fixed order (colour channels), prisms sorted
	var by: Dictionary = {}
	var ids: Array = owner.keys()
	IdSort.sort_ids(ids)
	for n3: int in ids:
		var col: Color = owner[n3]
		var k: String = col.to_html()
		if not by.has(k):
			by[k] = {"prisms": PackedInt32Array(), "color": col}
		var pa: PackedInt32Array = by[k]["prisms"]
		pa.append(n3)
		by[k]["prisms"] = pa
	var keys: Array = by.keys()
	IdSort.sort_ids(keys)
	var out: Array[Dictionary] = []
	for k2: String in keys:
		out.append(by[k2])
	return out


## The buildings with a part centred within `r` (+ its own size) of `p`, nearest first: [[dist, key, prisms, area]], the
## distance from `p` to the nearest part's footprint (0 inside), ties by key then first prism.
static func _buildings_near(prisms: Array[Dictionary], p: Vector2, r: float) -> Array:
	var by_key: Dictionary = {}
	for n in prisms.size():
		var pr: Dictionary = prisms[n]
		var poly: PackedVector2Array = pr["poly"]
		if poly.size() < 3:
			continue
		var c: Vector2 = _centre(poly)
		var ext: float = 0.0
		for q in poly:
			ext = maxf(ext, q.distance_to(c))
		if c.distance_to(p) > r + ext:
			continue
		var d: float = poly_dist(poly, p)
		var key: int = int(pr.get("key", -1 - n))
		var a: float = absf(_area(poly))
		if by_key.has(key):
			var e: Array = by_key[key]
			e[0] = minf(float(e[0]), d)
			(e[2] as Array).append(n)
			e[3] = float(e[3]) + a
		else:
			by_key[key] = [d, key, [n], a]
	var out: Array = by_key.values()
	out.sort_custom(func(x: Array, y: Array) -> bool:
		if not is_equal_approx(float(x[0]), float(y[0])):
			return float(x[0]) < float(y[0])
		return int(x[1]) < int(y[1]))
	return out


## Distance from `p` to polygon `poly` (0 when inside).
static func poly_dist(poly: PackedVector2Array, p: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 0.0
	var d: float = INF
	for i in poly.size():
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
		d = minf(d, q.distance_to(p))
	return d


static func _centre(poly: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for q in poly:
		c += q
	return c / float(poly.size())


static func _area(poly: PackedVector2Array) -> float:
	var a: float = 0.0
	for i in poly.size():
		var j: int = (i + 1) % poly.size()
		a += poly[i].x * poly[j].y - poly[j].x * poly[i].y
	return a * 0.5
