class_name CityPrismGrid
extends RefCounted
## PERF5f: a spatial index of a city model's prisms, so the street camera's per-pose reads (the occluder classification, the sky
## beams, the staged road's hidden set and wet forecourt) touch the prisms near the eye instead of walking every prism of the city
## (the denser city has ~30 % more of them). Two maps: prism centres by world bucket (CityConfig.prism_grid_lots lots a side) and
## prisms by the lot cells they cover. Pure and read-only; the answers equal the full walks' (tests/unit/test_perf5_city.gd).

## Prism indices by centre bucket: Vector2i -> PackedInt32Array (ascending).
var _centres: Dictionary = {}
## Prism indices by covered lot: Vector2i -> PackedInt32Array (ascending).
var _cells: Dictionary = {}
var _bucket_bu: float = 1.0
var _count: int = 0
## PERF5g: the HQ prisms (a few, blocks of their own: the street's foreground reads them whole).
var _hq: PackedInt32Array = PackedInt32Array()
var _sig: Array = []
## PZ1: the largest footprint box diagonal of any prism (BU): a centre farther than `r + reach` from a shape has no footprint
## sample within `r` of it.
var reach: float = 0.0

static var _cache: CityPrismGrid = null
static var _cache_id: int = 0


## The grid of `m`'s prisms, kept for the last model asked (a model's prism list never changes once built).
static func of(cfg: CityConfig, m: CityModel) -> CityPrismGrid:
	if _cache != null and _cache_id == m.get_instance_id() and _cache._count == m.prisms.size():
		return _cache
	_cache = build(cfg, m.prisms)
	_cache_id = m.get_instance_id()
	return _cache


## PERF5g: the grid of `prisms` for callers that hold the list but not the model (BStreetStage's key sets): the cached grid when
## its count and end keys match, else a new one (kept).
static func for_prisms(cfg: CityConfig, prisms: Array[Dictionary]) -> CityPrismGrid:
	var sig := _sig_of(prisms)
	if _cache != null and _cache._sig == sig:
		return _cache
	_cache = build(cfg, prisms)
	_cache_id = 0
	return _cache


static func _sig_of(prisms: Array[Dictionary]) -> Array:
	if prisms.is_empty():
		return [0]
	return [prisms.size(), int(prisms[0].get("key", -1)), int(prisms[-1].get("key", -1))]


## A grid over `prisms` (dictionaries with "centre" (world X/Z) and "cell" (lots)).
static func build(cfg: CityConfig, prisms: Array[Dictionary]) -> CityPrismGrid:
	var g := CityPrismGrid.new()
	g._bucket_bu = maxf(float(cfg.prism_grid_lots) * cfg.lot_bu, 1.0)
	g._count = prisms.size()
	g._sig = _sig_of(prisms)
	for n in prisms.size():
		var pr: Dictionary = prisms[n]
		if bool(pr.get("hq", false)):
			g._hq.append(n)
		var c: Vector2 = pr["centre"]
		var poly: PackedVector2Array = pr.get("poly", PackedVector2Array())
		if not poly.is_empty():
			var lo := poly[0]
			var hi := poly[0]
			for q in poly:
				lo = lo.min(q)
				hi = hi.max(q)
			g.reach = maxf(g.reach, (hi - lo).length())
		var bk := Vector2i(floori(c.x / g._bucket_bu), floori(c.y / g._bucket_bu))
		var a: PackedInt32Array = g._centres.get(bk, PackedInt32Array())
		a.append(n)
		g._centres[bk] = a
		var cell: Rect2i = pr["cell"]
		for y in range(cell.position.y, cell.end.y):
			for x in range(cell.position.x, cell.end.x):
				var lk := Vector2i(x, y)
				var b: PackedInt32Array = g._cells.get(lk, PackedInt32Array())
				b.append(n)
				g._cells[lk] = b
	return g


## The prism indices whose centre may lie within `radius` BU of world point `c`: every prism in a bucket the square [c +- radius]
## touches (a superset of those within `radius`; the caller keeps its own distance test). Bucket by bucket, ascending within one.
func near(c: Vector2, radius: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var x0 := floori((c.x - radius) / _bucket_bu)
	var x1 := floori((c.x + radius) / _bucket_bu)
	var y0 := floori((c.y - radius) / _bucket_bu)
	var y1 := floori((c.y + radius) / _bucket_bu)
	for by in range(y0, y1 + 1):
		for bx in range(x0, x1 + 1):
			var a: PackedInt32Array = _centres.get(Vector2i(bx, by), PackedInt32Array())
			if not a.is_empty():
				out.append_array(a)
	return out


## PZ1: the prism indices whose centre may lie within `radius` BU of segment `a`-`b` (a capsule): every prism in a bucket the
## capsule touches (a superset; the caller keeps its own test), bucket rows in order, ascending within one. A long segment (the
## jack's dive from the map's far-back eye) reads a strip of the city, not the whole disk round its middle.
func near_segment(a: Vector2, b: Vector2, radius: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var x0 := floori((minf(a.x, b.x) - radius) / _bucket_bu)
	var x1 := floori((maxf(a.x, b.x) + radius) / _bucket_bu)
	var y0 := floori((minf(a.y, b.y) - radius) / _bucket_bu)
	var y1 := floori((maxf(a.y, b.y) + radius) / _bucket_bu)
	for by in range(y0, y1 + 1):
		for bx in range(x0, x1 + 1):
			var a2: PackedInt32Array = _centres.get(Vector2i(bx, by), PackedInt32Array())
			if a2.is_empty():
				continue
			if seg_rect_dist(a, b, Rect2(Vector2(bx, by) * _bucket_bu, Vector2(_bucket_bu, _bucket_bu))) <= radius:
				out.append_array(a2)
	return out


## The distance from segment `a`-`b` to rect `r` (0 when they meet).
static func seg_rect_dist(a: Vector2, b: Vector2, r: Rect2) -> float:
	if r.has_point(a) or r.has_point(b):
		return 0.0
	var cs: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var d := INF
	for i in 4:
		var p: Vector2 = cs[i]
		var q: Vector2 = cs[(i + 1) % 4]
		if Geometry2D.segment_intersects_segment(a, b, p, q) != null:
			return 0.0
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
		d = minf(d, a.distance_to(Geometry2D.get_closest_point_to_segment(a, p, q)))
		d = minf(d, b.distance_to(Geometry2D.get_closest_point_to_segment(b, p, q)))
	return d


## The prism indices covering lot `lot` (ascending; none for an empty lot).
func at_lot(lot: Vector2i) -> PackedInt32Array:
	return _cells.get(lot, PackedInt32Array())


## PERF5g: the ascending indices of the HQ blocks.
func hq_prisms() -> PackedInt32Array:
	return _hq


## PERF5g: the ascending indices of the prisms covering any lot in the inclusive lot box [lo, hi].
func in_lot_box(lo: Vector2i, hi: Vector2i) -> Array[int]:
	var seen := {}
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			for n: int in at_lot(Vector2i(x, y)):
				seen[n] = true
	var out: Array[int] = []
	for n: int in seen:
		out.append(n)
	IdSort.sort_ids(out)
	return out


## The ascending prism indices covering any lot key of `lots` (a Dictionary keyed by Vector2i).
func covering(lots: Dictionary) -> Array[int]:
	var seen := {}
	for k: Vector2i in lots:
		for n: int in at_lot(k):
			seen[n] = true
	var out: Array[int] = []
	for n: int in seen:
		out.append(n)
	IdSort.sort_ids(out)
	return out
