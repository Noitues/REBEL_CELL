class_name RaidBoardPanic
extends RaidBoardPart
## Package 5 of the raid board, BLIND PANIC: an order goes out in the dark, and nobody knows from where. Their torches whirl all over the street, the two
## who stand nearest to each other run into one another and stagger back, and others shoot into the air. It goes on as long as they are looked at.
## RaidBoardVoice has the order itself, who turns and the truck. Times are in content/config/raid_shots/voice.tres. View only.

const HUDDLE := 0.62
## Who shoots into the air: up, and so far to the side of up.
const ASLANT := 0.7

var _t := INF  # seconds since the order; INF: none is on
var _who: Array[int] = []  # those on foot, by id
var _pair: Array[int] = []  # the two that collide
var _met := false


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


## All of them are in one loop.
func loop_round(_combo: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _t == INF:
		return out
	for u: Dictionary in view.marks.frame()["units"]:
		var id := int(u["id"])
		if view.marks.spots().has(id) and int(u["back"]) > 0 and not u["out"] and view.stage.room().has_point(view.stage.pixel(view.marks.spots()[id])):
			out.append(view.marks.spots()[id])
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
		if _pair.has(id):
			_bumps(id, q, spot, middle, after)
		elif i % 2 == 0 or _pair.is_empty() or _who.size() == 3:
			_shoots(id, q, _t - _n(&"SHOOT_FROM"))
		else:
			q["pose"] = {"turn": Vector3(0.3, 0.0, 0.2 * sin(_t * 5.0)), "hip": Vector3(0.0, -0.16, 0.0), "shield": 0.7, "head": Vector3(0.2, sin(_t * 6.0 + id), 0.0)}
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


## It throws its rifle up and shoots at nothing.
func _shoots(id: int, q: Dictionary, since: float) -> void:
	var up := smoothstep(-0.25, 0.0, since)
	var kick := 0.0 if since < 0.0 or Settings.reduce_effects else 0.5 + 0.5 * cos(TAU * since / _n(&"KICK_EVERY"))
	q["pose"] = {"gun": Vector3(-1.25 - 0.12 * kick, -0.9, 0.0) * up, "turn": Vector3(-0.35 - 0.06 * kick, 0.25 * sin(_t * 2.3 + id), 0.0) * up, "hip": Vector3(0.0, -0.1, -0.05) * up,
		"lead": Vector3(0.1, 0.0, 0.16) * up, "rear": Vector3(0.12, 0.0, -0.14) * up, "head": Vector3(-0.4, 0.0, 0.0) * up}
	var left := _n(&"SHOOT_LASTS") - since
	if since < 0.0 or left <= 0.0 or view.stage.near() < 0.9:
		return
	var from := view.stage.figures.muzzle(id)
	if from == Vector3.INF:
		return
	var facing := view.stage.figures.facing
	var to := from + (facing.y + facing.x * ASLANT * (1.0 if view.stage.pixel(view.marks.spots()[id]).x < view.stage.size.x * 0.5 else -1.0)).normalized() * _n(&"SHOOT_HIGH") * view.look.metre
	view.stage.gunfire.shoot(id, from, to, left, view.look.body_high * view.stage.bulk * view.look.metre * _n(&"FIRE_BIG") * 0.8, facing, true)
