class_name CityMotionSite
extends RefCounted
## ART-5 5c: the one seam between the city's motion layers and the city model they sit on.
## Everything the layers need from the city, as plain world-space data: the lot frame
## (world = (lot - origin_lot) * lot_bu on X / Z, height on Y), the avenues busiest first,
## the roofs (for billboards, aviation lights, searchlights, alarms), the street lots (for
## police strobes and street traffic), the Cell's home point and the bounds. Built from
## 5a's whole-city CityModel (`from_model`, the game's city) or 1D's spike district
## (`from_district`); the lab and the tests build a small grid (`grid`). Pure data.

## World units per lot and the lot at the world origin.
var lot_bu: float = 6.0
var origin_lot: Vector2 = Vector2.ZERO
## Avenues busiest first (CityTraffic.avenue_lines' shape): {"axis": 0 (runs along lot y
## at x = line) / 1 (along lot x at y = line), "line": int, "a": Vector2, "b": Vector2
## (lot points on its centre line), "traffic": float, "n": int}.
var avenues: Array[Dictionary] = []
## Roofs by building key: {"pos": Vector3 (world, roof centre), "h": float, "key": int}.
var roofs: Array[Dictionary] = []
## Street lots: {"lot": Vector2i, "traffic": float, "corner": bool}.
var streets: Array[Dictionary] = []
## The Cell's home (world, street level) and the city's bounds.
var home: Vector3 = Vector3.ZERO
var bounds: AABB = AABB()
## G1 round 9: the street cars ride the road. `ground_at(lot point) -> float` is the terrain height (BU) under a lot point (invalid = flat 0), `street_lots` the street lots
## (Vector2i -> true), `bridge_lots` the street lots over river water (Vector2i -> true) and `deck_h` the height (BU) of a bridge deck over the water.
var ground_at: Callable = Callable()
var street_lots: Dictionary = {}
var bridge_lots: Dictionary = {}
var deck_h: float = 0.0
## COV2 (river bed): the bridge deck rides `deck_h` over the ground (the river lies in a bed under its level banks), not over sea level.
var deck_on_ground: bool = false
## The A2 road classes that run on elevated decks.
const HIGHWAY_CLASSES: Array[StringName] = [&"ring", &"motorway", &"truck"]


## World position of lot point `lot` at height `h`.
func lot_to_world(lot: Vector2, h: float = 0.0) -> Vector3:
	return Vector3((lot.x - origin_lot.x) * lot_bu, h, (lot.y - origin_lot.y) * lot_bu)


## Lot point under world position `w`.
func world_to_lot(w: Vector3) -> Vector2:
	return Vector2(w.x / lot_bu + origin_lot.x, w.z / lot_bu + origin_lot.y)


## The site of 5a's city model `m` (CityModel: the whole city; `cfg` gives the lot frame);
## `home_lot` is the Cell's district centre in lots (the config's centre when omitted).
static func from_model(m: CityModel, cfg: CityConfig, home_lot: Vector2 = Vector2.INF) -> CityMotionSite:
	var s := _from(m.prisms, m.streets, cfg, home_lot)
	s.ground_at = m.ground_at
	s.deck_h = cfg.river_wall_h + cfg.river_deck_h
	if m.terrain != null and m.terrain.river_bed:
		s.deck_h = cfg.river_deck_h
		s.deck_on_ground = true
	for st: Dictionary in m.streets:
		var l: Vector2i = st["lot"]
		# The elevated highways (ring, motorway, truck road) carry no street cars at ground level.
		if m.terrain != null and m.terrain.road_class(l.x, l.y) in HIGHWAY_CLASSES:
			continue
		s.street_lots[l] = true
		if m.terrain != null and m.terrain.is_river_lot(l.x, l.y):
			s.bridge_lots[l] = true
	var r := cfg.city_rect
	var lo := s.lot_to_world(Vector2(r.position))
	var hi := s.lot_to_world(Vector2(r.end))
	var top := 0.0
	for rf in s.roofs:
		top = maxf(top, float(rf["h"]))
	s.bounds = AABB(lo, Vector3(hi.x - lo.x, top, hi.z - lo.z))
	return s


## The height (BU) of the road at lot point `lot` for a car riding `lift` BU over it: the terrain (a bridge: its deck) under it, flat 0 when the site has no ground.
func road_height(lot: Vector2, lift: float) -> float:
	if not ground_at.is_valid():
		return lift
	var l := Vector2i(floori(lot.x), floori(lot.y))
	if bridge_lots.has(l):
		return deck_h + lift + (float(ground_at.call(lot)) if deck_on_ground else 0.0)
	return float(ground_at.call(lot)) + lift


## The contiguous runs of street lots along avenue `av` (the avenue_lines shape): [{"a": Vector2, "b": Vector2}] in lot points, only runs of at least `min_lots` lots. A site
## without street_lots gives the whole avenue.
func avenue_runs(av: Dictionary, min_lots: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if street_lots.is_empty():
		out.append({"a": av["a"], "b": av["b"]})
		return out
	var axis := int(av["axis"])
	var line := int(av["line"])
	var lo := int((av["a"] as Vector2).y if axis == 0 else (av["a"] as Vector2).x)
	var hi := int((av["b"] as Vector2).y if axis == 0 else (av["b"] as Vector2).x)
	var start := -1
	for k in range(lo, hi + 1):
		var l := Vector2i(line, k) if axis == 0 else Vector2i(k, line)
		var on := k < hi and street_lots.has(l)
		if on and start < 0:
			start = k
		elif not on and start >= 0:
			if k - start >= min_lots:
				var c := float(line) + 0.5
				out.append({"a": Vector2(c, start) if axis == 0 else Vector2(start, c), "b": Vector2(c, k) if axis == 0 else Vector2(k, c)})
			start = -1
	return out


## The site of 1D's spike district `d` (its config gives the lot frame).
static func from_district(d: CityDistrict, cfg: CityConfig, home_lot: Vector2 = Vector2.INF) -> CityMotionSite:
	var s := _from(d.prisms, d.streets, cfg, home_lot)
	s.bounds = d.bounds()
	return s


static func _from(prisms: Array[Dictionary], streets_: Array[Dictionary], cfg: CityConfig, home_lot: Vector2) -> CityMotionSite:
	var s := CityMotionSite.new()
	s.lot_bu = cfg.lot_bu
	s.origin_lot = cfg.district_centre
	# Round 39 (rule 19): the sky lanes and street rows follow only street lots that have at least two street neighbours and at least one building round them (no bare lots, no dead stubs into the bay).
	var built := {}
	for pr0 in prisms:
		var bc: Rect2i = pr0["cell"]
		for yy in range(bc.position.y, bc.end.y):
			for xx in range(bc.position.x, bc.end.x):
				built[Vector2i(xx, yy)] = true
	var valid := CityTraffic.valid_street_lots(streets_)
	var lane_streets: Array[Dictionary] = []
	for st0 in streets_:
		var l0: Vector2i = st0["lot"]
		var nb := 0
		for dj in range(-1, 2):
			for di in range(-1, 2):
				if (di != 0 or dj != 0) and built.has(l0 + Vector2i(di, dj)):
					nb += 1
		if nb >= 1 or (bool(st0["along_i"]) and bool(st0["along_j"])):
			lane_streets.append(st0)
	s.avenues = avenue_lines(lane_streets)
	var tops := {}
	for pr in prisms:
		var b := int(pr["building"])
		var top := float(pr["y0"]) + float(pr["h"])
		if not tops.has(b) or top > float(tops[b]["h"]):
			var c: Vector2 = pr["centre"]
			tops[b] = {"pos": Vector3(c.x, top, c.y), "h": top, "key": b}
	var keys: Array = tops.keys()
	keys.sort()
	for k: int in keys:
		s.roofs.append(tops[k])
	for st in streets_:
		s.streets.append({"lot": st["lot"], "traffic": float(st["traffic"]), "corner": bool(st["along_i"]) and bool(st["along_j"])})
	s.home = s.lot_to_world(cfg.district_centre if home_lot == Vector2.INF else home_lot)
	return s


## The avenue lines of street lots `streets_` ({"lot", "along_i", "along_j", "traffic"}),
## busiest first (mean traffic x lots; ties by axis, then line): the lot runs along one axis
## grouped by their line, each from its first to its last lot (1D's CityTraffic rule).
static func avenue_lines(streets_: Array[Dictionary]) -> Array[Dictionary]:
	var acc := {}
	var crossings := {}
	for stx in streets_:
		if stx["along_i"] and stx["along_j"]:
			crossings[stx["lot"]] = true
	for st in streets_:
		if st["along_i"] == st["along_j"]:
			continue
		var l: Vector2i = st["lot"]
		var axis := 0 if st["along_i"] else 1
		var line := l.x if axis == 0 else l.y
		var along := l.y if axis == 0 else l.x
		var key := Vector2i(axis, line)
		if not acc.has(key):
			acc[key] = {}
		(acc[key] as Dictionary)[along] = float(st["traffic"])
	var out: Array[Dictionary] = []
	for key: Vector2i in acc:
		var dd: Dictionary = acc[key]
		var al: Array = dd.keys()
		al.sort_custom(func(a: int, b: int) -> bool: return a < b)  # lot coordinates (not ids)
		# Round 39: a line is split wherever its street lots are not consecutive (a line never bridges a bare stretch, a park or the bay).
		var i := 0
		while i < al.size():
			var j := i
			while j + 1 < al.size() and (int(al[j + 1]) == int(al[j]) + 1 or (int(al[j + 1]) == int(al[j]) + 2 and crossings.has(Vector2i(key.y, int(al[j]) + 1) if key.x == 0 else Vector2i(int(al[j]) + 1, key.y)))):
				j += 1
			var sum := 0.0
			for q in range(i, j + 1):
				sum += float(dd[al[q]])
			var c := float(key.y) + 0.5
			var lo: int = al[i]
			var hi: int = al[j]
			var a := Vector2(c, lo) if key.x == 0 else Vector2(lo, c)
			var b := Vector2(c, hi + 1) if key.x == 0 else Vector2(hi + 1, c)
			out.append({"axis": key.x, "line": key.y, "a": a, "b": b, "traffic": sum / float(j - i + 1), "n": hi - lo + 1})
			i = j + 1
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var tx: float = float(x["traffic"]) * int(x["n"])
		var ty: float = float(y["traffic"]) * int(y["n"])
		if tx != ty:
			return tx > ty
		if x["axis"] != y["axis"]:
			return x["axis"] < y["axis"]
		if x["line"] != y["line"]:
			return x["line"] < y["line"]
		return (x["a"] as Vector2).x + (x["a"] as Vector2).y < (y["a"] as Vector2).x + (y["a"] as Vector2).y)
	return out


## A small regular city for the lab and the tests: `size` lots square with an avenue every
## `every` lots both ways (traffic falling off from the centre lines), a building in every
## other lot with a height from the lot's hash.
static func grid(size: int = 60, every: int = 6, lot_bu_: float = 6.0) -> CityMotionSite:
	var s := CityMotionSite.new()
	s.lot_bu = lot_bu_
	s.origin_lot = Vector2(size, size) * 0.5
	var mid := size / 2
	var lines: Array[Dictionary] = []
	for axis in 2:
		for line in range(every / 2, size, every):
			var c := float(line) + 0.5
			var a := Vector2(c, 0.0) if axis == 0 else Vector2(0.0, c)
			var b := Vector2(c, float(size)) if axis == 0 else Vector2(float(size), c)
			var t := 1.0 - absf(float(line - mid)) / float(size)
			lines.append({"axis": axis, "line": line, "a": a, "b": b, "traffic": t, "n": size})
	lines.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if x["traffic"] != y["traffic"]:
			return x["traffic"] > y["traffic"]
		if x["axis"] != y["axis"]:
			return x["axis"] < y["axis"]
		return x["line"] < y["line"])
	s.avenues = lines
	var key := 0
	for i in size:
		for j in size:
			var on_x := (i - every / 2) % every == 0
			var on_y := (j - every / 2) % every == 0
			if on_x or on_y:
				s.streets.append({"lot": Vector2i(i, j), "traffic": 0.6, "corner": on_x and on_y})
			elif (i + j) % 2 == 0:
				var h := 6.0 + 50.0 * fposmod(sin(float(i * 127 + j * 311)) * 43758.5453, 1.0)
				s.roofs.append({"pos": s.lot_to_world(Vector2(i + 0.5, j + 0.5), h), "h": h, "key": key})
				key += 1
	s.home = s.lot_to_world(Vector2(mid, mid))
	var lo := s.lot_to_world(Vector2.ZERO)
	s.bounds = AABB(lo, Vector3(size * lot_bu_, 60.0, size * lot_bu_))
	return s
