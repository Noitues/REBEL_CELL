class_name BCitySource
extends RefCounted
## RC1: the seeded city as the plain data `BCityMap` reads (the rules core never touches the city code): the city plan of
## the seed (CityPlan.for_seed) and its lots (CityA2Builder.lots_for, the same call the 3D city's recorder makes, so the
## lots and streets are the ones the player sees). Cached per seed.

## RC2: the lot kinds the city marks as open land, where an underground netrun room may stand (park and lawn, plaza,
## bare ground, plain ground): no building, no street, no water.
const OPEN_KINDS: Array[int] = [CityA2Builder.K_GROUND, CityA2Builder.K_PLAZA, CityA2Builder.K_PARK, CityA2Builder.K_BARE]

static var _cache: Dictionary = {}


## {"seed", "rect", "street" (1 = street lot), "cells" (building cells, Rect2i, by row then column), "tops"
## (PackedFloat32Array, each cell's roof height in BU: the highest extrusion top the 3D city draws, 0 = nothing drawn),
## "hqs" (territory id -> Rect2i), "open" (PackedByteArray, 1 = open land of OPEN_KINDS, row order over rect: RC2
## underground rooms)}. `tops` feeds the drawn-building predicate (BCityMap.drawn_building, RC1b / A-142).
static func city(city_seed: int) -> Dictionary:
	if _cache.has(city_seed):
		return _cache[city_seed]
	var plan := CityPlan.for_seed(city_seed)
	var lots := CityA2Builder.lots_for(plan, CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	var kind: PackedByteArray = lots["kind"]
	var street := PackedByteArray()
	street.resize(kind.size())
	var open := PackedByteArray()
	open.resize(kind.size())
	for k in kind.size():
		street[k] = 1 if kind[k] == CityA2Builder.K_STREET else 0
		open[k] = 1 if OPEN_KINDS.has(int(kind[k])) else 0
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
	for r in recs:
		cells.append(r[0])
		tops.append(r[1])
	var hqs: Dictionary = {}
	var rects: Dictionary = plan.hq_rects(NeonCity.HQ_LOTS)
	for id in rects:
		hqs[String(id)] = rects[id]
	var out: Dictionary = {"seed": city_seed, "rect": lots["rect"], "street": street, "cells": cells, "tops": tops, "hqs": hqs, "open": open,
		"lot_bu": CityView3D.CONFIG.lot_bu}
	_cache[city_seed] = out
	return out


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
static func map_for(c: BCampaignState, city_seed: int, tiers: int, cfg: BCityConfigData = null) -> BCityMap:
	var cc: BCityConfigData = cfg if cfg != null else BCityConfigData.shipped()
	return BCityMap.make(city(city_seed), BCityMap.graph_of(c, tiers), cc)
