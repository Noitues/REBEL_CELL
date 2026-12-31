class_name CityDensityField
extends RefCounted
## PG2 (procgen S3, PROCGEN_REDESIGN 2.3, designer answers A-189): the density and height heatmap of a city seed, one real
## field read by the view and every later stage. Per cell of the zone map: `far` (floor-area ratio), `coverage` (site
## coverage 0-1), `mean_h_m` and `max_h_m` (metres), `p_tower`, `retail_front`, `night_k`, plus `far_base` (the land use's FAR
## after the Clark gradient only, before the modifiers: always inside the land use's band) and a coarse grid (one sample per
## `coarse_step` blocks) for the far LOD and the map's hotmap read. Pure data: the only seeded part is the block-scale noise
## lattice (`ArtSeed.derive(city_seed, "city_density", ["noise", gx, gy])`, stream CITY_DENSITY_STREAM's name); no global RNG.
##
## Order: far_base = clamp(hi x pull, lo, hi), pull = max(DetMath.exp_f(-k x km)) over the old city and every corp HQ -> x the territory
## corp's tower bias -> x transit bump -> x waterfront / river step-down -> x slope -> a 3x3 box blur over built land -> x
## (1 +- noise). Height: mean_h = far / coverage x storey; max_h = mean_h x peak_k. A corp's HQ rect has coverage 0 (plaza and
## the authored landmark); the blocks round it (the campus precinct) take the corp's far_mul and peak_k.

const SEA_NEIGHBOURS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var zones: CityZoneMap = null
var cfg: CityDensityConfigData = null
var city_seed: int = 0
var far: PackedFloat32Array = PackedFloat32Array()
var far_base: PackedFloat32Array = PackedFloat32Array()
var coverage: PackedFloat32Array = PackedFloat32Array()
var mean_h_m: PackedFloat32Array = PackedFloat32Array()
var max_h_m: PackedFloat32Array = PackedFloat32Array()
var p_tower: PackedFloat32Array = PackedFloat32Array()
var retail_front: PackedFloat32Array = PackedFloat32Array()
var night_k: PackedFloat32Array = PackedFloat32Array()
## The coarse grid (row-major, `coarse_size` cells, each the mean of `coarse_step` x `coarse_step` blocks).
var coarse_size: Vector2i = Vector2i.ZERO
var coarse_far: PackedFloat32Array = PackedFloat32Array()
var coarse_mean_h_m: PackedFloat32Array = PackedFloat32Array()
## Blocks from the sea / a river per cell (0 = none within the cap), kept for the tests and the heatmap.
var sea_blocks: PackedByteArray = PackedByteArray()
var river_blocks: PackedByteArray = PackedByteArray()


## The density field of `p_zones`. `terrain` (CityA2Terrain) gives the slope; null = flat.
static func make(p_zones: CityZoneMap, p_cfg: CityDensityConfigData, terrain: CityA2Terrain = null) -> CityDensityField:
	var f := CityDensityField.new()
	f.zones = p_zones
	f.cfg = p_cfg
	f.city_seed = p_zones.city_seed
	var n := p_zones.land_use.size()
	f.far.resize(n)
	f.far_base.resize(n)
	f.coverage.resize(n)
	f.mean_h_m.resize(n)
	f.max_h_m.resize(n)
	f.p_tower.resize(n)
	f.retail_front.resize(n)
	f.night_k.resize(n)
	f.sea_blocks.resize(n)
	f.river_blocks.resize(n)
	f._water_distances()
	f._far_pass(terrain)
	f._smooth()
	f._heights()
	f._coarse()
	return f


## The cell index of lot (i, j) (-1 outside).
func index(i: int, j: int) -> int:
	return zones.index(i, j)


## The drawn height (BU) of a building of cell `k` for its draw `u` in [0, 1): mean_h_m x lerp(h_low_k, peak, u ^ h_pow), capped
## at max_h_m, in BU through `bu_per_m()`; -1.0 when the cell is not field-driven (water, park, an HQ rect: no density).
func building_h_bu(k: int, u: float) -> float:
	if k < 0 or mean_h_m[k] <= 0.0:
		return -1.0
	var peak := max_h_m[k] / mean_h_m[k]
	var hm := minf(mean_h_m[k] * lerpf(cfg.h_low_k, peak, DetMath.pow_f(clampf(u, 0.0, 1.0), cfg.h_pow)), max_h_m[k])
	return maxf(hm * cfg.bu_per_m(), cfg.min_h_bu)


## SHA-256 hex of the field (the determinism digest).
func digest() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for arr: PackedFloat32Array in [far, far_base, coverage, mean_h_m, max_h_m, p_tower, retail_front, night_k, coarse_far, coarse_mean_h_m]:
		ctx.update(arr.to_byte_array())
	return ctx.finish().hex_encode()


func _is_built(k: int) -> bool:
	var u := int(zones.land_use[k])
	return u != CityZoneMap.WATER and u != CityZoneMap.PARK


## Blocks (4-neighbour steps) from the sea and from a river: a land cell next to water is 1; 0 = beyond the reach kept.
func _water_distances() -> void:
	var reach := maxi(cfg.shore_step_blocks + 1, cfg.river_reach_blocks)
	var ras := zones.raster
	for kind in [CityA2Raster.SEA, CityA2Raster.RIVER]:
		var dist := PackedByteArray()
		dist.resize(zones.land_use.size())
		var frontier: Array[int] = []
		for k in dist.size():
			var c := zones.cell_at(k)
			if int(ras.water[ras.index(c.x, c.y)]) == kind:
				frontier.append(k)
		for step in reach:
			var nxt: Array[int] = []
			for k in frontier:
				var c := zones.cell_at(k)
				for d: Vector2i in SEA_NEIGHBOURS:
					var q := zones.index(c.x + d.x, c.y + d.y)
					if q >= 0 and dist[q] == 0 and int(ras.water[ras.index(c.x + d.x, c.y + d.y)]) == 0:
						dist[q] = step + 1
						nxt.append(q)
			frontier = nxt
		if kind == CityA2Raster.SEA:
			sea_blocks = dist
		else:
			river_blocks = dist


## The Clark pull (0-1) of cell `k`: the strongest of the old city's and each corp HQ's DetMath.exp_f(-k x km).
func _pull(k: int, hq_km: Dictionary) -> float:
	var p := DetMath.exp_f(-cfg.centre_k * zones.d_centre[k] / 1000.0)
	for id: StringName in zones.precinct_ids:
		var row: Dictionary = cfg.corp_table.get(id, {})
		if row.is_empty():
			continue
		p = maxf(p, DetMath.exp_f(-float(row["k"]) * float(hq_km[id][k]) / 1000.0))
	return p


func _far_pass(terrain: CityA2Terrain) -> void:
	var ras := zones.raster
	var mpc := zones.raster.metres_per_lot * zones.cfg.plan_k()
	# Distance (m) from each cell to each corp's HQ rect, for the per-corp pulls.
	var slopes := terrain.lot_slopes(zones.rect) if terrain != null else PackedFloat64Array()
	var hq_km := {}
	for id: StringName in zones.precinct_ids:
		var r: Rect2i = zones.precincts[id]["hq"]
		var d := PackedFloat32Array()
		d.resize(zones.land_use.size())
		for k in d.size():
			var p := Vector2(zones.cell_at(k)) + Vector2(0.5, 0.5)
			var dx := maxf(maxf(float(r.position.x) - p.x, p.x - float(r.end.x)), 0.0)
			var dy := maxf(maxf(float(r.position.y) - p.y, p.y - float(r.end.y)), 0.0)
			d[k] = Vector2(dx, dy).length() * mpc
		hq_km[id] = d
	for k in zones.land_use.size():
		var use := int(zones.land_use[k])
		var uid: StringName = CityZoneMap.LAND_USES[use]
		if not _is_built(k):
			continue
		var band: Vector2 = cfg.far_band[uid]
		var c := zones.cell_at(k)
		var campus_id := zones.campus_corp(k)
		var corp: Dictionary = cfg.corp_table.get(ras.territory(c.x, c.y), {})
		var base := clampf(band.y * _pull(k, hq_km), band.x, band.y)
		far_base[k] = base
		var f := base
		if campus_id != &"" and cfg.corp_table.has(campus_id):
			f = band.y * float(cfg.corp_table[campus_id]["far_mul"])
		elif not corp.is_empty():
			f *= float(corp["far_mul"])
		var t := zones.transit[k]
		f *= lerpf(cfg.transit_k, 1.0, clampf((t - cfg.transit_near_m) / (cfg.transit_far_m - cfg.transit_near_m), 0.0, 1.0))
		var cov := float(cfg.coverage[uid])
		var sb := int(sea_blocks[k])
		if sb == 1:
			f *= cfg.shore_far_k
			cov = cfg.shore_coverage
		elif sb > 1 and sb <= cfg.shore_step_blocks + 1:
			f *= cfg.step_far_k
		var rb := int(river_blocks[k])
		if rb > 0 and rb <= cfg.river_reach_blocks and sb == 0:
			f *= cfg.river_far_k
		if terrain != null:
			var slope: float = slopes[k]
			f *= 1.0 - smoothstep(cfg.slope_from, cfg.slope_to, slope)
		if campus_id != &"":
			cov = cfg.campus_coverage
		if zones.in_hq_rect(k):
			f = 0.0
			cov = 0.0
		far[k] = f
		coverage[k] = cov


## A 3x3 box blur over built land (blocks of equal area: plain mean), then +-noise_amp block-scale value noise.
func _smooth() -> void:
	var w := zones.rect.size.x
	var h := zones.rect.size.y
	var cur := far.duplicate()
	for _pass in cfg.blur_passes:
		var nxt := cur.duplicate()
		for k in cur.size():
			if not _is_built(k) or zones.in_hq_rect(k):
				continue
			var x := k % w
			var y := k / w
			var sum := 0.0
			var cnt := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var xx := x + dx
					var yy := y + dy
					if xx < 0 or yy < 0 or xx >= w or yy >= h:
						continue
					var q := yy * w + xx
					if _is_built(q) and not zones.in_hq_rect(q):
						sum += cur[q]
						cnt += 1
			nxt[k] = sum / float(cnt)
		cur = nxt
	var gw := (w + cfg.noise_cell - 1) / cfg.noise_cell + 2
	var gh := (h + cfg.noise_cell - 1) / cfg.noise_cell + 2
	var lattice := PackedFloat32Array()
	lattice.resize(gw * gh)
	for gy in gh:
		for gx in gw:
			var s := ArtSeed.derive(city_seed, String(RngStreams.CITY_DENSITY_STREAM), ["noise", gx, gy])
			lattice[gy * gw + gx] = ArtSeed.uniform(ArtSeed.splitmix64(s)[1])
	for k in cur.size():
		if not _is_built(k) or zones.in_hq_rect(k):
			far[k] = 0.0
			continue
		var fx := (float(k % w) + 0.5) / float(cfg.noise_cell)
		var fy := (float(k / w) + 0.5) / float(cfg.noise_cell)
		var x0 := int(floor(fx))
		var y0 := int(floor(fy))
		var tx := smoothstep(0.0, 1.0, fx - float(x0))
		var ty := smoothstep(0.0, 1.0, fy - float(y0))
		var v := lerpf(lerpf(lattice[y0 * gw + x0], lattice[y0 * gw + x0 + 1], tx),
				lerpf(lattice[(y0 + 1) * gw + x0], lattice[(y0 + 1) * gw + x0 + 1], tx), ty)
		far[k] = cur[k] * (1.0 + cfg.noise_amp * (2.0 * v - 1.0))


func _heights() -> void:
	var ras := zones.raster
	for k in far.size():
		if not _is_built(k):
			continue
		var uid: StringName = CityZoneMap.LAND_USES[int(zones.land_use[k])]
		var c := zones.cell_at(k)
		var campus_id := zones.campus_corp(k)
		var cov := coverage[k]
		if cov > 0.0:
			mean_h_m[k] = minf(far[k] / cov * float(cfg.storey_m[uid]), cfg.max_build_h_m)
		var peak := float(cfg.peak_k[uid])
		var night := 1.0
		var corp: Dictionary = cfg.corp_table.get(ras.territory(c.x, c.y), {})
		if campus_id != &"" and cfg.corp_table.has(campus_id):
			peak = maxf(peak, float(cfg.corp_table[campus_id]["peak_k"]))
		if not corp.is_empty():
			night = float(corp["night"])
		max_h_m[k] = minf(mean_h_m[k] * peak, cfg.max_build_h_m)
		var hi: float = (cfg.far_band[uid] as Vector2).y
		p_tower[k] = clampf(float(cfg.tower_share[uid]) * far[k] / hi, 0.0, 1.0) if not zones.in_hq_rect(k) else 0.0
		retail_front[k] = float(cfg.retail_front[uid])
		night_k[k] = float(cfg.night_k[uid]) * night


func _coarse() -> void:
	var s := cfg.coarse_step
	var w := zones.rect.size.x
	var h := zones.rect.size.y
	coarse_size = Vector2i((w + s - 1) / s, (h + s - 1) / s)
	coarse_far.resize(coarse_size.x * coarse_size.y)
	coarse_mean_h_m.resize(coarse_size.x * coarse_size.y)
	for cy in coarse_size.y:
		for cx in coarse_size.x:
			var sf := 0.0
			var sh := 0.0
			var cnt := 0
			for y in range(cy * s, mini((cy + 1) * s, h)):
				for x in range(cx * s, mini((cx + 1) * s, w)):
					sf += far[y * w + x]
					sh += mean_h_m[y * w + x]
					cnt += 1
			coarse_far[cy * coarse_size.x + cx] = sf / float(cnt)
			coarse_mean_h_m[cy * coarse_size.x + cx] = sh / float(cnt)
