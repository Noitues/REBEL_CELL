class_name CityA2Corridors
extends RefCounted
## City layout P0 rule 1: the drawn highway, rail, wall and ramp polylines of a plan in LOT coordinates, and the lots within
## `city_a2_corridor_m` metres of them (lot squares, so a building lot is cleared when any of its square is that close).
## Seed-independent (the A2 plan is fixed), so the lot sets are cached per raster and config. Pure.

static var _cache: Dictionary = {}
static var _mutex: Mutex = Mutex.new()


## The corridor polylines of `plan`: Array of {"class": &"highway"|&"rail"|&"wall"|&"ramp", "id": StringName,
## "points": PackedVector2Array (lots)}. Tunnel stretches of rails (and of highways when the view hides them) and wall gate
## gaps are left out, as the view leaves them out (a gate gap is a `highway` stretch while the view draws the wall routes as decks).
## Empty without A2 or terrain.
static func polylines(plan: CityPlan, vcfg: CityConfig) -> Array:
	var out: Array = []
	var ras: CityA2Raster = plan.a2
	if ras == null:
		return out
	for rd: Dictionary in ras.a2.roads:
		if rd["class"] in [&"ring", &"motorway", &"truck"]:
			var tun: Array[PackedVector2Array] = rd["tunnels"]
			if vcfg.a2_highway_tunnels_drawn:
				tun = [] as Array[PackedVector2Array]
			out.append_array(_split(ras, &"highway", rd["id"], rd["polyline"], tun, vcfg.a2_tunnel_tol_m))
	for rl: Dictionary in ras.a2.rails:
		out.append_array(_split(ras, &"rail", rl["id"], rl["polyline"], rl["tunnels"], vcfg.a2_tunnel_tol_m))
	var wids: Array = ras.a2.walls.keys()
	IdSort.sort_ids(wids)
	for id: StringName in wids:
		if id == &"solace":
			continue  # round 35: the Solace HQ ring is removed
		var w: Dictionary = ras.a2.walls[id]
		var pl: PackedVector2Array = w["wall"]
		for k in pl.size():
			var a := pl[k]
			var b := pl[(k + 1) % pl.size()]
			var open := false
			for gt in w["gates"]:
				if (gt as Vector2).distance_to((a + b) * 0.5) <= vcfg.a2_gate_gap_m:
					open = true
					break
			var seg := PackedVector2Array([ras.lot_of(a), ras.lot_of(b)])
			if not open:
				out.append({"class": &"wall", "id": id, "points": seg})
			elif vcfg.a2_walls_draw:
				# DENSE3: the wall's gate gap carries no wall but the view still draws its truck deck over it (the wall routes are drawn as
				# highways), so the gap is cleared like a highway (the wall's own clearance is only the wall's width now).
				out.append({"class": &"highway", "id": id, "points": seg})
	if plan.terrain != null:
		for rp: PackedVector2Array in CityA2Features.ramp_polylines(vcfg, plan):
			out.append({"class": &"ramp", "id": &"view", "points": lot_points(ras, rp)})
	return out


static func lot_points(ras: CityA2Raster, pl: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pl:
		out.append(ras.lot_of(p))
	return out


## Splits polyline `pl` (metres) into the stretches outside `tunnels` as lot-space corridor records.
static func _split(ras: CityA2Raster, cls: StringName, id: StringName, pl: PackedVector2Array, tunnels: Array, tol: float) -> Array:
	var out: Array = []
	var cur := PackedVector2Array()
	for k in pl.size() - 1:
		var hidden := not tunnels.is_empty() and CityA2Features._in_tunnel(pl[k], pl[k + 1], tunnels, tol)
		if hidden:
			if cur.size() >= 2:
				out.append({"class": cls, "id": id, "points": cur})
			cur = PackedVector2Array()
			continue
		if cur.is_empty():
			cur.append(ras.lot_of(pl[k]))
		cur.append(ras.lot_of(pl[k + 1]))
	if cur.size() >= 2:
		out.append({"class": cls, "id": id, "points": cur})
	return out


## Distance (lots) from segment a-b to the square [x0, x0+1] x [y0, y0+1]; 0 when they touch.
static func seg_square_dist(a: Vector2, b: Vector2, x0: int, y0: int) -> float:
	var fx := float(x0)
	var fy := float(y0)
	var sq := Rect2(fx, fy, 1.0, 1.0)
	if sq.has_point(a) or sq.has_point(b):
		return 0.0
	var c: Array[Vector2] = [Vector2(fx, fy), Vector2(fx + 1.0, fy), Vector2(fx + 1.0, fy + 1.0), Vector2(fx, fy + 1.0)]
	for k in 4:
		if Geometry2D.segment_intersects_segment(a, b, c[k], c[(k + 1) % 4]) != null:
			return 0.0
	var best := INF
	for p: Vector2 in [a, b]:
		var dx := maxf(maxf(fx - p.x, 0.0), p.x - (fx + 1.0))
		var dy := maxf(maxf(fy - p.y, 0.0), p.y - (fy + 1.0))
		best = minf(best, sqrt(dx * dx + dy * dy))
	for q in c:
		best = minf(best, Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q))
	return best


## The lots (Vector2i -> true) whose square lies within the class's `city_a2_corridor_m` metres of a polyline of that class,
## inside `rect`. {} when the rule is off (`city_a2_corridor_m` empty). Cached per raster, config and rect.
static func lot_set(plan: CityPlan, cfg: CampaignConfigData, vcfg: CityConfig, rect: Rect2i) -> Dictionary:
	var out := {}
	if cfg.city_a2_corridor_m.is_empty() or plan.a2 == null:
		return out
	var key := "%s|%s|%s|%s" % [cfg.resource_path, rect, plan.a2.rect, cfg.city_a2_corridor_m]
	_mutex.lock()
	var hit: Variant = _cache.get(key)
	_mutex.unlock()
	if hit != null:
		return hit
	var mpl := plan.a2.metres_per_lot
	for cor: Dictionary in polylines(plan, vcfg):
		var cls: StringName = cor["class"]
		if not cfg.city_a2_corridor_m.has(cls):
			continue
		var clr := float(cfg.city_a2_corridor_m[cls]) / mpl
		var pts: PackedVector2Array = cor["points"]
		for s in pts.size() - 1:
			var a := pts[s]
			var b := pts[s + 1]
			for j in range(floori(minf(a.y, b.y) - clr), floori(maxf(a.y, b.y) + clr) + 1):
				for i in range(floori(minf(a.x, b.x) - clr), floori(maxf(a.x, b.x) + clr) + 1):
					var l := Vector2i(i, j)
					if rect.has_point(l) and not out.has(l) and seg_square_dist(a, b, i, j) < clr:
						out[l] = true
	_mutex.lock()
	_cache[key] = out
	_mutex.unlock()
	return out


## COV1 (designer 2026-11-23, coverage-first city): every corridor polyline segment of a class with a `city_a2_corridor_m` clearance as
## [a: Vector2, b: Vector2, r: float] in lots (r = the clearance / metres per lot), in polyline order: the corridor's own footprint, which
## CityParcels clears instead of the whole lots it touches.
static func capsules(plan: CityPlan, cfg: CampaignConfigData, vcfg: CityConfig) -> Array:
	var out: Array = []
	if cfg.city_a2_corridor_m.is_empty() or plan.a2 == null:
		return out
	var mpl := plan.a2.metres_per_lot
	for cor: Dictionary in polylines(plan, vcfg):
		var cls: StringName = cor["class"]
		if not cfg.city_a2_corridor_m.has(cls):
			continue
		var r := float(cfg.city_a2_corridor_m[cls]) / mpl
		var pts: PackedVector2Array = cor["points"]
		for s in pts.size() - 1:
			out.append([pts[s], pts[s + 1], r])
	return out


## Lot -> corridor class of every lot inside `rect` whose square lies within its class's `city_a2_corridor_m` of a polyline (the first
## class in polyline order wins): `lot_set` by class.
static func lot_classes(plan: CityPlan, cfg: CampaignConfigData, vcfg: CityConfig, rect: Rect2i) -> Dictionary:
	var out := {}
	if cfg.city_a2_corridor_m.is_empty() or plan.a2 == null:
		return out
	var mpl := plan.a2.metres_per_lot
	for cor: Dictionary in polylines(plan, vcfg):
		var cls: StringName = cor["class"]
		if not cfg.city_a2_corridor_m.has(cls):
			continue
		var clr := float(cfg.city_a2_corridor_m[cls]) / mpl
		var pts: PackedVector2Array = cor["points"]
		for s in pts.size() - 1:
			var a := pts[s]
			var b := pts[s + 1]
			for j in range(floori(minf(a.y, b.y) - clr), floori(maxf(a.y, b.y) + clr) + 1):
				for i in range(floori(minf(a.x, b.x) - clr), floori(maxf(a.x, b.x) + clr) + 1):
					var l := Vector2i(i, j)
					if rect.has_point(l) and not out.has(l) and seg_square_dist(a, b, i, j) < clr:
						out[l] = cls
	return out


## True when lot `l` is in the dense zone: an A2 district's land (not Sprawl) more than `depth` lots inland. The one definition the
## builder's fill and the lint's `dense` mask share.
static func is_dense(ras: CityA2Raster, l: Vector2i, depth: float) -> bool:
	return ras.territory(l.x, l.y) != &"" and not ras.is_water(l.x, l.y) and ras.depth_at(l.x + 0.5, l.y + 0.5) > depth


## The kind of an open lot (no building, no street): a park strip in the dense zone when `city_a2_fill_depth` is on, else bare.
static func open_kind(plan: CityPlan, cfg: CampaignConfigData, l: Vector2i) -> int:
	if cfg.city_a2_fill_depth > 0.0 and is_dense(plan.a2, l, cfg.city_a2_fill_depth):
		return CityA2Builder.K_PARK
	return CityA2Builder.K_BARE


## The lots under both ends of every interchange ramp (the plan's own and the view's), inside `rect`, in plan order, no repeats.
static func ramp_ends(plan: CityPlan, vcfg: CityConfig, rect: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if plan.a2 == null:
		return out
	var ras: CityA2Raster = plan.a2
	var ends: Array[Vector2] = []
	for ix: Dictionary in ras.a2.interchanges:
		for rp: PackedVector2Array in ix["ramps"]:
			if rp.size() >= 2:
				ends.append(ras.lot_of(rp[0]))
				ends.append(ras.lot_of(rp[rp.size() - 1]))
	for cor: Dictionary in polylines(plan, vcfg):
		if cor["class"] == &"ramp":
			var pts: PackedVector2Array = cor["points"]
			ends.append(pts[0])
			ends.append(pts[pts.size() - 1])
	for p in ends:
		var l := Vector2i(floori(p.x), floori(p.y))
		if rect.has_point(l) and not out.has(l):
			out.append(l)
	return out


## The lots of the plan's stations (rail, metro, hub, freight) inside `rect`, in plan order.
static func station_lots(plan: CityPlan, rect: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if plan.a2 == null:
		return out
	for st: Dictionary in plan.a2.a2.stations:
		var l := Vector2i(plan.a2.lot_of(st["position"]).floor())
		if rect.has_point(l) and not out.has(l):
			out.append(l)
	return out


## Forgets the cached sets (tests).
static func forget() -> void:
	_mutex.lock()
	_cache.clear()
	_mutex.unlock()
