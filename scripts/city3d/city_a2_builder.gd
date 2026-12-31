class_name CityA2Builder
extends RefCounted
## CITY-A2 step 1 (D3): a city seed's city inside the art-pass planner city A2 (CityPlanA2 on the lot grid,
## CityA2Raster). A2's districts, coast, terrain and roads are fixed; the seed varies (1) the plan: each corporation's
## HQ spot near its A2 HQ inside its own district, the Cell's near the Old City centre, every Site layout's heading and
## mirror (`make_plan`, stream `CITY_LAYOUT_STREAM`), and (2) the lots: each district's local street spacing and
## phase, which lots merge into one building, building heights, tapers, setbacks and inks (`lots_for`, stream
## `CITY_BLOCKS_STREAM`). Pure: RNG streams of the city seed only, every number from CampaignConfigData `city_a2_*`,
## ties by id then lot (row order). Results are cached per seed (thread-safe; the async build records on workers).
##
## `lots_for` result: {"rect": Rect2i (the city rect), "kind": PackedByteArray (K_* per lot, row order), "streets":
## Dictionary index -> street record, "plazas": Dictionary index -> corp id, "cells": Array of {"cell": Rect2i,
## "extrusions": Array (CityLayoutRecorder's extrusion form)}, "front": Dictionary index -> cells index (the cell's
## front lot, `cell.end - 1`), "sites": Dictionary Vector2i -> true, "flagged": Dictionary Vector2i -> String (the street ends that
## are allowed: plaza, cul_de_sac, quay, plan_end; CityA2Streets), "street_info": counts of the street hygiene}.

const K_GROUND := 0
const K_STREET := 1
const K_PLAZA := 2
const K_BUILDING := 3
const K_WATER := 4
const K_PARK := 5
## CITY-A2 r2: open land, no building and no local street (steep or high ground, or the sprawl thinning past the ring).
const K_BARE := 6
## Lots round a Site's lot kept built whatever the open-land and corridor rules say (its marker needs a roof).
const SITE_KEEP := 2
## LOOK L5: the hash salt of the height spikes and the drowned quarter's sunk blocks.
const SPIKE_SALT := 7310
## P1: the hash salt of the height field's value noise.
const FIELD_SALT := 7420
## P1: distance fields are capped here (lots).
const DIST_CAP := 8

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## A Site heading score below any real one (a rejected heading).
const INF_SCORE := 1 << 20

static var _rasters: Dictionary = {}
static var _terrains: Dictionary = {}
static var _lots: Dictionary = {}
static var _mutex: Mutex = Mutex.new()


## The raster of `cfg`'s A2 plan over `city_rect` (grown by the margin), built once per config and rect. The key holds
## every raster input (a duplicated config has no resource_path, so its road widths must be in the key).
static func raster(cfg: CampaignConfigData, city_rect: Rect2i, blend: float) -> CityA2Raster:
	var k := "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [cfg.city_a2_path, city_rect, cfg.resource_path, cfg.city_a2_road_half_min,
		cfg.city_a2_road_half_m, blend, cfg.city_a2_raster_margin, cfg.city_a2_metres_per_lot, cfg.city_a2_territories,
		cfg.city_a2_river_kinds, cfg.city_a2_plan_parks]
	_mutex.lock()
	var r: CityA2Raster = _rasters.get(k)
	if r == null:
		var a2 := CityPlanA2.shared(cfg.city_a2_path)
		if a2.errors.is_empty():
			r = CityA2Raster.make(a2, city_rect.grow(cfg.city_a2_raster_margin), cfg.city_a2_metres_per_lot,
				Vector2(city_rect.get_center()), cfg.city_a2_territories, cfg.city_a2_river_kinds, cfg.city_a2_road_half_min, blend, cfg.city_a2_road_half_m,
				cfg.city_a2_plan_parks)
			_rasters[k] = r
	_mutex.unlock()
	return r


## CITY-A2 step 2: the terrain of `cfg`'s A2 plan (CityA2Terrain, heights in BU of `lot_bu`), built once per config and
## rect; null when the A2 file does not load.
static func terrain(cfg: CampaignConfigData, city_rect: Rect2i, blend: float, lot_bu: float) -> CityA2Terrain:
	var ras := raster(cfg, city_rect, blend)
	if ras == null:
		return null
	var k := "%s|%s|%s|%s" % [cfg.city_a2_path, city_rect, cfg.resource_path, lot_bu]
	_mutex.lock()
	var t: CityA2Terrain = _terrains.get(k)
	if t == null:
		t = CityA2Terrain.make(ras, cfg, city_rect, lot_bu)
		_terrains[k] = t
	_mutex.unlock()
	return t


## Forgets the cached lots (tests: a rebuild from scratch).
static func forget() -> void:
	_mutex.lock()
	_lots.clear()
	_mutex.unlock()


## Forgets the per-seed procgen caches (zone map and density, street graph, parcels and buildings): a sweep over many seeds calls it
## after each one, else they pile up (about 30 MB a seed, 6 GB over the 200-seed sweep, PTN2).
static func forget_plans() -> void:
	_mutex.lock()
	_pg.clear()
	_pg_streets.clear()
	_pg_build.clear()
	_mutex.unlock()


## The plan of `p_seed`: A2's territories (the corporations of `corp_ids` with an A2 district, sorted by id, then the
## Sprawl neighbourhood centres), each HQ rect (`hq_lots` square) and Site heading, A2's coast and hills. `fallback` is
## set (with `failure`) when the A2 file does not load or a corporation finds no HQ spot or Site heading.
static func make_plan(p_seed: int, cfg: CampaignConfigData, city_rect: Rect2i, corp_ids: Array, cell_id: StringName,
		hq_lots: int, frame: Dictionary, blend: float, lot_bu: float) -> CityPlan:
	var p := CityPlan.new()
	p.city_seed = p_seed
	p.rect = city_rect
	var ras := raster(cfg, city_rect, blend)
	if ras == null:
		p.fallback = true
		p.failure = ",".join(CityPlanA2.shared(cfg.city_a2_path).errors)
		return p
	p.a2 = ras
	p.terrain = terrain(cfg, city_rect, blend, lot_bu)
	var rng := RngStreams.make_stream(p_seed, RngStreams.CITY_LAYOUT_STREAM)
	var ids: Array = corp_ids.duplicate()
	IdSort.sort_ids(ids)
	var rects := {}
	for id: StringName in ids:
		var d := _district_of(ras, cfg, id)
		if d.is_empty():
			continue
		var m: Vector2 = ras.a2.old_city_centre if id == cell_id else d["hq"]
		var at := _place_hq(ras, cfg, city_rect, id, ras.lot_of(m), hq_lots, rects, rng)
		if at == Vector2i(1 << 30, 1 << 30):
			p.fallback = true
			p.failure = "%s: no HQ spot" % id
			return p
		rects[id] = Rect2i(at, Vector2i(hq_lots, hq_lots))
		p.territories.append({"id": id, "at": Vector2(at), "pull": 1.0})
	for nb in ras.a2.neighbourhoods:
		var l := ras.lot_of(nb["centre"]).floor()
		if city_rect.has_point(Vector2i(l)) and ras.territory(int(l.x), int(l.y)) == &"" and not ras.is_water(int(l.x), int(l.y)):
			p.territories.append({"id": &"", "at": l, "pull": 1.0})
	p.coast = {"side": _sea_side(ras, city_rect), "a2": true}
	var scale := lot_bu / cfg.city_a2_metres_per_lot
	for h in ras.a2.hills:
		var s: Vector2 = h["sigma"]
		p.hills.append({"centre": ras.lot_of(h["centre"]), "sigma_x": s.x / cfg.city_a2_metres_per_lot,
			"sigma_y": s.y / cfg.city_a2_metres_per_lot, "height": float(h["height"]) * scale, "rotation": -float(h["rotation"])})
	var uvs: Dictionary = frame.get("uvs", {})
	var corridor := CityA2Corridors.lot_set(p, cfg, CityView3D.CONFIG, city_rect) if cfg.city_a2_site_strict else {}
	for id: StringName in ids:
		if not rects.has(id) or not uvs.has(id):
			continue
		var plinth_r := plinth_lots(cfg, id, lot_bu)
		var aim := _aim(ras, cfg, city_rect, id, rects, frame, uvs[id], hq_lots, rng, plinth_r, corridor)
		if aim.is_empty():
			p.fallback = true
			p.failure = "%s: no Site heading" % id
			return p
		p.site_aim[id] = aim[0]
		p.site_mirror[id] = aim[1]
		for q: Vector2 in site_points_at(_centre(rects[id], hq_lots), aim[0], aim[1], frame, uvs[id], plinth_r):
			p.a2_sites[Vector2i(q.floor())] = true
	return p


## The cache-key suffix of the PG switches (the procgen stack changes the city: a cache of lots, tops or prisms is per switch state).
## An unsaved config (a test's duplicate) has no resource_path, so its instance names it: two duplicates with different
## corridors or road widths never share a cached city (DENSE3 merge: test_city_pg2 read test_city_streets' lots).
static func switches_key(cfg: CampaignConfigData) -> String:
	var k := "" if not cfg.resource_path.is_empty() else "|inst%d" % cfg.get_instance_id()
	if cfg.pg_heights_from_field:
		k += "|pg_field"
	if cfg.pg_streets_graph:
		k += "|pg_streets"
	if cfg.pg_parcels:
		k += "|pg_parcels"
	return k


## The lots of `plan`'s city (cached per seed and px_per_bu: the recorder's and the key placement's heights differ): `px_per_bu` turns BU heights into the recorder's height px.
static func lots_for(plan: CityPlan, cfg: CampaignConfigData, hq_lots: int, cell_id: StringName, px_per_bu: float) -> Dictionary:
	var key := "%d|%s|%s|%s" % [plan.city_seed, cfg.resource_path, plan.rect, px_per_bu]
	key += switches_key(cfg)
	_mutex.lock()
	var out: Dictionary = _lots.get(key, {})
	if out.is_empty():
		out = _subdivide(plan, cfg, hq_lots, cell_id, px_per_bu)
		_lots[key] = out
	_mutex.unlock()
	return out


static var _pg: Dictionary = {}


## PG2 (procgen S1 + S3): the zone map and the density field of `plan` ({"zones": CityZoneMap, "density": CityDensityField}),
## built from the shipped `city_zones.tres` / `city_density.tres` and cached per seed. `fresh` rebuilds (tests).
static func pg_data(plan: CityPlan, hq_lots: int, cell_id: StringName, fresh: bool = false) -> Dictionary:
	var key := "%d|%s" % [plan.city_seed, plan.rect]
	_mutex.lock()
	var out: Dictionary = {} if fresh else _pg.get(key, {})
	_mutex.unlock()
	if out.is_empty() and plan.a2 != null:
		var zones := CityZoneMap.make(plan.a2, plan.rect, plan.hq_rects(hq_lots), cell_id,
			load(CityZonesConfigData.CONFIG_PATH) as CityZonesConfigData, plan.city_seed)
		var field := CityDensityField.make(zones, load(CityDensityConfigData.CONFIG_PATH) as CityDensityConfigData, plan.terrain)
		out = {"zones": zones, "density": field}
		_mutex.lock()
		_pg[key] = out
		_mutex.unlock()
	return out


## PG4p3: builds the PG2 density field and the PG3 street graph side by side (both read only the zone map, the terrain and configs)
## when neither is cached yet; with either cached the sequential `pg_data` / `pg_streets` paths do the rest. Same data either way.
static func pg_warm(plan: CityPlan, hq_lots: int, cell_id: StringName) -> void:
	if plan.a2 == null:
		return
	var key := "%d|%s" % [plan.city_seed, plan.rect]
	_mutex.lock()
	var cached := _pg.has(key) or _pg_streets.has(key)
	_mutex.unlock()
	if cached:
		return
	var zones := CityZoneMap.make(plan.a2, plan.rect, plan.hq_rects(hq_lots), cell_id,
		load(CityZonesConfigData.CONFIG_PATH) as CityZonesConfigData, plan.city_seed)
	var dcfg := load(CityDensityConfigData.CONFIG_PATH) as CityDensityConfigData
	var scfg := load(CityStreetsConfigData.CONFIG_PATH) as CityStreetsConfigData
	var built: Array = CityParallel.map(2, func(i: int) -> Object:
		if i == 0:
			return CityDensityField.make(zones, dcfg, plan.terrain)
		return CityStreets.make(zones, plan.terrain, scfg, plan.city_seed, cell_id, plan.a2_sites), &"city fields")
	_mutex.lock()
	_pg[key] = {"zones": zones, "density": built[0]}
	_pg_streets[key] = built[1]
	_mutex.unlock()


static var _pg_streets: Dictionary = {}


## PG3 (procgen S2): the street graph and blocks of `plan` (CityStreets), from the PG2 zone map, the terrain and the Sites, cached per
## seed. `fresh` rebuilds (tests). Null without the A2 plan.
static func pg_streets(plan: CityPlan, hq_lots: int, cell_id: StringName, fresh: bool = false) -> CityStreets:
	if plan.a2 == null:
		return null
	var key := "%d|%s" % [plan.city_seed, plan.rect]
	_mutex.lock()
	var out: CityStreets = null if fresh else _pg_streets.get(key)
	_mutex.unlock()
	if out == null:
		var zones: CityZoneMap = pg_data(plan, hq_lots, cell_id).get("zones")
		out = CityStreets.make(zones, plan.terrain, load(CityStreetsConfigData.CONFIG_PATH) as CityStreetsConfigData, plan.city_seed, cell_id, plan.a2_sites)
		_mutex.lock()
		_pg_streets[key] = out
		_mutex.unlock()
	return out


## PG4q: the cached street graph of `plan` (null when none was built: nothing is computed).
static func pg_streets_if_built(plan: CityPlan) -> CityStreets:
	_mutex.lock()
	var out: CityStreets = _pg_streets.get("%d|%s" % [plan.city_seed, plan.rect])
	_mutex.unlock()
	return out


## One axis of the P1 street grid over lots lo..hi (exclusive): {lot coordinate -> 2 (arterial) or 1 (local)}. Arterial cell widths
## come from `city_a2_arterial_lots`; each cell is split into blocks of the local period, which starts at a random value and drifts
## by -1 / 0 / +1 lot per cell inside `city_a2_local_period`, so the pitch blends instead of jumping.
static func _axis_lines(cfg: CampaignConfigData, rng: RandomNumberGenerator, lo: int, hi: int) -> Dictionary:
	var out := {}
	var art := cfg.city_a2_arterial_lots
	var per := cfg.city_a2_local_period
	var x := lo + rng.randi_range(0, art.y - 1)
	var target := rng.randi_range(per.x, per.y)
	while x < hi + art.y:
		out[x] = 2
		var w := rng.randi_range(art.x, art.y)
		target = clampi(target + rng.randi_range(-1, 1), per.x, per.y)
		var splits := maxi(ceili(float(w) / float(target)) - 1, 0)
		for i in range(1, splits + 1):
			var at := x + roundi(float(i) * float(w) / float(splits + 1))
			if not out.has(at):
				out[at] = 1
		x += w
	return out


static func _district_of(ras: CityA2Raster, cfg: CampaignConfigData, id: StringName) -> Dictionary:
	var ds: Array = cfg.city_a2_territories.keys()
	IdSort.sort_ids(ds)
	for k: Variant in ds:
		if StringName(String(cfg.city_a2_territories[k])) == id:
			return ras.a2.district(StringName(String(k)))
	return {}


static func _centre(r: Rect2i, hq_lots: int) -> Vector2:
	return Vector2(r.position) + Vector2(hq_lots, hq_lots) * 0.5


## An HQ rect's top-left near `base` (lots, the wanted centre): `city_a2_hq_tries` jittered draws, then the spot itself,
## then the nearest fit within `city_a2_hq_search` lots (by distance, then row); Vector2i(1 << 30, 1 << 30) when none.
static func _place_hq(ras: CityA2Raster, cfg: CampaignConfigData, city_rect: Rect2i, id: StringName, base: Vector2, hq_lots: int,
		rects: Dictionary, rng: RandomNumberGenerator) -> Vector2i:
	var half := Vector2(hq_lots, hq_lots) * 0.5
	for k in cfg.city_a2_hq_tries:
		var off := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * cfg.city_a2_hq_jitter
		var at := Vector2i((base + off - half).round())
		if _hq_ok(ras, cfg, city_rect, id, Rect2i(at, Vector2i(hq_lots, hq_lots)), rects):
			return at
	var at0 := Vector2i((base - half).round())
	var offs: Array[Vector2i] = []
	var s := cfg.city_a2_hq_search
	for dy in range(-s, s + 1):
		for dx in range(-s, s + 1):
			offs.append(Vector2i(dx, dy))
	offs.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var la := a.length_squared()
		var lb := b.length_squared()
		if la != lb:
			return la < lb
		return a.y < b.y if a.y != b.y else a.x < b.x)
	for o in offs:
		if _hq_ok(ras, cfg, city_rect, id, Rect2i(at0 + o, Vector2i(hq_lots, hq_lots)), rects):
			return at0 + o
	return Vector2i(1 << 30, 1 << 30)


## True when HQ rect `r` lies `city_gen_edge_lots` inside the city, every lot on land in `id`'s own territory, and
## `city_a2_hq_gap` lots off every rect in `rects`.
static func _hq_ok(ras: CityA2Raster, cfg: CampaignConfigData, city_rect: Rect2i, id: StringName, r: Rect2i, rects: Dictionary) -> bool:
	if not city_rect.grow(-cfg.city_gen_edge_lots).encloses(r):
		return false
	for o: Rect2i in rects.values():
		if o.grow(cfg.city_a2_hq_gap).intersects(r):
			return false
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			if ras.is_water(i, j) or ras.territory(i, j) != id:
				return false
	return true


## [heading deg, mirrored] for `id`'s Site layout: every heading (`city_gen_aim_step_deg` apart) both ways, in a seeded
## order; a candidate whose every Site lot is in the city (by `city_gen_edge_lots`), `city_gen_coast_clear` from the
## water and off every HQ rect but the Cell's (grown by 1); the best score wins (+1 per Site in its own territory, -1 per
## Site on an A2 road or park lot, whose building then stands next to it; ties: the earlier in the seeded order).
## [] when none fits.
static func _aim(ras: CityA2Raster, cfg: CampaignConfigData, city_rect: Rect2i, id: StringName, rects: Dictionary, frame: Dictionary,
		uv: PackedVector2Array, hq_lots: int, rng: RandomNumberGenerator, plinth_r: float = 0.0, corridor: Dictionary = {}) -> Array:
	var cands: Array = []
	var steps := maxi(roundi(360.0 / cfg.city_gen_aim_step_deg), 1)
	for m in [false, true]:
		for s in steps:
			cands.append([float(s) * cfg.city_gen_aim_step_deg, m])
	for k in range(cands.size() - 1, 0, -1):
		var q := rng.randi_range(0, k)
		var t: Variant = cands[k]
		cands[k] = cands[q]
		cands[q] = t
	var inner := city_rect.grow(-cfg.city_gen_edge_lots)
	var centre := _centre(rects[id], hq_lots)
	var best: Array = []
	var best_score := -INF_SCORE
	# City layout P0 (`city_a2_site_strict`): a heading with no Site on an A2 road, park or corridor lot wins over any score.
	var best_clean: Array = []
	var best_clean_score := -INF_SCORE
	for c: Array in cands:
		var score := 0
		var clean := true
		for q: Vector2 in site_points_at(centre, c[0], c[1], frame, uv, plinth_r):
			var l := Vector2i(q.floor())
			if not inner.has_point(l) or ras.depth_at(q.x, q.y) < float(cfg.city_gen_coast_clear) or _on_hq(l, rects, id):
				score = -INF_SCORE
				break
			if ras.territory(l.x, l.y) == id:
				score += 1
			if ras.road_rank(l.x, l.y) > 0 or ras.is_park(l.x, l.y):
				score -= 1
				clean = false
			if corridor.has(l):
				clean = false
		if score > best_score and score > -INF_SCORE:
			best_score = score
			best = c
		if clean and score > best_clean_score and score > -INF_SCORE:
			best_clean_score = score
			best_clean = c
	if cfg.city_a2_site_strict and not best_clean.is_empty():
		return best_clean
	return best


## The Site points (lots) of a layout `uvs` (each in [-1, 1]^2, CityLayout.site_uvs) round HQ centre `centre`,
## turned `deg`, mirrored when `mirror` (CityLayout.site_points_aimed's formula; `frame`: CityPlan.site_frame).
## `plinth_r` (lots, 0 = none): Solace's plinth circle radius; Sites near it move outward (CitySolaceDistrict.shift_sites).
static func site_points_at(centre: Vector2, deg: float, mirror: bool, frame: Dictionary, uvs: PackedVector2Array, plinth_r: float = 0.0) -> PackedVector2Array:
	var a: Vector2 = (frame["right"] as Vector2).rotated(deg_to_rad(deg))
	var b: Vector2 = (frame["down"] as Vector2).rotated(deg_to_rad(deg)) * (-1.0 if mirror else 1.0)
	var spread: float = frame["spread"]
	var run: float = float(frame["run_half"]) * spread
	var cross: float = float(frame["cross_half"]) * spread
	var origin := centre - a * (float(frame["boss_gap"]) + run) + b * float(frame["cross_offset"])
	var out := PackedVector2Array()
	for uv in uvs:
		out.append(origin + a * uv.x * run + b * uv.y * cross)
	return CitySolaceDistrict.shift_sites(out, centre, plinth_r)


## The plinth circle radius (lots) that keeps Solace's Sites off the circle for territory `id`, or 0.0 when none applies
## (another territory, or the Solace layout pass off).
static func plinth_lots(cfg: CampaignConfigData, id: StringName, lot_bu: float) -> float:
	return cfg.bu(cfg.city_sol_plinth_r_m) / lot_bu if cfg.city_sol_layout and id == CitySolaceDistrict.TERR else 0.0


## True when lot `l` is on `own`'s HQ rect or on another corporation's grown by 1 (the Cell's rect holds buildings,
## not a plaza, so it never counts).
static func _on_hq(l: Vector2i, rects: Dictionary, own: StringName) -> bool:
	for id: StringName in rects:
		if id == NeonCity.FIST_TERRITORY:
			continue
		var r: Rect2i = rects[id]
		if (r.grow(1) if id != own else r).has_point(l):
			return true
	return false


## The city rect's side holding the most sea lots (CityPlan.coast "side": 0 west, 1 east, 2 north, 3 south; ties by
## that order), for the water mesh's run axis.
static func _sea_side(ras: CityA2Raster, r: Rect2i) -> int:
	var counts := [0, 0, 0, 0]
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			if not ras.is_water(i, j):
				continue
			var d := [i - r.position.x, r.end.x - 1 - i, j - r.position.y, r.end.y - 1 - j]
			var best := 0
			for k in range(1, 4):
				if d[k] < d[best]:
					best = k
			counts[best] += 1
	var side := 0
	for k in range(1, 4):
		if counts[k] > counts[side]:
			side = k
	return side


static func _subdivide(plan: CityPlan, cfg: CampaignConfigData, hq_lots: int, cell_id: StringName, px_per_bu: float) -> Dictionary:
	var ras: CityA2Raster = plan.a2
	var R := plan.rect
	if plan.terrain != null:
		plan.terrain.lot_slopes(R)  # PG4p: the lot-centre slopes, made once (slope_at reads them)
	var w := R.size.x
	var n := w * R.size.y
	var kind := PackedByteArray()
	kind.resize(n)
	var rank := PackedByteArray()
	rank.resize(n)
	var plazas := {}
	var rects := plan.hq_rects(hq_lots)
	var hq_ids: Array = rects.keys()
	IdSort.sort_ids(hq_ids)
	for id: StringName in hq_ids:
		if id == cell_id:
			continue
		var r: Rect2i = (rects[id] as Rect2i).intersection(R)
		for j in range(r.position.y, r.end.y):
			for i in range(r.position.x, r.end.x):
				var k := (j - R.position.y) * w + (i - R.position.x)
				kind[k] = K_PLAZA
				plazas[k] = id
	var zone := _site_zone(plan, cfg.city_a2_sprawl_site_keep)
	for k in n:
		if kind[k] != K_GROUND:
			continue
		var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
		var rr := ras.road_rank(l.x, l.y)
		if rr > 0:
			kind[k] = K_STREET
			rank[k] = rr
		elif ras.is_water(l.x, l.y):
			kind[k] = K_WATER
		elif ras.is_park(l.x, l.y):
			kind[k] = K_PARK
		elif plan.terrain != null and ras.territory(l.x, l.y) == &"" and plan.terrain.outside_ring(l.x + 0.5, l.y + 0.5) > cfg.city_a2_sprawl_streets and _bare(plan.terrain, cfg, l, zone) and not _near_site(plan, l):
			# CITY-A2 r2: open Sprawl land past the suburbs gets no local streets either (no street grid to the rect's edge;
			# within `city_a2_sprawl_streets` lots of the ring the streets stay, the Sites' routes run on them).
			kind[k] = K_BARE
	var base := kind.duplicate()  # the kinds before the local grid is painted (what a street given back returns to)
	var rng := RngStreams.make_stream(plan.city_seed, RngStreams.CITY_BLOCKS_STREAM)
	# Local streets: a seeded spacing and phase per A2 district (index 0 = outside every district); with the P1 street hierarchy one
	# global grid of arterial and local lines instead.
	var grid: Array[Vector4i] = []
	if cfg.pg_streets_graph and cfg.pg_heights_from_field:
		pg_warm(plan, hq_lots, cell_id)
	var pg_cs: CityStreets = pg_streets(plan, hq_lots, cell_id) if cfg.pg_streets_graph else null
	var hier := cfg.city_a2_arterial_lots.y > 0 and pg_cs == null
	var xl := {}
	var yl := {}
	if hier:
		xl = _axis_lines(cfg, rng, R.position.x, R.end.x)
		yl = _axis_lines(cfg, rng, R.position.y, R.end.y)
	elif pg_cs == null:
		for d in ras.a2.districts.size() + 1:
			var sx := rng.randi_range(cfg.city_a2_block_lots.x, cfg.city_a2_block_lots.y)
			var sy := rng.randi_range(cfg.city_a2_block_lots.x, cfg.city_a2_block_lots.y)
			grid.append(Vector4i(sx, sy, rng.randi_range(0, sx - 1), rng.randi_range(0, sy - 1)))
	var art := PackedByteArray()  # 1 = an arterial street lot (its traffic class)
	art.resize(n)
	if pg_cs != null:
		# PG3: the street lines come from the street graph (the derived lot raster: its network classes are whole street lots; locals,
		# lanes and service roads are bands inside the block lots).
		var net := pg_cs.network_cells()
		for k in n:
			if net[k] == 1 and kind[k] == K_GROUND:
				kind[k] = K_STREET
				if pg_cs.cls[k] <= CityStreets.ARTERIAL:
					art[k] = 1
	# They run through parks and bridge rivers; every A2 district border is a street on both sides (the grids of two
	# districts meet on it, so the streets stay one network).
	for k in (n if pg_cs == null else 0):
		var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
		if not (kind[k] == K_GROUND or (kind[k] == K_PARK and not cfg.city_a2_park_clear) or (kind[k] == K_WATER and ras.is_river(l.x, l.y) and not (cfg.city_a2_park_clear and ras.is_park(l.x, l.y)))):
			continue
		var di := int(ras.district[ras.index(l.x, l.y)])
		var line := false
		if hier:
			line = xl.has(l.x) or yl.has(l.y)
			if int(xl.get(l.x, 0)) == 2 or int(yl.get(l.y, 0)) == 2:
				art[k] = 1
		else:
			var g := grid[di]
			line = posmod(l.x - g.z, g.x) == 0 or posmod(l.y - g.w, g.y) == 0
		if not line and kind[k] != K_WATER:
			for d: Vector2i in DIRS:
				if int(ras.district[ras.index(l.x + d.x, l.y + d.y)]) != di:
					line = true
					break
		if line:
			kind[k] = K_STREET
	# A Site in a park gets its building: the park lots round it (3 x 3) are built on.
	for l: Vector2i in plan.a2_sites:
		for dj in range(-1, 2):
			for di in range(-1, 2):
				var q := l + Vector2i(di, dj)
				if R.has_point(q) and kind[(q.y - R.position.y) * w + (q.x - R.position.x)] == K_PARK:
					kind[(q.y - R.position.y) * w + (q.x - R.position.x)] = K_GROUND
	# CITY-A2 r2: open land (no building; the streets stay, the Sites' routes need them): high or steep ground, the sprawl
	# thinning past the outer ring.
	if plan.terrain != null:
		for k in n:
			if kind[k] == K_GROUND:
				var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
				if _bare(plan.terrain, cfg, l, zone) and not _near_site(plan, l):
					kind[k] = CityA2Corridors.open_kind(plan, cfg, l)  # high or steep ground: a hillside park inside the dense zone
	# CITY-A2 r2: the elevated roads' corridors (art-pass zoning `clear`): no building within `city_a2_corridor` lots of a
	# ring / motorway / truck road's lots (streets still cross under the decks).
	# BASE3: the lots this rule cleared that lie beside (4-neighbour of) a road lot of a deck class: PG6's `_fill_open` must not turn
	# them back into building ground (the deck never runs over built lots). The corner-touching ones stay PG6's.
	var reach_clear := {}
	var cleared_by_reach := {}
	var beside_road := {}
	for rd: Dictionary in ras.a2.roads:
		var reach: int = int(cfg.city_a2_corridor.get(rd["class"], 0))
		if reach <= 0 or not ras.road_lots.has(rd["id"]):
			continue
		for l: Vector2i in ras.road_lots[rd["id"]]:
			for dj in range(-reach, reach + 1):
				for di in range(-reach, reach + 1):
					var q := l + Vector2i(di, dj)
					if R.has_point(q):
						var kq := (q.y - R.position.y) * w + (q.x - R.position.x)
						if kind[kq] == K_GROUND and not _near_site(plan, q):
							kind[kq] = CityA2Corridors.open_kind(plan, cfg, q)
							cleared_by_reach[q] = true
						if di == 0 or dj == 0:
							beside_road[q] = true
	for q: Vector2i in beside_road:
		if cleared_by_reach.has(q):
			reach_clear[q] = true
	# City layout P0 rule 1: no building within `city_a2_corridor_m` metres of a drawn highway, rail, wall or ramp polyline
	# (a Site's own lot keeps its building; the cleared lots are open land, the streets under the decks stay).
	var corr_all := CityA2Corridors.lot_set(plan, cfg, CityView3D.CONFIG, R)
	# A Site keeps a building within `art_site_bid_reach_lots`. Only a Site with no ground lot outside the corridors in reach keeps
	# one corridor lot built: its own lot when that is ground, else its ground neighbours.
	var kept := {}
	var reach := CityView3D.CONFIG.art_site_bid_reach_lots
	var site_list: Array = plan.a2_sites.keys()
	site_list.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y if p.y != q.y else p.x < q.x)
	for sl: Vector2i in site_list:
		if not corr_all.has(sl) and not _near_lot_in(corr_all, sl, 1):
			continue
		var served := false
		for dj in range(-reach, reach + 1):
			for di in range(-reach, reach + 1):
				var q := sl + Vector2i(di, dj)
				if R.has_point(q) and not corr_all.has(q) and kind[(q.y - R.position.y) * w + (q.x - R.position.x)] == K_GROUND:
					served = true
					break
			if served:
				break
		if served:
			continue
		for dj in range(-1, 2):
			for di in range(-1, 2):
				var q := sl + Vector2i(di, dj)
				if corr_all.has(q) and R.has_point(q) and kind[(q.y - R.position.y) * w + (q.x - R.position.x)] == K_GROUND \
						and (q == sl or kind[(sl.y - R.position.y) * w + (sl.x - R.position.x)] != K_GROUND):
					kept[q] = true
	var corr := corr_all.duplicate()  # the lots the corridors really clear
	for l: Vector2i in kept:
		corr.erase(l)
	# COV1: with the corridor footprint rule the parcels are clipped to the corridors (CityParcels' capsules), the lots stay ground.
	var geom := cfg.city_a2_coverage_first and cfg.pg_parcels and pg_cs != null
	# COV2: a Site lot the corridor clears (not kept) stays cleared under the footprint rule too: its whole-lot marker building would
	# stand under the wall / deck (the view hid it: test_city_layout_p1 wall route); the Site's building stands within reach instead.
	for l: Vector2i in corr:
		var kc := (l.y - R.position.y) * w + (l.x - R.position.x)
		if kind[kc] == K_GROUND and (not geom or plan.a2_sites.has(l)):
			kind[kc] = CityA2Corridors.open_kind(plan, cfg, l)
	# LOOK L5 (designer 2026-10-20): the buildings back off the sea: no building within `city_a2_coast_setback` lots of a
	# sea lot (rivers keep their frontage; a Site keeps its building).
	var sb := cfg.city_a2_coast_setback
	if sb > 0 and cfg.city_a2_waterfront_lots <= 0:
		var setback: Array[int] = []
		for k in n:
			if kind[k] != K_GROUND:
				continue
			var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
			if plan.a2_sites.has(l):
				continue
			# A street's frontage stays: the netrun's street route needs its buildings (NA-23 frontage layers).
			if _street(kind, R, l + Vector2i(1, 0)) or _street(kind, R, l + Vector2i(-1, 0)) \
					or _street(kind, R, l + Vector2i(0, 1)) or _street(kind, R, l + Vector2i(0, -1)):
				continue
			var near_sea := false
			for dj in range(-sb, sb + 1):
				for di in range(-sb, sb + 1):
					if ras.is_water(l.x + di, l.y + dj) and not ras.is_river(l.x + di, l.y + dj):
						near_sea = true
						break
				if near_sea:
					break
			if near_sea:
				setback.append(k)
		for k in setback:
			kind[k] = K_BARE
	# P1 rules 9-11 (waterfront band, river infill): the first lot from the sea and from a river is a promenade / embankment park,
	# the lots within `city_a2_waterfront_lots` / `city_a2_river_reach` are low-rise (the height factors below).
	var d_sea := PackedByteArray()
	var d_riv := PackedByteArray()
	if cfg.city_a2_height_block > 0 or cfg.city_a2_waterfront_lots > 0 or cfg.city_a2_river_reach > 0:
		var s_sea := PackedByteArray()
		var s_riv := PackedByteArray()
		s_sea.resize(n)
		s_riv.resize(n)
		for k in n:
			var wv := ras.water[ras.index(R.position.x + k % w, R.position.y + k / w)]
			if wv == CityA2Raster.SEA:
				s_sea[k] = 1
			elif wv == CityA2Raster.RIVER:
				s_riv[k] = 1
		d_sea = CityLowRise.dist_field(R, s_sea, DIST_CAP)
		d_riv = CityLowRise.dist_field(R, s_riv, DIST_CAP)
		for k in n:
			var wl := Vector2i(R.position.x + k % w, R.position.y + k / w)
			if kind[k] == K_GROUND and ((cfg.city_a2_waterfront_lots > 0 and d_sea[k] <= 1) or (cfg.city_a2_river_reach > 0 and d_riv[k] <= 1)) \
					and not _site_ring(plan, wl):
				kind[k] = K_PARK
			elif kind[k] == K_BARE and cfg.city_a2_waterfront_lots > 0 and d_sea[k] <= cfg.city_a2_waterfront_lots and not plan.a2_sites.has(wl):
				kind[k] = K_PARK  # the bare apron inside the band is promenade too
		# P1 rule 9: no lone building on the shore apron: a ground lot within `city_a2_apron_lots` of the sea with no other ground lot
		# within `city_a2_apron_radius` stays open (a Site's lot keeps its building).
		if cfg.city_a2_apron_lots > 0:
			var lone: Array[int] = []
			var rad := cfg.city_a2_apron_radius
			for k in n:
				var al := Vector2i(R.position.x + k % w, R.position.y + k / w)
				# Round 41: the edge of the raster counts as the shore too (the bay is the land past it): a lone building within `apron_lots` of the rect edge stays open.
				var edge_d := mini(mini(al.x - R.position.x, R.end.x - 1 - al.x), mini(al.y - R.position.y, R.end.y - 1 - al.y))
				if kind[k] != K_GROUND or (d_sea[k] > cfg.city_a2_apron_lots and edge_d > cfg.city_a2_apron_lots):
					continue
				if plan.a2_sites.has(al):
					continue
				var alone := true
				for dj in range(-rad, rad + 1):
					for di in range(-rad, rad + 1):
						var q := al + Vector2i(di, dj)
						if (di != 0 or dj != 0) and R.has_point(q) and kind[(q.y - R.position.y) * w + (q.x - R.position.x)] == K_GROUND:
							alone = false
							break
					if not alone:
						break
				if alone:
					lone.append(k)
			for k in lone:
				kind[k] = CityA2Corridors.open_kind(plan, cfg, Vector2i(R.position.x + k % w, R.position.y + k / w))
	# LOOK L5 (designer 2026-10-20): a local street with no building lot within `city_a2_prune_streets` lots is open land
	# too (no empty street blocks round parks and the city's edge; a Site's streets stay).
	var pr := cfg.city_a2_prune_streets
	if pr > 0 and plan.terrain != null:
		var drop: Array[int] = []
		for k in n:
			if kind[k] != K_STREET or rank[k] != 0:
				continue
			var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
			if zone.has(l) or _near_site(plan, l):
				continue
			var built := false
			for dj in range(-pr, pr + 1):
				for di in range(-pr, pr + 1):
					var q := l + Vector2i(di, dj)
					if R.has_point(q) and kind[(q.y - R.position.y) * w + (q.x - R.position.x)] == K_GROUND:
						built = true
						break
				if built:
					break
			if not built:
				drop.append(k)
		for k in drop:
			kind[k] = CityA2Corridors.open_kind(plan, cfg, Vector2i(R.position.x + k % w, R.position.y + k / w))
	# City layout P0 rules 2-4 and 17: street hygiene (sea, dead ends, islands, Sites, stations), then the street records.
	var flagged := {}
	var street_info := {}
	if cfg.city_a2_hygiene_sweeps > 0:
		var tidy := CityA2Streets.tidy(plan, cfg, kind, rank, base, corr, zone)
		flagged = tidy["flagged"]
		street_info = tidy["info"]
	# P1 rule 9 (parks bounded by streets, not cut): a one-lot park sliver with a street on both lateral sides is no park. Under a
	# deck (corridor lot) it becomes a street lot (a service lane joining the two streets); elsewhere it is built on unless the ground
	# is too steep. The Solace lawn and a Site ring keep their kind.
	if cfg.city_a2_park_sliver:
		var slivers: Array[int] = []
		for k in n:
			if kind[k] != K_PARK:
				continue
			var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
			if ras.territory(l.x, l.y) == CitySolaceDistrict.TERR or _site_ring(plan, l):
				continue
			if (_street(kind, R, l + Vector2i(1, 0)) and _street(kind, R, l + Vector2i(-1, 0))) \
					or (_street(kind, R, l + Vector2i(0, 1)) and _street(kind, R, l + Vector2i(0, -1))):
				slivers.append(k)
		for k in slivers:
			var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
			if corr.has(l):
				kind[k] = K_STREET
				flagged[l] = "service_lane"
			elif plan.terrain == null or not _bare(plan.terrain, cfg, l, zone):
				kind[k] = K_GROUND
	# Streets: their axis from their street neighbours, ink and traffic.
	var streets := {}
	var traffic_of := {}
	for c: StringName in CityPlanA2.ROAD_CLASSES:
		traffic_of[CityPlanA2.ROAD_CLASSES.find(c) + 1] = float(cfg.city_a2_traffic.get(c, cfg.city_a2_traffic[&"local"]))
	traffic_of[0] = float(cfg.city_a2_traffic[&"local"])
	for k in n:
		if kind[k] != K_STREET:
			continue
		var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
		var ai := _street(kind, R, l + Vector2i(0, 1)) or _street(kind, R, l + Vector2i(0, -1))
		var aj := _street(kind, R, l + Vector2i(1, 0)) or _street(kind, R, l + Vector2i(-1, 0))
		if not ai and not aj:
			aj = true
		var rec := {"lot": l, "along_i": ai, "along_j": aj, "col": Color.BLACK, "traffic": 0.0}
		var t := ras.territory(l.x, l.y)
		var corp := t != &"" and t != cell_id and rng.randf() < cfg.city_a2_corp_ink_share
		var ink := Palette.corp_color(t) if corp else NeonCity.INKS[rng.randi() % NeonCity.INKS.size()]
		if not (ai and aj):
			rec["col"] = ink
			rec["traffic"] = traffic_of[int(rank[k])] if rank[k] != 0 or art[k] == 0 else traffic_of[4]
		streets[k] = rec
	# P1 rule 8: distance to the nearest park, for the edge step-down.
	var d_park := PackedByteArray()
	if cfg.city_a2_height_block > 0:
		var s_park := PackedByteArray()
		s_park.resize(n)
		for k in n:
			if kind[k] == K_PARK:
				s_park[k] = 1
		d_park = CityLowRise.dist_field(R, s_park, DIST_CAP)
	# Buildings: row order; a lot may merge with its east or south neighbour.
	var cells: Array = []
	var front := {}
	var owner := PackedInt32Array()
	owner.resize(n)
	owner.fill(-1)
	var hq_centres: Array[Vector2] = []
	for id: StringName in hq_ids:
		if id != cell_id:
			hq_centres.append(_centre(rects[id], hq_lots))
	# PG2: the density field that drives building heights when the switch is on (null = today's multiplier chain).
	var pg_field: CityDensityField = null
	if cfg.pg_heights_from_field:
		pg_field = pg_data(plan, hq_lots, cell_id).get("density")
	# PG4: with the parcel switch the lots of the blocks take S4 / S5 buildings after this loop; the loop keeps only the lots that stay a
	# whole-lot building: a Site's lot (its parcel is fixed) and the Solace district (re-laid by CitySolaceDistrict).
	var use_parcels := cfg.pg_parcels and pg_cs != null and pg_field != null
	for k in n:
		if kind[k] != K_GROUND or owner[k] >= 0:
			continue
		var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
		if use_parcels and not plan.a2_sites.has(l) and ras.territory(l.x, l.y) != CitySolaceDistrict.TERR:
			continue
		var cell := Rect2i(l, Vector2i.ONE)
		var fm := false
		if cfg.city_a2_frontage_merge and not plan.a2_sites.has(l):
			# P1 rule 12 (light): a lot and its east or south neighbour, exactly one of which has a street beside it, share a building.
			var fl := _fronted(kind, R, l)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var q := l + d
				if R.has_point(q):
					var kq := (q.y - R.position.y) * w + (q.x - R.position.x)
					if kind[kq] == K_GROUND and owner[kq] < 0 and ras.territory(q.x, q.y) == ras.territory(l.x, l.y) \
							and not plan.a2_sites.has(q) and fl != _fronted(kind, R, q):
						cell = Rect2i(l, Vector2i.ONE + d)
						fm = true
						break
		if rng.randf() < cfg.city_a2_merge_share and not fm:
			var d := Vector2i(1, 0) if rng.randi() % 2 == 0 else Vector2i(0, 1)
			var q := l + d
			if R.has_point(q):
				var kq := (q.y - R.position.y) * w + (q.x - R.position.x)
				if kind[kq] == K_GROUND and owner[kq] < 0 and ras.territory(q.x, q.y) == ras.territory(l.x, l.y) \
						and not plan.a2_sites.has(q) and not plan.a2_sites.has(l):
					cell = Rect2i(l, Vector2i.ONE + d)
		var ci := cells.size()
		for j in range(cell.position.y, cell.end.y):
			for i in range(cell.position.x, cell.end.x):
				var kk := (j - R.position.y) * w + (i - R.position.x)
				owner[kk] = ci
				kind[kk] = K_BUILDING
		var f := cell.end - Vector2i.ONE
		front[(f.y - R.position.y) * w + (f.x - R.position.x)] = ci
		var on_street := _street(kind, R, l + Vector2i(1, 0)) or _street(kind, R, l + Vector2i(-1, 0)) \
				or _street(kind, R, l + Vector2i(0, 1)) or _street(kind, R, l + Vector2i(0, -1))
		var near_hq := false
		for id: StringName in rects:
			if (rects[id] as Rect2i).grow(cfg.city_a2_spike_hq_clear).intersects(cell):
				near_hq = true
				break
		var hmul := 1.0
		if cfg.city_a2_height_block > 0:
			var dp := DIST_CAP
			var dsea := DIST_CAP
			var driv := DIST_CAP
			for j in range(cell.position.y, cell.end.y):
				for i in range(cell.position.x, cell.end.x):
					var kk2 := (j - R.position.y) * w + (i - R.position.x)
					dp = mini(dp, d_park[kk2])
					dsea = mini(dsea, d_sea[kk2])
					driv = mini(driv, d_riv[kk2])
			# Round 41: the raster's edge is the bay's shore (the land past it is the bay): the outermost lots step down like a waterfront.
			dsea = mini(dsea, maxi(mini(mini(cell.position.x - R.position.x, R.end.x - cell.end.x), mini(cell.position.y - R.position.y, R.end.y - cell.end.y)), 0) + 1)
			var es := cfg.city_a2_edge_step
			var de := maxi(mini(dp, mini(dsea, driv)), 1)
			hmul = lerpf(es.x, 1.0, clampf(float(de - 1) / maxf(es.y - 1.0, 1.0), 0.0, 1.0))
			if cfg.city_a2_waterfront_lots > 0 and dsea <= cfg.city_a2_waterfront_lots:
				hmul = minf(hmul, cfg.city_a2_waterfront_k)
			if cfg.city_a2_river_reach > 0 and driv <= cfg.city_a2_river_reach:
				hmul = minf(hmul, cfg.city_a2_river_k)
			if ras.territory(cell.end.x - 1, cell.end.y - 1) == CitySolaceDistrict.TERR:
				hmul = 1.0  # Solace sits in its lawn: its blocks scale the plain A2 range (city_sol_height_k), not the park step-down
		cells.append({"cell": cell, "extrusions": _extrusions(ras, cfg, cell, cell_id, hq_centres, px_per_bu, rng, plan.terrain, plan.a2_sites,
			on_street, near_hq, false, hmul, plan.city_seed & 0xffff, _corridor_low_k(cfg, corr_all, cell), pg_field)})
	var alias := {}
	if use_parcels:
		_fill_open(plan, pg_cs, kind, corr, reach_clear)
		alias = _parcel_cells(plan, cfg, hq_lots, cell_id, px_per_bu, pg_cs, pg_field, kind, front, cells, {} if geom else corr,
			CityA2Corridors.capsules(plan, cfg, CityView3D.CONFIG) if geom else [])
	var open_lots := {}
	if use_parcels:
		open_lots = _settle_open(plan, cfg, cell_id, px_per_bu, pg_cs, pg_field, kind, front, cells, rects, hq_centres, corr, corr_all, geom)
	var res :={"open_lots": open_lots, "rect": R, "frontage_alias": alias, "kind": kind, "streets": streets, "plazas": plazas, "cells": cells, "front": front, "sites": plan.a2_sites,
		"flagged": flagged, "street_info": street_info, "corridor_kept": kept}
	# Solace district layout (A-069 / A-070): the Solace territory re-laid after every other lot (and every draw) is final.
	# P1 rule 7: steer the low-rise share first, on the cells outside Solace (the lawn district has its own heights, and nothing outside it
	# may depend on whether its layout pass runs).
	if cfg.city_a2_low_target.y > 0.0 and not use_parcels:
		_steer_low_rise(res, plan, cfg, hq_centres)
	CitySolaceDistrict.apply(res, plan, cfg, hq_lots, cell_id, px_per_bu)
	if use_parcels:
		seat_site_undergrounds(res, plan, cfg, pg_cs.mpc, pg_field.cfg.bu_per_m() * px_per_bu, cell_id)
		seat_open_undergrounds(res, plan, cfg, pg_cs.mpc, pg_field.cfg.bu_per_m() * px_per_bu, cell_id)
		attach_fields(res, plan, pg_cs.zones, pg_field, pg_field.cfg.bu_per_m() * px_per_bu)
	return res


## BASE3: every extrusion of a lot record that carries no S5 building (`bid`: a PG6 infill building, a Site's raster building, an
## underground entrance, a Solace lawn building) gets the field record of `CityInfillField` ("fld", with its part and part count), so
## the A-208 look reads it like a stack building's. `kb`: height px per metre.
static func attach_fields(res: Dictionary, plan: CityPlan, zones: CityZoneMap, density: CityDensityField, kb: float) -> void:
	var bcfg := load(CityBuildingsConfigData.CONFIG_PATH) as CityBuildingsConfigData
	var look := load(CityLookConfigData.CONFIG_PATH) as CityLookConfigData
	for rec: Dictionary in res["cells"]:
		var top := 0.0
		var todo: Array = []
		for e: Dictionary in rec["extrusions"]:
			if e.has("bid"):
				continue
			todo.append(e)
			top = maxf(top, float(e["z0"]) + float(e["h"]))
		if todo.is_empty():
			continue
		var cell: Rect2i = rec["cell"]
		var k := zones.index(cell.position.x, cell.position.y)
		if k < 0:
			continue
		var fld := CityInfillField.make(plan.city_seed, cell.position, k, top / kb, zones, density, bcfg, look)
		for n in todo.size():
			var e: Dictionary = todo[n]
			e["fld"] = fld
			e["part"] = n
			e["parts_n"] = todo.size()


## PG4s: every Site with no surface building within `art_site_bid_reach_lots` (the bid reach of `NetrunArtExport.site_bid`: a building
## record of `res["cells"]` or an HQ plaza lot) gets an underground building on its own lot (`seat_underground`). With the procgen stack
## a Site's lot can be a lot of the street graph's network (a street lot, no block lot), so S4 / S5 give it no parcel: the Site keeps
## its place on the map through the entrance and its basements, and the street raster stays as it is. Returns the seated lots.
static func seat_site_undergrounds(res: Dictionary, plan: CityPlan, cfg: CampaignConfigData, mpc: float, kb: float, cell_id: StringName) -> Array[Vector2i]:
	var R: Rect2i = res["rect"]
	var kind: PackedByteArray = res["kind"]
	# The lots the model will hold a building on: what `CityLayoutRecorder` records (a lot of the front map that is no plaza or street).
	var held := {}
	var cells: Array = res["cells"]
	var streets_in: Dictionary = res["streets"]
	var plazas_in: Dictionary = res["plazas"]
	var front: Dictionary = res["front"]
	for k: int in front:
		if plazas_in.has(k) or streets_in.has(k):
			continue
		for e: Dictionary in cells[front[k]]["extrusions"]:
			var cell: Rect2i = e["cell"]
			for j in range(cell.position.y, cell.end.y):
				for i in range(cell.position.x, cell.end.x):
					held[Vector2i(i, j)] = true
	var reach: int = CityView3D.CONFIG.art_site_bid_reach_lots
	var site_list: Array = plan.a2_sites.keys()
	site_list.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y if p.y != q.y else p.x < q.x)
	var seated: Array[Vector2i] = []
	for sl: Vector2i in site_list:
		if not R.has_point(sl):
			continue
		var served := false
		for dj in range(-reach, reach + 1):
			for di in range(-reach, reach + 1):
				var q := sl + Vector2i(di, dj)
				if held.has(q) or (R.has_point(q) and kind[(q.y - R.position.y) * R.size.x + (q.x - R.position.x)] == K_PLAZA):
					served = true
					break
			if served:
				break
		if served:
			continue
		if seat_underground(res, plan, cfg, sl, mpc, kb, cell_id) >= 0:
			held[sl] = true
			seated.append(sl)
	return seated


## S8U (designer 2026-11-18, "we can supplement empty lots by utilizing underground buildings"): `open_underground_share` of the open
## lots (`res["open_lots"]`) whose type is in `open_underground_kinds` (never a park or a monument) get an underground building through
## `seat_underground`. The lots are drawn in order of `CITY_OPEN_UNDERGROUND_STREAM` (ties: lot row, then column); a lot with no side on
## a street, or none whose entrance clears the lot's props (`CityOpenLotKit.prop_rects`), is skipped and the next one takes its place.
## The entrance stands at the lot's edge facing the street (sides in order N, E, S, W). Returns the seated lots.
static func seat_open_undergrounds(res: Dictionary, plan: CityPlan, cfg: CampaignConfigData, mpc: float, kb: float, cell_id: StringName) -> Array[Vector2i]:
	var seated: Array[Vector2i] = []
	var zcfg := load(CityZonesConfigData.CONFIG_PATH) as CityZonesConfigData
	var open: Dictionary = res["open_lots"]
	if open.is_empty() or zcfg.open_underground_share <= 0.0:
		return seated
	var R: Rect2i = res["rect"]
	var kind: PackedByteArray = res["kind"]
	var bcfg := load(CityBuildingsConfigData.CONFIG_PATH) as CityBuildingsConfigData
	var half := bcfg.underground_entrance_m / mpc * 0.5
	var cand: Array = []  # [draw, lot]
	for l: Vector2i in open:
		if zcfg.open_underground_kinds.has(open[l]):
			cand.append([CityDraw.make(plan.city_seed, RngStreams.CITY_OPEN_UNDERGROUND_STREAM, ["pick", l.x, l.y]).u(), l])
	cand.sort_custom(func(a: Array, b: Array) -> bool:
		if float(a[0]) != float(b[0]):
			return float(a[0]) < float(b[0])
		var p: Vector2i = a[1]
		var q: Vector2i = b[1]
		return p.y < q.y if p.y != q.y else p.x < q.x)
	var quota := int(round(zcfg.open_underground_share * cand.size()))
	for c: Array in cand:
		if seated.size() >= quota:
			break
		var l: Vector2i = c[1]
		var props := CityOpenLotKit.prop_rects(open[l])
		for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			if not _street(kind, R, l + d):
				continue
			var off := Vector2(d) * (0.5 - CityOpenLotKit.EDGE_MARGIN - (half.y if d.x == 0 else half.x))
			var box := Rect2(off - half, half * 2.0)
			var clear := true
			for pr: Rect2 in props:
				if pr.intersects(box):
					clear = false
					break
			if clear and seat_underground(res, plan, cfg, l, mpc, kb, cell_id, off) >= 0:
				seated.append(l)
				break
	return seated


## PG4s, the hook for S8: seats an underground building (`CityUndergroundSeat`) on lot `lot`: a lot record (`res["cells"]`) with the
## surface entrance as its one extrusion and the key "underground" (the basement levels), the lot's kind unchanged. Returns the record
## index, or -1 when the lot already holds a record or lies outside the raster. `kb`: height px per metre.
static func seat_underground(res: Dictionary, plan: CityPlan, cfg: CampaignConfigData, lot: Vector2i, mpc: float, kb: float, cell_id: StringName,
		offset_lots: Vector2 = Vector2.ZERO) -> int:
	var R: Rect2i = res["rect"]
	var cells: Array = res["cells"]
	var front: Dictionary = res["front"]
	if not R.has_point(lot):
		return -1
	var kk := (lot.y - R.position.y) * R.size.x + (lot.x - R.position.x)
	if front.has(kk) or (res["plazas"] as Dictionary).has(kk):
		return -1
	var rec := CityUndergroundSeat.make(plan.city_seed, lot, mpc, load(CityBuildingsConfigData.CONFIG_PATH) as CityBuildingsConfigData, offset_lots)
	var base := PackedVector2Array()
	for p: Vector2 in rec["entrance"]:
		base.append(p / mpc)
	var terr: StringName = plan.a2.territory(lot.x, lot.y) if plan.a2 != null else &""
	var seed_i: int = ArtSeed.derive(plan.city_seed, "underground_ink", [lot.x, lot.y]) & 0x7fffffff
	var cell_r := Rect2i(lot, Vector2i.ONE)
	cells.append({"cell": cell_r, "underground": int(rec["levels"]), "extrusions": [{"base": base, "z0": 0.0,
		"h": float(rec["entrance_h_m"]) * kb, "taper": 1.0, "ink": _parcel_ink(cfg, seed_i, terr, cell_id), "terr": terr,
		"key": seed_i, "cell": cell_r}]})
	front[kk] = cells.size() - 1
	return cells.size() - 1


## PG6 (designer 2026-11-19, "the city is supposed to be dense"): the lots the raster left open by chance (K_BARE outside the corridors'
## cleared lots and the Solace territory, not a Site) that hold an open block cell of the street graph (`CityStreets.open`, no street
## class) turn K_GROUND, so S4 / S5 put parcels and buildings on them at their block's land use. Returns lot -> true (the turned lots).
static func _fill_open(plan: CityPlan, cs: CityStreets, kind: PackedByteArray, corr: Dictionary, reach_clear: Dictionary = {}) -> Dictionary:
	var zcfg := load(CityZonesConfigData.CONFIG_PATH) as CityZonesConfigData
	var out := {}
	if not zcfg.open_fill:
		return out
	var R := plan.rect
	var w := R.size.x
	for k in kind.size():
		if kind[k] != K_BARE:
			continue
		var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
		if corr.has(l) or reach_clear.has(l) or plan.a2_sites.has(l) or plan.a2.territory(l.x, l.y) == CitySolaceDistrict.TERR or not cs.block_cell(l.x, l.y) \
				or not _in_ring(plan, l):
			continue
		kind[k] = K_GROUND
		out[l] = true
	return out


## PG6: the open lots after S4 / S5. Block ground (K_GROUND / K_BUILDING, no street class of the street graph, no Site, not the Solace
## territory) and the bare lots inside the outer ring (not the corridors' cleared lots) count as LAND; a land lot with no surface
## building (no record homed there, no base footprint over its centre) is OPEN. `open_lot_share` x land of them stay open: every bare
## one (it holds no block), then the ground ones in order of a seeded draw per lot (ties: row order); every other open ground lot
## takes a whole-lot building (`_extrusions`, the path a Site's lot takes). Each lot left open draws its dressing type from
## `open_lot_weights` (a park turns K_PARK: CityParkKit lays its lawn). Returns lot -> type (OPEN_TYPES), the view's CityOpenLotKit.
static func _settle_open(plan: CityPlan, cfg: CampaignConfigData, cell_id: StringName, px_per_bu: float, cs: CityStreets,
		field: CityDensityField, kind: PackedByteArray, front: Dictionary, cells: Array, rects: Dictionary, hq_centres: Array[Vector2],
		corr: Dictionary, corr_all: Dictionary, geom: bool = false) -> Dictionary:
	var zcfg := load(CityZonesConfigData.CONFIG_PATH) as CityZonesConfigData
	var out := {}
	if not zcfg.open_fill:
		return out
	var R := plan.rect
	var w := R.size.x
	var ras := plan.a2
	var covered := PackedByteArray()
	covered.resize(kind.size())
	for k: int in front:
		var rec: Dictionary = cells[front[k]]
		if rec.has("underground"):
			continue
		var cr: Rect2i = rec["cell"]
		for j in range(cr.position.y, cr.end.y):
			for i in range(cr.position.x, cr.end.x):
				if R.has_point(Vector2i(i, j)):
					covered[(j - R.position.y) * w + (i - R.position.x)] = 1
		for e: Dictionary in rec["extrusions"]:
			if float(e["z0"]) > 0.0:
				continue
			var base: PackedVector2Array = e["base"]
			var lo := base[0]
			var hi := base[0]
			for p in base:
				lo = lo.min(p)
				hi = hi.max(p)
			for j in range(floori(lo.y - 0.5), ceili(hi.y - 0.5) + 1):
				for i in range(floori(lo.x - 0.5), ceili(hi.x - 0.5) + 1):
					if R.has_point(Vector2i(i, j)) and Geometry2D.is_point_in_polygon(Vector2(i + 0.5, j + 0.5), base):
						covered[(j - R.position.y) * w + (i - R.position.x)] = 1
	var land := 0
	var bare: Array[Vector2i] = []
	var ground: Array = []  # [draw, k]
	for k in kind.size():
		var kd := kind[k]
		if kd != K_GROUND and kd != K_BUILDING and kd != K_BARE:
			continue
		var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
		if plan.a2_sites.has(l) or ras.territory(l.x, l.y) == CitySolaceDistrict.TERR or not _in_ring(plan, l):
			continue
		if kd == K_BARE:
			if corr.has(l):
				continue
			land += 1
			bare.append(l)
			continue
		if cs.class_at(l.x, l.y) != CityStreets.NONE and covered[k] == 0:
			continue  # a local street's lot: the road band with the two blocks' edges
		if geom and corr.has(l) and covered[k] == 0:
			continue  # COV1: a corridor lot whose parcels the corridor's footprint dropped (no whole-lot building under a deck)
		land += 1
		if covered[k] == 0:
			ground.append([CityDraw.make(plan.city_seed, RngStreams.CITY_OPEN_LOTS_STREAM, ["keep", l.x, l.y]).u(), k])
	ground.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) if float(a[0]) != float(b[0]) else int(a[1]) < int(b[1]))
	var quota := int(round(minf(zcfg.open_lot_share, CityZonesConfigData.OPEN_SHARE_MAX) * land))
	var keep: Array[Vector2i] = bare.duplicate()
	for g: Array in ground:
		var k: int = g[1]
		var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
		if keep.size() < quota:
			keep.append(l)
			continue
		var cell := Rect2i(l, Vector2i.ONE)
		var on_street := _street(kind, R, l + Vector2i(1, 0)) or _street(kind, R, l + Vector2i(-1, 0)) \
				or _street(kind, R, l + Vector2i(0, 1)) or _street(kind, R, l + Vector2i(0, -1))
		var near_hq := false
		for id: StringName in rects:
			if (rects[id] as Rect2i).grow(cfg.city_a2_spike_hq_clear).intersects(cell):
				near_hq = true
				break
		var rng := RngStreams.make_stream(ArtSeed.derive(plan.city_seed, String(RngStreams.CITY_OPEN_LOTS_STREAM), ["infill", l.x, l.y]),
			RngStreams.CITY_OPEN_LOTS_STREAM)
		var ci := cells.size()
		cells.append({"cell": cell, "extrusions": _extrusions(ras, cfg, cell, cell_id, hq_centres, px_per_bu, rng, plan.terrain, plan.a2_sites,
			on_street, near_hq, false, 1.0, plan.city_seed & 0xffff, _corridor_low_k(cfg, corr_all, cell), field)})
		front[k] = ci
		kind[k] = K_BUILDING
	var wsum := 0.0
	for t: StringName in CityZonesConfigData.OPEN_TYPES:
		wsum += float(zcfg.open_lot_weights.get(t, 0.0))
	for l: Vector2i in keep:
		# PG6c: a park between two streets (W+E or N+S) is the lint's park sliver (city_lint `park_street_both_sides`), so such a lot never draws "park".
		var sliver := (_street(kind, R, l + Vector2i(-1, 0)) and _street(kind, R, l + Vector2i(1, 0))) \
				or (_street(kind, R, l + Vector2i(0, -1)) and _street(kind, R, l + Vector2i(0, 1)))
		var pw := wsum - (0.0 if not sliver else float(zcfg.open_lot_weights.get(&"park", 0.0)))
		var x := CityDraw.make(plan.city_seed, RngStreams.CITY_OPEN_LOTS_STREAM, ["type", l.x, l.y]).u() * pw
		var pick: StringName = CityZonesConfigData.OPEN_TYPES[0]
		for t: StringName in CityZonesConfigData.OPEN_TYPES:
			var wt := float(zcfg.open_lot_weights.get(t, 0.0))
			if sliver and t == &"park":
				continue
			if wt > 0.0:
				pick = t
				if x < wt:
					break
				x -= wt
		if sliver and pick == &"park":
			pick = &"parking"
		out[l] = pick
		if pick == &"park":
			kind[(l.y - R.position.y) * w + (l.x - R.position.x)] = K_PARK
	if geom:
		_fill_bands(plan, cfg, cell_id, px_per_bu, cs, field, kind, front, cells, rects, hq_centres, corr, corr_all, covered)
	return out


## COV1 (designer 2026-11-23, "restarting the city build with a complete city coverage"): every lot inside the ring that a local street
## band crosses (street class LOCAL / LANE / SERVICE of the street graph: no whole street lot) and that no surface building covers
## (`covered`, from `_settle_open`; not a Site, an HQ rect, the Solace territory or a corridor lot) takes buildings on the ground beside
## the band: two halves when the band runs along one axis, four quarters at a crossing (`_extrusions`' height and look, one prism per
## piece, inset from the band by its row and sidewalk). The lot's kind stays (the street stays a street); the record is homed there.
static func _fill_bands(plan: CityPlan, cfg: CampaignConfigData, cell_id: StringName, px_per_bu: float, cs: CityStreets,
		field: CityDensityField, kind: PackedByteArray, front: Dictionary, cells: Array, rects: Dictionary, hq_centres: Array[Vector2],
		corr: Dictionary, corr_all: Dictionary, covered: PackedByteArray) -> void:
	var R := plan.rect
	var w := R.size.x
	var ras := plan.a2
	var scfg := cs.cfg
	var hb := 0.5 * (float((scfg.row_m[&"local"] as Vector2).y) + 2.0 * float(scfg.sidewalk_m[&"local"])) / cs.mpc
	for k in kind.size():
		if covered[k] == 1 or front.has(k) or (kind[k] != K_GROUND and kind[k] != K_BUILDING):
			continue
		var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
		var c := cs.class_at(l.x, l.y)
		if c < CityStreets.LOCAL or c > CityStreets.SERVICE or corr.has(l) or plan.a2_sites.has(l) or not _in_ring(plan, l) \
				or ras.territory(l.x, l.y) == CitySolaceDistrict.TERR or CityA2Coverage.in_hq_rects(l, rects):
			continue
		var ew := cs.class_at(l.x - 1, l.y) != CityStreets.NONE or cs.class_at(l.x + 1, l.y) != CityStreets.NONE
		var ns := cs.class_at(l.x, l.y - 1) != CityStreets.NONE or cs.class_at(l.x, l.y + 1) != CityStreets.NONE
		if not ew and not ns:
			ew = true
			ns = true
		# the band's span on each axis (lots inside the lot): none along an axis the band does not cross
		var xs: Array = [Vector2(0.0, 0.5 - hb), Vector2(0.5 + hb, 1.0)] if ns else [Vector2(0.0, 1.0)]
		var ys: Array = [Vector2(0.0, 0.5 - hb), Vector2(0.5 + hb, 1.0)] if ew else [Vector2(0.0, 1.0)]
		var cell := Rect2i(l, Vector2i.ONE)
		var near_hq := false
		for id: StringName in rects:
			if (rects[id] as Rect2i).grow(cfg.city_a2_spike_hq_clear).intersects(cell):
				near_hq = true
				break
		var rng := RngStreams.make_stream(ArtSeed.derive(plan.city_seed, String(RngStreams.CITY_OPEN_LOTS_STREAM), ["band", l.x, l.y]),
			RngStreams.CITY_OPEN_LOTS_STREAM)
		var ex: Array = _extrusions(ras, cfg, cell, cell_id, hq_centres, px_per_bu, rng, plan.terrain, plan.a2_sites, true, near_hq, false,
			1.0, plan.city_seed & 0xffff, _corridor_low_k(cfg, corr_all, cell), field)
		if ex.is_empty():
			continue
		var top := 0.0
		for e: Dictionary in ex:
			top = maxf(top, float(e["z0"]) + float(e["h"]))
		var e0: Dictionary = ex[0]
		var parts: Array = []
		var q := 0
		for yv: Vector2 in ys:
			for xv: Vector2 in xs:
				var lo := Vector2(l) + Vector2(xv.x, yv.x)
				var hi := Vector2(l) + Vector2(xv.y, yv.y)
				var hq := top * lerpf(0.75, 1.0, CityMeshKit.hash01(SPIKE_SALT + 11, l.x * 4 + q, l.y))
				parts.append(_extrusion_q(cell, lo, hi, 0.0, hq, float(e0["taper"]), e0["ink"], e0["terr"], int(e0["key"]) + q))
				q += 1
		front[k] = cells.size()
		cells.append({"cell": cell, "extrusions": parts})


## PG6: lot `l` lies inside the outer ring (the dense city; past it is the sprawl, open by design). False without terrain.
static func _in_ring(plan: CityPlan, l: Vector2i) -> bool:
	return plan.terrain != null and plan.terrain.outside_ring(l.x + 0.5, l.y + 0.5) <= 0.0


static var _pg_build: Dictionary = {}


## PG4 (procgen S4 + S5): the parcels and buildings of `plan` ({"parcels": CityParcels, "buildings": CityBuildings}) made by the last
## `lots_for` of the seed with the parcel switch on (the raster's open ground decides which lots take parcels), or {} when none.
static func pg_buildings(plan: CityPlan) -> Dictionary:
	_mutex.lock()
	var out: Dictionary = _pg_build.get("%d|%s" % [plan.city_seed, plan.rect], {})
	_mutex.unlock()
	return out


## PG4: the S4 parcels and S5 buildings of every block lot still K_GROUND in `kind`; each building joins the lot record of its home lot
## (`cells` / `front`, one record per lot with its prisms as extrusions: one per massing part), and the lot becomes K_BUILDING.
## COV1: `segs` (CityA2Corridors.capsules) clips the parcels to the corridors' footprint instead of `clear`'s whole lots.
static func _parcel_cells(plan: CityPlan, cfg: CampaignConfigData, hq_lots: int, cell_id: StringName, px_per_bu: float, cs: CityStreets,
		field: CityDensityField, kind: PackedByteArray, front: Dictionary, cells: Array, clear: Dictionary = {}, segs: Array = []) -> Dictionary:
	var R := plan.rect
	var w := R.size.x
	var zones := cs.zones
	var keep := PackedByteArray()
	keep.resize(zones.land_use.size())
	for k in keep.size():
		var c := zones.cell_at(k)
		var kk := (c.y - R.position.y) * w + (c.x - R.position.x)
		keep[k] = 1 if kind[kk] == K_GROUND else 0
	var pc := CityParcels.make(cs.blocks, zones, load(CityParcelsConfigData.CONFIG_PATH) as CityParcelsConfigData, plan.city_seed, cs.mpc, keep,
		plan.a2_sites, clear, segs)
	var bl := CityBuildings.make(pc, cs.blocks, cs.graph, zones, field, load(CityBuildingsConfigData.CONFIG_PATH) as CityBuildingsConfigData,
		plan.city_seed, cell_id)
	var bf := CityBuildingFields.make(bl, zones, field, cs.blocks, load(CityLookConfigData.CONFIG_PATH) as CityLookConfigData)
	_mutex.lock()
	_pg_build["%d|%s" % [plan.city_seed, plan.rect]] = {"parcels": pc, "buildings": bl, "fields": bf}
	_mutex.unlock()
	var kb := field.cfg.bu_per_m() * px_per_bu
	var rec_of := {}
	for i in bl.count():
		if bl.type[i] == CityBuildings.NONE:
			continue
		var hk: int = pc.home[i]
		var cell := zones.cell_at(hk)
		var kk := (cell.y - R.position.y) * w + (cell.x - R.position.x)
		var ci: int = rec_of.get(hk, -1)
		if ci < 0:
			ci = cells.size()
			rec_of[hk] = ci
			cells.append({"cell": Rect2i(cell, Vector2i.ONE), "extrusions": []})
			front[kk] = ci
			kind[kk] = K_BUILDING
		var terr: StringName = bl.corp[i]
		var ink := _parcel_ink(cfg, bl.lit_seed[i], terr, cell_id)
		var part_n := 0
		var parts_n: int = bl.parts[i].size()
		var top_part: Dictionary = bl.parts[i][parts_n - 1]
		# PG4q (RECIPE 9.1): every prism carries its building (`bid` = the S5 building index), its part and part count and the whole
		# building's height (`h_top`, height px), so the kits gate and anchor on the building, not on the part.
		var h_top := (float(top_part["y0"]) + float(top_part["h"])) * kb
		for part: Dictionary in bl.parts[i]:
			var base := PackedVector2Array()
			for p: Vector2 in part["poly"]:
				base.append(p / cs.mpc)
			base = parallelogram(base)
			(cells[ci]["extrusions"] as Array).append({"base": base, "z0": float(part["y0"]) * kb, "h": float(part["h"]) * kb, "taper": 1.0,
				"ink": ink, "terr": terr, "key": bl.lit_seed[i] + part_n, "cell": Rect2i(cell, Vector2i.ONE),
				"bid": i, "part": part_n, "parts_n": parts_n, "h_top": h_top})
			part_n += 1
	return _frontage_alias(plan, cs, bl, load(CityParcelsConfigData.CONFIG_PATH) as CityParcelsConfigData, kind)


## BASE3: a four-corner footprint as the parallelogram nearest to it (same centre, corner order kept; any other corner count as it is).
## The drawn prism is one unit prism mapped by an affine transform (`CityMeshKit.instance_transform`), exact only for a parallelogram: a
## parcel quad off parallel by a few centimetres (a trapezoid of an irregular block) left its far corner off the layout record's. Rules
## and fields keep the parcel's own footprint in metres; only the drawn base is snapped (the move is half the quad's off-parallel error).
static func parallelogram(base: PackedVector2Array) -> PackedVector2Array:
	if base.size() != 4:
		return base
	var c := (base[0] + base[1] + base[2] + base[3]) * 0.25
	var e1 := ((base[1] - base[0]) + (base[2] - base[3])) * 0.5
	var e3 := ((base[3] - base[0]) + (base[2] - base[1])) * 0.5
	return PackedVector2Array([c - (e1 + e3) * 0.5, c + (e1 - e3) * 0.5, c + (e1 + e3) * 0.5, c - (e1 - e3) * 0.5])


## PG4 (coordinator option a): the netrun street run seats its frontage on the frontage PARCELS of the blocks. A street lot's side
## neighbor that holds no building record (the road area of the street graph: it is no block lot) takes the building whose footprint lies
## nearest its center, within `frontage_reach_m`: lot -> that building's home lot (nearest first; ties: the lower building index).
static func _frontage_alias(plan: CityPlan, cs: CityStreets, bl: CityBuildings, pcfg: CityParcelsConfigData, kind: PackedByteArray) -> Dictionary:
	var R := plan.rect
	var w := R.size.x
	var mpc := cs.mpc
	var by_cell := {}  # lot -> building indices whose home lot it is
	var home_of := PackedVector2Array()
	for i in bl.count():
		var hc := Vector2i(-99999, -99999)
		if bl.type[i] != CityBuildings.NONE:
			hc = cs.zones.cell_at(bl.parcels.home[i])
			if not by_cell.has(hc):
				by_cell[hc] = []
			(by_cell[hc] as Array).append(i)
		home_of.append(Vector2(hc))
	var reach_lots: int = ceili(pcfg.frontage_reach_m / mpc) + 1
	var out := {}
	var used := {}  # building records (home lots) already seating a lot
	var rec_h := {}  # home lot -> its tallest building (m)
	for i in bl.count():
		if bl.type[i] != CityBuildings.NONE:
			var hl := Vector2i(home_of[i])
			rec_h[hl] = maxf(float(rec_h.get(hl, 0.0)), bl.h_m[i])
	var min_h: float = BCityConfigData.shipped().room_min_bu * CityView3D.CONFIG.fr_m_per_bu
	for k in kind.size():
		if kind[k] != K_STREET:
			continue
		var s := Vector2i(R.position.x + k % w, R.position.y + k / w)
		for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var f := s + d
			if not R.has_point(f) or out.has(f) or kind[(f.y - R.position.y) * w + (f.x - R.position.x)] != K_GROUND:
				continue
			var c := (Vector2(f) + Vector2(0.5, 0.5)) * mpc
			# candidates by class: a record tall enough to be a drawn building (BCityMap.drawn_building: room_min_bu) not yet seating a lot, then
			# any such record, then a free low one, then any (one room per storey per record); within a class the nearest footprint, then the
			# lower building index
			var best := -1
			var best_cls := 99
			var best_d: float = pcfg.frontage_reach_m
			for dy in range(-reach_lots, reach_lots + 1):
				for dx in range(-reach_lots, reach_lots + 1):
					for i: int in by_cell.get(f + Vector2i(dx, dy), []):
						var dist := _dist_to_poly(c, bl.footprint[i])
						if dist > pcfg.frontage_reach_m:
							continue
						var hc := Vector2i(home_of[i])
						var cls: int = (0 if float(rec_h.get(hc, 0.0)) >= min_h else 2) + (1 if used.has(hc) else 0)
						if cls < best_cls or (cls == best_cls and (dist < best_d or (dist == best_d and i < best))):
							best_cls = cls
							best_d = dist
							best = i
			if best >= 0:
				out[f] = Vector2i(home_of[best])
				used[Vector2i(home_of[best])] = true
	return out


## The distance of point `p` to the polygon `poly` (0 inside), metres.
static func _dist_to_poly(p: Vector2, poly: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 0.0
	var best := INF
	for j in poly.size():
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, poly[j], poly[(j + 1) % poly.size()])
		best = minf(best, p.distance_to(q))
	return best


## PG4: the ink of a parcel building (a corp's colour on its share of its territory's buildings, else a neon ink), from its seed.
static func _parcel_ink(cfg: CampaignConfigData, seed_i: int, terr: StringName, cell_id: StringName) -> Color:
	var u := float(seed_i & 0xffff) / 65536.0
	if terr != &"" and terr != cell_id and u < cfg.city_a2_corp_ink_share:
		return Palette.corp_color(terr)
	return NeonCity.INKS[(seed_i >> 16) % NeonCity.INKS.size()]


## CITY-A2 r2 (art-pass zoning_a2.py): lot `l` stays open land: its ground is over `city_a2_max_build_h` or steeper than
## `city_a2_max_build_slope`, or past the outer ring (by the terrain's broad noise x `city_a2_edge_noise`) its jitter is
## over the chance of a building there (1 at the ring, 0 past `city_a2_sprawl_fade`).
## `zone`: the lots within `city_a2_sprawl_site_keep` of a Site, where the sprawl does not thin (their run streets keep
## their frontage).
static func _bare(t: CityA2Terrain, cfg: CampaignConfigData, l: Vector2i, zone: Dictionary) -> bool:
	var c := Vector2(l) + Vector2(0.5, 0.5)
	var d := t.outside_ring(c.x, c.y)
	if cfg.city_a2_ring_builds_steep and d <= 0.0:
		return false
	if t.height_at(c.x, c.y) > cfg.bu(cfg.city_a2_max_build_h) or t.slope_at(c.x, c.y) > cfg.city_a2_max_build_slope:
		return true
	if d <= 0.0 or zone.has(l):
		return false
	return _sprawl_jitter(t, cfg, l) >= _keep(t, cfg, l)


## P1 rule 7 (A-107): steers the share of low-rise breaks in the dense core (CityLowRise) into `city_a2_low_target`. Short of the band,
## the cells whose hash comes first among the core's buildings are lowered to `city_a2_low_k` x their neighbourhood median; over it, the
## last low cells (by hash) are raised to just under the median. Hash order, no random draw; Sites and the HQ zone are left alone.
static func _steer_low_rise(res: Dictionary, plan: CityPlan, cfg: CampaignConfigData, hq_centres: Array[Vector2]) -> void:
	var ras: CityA2Raster = plan.a2
	var R: Rect2i = res["rect"]
	var n := R.size.x * R.size.y
	var water := PackedByteArray()
	var dense := PackedByteArray()
	water.resize(n)
	dense.resize(n)
	for k in n:
		var i := R.position.x + k % R.size.x
		var j := R.position.y + k / R.size.x
		water[k] = ras.water[ras.index(i, j)]
		if CityA2Corridors.is_dense(ras, Vector2i(i, j), cfg.city_a2_fill_depth) and ras.territory(i, j) != CitySolaceDistrict.TERR:
			dense[k] = 1
	var core := CityLowRise.core_mask(R, res["kind"], water, dense, K_PARK, cfg.city_a2_low_exclude)
	var cells: Array = res["cells"]
	var target := (cfg.city_a2_low_target.x + cfg.city_a2_low_target.y) * 0.5
	for _pass in 4:
		var an := CityLowRise.analyse(R, cells, core, cfg.city_a2_low_block, cfg.city_a2_low_frac)
		var members: Array = an["members"]
		var low: Array = an["low"]
		if members.is_empty():
			return
		var share := float(low.size()) / float(members.size())
		if share >= cfg.city_a2_low_target.x and share <= cfg.city_a2_low_target.y:
			return
		var want := roundi(target * float(members.size()))
		var order: Array = []
		var lowset := {}
		for ci: int in low:
			lowset[ci] = true
		for ci: int in members:
			var c: Rect2i = (cells[ci] as Dictionary)["cell"]
			var movable := not plan.a2_sites.has(c.end - Vector2i.ONE)
			for q in hq_centres:
				if Vector2(c.get_center()).distance_to(q) < cfg.city_a2_hq_rise_lots * 0.25:
					movable = false
			if movable and ((share < cfg.city_a2_low_target.x and not lowset.has(ci)) or (share > cfg.city_a2_low_target.y and lowset.has(ci))):
				order.append([CityMeshKit.hash01(SPIKE_SALT + 11, c.position.x, c.position.y), ci])
		order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
		var need := absi(want - low.size())
		for e in mini(need, order.size()):
			var ci: int = order[e][1]
			var top := CityLowRise.cell_top(cells[ci])
			if top <= 0.0:
				continue
			var goal: float = float(an["median"][ci]) * (cfg.city_a2_low_frac * 0.9 if share < cfg.city_a2_low_target.x else cfg.city_a2_low_frac * 1.2)
			var f := goal / top
			for ex: Dictionary in (cells[ci] as Dictionary)["extrusions"]:
				ex["h"] = float(ex["h"]) * f
				if float(ex["z0"]) > 0.0:
					ex["z0"] = float(ex["z0"]) * f


## P1 rule 10: the draw (0..1) that decides whether sprawl lot `l` thins: the lot's own jitter, or with `city_a2_sprawl_block` > 0 the hash of
## its block of that many lots, so the sprawl thins in whole blocks.
static func _sprawl_jitter(t: CityA2Terrain, cfg: CampaignConfigData, l: Vector2i) -> float:
	if cfg.city_a2_sprawl_block > 0:
		var b := float(cfg.city_a2_sprawl_block)
		return CityMeshKit.hash01(SPIKE_SALT + 9, floori(float(l.x) / b), floori(float(l.y) / b))
	return t.jitter(l.x, l.y)


## LOOK L5: the chance (0..1) lot `l` past the outer ring keeps its building: the sprawl's fade past the ring (moved by the
## broad noise), x the dwindle toward the highest / steepest buildable ground and the plan rect's edge (1 inside the ring).
static func _keep(t: CityA2Terrain, cfg: CampaignConfigData, l: Vector2i) -> float:
	var c := Vector2(l) + Vector2(0.5, 0.5)
	var d := t.outside_ring(c.x, c.y)
	if d <= 0.0:
		return 1.0
	d = maxf(d + (t.noise_at(c.x, c.y) * 2.0 - 1.0) * cfg.city_a2_edge_noise, 0.0)
	var p := 1.0 - _smooth01(d, cfg.city_a2_sprawl_fade)
	var dw := cfg.city_a2_dwindle
	if dw.x < 1.0:
		p *= 1.0 - _smooth01(t.height_at(c.x, c.y), Vector2(cfg.bu(cfg.city_a2_max_build_h) * dw.x, cfg.bu(cfg.city_a2_max_build_h)))
	if dw.y < 1.0:
		p *= 1.0 - _smooth01(t.slope_at(c.x, c.y), Vector2(cfg.city_a2_max_build_slope * dw.y, cfg.city_a2_max_build_slope))
	if dw.z > 0.0:
		var fr := t.fine_rect
		var e := minf(minf(c.x - fr.position.x, fr.end.x - c.x), minf(c.y - fr.position.y, fr.end.y - c.y))
		p *= _smooth01(e, Vector2(0.0, dw.z))
	return p


## A height in `hr` at curve point `u` (0..1) bent by exponent `p` (1 = even).
static func _curve(u: float, hr: Vector2, p: float) -> float:
	# DetMath, not pow: the lots are built on worker threads too (async build, prewarm), where pow's last bits differ
	return lerpf(hr.x, hr.y, DetMath.pow_f(u, p))


static func _smooth01(x: float, r: Vector2) -> float:
	var t := clampf((x - r.x) / (r.y - r.x), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## The lots within `reach` of any Site's lot (a set).
static func _site_zone(plan: CityPlan, reach: int) -> Dictionary:
	var out := {}
	for s: Vector2i in plan.a2_sites:
		for dj in range(-reach, reach + 1):
			for di in range(-reach, reach + 1):
				out[s + Vector2i(di, dj)] = true
	return out


## True when a lot of `set` lies within `r` lots (Chebyshev) of `l`.
static func _near_lot_in(set: Dictionary, l: Vector2i, r: int) -> bool:
	for dj in range(-r, r + 1):
		for di in range(-r, r + 1):
			if set.has(l + Vector2i(di, dj)):
				return true
	return false


## True when lot `l` is a Site's lot or one of its 8 neighbours.
static func _site_ring(plan: CityPlan, l: Vector2i) -> bool:
	for dj in range(-1, 2):
		for di in range(-1, 2):
			if plan.a2_sites.has(l + Vector2i(di, dj)):
				return true
	return false


## True when lot `l` is within SITE_KEEP lots of a Site's lot (its buildings stay).
static func _near_site(plan: CityPlan, l: Vector2i) -> bool:
	for dj in range(-SITE_KEEP, SITE_KEEP + 1):
		for di in range(-SITE_KEEP, SITE_KEEP + 1):
			if plan.a2_sites.has(l + Vector2i(di, dj)):
				return true
	return false


## True when lot `l` has a street or plaza lot as a 4-neighbour.
static func _fronted(kind: PackedByteArray, R: Rect2i, l: Vector2i) -> bool:
	for d in DIRS:
		var q := l + d
		if R.has_point(q):
			var k := kind[(q.y - R.position.y) * R.size.x + (q.x - R.position.x)]
			if k == K_STREET or k == K_PLAZA:
				return true
	return false


static func _street(kind: PackedByteArray, R: Rect2i, l: Vector2i) -> bool:
	return R.has_point(l) and kind[(l.y - R.position.y) * R.size.x + (l.x - R.position.x)] == K_STREET


## The height kind of a building at lot `l`: its A2 neighbourhood's kind (CityA2Raster.neighbourhood_kind) when that
## kind has heights, else corp / old_core (the Cell's territory) / sprawl.
static func _height_kind(ras: CityA2Raster, cfg: CampaignConfigData, l: Vector2i, terr: StringName, cell_id: StringName) -> StringName:
	# LOOK L5 (whole-city plate parity): a corporation's own height range (`corp_<id>`) wins over the A2 neighbourhood kind,
	# so each corp district keeps the plate's massing (Orbital's glass spires, Meridian's low port blocks).
	var ck := StringName("corp_%s" % terr)
	if terr != &"" and terr != cell_id and cfg.city_a2_heights.has(ck):
		return ck
	# ... then an A2 district's own (`a2_<id>`: Tethys, which is no game territory, has its drowned spires).
	var di := int(ras.district[ras.index(l.x, l.y)])
	if di > 0:
		var dk := StringName("a2_%s" % String(ras.a2.districts[di - 1]["id"]))
		if cfg.city_a2_heights.has(dk):
			return dk
	var nk := ras.neighbourhood_kind(l.x, l.y)
	if nk != &"" and cfg.city_a2_heights.has(nk):
		return nk
	if terr == cell_id:
		return &"old_core"
	return &"corp" if terr != &"" else &"sprawl"


## A building cell's extrusions (lots, height px): one prism, or a base and a setback tower over `city_a2_setback_from`.
## Round 42 (ART CALL 43): the low-break probability multiplier of `cell`: `city_a2_low_break_corr_k` when a corridor lot (a highway, rail, wall or ramp corridor) lies within 3 lots, else 1.
static func _corridor_low_k(cfg: CampaignConfigData, corr: Dictionary, cell: Rect2i) -> float:
	if cfg.city_a2_low_break_corr_k == 1.0 or corr.is_empty():
		return 1.0
	for dj in range(-3, 4):
		for di in range(-3, 4):
			if corr.has(cell.position + Vector2i(di, dj)):
				return cfg.city_a2_low_break_corr_k
	return 1.0


static func _extrusions(ras: CityA2Raster, cfg: CampaignConfigData, cell: Rect2i, cell_id: StringName, hq_centres: Array[Vector2],
		px_per_bu: float, rng: RandomNumberGenerator, t: CityA2Terrain = null, sites: Dictionary = {}, on_street: bool = false, near_hq: bool = false, sol: bool = false,
		hmul: float = 1.0, field_salt: int = 0, low_k: float = 1.0, pg_field: CityDensityField = null) -> Array:
	var f := cell.end - Vector2i.ONE
	var terr := ras.territory(f.x, f.y)
	var hk := _height_kind(ras, cfg, f, terr, cell_id)
	var kb := cfg.bu(1.0)  # PG0: the height tables are metres
	var hr: Vector2 = (cfg.city_a2_heights[hk] as Vector2) * kb
	var hp := float(cfg.city_a2_height_pow.get(hk, 1.0))
	var u := rng.randf()
	# PG2: the density field's building height (BU) for this draw, or -1 (switch off / not a field cell).
	var fh := -1.0
	if pg_field != null:
		fh = pg_field.building_h_bu(pg_field.index(f.x, f.y), u)
	var m := 1.0
	var brk := false
	if cfg.city_a2_height_block > 0:
		# P1 rules 7 and 8: smooth block-scale noise, the neighbouring territory's range blended in across the border, a falloff from
		# the Old City centre, the edge step-down (`hmul`, from the caller) and a few low breaks in the dense zone.
		var pair := ras.territory_pair(f.x, f.y)
		var second: StringName = pair[1]
		if second != terr and float(pair[2]) > 0.0:
			var hk2 := _height_kind(ras, cfg, f, second, cell_id)
			hr = hr.lerp((cfg.city_a2_heights[hk2] as Vector2) * kb, 0.5 * float(pair[2]) * cfg.city_a2_border_mix)
		u = lerpf(_vnoise(f, cfg.city_a2_height_block, field_salt), u, cfg.city_a2_height_jitter)
		var cf := cfg.city_a2_core_falloff
		var dc := Vector2(cell.get_center()).distance_to(ras.lot_of(ras.a2.old_city_centre))
		m = hmul * lerpf(1.0, cf.x, clampf((dc - cf.y) / maxf(cf.z - cf.y, 0.001), 0.0, 1.0))
		brk = not near_hq and not sites.has(f) and cfg.city_a2_low_break > 0.0 \
				and CityMeshKit.hash01(SPIKE_SALT + 7, cell.position.x, cell.position.y) < cfg.city_a2_low_break * low_k \
				and cfg.city_a2_fill_depth > 0.0 and CityA2Corridors.is_dense(ras, f, cfg.city_a2_fill_depth)
	var h := _curve(u, hr, hp) * m
	# LOOK L5: a few lots stand out of the roofline (a hash of the lot: no extra draw from the layout stream); none within
	# `city_a2_spike_hq_clear` lots of an HQ (the NA-11c HQ zone: no spike there, nothing over its cap).
	var spike := 1.0
	# (Round 41 limited spikes to the dense zone; round 42 reverted it: the apron tower is a Site and the layout-rules test counts the spikes.)
	if not near_hq and CityMeshKit.hash01(SPIKE_SALT, cell.position.x, cell.position.y) < cfg.city_a2_height_spike.x:
		spike = cfg.city_a2_height_spike.y
	h *= spike
	if t != null:
		h *= lerpf(cfg.city_a2_dwindle_h_min, 1.0, _keep(t, cfg, f))
	# LOOK L5: the drowned quarter's sunk blocks: base under the ground, top under the water (Sites' buildings stand).
	var z_sink := 0.0
	if cfg.city_a2_sink_share > 0.0 and not sites.has(f) and not ras.a2.drowned.is_empty() 			and CityMeshKit.hash01(SPIKE_SALT + 1, cell.position.x, cell.position.y) < cfg.city_a2_sink_share 			and Geometry2D.is_point_in_polygon(ras.metres_of(Vector2(cell.get_center())), ras.a2.drowned):
		var sk := lerpf(cfg.city_a2_sink_m.x * kb, cfg.city_a2_sink_m.y * kb, CityMeshKit.hash01(SPIKE_SALT + 2, cell.position.x, cell.position.y))
		z_sink = sk
		h = minf(h, sk * 0.9)
	var c := Vector2(cell.get_center())
	var near := INF
	for q in hq_centres:
		near = minf(near, c.distance_to(q))
	var rise := 1.0 + cfg.city_a2_hq_rise * maxf(0.0, 1.0 - near / cfg.city_a2_hq_rise_lots)
	h *= rise
	if brk:
		h = minf(h, hr.x * cfg.city_a2_low_k)
	if fh >= 0.0 and not sol:
		h = fh if z_sink <= 0.0 else minf(fh, z_sink * 0.9)
	if sol:
		# Solace district layout (A-070): mid-rise blocks, a fraction of the A2 Solace height, never under N storeys.
		h = maxf(h * cfg.city_sol_height_k, float(cfg.city_sol_min_floors) * NetrunArtUnits.floor_bu())
	var taper := rng.randf_range(cfg.city_a2_taper.x, cfg.city_a2_taper.y)
	var corp := terr != &"" and terr != cell_id and rng.randf() < cfg.city_a2_corp_ink_share
	var ink := Palette.corp_color(terr) if corp else NeonCity.INKS[rng.randi() % NeonCity.INKS.size()]
	var key := rng.randi() & 0x7fffffff
	var ins := cfg.city_a2_inset
	var out: Array = []
	# LOOK L5: the plate's finer grain: four quarter-lot buildings on one lot, inside the blocks only: a street-front lot
	# keeps one building (the netrun's street frontage and the NA-11 floor rule work on whole lots).
	if cfg.city_a2_sub_share > 0.0 and not sol and not on_street and cell.size == Vector2i.ONE and h < cfg.bu(cfg.city_a2_setback_from) 			and cfg.city_a2_sub_kinds.has(hk) and rng.randf() < cfg.city_a2_sub_share:
		var si := cfg.city_a2_sub_inset
		# A thin whole-lot plinth under the four, as wide as they stand (inset `si`): the lot's base part (the largest at
		# street level), so the NA-11 layout rules raise and move one part per lot, as on an unsplit lot, and the four
		# stay over it when a border street moves its face in.
		var z_pl := -z_sink * px_per_bu
		var pl := cfg.city_a2_sub_plinth_m * kb
		if pl > 0.0:
			out.append(_extrusion(cell, si, z_pl, pl * px_per_bu, 1.0, ink, terr, key + 1))
		for q in 4:
			var lo := Vector2(cell.position) + Vector2(0.5 * (q % 2), 0.5 * (q / 2)) + Vector2(si, si)
			var hi := lo + Vector2(0.5 - 2.0 * si, 0.5 - 2.0 * si)
			var hq := _curve(rng.randf(), hr, hp) * cfg.city_a2_sub_h_k * rise * spike
			if cfg.city_a2_height_block > 0:
				hq = _curve(clampf(u + (rng.randf() - 0.5) * 0.3 * cfg.city_a2_height_jitter, 0.0, 1.0), hr, hp) * cfg.city_a2_sub_h_k * rise * spike * m
				if brk:
					hq = minf(hq, hr.x * cfg.city_a2_low_k)
			if t != null:
				hq *= lerpf(cfg.city_a2_dwindle_h_min, 1.0, _keep(t, cfg, f))
			if fh >= 0.0:
				hq = fh * cfg.city_a2_sub_h_k * lerpf(0.8, 1.2, fposmod(u * 7.0 + float(q) * 0.31, 1.0))
			if z_sink > 0.0:
				hq = minf(hq, z_sink * 0.9)
			out.append(_extrusion_q(cell, lo, hi, z_pl + pl * px_per_bu, hq * px_per_bu, taper, ink, terr, key + 2 + q))
		return out
	if z_sink > 0.0:
		out.append(_extrusion(cell, ins, -z_sink * px_per_bu, h * px_per_bu, taper, ink, terr, key))
	elif h >= cfg.bu(cfg.city_a2_setback_from) and not sol:
		var h0 := h * cfg.city_a2_setback.y
		out.append(_extrusion(cell, ins, 0.0, h0 * px_per_bu, 1.0, ink, terr, key))
		var ins2 := minf(ins + cfg.city_a2_setback.x, 0.45)
		out.append(_extrusion(cell, ins2, h0 * px_per_bu, (h - h0) * px_per_bu, taper, ink, terr, key + 1))
	else:
		out.append(_extrusion(cell, ins, 0.0, h * px_per_bu, taper, ink, terr, key))
	return out


## Smooth value noise (0..1) at lot `l`: bilinear over a lattice of `block` lots, hashed from the lot corner and `salt`.
static func _vnoise(l: Vector2i, block: int, salt: int) -> float:
	var gx := (float(l.x) + 0.5) / float(block)
	var gy := (float(l.y) + 0.5) / float(block)
	var x0 := floori(gx)
	var y0 := floori(gy)
	var tx := gx - float(x0)
	var ty := gy - float(y0)
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var a := CityMeshKit.hash01(FIELD_SALT + salt, x0, y0)
	var b := CityMeshKit.hash01(FIELD_SALT + salt, x0 + 1, y0)
	var c := CityMeshKit.hash01(FIELD_SALT + salt, x0, y0 + 1)
	var d := CityMeshKit.hash01(FIELD_SALT + salt, x0 + 1, y0 + 1)
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)


static func _extrusion(cell: Rect2i, ins: float, z0: float, h: float, taper: float, ink: Color, terr: StringName, key: int) -> Dictionary:
	return _extrusion_q(cell, Vector2(cell.position) + Vector2(ins, ins), Vector2(cell.end) - Vector2(ins, ins), z0, h, taper, ink, terr, key)


## An extrusion over the lot rect lo..hi (lots) of building cell `cell`.
static func _extrusion_q(cell: Rect2i, lo: Vector2, hi: Vector2, z0: float, h: float, taper: float, ink: Color, terr: StringName,
		key: int) -> Dictionary:
	return {"base": PackedVector2Array([lo, Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y)]), "z0": z0, "h": h, "taper": taper,
		"ink": ink, "terr": terr, "key": key, "cell": cell}
