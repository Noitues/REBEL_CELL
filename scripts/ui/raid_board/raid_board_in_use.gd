class_name RaidBoardInUse
extends RefCounted
## Which streets of a raid somebody can use as things stand: their ways to the site and the turnings off them, the streets our pieces lie in, and the last
## one before the site. From that the blueprint has its light, and how near each of them is. It counts streets as they walk them and foretells nothing:
## what a trap will do to them is not in it.

## The turn's length and what rubble costs are the rules'.
const RULES: RaidBData = preload("res://content/config/raid_b.tres")
## Kinds of street nobody walks.
const CLOSED: Array[String] = ["works", "dead"]

var model: RaidBoardModel
## Per street of the raid: how much light it has. 0: none of ours or theirs uses it, 1: somebody walks it in the next step.
var light := PackedFloat32Array()
## Unit id -> streets to the site it goes for (INF: it has no way).
var far: Dictionary[int, float] = {}
var _next: Array[Array] = []  # corner -> [[street, the corner it leads to], ...]
var _back: Array[Array] = []  # corner -> [[street, the corner it comes from], ...]
var _cost := PackedFloat32Array()
var _fields: Dictionary = {}  # target and what is shut -> streets from every corner


func _init(p_model: RaidBoardModel) -> void:
	model = p_model
	var streets: Array = model.data["streets"]
	light.resize(streets.size())
	_cost.resize(streets.size())
	_cost.fill(1.0)
	_next.resize(model.corners.size())
	_back.resize(model.corners.size())
	for n in _next.size():
		_next[n] = []
		_back[n] = []
	var works: Dictionary = model.data.get("works", {})
	for e: float in works.get("rubble", []):
		_cost[int(e)] += RULES.rubble
	var never := {}  # street -> the corner nobody walks to by it
	for q: Array in works.get("oneway", []):
		never[int(q[0])] = int(q[1])
	for i in streets.size():
		var s: Dictionary = streets[i]
		if CLOSED.has(String(s["kind"])):
			continue
		for way: Array in [[int(s["a"]), int(s["b"])], [int(s["b"]), int(s["a"])]]:
			if never.get(i, -1) != way[1]:
				_next[way[0]].append([i, way[1]])
				_back[way[1]].append([i, way[0]])


## Works out `light` and `far` for frame `f`. `way`, `turning`, `ours`: the light of a street on their way, of one off it, of one with a piece
## of ours. The street from each of them to its next stop has all of it, but one under the red line (`red`) no more than that.
func see(f: Dictionary, way: float, turning: float, ours: float, red: float = 1.0) -> void:
	light.fill(0.0)
	far.clear()
	if f.is_empty():
		return
	var ends := _goals(f)
	var starts: Array[int] = []
	for u: Dictionary in f["units"]:
		if u["out"] or int(u["corner"]) < 0:
			continue
		var least := INF
		for goal in ends:
			least = minf(least, _field(goal, f)[int(u["corner"])])
		far[int(u["id"])] = least
		if int(u["back"]) <= 0 and not starts.has(int(u["corner"])):
			starts.append(int(u["corner"]))
	for g: float in f.get("groups_known", []):  # and those that are still to come, where they come in
		if int(g) > int(f["round"]) and int(g) <= (model.data["joins"] as Array).size():
			var n := int(model.data["joins"][int(g) - 1])
			if not starts.has(n):
				starts.append(n)
	for q: Array in f["routes"]:  # the way of the first one is the rules' own word
		_walk(q, way, turning)
	IdSort.sort_ids(starts)
	for n in starts:
		_walk(_way(n, ends, f), way, turning)
	for t: Dictionary in f["traps"]:
		_round(int(t["corner"]), ours)
	for key: String in ["roadblocks", "containers"]:
		for e: float in f[key]:
			_shine(int(e), ours)
	for u: Dictionary in f["units"]:
		if not u["out"] and int(u["corner"]) >= 0 and int(u["hold"]) <= 0:
			_shine(_next_street(u, ends, f), 1.0)
	for q: Array in f["routes"]:
		for i in range(1, q.size()):
			var e := model.street_between(int(q[i - 1]), int(q[i]))
			if e >= 0:
				light[e] = minf(light[e], red)


## The street unit `u` takes next; -1: none. While we plan nobody has said it yet: then the first one of its way.
func _next_street(u: Dictionary, ends: Array[int], f: Dictionary) -> int:
	if int(u["next"]) >= 0:
		return model.street_between(int(u["corner"]), int(u["next"]))
	var way := _way(int(u["corner"]), ends, f) if f["phase"] == "plan" else []
	return model.street_between(int(way[0]), int(way[1])) if way.size() > 1 else -1


## So many steps the street from corner `a` to corner `b` takes them.
func cost(a: int, b: int) -> float:
	var e := model.street_between(a, b)
	return _cost[e] if e >= 0 else 1.0


## How far (0 to 1) unit `id` hangs behind the first of them: 1 is a whole turn's walk or more.
func lag(id: int, first: int) -> float:
	var own: float = far.get(id, INF)
	var least: float = far.get(first, INF)
	if own == INF or least == INF:
		return 0.0 if own == least else 1.0
	return clampf((own - least) / turn_long(0), 0.0, 1.0)


## So many streets they walk in turn `n` before the next one begins, if nothing else begins it.
func turn_long(n: int) -> float:
	var clock := RULES.last_clock if model.data.get("last", false) else RULES.clock
	return clock[mini(n, clock.size() - 1)]


func _goals(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var gone := model.lost(f)
	for i in (model.data["targets"] as Array).size():
		if not gone.has(i):
			out.append(int(model.data["targets"][i]["corner"]))
	return out


## Streets to corner `goal` from every corner, by those that are open in frame `f`.
func _field(goal: int, f: Dictionary) -> PackedFloat32Array:
	var shut := RaidBoardShutWays.of(f)
	var key := "%d %s" % [goal, shut]
	if _fields.has(key):
		return _fields[key]
	var out := PackedFloat32Array()
	out.resize(_next.size())
	out.fill(INF)
	out[goal] = 0.0
	var open: Array[int] = [goal]
	while not open.is_empty():
		var n: int = open.pop_front()
		for q: Array in _back[n]:
			var m: int = q[1]
			if not shut.has(q[0]) and out[n] + _cost[q[0]] < out[m]:
				out[m] = out[n] + _cost[q[0]]
				if not open.has(m):
					open.append(m)
	_fields[key] = out
	return out


## The way from corner `n` to the nearest of `ends`. Of two as short the one that somebody else walks already, then the lower corner.
func _way(n: int, ends: Array[int], f: Dictionary) -> Array:
	var goal := -1
	for e in ends:
		if goal < 0 or _field(e, f)[n] < _field(goal, f)[n]:
			goal = e
	if goal < 0 or _field(goal, f)[n] == INF:
		return []
	var to := _field(goal, f)
	var shut := RaidBoardShutWays.of(f)
	var out := [n]
	while n != goal:
		var best: Array = []
		for q: Array in _next[n]:
			if shut.has(q[0]) or not is_equal_approx(to[q[1]] + _cost[q[0]], to[n]):
				continue
			if best.is_empty() or light[q[0]] > light[best[0]] or (light[q[0]] == light[best[0]] and q[1] < best[1]):
				best = q
		n = best[1]
		out.append(n)
	return out


func _walk(way: Array, much: float, turning: float) -> void:
	for k in range(1, way.size()):
		_shine(model.street_between(int(way[k - 1]), int(way[k])), much)
		_round(int(way[k - 1]), turning)


func _round(n: int, much: float) -> void:
	for q: Array in _next[n]:
		_shine(q[0], much)


func _shine(e: int, much: float) -> void:
	if e >= 0:
		light[e] = maxf(light[e], much)
