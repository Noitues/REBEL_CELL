class_name RaidBoardMutiny
extends RaidBoardPart
## Package 5 of the raid board, MUTINY: in our dark the commander points on, and those round it turn on it: they run at it, plant their feet and shoot at
## it; the shots light up both, sparks fly off its armour, and it rears back, its forelegs up. Its star flickers and is hollow, last of all. Nobody is hurt: that is for the rules. When the camera leaves, everybody else turns too, from the star
## outwards. Its lists and times are in content/config/raid_shots/voice.tres. View only.

const WORD := "MUTINY"
const NEVER := 1.0e4
## Its star is hollow, full, hollow and stays so: far from three flashes a second.
const BLINKS := 2
## A shot strikes the commander this far from its middle to who shoots (its heights).
const STRUCK_AT := 0.32
const SPARKS := 16

var _t := INF  # seconds since the order went out; INF: none is on
var _star := -1
var _points := INF  # seconds since it raised its leg
var _hears: Dictionary = {}  # unit id -> seconds after the order at which it turns; NEVER: once the camera leaves
var _near: Array[int] = []  # those round the star, the nearest first
var _rest_of: Array[int] = []  # the others, the nearest first
var _spared := 0.0  # so many of the windows round it are lit in the dark
var _spared_at := Vector2.ZERO
var _steps: Dictionary = {}  # unit id -> its dust so far
var _ahead: Dictionary = {}  # unit id -> the way (city) it was going
var _torn := 0  # how many plates of its armour
var _sparked := 0  # how many showers of sparks have flown off it


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_end()


func _end() -> void:
	if _t < INF:
		view.stage.stickers.away = false
	_t = INF
	_points = INF
	_star = -1
	_hears.clear()
	_near.clear()
	_rest_of.clear()
	_ahead.clear()
	_steps.clear()
	_sparked = 0
	_torn = 0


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
					_spared = _n(&"LIT_SHARE")
					_spared_at = view.model.corners[int(u["corner"])]
					view.stage.spare(_spared_at, _n(&"LIT_FROM"), _spared)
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
	view.stage.stickers.away = view.at_event()
	_points = points
	for i in _near.size():
		_hears[_near[i]] = _n(&"BACK_FIRST") + i * _n(&"BACK_APART")
	for id in _rest_of:
		_hears[id] = NEVER
	_hears[_star] = _fires() + _n(&"STAR_AFTER") if view.at_event() else 0.0
	for id in line:  # nobody waits for the last of them: the name is the star's
		view.marks.hits.meet(id, minf(float(_hears[id]), float(_hears[_star])) if view.at_event() else 0.0, view.marks.spots().get(id, there))
	if not view.at_event():  # on the map it all goes out from the star
		_outwards(_n(&"WIDE_APART"))


## Seconds after the order at which the first of them shoots.
func _fires() -> float:
	return float(_hears[_near[0]]) + _n(&"BACK_TURN") + _n(&"CHARGE_TAKES") + _n(&"FIRE_AFTER") if not _near.is_empty() else 0.0


func facts() -> Dictionary:
	return {} if _t == INF else {"turned": float(_hears[_star]) + _n(&"BLINK") * BLINKS - _t}


func advance(delta: float) -> void:
	_points += delta
	if _spared > 0.0 and _t == INF and _points == INF:  # it is over: they go out one after another
		_spared = maxf(0.0, _spared - delta * _n(&"LIT_SHARE") / _n(&"LIT_GOES"))
		view.stage.spare(_spared_at, _n(&"LIT_FROM"), _spared)
	if _t == INF:
		return
	_t += delta
	_shoot()
	if view.stage.near() <= 0.01 and _t > float(_hears.values().max()) + 1.0:
		_end()


## Whoever turned on it shoots at it as long as it rears, and the shots strike sparks off its armour.
func _shoot() -> void:
	var since := _t - _fires()
	var left := _n(&"FIRE_LASTS") - since
	if _near.is_empty() or not view.at_event() or view.stage.near() < 0.9 or since < 0.0 or left <= 0.0:
		return
	var figures := view.stage.figures
	var from := figures.muzzle(_near[0])
	var middle := figures.chest(_star)
	if from == Vector3.INF or middle == Vector3.INF:
		return
	var high := view.look.body_high * view.stage.bulk * view.look.metre
	var to := middle + (from - middle).normalized() * high * STRUCK_AT
	view.stage.gunfire.shoot(_near[0], from, to, left, high * _n(&"FIRE_BIG"), figures.facing)
	if since >= _torn * _n(&"PLATE_EVERY") and _torn < int(_n(&"PLATES")):  # off to the side, across the shots: it is seen against the street
		var aside := figures.facing.x * (1.0 if _torn % 2 == 0 else -1.0) - (from - to).normalized() * 0.4
		view.stage.props.debris.plate(to + Vector3.UP * high * 0.15, aside, high * _n(&"PLATE_BIG"))
		_torn += 1
	if since >= _sparked * _n(&"SPARK_EVERY"):
		_sparked += 1
		view.stage.props.debris.sparks(to, SPARKS, (from - to).normalized())


func finishes() -> void:
	_end()


func takes(what: StringName) -> bool:
	return what == RUNS and _t < INF


## The loop holds both: who turned on it and the star.
func loop_round(combo: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if combo["word"] != WORD or _star < 0 or _near.is_empty() or not view.at_event():
		return out
	for id: int in [_star, _near[0]]:
		if view.marks.spots().has(id):
			out.append_array(all_of(id))
	return out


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
		if id == _star:
			_rears(q)
		elif since < 0.0:
			q["at"] = view.marks.spots().get(id, q["at"])
			view.marks.crept_to(id, Vector2.ZERO)
			if _ahead.has(id):
				q["look"] = _ahead[id]
		elif _near.has(id):
			_turns_on(id, q, since)


## Unit `id` turned `since` seconds ago: it runs at the commander, stops in the street before it, those behind the first a little aside, and
## aims at it.
func _turns_on(id: int, q: Dictionary, since: float) -> void:
	var spot: Vector2 = view.marks.spots().get(id, q["at"])
	var star: Vector2 = view.marks.spots().get(_star, spot)
	var i := _near.find(id)
	var way := view.model.path([int(q["unit"]["corner"]), int(RaidBoardRams.unit_of(view.marks.frame(), _star)["corner"])])
	var at := spot
	if way.size() > 1:
		var far := maxf(0.0, PencilShapes.length_of(way) - _n(&"AIM_FROM") - i * _n(&"AIM_GAP"))
		var share := 1.0 - pow(1.0 - clampf((since - _n(&"BACK_TURN")) / _n(&"CHARGE_TAKES"), 0.0, 1.0), 1.6)
		var on := (way[way.size() - 1] - way[way.size() - 2]).normalized()
		var aside := on.orthogonal() * _n(&"AIM_ASIDE") * (1.0 if i % 2 == 0 else -1.0)
		at = RaidBoardMarks.along(way, far * share) + (spot - way[0]).lerp(aside, share)
		if far > 0.0:
			var steps := floori(far * share / _n(&"WAKE_EVERY"))
			if steps > int(_steps.get(id, 0)):
				_steps[id] = steps
				view.stage.props.debris.dust(Vector3(at.x, 0.0, at.y) * view.look.metre, _n(&"WAKE"))
	q["at"] = at
	q["look"] = (star + (view.marks._crept.get(_star, Vector2.ZERO) as Vector2) - at).normalized()
	q["torch"] = q["look"]
	q["lit"] = 1.0
	view.marks.crept_to(id, at - spot)
	var ran := (since - _n(&"BACK_TURN")) / _n(&"CHARGE_TAKES")
	q["aims"] = true
	q["runs"] = 1.0 if ran > 0.0 and ran < 0.8 else 0.0
	var aims := smoothstep(0.0, _n(&"AIM_TAKES"), since - _n(&"BACK_TURN") - _n(&"CHARGE_TAKES") * 0.7)
	if aims <= 0.0:
		return
	var fires := _t - _fires()
	var kick := 0.0 if fires < 0.0 or fires > _n(&"FIRE_LASTS") or Settings.reduce_effects else 0.5 + 0.5 * cos(TAU * fires / _n(&"KICK_EVERY"))
	q["pose"] = {"gun": Vector3(-_n(&"AIM_UP") - 0.1 * kick, -_n(&"AIM_ROUND"), 0.0) * aims, "hip": Vector3(0.0, -0.1, 0.02 - 0.05 * kick) * aims,
		"turn": Vector3(_n(&"AIM_BENT") - 0.1 * kick, 0.0, 0.0) * aims, "lead": Vector3(0.06, 0.0, 0.2) * aims, "rear": Vector3(0.08, 0.0, -0.22) * aims, "head": Vector3(-0.05, 0.0, 0.0)}


## The commander before those who turned on it: a step back, up on its hind legs, and it does not come all the way down again.
func _rears(q: Dictionary) -> void:
	var spot: Vector2 = view.marks.spots().get(_star, q["at"])
	var to: Vector2 = _ahead.get(_star, q["look"])
	var by := Vector2.ZERO
	if not _near.is_empty() and view.at_event():
		var first := (view.marks.spots().get(_near[0], spot + to) as Vector2) - spot
		if first.length() > 1.0:
			to = first.normalized()
		by = -to * _n(&"STEP_BACK") * _rearing()
		q["white"] = _t >= _fires() and _t < _fires() + view.look.hit_hold
		q["lit"] = smoothstep(0.0, 0.2, _t - float(_hears[_near[0]]))
	q["at"] = spot + by
	q["look"] = to
	view.marks.crept_to(_star, by)


## How far (0 to 1) the commander has shied back.
func _rearing() -> float:
	return 0.0 if _near.is_empty() or _t == INF else smoothstep(0.0, _n(&"REAR_TAKES"), _t - _fires())


## The commander's gestures: a foreleg up and on; then both of them up, against its own.
func _acts(q: Dictionary) -> void:
	var up := smoothstep(0.0, _n(&"POINT_TAKES"), _points)
	var back := 0.0
	if _t < INF:
		if not _near.is_empty():
			up *= 1.0 - smoothstep(0.0, _n(&"LOOKS_TAKES"), _t - float(_hears[_near[0]]) - _n(&"BACK_TURN"))
			var down := smoothstep(0.0, _n(&"SINK_TAKES"), _t - float(_hears[_star]) - _n(&"BLINK") * BLINKS)
			back = _rearing() * lerpf(1.0, _n(&"REAR_KEEPS"), down)
		var blink := floori((_t - float(_hears[_star])) / _n(&"BLINK"))
		if view.at_event() and blink >= 0 and blink < BLINKS and blink % 2 == 1:
			q["hollow"] = false
	q["pose"] = {"lead": Vector3(0.0, _n(&"POINT_UP"), _n(&"POINT_ON")) * up, "fore": Vector3(0.12, _n(&"REAR_UP"), _n(&"REAR_ON")) * back,
		"hip": Vector3(0.0, 0.04 * up + 0.1 * back, 0.05 * up - 0.16 * back), "turn": Vector3(-0.08 * up - _n(&"REAR_TIP") * back, 0.0, 0.0)}
