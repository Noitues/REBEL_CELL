class_name CityZoneMap
extends RefCounted
## PG2 (procgen S1, PROCGEN_REDESIGN 2.1, designer answers A-189): the zone map of a city seed. Per raster cell of the plan's
## rect (a block candidate: one lot of CityA2Raster today): the land use (CityZonesConfigData.LAND_USES), the HQ precinct
## (campus) it belongs to, the walk to the nearest station (`transit`), the distance to the old-city centre (`d_centre`) and to
## the nearest corp HQ (`d_hq`), all in plan metres x `plan_k()`; the use mix is a pure lookup of the land use.
## Pure data: no Node, no scene, no global RNG. The only seeded choice is each corporation's precinct width
## (`ArtSeed.derive(city_seed, "city_zones", ["precinct", corp id])`); everything else is a function of the A2 template.
## Cells are row-major over `rect`; ties go by corp id (a cell two precincts reach belongs to the lower id).

## The land uses (mirrors CityZonesConfigData.LAND_USES; the `land_use` byte indexes it).
const LAND_USES: Array[StringName] = CityZonesConfigData.LAND_USES
const WATER := 0
const PARK := 1
const CBD := 2
const COMMERCIAL := 3
const MIXED := 4
const RESIDENTIAL_MID := 5
const RESIDENTIAL_LOW := 6
const INFORMAL := 7
const INDUSTRIAL := 8
const PORT := 9
const CIVIC := 10
const TRANSPORT := 11
const NEIGHBOURS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var rect: Rect2i = Rect2i()
var city_seed: int = 0
var cfg: CityZonesConfigData = null
var raster: CityA2Raster = null
## Per cell: the land use byte.
var land_use: PackedByteArray = PackedByteArray()
## Per cell: 0, or the 1-based index into `precinct_ids` of the HQ precinct the cell is in (campus massing is allowed only here).
var campus: PackedByteArray = PackedByteArray()
## Per cell, metres: to the old-city centre, to the nearest corp HQ rect (0 inside), to the nearest station (capped).
var d_centre: PackedFloat32Array = PackedFloat32Array()
var d_hq: PackedFloat32Array = PackedFloat32Array()
var transit: PackedFloat32Array = PackedFloat32Array()
## The corps with a precinct, sorted by id; corp id -> {"hq": Rect2i (lots), "blocks": int, "rect": Rect2i (the precinct, lots)}.
var precinct_ids: Array[StringName] = []
var precincts: Dictionary = {}


## The zone map of `p_ras` over `p_rect` (the plan's rect). `hq_rects`: corp id -> Rect2i (CityPlan.hq_rects); `cell_id` is the
## Cell's territory (its HQ has no precinct); `p_cfg` the zones config.
static func make(p_ras: CityA2Raster, p_rect: Rect2i, hq_rects: Dictionary, cell_id: StringName, p_cfg: CityZonesConfigData,
		p_seed: int) -> CityZoneMap:
	var z := CityZoneMap.new()
	z.rect = p_rect
	z.city_seed = p_seed
	z.cfg = p_cfg
	z.raster = p_ras
	var n := p_rect.size.x * p_rect.size.y
	z.land_use.resize(n)
	z.campus.resize(n)
	z.d_centre.resize(n)
	z.d_hq.resize(n)
	z.transit.resize(n)
	z._precincts(hq_rects, cell_id)
	z._distances(hq_rects, cell_id)
	z._assign()
	return z


## The raster index of cell (i, j) of the rect (-1 outside).
func index(i: int, j: int) -> int:
	if not rect.has_point(Vector2i(i, j)):
		return -1
	return (j - rect.position.y) * rect.size.x + (i - rect.position.x)


## The cell (lots) of index `k`.
func cell_at(k: int) -> Vector2i:
	return Vector2i(rect.position.x + k % rect.size.x, rect.position.y + k / rect.size.x)


## The land use id of cell (i, j).
func land_use_of(i: int, j: int) -> StringName:
	var k := index(i, j)
	return LAND_USES[land_use[k]] if k >= 0 else &""


## The use mix of a land use byte: Vector4 (office, retail, residential, industrial floor-area shares).
func use_mix_of(use: int) -> Vector4:
	return cfg.use_mix.get(LAND_USES[use], Vector4.ZERO)


## The precinct corp id of cell `k` (&"" = none).
func campus_corp(k: int) -> StringName:
	var c := int(campus[k])
	return precinct_ids[c - 1] if c > 0 else &""


## True when cell `k` is inside a corp's HQ rect itself (the plaza blocks: coverage 0, the authored landmark stands there).
func in_hq_rect(k: int) -> bool:
	var c := int(campus[k])
	if c <= 0:
		return false
	return (precincts[precinct_ids[c - 1]]["hq"] as Rect2i).has_point(cell_at(k))


## SHA-256 hex of the data (the determinism digest).
func digest() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(land_use)
	ctx.update(campus)
	ctx.update(d_centre.to_byte_array())
	ctx.update(d_hq.to_byte_array())
	ctx.update(transit.to_byte_array())
	for id: StringName in precinct_ids:
		ctx.update(("%s:%d" % [id, int(precincts[id]["blocks"])]).to_utf8_buffer())
	return ctx.finish().hex_encode()


func _m_per_cell() -> float:
	return raster.metres_per_lot * cfg.plan_k()


## Each corp's precinct: its HQ rect grown by a seeded 2..3 blocks (ArtSeed: pure, never a shared stream).
func _precincts(hq_rects: Dictionary, cell_id: StringName) -> void:
	var ids: Array = hq_rects.keys()
	IdSort.sort_ids(ids)
	for id: StringName in ids:
		if id == cell_id:
			continue
		var s := ArtSeed.derive(city_seed, String(RngStreams.CITY_ZONES_STREAM), ["precinct", String(id)])
		var u := ArtSeed.uniform(ArtSeed.splitmix64(s)[1])
		var span := cfg.precinct_blocks_max - cfg.precinct_blocks_min + 1
		var b := cfg.precinct_blocks_min + mini(int(u * float(span)), span - 1)
		var hq: Rect2i = hq_rects[id]
		precinct_ids.append(id)
		precincts[id] = {"hq": hq, "blocks": b, "rect": hq.grow(b)}


func _distances(hq_rects: Dictionary, cell_id: StringName) -> void:
	var w := rect.size.x
	var mpc := _m_per_cell()
	var centre := raster.lot_of(raster.a2.old_city_centre)
	var hqs: Array[Rect2i] = []
	for id: StringName in precinct_ids:
		hqs.append(precincts[id]["hq"])
	transit.fill(cfg.transit_cap_m)
	for k in w * rect.size.y:
		var c := cell_at(k)
		var p := Vector2(c) + Vector2(0.5, 0.5)
		d_centre[k] = p.distance_to(centre) * mpc
		var best := INF
		for r in hqs:
			var dx := maxf(maxf(float(r.position.x) - p.x, p.x - float(r.end.x)), 0.0)
			var dy := maxf(maxf(float(r.position.y) - p.y, p.y - float(r.end.y)), 0.0)
			best = minf(best, Vector2(dx, dy).length())
		d_hq[k] = best * mpc if best < INF else cfg.transit_cap_m * 100.0
	# Transit: stamp each station over the cells within the cap (nearest wins).
	var reach := int(ceil(cfg.transit_cap_m / mpc)) + 1
	for st: Dictionary in raster.a2.stations:
		if not cfg.station_kinds.has(String(st["kind"])):
			continue
		var sp := raster.lot_of(st["position"])
		var c0 := Vector2i(sp.floor())
		for j in range(c0.y - reach, c0.y + reach + 1):
			for i in range(c0.x - reach, c0.x + reach + 1):
				var k := index(i, j)
				if k < 0:
					continue
				var d := (Vector2(i, j) + Vector2(0.5, 0.5)).distance_to(sp) * mpc
				if d < transit[k]:
					transit[k] = d


## The cells (rect indices) whose centre lies inside metre polygon `poly`.
func _cells_in(poly: PackedVector2Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var lp := PackedVector2Array()
	for q in poly:
		var l := raster.lot_of(q)
		lp.append(l)
		lo = Vector2(minf(lo.x, l.x), minf(lo.y, l.y))
		hi = Vector2(maxf(hi.x, l.x), maxf(hi.y, l.y))
	for j in range(int(floor(lo.y)), int(ceil(hi.y)) + 1):
		for i in range(int(floor(lo.x)), int(ceil(hi.x)) + 1):
			var k := index(i, j)
			if k >= 0 and Geometry2D.is_point_in_polygon(Vector2(i, j) + Vector2(0.5, 0.5), lp):
				out.append(k)
	return out


func _mask(polys: Array) -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(land_use.size())
	for poly: PackedVector2Array in polys:
		for k in _cells_in(poly):
			m[k] = 1
	return m


func _assign() -> void:
	var n := land_use.size()
	var a2 := raster.a2
	var m_industry := _mask(a2.land_polys.get(&"industry", []))
	var m_informal := _mask(a2.land_polys.get(&"informal_housing", []))
	var m_plaza := _mask(a2.land_polys.get(&"plazas", []))
	var m_cem := _mask(a2.land_polys.get(&"cemeteries", []))
	var m_air := _mask(a2.land_polys.get(&"airport", []))
	var m_port := PackedByteArray()
	m_port.resize(n)
	if not a2.port.is_empty():
		m_port = _mask([a2.port["terminal"]])
	var m_market := PackedByteArray()
	m_market.resize(n)
	for mk in a2.markets:
		var l := raster.lot_of(mk).floor()
		var km := index(int(l.x), int(l.y))
		if km >= 0:
			m_market[km] = 1
	# Commercial frontage: cells within `arterial_depth_blocks` (4-neighbour steps) of a road of the listed classes.
	var ranks := {}
	for cn in cfg.commercial_road_classes:
		var ri := CityPlanA2.ROAD_CLASSES.find(StringName(cn))
		if ri >= 0:
			ranks[ri + 1] = true
	var front := PackedByteArray()
	front.resize(n)
	var frontier: Array[int] = []
	for k in n:
		var c := cell_at(k)
		if ranks.has(raster.road_rank(c.x, c.y)):
			front[k] = 1
			frontier.append(k)
	for _step in cfg.arterial_depth_blocks:
		var nxt: Array[int] = []
		for k in frontier:
			var c := cell_at(k)
			for d: Vector2i in NEIGHBOURS:
				var q := index(c.x + d.x, c.y + d.y)
				if q >= 0 and front[q] == 0:
					front[q] = 1
					nxt.append(q)
		frontier = nxt
	# The precinct cells (the lower corp id wins a shared cell).
	for pi in precinct_ids.size():
		var pr: Rect2i = precincts[precinct_ids[pi]]["rect"]
		for j in range(pr.position.y, pr.end.y):
			for i in range(pr.position.x, pr.end.x):
				var k := index(i, j)
				if k >= 0 and campus[k] == 0:
					campus[k] = pi + 1
	for k in n:
		var c := cell_at(k)
		land_use[k] = _land_use_of_cell(k, c, m_industry, m_informal, m_plaza, m_cem, m_air, m_port, m_market, front)
		if land_use[k] == WATER or land_use[k] == PARK:
			campus[k] = 0


func _land_use_of_cell(k: int, c: Vector2i, m_industry: PackedByteArray, m_informal: PackedByteArray, m_plaza: PackedByteArray,
		m_cem: PackedByteArray, m_air: PackedByteArray, m_port: PackedByteArray, m_market: PackedByteArray, front: PackedByteArray) -> int:
	if raster.is_water(c.x, c.y):
		return WATER
	if raster.is_park(c.x, c.y) or (raster.plan_parks and m_cem[k] == 1):
		return PARK
	if campus[k] > 0:
		return CBD
	if m_port[k] == 1:
		return PORT
	if m_air[k] == 1:
		return TRANSPORT
	var nk := String(raster.neighbourhood_kind(c.x, c.y))
	if m_industry[k] == 1 or cfg.industrial_kinds.has(nk):
		return INDUSTRIAL
	if m_informal[k] == 1 or cfg.informal_kinds.has(nk):
		return INFORMAL
	if m_plaza[k] == 1:
		return CIVIC
	if m_market[k] == 1:
		return COMMERCIAL
	if d_centre[k] <= cfg.cbd_r_m or d_hq[k] <= cfg.cbd_hq_r_m:
		return CBD
	if front[k] == 1:
		return COMMERCIAL
	if transit[k] <= cfg.station_r_m:
		return MIXED
	if d_centre[k] > cfg.low_from_m or cfg.low_kinds.has(nk):
		return RESIDENTIAL_LOW
	return RESIDENTIAL_MID
