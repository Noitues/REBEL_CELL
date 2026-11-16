class_name BCitySource
extends RefCounted
## RC1: the seeded city as the plain data `BCityMap` reads (the rules core never touches the city code): the city plan of
## the seed (CityPlan.for_seed) and its lots (CityA2Builder.lots_for, the same call the 3D city's recorder makes, so the
## lots and streets are the ones the player sees). Cached per seed.

static var _cache: Dictionary = {}


## {"seed", "rect", "street" (1 = street lot), "cells" (building cells, Rect2i), "hqs" (territory id -> Rect2i)}.
static func city(city_seed: int) -> Dictionary:
	if _cache.has(city_seed):
		return _cache[city_seed]
	var plan := CityPlan.for_seed(city_seed)
	var lots := CityA2Builder.lots_for(plan, CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	var kind: PackedByteArray = lots["kind"]
	var street := PackedByteArray()
	street.resize(kind.size())
	for k in kind.size():
		street[k] = 1 if kind[k] == CityA2Builder.K_STREET else 0
	var cells: Array[Rect2i] = []
	for c in lots["cells"]:
		cells.append((c as Dictionary)["cell"])
	cells.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
	var hqs: Dictionary = {}
	var rects: Dictionary = plan.hq_rects(NeonCity.HQ_LOTS)
	for id in rects:
		hqs[String(id)] = rects[id]
	var out: Dictionary = {"seed": city_seed, "rect": lots["rect"], "street": street, "cells": cells, "hqs": hqs}
	_cache[city_seed] = out
	return out


## The city maker the game hands BCampaignSession.new_campaign / BCampaignSave.load_save (city mode): the map of a campaign
## state on its own city seed.
static func maker() -> Callable:
	return func(c: BCampaignState) -> BCityMap: return map_for(c, c.city_seed, BCampaignSession.TIERS)


## The city map of campaign state `c` on the city of `city_seed` (the campaign's own) with the shipped city config.
static func map_for(c: BCampaignState, city_seed: int, tiers: int, cfg: BCityConfigData = null) -> BCityMap:
	var cc: BCityConfigData = cfg if cfg != null else BCityConfigData.shipped()
	return BCityMap.make(city(city_seed), BCityMap.graph_of(c, tiers), cc)
