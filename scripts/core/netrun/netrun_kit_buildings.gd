class_name NetrunKitBuildings
extends RefCounted
## Netrun E13 (KIT_SPEC "Procgen compatibility" 5, build's answers 2): THE one adapter from a street run's frontage to the
## building fields the kit stage picks its facade modules from, in S5's vocabulary: {"bid", "type" (rowhouse, walkup,
## res_slab, res_tower, office_slab, office_tower, corp_tower, retail_box, warehouse, factory, civic, shed; "" no
## building), "age" (0 old .. 1 new), "storeys", "retail_ground", "lit_seed", "material"}. Until S5 (port-b/pg4-parcels)
## merges, the stopgap maps today's run frontage (floors, open lots, the corp precinct) onto S5's types through the
## FacadeRules slice-1 classes (TYPE_RES / OFFICE / IND / CORP); when S5 lands, only this file changes. Pure: the same run
## and city seed give the same list (ArtSeed.derive per building, no global RNG).

## The S5 building types by FacadeRules class (slice-1 stopgap), low-rise first.
const RES_TYPES: Array[String] = ["rowhouse", "walkup", "res_slab", "res_tower"]
const OFFICE_TYPES: Array[String] = ["office_slab", "office_tower"]
const IND_TYPES: Array[String] = ["warehouse", "factory", "shed"]
const CORP_TYPES: Array[String] = ["corp_tower"]


## The buildings along `run`'s frontage (one per run cell, in cell order) for city seed `city_seed`.
static func of_run(cfg: CityConfig, run: Dictionary, city_seed: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var fr: Array = run.get("frontage", [])
	for i in fr.size():
		var f: Dictionary = fr[i]
		var bid: String = String(f.get("bid", ""))
		if String(f.get("open_kind", "")) != "" or bid == "":
			out.append({"bid": bid, "type": "", "age": 0.0, "storeys": 0, "retail_ground": false, "lit_seed": 0, "material": ""})
			continue
		var floors: int = maxi(int(f.get("floors", 1)), 1)
		var s0: int = ArtSeed.derive(city_seed, String(RngStreams.NETRUN_KIT_STREAM), ["building", bid])
		var u: float = ArtSeed.uniform(s0)
		var cls: int = _class_of(cfg, floors, bool(f.get("corp", false)), u)
		var type: String = _type_of(cls, floors, cfg)
		var s1: int = ArtSeed.derive(city_seed, String(RngStreams.NETRUN_KIT_STREAM), ["building", bid, "age"])
		var s2: int = ArtSeed.derive(city_seed, String(RngStreams.NETRUN_KIT_STREAM), ["building", bid, "retail"])
		out.append({"bid": bid, "type": type, "age": ArtSeed.uniform(s1), "storeys": floors,
			"retail_ground": (cls == FacadeRules.TYPE_RES or cls == FacadeRules.TYPE_OFFICE) and ArtSeed.uniform(s2) < cfg.fr_retail_share,
			"lit_seed": ArtSeed.derive(city_seed, String(RngStreams.NETRUN_KIT_STREAM), ["building", bid, "lit"]),
			"material": String(cfg.zr_e_kit_type_material.get(type, ""))})
	return out


## The slice-1 class of a frontage building `floors` storeys tall (FacadeRules A1's thresholds in storeys).
static func _class_of(cfg: CityConfig, floors: int, corp: bool, u: float) -> int:
	if corp and floors >= cfg.zr_e_kit_corp_min_floors:
		return FacadeRules.TYPE_CORP
	if floors <= cfg.zr_e_kit_ind_max_floors and u < cfg.zr_e_kit_ind_share:
		return FacadeRules.TYPE_IND
	if floors >= cfg.zr_e_kit_office_min_floors and u < cfg.fr_office_share:
		return FacadeRules.TYPE_OFFICE
	return FacadeRules.TYPE_RES


static func _type_of(cls: int, floors: int, cfg: CityConfig) -> String:
	var pool: Array[String] = RES_TYPES
	match cls:
		FacadeRules.TYPE_OFFICE:
			pool = OFFICE_TYPES
		FacadeRules.TYPE_IND:
			pool = IND_TYPES
		FacadeRules.TYPE_CORP:
			pool = CORP_TYPES
	# taller buildings take the later (taller) type of the class
	var k: int = clampi(int(float(floors) / maxf(cfg.zr_e_kit_floors_per_type, 1.0)), 0, pool.size() - 1)
	return pool[k]
