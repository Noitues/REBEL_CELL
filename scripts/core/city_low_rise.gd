class_name CityLowRise
extends RefCounted
## The one definition of "low-rise break" (CITY_GEN_EVAL A-107): a building of the dense core whose roof is under `frac` of the
## median roof of its neighbourhood. The core is the dense zone at least `exclude` lots (Manhattan) from the water and any park, where
## low rise is by rule. The neighbourhood is the 3 x 3 blocks of `block` lots round the building's block. Shared by CityLint (which
## measures the share) and CityA2Builder (which steers it into the target band). Pure.


## Manhattan distance (lots, capped) from every lot of `src` (non-zero = source); 0 on a source, `cap` when none is that near.
static func dist_field(rect: Rect2i, src: PackedByteArray, cap: int) -> PackedByteArray:
	var w := rect.size.x
	var n := w * rect.size.y
	var d := PackedByteArray()
	d.resize(n)
	for k in n:
		d[k] = 0 if src[k] != 0 else cap
	for k in n:
		var best := int(d[k])
		if best == 0:
			continue
		if k % w > 0:
			best = mini(best, int(d[k - 1]) + 1)
		if k >= w:
			best = mini(best, int(d[k - w]) + 1)
		d[k] = mini(best, cap)
	for k in range(n - 1, -1, -1):
		var best := int(d[k])
		if best == 0:
			continue
		if k % w < w - 1:
			best = mini(best, int(d[k + 1]) + 1)
		if k + w < n:
			best = mini(best, int(d[k + w]) + 1)
		d[k] = mini(best, cap)
	return d


## 1 for every dense lot that is at least `exclude` lots from the water (`water` != 0) and from any park lot (`kind` == `park_kind`).
static func core_mask(rect: Rect2i, kind: PackedByteArray, water: PackedByteArray, dense: PackedByteArray, park_kind: int, exclude: int) -> PackedByteArray:
	var n := rect.size.x * rect.size.y
	var src := PackedByteArray()
	src.resize(n)
	for k in n:
		if water[k] != 0 or kind[k] == park_kind:
			src[k] = 1
	var d := dist_field(rect, src, maxi(exclude, 1) + 1)
	var out := PackedByteArray()
	out.resize(n)
	for k in n:
		if dense[k] != 0 and d[k] > exclude:
			out[k] = 1
	return out


## The roof (top) of building cell `c` ({"extrusions": [{"z0", "h"}]}): the highest z0 + h.
static func cell_top(c: Dictionary) -> float:
	if c.has("h"):
		return float(c["h"])  # the lint's flat form
	var top := 0.0
	for e: Dictionary in c["extrusions"]:
		top = maxf(top, float(e["z0"]) + float(e["h"]))
	return top


## Finds the low breaks among `cells` ({"cell": Rect2i, "extrusions"}): returns {"members": Array[int] (cell indices in the core), "low": Array[int],
## "median": Dictionary cell index -> the median roof its test used}.
static func analyse(rect: Rect2i, cells: Array, core: PackedByteArray, block: int, frac: float) -> Dictionary:
	var blocks := {}
	var members: Array[int] = []
	var block_of: Dictionary = {}
	var tops := {}
	for ci in cells.size():
		var f := ((cells[ci] as Dictionary)["cell"] as Rect2i).end - Vector2i.ONE
		if not rect.has_point(f) or core[(f.y - rect.position.y) * rect.size.x + (f.x - rect.position.x)] == 0:
			continue
		var b := Vector2i(floori(float(f.x - rect.position.x) / block), floori(float(f.y - rect.position.y) / block))
		if not blocks.has(b):
			blocks[b] = []
		var top := cell_top(cells[ci])
		(blocks[b] as Array).append(top)
		members.append(ci)
		block_of[ci] = b
		tops[ci] = top
	var med := {}
	var keys: Array = blocks.keys()
	for b: Vector2i in keys:
		var hs: Array = []
		for dj in range(-1, 2):
			for di in range(-1, 2):
				hs.append_array(blocks.get(b + Vector2i(di, dj), []))
		hs.sort_custom(func(a: float, c: float) -> bool: return a < c)
		med[b] = float(hs[hs.size() / 2]) if not hs.is_empty() else 0.0
	var low: Array[int] = []
	var median := {}
	for ci in members:
		var m: float = med[block_of[ci]]
		median[ci] = m
		if float(tops[ci]) < frac * m:
			low.append(ci)
	return {"members": members, "low": low, "median": median}
