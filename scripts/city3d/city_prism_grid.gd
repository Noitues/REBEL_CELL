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

static var _cache: CityPrismGrid = null
static var _cache_id: int = 0


## The grid of `m`'s prisms, kept for the last model asked (a model's prism list never changes once built).
static func of(cfg: CityConfig, m: CityModel) -> CityPrismGrid:
	if _cache != null and _cache_id == m.get_instance_id() and _cache._count == m.prisms.size():
		return _cache
	_cache = build(cfg, m.prisms)
	_cache_id = m.get_instance_id()
	return _cache


## A grid over `prisms` (dictionaries with "centre" (world X/Z) and "cell" (lots)).
static func build(cfg: CityConfig, prisms: Array[Dictionary]) -> CityPrismGrid:
	var g := CityPrismGrid.new()
	g._bucket_bu = maxf(float(cfg.prism_grid_lots) * cfg.lot_bu, 1.0)
	g._count = prisms.size()
	for n in prisms.size():
		var pr: Dictionary = prisms[n]
		var c: Vector2 = pr["centre"]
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


## The prism indices covering lot `lot` (ascending; none for an empty lot).
func at_lot(lot: Vector2i) -> PackedInt32Array:
	return _cells.get(lot, PackedInt32Array())


## The ascending prism indices covering any lot key of `lots` (a Dictionary keyed by Vector2i).
func covering(lots: Dictionary) -> Array[int]:
	var seen := {}
	for k: Vector2i in lots:
		for n: int in at_lot(k):
			seen[n] = true
	var out: Array[int] = []
	for n: int in seen:
		out.append(n)
	out.sort()
	return out
