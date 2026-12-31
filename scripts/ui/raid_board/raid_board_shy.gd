class_name RaidBoardShy
extends RaidBoardPart
## Package 4 of the raid board, CAR FIRE with somebody before it: it holds nobody, it shuts its corner. Those whose next corner it is come up the street, stop as
## it goes up, shield themselves and back off, their faces to it. Is nobody on the way there, the camera stays on the map (RaidBoardEvent asks `who`).
## Its numbers are in content/config/raid_shots/hold.tres. View only.

const KIND := &"FIRE"

var _us: Array[int] = []  # who comes, the nearest first
var _way := PackedVector2Array()  # the street from the fire to them (city)
var _more := 0.0  # metres they still are behind their places
var _t := INF  # seconds since it went up; INF: it has not


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_rest()


func _rest() -> void:
	if _t != INF:
		view.stage.figures.glow_at = Vector4.ZERO
	_us.clear()
	_way = PackedVector2Array()
	_t = INF


## The units (ids) of frame `f` that stand one street before corner `n` and go there next, free to go: one street's, by their ids, no more than `most`.
static func who(model: RaidBoardModel, f: Dictionary, n: int, most: int) -> Array[int]:
	var out: Array[int] = []
	var from := -1
	var units: Array = (f.get("units", []) as Array).filter(func(u: Dictionary) -> bool:
		return not u["out"] and int(u["corner"]) >= 0 and int(u["next"]) == n and int(u["hold"]) == 0 and int(u["back"]) == 0 and model.street_between(int(u["corner"]), n) >= 0)
	units.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	for u: Dictionary in units:
		if from < 0:
			from = int(u["corner"])
		if int(u["corner"]) == from and out.size() < most:
			out.append(int(u["id"]))
	return out


func enter(phase: StringName, frame: Dictionary, jump: bool) -> void:
	_rest()
	var q := view.what()
	if phase != EVENT or jump or q.get("what", &"") != RaidBoardEvent.TRAP or q["name"] != KIND:
		return
	var n := int(q["trap"])
	_us = who(view.model, frame, n, int(_n(&"SHY_MOST")))
	if _us.is_empty():
		return
	_way = view.model.path([n, int(RaidBoardRams.unit_of(frame, _us[0])["corner"])])
	_more = _n(&"SHY_WALKS")


## Where they stand before it, seen from close.
func places(spots: Dictionary, _now: Dictionary) -> void:
	if _us.is_empty() or view.stage.near() < 0.5:
		return
	var line := _street()
	for i in _us.size():  # one before, the others two by two behind it
		var far := ceili(i * 0.5) * _n(&"SHY_GAP")
		var at := RaidBoardMarks.along(line, far)
		var aside := (RaidBoardMarks.along(line, far + 4.0) - at).normalized().orthogonal() * _n(&"SHY_ASIDE")
		spots[_us[i]] = at + aside * (0.0 if i == 0 else (1.0 if i % 2 == 0 else -1.0))


func _street() -> PackedVector2Array:
	return PencilShapes.trim(_way, _n(&"SHY_FROM"), PencilShapes.length_of(_way))


## The camera takes them in with the fire.
func looks(what: String, _frame: Dictionary) -> PackedVector2Array:
	if what != "victim" or _us.is_empty():
		return PackedVector2Array()
	var line := _street()
	return PackedVector2Array([line[0], RaidBoardMarks.along(line, _n(&"SHY_DEEP"))])


func shown(_before: Dictionary, _now: Dictionary, jump: bool) -> void:
	if jump or not view.at_event():
		_rest()
	elif not _us.is_empty():
		_t = 0.0


func finishes() -> void:
	_rest()


func advance(delta: float) -> void:
	if _us.is_empty():
		return
	_t += delta
	if _t == INF:
		_more = maxf(0.0, _more - _n(&"SHY_FAST") * delta)
		return
	var at := view.stage.props.world(_way[0], _n(&"SHY_LIT_HIGH"))  # its light is on them
	view.stage.figures.glow_at = Vector4(at.x, at.y, at.z, _n(&"SHY_LIT_FAR") * view.look.metre)
	view.stage.figures.glow_color = view.look.fire.srgb_to_linear() * _n(&"SHY_LIT") * smoothstep(0.0, _n(&"SHY_STARTS"), _t)


func stands(units: Dictionary, _delta: float) -> void:
	if _us.is_empty() or view.stage.near() < 0.5:
		return
	for i in _us.size():
		var id := _us[i]
		if not units.has(id) or not view.marks.spots().has(id):
			continue
		var q: Dictionary = units[id]
		var spot: Vector2 = view.marks.spots()[id]
		var off := (spot - _way[0]).normalized()
		var since := _t - i * _n(&"SHY_APART") if _t != INF else -1.0
		var backs := smoothstep(_n(&"SHY_STANDS"), _n(&"SHY_STANDS") + _n(&"SHY_TAKES"), since)
		q["at"] = spot + off * (_more + _n(&"SHY_BACK") * backs)
		q["look"] = -off
		q["aims"] = true
		if since < 0.0:
			continue
		var up := smoothstep(0.0, _n(&"SHY_STARTS"), since)
		var side := 1.0 if i % 2 == 0 else -1.0
		var sways := 0.0 if Settings.reduce_effects else sin(TAU * since / _n(&"SHY_SWAYS") + id * 2.1)
		if q["unit"]["kind"] == "SCOUT":  # low, away from it, a front leg up before its eyes
			q["pose"] = {"away": 0.24 * up, "lean": (0.2 + 0.03 * sways) * up, "hip": Vector3(0.0, 0.05, 0.0) * up, "lead": Vector3(-0.12, 0.42 + 0.05 * sways, 0.1) * up, "head": Vector3(0.0, 0.3 * sways, 0.0) * up}
		else:  # an arm before the face, the gun down, turned aside
			q["pose"] = {"shield": up, "lean": 0.22 * up, "away": 0.07 * up, "hip": Vector3(0.0, -0.08, 0.0) * up, "turn": Vector3(0.06, side * 0.35 + 0.05 * sways, 0.0) * up, "gun": Vector3(0.45, -0.5, 0.0) * up, "head": Vector3(0.15, side * 0.3, 0.0) * up}
