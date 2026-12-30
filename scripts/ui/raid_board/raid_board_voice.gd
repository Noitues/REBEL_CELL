class_name RaidBoardVoice
extends RaidBoardPart
## Package 5 of the raid board, our voice in their helmets: whoever FALSE ORDERS reach stops, hears it, and turns about, one after another, the
## nearest to the trap first; their arrows write themselves on the road from their feet, and they walk off along them. Its lists and times are in
## content/config/raid_shots/voice.tres. View only.

const ORDERS := "ORDERS"
const TRUCK := "TRUCK"
const PANIC := "BLIND PANIC"

var _t := INF  # seconds since the order went out; INF: all of it has happened
var _hears: Dictionary = {}  # unit id -> seconds after that at which it hears it
var _ahead: Dictionary = {}  # unit id -> the way (city) it was going
var _backing: Dictionary = {}  # of the trucks among them, until the next frame: they back away and never turn in the street
var _pack: Array[int] = []  # who of them stood packed before a way that is shut, the front first
var _back := Vector2.ZERO  # where such a crowd runs
var _shove := INF  # seconds since the one in front shoved at what is in its way
var _panics := false  # it is dark where they are: they do not know where it comes from
var _glances := -1  # whose torch swings aside before the order, and since when
var _glance := INF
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
	_shove = INF
	_panics = false
	_glances = -1
	_glance = INF
	_touch.clear()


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
		for pack in packs(view.model, now):
			if pack.all(func(id: int) -> bool: return line.has(id)) and _pack.is_empty():
				_pack = pack
				_back = _way_of(RaidBoardRams.unit_of(now, pack[0]))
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
	return {"turned": turned() - _t} if _pack.is_empty() else {"turned": turned() - _t, "settled": turned() + _n(&"SURGE_TAKES") - _t}


func takes(what: StringName) -> bool:
	return what == RUNS and _panics


func cue(q: Dictionary) -> void:
	if q.get("what", "") == "SHOVE" and not Settings.reduce_motion:
		_shove = 0.0
	if q.get("what", "") == "GLANCE" and not Settings.reduce_motion:
		_glance = 0.0
		for u: Dictionary in view.marks.frame()["units"]:  # the first of those who walk into it
			if int(u["corner"]) == int(view.what().get("corner", -1)) and u["dark"] and not u["out"] and u["kind"] != TRUCK and (_glances < 0 or int(u["id"]) < _glances):
				_glances = int(u["id"])


## Which units of frame `now` stand packed before a way that is shut to them: groups of ids, the front first; the commander in their middle.
func packs(m: RaidBoardModel, now: Dictionary) -> Array[Array]:
	var shut := {}
	for q: Array in now["closed_corners"]:
		shut[int(q[0])] = true
	var groups := {}
	for u: Dictionary in now["units"]:
		var n := int(u["corner"])
		var to := int(u["next"])
		if u["out"] or n < 0 or to < 0 or to == n or int(u["came"]) < 0 or int(u["came"]) == to or int(u["smash"]) >= 0:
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


## The packed stand nose to what is in their way, two abreast, along the way they came by; one as wide as a commander has a row to itself.
func places(spots: Dictionary, now: Dictionary) -> void:
	if view.stage.near() < 0.5:
		return
	var m := view.model
	for pack in packs(m, now):
		var first := RaidBoardRams.unit_of(now, pack[0])
		var n := int(first["corner"])
		var ahead := m.path([n, int(first["next"])])
		var way := PencilShapes.trim(ahead, 0.0, _n(&"PACK_NOSE"))
		way.reverse()
		way.append_array(m.path([n, int(first["came"])]).slice(1))
		rows(view, pack, way, now, spots)


## Puts the units `pack` of frame `now` on `way` (city), the first at its beginning, two abreast; one as wide as a commander has a row to itself.
static func rows(on: RaidBoardView, pack: Array, way: PackedVector2Array, now: Dictionary, spots: Dictionary) -> void:
	var gap := on.look.body_high * on.stage.bulk * on.look.number(&"PACK_GAP")
	var gone := 0.0
	var i := 0
	while i < pack.size():
		var alone: bool = _is_wide(now, pack[i]) or i + 1 >= pack.size() or _is_wide(now, pack[i + 1])
		var row := pack.slice(i, i + (1 if alone else 2))
		gone += gap * 0.25 if _is_wide(now, pack[i]) else 0.0
		var at := RaidBoardMarks.along(way, gone)
		var aside := (RaidBoardMarks.along(way, gone + 1.0) - RaidBoardMarks.along(way, maxf(0.0, gone - 1.0))).normalized().orthogonal()
		for k in row.size():
			spots[row[k]] = at + aside * gap * (0.0 if alone else k - 0.5)
		gone += gap * (1.25 if _is_wide(now, pack[i]) else 1.0)
		i += row.size()


static func _is_wide(now: Dictionary, id: int) -> bool:
	return RaidBoardRams.unit_of(now, id)["kind"] in ["COMMANDER", TRUCK]


## The way (city) unit `u` runs that was sent back.
func _way_of(u: Dictionary) -> Vector2:
	var back: Array = u.get("way_back", [])
	var to := int(back[0]) if not back.is_empty() else int(u["came"])
	var way := view.model.path([int(u["corner"]), to])
	return (RaidBoardMarks.along(way, 20.0) - way[0]).normalized() if way.size() > 1 else Vector2.ZERO


func advance(delta: float) -> void:
	_shove += delta
	_glance += delta
	if _t == INF:
		return
	_t += delta
	var first: float = _hears.values().min()
	view.stage.props.arrows.written = _n(&"ARROWS_LONG") * clampf((_t - first - _turn() + _n(&"TURN_ABOUT") * 0.5) / _n(&"ARROWS_WRITE"), 0.0, 1.0)
	if _t > turned() + _n(&"ARROWS_WRITE") + (RaidBoardMarks.CREEP / _n(&"WALK_OFF") if _pack.is_empty() else _n(&"SURGE_TAKES") + _n(&"JOSTLES")):
		finishes()


func finishes() -> void:
	_rest()
	view.stage.props.arrows.written = INF


## They stand as they stood until they hear it; nobody spins on the spot; a truck cannot turn there, it backs away.
func stands(units: Dictionary, _delta: float) -> void:
	_meet(units)
	for id: int in _backing:
		if units.has(id):
			units[id]["look"] = _backing[id]
	for pack in packs(view.model, view.marks.frame()) if view.stage.near() >= 0.5 else [] as Array[Array]:
		for id: int in pack:
			if units.has(id):
				units[id]["packed"] = true
		if _shove < _n(&"SHOVE_TAKES") and _t == INF:
			var u := RaidBoardRams.unit_of(view.marks.frame(), pack[0])
			var way := view.model.path([int(u["corner"]), int(u["next"])])
			if units.has(pack[0]) and way.size() > 1:
				units[pack[0]]["at"] += (way[1] - way[0]).normalized() * _n(&"SHOVE_FAR") * sin(PI * _shove / _n(&"SHOVE_TAKES"))
	if _glance < _n(&"GLANCE_TAKES") and units.has(_glances):
		units[_glances]["torch"] = (units[_glances]["look"] as Vector2).rotated(deg_to_rad(_n(&"GLANCE_FAR")) * sin(PI * _glance / _n(&"GLANCE_TAKES")))
	for id: int in _hears:
		view.stage.figures.knocks.erase(id)
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		var spot: Vector2 = view.marks.spots().get(id, q["at"])
		var since := _t - float(_hears[id]) - _turn()
		if _pack.has(id):  # all of them at once, once the last has turned
			var share := clampf((_t - turned()) / _n(&"SURGE_TAKES"), 0.0, 1.0)
			var by := _back * _n(&"SURGE_FAR") * share + (_back.rotated(id * 2.4) * _n(&"JOSTLE_FAR") * sin((_t - turned()) * _n(&"JOSTLE_FAST") + id) if share >= 1.0 else Vector2.ZERO)
			q["at"] = spot + by
			view.marks.crept_to(id, by)
			if share > 0.0:
				q["look"] = _back
		else:
			q["at"] = spot + ((q["at"] as Vector2) - spot).limit_length(maxf(0.0, since) * _n(&"WALK_OFF"))
		if _ahead.has(id) and _t < float(_hears[id]):
			q["look"] = _ahead[id]
		var heard := _t - float(_hears[id])
		if _panics and heard < _n(&"PANIC_TAKES") and _ahead.has(id):  # the light first, the body after it
			q["torch"] = (_ahead[id] as Vector2).rotated(swing(id, heard))
			if q["unit"]["kind"] != TRUCK:
				q["look"] = (_ahead[id] as Vector2).rotated(swing(id, heard - _n(&"PANIC_LATE")))
				q["at"] += (q["look"] as Vector2) * _n(&"PANIC_STUMBLE") * maxf(0.0, sin(PI * heard / _n(&"PANIC_TAKES"))) if heard > 0.0 else Vector2.ZERO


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
