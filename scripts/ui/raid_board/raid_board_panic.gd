class_name RaidBoardPanic
extends RaidBoardPart
## Package 5 of the raid board, BLIND PANIC: an order goes out in the dark, and nobody knows from where. Two who stand together back away, their
## torches whirling past one another; one of them hears the other and shoots: one short shot into its back. It folds round the hit and goes down on a knee,
## and only then the torch of the one that shot falls on it (nobody is hurt: that is for the rules). The torches of all the others are out, the street lamp over
## them is dead: there is no light but those two.
## RaidBoardVoice has the order itself, who turns and the truck. Times are in content/config/raid_shots/voice.tres. View only.

const WORD := RaidBoardVoice.PANIC
const SHOOTS := "TROOPER"
const SPARKS := 5

var _t := INF  # seconds since the order; INF: none is on
var _who: Array[int] = []  # those on foot, by id
var _duel := {}  # who shoots whom; see `_choose`
var _duel_in: Dictionary = {}  # the frame it is about
var _hit := false
var _after: RaidBoardAfterShot
var _glowed := false
var _lamp: RaidBoardDeadLamp


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_rest()


func built(stage: RaidBoardStage) -> void:
	if _after == null:
		_after = RaidBoardAfterShot.new(view.look)
		stage.add_to_city(_after)


func _rest() -> void:
	if _t < INF:
		view.stage.stickers.away = false
		view.stage.props.unseen = -1
	_t = INF
	_who.clear()
	_hit = false
	_glowed = false
	if _after != null:
		_after.clear()
	view.stage.lamps.erase(&"bump")
	if _lamp != null:
		_lamp.queue_free()
		_lamp = null


## That combo of frame `f`, empty when it has none.
static func of(f: Dictionary) -> Dictionary:
	for c: Dictionary in f["combos"]:
		if c["word"] == WORD:
			return c
	return {}


## Who shoots whom in frame `f`, one answer from the way down to the way up.
func duel(f: Dictionary) -> Dictionary:
	if not is_same(f, _duel_in):
		_duel_in = f
		_duel = _choose(f)
	return _duel


## Two of those that turn at the same corner, the first of them with a rifle, on the street they came by, clear of what else stands at the corner: {first,
## second: who shoots, whom it strikes; from, at: city points where they stand then; way: from the one to the other, 1 long}. Empty: there are no two. It
## asks only the frame, not the board: the camera wants to know it before that frame is shown.
func _choose(f: Dictionary) -> Dictionary:
	var ids := _on_foot(f)
	for first in ids:
		var u := RaidBoardRams.unit_of(f, first)
		if u["kind"] != SHOOTS:
			continue
		for second in ids:
			if second == first or int(RaidBoardRams.unit_of(f, second)["corner"]) != int(u["corner"]):
				continue
			var street := view.model.path([int(u["corner"]), int(u["came"]) if int(u["came"]) >= 0 else int(u["next"])])
			if street.size() < 2:
				return {}
			var reach := minf(_n(&"PANIC_ALONG"), PencilShapes.length_of(street) - _n(&"PANIC_APART") * 0.5)
			var from := RaidBoardMarks.along(street, reach + _n(&"PANIC_APART") * 0.5)
			var at := RaidBoardMarks.along(street, maxf(0.0, reach - _n(&"PANIC_APART") * 0.5))
			return {"first": first, "second": second, "from": from, "at": at, "way": (at - from).normalized()}
	return {}


## Those on foot that the order of that combo turns in frame `f`, by id.
static func _on_foot(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var c := of(f)
	for u: Dictionary in f["units"] if not c.is_empty() else []:
		if (c["us"] as Array).has(u["id"]) and not u["out"] and int(u["corner"]) >= 0 and not u["kind"] in [RaidBoardVoice.TRUCK, "COMMANDER"]:
			out.append(int(u["id"]))
	IdSort.sort_ids(out)
	return out


func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_rest()
	if jump or before.is_empty() or Settings.reduce_motion or not view.at_event() or String(view.what().get("name", "")) != WORD:
		return
	var c := of(now)
	if c.is_empty():
		return
	_who = _on_foot(now).filter(func(id: int) -> bool: return view.marks.spots().has(id))
	if _who.is_empty():
		return
	_t = 0.0
	view.stage.stickers.away = true
	view.stage.props.unseen = int(c["corner"])  # our sign has said what it had to: it would stand before them
	var q := duel(now)
	if q.is_empty():
		return
	var ahead := _seen_along(q["way"])
	var across := ahead.orthogonal()
	_lamp = RaidBoardDeadLamp.new(view.look)
	view.stage.add_to_city(_lamp)
	var foot := ((q["at"] as Vector2) + (q["from"] as Vector2)) * 0.5 + (ahead * _n(&"LAMP_BEHIND") + across * _n(&"LAMP_ASIDE")) * _high()
	_lamp.transform = Transform3D(Basis(-Vector3(across.x, 0.0, across.y), Vector3.UP, -Vector3(across.x, 0.0, across.y).cross(Vector3.UP)).scaled(Vector3.ONE * _high() * view.look.metre), view.stage.props.world(foot))


## How high a machine is down in the street (city metres).
func _high() -> float:
	return view.look.body_high * view.look.low_bulk


## The way (city, 1 long) the camera looks: across the shot, from the side that costs the smaller turn.
func _seen_along(way: Vector2) -> Vector2:
	var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var across := way.orthogonal() * (1.0 if way.orthogonal().dot(Vector2(cos(yaw), -sin(yaw))) >= 0.0 else -1.0)
	return (across + way * tan(deg_to_rad(_n(&"PANIC_SEEN")))).normalized()


func behind() -> float:
	var q := duel(view.marks.coming() if _t == INF else view.marks.frame())
	if q.is_empty() or String(view.what().get("name", "")) != WORD:
		return INF
	var ahead := _seen_along(q["way"])
	return wrapf(rad_to_deg(atan2(-ahead.y, ahead.x)) - view.look.yaw_deg - view.look.low_turn, -180.0, 180.0)


## "victim": the two of them, whole, where they will stand.
func looks(what: String, frame: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c := of(frame)
	if what != "victim" or c.is_empty() or String(view.what().get("name", "")) != WORD:
		return out
	var q := duel(frame)
	if q.is_empty():
		out.append(view.model.corners[int(c["corner"])])
		return out
	for p: Vector2 in [q["from"], q["at"]]:
		out.append_array([p, p + _seen_along(q["way"]) * _high()])
	return out


## No lamp of the street before them.
func keeps_clear() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if _t < INF and not duel(view.marks.frame()).is_empty():
		out.append_array([_duel["from"], _duel["at"], ((_duel["from"] as Vector2) + (_duel["at"] as Vector2)) * 0.5])
	return out


func takes(what: StringName) -> bool:
	return what == RUNS and _t < INF


## The name comes as the shot strikes; without two of them, when their torches are all over the place.
func facts() -> Dictionary:
	return {} if _t == INF else {"turned": _n(&"SHOOT_FROM") + _n(&"SHOT_NAMED") - _t}


func advance(delta: float) -> void:
	if _t == INF:
		return
	_t += delta
	_after.advance(delta)
	if _lamp != null:
		_lamp.visible = view.stage.near() > 0.3
		_lamp.swing(_t)
	if view.stage.near() <= 0.01 and _t > 1.0:
		_rest()


func finishes() -> void:
	if _t < INF:
		view.stage.gunfire.clear()
	_rest()


## The two of them, whole.
func loop_round(combo: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _t == INF or combo["word"] != WORD:
		return out
	var q := duel(view.marks.frame())
	for id: int in _who if q.is_empty() else [int(q["first"]), int(q["second"])]:
		if view.marks.spots().has(id):
			out.append_array(all_of(id))
			if not q.is_empty():  # and what it stretches out behind and before it
				var at: Vector2 = (view.marks.spots()[id] as Vector2) + (view.marks._crept.get(id, Vector2.ZERO) as Vector2)
				out.append(at + (q["way"] as Vector2) * _high() * _n(&"LOOP_BEHIND") * (-1.0 if id == int(q["first"]) else 1.0))
	return out


func stands(units: Dictionary, _delta: float) -> void:
	if _t == INF:
		return
	var duels := duel(view.marks.frame())
	for id in _who:
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		var spot: Vector2 = view.marks.spots()[id]
		var way: Vector2 = q["look"]
		q["aims"] = true
		q["packed"] = true
		if duels.is_empty():
			q["look"] = Vector2.RIGHT.rotated(_first(id) + _whirl(id, _t - _n(&"PANIC_LATE")) * 0.6)
			q["torch"] = Vector2.RIGHT.rotated(lerp_angle(way.angle(), _first(id) + _whirl(id, _t), smoothstep(0.0, _n(&"WHIRL_IN"), _t)))
		elif id == int(duels["first"]):
			_shoots(id, q, spot, duels)
		elif id == int(duels["second"]):
			_is_struck(id, q, spot, duels)
		else:
			_runs_off(q, spot, duels)
		if way == Vector2.ZERO:
			q["look"] = way
		view.marks.crept_to(id, (q["at"] as Vector2) - spot)
	if not duels.is_empty():
		for u: Dictionary in view.marks.frame()["units"]:  # no light but those two
			var other := int(u["id"])
			if units.has(other) and not other in [int(duels["first"]), int(duels["second"])] and view.stage.near() > 0.5 and _t > _n(&"WHIRL_IN"):
				units[other]["torch"] = Vector2.ZERO


func _first(id: int) -> float:
	return TAU * RaidBoardEffects.luck(id + 19)


## So far (radians) the torch of unit `id` has whirled `t` seconds after the order: round and back, no two alike, never still.
func _whirl(id: int, t: float) -> float:
	if t <= 0.0:
		return 0.0
	var side := 1.0 if id % 2 == 0 else -1.0
	var fast := _n(&"WHIRL_EVERY") * lerpf(0.85, 1.2, RaidBoardEffects.luck(id + 41))
	return side * deg_to_rad(_n(&"WHIRL_FAR")) * (0.4 if Settings.reduce_effects else 1.0) * sin(TAU * t / fast)


## It has gone (0 to 1) from where it stood to where it stands in the duel.
func _backs(q: Dictionary) -> float:
	var share := smoothstep(0.0, _n(&"PANIC_BACKS"), _t)
	q["runs"] = 1.0 if share > 0.0 and share < 0.95 else 0.0
	return share


## Out of the picture, to the camera's side.
func _runs_off(q: Dictionary, spot: Vector2, duels: Dictionary) -> void:
	var to := -_seen_along(duels["way"])
	var share := pow(smoothstep(0.0, _n(&"PANIC_BACKS") * 1.4, _t), 1.3)
	q["at"] = spot + to * _n(&"PANIC_OFF") * share
	q["look"] = to
	q["runs"] = 1.0 if share < 0.98 else 0.0


## It backs away, its torch past the other one; it hears it, turns and shoots, one shot from the hip; then its torch falls on what it has done.
func _shoots(id: int, q: Dictionary, spot: Vector2, duels: Dictionary) -> void:
	var way: Vector2 = duels["way"]
	var since := _t - _n(&"SHOOT_FROM")
	var past := way.rotated(_past(way) * deg_to_rad(_n(&"PANIC_PAST")))
	q["at"] = spot.lerp(duels["from"], _backs(q))
	q["look"] = way
	q["lit"] = 1.0
	var sees := smoothstep(_n(&"SEES_AFTER"), _n(&"SEES_AFTER") + _n(&"SEES_TAKES"), since)
	q["torch"] = Vector2.from_angle(lerp_angle(past.angle(), way.angle(), sees)).rotated(_whirl(id, _t) * 0.3 * (1.0 - smoothstep(-0.3, 0.0, since)))
	var up := smoothstep(-0.35, -0.1, since)
	var shies := smoothstep(0.0, 0.45, since - _n(&"SHOT_LASTS"))
	var kick := maxf(exp(-maxf(0.0, since) * 7.0), 0.4 - 0.4 * shies) if since >= 0.0 else 0.0
	q["pose"] = {"stands": up, "gun": Vector3(-_n(&"AIM_UP") - 0.35 * kick + _n(&"SHIES_DROPS") * shies, -_n(&"AIM_ROUND"), 0.0) * up, "hip": Vector3(0.0, -0.14, 0.02 - 0.12 * kick - _n(&"SHIES_BACK") * shies) * up,
		"turn": Vector3(_n(&"AIM_BENT") - 0.3 * kick - _n(&"SHIES_LEANS") * shies, 0.0, 0.0) * up, "lead": Vector3(0.06, 0.0, 0.26) * up, "rear": Vector3(0.08, 0.0, -0.3) * up, "head": Vector3(0.1 - 0.2 * shies, 0.0, 0.0) * up}
	var left := _n(&"SHOT_LASTS") - since
	var from := view.stage.figures.muzzle(id)
	if left <= 0.0 and _hit and from != Vector3.INF:  # one sees who fired
		if not _glowed:
			_glowed = true
			_after.begin(from, _high() * view.look.metre, view.stage.figures.facing)
		elif _after.on():
			_after.glows(from, _high() * view.look.metre, view.stage.figures.facing)
	if since < 0.0 or left <= 0.0 or view.stage.near() < 0.9:
		return
	var on := _back_of(int(duels["second"]), way)
	if from == Vector3.INF or on == Vector3.INF:
		return
	var high := _high() * view.look.metre
	view.stage.gunfire.shoot(id, from, on, left, high * _n(&"SHOT_STAR"), view.stage.figures.facing, true, high * _n(&"SHOT_ENDS"))
	if not _hit:
		_hit = true
		view.stage.figures.hit(int(duels["second"]), on, Vector3(way.x, 0.0, way.y), _n(&"HOLE"), false, Vector3.ZERO, true)
		view.stage.strike(Vector2(on.x, on.z) / view.look.metre, _n(&"BURN_LIT"), view.look.lamp, _n(&"STRIKE_FADES"))  # what it did stays lit
		view.stage.props.debris.sparks(on, SPARKS, (from - on).normalized(), _n(&"SPARK_FAN"))


## To which side of the shot, along `way`, the torches shine past: away from us.
func _past(way: Vector2) -> float:
	return signf(way.cross(_seen_along(way)))


## Between the shoulders, on the side we see (world), of unit `id`, struck from behind on the way `way`; Vector3.INF when it has no model.
func _back_of(id: int, way: Vector2) -> Vector3:
	var chest := view.stage.figures.chest(id)
	return chest if chest == Vector3.INF else chest + (Vector3.UP * _n(&"STRUCK_HIGH") - Vector3(way.x, 0.0, way.y) * _n(&"STRUCK_BEHIND") + view.stage.figures.facing.z * _n(&"STRUCK_SEEN")) * _high() * view.look.metre


## It looks for them the other way; the shot goes into its back: it bows round it, its arms fly up, and it is down on a knee.
func _is_struck(id: int, q: Dictionary, spot: Vector2, duels: Dictionary) -> void:
	var way: Vector2 = duels["way"]
	var since := _t - _n(&"SHOOT_FROM") - _n(&"SHOT_THROWS")
	var bows := RaidBoardBazaar.sprung(maxf(0.0, since) / _n(&"BOWS_TAKES"))
	var sways := sin(maxf(0.0, since) * 7.0) * exp(-maxf(0.0, since) * 1.6) * bows
	q["at"] = spot.lerp(duels["at"], _backs(q)) + way * _n(&"STRUCK_SHOVES") * bows
	q["look"] = way
	q["lit"] = 1.0 if since >= -0.02 else 0.4
	q["white"] = since >= 0.0 and since < view.look.hit_hold
	if since >= 0.0:  # the shot went in beside it: the hole is what glows
		q["tint"] = view.look.enemy.darkened(_n(&"STRUCK_DIMS"))
	q["torch"] = way.rotated(_past(way) * deg_to_rad(_n(&"PANIC_PAST")) + _whirl(id, _t) * 0.3 * (1.0 - bows))
	q["pose"] = {"stands": smoothstep(-0.3, 0.0, since), "whole": Vector3(_n(&"BOWS_FALLS"), 0.0, 0.0) * bows, "turn": Vector3(_n(&"BOWS_BACK") + 0.08 * sways, 0.25 * bows, 0.1 * sways) * bows,
		"hip": Vector3(0.0, -_n(&"BOWS_LOW"), _n(&"BOWS_OUT")) * bows, "head": Vector3(0.35, 0.0, 0.0) * bows, "lead": Vector3(0.04, 0.0, _n(&"BOWS_STEPS")) * bows,
		"rear": Vector3(0.04, 0.02, -_n(&"BOWS_STEPS")) * bows, "gun": Vector3(-1.0, 0.5, 0.0) * bows, "free": bows, "hand": Vector3(0.62, 1.55 + 0.08 * sways, -0.05)}
