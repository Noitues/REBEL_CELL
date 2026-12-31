class_name CityBuildings
extends RefCounted
## PG4 (procgen S5, PROCGEN_REDESIGN 2.5, designer answers A-189): a typed, sized building on every parcel of a city seed, meeting
## the density field's averages with a real spread. Per block: the floor-area TARGET `far x block area` (the field's mean over the
## block's cells), each parcel's storeys drawn log-normally around the block's mean height (an assembled tower site or a campus
## parcel draws from [tower_lo, 1] x the block's max height and stays fixed), the free parcels scaled to the target and re-rounded to
## whole storeys (`budget_passes` times); then type (corp / office / residential tower, slab, walk-up, rowhouse, warehouse, shed,
## factory, retail box, civic), the footprint (front setback, rear yard, side yards; towers take the tower floorplate), the
## slenderness cap, massing (podium, set-back tower, a second setback), basements, age, ground-floor retail. Pure data, metres,
## arrays parallel to the parcels. Site parcels carry no building (the lot's own building stands there: `type` = NONE).
##
## Draws: `CityDraw.make(city_seed, CITY_BUILDINGS_STREAM, ["parcel", block id, parcel id])`: a parcel's building never depends on
## another parcel's draws, only on the block budget (a function of the block's parcels in id order).

const NONE := 255
const T_ROWHOUSE := 0
const T_WALKUP := 1
const T_RES_SLAB := 2
const T_RES_TOWER := 3
const T_OFFICE_SLAB := 4
const T_OFFICE_TOWER := 5
const T_CORP_TOWER := 6
const T_RETAIL_BOX := 7
const T_WAREHOUSE := 8
const T_FACTORY := 9
const T_CIVIC := 10
const T_SHED := 11
## Metres of one basement level.
const BASEMENT_M := 3.5
## Blocks per worker chunk of `make` (the split follows the block count only: the merge is in block order).
const CHUNK_BLOCKS := 96

var city_seed: int = 0
var cfg: CityBuildingsConfigData = null
var parcels: CityParcels = null
var type: PackedByteArray = PackedByteArray()
var h_m: PackedFloat32Array = PackedFloat32Array()
var storeys: PackedInt32Array = PackedInt32Array()
var ground_h_m: PackedFloat32Array = PackedFloat32Array()
var storey_h_m: PackedFloat32Array = PackedFloat32Array()
var basements: PackedByteArray = PackedByteArray()
var age: PackedFloat32Array = PackedFloat32Array()
var retail_ground: PackedByteArray = PackedByteArray()
var lit_seed: PackedInt32Array = PackedInt32Array()
## The footprint polygon (metres) and the massing parts [{"poly": PackedVector2Array, "y0": m, "h": m}], bottom to top.
var footprint: Array[PackedVector2Array] = []
var parts: Array = []
var corp: Array[StringName] = []
## Per block: the floor-area target (m2), the floor area the buildings reached, and 1 when a parcel hit its height cap.
var target_m2: PackedFloat32Array = PackedFloat32Array()
var floor_m2: PackedFloat32Array = PackedFloat32Array()
var capped: PackedByteArray = PackedByteArray()

var _blocks: CityBlocks = null
var _zones: CityZoneMap = null
var _density: CityDensityField = null
var _graph: StreetGraph = null
var _core: StringName = &""
## Per use class: the storey height and the ground storey height (m), read once from the config.
var _storey_u: Array[float] = []
var _ground_u: Array[float] = []
var _lit_head: int = 0  # the lit-seed key prefix of the block in hand


## The buildings of `p_parcels`. `core_territory` is the old core's territory id (its age band).
static func make(p_parcels: CityParcels, p_blocks: CityBlocks, p_graph: StreetGraph, p_zones: CityZoneMap, p_density: CityDensityField,
		p_cfg: CityBuildingsConfigData, p_seed: int, core_territory: StringName = &"") -> CityBuildings:
	var out := CityBuildings.new()
	out.city_seed = p_seed
	out.cfg = p_cfg
	out.parcels = p_parcels
	out._blocks = p_blocks
	out._graph = p_graph
	out._zones = p_zones
	out._density = p_density
	out._core = core_territory
	for u in CityBuildingsConfigData.USES.size():
		out._storey_u.append(float(p_cfg.storey_m[CityBuildingsConfigData.USES[u]]))
		out._ground_u.append(float(p_cfg.ground_m[CityBuildingsConfigData.USES[u]]))
	var n := p_parcels.count()
	out._size_arrays(n, p_blocks.count(), true)
	# Blocks are independent (draws keyed by block and parcel ids): chunks of blocks build into their own CityBuildings on worker
	# threads; the merge below copies each built parcel and each block's totals in block order (same result with threads off).
	var spans := CityParallel.ranges(p_blocks.count(), CHUNK_BLOCKS)
	var parts_of: Array = CityParallel.map(spans.size(), func(ci: int) -> CityBuildings:
		var w := CityBuildings.new()
		w.city_seed = p_seed
		w.cfg = p_cfg
		w.parcels = p_parcels
		w._blocks = p_blocks
		w._graph = p_graph
		w._zones = p_zones
		w._density = p_density
		w._core = core_territory
		w._storey_u = out._storey_u
		w._ground_u = out._ground_u
		w._size_arrays(n, p_blocks.count(), false)
		for bi in range(spans[ci].x, spans[ci].y):
			w._block(bi)
		return w, &"city buildings")
	for ci in spans.size():
		var w: CityBuildings = parts_of[ci]
		for bi in range(spans[ci].x, spans[ci].y):
			out.target_m2[bi] = w.target_m2[bi]
			out.floor_m2[bi] = w.floor_m2[bi]
			out.capped[bi] = w.capped[bi]
			var f0: int = p_parcels.first[bi]
			for i in range(f0, f0 + p_parcels.count_of[bi]):
				if w.type[i] == NONE:
					continue
				out.type[i] = w.type[i]
				out.h_m[i] = w.h_m[i]
				out.storeys[i] = w.storeys[i]
				out.ground_h_m[i] = w.ground_h_m[i]
				out.storey_h_m[i] = w.storey_h_m[i]
				out.basements[i] = w.basements[i]
				out.age[i] = w.age[i]
				out.retail_ground[i] = w.retail_ground[i]
				out.lit_seed[i] = w.lit_seed[i]
				out.footprint[i] = w.footprint[i]
				out.parts[i] = w.parts[i]
				out.corp[i] = w.corp[i]
	return out


## Sizes the per-parcel and per-block arrays; `init_parts` gives every parcel its (empty) part list.
func _size_arrays(n: int, n_blocks: int, init_parts: bool) -> void:
	type.resize(n)
	type.fill(NONE)
	h_m.resize(n)
	storeys.resize(n)
	ground_h_m.resize(n)
	storey_h_m.resize(n)
	basements.resize(n)
	age.resize(n)
	retail_ground.resize(n)
	lit_seed.resize(n)
	footprint.resize(n)
	parts.resize(n)
	if init_parts:
		for pi in n:
			parts[pi] = []
	corp.resize(n)
	target_m2.resize(n_blocks)
	floor_m2.resize(n_blocks)
	capped.resize(n_blocks)


func count() -> int:
	return type.size()


## The type id of parcel `i` (CityBuildingsConfigData.TYPES), &"" for none.
func type_of(i: int) -> StringName:
	return CityBuildingsConfigData.TYPES[type[i]] if type[i] != NONE else &""


## The ground area (m2) of parcel `i`'s footprint.
func footprint_area(i: int) -> float:
	return CityParcels._area(footprint[i]) if not footprint[i].is_empty() else 0.0


## The home lot of building `i` (the lot of its parcel's home cell).
func home_lot(i: int) -> Vector2i:
	return _zones.cell_at(parcels.home[i])


## Lot -> the deepest basement (levels) of the buildings whose home lot it is (the underground planner's input).
func basements_by_lot() -> Dictionary:
	var out := {}
	for i in type.size():
		if type[i] == NONE:
			continue
		var c := _zones.cell_at(parcels.home[i])
		out[c] = maxi(int(out.get(c, 0)), int(basements[i]))
	return out


## SHA-256 hex of the data (the determinism digest).
func digest() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	CityDraw.feed(ctx, type)
	CityDraw.feed(ctx, basements)
	CityDraw.feed(ctx, retail_ground)
	for ia: PackedInt32Array in [storeys, lit_seed]:
		CityDraw.feed(ctx, ia.to_byte_array())
	for fa: PackedFloat32Array in [h_m, ground_h_m, storey_h_m, age, target_m2, floor_m2]:
		CityDraw.feed(ctx, fa.to_byte_array())
	for i in footprint.size():
		CityDraw.feed(ctx, footprint[i].to_byte_array())
		for p: Dictionary in parts[i]:
			CityDraw.feed(ctx, (p["poly"] as PackedVector2Array).to_byte_array())
			CityDraw.feed(ctx, PackedFloat32Array([float(p["y0"]), float(p["h"])]).to_byte_array())
	return ctx.finish().hex_encode()


# ---------------------------------------------------------------------------------------------------------------------------

## The mean field values of block `bi`'s cells ({"far", "coverage", "mean", "max", "retail", "night"}); an empty dictionary when the
## block has no field-driven cell (no building there).
func _field(bi: int) -> Dictionary:
	var cells := _blocks.cells[bi]
	var n := 0
	var acc := {"far": 0.0, "coverage": 0.0, "mean": 0.0, "max": 0.0, "retail": 0.0, "night": 0.0}
	for j in range(cells.position.y, cells.end.y):
		for i in range(cells.position.x, cells.end.x):
			var k := _density.index(i, j)
			if k < 0 or _density.mean_h_m[k] <= 0.0:
				continue
			n += 1
			acc["far"] += _density.far[k]
			acc["coverage"] += _density.coverage[k]
			acc["mean"] += _density.mean_h_m[k]
			acc["max"] += _density.max_h_m[k]
			acc["retail"] += _density.retail_front[k]
			acc["night"] += _density.night_k[k]
	if n == 0:
		return {}
	for key: String in acc:
		acc[key] = float(acc[key]) / float(n)
	return acc


## The height (m) from which parcel `i` is a tower (its use's threshold; a campus parcel's corp tower height).
func _tower_h(i: int) -> float:
	if parcels.campus[i] == 1:
		return cfg.corp_tower_h_m
	if parcels.use[i] == CityParcels.USE_INDUSTRIAL:
		return INF
	return cfg.res_tower_h_m if parcels.use[i] == CityParcels.USE_RESIDENTIAL else cfg.office_tower_h_m


## PG4q (A-206): the height (m) of a fixed tower parcel (a campus corp tower or an assembled tower site): a corp tower from the corp range,
## another from [tower_lo, 1] x min(cap of its use, tower_boost x the block's max height); then the rise near an HQ, the x1.9 spike
## (`spike_share`) or the small landmark spike (an assembled site, `landmark_share`). Three draws, always.
func _tower_h_draw(i: int, u: int, max_h: float, dr: CityDraw) -> float:
	var u0 := dr.u()
	var h: float
	var terr := _territory(i)
	if parcels.campus[i] == 1 or cfg.corp_ranges_m.has(terr):
		var rng: Vector2 = cfg.corp_ranges_m.get(terr, cfg.corp_tower_range_m)
		h = lerpf(rng.x, rng.y, u0)
	else:
		var cap := minf(float(cfg.tower_cap_m[CityBuildingsConfigData.USES[u]]), max_h * cfg.tower_boost)
		h = maxf(cap, max_h) * lerpf(cfg.tower_lo, 1.0, u0)
	var k := lerpf(cfg.hq_rise_k, 1.0, clampf(_zones.d_hq[parcels.home[i]] / cfg.hq_rise_m, 0.0, 1.0))
	var us := dr.u()
	var ul := dr.u()
	if us < cfg.spike_share:
		k *= cfg.spike_k
	elif parcels.assembled[i] == 1 and ul < cfg.landmark_share:
		k *= cfg.landmark_k
	return h * k


func _storey_of(u: int) -> float:
	return _storey_u[u]


func _ground_of(u: int) -> float:
	return _ground_u[u]


## Whole storeys of a height `h` (m) for use class `u`: at least one.
func _storeys_for(h: float, u: int) -> int:
	return maxi(1, roundi((h - _ground_of(u) - cfg.crown_m) / _storey_of(u)) + 1)


func _height_of(s: int, u: int) -> float:
	return _ground_of(u) + float(s - 1) * _storey_of(u) + cfg.crown_m


func _block(bi: int) -> void:
	var first := parcels.first[bi]
	var cnt := parcels.count_of[bi]
	if cnt == 0:
		return
	var fld := _field(bi)
	var land := _blocks.use_of(bi)
	var ids: Array[int] = []
	for i in range(first, first + cnt):
		if parcels.site[i] == 0:
			ids.append(i)
	if fld.is_empty() or ids.is_empty():
		return
	var mean_h: float = fld["mean"]
	var max_h: float = maxf(fld["max"], mean_h)
	var sigma: float = cfg.height_sigma[land]
	var target := float(fld["far"]) * _blocks.area_m2[bi]
	target_m2[bi] = target
	var coverage: float = fld["coverage"]
	var pre_parcel := ArtSeed.head_state(city_seed, String(RngStreams.CITY_BUILDINGS_STREAM), ["parcel", bi])
	_lit_head = ArtSeed.head_state(city_seed, String(RngStreams.CITY_BUILDINGS_STREAM), ["lit", bi])
	# Draw: storeys per parcel (log-normal around the block mean; towers from the top of the range). The per-parcel scratch is held in arrays
	# parallel to `ids` (position j), not dictionaries.
	var n := ids.size()
	var s := PackedInt32Array()
	s.resize(n)
	var smax := PackedInt32Array()
	smax.resize(n)
	var fixed := PackedByteArray()
	fixed.resize(n)
	var fp0: Array[PackedVector2Array] = []
	var fpt: Array[PackedVector2Array] = []
	fp0.resize(n)
	fpt.resize(n)
	var area0 := PackedFloat64Array()
	area0.resize(n)
	var fpt_ok := PackedByteArray()  # the tower footprint is made when a parcel first needs it
	fpt_ok.resize(n)
	var areat := PackedFloat64Array()
	areat.resize(n)
	for j in n:
		var i := ids[j]
		var dr := CityDraw.from_state(ArtSeed.state_int(pre_parcel, parcels.pid[i]))
		var u: int = parcels.use[i]
		var h: float
		if parcels.assembled[i] == 1 or parcels.campus[i] == 1:
			h = _tower_h_draw(i, u, max_h, dr)
			fixed[j] = 1
			h = clampf(h, _ground_u[u] + cfg.crown_m, cfg.tower_h_max_m)
		else:
			h = mean_h * DetMath.exp_f(sigma * dr.normal())
			h = clampf(h, _ground_u[u] + cfg.crown_m, max_h)
			# A tower-class building in a corp's territory is a corp tower of that corp's old range (A-206): fixed, like an assembled site.
			if h >= _tower_h(i) and cfg.corp_ranges_m.has(_territory(i)):
				h = clampf(_tower_h_draw(i, u, max_h, dr), _ground_u[u] + cfg.crown_m, cfg.tower_h_max_m)
				fixed[j] = 1
		s[j] = _storeys_for(h, u)
		smax[j] = _storeys_for(max_h, u)
		fp0[j] = _footprint(i, land, coverage, false)
		area0[j] = absf(CityParcels._area(fp0[j])) if not fp0[j].is_empty() else 0.0
	for _pass in cfg.budget_passes:
		var sum := 0.0
		var free := 0.0
		for j in n:
			var i := ids[j]
			# A tower takes the tower floorplate: the area that counts is the one its tentative height would build.
			var tw := _height_of(s[j], parcels.use[i]) >= _tower_h(i)
			if tw and fpt_ok[j] == 0:
				fpt[j] = _footprint(i, land, coverage, true)
				areat[j] = absf(CityParcels._area(fpt[j])) if not fpt[j].is_empty() else 0.0
				fpt_ok[j] = 1
			var a := (areat[j] if tw else area0[j]) * float(s[j])
			sum += a
			if fixed[j] == 0:
				free += a
		if free <= 0.0:
			break
		var k := clampf((target - (sum - free)) / free, 0.25, 4.0)
		for j in n:
			if fixed[j] == 1:
				continue
			s[j] = clampi(roundi(float(s[j]) * k), 1, smax[j])
	# Finish each parcel.
	var floor_sum := 0.0
	for j in n:
		var i := ids[j]
		var dr := CityDraw.from_state(ArtSeed.state_str(ArtSeed.state_int(pre_parcel, parcels.pid[i]), "fin"))
		_finish(i, bi, land, s[j], smax[j], fld, dr, fp0[j], fpt[j] if fpt_ok[j] == 1 else null)
		floor_sum += footprint_area(i) * float(storeys[i])
		if s[j] >= smax[j] and fixed[j] == 0:
			capped[bi] = 1
	floor_m2[bi] = floor_sum


func _finish(i: int, bi: int, land: StringName, s: int, smax: int, fld: Dictionary, dr: CityDraw, fp_plain: PackedVector2Array,
		fp_tower_known: Variant) -> void:
	var u: int = parcels.use[i]
	var fr := parcels.frontage_m[i]
	var h := _height_of(s, u)
	var t := _type_of(i, land, u, s, h, fr)
	var storey := _storey_of(u)
	var ground := _ground_of(u)
	var tower := t == T_CORP_TOWER or t == T_OFFICE_TOWER or t == T_RES_TOWER
	var fp := fp_plain
	if tower:
		fp = fp_tower_known if fp_tower_known is PackedVector2Array else _footprint(i, land, float(fld["coverage"]), true)
	# Retail ground floor.
	var rg := false
	if t != T_CORP_TOWER and t != T_WAREHOUSE and t != T_FACTORY and t != T_SHED and parcels.campus[i] == 0:
		var rf: float = fld["retail"]
		var cls: int = parcels.front_class[i]
		var kk := 1.0 if (cls != CityParcels.NONE and cls <= CityStreets.COLLECTOR) else cfg.local_retail_k
		rg = u == CityParcels.USE_RETAIL or dr.u() < rf * kk
		if parcels.corner[i] == 1 and (land == &"commercial" or land == &"mixed") and rf > 0.0:
			rg = true
	if rg and u == CityParcels.USE_RESIDENTIAL:
		ground = cfg.retail_ground_m
		h = ground + float(s - 1) * storey + cfg.crown_m
	if t == T_CORP_TOWER:
		storey = cfg.corp_storey_m
		ground = cfg.corp_ground_m
		s = maxi(1, roundi((h - ground - cfg.crown_m) / storey) + 1)
		# PG5b: whole corp storeys never round a tower over the hard cap (`tower_h_max_m`)
		s = mini(s, maxi(1, int(floor((cfg.tower_h_max_m - ground - cfg.crown_m) / storey)) + 1))
		h = ground + float(s - 1) * storey + cfg.crown_m
	# Slenderness: a tower no slenderer than the band.
	var minside := _min_side(fp)
	var slender: float = float(cfg.slender_by_type.get(CityBuildingsConfigData.TYPES[t], cfg.slender_max))
	if not fp.is_empty() and minside > 0.0 and h > slender * minside:
		var cap_h := slender * minside
		s = maxi(1, int(floor((cap_h - ground - cfg.crown_m) / storey)) + 1)
		h = ground + float(s - 1) * storey + cfg.crown_m
	if fp.is_empty():
		return
	type[i] = t
	h_m[i] = h
	storeys[i] = s
	ground_h_m[i] = ground
	storey_h_m[i] = storey
	footprint[i] = fp
	retail_ground[i] = 1 if rg else 0
	var bs: Vector2i = cfg.basements[CityBuildingsConfigData.TYPES[t]]
	basements[i] = dr.range_i(bs.x, bs.y)
	var band: Vector2 = cfg.age_band[land]
	if parcels.campus[i] == 1:
		band = cfg.corp_age
	elif _core != &"" and _territory(i) == _core:
		band = cfg.core_age
	age[i] = lerpf(band.x, band.y, dr.u())
	lit_seed[i] = ArtSeed.state_close(ArtSeed.state_int(_lit_head, parcels.pid[i])) & 0x7fffffff
	corp[i] = _territory(i)
	parts[i] = _massing(i, t, h, s, storey, fp, dr)


func _territory(i: int) -> StringName:
	var c := _zones.cell_at(parcels.home[i])
	return _zones.raster.territory(c.x, c.y)


## The type of a parcel by use, height and frontage (the doc's order).
func _type_of(i: int, land: StringName, u: int, s: int, h: float, fr: float) -> int:
	if land == &"civic" and parcels.campus[i] == 0:
		return T_CIVIC
	if parcels.campus[i] == 1:
		return T_CORP_TOWER if h >= cfg.corp_tower_h_m else T_OFFICE_SLAB
	match u:
		CityParcels.USE_INDUSTRIAL:
			if h < cfg.shed_h_m:
				return T_SHED
			return T_WAREHOUSE if h < cfg.warehouse_h_m else T_FACTORY
		CityParcels.USE_OFFICE:
			return T_OFFICE_TOWER if h >= cfg.office_tower_h_m else T_OFFICE_SLAB
		CityParcels.USE_RETAIL:
			if s <= cfg.retail_box_storeys and fr >= cfg.retail_box_frontage_m:
				return T_RETAIL_BOX
			if h >= cfg.office_tower_h_m:
				return T_OFFICE_TOWER
			return T_OFFICE_SLAB if fr >= cfg.res_slab_frontage_m else T_WALKUP
	if h >= cfg.res_tower_h_m:
		return T_RES_TOWER
	if fr >= cfg.res_slab_frontage_m and h >= cfg.res_slab_h_m:
		return T_RES_SLAB
	if s <= cfg.rowhouse_storeys and fr <= cfg.rowhouse_frontage_m:
		return T_ROWHOUSE
	return T_WALKUP


## The footprint of parcel `i` (a quad inside it): front setback, side yards, the habitable depth (the tower depth for a tower);
## a superblock parcel (campus / yard) is inset to the block's coverage. Empty when too small.
func _footprint(i: int, land: StringName, coverage: float, tower: bool) -> PackedVector2Array:
	var q := parcels.polys[i]
	var w := q[0].distance_to(q[1])
	var d := q[0].distance_to(q[3])
	var x0 := 0.0
	var x1 := w
	var y0 := 0.0
	var y1 := d
	if parcels.campus[i] == 1 or land == &"industrial" or land == &"port":
		var k := (1.0 - sqrt(clampf(coverage, 0.05, 1.0))) * 0.5
		x0 = w * k
		x1 = w - w * k
		y0 = d * k
		y1 = d - d * k
	else:
		var sy: float = float(cfg.side_yard_m.get(land, 0.0))
		x0 = sy
		x1 = w - sy
		y0 = float(cfg.front_setback_m[land])
		y1 = minf(d, y0 + (cfg.tower_depth_m if tower else cfg.habitable_depth_m))
	if x1 - x0 < cfg.min_footprint_m or y1 - y0 < cfg.min_footprint_m:
		return PackedVector2Array()
	return PackedVector2Array([CityParcels._uv(q, x0 / w, y0 / d), CityParcels._uv(q, x1 / w, y0 / d), CityParcels._uv(q, x1 / w, y1 / d),
		CityParcels._uv(q, x0 / w, y1 / d)])


func _min_side(fp: PackedVector2Array) -> float:
	if fp.size() != 4:
		return 0.0
	return minf(fp[0].distance_to(fp[1]), fp[0].distance_to(fp[3]))


## `fp` inset by `m` metres on every side (empty when it would be under the least footprint).
func _inset(fp: PackedVector2Array, m: float) -> PackedVector2Array:
	var w := fp[0].distance_to(fp[1])
	var d := fp[0].distance_to(fp[3])
	if w - 2.0 * m < cfg.min_footprint_m or d - 2.0 * m < cfg.min_footprint_m:
		return PackedVector2Array()
	return PackedVector2Array([CityParcels._uv(fp, m / w, m / d), CityParcels._uv(fp, 1.0 - m / w, m / d), CityParcels._uv(fp, 1.0 - m / w, 1.0 - m / d),
		CityParcels._uv(fp, m / w, 1.0 - m / d)])


## The massing parts of a building: a podium and a set-back tower on a narrow street (or a residential tower), a second setback on a
## wide-street office / corp tower, else one volume.
func _massing(i: int, t: int, h: float, s: int, storey: float, fp: PackedVector2Array, dr: CityDraw) -> Array:
	var row := 0.0
	var e := parcels.front_edge[i]
	if e >= 0:
		row = _graph.row_m[e]
	var narrow := row < cfg.street_wide_m
	var tower := t == T_CORP_TOWER or t == T_OFFICE_TOWER or t == T_RES_TOWER
	var out: Array = []
	if (h > cfg.podium_trigger_h_m and narrow) or t == T_RES_TOWER:
		var ph := lerpf(cfg.podium_m.x, cfg.podium_m.y, dr.u())
		if t == T_RES_TOWER:
			ph = minf(ph, 3.0 * storey + cfg.retail_ground_m)
		ph = minf(ph, h * 0.7)
		var inset := _inset(fp, lerpf(cfg.tower_setback_m.x, cfg.tower_setback_m.y, dr.u()))
		if not inset.is_empty():
			out.append({"poly": fp, "y0": 0.0, "h": ph})
			out.append({"poly": inset, "y0": ph, "h": h - ph})
			return out
	if tower and h > cfg.podium_trigger_h_m and dr.u() < cfg.second_p:
		var cut := h * cfg.second_at
		var inset2 := _inset(fp, cfg.second_inset_m)
		if not inset2.is_empty():
			out.append({"poly": fp, "y0": 0.0, "h": cut})
			out.append({"poly": inset2, "y0": cut, "h": h - cut})
			return out
	out.append({"poly": fp, "y0": 0.0, "h": h})
	return out
