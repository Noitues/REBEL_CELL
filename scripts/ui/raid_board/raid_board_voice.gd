class_name RaidBoardVoice
extends RaidBoardPart
## Package 5 of the raid board, our voice in their helmets: whoever FALSE ORDERS reach stops, hears it, and turns about, one after another, the
## nearest to the trap first; their arrows write themselves on the road from their feet, and they walk off along them. Its lists and times are in
## content/config/raid_shots/voice.tres. View only.

const ORDERS := "ORDERS"
const TRUCK := "TRUCK"
const PANIC := "BLIND PANIC"
const CROWDED := "STAMPEDE"

var _t := INF  # seconds since the order went out; INF: all of it has happened
var _hears: Dictionary = {}  # unit id -> seconds after that at which it hears it
var _ahead: Dictionary = {}  # unit id -> the way (city) it was going
var _backing: Dictionary = {}  # of the trucks among them, until the next frame: they back away and never turn in the street
var _pack: Array[int] = []  # who of them stood packed before a way that is shut, the front first
var _ran: Array = []  # who ran as a crowd in the frame before: they walk on as one
var _file: Dictionary = {}  # unit id -> how far along the way it stood, and aside
var _run_way := PackedVector2Array()  # the way (city) such a crowd runs, from what is in its way
var _roofs := 0.0  # how far the lamps on the roofs beside a crowd are on
var _stride: Dictionary = {}  # unit id -> its dust so far
var _shove := INF  # seconds since the one in front shoved at what is in its way
var _panics := false  # it is dark where they are: they do not know where it comes from
var _glances := -1  # whose torch swings aside before the order, and since when
var _glance := INF
var _burst := false  # the crowd has broken loose
var _sign := -1  # the corner of the sign that gives the order, as long as it is lit up
var _aside := 0.0  # where it stands (_sign_at)
var _signalled := false
var _touch: Dictionary = {}  # unit id -> true: this step it meets those who run, and has not yet


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_rest()
	_backing.clear()


func _rest() -> void:
	_t = INF
	_hears.clear()
	_ahead.clear()
	_pack.clear()
	_file.clear()
	_stride.clear()
	_shove = INF
	_burst = false
	view.stage.figures.glow_at = Vector4.ZERO
	view.stage.lamps.erase(&"loose")
	_panics = false
	_glances = -1
	_glance = INF
	_touch.clear()
	if _sign >= 0:
		view.stage.props.told.erase("ORDERS%d" % _sign)
	_sign = -1
	_signalled = false


## Who hears an order that went out from corner `corner` in frame `now` (`us`, unit ids), in turn: the nearest first, of two as near the lower id.
static func in_turn(m: RaidBoardModel, now: Dictionary, corner: int, us: Array) -> Array[int]:
	var far: Array[Array] = []
	for u: Dictionary in now["units"]:
		if us.has(int(u["id"])):
			far.append([m.corners[int(u["corner"])].distance_to(m.corners[corner]), int(u["id"])])
	far.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var out: Array[int] = []
	for q in far:
		out.append(q[1])
	return out


func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_ran = _pack.duplicate()
	_rest()
	_backing.clear()
	view.stage.props.arrows.written = INF
	if jump or before.is_empty() or Settings.reduce_motion or not RaidBoardMutiny.of(now).is_empty():
		return
	if now["did"] == "step":
		for u: Dictionary in now["units"]:
			if int(u["back"]) > 0 and int(RaidBoardRams.unit_of(before, int(u["id"])).get("back", 1)) == 0 and not u["out"]:
				_touch[int(u["id"])] = true
	for q in RaidBoardHits.between(before, now):
		if q["kind"] != ORDERS or q.has("ran_in") or (q["us"] as Array).is_empty():
			continue
		_t = 0.0
		var line := in_turn(view.model, now, int(q["corner"]), q["us"])
		_panics = view.at_event() and String(view.what().get("name", "")) == PANIC
		if _panics:  # the board stands on the crossing, clear of the truck that backs over it
			view.stage.props.told["ORDERS%d" % int(q["corner"])] = {"big": _n(&"PANIC_BOARD"), "kerb": _n(&"PANIC_KERB")}
		for pack in packs(view.model, now):
			if pack.all(func(id: int) -> bool: return line.has(id)) and _pack.is_empty():
				_pack = pack
				var first := RaidBoardRams.unit_of(now, pack[0])
				var back: Array = first.get("way_back", [])
				_run_way = _file_way(first, back if not back.is_empty() else [int(first["came"])])
				_file = rows(view, pack, _run_way, now, {})
		if not _pack.is_empty():  # it runs through the crowd from what is in its way
			line = _pack + line.filter(func(id: int) -> bool: return not _pack.has(id))
		var apart := minf(_n(&"HEAR_APART" if _pack.is_empty() else &"PACK_APART"), _n(&"HEAR_ALL") / maxi(1, line.size()))
		for i in line.size():
			_hears[line[i]] = _n(&"HEAR_MAP" if not view.at_event() else ((&"PANIC_FIRST" if _panics else &"HEAR_FIRST") if _pack.is_empty() else &"PACK_FIRST")) + i * apart
			view.marks.hits.meet(line[i], _hears[line[i]], view.marks.spots().get(line[i], view.model.corners[int(q["corner"])]))
			var was := RaidBoardRams.unit_of(before, line[i])
			if int(was.get("corner", -1)) >= 0 and int(was["next"]) >= 0 and int(was["next"]) != int(was["corner"]):
				_ahead[line[i]] = (view.model.corners[int(was["next"])] - view.model.corners[int(was["corner"])]).normalized()
				if was["kind"] == TRUCK:
					_backing[line[i]] = _ahead[line[i]]
		view.stage.props.arrows.written = 0.0
		if _drills():
			_sign = int(q["corner"])
			_aside = _sign_at()


## Whether the squad does it as one: the sign flashes, all halt and listen, all turn about together and march off in step.
func _drills() -> bool:
	return _t < INF and view.at_event() and not _panics and _pack.is_empty()


## Seconds after the order at which the last of them has turned about.
func turned() -> float:
	return 0.0 if _hears.is_empty() else (_hears.values().max() as float) + _turn()


## Seconds one of them takes from hearing it to going back.
func _turn() -> float:
	return _n(&"PANIC_TAKES") + _n(&"PANIC_TURN") if _panics else _n(&"TURN_ABOUT")


## So far (radians) the torch of unit `id` has swung aside `since` seconds after it heard an order in the dark: to and fro, no two alike.
func swing(id: int, since: float) -> float:
	var share := since / _n(&"PANIC_TAKES")
	if share <= 0.0 or share >= 1.0:
		return 0.0
	var way := 1.0 if RaidBoardEffects.luck(id + 23) > 0.5 else -1.0
	var swings := 0.5 if Settings.reduce_effects else _n(&"PANIC_SWINGS") * lerpf(0.85, 1.15, RaidBoardEffects.luck(id + 41))
	return way * deg_to_rad(_n(&"PANIC_FAR")) * sin(TAU * swings * share) * (1.0 - share * share * 0.5)


func facts() -> Dictionary:
	if _t == INF:
		return {}
	return {"turned": turned() - _t} if _pack.is_empty() else {"turned": turned() - _t, "settled": turned() + _n(&"RUN_STARTS") - _t}


func takes(what: StringName) -> bool:
	return what == RUNS and _panics or what == CROWD and running()


## Whether such a crowd is on the run.
func running() -> bool:
	return not _pack.is_empty() and _t < INF and _t > turned()


## How far (metres) unit `id` of the crowd has run at `t` seconds after they turned: the last to leave stumbles, and makes up for it.
func ran(id: int, t: float) -> float:
	var i := _pack.find(id)
	var since := t - (_pack.size() - 1 - i) * _n(&"RUN_APART")  # whoever is the farthest from the block has the road before it
	if since <= 0.0:
		return 0.0
	var gone := _n(&"RUN_SPEED") * (since - _n(&"RUN_STARTS") * (1.0 - exp(-since / _n(&"RUN_STARTS"))))
	return gone - (_n(&"TRIP_LOSES") * trip(since) if i == 0 else 0.0)


## How far down (0 to 1) the last one is `since` seconds after it set off.
func trip(since: float) -> float:
	return sin(PI * clampf((since - _n(&"TRIP_AFTER")) / _n(&"TRIP_TAKES"), 0.0, 1.0))


## "maker": what is in the way of the crowd of a STAMPEDE, half way down the street they cannot take.
func looks(what: String, frame: Dictionary) -> PackedVector2Array:
	if what != "maker" or not (frame["combos"] as Array).any(func(c: Dictionary) -> bool: return c["word"] == CROWDED):
		return PackedVector2Array()
	for pack in packs(view.model, frame):
		var first := RaidBoardRams.unit_of(frame, pack[0])
		return PackedVector2Array([(view.model.corners[int(first["corner"])] + view.model.corners[int(first["next"])]) * 0.5])
	return PackedVector2Array()


## "squad": the two next to the sign of FALSE ORDERS. "ahead": where the crowd will be when half its run is over.
func points(what: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	if what == "squad":
		var at := view.marks.held_at()
		for u in _squad():
			var i := view.marks.caught.find(int(u["id"]))
			if i >= 0 and i < at.size():
				out.append(at[i])
	if what == "ahead" and not _pack.is_empty():
		for id in _pack:
			out.append(_on_way(_run_way, (_file[id] as Vector2) + Vector2(_n(&"RUN_SEEN"), 0.0)))
	return out


## The camera turns so that a STAMPEDE runs across the picture, not into it.
func turns() -> int:
	var now := view.marks.coming()
	if looks("maker", now).is_empty():
		return 0
	var first := RaidBoardRams.unit_of(now, packs(view.model, now)[0][0])
	var back: Array = first.get("way_back", [])
	return across(view.model.corners[int(back[0]) if not back.is_empty() else int(first["came"])] - view.model.corners[int(first["corner"])], view.look)


## The camera turns, no further than BEHIND_MOST, so that a squad which turns about marches away from it, a little to one side.
func behind() -> float:
	var us := _squad()
	return INF if us.is_empty() else _turn_for(_way_of(us[0]))


## How far (degrees) the camera turns for those who march along `way`.
func _turn_for(way: Vector2) -> float:
	var turn := wrapf(rad_to_deg(atan2(-way.y, way.x)) - view.look.yaw_deg - view.look.low_turn, -180.0, 180.0)
	turn -= signf(turn) * _n(&"BEHIND_ASIDE")
	return clampf(turn, -_n(&"BEHIND_MOST"), _n(&"BEHIND_MOST"))


## The way unit `u` of a frame goes back, 1 long; ZERO where it has none.
func _way_of(u: Dictionary) -> Vector2:
	var back: Array = u.get("way_back", [])
	var path := view.model.path([int(u["corner"]), int(back[0]) if not back.is_empty() else int(u["came"])])
	return Vector2.ZERO if path.size() < 2 else (path[-1] - path[0]).normalized()


## How much of its back (-1: it comes at us, 1: straight away from us) one shows who marches along `way`, once the camera has turned by `turn` degrees.
func _shows_back(way: Vector2, turn: float) -> float:
	var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn + turn)
	return way.dot(Vector2(cos(yaw), -sin(yaw)))


## The two the camera looks at, of the SQUAD_OF who stand nearest to the sign of the order at hand: whose backs it sees best, as they are in the
## frame the order brings. The first is the one it turns for.
func _squad() -> Array[Dictionary]:
	var near: Array[Dictionary] = []
	var at := int(view.what().get("corner", -1))
	if at < 0:
		return near
	var now := view.marks.coming()
	for id in in_turn(view.model, now, at, view.marks.caught):
		var u := RaidBoardRams.unit_of(now, id)
		if int(u["back"]) > 0 and int(u["corner"]) >= 0 and _way_of(u) != Vector2.ZERO and near.size() < int(_n(&"SQUAD_OF")):
			near.append(u)
	var best: Array[Dictionary] = []
	var most := -INF
	for lead in near:
		var turn := _turn_for(_way_of(lead))
		var by := near.duplicate()
		by.erase(lead)
		var second: Dictionary = {}
		for u: Dictionary in by:
			if second.is_empty() or _shows_back(_way_of(u), turn) > _shows_back(_way_of(second), turn) + 0.001:
				second = u
		var much := _shows_back(_way_of(lead), turn) + (0.0 if second.is_empty() else _shows_back(_way_of(second), turn))
		if much > most + 0.001:  # as good: the nearer stays
			most = much
			best = [lead]
			if not second.is_empty():
				best.append(second)
	return best


## Where the sign of FALSE ORDERS stands, in halves of the road from the middle of the crossing (above 0: to the left in the picture): not on the
## side they march off to, and out at the kerb when they march straight away from us, or it would hide them.
func _sign_at() -> float:
	var us := _squad()
	if us.is_empty():
		return _n(&"SIGN_KERB")
	var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn + behind())
	var far := lerpf(_n(&"SIGN_KERB"), RaidBoardProps.KERB, clampf(_shows_back(_way_of(us[0]), behind()) * 2.0, 0.0, 1.0))
	return far if _way_of(us[0]).dot(Vector2(sin(yaw), cos(yaw))) >= 0.0 else -far


## To which side (1, -1) the camera turns from where it stands in the street, so that `way` runs more across the picture.
static func across(way: Vector2, look: RaidBoardLookData) -> int:
	var yaw := deg_to_rad(look.yaw_deg + look.low_turn)
	var right := Vector2(sin(yaw), cos(yaw))
	var into := Vector2(cos(yaw), -sin(yaw))
	return 1 if way.dot(right) * way.dot(into) >= 0.0 else -1


## The loop of a STAMPEDE holds the end of the jam and those who run from it: what did it and what came of it.
func loop_round(combo: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if combo["word"] != CROWDED or _pack.is_empty():
		return out
	for id in _pack:
		out.append(_on_way(_run_way, (_file[id] as Vector2) + Vector2(_n(&"RUN_LOOP"), 0.0)))
	var first := RaidBoardRams.unit_of(view.marks.frame(), _pack[0])
	var from := view.model.corners[int(first["corner"])]
	for far: float in [_n(&"JAM_SEEN") * 0.4, _n(&"JAM_SEEN")]:
		out.append(from.move_toward(looks("maker", view.marks.frame())[0], far))
	return out


func cue(q: Dictionary) -> void:
	if q.get("what", "") == "SHOVE" and not Settings.reduce_motion:
		_shove = 0.0
	if q.get("what", "") == "GLANCE" and not Settings.reduce_motion:
		_glance = 0.0
		for u: Dictionary in view.marks.frame()["units"]:  # the first of those who walk into it
			if int(u["corner"]) == int(view.what().get("corner", -1)) and u["dark"] and not u["out"] and u["kind"] != TRUCK and (_glances < 0 or int(u["id"]) < _glances):
				_glances = int(u["id"])


## Which units of frame `now` stand packed before a way that is shut to them: groups of ids, the front first; the commander in their middle. Whoever is held stays where it was caught.
func packs(m: RaidBoardModel, now: Dictionary) -> Array[Array]:
	var shut := {}
	for q: Array in now["closed_corners"]:
		shut[int(q[0])] = true
	var groups := {}
	for u: Dictionary in now["units"]:
		var n := int(u["corner"])
		var to := int(u["next"])
		if u["out"] or n < 0 or to < 0 or to == n or int(u["came"]) < 0 or int(u["came"]) == to or int(u["smash"]) >= 0 or int(u["hold"]) > 0:
			continue
		if shut.has(to) or (now["closed_streets"] as Array).any(func(q: Array) -> bool: return m.street_between(n, to) == int(q[0])):
			(groups.get_or_add(Vector2i(n, to), []) as Array).append([int(u["kind"] == "COMMANDER"), int(u["id"])])
	var keys := groups.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var out: Array[Array] = []
	for key: Vector2i in keys:
		var us: Array = groups[key]
		if us.size() < int(_n(&"PACK_LEAST")):
			continue
		us.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
		var ids: Array[int] = []
		for q: Array in us:
			if q[0] == 0:
				ids.append(q[1])
		for q: Array in us:
			if q[0] == 1:
				ids.insert(mini(2, ids.size()), q[1])
		out.append(ids)
	return out


## The packed stand nose to what is in their way, one behind another down the street they came by.
func places(spots: Dictionary, now: Dictionary) -> void:
	if view.stage.near() < 0.5:
		return
	var m := view.model
	for pack in packs(m, now):
		rows(view, pack, _file_way(RaidBoardRams.unit_of(now, pack[0]), [int(RaidBoardRams.unit_of(now, pack[0])["came"])]), now, spots)


## The way (city) the packed stand on whose first is `first`: from what is in its way over its corner and on through the corners `back`.
func _file_way(first: Dictionary, back: Array) -> PackedVector2Array:
	var n := int(first["corner"])
	var way := PencilShapes.trim(view.model.path([n, int(first["next"])]), 0.0, _n(&"PACK_NOSE"))
	way.reverse()
	way.append_array(view.model.path([n] + back).slice(1))
	return way


## Puts the units `pack` of frame `now` on `way` (city), the first at its beginning, one behind another and a little to the left and the right in
## turn, so that all their feet are in the street; one as wide as a commander keeps to the middle and has more room. Gives how far along the way each
## stands and how far aside: unit id -> Vector2.
static func rows(on: RaidBoardView, pack: Array, way: PackedVector2Array, now: Dictionary, spots: Dictionary) -> Dictionary:
	var gap := on.look.body_high * on.stage.bulk * on.look.number(&"PACK_GAP")
	var out := {}
	var gone := 0.0
	for i in pack.size():
		var wide := _is_wide(now, pack[i])
		if i > 0:
			gone += gap * (on.look.number(&"PACK_WIDE") if wide or _is_wide(now, pack[i - 1]) else 1.0)
		out[pack[i]] = Vector2(gone, 0.0 if wide else on.look.number(&"PACK_ASIDE") * (1.0 if i % 2 == 0 else -1.0))
		spots[pack[i]] = _on_way(way, out[pack[i]])
	return out


## The place on `way` `q.x` along it and `q.y` aside.
static func _on_way(way: PackedVector2Array, q: Vector2) -> Vector2:
	return RaidBoardMarks.along(way, q.x) + _heads(way, q.x).orthogonal() * q.y


static func _heads(way: PackedVector2Array, far: float) -> Vector2:
	return (RaidBoardMarks.along(way, far + 4.0) - RaidBoardMarks.along(way, maxf(0.0, far - 4.0))).normalized()


static func _is_wide(now: Dictionary, id: int) -> bool:
	return RaidBoardRams.unit_of(now, id)["kind"] in ["COMMANDER", TRUCK]


func advance(delta: float) -> void:
	var lit := move_toward(_roofs, 1.0 if view.stage.near() > 0.0 and (_roofs > 0.0 or not _pack.is_empty()) else 0.0, delta / _n(&"ROOFS_TAKE"))
	if lit != _roofs:
		_roofs = lit
		view.stage.light_roofs(lit)
	_shove += delta
	_glance += delta
	if _t == INF:
		return
	_t += delta
	var first: float = _hears.values().min()
	if _sign >= 0:
		_signals(first)
	if not _pack.is_empty() and view.at_event():
		_break_loose()
	view.stage.props.arrows.written = _n(&"ARROWS_LONG") * clampf((_t - first - (0.0 if _sign >= 0 else _turn() - _n(&"TURN_ABOUT") * 0.5)) / _n(&"ARROWS_WRITE"), 0.0, 1.0)  # the sign writes them while they turn
	if _t > turned() + _n(&"ARROWS_WRITE") + (RaidBoardMarks.CREEP / _n(&"WALK_OFF") if _pack.is_empty() else _n(&"RUN_TAKES")):
		finishes()


func finishes() -> void:
	_rest()
	view.stage.props.arrows.written = INF


## The sign gives its order in light: once it stands it flashes, and glows on until they turn.
func _signals(until: float) -> void:
	var since := _t - _n(&"SIGN_AFTER")
	if since >= 0.0 and not _signalled:
		_signalled = true
		var at := view.stage.props.sign_at("ORDERS%d" % _sign)
		if at != Vector3.INF:
			view.stage.props.debris.flash(at, _n(&"SIGN_FLASH"), view.look.orders)
	var lit := 0.0 if since < 0.0 else exp(-since * _n(&"SIGN_FALLS")) + 0.35 * (1.0 - smoothstep(until, until + 1.0, _t))
	view.stage.props.told["ORDERS%d" % _sign] = {"big": _n(&"SIGN_BIG"), "kerb": _aside, "flash": clampf(lit * 0.8, 0.0, 1.0)}


## Unit `id` in the drill: it stands the way it went and listens, turns about with the others, and is off.
func _drill(id: int, q: Dictionary) -> void:
	var heard := _t - float(_hears[id])
	var turn := _n(&"TURN_ABOUT")
	q["aims"] = true
	if heard < 0.0:
		q["does"] = "LISTENS"
		q["from"] = view.model.corners[_sign]
		q["since"] = _t - _n(&"LISTENS_LATE") * RaidBoardEffects.luck(id + 13)
		return
	q["in_step"] = true
	if heard < turn * 1.4:
		q["does"] = "ABOUT"
		q["since"] = heard * _n(&"ABOUT_FAST")
	if _ahead.has(id) and (q["look"] as Vector2) != Vector2.ZERO:
		var was: float = (_ahead[id] as Vector2).angle()
		var goes := wrapf((q["look"] as Vector2).angle() - was, -PI, PI)
		if absf(goes) > PI * 0.8:  # all of them over the same shoulder
			goes = fposmod(goes, TAU)
		q["look"] = Vector2.from_angle(was + goes * smoothstep(0.0, 1.0, heard / turn))


## Those whom the order that is about to go out will reach stand the way they went, not turned to us: their turn has to be seen.
func _awaits(units: Dictionary) -> void:
	for u: Dictionary in view.marks.coming().get("units", []):
		var id := int(u["id"])
		if int(u["back"]) > 0 and units.has(id) and int(units[id]["unit"]["back"]) == 0 and not u["dark"]:
			units[id]["aims"] = true


## The lamps of what was in their way are behind them, and at the corner the street bursts as they break loose.
func _break_loose() -> void:
	var from := view.stage.props.world(_run_way[0], _n(&"LOOSE_HIGH"))
	var strong := smoothstep(0.0, turned(), _t) * smoothstep(0.0, 0.5, view.stage.near())
	view.stage.figures.glow_at = Vector4(from.x, from.y, from.z, _n(&"LOOSE_REACH") * view.look.metre)
	view.stage.figures.glow_color = view.look.lamp.srgb_to_linear() * _n(&"LOOSE_LIGHT") * strong
	var gone := maxf(0.0, _t - turned())  # they run out of it
	var corner := view.stage.props.world(view.marks.spots().get(_pack[0], _run_way[0]))
	view.stage.lamps[&"loose"] = Vector4(corner.x, corner.z, _n(&"LOOSE_STREET") * view.look.metre, _n(&"LOOSE_STRONG") * strong * lerpf(1.0, 0.6, smoothstep(0.2, 1.2, gone)))
	if _burst or _t < turned() + _n(&"RUN_STARTS") * 0.5:
		return
	_burst = true
	var debris := view.stage.props.debris
	var at := view.stage.props.world(view.marks.spots().get(_pack[0], _run_way[0]))
	var way := (_run_way[1] - _run_way[0]).normalized()
	debris.flash(at, _n(&"LOOSE_FLASH"), view.look.lamp)
	debris.dust(at, _n(&"LOOSE_DUST"))
	debris.throw(at, int(_n(&"LOOSE_LITTER")), "RAM", Vector3(way.x, 0.0, way.y))


## They stand as they stood until they hear it; nobody spins on the spot; a truck cannot turn there, it backs away.
func stands(units: Dictionary, _delta: float) -> void:
	_meet(units)
	if _t == INF and view.at_event() and view.stage.near() > 0.5 and not Settings.reduce_motion:
		_awaits(units)
	for id: int in _backing:
		if units.has(id):
			units[id]["look"] = _backing[id]
	for pack in packs(view.model, view.marks.frame()) if view.stage.near() >= 0.5 else [] as Array[Array]:
		for id: int in pack:
			if units.has(id):
				units[id]["packed"] = true
		if _shove < INF:
			_press(units, pack)
	if view.marks.walk_left() > 0.0:
		for id: int in _ran + _pack:
			if units.has(id):
				units[id]["packed"] = true
	if _glance < _n(&"GLANCE_TAKES") and units.has(_glances):
		units[_glances]["torch"] = (units[_glances]["look"] as Vector2).rotated(deg_to_rad(_n(&"GLANCE_FAR")) * sin(PI * _glance / _n(&"GLANCE_TAKES")))
	for id: int in _hears:
		view.stage.figures.knocks.erase(id)
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		var spot: Vector2 = view.marks.spots().get(id, q["at"])
		var since := _t - float(_hears[id]) - _turn()
		if _pack.has(id):
			_flees(id, q, spot)
		else:
			q["at"] = spot + ((q["at"] as Vector2) - spot).limit_length(maxf(0.0, since) * _n(&"WALK_OFF"))
		if _ahead.has(id) and _t < float(_hears[id]) and not q.has("presses"):
			q["look"] = _ahead[id]
		if _drills():
			_drill(id, q)
		var heard := _t - float(_hears[id])
		if _panics and heard < _n(&"PANIC_TAKES") and _ahead.has(id):  # the light first, the body after it
			q["torch"] = (_ahead[id] as Vector2).rotated(swing(id, heard)) * lerpf(1.0, _n(&"PANIC_SHORT"), sin(PI * clampf(heard / _n(&"PANIC_TAKES"), 0.0, 1.0)))  # drawn in, so that not all of them cross on one spot
			if q["unit"]["kind"] != TRUCK:
				q["look"] = (_ahead[id] as Vector2).rotated(swing(id, heard - _n(&"PANIC_LATE")))
				q["at"] += (q["look"] as Vector2) * _n(&"PANIC_STUMBLE") * maxf(0.0, sin(PI * heard / _n(&"PANIC_TAKES"))) if heard > 0.0 else Vector2.ZERO


## The packed lean on what is in their way and shove at it in waves, until they hear the order.
func _press(units: Dictionary, pack: Array) -> void:
	var u := RaidBoardRams.unit_of(view.marks.frame(), pack[0])
	var way := view.model.path([int(u["corner"]), int(u["next"])])
	if way.size() < 2:
		return
	var ahead := (way[1] - way[0]).normalized()
	for i in pack.size():
		var id: int = pack[i]
		if not units.has(id) or (_t < INF and _t >= float(_hears.get(id, INF))):
			continue
		var push := maxf(0.0, sin(TAU * (_shove / _n(&"SHOVE_TAKES") - i * 0.13)))
		units[id]["at"] += ahead * _n(&"SHOVE_FAR") * push * (0.6 if units[id]["unit"]["kind"] == "COMMANDER" else 1.0)  # as wide as the street
		units[id]["look"] = ahead
		units[id]["presses"] = true
		if units[id]["unit"]["kind"] != "COMMANDER":
			units[id]["pose"] = {"turn": Vector3(0.22 + 0.2 * push, 0.0, 0.0)}


## Unit `id` of the crowd runs down the street, its feet between the houses; behind the commander the dust and the litter fly.
func _flees(id: int, q: Dictionary, spot: Vector2) -> void:
	var t := _t - turned()
	var gone := ran(id, t)
	if gone <= 0.0:
		view.marks.crept_to(id, Vector2.ZERO)
		q["at"] = spot
		return
	var place: Vector2 = _file[id]
	var at := _on_way(_run_way, Vector2(place.x + gone, place.y + _n(&"JOSTLE_FAR") * (0.45 if q["unit"]["kind"] == "COMMANDER" else 1.0) * sin(t * _n(&"JOSTLE_FAST") + id * 2.4)))
	q["at"] = at
	q["look"] = _heads(_run_way, place.x + gone)
	q["runs"] = 1.0
	view.marks.crept_to(id, at - spot)
	var i := _pack.find(id)
	var beat := t * _n(&"JOSTLE_FAST") + i * PI
	var shoves := pow(maxf(0.0, sin(beat)), 3.0)  # shoulder against shoulder, by turns
	if q["unit"]["kind"] != "COMMANDER":
		q["pose"] = {"turn": Vector3(_n(&"RUN_STOOP"), 0.35 * sin(beat * 0.5), (0.3 if i % 2 == 0 else -0.3) * shoves), "gun": Vector3(-0.35 * sin(beat), 0.2, 0.0), "shield": 0.45 * shoves, "head": Vector3(-0.3, 0.5 * sin(beat * 0.5 + i), 0.0)}
	else:
		q["pose"] = {"turn": Vector3(0.12, 0.0, 0.16 * sin(beat * 0.6))}
	if _pack[0] == id:
		var down := trip(t - (_pack.size() - 1) * _n(&"RUN_APART"))
		if down > 0.0:
			q["pose"] = {"hip": Vector3(0.0, -0.3, 0.12) * down, "turn": Vector3(0.75, 0.0, 0.25) * down}
	var big: bool = q["unit"]["kind"] == "COMMANDER"
	var steps := floori(gone / _n(&"WAKE_EVERY"))
	if steps > int(_stride.get(id, 0)):
		_stride[id] = steps
		var on := Vector3(at.x, 0.0, at.y) * view.look.metre
		view.stage.props.debris.dust(on, _n(&"WAKE_BIG") if big else _n(&"WAKE"))
		if big:
			var way: Vector2 = q["look"]
			view.stage.props.debris.throw(on, int(_n(&"LITTER")), "RAM", Vector3(-way.x, 0.0, -way.y))


## Whoever those who run meet on this step turns at the touch, not before: a puff of dust, and it is one of them.
func _meet(units: Dictionary) -> void:
	if _touch.is_empty():
		return
	var frame := view.marks.frame()
	for id: int in _touch.keys():
		var met := not units.has(id) or view.marks._walked >= 1.0
		for other: int in units:
			if not met and not _touch.has(other) and int(RaidBoardRams.unit_of(frame, other).get("back", 0)) > 0:
				met = (units[other]["at"] as Vector2).distance_to(units[id]["at"]) < _n(&"TOUCH")
		if met:
			_touch.erase(id)
			if units.has(id):
				var at: Vector2 = units[id]["at"]
				view.stage.props.debris.dust(Vector3(at.x, 0.0, at.y) * view.look.metre, _n(&"TOUCH_DUST"))


## On the map its white tick swings round as it hears it.
func symbol(u: Dictionary) -> Dictionary:
	var id := int(u["id"])
	if _touch.has(id):
		return {"waits": true}
	if not _hears.has(id) or not _ahead.has(id):
		return {}
	var share := smoothstep(0.0, 1.0, (_t - float(_hears[id])) / _n(&"TURN_ABOUT"))
	if share >= 1.0:
		return {}
	var at := view.model.corners[int(u["corner"])]
	var was := (view.stage.pixel(at + (_ahead[id] as Vector2) * 10.0) - view.stage.pixel(at)).angle()
	return {"tick": Vector2.from_angle(was + PI * share)}
