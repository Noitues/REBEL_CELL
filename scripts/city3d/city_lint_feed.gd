class_name CityLintFeed
extends RefCounted
## Reads a city seed's layout (CityPlan, CityA2Builder.lots_for, the A2 plan's polylines, the view's skip-list rules) and
## turns it into the plain-data `inputs` CityLint.run takes. Read-only: it changes nothing. Heights are in BU
## (the lots are built with px_per_bu = 1).

const DENSE_MIN_DEPTH := 2.0
const SAMPLE_STEP_LOTS := 0.5


## The lint inputs of `city_seed`, or {} for a plan without A2. `with_view`: also build the city model to size the view's
## skip lists (slower).
static func inputs(city_seed: int, with_view: bool = true) -> Dictionary:
	var plan := CityPlan.for_seed(city_seed)
	if plan.a2 == null:
		return {}
	var vcfg: CityConfig = CityView3D.CONFIG
	var cfg := CityPlan.plan_config()
	var ras: CityA2Raster = plan.a2
	var lots := CityA2Builder.lots_for(plan, cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)
	var R: Rect2i = lots["rect"]
	var n := R.size.x * R.size.y
	var water := PackedByteArray()
	var park := PackedByteArray()
	var road := PackedByteArray()
	var dense := PackedByteArray()
	var ring := PackedByteArray()
	for a: PackedByteArray in [water, park, road, dense, ring]:
		a.resize(n)
	for k in n:
		var i := R.position.x + k % R.size.x
		var j := R.position.y + k / R.size.x
		var ix := ras.index(i, j)
		water[k] = ras.water[ix]
		park[k] = 1 if ras.is_park(i, j) else 0
		road[k] = ras.road[ix]
		if ras.territory(i, j) != &"" and ras.water[ix] == 0 and ras.depth_at(i + 0.5, j + 0.5) > DENSE_MIN_DEPTH:
			dense[k] = 1
		if plan.terrain != null and plan.terrain.outside_ring(i + 0.5, j + 0.5) <= 0.0:
			ring[k] = 1
	var cells: Array = []
	for c: Dictionary in lots["cells"]:
		var top := 0.0
		for e: Dictionary in c["extrusions"]:
			top = maxf(top, float(e["z0"]) + float(e["h"]))
		cells.append({"cell": c["cell"], "h": top})
	var out := {"rect": R, "kind": lots["kind"], "water": water, "park": park, "road": road, "dense": dense, "in_ring": ring,
		"cells": cells, "sites": plan.a2_sites, "bridge_lots": _bridge_lots(plan, R), "corridors": _corridors(plan, vcfg),
		"ramps": [], "interchanges": [], "skip_lots": {}}
	var ramps: Array = []
	for rp: PackedVector2Array in CityA2Features.ramp_polylines(vcfg, plan):
		if rp.size() >= 2:
			ramps.append({"id": &"view", "src": "view", "a": ras.lot_of(rp[0]), "b": ras.lot_of(rp[rp.size() - 1])})
	var ixs: Array = []
	for ix: Dictionary in ras.a2.interchanges:
		ixs.append({"id": ix["id"], "at": ras.lot_of(ix["position"])})
		for rp: PackedVector2Array in ix["ramps"]:
			if rp.size() >= 2:
				ramps.append({"id": ix["id"], "src": "plan", "a": ras.lot_of(rp[0]), "b": ras.lot_of(rp[rp.size() - 1])})
	out["ramps"] = ramps
	out["interchanges"] = ixs
	if with_view:
		out["skip_lots"] = _skip_lots(plan, vcfg, city_seed)
	return out


## Lots (with their 8 neighbours) under an A2 road's declared bridge polylines.
static func _bridge_lots(plan: CityPlan, R: Rect2i) -> Dictionary:
	var out := {}
	var ras: CityA2Raster = plan.a2
	for rd: Dictionary in ras.a2.roads:
		for pl: PackedVector2Array in rd["bridges"]:
			var pts := _lot_points(ras, pl)
			for s in pts.size() - 1:
				var steps := maxi(int(ceil(pts[s].distance_to(pts[s + 1]) / SAMPLE_STEP_LOTS)), 1)
				for t in steps + 1:
					var p := pts[s].lerp(pts[s + 1], float(t) / steps)
					for dj in range(-1, 2):
						for di in range(-1, 2):
							var l := Vector2i(floori(p.x) + di, floori(p.y) + dj)
							if R.has_point(l):
								out[l] = true
	return out


static func _lot_points(ras: CityA2Raster, pl: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pl:
		out.append(ras.lot_of(p))
	return out


## The highway, rail, wall and view-ramp polylines in lot coordinates (tunnel stretches of rails and gate gaps of walls left out).
static func _corridors(plan: CityPlan, vcfg: CityConfig) -> Array:
	var ras: CityA2Raster = plan.a2
	var out: Array = []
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
			continue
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
			if not open:
				out.append({"class": &"wall", "id": id, "points": PackedVector2Array([ras.lot_of(a), ras.lot_of(b)])})
	for rp: PackedVector2Array in CityA2Features.ramp_polylines(vcfg, plan):
		out.append({"class": &"ramp", "id": &"view", "points": _lot_points(ras, rp)})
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


## The view's skip lists as the view builds them (CityView3D._build_wall_skip, pocket_lots): name -> lots.
static func _skip_lots(plan: CityPlan, vcfg: CityConfig, city_seed: int) -> Dictionary:
	var m := CityModel.build(vcfg, city_seed)
	var out := {}
	var ws: Array[Vector2i] = []
	if vcfg.a2_walls_draw or vcfg.a2_rails_draw:
		var hit := {}
		for k in CityA2Features.wall_clash(vcfg, CityA2Features.wall_segments(vcfg, plan), m.prisms):
			hit[int(k)] = true
		if vcfg.a2_rails_draw:
			for k in CityA2Features.wall_clash(vcfg, CityA2Features.rail_segments(vcfg, plan), m.prisms, 1.0, vcfg.a2_rail_under_half_bu + 2.5):
				hit[int(k)] = true
		var ks: Array = hit.keys()
		ks.sort()
		for k: int in ks:
			ws.append((m.prisms[k]["cell"] as Rect2i).position)
	out["wall_skip"] = ws
	var pk: Array[Vector2i] = []
	for p in CitySolacePockets.select(vcfg, m):
		pk.append(p["lot"])
	out["pocket_lots"] = pk
	return out
