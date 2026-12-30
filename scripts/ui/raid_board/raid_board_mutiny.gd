class_name RaidBoardMutiny
extends RaidBoardPart
## Package 5 of the raid board, MUTINY: in our dark the commander points on, and those round it turn their backs on it, one after another, and
## run; it looks after them; last of all its own sign turns, and goes dim. When the camera leaves, everybody else turns too, from the star
## outwards. Its lists and times are in content/config/raid_shots/voice.tres. View only.

const WORD := "MUTINY"
const NEVER := 1.0e4

var _t := INF  # seconds since the order went out; INF: none is on
var _star := -1
var _points := INF  # seconds since it raised its leg
var _hears: Dictionary = {}  # unit id -> seconds after the order at which it turns; NEVER: once the camera leaves
var _near: Array[int] = []  # those round the star, the nearest first
var _rest_of: Array[int] = []  # the others, the nearest first
var _ahead: Dictionary = {}  # unit id -> the way (city) it was going


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_end()


func _end() -> void:
	_t = INF
	_points = INF
	_star = -1
	_hears.clear()
	_near.clear()
	_rest_of.clear()
	_ahead.clear()


## That combo of frame `now`, empty when it has none.
static func of(now: Dictionary) -> Dictionary:
	for c: Dictionary in now["combos"]:
		if c["word"] == WORD:
			return c
	return {}


func cue(q: Dictionary) -> void:
	if Settings.reduce_motion:
		return
	match q.get("what", ""):
		"POINT":
			for u: Dictionary in view.marks.frame()["units"]:
				if u["kind"] == "COMMANDER" and int(u["corner"]) == int(view.what().get("corner", -1)) and not u["out"]:
					_star = int(u["id"])
					_points = 0.0
		"WIDE":
			if _t < INF:
				_outwards(_n(&"WIDE_FIRST"))


## The rest of them turn, from the star outwards, the first in `wait` seconds.
func _outwards(wait: float) -> void:
	for i in _rest_of.size():
		_hears[_rest_of[i]] = _t + wait + i * _n(&"WIDE_APART")


## Until it turns it is one of them still.
func symbol(u: Dictionary) -> Dictionary:
	return {"waits": true} if _t < float(_hears.get(int(u["id"]), -1.0)) and _t < INF else {}


func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	var points := _points
	_end()
	var c := of(now)
	if jump or before.is_empty() or Settings.reduce_motion or c.is_empty():
		return
	var line: Array[int] = []
	var there := view.model.corners[int(c["corner"])]
	for q in RaidBoardHits.between(before, now):
		if q["kind"] == RaidBoardVoice.ORDERS:
			line = RaidBoardVoice.in_turn(view.model, now, int(c["corner"]), q["us"])
	for id in line:
		var u := RaidBoardRams.unit_of(now, id)
		var was := RaidBoardRams.unit_of(before, id)
		if int(was["next"]) >= 0 and int(was["next"]) != int(was["corner"]):
			_ahead[id] = (view.model.corners[int(was["next"])] - view.model.corners[int(was["corner"])]).normalized()
		if u["kind"] == "COMMANDER" and int(u["corner"]) == int(c["corner"]):
			_star = id
		elif view.at_event() and view.model.corners[int(u["corner"])].distance_to(there) <= _n(&"ROUND_STAR") and _near.size() < int(_n(&"ROUND_MOST")):
			_near.append(id)
		else:
			_rest_of.append(id)
	if _star < 0:
		_end()
		return
	_t = 0.0
	_points = points
	for i in _near.size():
		_hears[_near[i]] = _n(&"BACK_FIRST") + i * _n(&"BACK_APART")
	for id in _rest_of:
		_hears[id] = NEVER
	_hears[_star] = (float(_hears[_near[-1]]) if not _near.is_empty() else 0.0) + _n(&"STAR_AFTER") if view.at_event() else 0.0
	for id in line:  # nobody waits for the last of them: the name is the star's
		view.marks.hits.meet(id, minf(float(_hears[id]), float(_hears[_star])) if view.at_event() else 0.0, view.marks.spots().get(id, there))
	if not view.at_event():  # on the map it all goes out from the star
		_outwards(_n(&"WIDE_APART"))


func facts() -> Dictionary:
	return {} if _t == INF else {"turned": float(_hears[_star]) + _n(&"STAR_DIMS") - _t}


func advance(delta: float) -> void:
	_points += delta
	if _t == INF:
		return
	_t += delta
	if view.stage.near() <= 0.01 and _t > float(_hears.values().max()) + 1.0:
		_end()


func finishes() -> void:
	_end()


func takes(what: StringName) -> bool:
	return what == RUNS and _t < INF


## Who looks where, and how far they have run.
func stands(units: Dictionary, _delta: float) -> void:
	if units.has(_star) and _points < INF:
		_acts(units[_star])
	if _t == INF:
		return
	for id: int in _hears:
		view.stage.figures.knocks.erase(id)
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		var since := _t - float(_hears[id])
		if since < 0.0 or id == _star:  # the star stays, and looks on
			q["at"] = view.marks.spots().get(id, q["at"])
			view.marks.crept_to(id, Vector2.ZERO)
			if _ahead.has(id):
				q["look"] = _ahead[id]
		elif _near.has(id):
			_runs(id, q, since - _n(&"BACK_TURN"))


## Unit `id` has run for `t` seconds, back the way it came: past the star on its own side of it.
func _runs(id: int, q: Dictionary, t: float) -> void:
	var u: Dictionary = q["unit"]
	var back: Array = u.get("way_back", [])
	var way := view.model.path([int(u["corner"])] + back) if not back.is_empty() else PackedVector2Array()
	if way.size() < 2:
		return
	var spot: Vector2 = view.marks.spots().get(id, q["at"])
	var star: Vector2 = view.marks.spots().get(_star, way[0])
	var gone := clampf(t * _n(&"BACK_SPEED"), 0.0, _n(&"BACK_FAR"))
	var on := (RaidBoardMarks.along(way, gone + 2.0) - RaidBoardMarks.along(way, maxf(0.0, gone - 2.0))).normalized()
	var by := RaidBoardMarks.along(way, gone) - way[0]
	var at := spot + by
	var side := 1.0 if (at - star).dot(on.orthogonal()) > 0.0 or ((at - star).dot(on.orthogonal()) == 0.0 and id % 2 == 0) else -1.0
	var room := view.look.body_high * view.stage.bulk * _n(&"STAR_ROOM")
	var beside := absf((at - star).dot(on.orthogonal()))
	at += on.orthogonal() * side * maxf(0.0, room - beside) * (1.0 - smoothstep(room * 0.5, room * 2.0, absf((at - star).dot(on))))
	q["at"] = at
	q["look"] = on
	view.marks.crept_to(id, at - spot)


## The commander's one gesture: a foreleg up and on; then it sinks, as it looks after those that leave; and its sign goes dim.
func _acts(q: Dictionary) -> void:
	var up := smoothstep(0.0, _n(&"POINT_TAKES"), _points)
	var after := 0.0
	var dim := 0.0
	if _t < INF:
		var sees := float(_hears[_near[0]]) + _n(&"BACK_TURN") if not _near.is_empty() else 0.0
		after = smoothstep(sees, sees + _n(&"LOOKS_TAKES"), _t)
		dim = clampf((_t - float(_hears[_star])) / _n(&"STAR_DIMS"), 0.0, 1.0)
	up *= 1.0 - smoothstep(0.3, 1.0, after)
	q["pose"] = {"lead": Vector3(0.0, _n(&"POINT_UP"), _n(&"POINT_ON")) * up, "hip": Vector3(0.0, 0.04 * up - 0.12 * after, 0.05 * up),
		"turn": Vector3(-0.08 * up, _n(&"LOOKS_ROUND") * after * (1.0 - dim), 0.0), "head": Vector3(0.35 * dim, 0.7 * after * (1.0 - dim), 0.0)}
	q["tint"] = (q["tint"] as Color).darkened(_n(&"STAR_DIM") * dim)
