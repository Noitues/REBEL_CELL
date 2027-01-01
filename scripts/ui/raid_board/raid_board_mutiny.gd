class_name RaidBoardMutiny
extends RaidBoardPart
## Package 5 of the raid board, MUTINY: in our dark the commander points on, and those round it turn on it: they run at it, plant their feet and shoot at
## it; the shots light up both, sparks fly off its shield, that bursts, and it rears back, its forelegs up. Its star flickers and is hollow, last of all. Nobody is hurt: that is for the rules. When the camera leaves, everybody else turns too, from the star
## outwards. Its lists and times are in content/config/raid_shots/voice.tres. View only.

const WORD := "MUTINY"
const NEVER := 1.0e4
## Its star is hollow, full, hollow and stays so: far from three flashes a second.
const BLINKS := 2
## A shot strikes the commander this far from its middle to who shoots (its heights).
const STRUCK_AT := 0.32
const SPARKS := 9
## Its shield stands this far before it (its heights).
const SHIELD_AT := 0.72

var _t := INF  # seconds since the order went out; INF: none is on
var _star := -1
var _points := INF  # seconds since it raised its leg
var _hears: Dictionary = {}  # unit id -> seconds after the order at which it turns; NEVER: once the camera leaves
var _near: Array[int] = []  # those round the star, the nearest first
var _rest_of: Array[int] = []  # the others, the nearest first
var _spared := 0.0  # so many of the windows round it are lit in the dark
var _spared_at := Vector2.ZERO
var _ahead: Dictionary = {}  # unit id -> the way (city) it was going
var _sparked := 0  # how many showers of sparks have flown off it
var _shield: RaidBoardShield
var _after: RaidBoardAfterShot
var _smokes := false
var _broke := false
var _holed := false  # the shot has gone through to its hull
var _stopped := Vector3.INF  # where the shield stopped it


func built(stage: RaidBoardStage) -> void:
	if _shield == null:
		_shield = RaidBoardShield.new(view.look)
		stage.add_to_city(_shield)
		_after = RaidBoardAfterShot.new(view.look)
		stage.add_to_city(_after)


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
	view.stage.props.unseen = -1
	_sparked = 0
	_broke = false
	_holed = false
	_smokes = false
	if _after != null:
		_after.clear()
	if _shield != null and view.stage.near() <= 0.01:  # its shards lie there as long as the camera is down
		_shield.clear()


## That combo of frame `now`, empty when it has none.
static func of(now: Dictionary) -> Dictionary:
	for c: Dictionary in now["combos"]:
		if c["word"] == WORD:
			return c
	return {}


## Who shoots in frame `now` and at whom: {star, first: unit ids, at, from: city points they stand at then, way: from one to the other}; empty: nobody.
func _duel(now: Dictionary) -> Dictionary:
	var c := of(now)
	if c.is_empty():
		return {}
	var corner := int(c["corner"])
	for id in RaidBoardVoice.in_turn(view.model, now, corner, (c["us"] as Array).map(func(id: Variant) -> int: return int(id))):
		var u := RaidBoardRams.unit_of(now, id)
		var way := view.model.path([int(u["corner"]), corner])
		if int(u["corner"]) == corner or u["kind"] == "COMMANDER" or way.size() < 2 or view.model.corners[int(u["corner"])].distance_to(view.model.corners[corner]) > _n(&"ROUND_STAR"):
			continue
		var from := RaidBoardMarks.along(way, maxf(0.0, PencilShapes.length_of(way) - _n(&"AIM_FROM")))
		return {"first": id, "at": view.model.corners[corner], "from": from, "way": (view.model.corners[corner] - from).normalized()}
	return {}


## The way (city, 1 long) the camera looks: across the shot, from the side that costs the smaller turn, and a little on to the front of the shield.
func _seen_along(way: Vector2) -> Vector2:
	var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var used := Vector2(cos(yaw), -sin(yaw))
	var across := way.orthogonal() * (1.0 if way.orthogonal().dot(used) >= 0.0 else -1.0)
	return (across + way * tan(deg_to_rad(_n(&"SHOT_SEEN")))).normalized()


func behind() -> float:
	var q := _duel(view.marks.coming() if _t == INF else view.marks.frame())
	if q.is_empty():
		return INF
	var ahead := _seen_along(q["way"])
	return wrapf(rad_to_deg(atan2(-ahead.y, ahead.x)) - view.look.yaw_deg - view.look.low_turn, -180.0, 180.0)


## "victim": the commander and who shoots at it, whole.
func looks(what: String, frame: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c := of(frame)
	if what != "victim" or c.is_empty():
		return out
	var q := _duel(frame)
	if q.is_empty():
		out.append(view.model.corners[int(c["corner"])])
		return out
	var ahead := _seen_along(q["way"])
	var high := view.look.body_high * view.look.low_bulk
	for p: Vector2 in [(q["at"] as Vector2) + (q["way"] as Vector2) * high * _n(&"ROOM_BEHIND"), q["from"]]:  # it is thrown back
		out.append_array([p, p + ahead * high])
	return out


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
	if _shield != null and (_shield.up() or _shield.burst()):
		_shield.advance(delta)
		if view.stage.near() <= 0.01:  # nobody sees it on the map
			_shield.clear()
	if _spared > 0.0 and _t == INF and _points == INF:  # it is over: they go out one after another
		_spared = maxf(0.0, _spared - delta * _n(&"LIT_SHARE") / _n(&"LIT_GOES"))
		view.stage.spare(_spared_at, _n(&"LIT_FROM"), _spared)
	if _t == INF:
		return
	_t += delta
	_shields()
	_shoot()
	_after.advance(delta)
	if _broke and not _smokes and _t >= _fires() + _n(&"FIRE_LASTS"):  # the way it went hangs in the air
		_smokes = true
		var from := view.stage.figures.muzzle(_near[0])
		var hole := view.stage.figures.blows.hole(_star)
		if from != Vector3.INF and hole != Vector3.INF:
			_after.begin(from, view.look.body_high * view.look.low_bulk * view.look.metre, view.stage.figures.facing, hole)
	view.stage.props.unseen = int(view.what().get("corner", -1)) if view.at_event() else -1  # no sign before it
	if view.stage.near() <= 0.01 and _t > float(_hears.values().max()) + 1.0:
		_end()


## Seconds after the first shot at which one goes through to its hull: its shield has burst by then.
func _home() -> float:
	return _n(&"SHIELD_HOLDS") + _n(&"HOME_AFTER")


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
	var to := middle + ((from - middle).normalized() * STRUCK_AT + figures.facing.z * _n(&"BURN_ASIDE") + Vector3.UP * _n(&"BURN_UP")) * high  # on its flank, clear of its own gun
	if _shield.up():
		to = _shield.struck_at()
		_shield.strike(since)
		_stopped = to
		if not _shield.up() and not _broke:
			_broke = true
			view.stage.props.debris.flash(to, _n(&"SHIELD_FLASH"), view.look.lamp)
	elif _broke and not _holed:  # the shield bursts first, then the shot strikes home
		if since < _home():
			to = _stopped
		else:
			_holed = true
			var way := (to - from).normalized()
			figures.hit(_star, middle + ((from - middle).normalized() * STRUCK_AT + figures.facing.z * _n(&"BURN_ASIDE") + Vector3.UP * _n(&"BURN_UP")) * high, way, 1.0, true, way - figures.facing.z * _n(&"PLATE_BEHIND"), true)
			view.stage.strike(Vector2(middle.x, middle.z) / view.look.metre, _n(&"BURN_LIT"), view.look.lamp.darkened(_n(&"BURN_DIMS")), view.look.number(&"STRIKE_FADES"))  # what it did stays lit
	view.stage.gunfire.shoot(_near[0], from, to, left, high * _n(&"FIRE_BIG"), figures.facing, false, high * _n(&"FIRE_ENDS"))
	if since >= _sparked * _n(&"SPARK_EVERY"):
		_sparked += 1
		view.stage.props.debris.sparks(to, SPARKS, (from - to).normalized(), _n(&"SPARK_FAN"))


func finishes() -> void:
	_end()


func takes(what: StringName) -> bool:
	return what == RUNS and _t < INF


## No lamp post before the commander: it stands on wide legs, and is thrown back.
func keeps_clear() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if _star < 0 or not view.at_event() or not view.marks.spots().has(_star):
		return out
	var at: Vector2 = view.marks.spots()[_star]
	var side := _seen_along(_ahead.get(_star, Vector2.RIGHT)).orthogonal() * view.look.body_high * view.look.low_bulk
	var duel := _duel(view.marks.frame())
	if not duel.is_empty():
		out.append_array([duel["from"], (duel["from"] as Vector2).lerp(at, 0.35), (duel["from"] as Vector2).lerp(at, 0.65)])
	for share: float in [0.6, 1.3, 2.0]:  # it is thrown back
		out.append(at + (duel.get("way", Vector2.ZERO) as Vector2) * share * view.look.body_high * view.look.low_bulk)
	for share: float in [-1.4, -0.7, 0.7]:
		out.append(at + side * share)
		out.append(at - side * share)
	return out


## The loop holds the star and who shoots at it.
func loop_round(combo: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if combo["word"] != WORD or _star < 0 or _near.is_empty() or not view.at_event():
		return out
	if view.marks.spots().has(_star):
		out.append_array(all_of(_star))
		out.append_array(all_of(_near[0]))
		if view.marks.spots().has(_near[0]):  # and what it has on its back
			var first: Vector2 = (view.marks.spots()[_near[0]] as Vector2) + (view.marks._crept.get(_near[0], Vector2.ZERO) as Vector2)
			out.append(first + (first - (view.marks.spots()[_star] as Vector2)).normalized() * view.look.body_high * view.look.low_bulk * _n(&"LOOP_BEHIND"))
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
	q["at"] = at
	q["look"] = (star + (view.marks._crept.get(_star, Vector2.ZERO) as Vector2) - at).normalized()
	q["torch"] = q["look"]
	q["lit"] = 1.0
	q["tint"] = view.look.orders  # it is ours now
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
		q["lit"] = smoothstep(0.0, 0.2, _t - float(_hears[_near[0]]))
	q["at"] = spot + by
	q["look"] = to
	view.marks.crept_to(_star, by)


## How far (0 to 1) the commander has shied back: as it is struck.
func _rearing() -> float:
	return 0.0 if _near.is_empty() or _t == INF else smoothstep(0.0, _n(&"REAR_TAKES"), _t - _fires() - _home())


## It holds its shield up against who runs at it, as soon as that one turns.
func _shields() -> void:
	if _shield.up() or _broke or _near.is_empty() or _t < float(_hears[_near[0]]) + _n(&"BACK_TURN") or _t > _fires() or not view.at_event():
		return
	var q := _duel(view.marks.frame())
	if q.is_empty():
		return
	var high := view.look.body_high * view.look.low_bulk
	var way: Vector2 = q["way"]
	var foot := (view.marks.spots().get(_star, q["at"]) as Vector2) - way * high * SHIELD_AT
	_shield.hold(Vector3(foot.x, 0.0, foot.y) * view.look.metre, Vector3(way.x, 0.0, way.y), high * view.look.metre)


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
	var sinks := 0.0 if _t == INF or _near.is_empty() else smoothstep(0.0, _n(&"LOOKS_TAKES"), _t - float(_hears[_near[0]]))  # its own gun shoots at nobody
	q["pose"] = {"gun": Vector3(_n(&"GUN_SINKS") * sinks, 0.0, 0.0), "lead": Vector3(0.0, _n(&"POINT_UP"), _n(&"POINT_ON")) * up, "fore": Vector3(0.12, _n(&"REAR_UP"), _n(&"REAR_ON")) * back,
		"hip": Vector3(0.0, 0.04 * up + 0.1 * back, 0.05 * up - 0.16 * back), "turn": Vector3(-0.08 * up - _n(&"REAR_TIP") * back, 0.0, 0.0)}
