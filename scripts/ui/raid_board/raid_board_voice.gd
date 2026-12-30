class_name RaidBoardVoice
extends RaidBoardPart
## Package 5 of the raid board, our voice in their helmets: whoever FALSE ORDERS reach stops, hears it, and turns about, one after another, the
## nearest to the trap first; their arrows write themselves on the road from their feet, and they walk off along them. Its lists and times are in
## content/config/raid_shots/voice.tres. View only.

const ORDERS := "ORDERS"
const TRUCK := "TRUCK"

var _t := INF  # seconds since the order went out; INF: all of it has happened
var _hears: Dictionary = {}  # unit id -> seconds after that at which it hears it
var _ahead: Dictionary = {}  # unit id -> the way (city) it was going
var _before: Dictionary = {}


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_rest()


func _rest() -> void:
	_t = INF
	_hears.clear()
	_ahead.clear()
	_before = {}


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
	view.stage.props.arrows.written = INF
	if jump or before.is_empty() or Settings.reduce_motion:
		return
	for q in RaidBoardHits.between(before, now):
		if q["kind"] != ORDERS or (q["us"] as Array).is_empty():
			continue
		_t = 0.0
		_before = before
		var line := in_turn(view.model, now, int(q["corner"]), q["us"])
		var apart := minf(_n(&"HEAR_APART"), _n(&"HEAR_ALL") / maxi(1, line.size()))
		for i in line.size():
			_hears[line[i]] = _n(&"HEAR_FIRST" if view.at_event() else &"HEAR_MAP") + i * apart
			view.marks.hits.meet(line[i], _hears[line[i]], view.marks.spots().get(line[i], view.model.corners[int(q["corner"])]))
			var was := RaidBoardRams.unit_of(before, line[i])
			if int(was.get("corner", -1)) >= 0 and int(was["next"]) >= 0 and int(was["next"]) != int(was["corner"]):
				_ahead[line[i]] = (view.model.corners[int(was["next"])] - view.model.corners[int(was["corner"])]).normalized()
		view.stage.props.arrows.written = 0.0


## Seconds after the order at which the last of them has turned about.
func turned() -> float:
	return 0.0 if _hears.is_empty() else (_hears.values().max() as float) + _n(&"TURN_ABOUT")


func facts() -> Dictionary:
	return {} if _t == INF else {"turned": turned() - _t}


func advance(delta: float) -> void:
	if _t == INF:
		return
	_t += delta
	var first: float = _hears.values().min()
	view.stage.props.arrows.written = _n(&"ARROWS_LONG") * clampf((_t - first - _n(&"TURN_ABOUT") * 0.5) / _n(&"ARROWS_WRITE"), 0.0, 1.0)
	if _t > turned() + _n(&"ARROWS_WRITE") + RaidBoardMarks.CREEP / _n(&"WALK_OFF"):
		finishes()


func finishes() -> void:
	_rest()
	view.stage.props.arrows.written = INF


## They stand as they stood until they hear it; nobody spins on the spot; a truck cannot turn there, it backs away.
func stands(units: Dictionary, _delta: float) -> void:
	for id: int in _hears:
		view.stage.figures.knocks.erase(id)
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		var spot: Vector2 = view.marks.spots().get(id, q["at"])
		var since := _t - float(_hears[id]) - _n(&"TURN_ABOUT")
		q["at"] = spot + ((q["at"] as Vector2) - spot).limit_length(maxf(0.0, since) * _n(&"WALK_OFF"))
		if _ahead.has(id) and (_t < float(_hears[id]) or q["unit"]["kind"] == TRUCK):
			q["look"] = _ahead[id]


## On the map its white tick swings round as it hears it.
func symbol(u: Dictionary) -> Dictionary:
	var id := int(u["id"])
	if not _hears.has(id) or not _ahead.has(id):
		return {}
	var share := smoothstep(0.0, 1.0, (_t - float(_hears[id])) / _n(&"TURN_ABOUT"))
	if share >= 1.0:
		return {}
	var at := view.model.corners[int(u["corner"])]
	var was := (view.stage.pixel(at + (_ahead[id] as Vector2) * 10.0) - view.stage.pixel(at)).angle()
	return {"tick": Vector2.from_angle(was + PI * share)}
