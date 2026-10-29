class_name CityArtDistricts
extends RefCounted
## G1 round 19 (ART CALL 18): district structure for the 320 px squint. The city's ordinary (sprawl) buildings are split into art districts by a deterministic Voronoi over the city rect: each district has its own
## hue and value (one cool and dark, one warm, one neon-dense, a teal glass one, ...), neighbours never share a profile, and the buildings along the borders form dark gaps. A few tall towers, spread apart, are the
## white-hot landmarks. Pure and seeded by the city seed; no randomness beyond the hash. The kind is packed with the territory into COLOR.a of the building instance (see `pack`).
## Kinds: 0 none, 1..N the district profiles (config order), `gap_kind()` the dark border band, `tower_kind()` a white-hot tower.

## The towers picked by `prepare` (prism key -> true), for the model of the view being built.
static var towers: Dictionary = {}
static var _seeds_cache: Dictionary = {}


## The number of district profiles in `cfg`.
static func profile_count(cfg: CityConfig) -> int:
	return cfg.art_district_gain.size() - 4


## The kind id of the dark border band.
static func gap_kind(cfg: CityConfig) -> int:
	return profile_count(cfg) + 1


## The kind id of the white-hot towers.
static func tower_kind(cfg: CityConfig) -> int:
	return profile_count(cfg) + 2


## The kind id of the amber district's feathered edge (amber fading into the core).
static func feather_kind(cfg: CityConfig) -> int:
	return profile_count(cfg) + 3


## The district seeds of city `city_seed`: {"pos": Vector2 (lots), "kind": int}, one per cell of a jittered grid over `cfg.city_rect`; a seed never takes a profile of an already assigned neighbour cell (8-neighbourhood).
static func seeds(cfg: CityConfig, city_seed: int) -> Array[Dictionary]:
	var ck := "%s|%d|%d|%s|%s|%s" % [cfg.resource_path, city_seed, cfg.art_district_cell_lots, str(cfg.city_rect), str(cfg.art_warm_anchor), str(cfg.art_warm_bonus_lots)]
	if _seeds_cache.has(ck):
		return _seeds_cache[ck]
	var out: Array[Dictionary] = []
	var cell := maxf(cfg.art_district_cell_lots, 4.0)
	var r := Rect2(cfg.city_rect)
	var nx := int(ceil(r.size.x / cell))
	var ny := int(ceil(r.size.y / cell))
	var np := profile_count(cfg)
	var kinds := {}
	# The warm anchor: the cell holding `cfg.art_warm_anchor` is the warm profile (kind 2) and grows by `art_warm_bonus_lots`.
	var anchor_cell := Vector2i(-1, -1)
	if cfg.art_warm_bonus_lots > 0.0:
		var ac := (cfg.art_warm_anchor - r.position) / cell
		anchor_cell = Vector2i(clampi(floori(ac.x), 0, nx - 1), clampi(floori(ac.y), 0, ny - 1))
		kinds[anchor_cell] = 2
	for gy in ny:
		for gx in nx:
			var jx := CityMeshKit.hash01(gx, gy, 9101 + city_seed) - 0.5
			var jy := CityMeshKit.hash01(gx, gy, 9102 + city_seed) - 0.5
			var pos := r.position + Vector2((float(gx) + 0.5 + jx * cfg.art_district_jitter * 2.0) * cell, (float(gy) + 0.5 + jy * cfg.art_district_jitter * 2.0) * cell)
			var taken := {}
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if (dx != 0 or dy != 0) and kinds.has(Vector2i(gx + dx, gy + dy)):
						taken[int(kinds[Vector2i(gx + dx, gy + dy)])] = true
			var start := int(CityMeshKit.hash01(gx, gy, 9103 + city_seed) * float(np))
			var pick := 1 + start % np
			for t in np:
				var cand := 1 + (start + t) % np
				if not taken.has(cand):
					pick = cand
					break
			if Vector2i(gx, gy) == anchor_cell:
				pick = 2
				pos = cfg.art_warm_anchor
			kinds[Vector2i(gx, gy)] = pick
			out.append({"pos": pos, "kind": pick, "bonus": cfg.art_warm_bonus_lots if Vector2i(gx, gy) == anchor_cell else 0.0})
	_seeds_cache[ck] = out
	return out


## The art district of lot position `lot` (x, z in lots): {"kind": profile id, "edge": lots to the nearest district border}. Ties go to the lower seed index.
static func classify(cfg: CityConfig, sd: Array[Dictionary], lot: Vector2) -> Dictionary:
	var d1 := INF
	var d2 := INF
	var k1 := 0
	for s: Dictionary in sd:
		var d := lot.distance_to(s["pos"]) - float(s.get("bonus", 0.0))
		if d < d1:
			d2 = d1
			d1 = d
			k1 = int(s["kind"])
		elif d < d2:
			d2 = d
	return {"kind": k1, "edge": (d2 - d1) * 0.5}


## The kind of a building whose footprint cell centre is `lot`: its district, or the gap kind inside `cfg.art_gap_half_lots` of a border.
static func kind_of(cfg: CityConfig, city_seed: int, lot: Vector2) -> int:
	if not cfg.art_district_on:
		return 0
	var c := classify(cfg, seeds(cfg, city_seed), lot)
	if float(c["edge"]) < cfg.art_gap_half_lots:
		return gap_kind(cfg)
	if int(c["kind"]) == 2 and float(c["edge"]) < cfg.art_feather_lots:
		return feather_kind(cfg)
	return int(c["kind"])


## Picks the white-hot towers of `prisms` into `towers`: buildings with no territory, at least `cfg.art_tower_min_h` BU high. The candidates are binned into blocks of `cfg.art_tower_spacing_lots` lots (the tallest of each block, ties by a hash
## of the key), and the `cfg.art_tower_count` blocks nearest the centre of the tall buildings win, so the towers are spread over the core instead of piling up in its tallest cluster. Returns the picked prism keys in pick order.
static func prepare(cfg: CityConfig, prisms: Array[Dictionary]) -> PackedInt32Array:
	towers.clear()
	var order := PackedInt32Array()
	if not cfg.art_district_on or cfg.art_tower_count <= 0:
		return order
	var blocks := {}
	var centre := Vector2.ZERO
	var n := 0
	var bs := maxf(cfg.art_tower_spacing_lots, 2.0)
	for pr: Dictionary in prisms:
		if String(pr.get("terr", &"")) != "" or float(pr["h"]) < cfg.art_tower_min_h:
			continue
		var cell: Rect2i = pr["cell"]
		var lot := Vector2(cell.position) + Vector2(cell.size) * 0.5
		n += 1
		var bk := Vector2i(floori(lot.x / bs), floori(lot.y / bs))
		var score := float(pr["h"]) + CityMeshKit.hash01(int(pr["key"]), 9111, 0) * 0.5
		if not blocks.has(bk) or score > float(blocks[bk]["score"]):
			blocks[bk] = {"key": int(pr["key"]), "score": score, "lot": lot}
	if n == 0:
		return order
	centre = _density_peak(prisms, cfg.art_tower_min_h, 6.0, 3)
	var list: Array[Dictionary] = []
	for bk: Vector2i in blocks:
		var b: Dictionary = blocks[bk]
		b["d"] = (b["lot"] as Vector2).distance_to(centre)
		list.append(b)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(float(a["d"]), float(b["d"])):
			return float(a["d"]) < float(b["d"])
		return int(a["key"]) < int(b["key"]))
	for b: Dictionary in list.slice(0, cfg.art_tower_count):
		towers[int(b["key"])] = true
		order.append(int(b["key"]))
	return order


## The lot position of the densest cluster of buildings at least `min_h` BU high with no territory: counts in bins of `bin` lots, summed over a (2 `reach` + 1)^2 window, the window with the most wins (ties: lowest bin).
static func _density_peak(prisms: Array[Dictionary], min_h: float, bin: float, reach: int) -> Vector2:
	var counts := {}
	for pr: Dictionary in prisms:
		if String(pr.get("terr", &"")) != "" or float(pr["h"]) < min_h:
			continue
		var cell: Rect2i = pr["cell"]
		var lot := Vector2(cell.position) + Vector2(cell.size) * 0.5
		var bk := Vector2i(floori(lot.x / bin), floori(lot.y / bin))
		counts[bk] = int(counts.get(bk, 0)) + 1
	var best := -1
	var best_bin := Vector2i.ZERO
	var keys: Array = counts.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for bk: Vector2i in keys:
		var sum := 0
		for dy in range(-reach, reach + 1):
			for dx in range(-reach, reach + 1):
				sum += int(counts.get(bk + Vector2i(dx, dy), 0))
		if sum > best:
			best = sum
			best_bin = bk
	return (Vector2(best_bin) + Vector2(0.5, 0.5)) * bin


## The instance COLOR.a of a building with territory index `terr_idx` (0 none, 1 .. 4) and art kind `kind`: 1 - (terr_idx + 8 * kind) / 128. The building shader decodes it the same way.
static func pack(terr_idx: int, kind: int) -> float:
	return 1.0 - float(terr_idx + 8 * kind) / 128.0
