class_name CityInfillField
extends RefCounted
## BASE3: the per-building field record of a building the S5 stack did not make (a PG6 whole-lot infill building, a Site's raster
## building, an underground entrance, a Solace lawn building), so the A-208 look (`bf_tex`) reads it like a stack building's. Same
## keys as `CityBuildingFields` / `CityBFieldImage.unpack`: {type, age, storeys, retail_ground, wealth, land_use, lit_seed, corp,
## d_hq, p_tower, retail_front, night_k}. Pure and deterministic: the type from the lot's land use and the building's height by the
## S5 thresholds (`CityBuildingsConfigData`), the rest from the zone map and the density field at the lot, draws from the city seed.


## The field record of the building on lot `lot` (zone cell index `k`), `h_m` metres tall.
static func make(city_seed: int, lot: Vector2i, k: int, h_m: float, zones: CityZoneMap, density: CityDensityField, cfg: CityBuildingsConfigData,
		look: CityLookConfigData) -> Dictionary:
	var lu: int = zones.land_use[k]
	var land: StringName = CityZoneMap.LAND_USES[lu]
	var terr: StringName = zones.raster.territory(lot.x, lot.y)
	var corp_terr := zones.precincts.has(terr)
	var look_lu := lu
	if corp_terr:
		look_lu = CityZoneMap.CBD if zones.d_hq[k] <= look.cbd_reach_m else CityZoneMap.COMMERCIAL
	var look_land: StringName = CityZoneMap.LAND_USES[look_lu]
	var use := &"residential"
	if look_land == &"cbd" or look_land == &"commercial" or look_land == &"mixed":
		use = &"office"
	elif land == &"industrial" or land == &"port":
		use = &"industrial"
	var storey: float = float(cfg.storey_m.get(use, 3.0))
	var ground: float = float(cfg.ground_m.get(use, 3.0))
	var storeys := maxi(1, roundi((h_m - ground - cfg.crown_m) / storey) + 1)
	var t: StringName
	if land == &"civic":
		t = &"civic"
	elif use == &"industrial":
		t = &"shed" if h_m < cfg.shed_h_m else (&"warehouse" if h_m < cfg.warehouse_h_m else &"factory")
	elif use == &"office":
		t = &"office_tower" if h_m >= cfg.office_tower_h_m else &"office_slab"
	elif h_m >= cfg.res_tower_h_m:
		t = &"res_tower"
	elif h_m >= cfg.res_slab_h_m:
		t = &"res_slab"
	else:
		t = &"rowhouse" if storeys <= cfg.rowhouse_storeys else &"walkup"
	var d := CityDraw.make(city_seed, RngStreams.CITY_OPEN_LOTS_STREAM, ["field", lot.x, lot.y])
	var band: Vector2 = cfg.age_band.get(look_land, Vector2(0.3, 0.7))
	var age := lerpf(band.x, band.y, d.u())
	var rg := t != &"warehouse" and t != &"factory" and t != &"shed" and d.u() < density.retail_front[k] * cfg.local_retail_k
	var is_corp := corp_terr and CityBuildingFields.nearest_hq(zones, k) == terr and zones.d_hq[k] <= look.corp_flag_reach_m \
		and storeys >= look.corp_flag_min_storeys
	var wealth := CityBuildingFields.wealth_of(look, look_land, zones.d_hq[k], age, density.p_tower[k], terr if is_corp else &"", false)
	return {"type": CityBuildingsConfigData.TYPES.find(t), "age": age, "storeys": storeys, "retail_ground": rg, "wealth": wealth,
		"land_use": look_lu, "lit_seed": ArtSeed.derive(city_seed, String(RngStreams.CITY_OPEN_LOTS_STREAM), ["lit", lot.x, lot.y]) & 0x7fffffff,
		"corp": terr if is_corp else &"", "d_hq": zones.d_hq[k], "p_tower": density.p_tower[k], "retail_front": density.retail_front[k],
		"night_k": density.night_k[k]}
