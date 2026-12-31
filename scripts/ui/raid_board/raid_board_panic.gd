class_name RaidBoardPanic
extends RaidBoardPart
## Package 5 of the raid board, BLIND PANIC: an order goes out in the dark, and nobody knows from where. Their torches whirl all over the street, the two
## who stand nearest to each other run into one another and stagger back, and one of the others shoots at the noise: one clear line of shots from its muzzle to a
## comrade, who is thrown back (nobody is hurt: that is for the rules). The rest hold an arm before the eyes, look about or stumble.
## RaidBoardVoice has the order itself, who turns and the truck. Times are in content/config/raid_shots/voice.tres. View only.

const HUDDLE := 0.62
## What the rest of them do, by turns.
const LOST: Array[String] = ["DAZZLED", "LOOKS", "STUMBLES"]
## A shot strikes so high and so far before the middle of its body (heights).
const STRUCK_AT := 0.2
const SPARKS := 8

var _t := INF  # seconds since the order; INF: none is on
var _who: Array[int] = []  # those on foot, by id
var _pair: Array[int] = []  # the two that collide
var _met := false
var _shooter := -1  # one of them who is not in the collision; -1: nobody shoots
var _victim := -1  # whom it strikes
var _struck := 0  # showers of sparks so far


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_rest()


func _rest() -> void:
	if _t < INF:
		view.stage.stickers.away = false
	_t = INF
	_who.clear()
	_pair.clear()
	_met = false
	_shooter = -1
	_victim = -1
	_struck = 0
	view.stage.lamps.erase(&"bump")


func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_rest()
	if jump or before.is_empty() or Settings.reduce_motion or not view.at_event() or String(view.what().get("name", "")) != RaidBoardVoice.PANIC:
		return
	for q in RaidBoardHits.between(before, now):
		if q["kind"] != RaidBoardVoice.ORDERS:
			continue
		for u: Dictionary in now["units"]:
			if (q["us"] as Array).has(u["id"]) and not u["out"] and not u["kind"] in [RaidBoardVoice.TRUCK, "COMMANDER"] and view.marks.spots().has(int(u["id"])):
				_who.append(int(u["id"]))
	IdSort.sort_ids(_who)
	if _who.is_empty():
		return
	_t = 0.0
	view.stage.stickers.away = true
	var least := _n(&"BUMP_MOST")
	for i in _who.size():
		for j in range(i + 1, _who.size()):
			var far := (view.marks.spots()[_who[i]] as Vector2).distance_to(view.marks.spots()[_who[j]])
			if far < least - 0.01:
				least = far
				_pair = [_who[i], _who[j]]
	_casts()


## Who shoots at whom: the one nearest to the two that collide, at the nearer of them; without a collision the first at the second.
func _casts() -> void:
	var spots := view.marks.spots()
	var least := INF
	for id in _who:
		for other in _pair if not _pair.is_empty() else _who:
			var far := (spots[id] as Vector2).distance_to(spots[other])
			if other != id and not _pair.has(id) and far < least - 0.01 and view.stage.figures.muzzle(id) != Vector3.INF:
				least = far
				_shooter = id
				_victim = other


## The name comes as they collide; without two of them, when their torches are all over the place.
func facts() -> Dictionary:
	return {} if _t == INF else {"turned": _n(&"BUMP_AT") - _t}


func advance(delta: float) -> void:
	if _t == INF:
		return
	_t += delta
	if _met:  # the shower of sparks lights them, and dies down
		var at := view.stage.props.world(((view.marks.spots()[_pair[0]] as Vector2) + (view.marks.spots()[_pair[1]] as Vector2)) * 0.5)
		view.stage.lamps[&"bump"] = Vector4(at.x, at.z, _n(&"BUMP_REACH") * view.look.metre, _n(&"BUMP_LIGHT") * lerpf(1.0, 0.5, smoothstep(0.0, 0.8, _t - _n(&"BUMP_AT"))))
	if view.stage.near() <= 0.01 and _t > 1.0:
		_rest()


func finishes() -> void:
	if _t < INF:
		view.stage.gunfire.clear()
	_rest()


## All of them are in one loop; a truck that only stands by is not.
func loop_round(_combo: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _t == INF:
		return out
	for u: Dictionary in view.marks.frame()["units"]:
		var id := int(u["id"])
		if view.marks.spots().has(id) and int(u["back"]) > 0 and not u["out"] and u["kind"] != RaidBoardVoice.TRUCK and view.stage.room().has_point(view.stage.pixel(view.marks.spots()[id])):
			out.append_array(all_of(id))
	return out


func stands(units: Dictionary, _delta: float) -> void:
	if _t == INF:
		return
	var middle := Vector2.ZERO
	if _pair.size() == 2:
		middle = ((view.marks.spots()[_pair[0]] as Vector2) + (view.marks.spots()[_pair[1]] as Vector2)) * 0.5
	var after := _t - _n(&"BUMP_AT")
	for i in _who.size():
		var id := _who[i]
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		var spot: Vector2 = view.marks.spots()[id]
		var way: Vector2 = q["look"]
		var whirl := _whirl(id, _t)
		q["torch"] = Vector2.RIGHT.rotated(lerp_angle(way.angle(), _first(id) + whirl, smoothstep(0.0, _n(&"WHIRL_IN"), _t)))  # it swings away from where it shone: a jump would flash
		q["look"] = Vector2.RIGHT.rotated(_first(id) + _whirl(id, _t - _n(&"PANIC_LATE")) * 0.6)
		q["aims"] = true
		q["packed"] = true
		q["lit"] = 1.0 if _t > _n(&"SHOOT_FROM") else 0.0
		if id == _shooter:
			_shoots(id, q, _t - _n(&"SHOOT_FROM"))
		elif id == _victim and _t >= _n(&"SHOOT_FROM") + _n(&"SHOT_THROWS"):
			_is_struck(id, q, spot, middle, _t - _n(&"SHOOT_FROM") - _n(&"SHOT_THROWS"))
		elif _pair.has(id):
			_bumps(id, q, spot, middle, after)
		else:
			q["does"] = LOST[i % LOST.size()]
			q["since"] = _t - RaidBoardEffects.luck(id + 5) * 0.3
		if way == Vector2.ZERO:
			q["look"] = way
		view.marks.crept_to(id, (q["at"] as Vector2) - spot)


func _first(id: int) -> float:
	return TAU * RaidBoardEffects.luck(id + 19)


## So far (radians) the torch of unit `id` has whirled `t` seconds after the order: round and back, no two alike, never still.
func _whirl(id: int, t: float) -> float:
	if t <= 0.0:
		return 0.0
	var side := 1.0 if id % 2 == 0 else -1.0
	var fast := _n(&"WHIRL_EVERY") * lerpf(0.85, 1.2, RaidBoardEffects.luck(id + 41))
	return side * deg_to_rad(_n(&"WHIRL_FAR")) * (0.4 if Settings.reduce_effects else 1.0) * sin(TAU * t / fast)


## The two run at each other, heads down, collide, and are thrown back with their arms up.
func _bumps(id: int, q: Dictionary, spot: Vector2, middle: Vector2, after: float) -> void:
	var to := (middle - spot).normalized()
	var touch := middle - to * view.look.body_high * view.stage.bulk * HUDDLE * 0.5
	if after < 0.0:
		var share := pow(clampf(1.0 + after / _n(&"BUMP_RUN"), 0.0, 1.0), 1.6)
		q["at"] = spot.lerp(touch, share)
		if share > 0.0:
			q["look"] = to
			q["runs"] = 1.0
			q["torch"] = (q["torch"] as Vector2).slerp(to, smoothstep(0.0, 0.5, share))  # it comes round to the other, no jump: no spot may flash
		return
	if not _met:
		_met = true
		var at := view.stage.props.world(middle)
		view.stage.props.debris.dust(at, _n(&"BUMP_DUST"))
		view.stage.props.debris.sparks(at + Vector3.UP * view.look.body_high * view.stage.bulk * view.look.metre * 0.6, 24, Vector3.ZERO)
		view.stage.props.debris.flash(at, _n(&"BUMP_FLASH"), view.look.shot_color)
	var thrown := 1.0 - exp(-after * 7.0)
	var reels := exp(-after * 0.9)
	q["at"] = touch - to * _n(&"BUMP_BACK") * thrown
	q["look"] = to
	q["torch"] = to.rotated((1.5 if id == _pair[0] else -1.5) * thrown + sin(after * 3.0) * 0.6)
	var side := 1.0 if id == _pair[0] else -1.0
	q["pose"] = {"whole": Vector3(-_n(&"BUMP_LEAN") * thrown * lerpf(0.6, 1.0, reels), 0.0, side * 0.12 * thrown), "turn": Vector3(-0.3 * thrown, side * 0.4 * thrown, 0.08 * sin(after * 9.0) * reels),
		"hip": Vector3(0.0, -0.1, -0.08) * thrown, "lead": Vector3(0.08, 0.14, 0.26) * thrown, "rear": Vector3(0.12, 0.0, -0.14) * thrown, "gun": Vector3(-1.1, 0.5 * side, 0.0) * thrown, "shield": thrown,
		"head": Vector3(-0.3, 0.3 * side, 0.0) * thrown}


## The shot has struck unit `id`: it is thrown back from where it stood by then.
func _is_struck(id: int, q: Dictionary, spot: Vector2, middle: Vector2, since: float) -> void:
	if _pair.has(id):
		_bumps(id, q, spot, middle, _t - _n(&"BUMP_AT"))
		q.erase("pose")
	var from: Vector2 = view.marks.spots()[_shooter]
	q["look"] = (from - (q["at"] as Vector2)).normalized()
	q["does"] = "THROWN"
	q["since"] = since
	q["from"] = from
	q["white"] = since < view.look.hit_hold


## It turns to the noise, plants its feet and shoots: one line of light from its muzzle to whom it takes for the enemy.
func _shoots(id: int, q: Dictionary, since: float) -> void:
	var up := smoothstep(-0.4, -0.1, since)
	var target := view.stage.figures.chest(_victim)
	if up <= 0.0 or target == Vector3.INF:
		q["does"] = "LOOKS"
		q["since"] = _t
		return
	var to := (Vector2(target.x, target.z) / view.look.metre - (q["at"] as Vector2)).normalized()
	q["look"] = Vector2.from_angle(lerp_angle((q["look"] as Vector2).angle(), to.angle(), up))
	q["torch"] = (q["torch"] as Vector2).slerp(to, up)
	var kick := 0.0 if since < 0.0 or since > _n(&"SHOOT_LASTS") or Settings.reduce_effects else 0.5 + 0.5 * cos(TAU * since / _n(&"KICK_EVERY"))
	q["pose"] = {"gun": Vector3(-_n(&"AIM_UP") - 0.1 * kick, -_n(&"AIM_ROUND"), 0.0) * up, "hip": Vector3(0.0, -0.12, 0.02 - 0.05 * kick) * up,
		"turn": Vector3(_n(&"AIM_BENT") - 0.1 * kick, 0.0, 0.0) * up, "lead": Vector3(0.06, 0.0, 0.2) * up, "rear": Vector3(0.08, 0.0, -0.22) * up}
	var left := _n(&"SHOOT_LASTS") - since
	if since < 0.0 or left <= 0.0 or view.stage.near() < 0.9:
		return
	var from := view.stage.figures.muzzle(id)
	if from == Vector3.INF:
		return
	var high := view.look.body_high * view.stage.bulk * view.look.metre
	var on := target + (from - target).normalized() * high * STRUCK_AT
	view.stage.gunfire.shoot(id, from, on, left, high * _n(&"FIRE_BIG"), view.stage.figures.facing)
	if since >= _struck * _n(&"SPARK_EVERY"):
		_struck += 1
		view.stage.props.debris.sparks(on, SPARKS, (from - on).normalized())
