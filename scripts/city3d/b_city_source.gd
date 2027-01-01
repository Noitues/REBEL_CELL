class_name BCitySource
extends RefCounted
## RC1: the seeded city as the plain data `BCityMap` reads (the rules core never touches the city code): the city plan of
## the seed (CityPlan.for_seed) and its lots (CityA2Builder.lots_for, the same call the 3D city's recorder makes, so the
## lots and streets are the ones the player sees). Cached per seed.

## RC2: the lot kinds the city marks as open land, where an underground netrun room may stand (park and lawn, plaza,
## bare ground, plain ground): no building, no street, no water.
const OPEN_KINDS: Array[int] = [CityA2Builder.K_GROUND, CityA2Builder.K_PLAZA, CityA2Builder.K_PARK, CityA2Builder.K_BARE]

static var _cache: Dictionary = {}
## Where built cities are kept from one start of the game to the next. Null (every test and tool): nowhere.
static var store: BCityStore = null


## The city of `city_seed` with the switches it is built with, as one word.
static func key_of(city_seed: int) -> String:
	return "%d%s" % [city_seed, CityA2Builder.switches_key(CityPlan.plan_config())]


## True when `city` has the city of `city_seed` at once, without its plan or model: made before, or read from the `store`. Reads files: on a worker.
static func is_at_hand(city_seed: int) -> bool:
	var ckey := key_of(city_seed)
	if not _cache.has(ckey) and store != null:
		var kept := store.read(ckey)
		if not kept.is_empty():
			_cache[ckey] = kept
	return _cache.has(ckey)


## {"seed", "rect", "street" (1 = street lot), "cells" (building cells, Rect2i, by row then column), "tops"
## (PackedFloat32Array, each cell's roof height in BU: the highest extrusion top the 3D city draws, 0 = nothing drawn),
## "hqs" (territory id -> Rect2i), "open" (PackedByteArray, 1 = open land of OPEN_KINDS, row order over rect: RC2
## underground rooms), "open_kind" (PackedByteArray, RC3: BCityMap.OPEN_* per lot: park, plaza, lawn = plain or bare
## ground, OPEN_NONE = not open land), "ground" (PackedFloat32Array, RC3: the ground under each lot's center, BU, row order
## over rect), "cell_ground" (PackedFloat32Array, RC3: the ground each building cell stands on, BU, CityPlan.cell_ground),
## "prism_key" / "base_y" (PackedInt32Array / PackedFloat32Array, RC3 art A-147: each cell's base prism key in the shared
## CityModel and its world y0, BU; -1 / the cell's ground when the model has none, prism_bases)}.
## `tops` feeds the drawn-building predicate (BCityMap.drawn_building, RC1b / A-142).
static func city(city_seed: int) -> Dictionary:
	var ckey := key_of(city_seed)
	if _cache.has(ckey):
		return _cache[ckey]
	var plan := CityPlan.for_seed(city_seed)
	var lots := CityA2Builder.lots_for(plan, CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	var kind: PackedByteArray = lots["kind"]
	var street := PackedByteArray()
	street.resize(kind.size())
	var open := PackedByteArray()
	open.resize(kind.size())
	var open_kind := PackedByteArray()
	open_kind.resize(kind.size())
	var ground := PackedFloat32Array()
	ground.resize(kind.size())
	var lr: Rect2i = lots["rect"]
	for k in kind.size():
		street[k] = 1 if kind[k] == CityA2Builder.K_STREET else 0
		open[k] = 1 if OPEN_KINDS.has(int(kind[k])) else 0
		open_kind[k] = _open_kind(int(kind[k]))
		ground[k] = plan.ground_at(float(lr.position.x + k % lr.size.x) + 0.5, float(lr.position.y + k / lr.size.x) + 0.5)
	var ug: Dictionary = _underground_rasters(plan, lr, kind.size())
	var ruled: Dictionary = ruled_tops(city_seed)
	var recs: Array = []
	for c in lots["cells"]:
		var cell: Rect2i = (c as Dictionary)["cell"]
		recs.append([cell, float(ruled[cell]) if ruled.has(cell) else top_bu(c as Dictionary)])
	recs.sort_custom(func(ra: Array, rb: Array) -> bool:
		var a: Rect2i = ra[0]
		var b: Rect2i = rb[0]
		return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	var cells: Array[Rect2i] = []
	var tops := PackedFloat32Array()
	var cell_ground := PackedFloat32Array()
	var base: Dictionary = prism_bases(city_seed)
	var prism_key := PackedInt32Array()
	var base_y := PackedFloat32Array()
	for r in recs:
		cells.append(r[0])
		tops.append(r[1])
		cell_ground.append(plan.cell_ground(r[0]))
		var b: Array = base.get(r[0], [-1, plan.cell_ground(r[0])])
		prism_key.append(int(b[0]))
		base_y.append(float(b[1]))
	# PG4: the deepest S5 basement of each building cell (empty when the parcel stack is off: the underground planner guesses).
	var cell_basements := PackedInt32Array()
	var cell_units: Array[Dictionary] = []
	var made: Dictionary = CityA2Builder.pg_buildings(plan)
	if not made.is_empty():
		var bl: CityBuildings = made["buildings"]
		var by_lot: Dictionary = bl.basements_by_lot()
		var units: Dictionary = unit_by_lot(bl)
		# PG4s: an underground building (a Site's lot with no surface building) carries its own basement levels.
		for rec: Dictionary in lots["cells"]:
			if rec.has("underground"):
				by_lot[(rec["cell"] as Rect2i).position] = int(rec["underground"])
				units[(rec["cell"] as Rect2i).position] = {"storeys": 0, "ground_h_m": 0.0, "storey_h_m": 0.0, "h_m": 0.0,
					"basements": int(rec["underground"]), "basement_m": CityBuildings.BASEMENT_M}
		for c in cells:
			cell_basements.append(int(by_lot.get(c.position, -1)))
			cell_units.append(units.get(c.position, {}))
	var hqs: Dictionary = {}
	var rects: Dictionary = plan.hq_rects(NeonCity.HQ_LOTS)
	for id in rects:
		hqs[String(id)] = rects[id]
	var out: Dictionary = {"frontage_alias": lots.get("frontage_alias", {}), "seed": city_seed, "rect": lots["rect"], "street": street, "cells": cells, "tops": tops, "hqs": hqs, "open": open,
		"lot_bu": CityView3D.CONFIG.lot_bu, "open_kind": open_kind, "ground": ground, "cell_ground": cell_ground,
		"prism_key": prism_key, "base_y": base_y, "cell_basements": cell_basements, "cell_units": cell_units, "m_per_bu": CityView3D.CONFIG.fr_m_per_bu, "metro": ug["metro"], "tunnel": ug["tunnel"]}
	_cache[ckey] = out
	if store != null:
		store.write(ckey, out)
	return out


## S8R (PROCGEN_REDESIGN 5.3 "rooms are storeys of units"): per home lot the S5 building that stands tallest on it (ties:
## the lower building index), as the unit a netrun room is a storey of: {"storeys", "ground_h_m", "storey_h_m", "h_m" (its
## roof, metres), "basements" (the lot's deepest, basements_by_lot), "basement_m" (one level, metres)}.
static func unit_by_lot(bl: CityBuildings) -> Dictionary:
	var best: Dictionary = {}
	for i in bl.count():
		if bl.type[i] == CityBuildings.NONE:
			continue
		var c: Vector2i = bl.home_lot(i)
		if not best.has(c) or bl.h_m[i] > bl.h_m[int(best[c])]:
			best[c] = i
	var base: Dictionary = bl.basements_by_lot()
	var out: Dictionary = {}
	for c in best:
		var i: int = best[c]
		out[c] = {"storeys": int(bl.storeys[i]), "ground_h_m": float(bl.ground_h_m[i]), "storey_h_m": float(bl.storey_h_m[i]),
			"h_m": float(bl.h_m[i]), "basements": int(base.get(c, 0)), "basement_m": CityBuildings.BASEMENT_M}
	return out


## PG8a: what runs under each lot, from the A2 plan's rails and undercity (row order over `lr`, like "open"): "metro" (0 none,
## 1 a metro line or any rail tunnel passes under the lot, 2 a station stands on such a lot), "tunnel" (1 an undercity tunnel).
static func _underground_rasters(plan: CityPlan, lr: Rect2i, n: int) -> Dictionary:
	var metro := PackedByteArray()
	metro.resize(n)
	var tunnel := PackedByteArray()
	tunnel.resize(n)
	var a2: CityPlanA2 = plan.a2.a2 if plan.a2 != null else null
	if a2 == null:
		return {"metro": metro, "tunnel": tunnel}
	for r: Dictionary in a2.rails:
		var lines: Array[PackedVector2Array] = []
		if r["kind"] == &"metro":
			lines.append(r["polyline"])
		else:
			lines.append_array(r["tunnels"])
		for pl in lines:
			_mark_line(plan.a2, pl, lr, metro, 1)
	for t in a2.undercity_tunnels:
		_mark_line(plan.a2, t, lr, tunnel, 1)
	for s: Dictionary in a2.stations:
		var l: Vector2 = plan.a2.lot_of(s["position"])
		var i: int = floori(l.x) - lr.position.x
		var j: int = floori(l.y) - lr.position.y
		if i >= 0 and j >= 0 and i < lr.size.x and j < lr.size.y and metro[j * lr.size.x + i] == 1:
			metro[j * lr.size.x + i] = 2
	return {"metro": metro, "tunnel": tunnel}


## Marks `val` on every lot of `lr` the metre polyline `pl` passes over (sampled at a quarter lot).
static func _mark_line(ras: CityA2Raster, pl: PackedVector2Array, lr: Rect2i, into: PackedByteArray, val: int) -> void:
	for k in range(pl.size() - 1):
		var a: Vector2 = ras.lot_of(pl[k])
		var b: Vector2 = ras.lot_of(pl[k + 1])
		var steps: int = maxi(1, ceili(a.distance_to(b) / 0.25))
		for s in steps + 1:
			var p: Vector2 = a.lerp(b, float(s) / float(steps))
			var i: int = floori(p.x) - lr.position.x
			var j: int = floori(p.y) - lr.position.y
			if i >= 0 and j >= 0 and i < lr.size.x and j < lr.size.y:
				into[j * lr.size.x + i] = val


## RC3 (art A-147): each building cell's base prism in the shared CityModel (the same model as ruled_tops): cell ->
## [key, y0] of its lowest prism (world BU, ground included; ties: the lower key).
static func prism_bases(city_seed: int) -> Dictionary:
	var m: CityModel = CityModel.shared(CityView3D.CONFIG, city_seed)
	var out: Dictionary = {}
	for pr in m.prisms:
		if bool(pr.get("hq", false)):
			continue
		var cell: Rect2i = pr["cell"]
		var y0: float = float(pr["y0"])
		var key: int = int(pr["key"])
		if not out.has(cell) or y0 < float(out[cell][1]) or (y0 == float(out[cell][1]) and key < int(out[cell][0])):
			out[cell] = [key, y0]
	return out


## RC3: the BCityMap open-land kind of city lot kind `k` (OPEN_NONE = not open land).
static func _open_kind(k: int) -> int:
	if k == CityA2Builder.K_PARK:
		return BCityMap.OPEN_PARK
	if k == CityA2Builder.K_PLAZA:
		return BCityMap.OPEN_PLAZA
	if k == CityA2Builder.K_GROUND or k == CityA2Builder.K_BARE:
		return BCityMap.OPEN_LAWN
	return BCityMap.OPEN_NONE


## RC2b (DECISIONS 2026-11-16 "nothing faked"): each building cell's roof height (BU, above its own ground) as the city
## draws it: the prisms of the shared CityModel of this seed AFTER CityLayoutRuler (the frontage, border-street and
## street height rules raise or lower buildings the lots_for records know nothing of). cell -> top. The same model the
## view reads (CityModel.shared), so the predicate and the prisms never differ; with no content registry the rules do not
## run and the unruled build is what the view draws too.
static func ruled_tops(city_seed: int) -> Dictionary:
	var m: CityModel = CityModel.shared(CityView3D.CONFIG, city_seed)
	var out: Dictionary = {}
	for pr in m.prisms:
		if bool(pr.get("hq", false)):
			continue
		var cell: Rect2i = pr["cell"]
		var top: float = float(pr["y0"]) - float(pr.get("ground", 0.0)) + float(pr["h"])
		out[cell] = maxf(float(out.get(cell, 0.0)), top)
	return out


## The roof height (BU) the 3D city draws for lots_for cell record `rec` BEFORE the layout rules (RC2b: `ruled_tops` is
## what the city draws; this is the fallback for a cell the model has no prism for): its highest extrusion top (z0 + h,
## in the builder's height px, scaled as CityModel.prism_of scales them); 0 when it has none.
static func top_bu(rec: Dictionary) -> float:
	var top: float = 0.0
	for e in rec.get("extrusions", []):
		top = maxf(top, (float((e as Dictionary).get("z0", 0.0)) + float((e as Dictionary).get("h", 0.0))) * CityView3D.CONFIG.height_px_bu)
	return top


## The city maker the game hands BCampaignSession.new_campaign / BCampaignSave.load_save (city mode): the map of a campaign
## state on its own city seed.
static func maker() -> Callable:
	return func(c: BCampaignState) -> BCityMap: return map_for(c, c.city_seed, BCampaignSession.TIERS)


## The city map of campaign state `c` on the city of `city_seed` (the campaign's own) with the shipped city config.
## PZ2B: `stretch` 1 / 0 puts the netruns on the final stretch or not (BCityMap.final_stretch); -1 (default) follows the
## view's flag, CityConfig.zr_pz2_on (the netrun lot built into the city needs the final-stretch rooms).
static func map_for(c: BCampaignState, city_seed: int, tiers: int, cfg: BCityConfigData = null, stretch: int = -1) -> BCityMap:
	var cc: BCityConfigData = cfg if cfg != null else BCityConfigData.shipped()
	var m: BCityMap = BCityMap.make(city(city_seed), BCityMap.graph_of(c, tiers), cc)
	var vc: CityConfig = CityView3D.CONFIG  # read through a var: a const resource's property folds at compile time (a tool flips it)
	m.final_stretch = vc.zr_pz2_on if stretch < 0 else stretch == 1
	return m
