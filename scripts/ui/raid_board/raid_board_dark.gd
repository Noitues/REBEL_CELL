class_name RaidBoardDark
extends RaidBoardPart
## Package 5 of the raid board, BLACKOUT: the dark comes from the trap's side, block after block, and takes the lamp over the units last; for a
## moment there are only their symbols; then their torches click on, one after another, and one of them feels its way a step. Its lists and times
## are in content/config/raid_shots/voice.tres. View only.

const DARK := "DARK"
## A spot is black this far inside its edge (shares of it, raid_board.gdshaderinc).
const EDGE := 1.3
## A torch flickers so often as it clicks on.
const FLICKS := 1.5
const SPARKS := 16

var _t := INF  # seconds since the trap was sprung; INF: all of it has happened
var _corner := -1
var _far := 0.0  # metres the dark runs until it is over the units
var _whole := 0.0  # and in all
var _takes := 0.0  # in how many seconds it is over them
var _torches: Dictionary = {}  # unit id -> seconds after the spring at which its torch comes on
var _feels := -1  # who takes a step


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_rest()


func _rest() -> void:
	_t = INF
	_torches.clear()
	_feels = -1
	if _corner >= 0:
		_box(0.0)
		view.stage.props.dark_done(_corner)
	_corner = -1


func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_rest()
	if jump or before.is_empty() or Settings.reduce_motion:
		return
	for q in RaidBoardHits.between(before, now):
		if q["kind"] != DARK:
			continue
		_t = 0.0
		_corner = int(q["corner"])
		var line := RaidBoardVoice.in_turn(view.model, now, _corner, q["us"])
		_whole = view.look.effect_radius
		for z: Dictionary in now["dark"]:
			if int(z["at"]) == _corner:
				_whole = view.stage.reach_of(z)
		_far = _whole
		if not line.is_empty():
			_far = minf(_whole, maxf(_n(&"DARK_RUNS"), view.model.corners[_corner].distance_to(view.model.corners[int(RaidBoardRams.unit_of(now, line[0])["corner"])]) * EDGE + view.look.road_half))
			_feels = line[0]
		_takes = _n(&"DARK_COMES" if view.at_event() else &"DARK_MAP")
		for i in line.size():
			var on := view.model.corners[int(RaidBoardRams.unit_of(now, line[i])["corner"])]
			var there := _takes * clampf(on.distance_to(view.model.corners[_corner]) * EDGE / maxf(_far, 1.0), 1.0 / _n(&"DARK_STEPS"), 1.0) if not view.at_event() else _takes
			view.marks.hits.meet(line[i], there, view.marks.spots().get(line[i], on))
			_torches[line[i]] = _takes + _n(&"BLACK") + minf(_n(&"TORCH_APART"), _n(&"TORCH_ALL") / line.size()) * i
		_tell()
		if view.at_event():
			var at := view.stage.props.sign_at("DARK%d" % _corner)
			view.stage.props.debris.sparks(at if at != Vector3.INF else view.stage.props.world(view.model.corners[_corner]), SPARKS, Vector3.ZERO)


## The power box at the trap's corner is large as long as it is about it, and white in the moment it blows.
func _box(white: float) -> void:
	view.stage.props.told["DARK%d" % _corner] = {"big": _n(&"BOX_BIG"), "kerb": _n(&"BOX_KERB"), "flash": white}


## How far (metres) the dark has run: in steps, house after house, then on to its edge.
func run(t: float) -> float:
	var steps := _n(&"DARK_STEPS")
	if t < _takes:
		return _far * floorf(t / _takes * steps) / steps
	return minf(_whole, _far + (_whole - _far) * (t - _takes) / _n(&"DARK_ON"))


func _tell() -> void:
	view.stage.props.dark_told[_corner] = run(_t)


func facts() -> Dictionary:
	return {} if _t == INF else {"settled": _takes + _n(&"BLACK") - _t}


func advance(delta: float) -> void:
	if _t == INF:
		return
	_t += delta
	_tell()
	_box(1.0 - smoothstep(0.0, _n(&"BOX_WHITE"), _t))
	if _t > _ends():
		_rest()


func _ends() -> float:
	return _takes + maxf(_n(&"DARK_ON"), _n(&"BLACK") + _n(&"TORCH_ALL") + _n(&"FEEL_AFTER") + _n(&"FEEL_TAKES") * 2.0 + _n(&"FEEL_STAYS"))


func finishes() -> void:
	_rest()


## No torch before it is dark; then they flicker on. The nearest to the trap feels its way: a step, and back, for the rules have not moved it.
func stands(units: Dictionary, _delta: float) -> void:
	for id: int in _torches:
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		var since := _t - float(_torches[id])
		var way: Vector2 = q["look"]
		if _t < _takes:
			var u: Dictionary = (q["unit"] as Dictionary).duplicate()
			u["dark"] = false
			q["unit"] = u
		elif since < 0.0 or (since < _n(&"TORCH_ON") and fmod(since / _n(&"TORCH_ON") * FLICKS, 1.0) > 0.5):
			q["look"] = Vector2.ZERO  # it looks where it looked, and has no light
		if id == _feels:
			var t := since - _n(&"FEEL_AFTER")
			var takes := _n(&"FEEL_TAKES")
			q["at"] += way * view.look.body_high * view.stage.bulk * _n(&"FEEL_FAR") * (smoothstep(0.0, takes, t) - smoothstep(0.0, takes, t - takes - _n(&"FEEL_STAYS")))
