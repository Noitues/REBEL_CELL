class_name CityTraffic
extends RefCounted
## ART-1 1D: the unified city's traffic as data (bible §4.2 sky lanes v4, §6.1). Sky lanes
## run over the district's busiest avenues (the game's own street lines), one height per
## lane, both directions; cars are spaced `car_gap` apart, some gaps skipped, each car's
## lane colour from a seeded RngStreams stream. A car's position at time t is
## start + dir * fract(phase + t * speed) * length (the renderers move it in a shader; the
## tests read `position_at`).

const STREAM := &"city_traffic"

## Lanes: {"a": Vector3, "b": Vector3 (world, at height), "side": Vector3}.
var lanes: Array[Dictionary] = []
## Cars: {"lane": int, "dir": +1/-1, "phase": 0-1, "speed": loops per second along the
## lane, "length": BU, "color": Color}.
var cars: Array[Dictionary] = []


## Lanes and cars for district `d`, seeded by `seed`.
static func build(cfg: CityConfig, d: CityDistrict, seed: int) -> CityTraffic:
	var t := CityTraffic.new()
	var lines := avenue_lines(d)
	var rng := RngStreams.make_stream(seed, STREAM)
	for k in mini(cfg.sky_lane_heights.size(), lines.size()):
		var ln: Dictionary = lines[k]
		var hgt := cfg.sky_lane_heights[k]
		var a := CityIsoCamera.lot_to_world(cfg, ln["a"], hgt)
		var b := CityIsoCamera.lot_to_world(cfg, ln["b"], hgt)
		var dir := (b - a).normalized()
		t.lanes.append({"a": a, "b": b, "side": Vector3(-dir.z, 0, dir.x) * cfg.sky_lane_side})
		var length := a.distance_to(b)
		var n := int(length / cfg.car_gap)
		# Gaps per loop: a car travels car_speed_gaps gaps per car_loop_s.
		var speed := cfg.car_speed_gaps * cfg.car_gap / cfg.car_loop_s / maxf(1.0, length)
		for side in [-1, 1]:
			var off := rng.randf()
			for c in n:
				var skip := rng.randf() < cfg.car_skip
				var col := cfg.lane_colors[rng.randi_range(0, cfg.lane_colors.size() - 1)]
				var cl := rng.randf_range(cfg.car_length.x, cfg.car_length.y)
				if skip:
					continue
				t.cars.append({"lane": k, "dir": side, "phase": fposmod((off + c) / float(n), 1.0), "speed": speed,
					"length": cl, "color": col})
	return t


## The district's avenue lines, busiest first (ties by axis, then line): {"axis": 0/1,
## "line": int, "a": Vector2, "b": Vector2 (lot points along the line's centre),
## "traffic": mean traffic}.
static func avenue_lines(d: CityDistrict) -> Array[Dictionary]:
	var valid := valid_street_lots(d.streets)
	var lots := {}
	var crossings := {}
	for sx in d.streets:
		if sx["along_i"] and sx["along_j"]:
			crossings[sx["lot"]] = true
	for s in d.streets:
		if s["along_i"] == s["along_j"] or not valid.has(s["lot"]):
			continue
		var l: Vector2i = s["lot"]
		var axis := 0 if s["along_i"] else 1
		var key := Vector2i(axis, l.x if axis == 0 else l.y)
		if not lots.has(key):
			lots[key] = {}
		(lots[key] as Dictionary)[l.y if axis == 0 else l.x] = float(s["traffic"])
	var out: Array[Dictionary] = []
	for key: Vector2i in lots:
		var dd: Dictionary = lots[key]
		var al: Array = dd.keys()
		al.sort_custom(func(a: int, b: int) -> bool: return a < b)  # lot coordinates (not ids)
		# Round 37 (rule 19): a line is split wherever its street lots are not consecutive, and only street lots with at least 2 street neighbours carry cars.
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


## Round 37: the street lots (lot -> true) with at least `min_n` 4-neighbours that are street lots too: the lots ground cars may run on.
static func valid_street_lots(streets: Array, min_n: int = 2) -> Dictionary:
	var all := {}
	for s in streets:
		all[s["lot"]] = true
	var out := {}
	for l: Vector2i in all:
		var n := 0
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if all.has(l + dd):
				n += 1
		if n >= min_n:
			out[l] = true
	return out


## Traffic audit: the offenders among `lines` (avenue_lines records): a lot of the line that is not a valid street lot, or a line crossing `bad_lots` (lot -> true: the river, water, parks).
static func audit_lines(lines: Array[Dictionary], streets: Array, bad_lots: Dictionary = {}) -> Array[String]:
	var valid := valid_street_lots(streets)
	var bad: Array[String] = []
	for ln: Dictionary in lines:
		var a: Vector2 = ln["a"]
		var axis: int = ln["axis"]
		var n: int = ln["n"]
		for k in n:
			var l := Vector2i(int(ln["line"]), int(a.y) + k) if axis == 0 else Vector2i(int(a.x) + k, int(ln["line"]))
			if not valid.has(l):
				bad.append("traffic:not_street_lot")
			elif bad_lots.has(l):
				bad.append("traffic:bad_ground")
	return bad


## World position of car `c` at time `time` (s).
func position_at(c: int, time: float) -> Vector3:
	var car: Dictionary = cars[c]
	var ln: Dictionary = lanes[car["lane"]]
	var a: Vector3 = ln["a"]
	var b: Vector3 = ln["b"]
	var s := fposmod(float(car["phase"]) + time * float(car["speed"]), 1.0)
	if int(car["dir"]) < 0:
		s = 1.0 - s
	return a.lerp(b, s) + (ln["side"] as Vector3) * float(car["dir"])
