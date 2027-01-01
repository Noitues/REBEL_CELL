class_name WorldStreetPlan
extends RefCounted
## the real street of the browser city a run would take place in, unrolled into a straight one for the street rules, and how every
## house's front goes back to its true place. Pure: the same city, street and place give the same plan.
## Straight frame: `u` metres along the street, `v` metres from its middle, positive on the far side (the row that is looked at); `u` runs to the right.

## Metres of city that one unit of the street rules (BU) is: a floor of the rules is then a floor of the raid's houses (11 m).
const BU := 5.8
## How far a house may stand from the middle of the street to be its front row, and how far the rows behind are read.
const ROW := 34.0
## How far a skin stands out of the house's own wall, and how much longer than the wall it is on each side (metres).
const SKIN := 1.8
## A step of the run needs so much of a front (metres).
const STEP_WIDE := 15.0
const STEP_HIGH := 24.0
const OVER := 0.6
const START := -0.12

## The middle of the street where `u` is 0 (metres), its direction and the direction of the far side.
var at := Vector2.ZERO
var along := Vector2.RIGHT
var far := Vector2.UP
## Where the site stands along the street, and the stretch of the run.
var site_u := 0.0
var from_u := 0.0
var to_u := 0.0
## The far row, left to right: {i (house of the city), uid, u, v, wide, deep, high, place (Transform3D: straight frame in BU to the world)}.
var row: Array[Dictionary] = []
var near_row: Array[Dictionary] = []
## The run's columns: {uid, lanes}.
var columns: Array[Dictionary] = []


## The street `street` of `city` past `site` (metres), `long` metres of it for the run.
## `other`: the row on the site's own side of the street is not the one looked at. `start`: where the run begins, in its lengths past the site.
static func of(city: RaidBoardCity, street: int, site: Vector2, long: float, metre: float, other := false, start := START) -> WorldStreetPlan:
	var out := WorldStreetPlan.new()
	var line := city.courses[street]
	out.along = (line[line.size() - 1] - line[0]).normalized()
	out.at = Geometry2D.get_closest_point_to_segment_uncapped(site, line[0], line[line.size() - 1])
	out.far = Vector2(out.along.y, -out.along.x)
	if (out.far.dot(site - out.at) < 0.0) != other:  # the site is on the side that is looked at
		out.along = -out.along
		out.far = -out.far
	for i in city.footprints.size():
		var foot := city.footprints[i]
		if foot.size() != 4 or absf((foot[0] - out.at).dot(out.along)) > long * 1.5 or absf((foot[0] - out.at).dot(out.far)) > 140.0:
			continue
		var h := out._house(city, i, metre)
		if not h.is_empty():
			(out.row if h["side"] > 0 else out.near_row).append(h)
	var by_u := func(a: Dictionary, b: Dictionary) -> bool: return a["u"] < b["u"] if a["u"] != b["u"] else a["i"] < b["i"]
	out.row = out.row.filter(func(h: Dictionary) -> bool: return not _hidden(h, out.row))
	out.row.sort_custom(by_u)
	out.near_row.sort_custom(by_u)
	out.from_u = long * start
	out.to_u = long * (start + 1.0)
	return out


## Whether another house of `list` stands before most of `h`.
static func _hidden(h: Dictionary, list: Array[Dictionary]) -> bool:
	for o in list:
		if float(o["v"]) < float(h["v"]) - 5.0:
			var both := minf(float(h["u"]) + float(h["wide"]) * 0.5, float(o["u"]) + float(o["wide"]) * 0.5) - maxf(float(h["u"]) - float(h["wide"]) * 0.5, float(o["u"]) - float(o["wide"]) * 0.5)
			if both > float(h["wide"]) * 0.35:
				return true
	return false


## House `i` as the street sees it (empty when it is not in a front row).
func _house(city: RaidBoardCity, i: int, metre: float) -> Dictionary:
	var foot := city.footprints[i]
	var mid := (foot[0] + foot[1] + foot[2] + foot[3]) * 0.25
	var side := 1.0 if (mid - at).dot(far) > 0.0 else -1.0
	var best := -1
	var most := 0.75  # a wall that looks elsewhere is no front
	for k in 4:
		var d := (foot[(k + 1) % 4] - foot[k])
		var n := d.orthogonal().normalized()
		if n.dot(mid - foot[k]) > 0.0:
			n = -n
		if -n.dot(far) * side > most:
			most = -n.dot(far) * side
			best = k
	if best < 0:
		return {}
	var a := foot[best]
	var b := foot[(best + 1) % 4]
	if (b - a).dot(along) < 0.0:
		var t := a
		a = b
		b = t
	var c := (a + b) * 0.5
	var v := (c - at).dot(far)
	if absf(v) > ROW or a.distance_to(b) < 9.0:
		return {}
	var u := (c - at).dot(along)
	var e := (b - a).normalized()
	var s := BU * metre
	var basis := Basis(Vector3(e.x, 0, e.y) * s, Vector3(0, s, 0), Vector3(-e.y, 0, e.x) * s)
	var origin := Vector3(c.x, 0, c.y) * metre - basis * Vector3(u / BU, 0, -v / BU)
	return {"i": i, "uid": "h%05d" % i, "side": side, "u": u, "v": v, "wide": a.distance_to(b), "deep": absf((mid - c).dot(far)) * 2.0, "high": city.heights[i],
		"place": Transform3D(basis, origin)}


## What `StreetR2Rules.plan_pass` reads of one house: its skin's box in BU.
static func record(h: Dictionary) -> Dictionary:
	var half := (float(h["wide"]) * 0.5 + OVER) / BU
	var u := float(h["u"]) / BU
	var side := float(h["side"])
	var face := (float(h["v"]) - side * SKIN) / BU
	var back := face + side * (float(h["deep"]) + SKIN) / BU
	var y0 := minf(face, back)
	var y1 := maxf(face, back)
	var top := (float(h["high"]) + 1.5) / BU
	return {"key": h["i"], "uid": h["uid"], "q": [[u - half, y0], [u + half, y0], [u + half, y1], [u - half, y1]], "x0": u - half, "x1": u + half, "y0": y0, "y1": y1,
		"z0": 0.0, "h": top, "ts": 1.0, "top": top, "parts": [h["i"]], "parts_uid": [h["uid"]]}


## The places for a step of the run, left to right: one in a house, more side by side in a wide one: {house, u (its middle), wide}.
func places() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h in row:
		if float(h["wide"]) < STEP_WIDE or float(h["high"]) < STEP_HIGH:
			continue
		var n := int(float(h["wide"]) / STEP_WIDE)
		for k in n:
			var u := float(h["u"]) + float(h["wide"]) * ((k + 0.5) / n - 0.5)
			if u >= from_u and u <= to_u:
				out.append({"house": h, "u": u, "wide": float(h["wide"]) / n})
	return out


## The rooms above each other a house can hold, its shop left out.
static func holds(h: Dictionary, floor_bu: float) -> int:
	return maxi(1, int(float(record(h)["h"]) / floor_bu) - 1)


## Chooses the columns of the run, left to right and as even as the houses allow, and returns the rooms for the rules. `need`: how many rooms above each
## other every step must have (`needs`); empty = `steps` columns of one to three rooms, by what a house holds.
func rooms(steps: int, floor_bu: float, inset: float, need := PackedInt32Array()) -> Dictionary:
	var can := places()
	var out := {}
	columns.clear()
	var count := mini(steps if need.is_empty() else need.size(), can.size())
	var picked := _pick(can, need, floor_bu) if need.size() == count and count > 0 else PackedInt32Array()
	for k in count:
		var at_place := can[picked[k] if not picked.is_empty() else roundi(float(k) * (can.size() - 1) / maxf(1.0, count - 1.0))]
		var h: Dictionary = at_place["house"]
		var r := record(h)
		var lanes := mini(holds(h, floor_bu), 3 if need.is_empty() else maxi(3, need[k]))
		columns.append({"uid": h["uid"], "lanes": lanes, "u": at_place["u"]})
		var wide := minf(float(at_place["wide"]) / BU - 2.0 * inset, floor_bu * 1.7)
		var mid := float(at_place["u"]) / BU
		for lane in lanes:
			var z0 := (1.0 + lane) * floor_bu + inset * 0.6
			var z1 := (2.0 + lane) * floor_bu - inset * 0.6
			var y := float(r["y0"])
			out["r%d_%d" % [k, lane]] = {"front": [[mid - wide * 0.5, y, z0], [mid + wide * 0.5, y, z0], [mid + wide * 0.5, y, z1], [mid - wide * 0.5, y, z1]],
				"bld_uid": h["uid"], "floor": 1 + lane, "span": 1, "column": k}
	return out


## What `kinds` (room id -> what stands in it) asks of every step: one more than its highest lane.
static func needs(kinds: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	for id: String in kinds:
		var step := id.trim_prefix("r").get_slice("_", 0).to_int()
		while out.size() <= step:
			out.append(1)
		out[step] = maxi(out[step], id.get_slice("_", 1).to_int() + 1)
	return out


## One place of `can` for every step, left to right, each high enough for its rooms, with the least distance from an even spread; empty when the street
## has no such row of houses.
static func _pick(can: Array[Dictionary], need: PackedInt32Array, floor_bu: float) -> PackedInt32Array:
	var first := float(can[0]["u"])
	var gap := (float(can[can.size() - 1]["u"]) - first) / maxf(1.0, need.size() - 1.0)
	var cost: Array[PackedFloat32Array] = []
	var from: Array[PackedInt32Array] = []
	for k in need.size():
		var c := PackedFloat32Array()
		var f := PackedInt32Array()
		var best := 0.0 if k == 0 else INF  # the cheapest way to have the steps before this one left of place i
		var best_i := -1
		for i in can.size():
			if k > 0 and i > 0 and cost[k - 1][i - 1] < best:
				best = cost[k - 1][i - 1]
				best_i = i - 1
			var off := (float(can[i]["u"]) - first - gap * k) / maxf(gap, 1.0)
			c.append(best + off * off if holds(can[i]["house"], floor_bu) >= need[k] else INF)
			f.append(best_i)
		cost.append(c)
		from.append(f)
	var last := -1
	for i in can.size():
		if cost[-1][i] < INF and (last < 0 or cost[-1][i] < cost[-1][last]):
			last = i
	if last < 0:
		return PackedInt32Array()
	var out := PackedInt32Array()
	out.resize(need.size())
	for k in range(need.size() - 1, -1, -1):
		out[k] = last
		last = from[k][last]
	return out


## The house of the row that room `id` ("r<step>_<lane>") is in; empty when there is none.
func house_of(id: String) -> Dictionary:
	var k := id.trim_prefix("r").get_slice("_", 0).to_int()
	if k < 0 or k >= columns.size():
		return {}
	for h in row:
		if h["uid"] == columns[k]["uid"]:
			return h
	return {}


## The place of `u`, `v` (metres) in the city (metres).
func point(u: float, v: float) -> Vector2:
	return at + along * u + far * v


## How far from the middle of the street the nearest house of the run's front row has its own middle (metres), a little less.
func first_v() -> float:
	var out := ROW
	for h in row:
		if float(h["u"]) >= from_u and float(h["u"]) <= to_u:
			out = minf(out, float(h["v"]) + float(h["deep"]) * 0.5)
	return out - 1.0


## A number from 0 to 1 that is always the same for `i`, spread evenly over neighbours.
static func luck(i: int) -> float:
	return fposmod((i + 1) * 0.6180339887, 1.0)
