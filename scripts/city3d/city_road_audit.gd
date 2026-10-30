class_name CityRoadAudit
extends RefCounted
## G1 round 37 (CITY_GEN_EVAL rule 16): one road-geometry source. The elevated decks, the plan's own interchange ramps and the view-invented ramps are checked against the same raster the lot builder uses (`CityA2Raster.road`, `park`, water).
## Pure and read-only: it never edits plan data. A ramp end must land on a road lot (never a park, the water or, when `built` is given, a building); a deck's centre line must stay within `cfg.road_deck_offset_bu` of the centre of the nearest lot of its own road.

## The lot of A2 point `m` (metres) in `ras`.
static func lot_at(ras: CityA2Raster, m: Vector2) -> Vector2i:
	var l := ras.lot_of(m)
	return Vector2i(floori(l.x), floori(l.y))


## True when `l` is a road lot of the raster, not a park and not water.
static func is_road_lot(ras: CityA2Raster, l: Vector2i) -> bool:
	if not ras.rect.has_point(l):
		return false
	var k := ras.index(l.x, l.y)
	return ras.road[k] > 0 and ras.park[k] == 0 and ras.water[k] == 0


## The offenders of the ramp polylines `ramps` (A2 metres): "park", "water", "off_road", "building" per end lot. `built` (lot -> true, optional) catches ends on a building.
static func audit_ramp_ends(ras: CityA2Raster, ramps: Array, built: Dictionary = {}) -> Array[String]:
	var bad: Array[String] = []
	for pl_v: Variant in ramps:
		var pl: PackedVector2Array = pl_v
		if pl.size() < 2:
			continue
		for m: Vector2 in [pl[0], pl[pl.size() - 1]]:
			var l := lot_at(ras, m)
			if not ras.rect.has_point(l):
				bad.append("ramp_end:outside")
				continue
			var k := ras.index(l.x, l.y)
			if ras.park[k] != 0:
				bad.append("ramp_end:park")
			elif ras.water[k] != 0:
				bad.append("ramp_end:water")
			elif ras.road[k] == 0:
				bad.append("ramp_end:off_road")
			elif built.has(l):
				bad.append("ramp_end:building")
	return bad


## True when the plan ramp `pl` may be drawn: both ends on road lots. It is dropped as a duplicate when any of its vertices lies within `dedup_m` metres of a vertex of an already drawn ramp in `drawn` (the view-invented crossings).
static func plan_ramp_ok(ras: CityA2Raster, pl: PackedVector2Array, drawn: Array, dedup_m: float) -> bool:
	if pl.size() < 2 or not is_road_lot(ras, lot_at(ras, pl[0])) or not is_road_lot(ras, lot_at(ras, pl[pl.size() - 1])):
		return false
	for d_v: Variant in drawn:
		var d: PackedVector2Array = d_v
		for a in pl:
			for b in d:
				if a.distance_to(b) <= dedup_m:
					return false
	return true


## The deck-to-raster centre offsets (BU) of every elevated highway: for each polyline vertex inside the raster, the distance to the centre of the nearest lot of that road. Returns {"max", "mean", "n"}.
static func deck_offsets(cfg: CityConfig, plan: CityPlan) -> Dictionary:
	var ras: CityA2Raster = plan.a2
	var worst := 0.0
	var sum := 0.0
	var n := 0
	if ras == null or ras.a2 == null:
		return {"max": 0.0, "mean": 0.0, "n": 0}
	for r: Dictionary in ras.a2.roads:
		if not (r["class"] in [&"ring", &"motorway", &"truck"]) or not ras.road_lots.has(r["id"]):
			continue
		var lots: Array = ras.road_lots[r["id"]]
		if lots.is_empty():
			continue
		for m: Vector2 in r["polyline"]:
			var l := ras.lot_of(m)
			if not ras.rect.has_point(Vector2i(floori(l.x), floori(l.y))):
				continue
			var best := INF
			for lv: Vector2i in lots:
				best = minf(best, l.distance_to(Vector2(lv) + Vector2(0.5, 0.5)))
			worst = maxf(worst, best * cfg.lot_bu)
			sum += best * cfg.lot_bu
			n += 1
	return {"max": worst, "mean": sum / float(maxi(n, 1)), "n": n}


## The sizes of every view skip list that hides layout (CITY_GEN_EVAL rule 21), computed the way the view builds them: {"wall_skip", "pockets"}. `_in_cleared` (the landmarks' cleared rects) needs the live view and is not in here.
static func skip_sizes(cfg: CityConfig, m: CityModel) -> Dictionary:
	var plan := CityPlan.for_seed(m.city_seed)
	var skip := {}
	if cfg.a2_walls_draw or cfg.a2_rails_draw:
		for n in CityA2Features.wall_clash(cfg, CityA2Features.wall_segments(cfg, plan), m.prisms):
			skip[int(n)] = true
		if cfg.a2_rails_draw:
			for n in CityA2Features.wall_clash(cfg, CityA2Features.rail_segments(cfg, plan), m.prisms, 1.0, cfg.a2_rail_under_half_bu + 2.5):
				skip[int(n)] = true
	var pockets := 0
	if cfg.pocket_park_count > 0 and m.terrain != null:
		pockets = CitySolacePockets.select(cfg, m).size()
	return {"wall_skip": skip.size(), "pockets": pockets}


## Round 42 (ART CALL 43): the 3D clearance audit. For every highway deck (ring, motorway, truck road and the wall routes drawn as highways), samples the deck centre line every `step_bu` BU and returns the buildings whose footprint contains the sample's xz and whose top is above the deck's underside (`deck_y - cfg.deck_thick_bu`): [{"prism": index, "key", "x", "z", "deck_y", "top", "road"}]. Pure and read-only.
static func deck_clearance(cfg: CityConfig, plan: CityPlan, prisms: Array[Dictionary], step_bu: float = 3.0, margin: float = 0.0, side_bu: float = 0.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if plan.a2 == null or plan.terrain == null:
		return out
	var ctx := CityA2Features._Ctx.new(cfg, plan)
	# Prism footprints in a coarse grid of lot cells for a fast lookup.
	var grid := {}
	for n in prisms.size():
		var poly: PackedVector2Array = prisms[n]["poly"]
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
		for gx in range(floori(lo.x / 24.0), floori(hi.x / 24.0) + 1):
			for gy in range(floori(lo.y / 24.0), floori(hi.y / 24.0) + 1):
				var k := Vector2i(gx, gy)
				if not grid.has(k):
					grid[k] = []
				(grid[k] as Array).append(n)
	var roads: Array = CityA2Features.highway_roads(ctx).duplicate()
	if cfg.a2_walls_draw:
		for wid: StringName in plan.a2.a2.walls:
			if wid != &"solace":
				roads.append({"id": wid, "pl": plan.a2.a2.walls[wid]["wall"], "lift": cfg.a2_wall_hwy_lift, "cls": &"truck"})
	for r: Dictionary in roads:
		var pl: PackedVector2Array = r["pl"]
		var lift: float = r["lift"]
		var half := maxf(float(cfg.a2_road_width.get(r["cls"], 5.0)) * 0.5, cfg.a2_road_min_half_bu)
		for k in pl.size() - 1:
			var a := pl[k]
			var b := pl[k + 1]
			var seg := ctx.bu(a.distance_to(b))
			var steps := maxi(int(seg / step_bu), 1)
			var dir := (b - a).normalized()
			var nrm := Vector2(-dir.y, dir.x)
			for s in steps + 1:
				for off_k in [-1.0 - side_bu / half, -1.0, 0.0, 1.0, 1.0 + side_bu / half]:
					var m := a.lerp(b, float(s) / float(steps)) + nrm * ctx.metres(half * off_k)
					var w := ctx.at(m, lift)
					var gk := Vector2i(floori(w.x / 24.0), floori(w.z / 24.0))
					if not grid.has(gk):
						continue
					for n: int in grid[gk]:
						var pr := prisms[n]
						var top := float(pr["y0"]) + float(pr["h"])
						if top <= w.y - cfg.deck_thick_bu + margin:
							continue
						if Geometry2D.is_point_in_polygon(Vector2(w.x, w.z), pr["poly"]):
							out.append({"prism": n, "key": int(pr["key"]), "x": w.x, "z": w.z, "deck_y": w.y, "top": top, "road": r["id"]})
	return out
