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
	var lawn := PackedByteArray()
	for a: PackedByteArray in [water, park, road, dense, ring, lawn]:
		a.resize(n)
	for k in n:
		var i := R.position.x + k % R.size.x
		var j := R.position.y + k / R.size.x
		var ix := ras.index(i, j)
		water[k] = ras.water[ix]
		park[k] = 1 if ras.is_park(i, j) else 0
		road[k] = ras.road[ix]
		if CityA2Corridors.is_dense(ras, Vector2i(i, j), cfg.city_a2_fill_depth if cfg.city_a2_fill_depth > 0.0 else DENSE_MIN_DEPTH):
			dense[k] = 1
		if plan.terrain != null and plan.terrain.outside_ring(i + 0.5, j + 0.5) <= 0.0:
			ring[k] = 1
		if cfg.city_sol_layout and ras.territory(i, j) == CitySolaceDistrict.TERR:
			lawn[k] = 1
	var cells: Array = []
	for c: Dictionary in lots["cells"]:
		var top := 0.0
		var bases: Array[PackedVector2Array] = []
		for e: Dictionary in c["extrusions"]:
			top = maxf(top, float(e["z0"]) + float(e["h"]))
			if float(e["z0"]) <= 0.0:
				bases.append(e["base"])
		var rec := {"cell": c["cell"], "h": top}
		if cfg.city_a2_coverage_first and not c.has("underground"):
			rec["bases"] = bases  # COV4: the corridor rules read footprints (the corridor clip's measure)
		cells.append(rec)
	var out := {"rect": R, "kind": lots["kind"], "water": water, "park": park, "road": road, "dense": dense, "in_ring": ring, "lawn": lawn,
		"cells": cells, "sites": plan.a2_sites, "bridge_lots": _bridge_lots(plan, R), "corridors": CityA2Corridors.polylines(plan, vcfg),
		"flagged": lots.get("flagged", {}), "corridor_kept": lots.get("corridor_kept", {}), "site_exempt": _solace_sites(plan, cfg), "config": _lint_config(cfg, ras),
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


## The lint's own settings the layout config fixes: the corridor clearances (metres in the config, lots here).
static func _lint_config(cfg: CampaignConfigData, ras: CityA2Raster) -> Dictionary:
	var out := {}
	if not cfg.city_a2_corridor_m.is_empty():
		var clr := {}
		for cls: StringName in [&"highway", &"rail", &"ramp", &"wall"]:
			clr[cls] = float(cfg.city_a2_corridor_m.get(cls, 0.0)) / ras.metres_per_lot
		out["clearance_lots"] = clr
	return out


## Site lots in the Solace lawn (A-069): they stand in the park, with no street beside them by design.
static func _solace_sites(plan: CityPlan, cfg: CampaignConfigData) -> Dictionary:
	var out := {}
	if cfg.city_sol_layout and plan.has_territory(CitySolaceDistrict.TERR):
		for l: Vector2i in plan.a2_sites:
			if plan.a2.territory(l.x, l.y) == CitySolaceDistrict.TERR:
				out[l] = true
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
		ks.sort_custom(func(a: int, b: int) -> bool: return a < b)
		for k: int in ks:
			ws.append((m.prisms[k]["cell"] as Rect2i).position)
	out["wall_skip"] = ws
	var pk: Array[Vector2i] = []
	for p in CitySolacePockets.select(vcfg, m):
		pk.append(p["lot"])
	out["pocket_lots"] = pk
	return out
