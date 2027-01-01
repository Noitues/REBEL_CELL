class_name RaidBoardDark
extends RaidBoardPart
## Package 5 of the raid board, BLACKOUT: the dark comes from the trap's side, block after block, and takes the lamp over the units last; for a
## moment there are only their symbols; then their torches click on, one after another, and one of them feels its way a step. From close it is about
## one of them (`subject`): the power box blows before its face, and later its torch swings into our eyes. Its lists and times are in content/config/raid_shots/voice.tres. View only.

const STROKES := 9
const DARK := "DARK"
## Who has a face, an arm to hold before it and a lamp on its head.
const FACED := "TROOPER"
## Where its lamp sits on its head, as that is built: at the temple, before the ear. It shines the way the head looks.
const LAMPS := {"TROOPER": Vector3(-0.115, 0.16, 0.07), "SCOUT": Vector3(-0.1, 0.09, 0.2), "COMMANDER": Vector3(-0.14, 0.06, 0.12)}
## How far (radians) and how often a second a head turns to and fro with it, and how low it looks.
const SEARCHES := Vector3(0.75, 0.42, 0.12)
## A spot is black this far inside its edge (shares of it, raid_board.gdshaderinc).
const EDGE := 1.3
## A torch flickers so often as it clicks on.
const FLICKS := 1.5
const SPARKS := 16

var _clock := 0.0
var _line: Array = []  # on the map: whom it gets, until they stand
var _pair := {}  # on the map: who walks into whom
var _t := INF  # seconds since the trap was sprung; INF: all of it has happened
var _corner := -1
var _far := 0.0  # metres the dark runs until it is over the units
var _whole := 0.0  # and in all
var _takes := 0.0  # in how many seconds it is over them
var _torches: Dictionary = {}  # unit id -> seconds after the spring at which its torch comes on
var _feels := -1  # who takes a step
var _chosen := -1
var _chosen_in: Dictionary = {}
var _lamps: RaidBoardTorches


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_rest()


func _rest() -> void:
	_t = INF
	_torches.clear()
	_feels = -1
	_pair = {}
	_line = []
	if _corner >= 0:
		_box(0.0)
		view.stage.props.dark_done(_corner)
	_corner = -1
	if _lamps != null:
		_lamps.queue_free()
		_lamps = null
		view.stage.figures.glow_at = Vector4.ZERO
		view.stage.lamps.erase(&"box")


## Whom the close look is about: of those the dark at corner `n` of frame `f` gets, the nearest that has a face, when it is near enough to be in one
## picture with the power box; else the nearest. -1: nobody.
func subject(f: Dictionary, n: int) -> int:
	if not is_same(f, _chosen_in):  # one, from the way down to the way up
		_chosen_in = f
		_chosen = _choose(f, n)
	return _chosen


func _choose(f: Dictionary, n: int) -> int:
	var line := RaidBoardVoice.in_turn(view.model, f, n, view.marks.caught)
	for id in line:
		var u := RaidBoardRams.unit_of(f, id)
		if u["kind"] == FACED and view.model.corners[int(u["corner"])].distance_to(view.model.corners[n]) < _n(&"DARK_FACED"):
			return id
	return -1 if line.is_empty() else line[0]


func _mine() -> bool:
	return view.what().get("what", &"") == RaidBoardEvent.TRAP and view.what().get("name", &"") == &"DARK" and bool(view.what()["dives"])


func _now() -> Dictionary:
	return view.marks.coming() if _t == INF else view.marks.frame()


## The way (city, 1 long) the camera looks: over the power box into the face of `subject`, a little from the side.
func ahead() -> Vector2:
	var n := int(view.what()["corner"])
	var u := RaidBoardRams.unit_of(_now(), subject(_now(), n))
	if u.is_empty():
		return Vector2.ZERO
	var way := view.model.corners[int(u["corner"])] - view.model.corners[n]
	if way.length() < view.look.road_half:
		way = _street(u)
	var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var used := Vector2(cos(yaw), -sin(yaw))
	var aside := deg_to_rad(_n(&"DARK_ASIDE"))
	return way.normalized().rotated(aside if way.rotated(aside).dot(used) > way.rotated(-aside).dot(used) else -aside)


## Of those who stand at its corner the one it is about stands foremost: it changes places with whoever does.
func places(spots: Dictionary, now: Dictionary) -> void:
	if not _mine() or not view.at_event():
		return
	foremost(view.model, spots, now, subject(_now(), int(view.what()["corner"])))


## Unit `id` changes places in `spots` with whoever of frame `now` stands nearest to the corner it is at.
static func foremost(m: RaidBoardModel, spots: Dictionary, now: Dictionary, id: int) -> void:
	var n := int(RaidBoardRams.unit_of(now, id).get("corner", -1))
	if n < 0 or not spots.has(id):
		return
	var first := id
	for u: Dictionary in now["units"]:
		var other := int(u["id"])
		if int(u["corner"]) == n and spots.has(other) and (spots[other] as Vector2).distance_to(m.corners[n]) < (spots[first] as Vector2).distance_to(m.corners[n]) - 0.1:
			first = other
	var was: Vector2 = spots[id]
	spots[id] = spots[first]
	spots[first] = was


## The street unit `u` came by, from its corner.
func _street(u: Dictionary) -> Vector2:
	var to := int(u["came"]) if int(u["came"]) >= 0 else int(u["next"])
	var path := view.model.path([int(u["corner"]), to])
	return path[1] - path[0] if path.size() > 1 else Vector2.RIGHT


func behind() -> float:
	if not _mine():
		return INF
	var way := ahead()
	return INF if way == Vector2.ZERO else wrapf(rad_to_deg(atan2(-way.y, way.x)) - view.look.yaw_deg - view.look.low_turn, -180.0, 180.0)


## "box": the power box and the one it blows before, whole; "gropes": that one alone.
func points(what: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not what in ["box", "gropes"] or not _mine():
		return out
	var way := ahead()
	var u := RaidBoardRams.unit_of(_now(), subject(_now(), int(view.what()["corner"])))
	if u.is_empty():
		return out
	var right := Vector2(-way.y, way.x)
	var tall := view.look.body_high * view.look.low_bulk
	var at := view.model.corners[int(u["corner"])]
	if _t < INF:  # there it stands by now
		at = view.marks.spots().get(int(u["id"]), at)
	out.append_array([at - right * tall * 0.45, at + right * tall * 0.45, at + way * tall * _n(&"DARK_HIGH"), at - way * tall * 0.2])
	if what == "gropes":
		return out
	var box := _box_at(way)
	out.append_array([box - right * tall * 0.4, box + right * tall * 0.4, box - way * tall * 0.2, box + way * tall * 0.6])
	return out


## Where the power box stands (city point) when the camera looks along `way`: at the kerb on the left of its corner.
func _box_at(way: Vector2) -> Vector2:
	return view.model.corners[int(view.what()["corner"])] - Vector2(-way.y, way.x) * view.look.road_half * _n(&"BOX_KERB")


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
			_feels = subject(now, _corner) if view.at_event() else line[0]
		_takes = _n(&"DARK_COMES" if view.at_event() else &"DARK_MAP")
		if view.at_event() and line.has(_feels):  # the one it is about has its light first
			line.erase(_feels)
			line.push_front(_feels)
		for i in line.size():
			var on := view.model.corners[int(RaidBoardRams.unit_of(now, line[i])["corner"])]
			var there := _takes * clampf(on.distance_to(view.model.corners[_corner]) * EDGE / maxf(_far, 1.0), 1.0 / _n(&"DARK_STEPS"), 1.0) if not view.at_event() else _takes
			view.marks.hits.meet(line[i], there, view.marks.spots().get(line[i], on))
			_torches[line[i]] = _takes + _n(&"BLACK") + minf(_n(&"TORCH_APART"), _n(&"TORCH_ALL") / line.size()) * i
		if view.at_event():
			_search_early(line)
		_line = [] if view.at_event() else line
		_tell()
		if view.at_event():
			_lamps = RaidBoardTorches.new(view.look)
			view.stage.add_to_city(_lamps)
			var at := view.stage.props.sign_at("DARK%d" % _corner)
			view.stage.props.debris.sparks(at if at != Vector3.INF else view.stage.props.world(view.model.corners[_corner]), SPARKS, Vector3.ZERO)


## From close the others have their lamps on as soon as the dark has gone over them, one a little after the other; the one it is about is still dazzled.
func _search_early(line: Array) -> void:
	var late := 0.0
	for id: int in line:
		if id == _feels:
			continue
		var on: Vector2 = view.marks.spots().get(id, view.model.corners[int(RaidBoardRams.unit_of(view.marks.frame(), id)["corner"])])
		var t := 0.0
		while t < _takes and run(t) < on.distance_to(view.model.corners[_corner]):
			t += _takes / _n(&"DARK_STEPS")
		_torches[id] = minf(t + _n(&"TORCH_SOON") + late, float(_torches[id]))
		late += _n(&"TORCH_SOON")


## The power box at the trap's corner is large as long as it is about it, and white in the moment it blows.
func _box(white: float) -> void:
	view.stage.props.told["DARK%d" % _corner] = {"big": _n(&"BOX_BIG"), "kerb": _n(&"BOX_KERB"), "flash": white}


## How far (metres) the dark has run: in steps, house after house, then on to its edge.
func run(t: float) -> float:
	var steps := _n(&"DARK_STEPS")
	if t < _takes:
		return _far * floorf(t / _takes * steps) / steps
	return minf(_whole, _far + (_whole - _far) * (t - _takes) / _n(&"DARK_ON" if view.at_event() else &"DARK_ON_MAP"))


## The torch of a sign at `at` (px) of the map, along `way` (px): two hard steps of light on the street before it.
static func cone(on: Control, at: Vector2, way: Vector2, look: RaidBoardLookData) -> void:
	for q: Array in [[1.0, look.number(&"SIGN_WIDE"), 0.32], [0.72, look.number(&"SIGN_WIDE") * 0.55, 0.6]]:
		var fan := PackedVector2Array([at])
		for i in 7:
			fan.append(at + way.rotated(float(q[1]) * (i / 3.0 - 1.0)) * float(q[0]))
		on.draw_colored_polygon(fan, Color(Palette.STICKER_DIE_CUT, q[2]))


## On the map: whoever stands in the dark has a torch and looks about with it. As the lights go it stops, its torch flickers on, it sways, and one of
## them walks into another.
func symbol(u: Dictionary) -> Dictionary:
	if not u["dark"] or int(u["corner"]) < 0 or view.at_event() or view.stage.near() > 0.5:
		return {}
	var id := int(u["id"])
	var k := view.marks.k()
	var since := INF if _t == INF else (_t - float(_torches[id]) if _torches.has(id) else (INF if _t > _takes else -1.0))
	if since < 0.0 or since < _n(&"TORCH_ON") and fmod(since / _n(&"TORCH_ON") * FLICKS, 1.0) > 0.5:
		return {}
	var out := {"torch": _sign_way(u) * _n(&"SIGN_TORCH") * k}
	if not Settings.reduce_motion:
		out["torch"] = (out["torch"] as Vector2).rotated(_n(&"SIGN_SWEEP") * sin(_clock * TAU / _n(&"SIGN_SWEEPS") + id * 2.1))
	if since < INF:
		out["by"] = _strays(id)
	return out


## The way (px, 1 long) unit `u` would go on by on the map.
func _sign_way(u: Dictionary) -> Vector2:
	var at := view.stage.pixel(view.model.corners[int(u["corner"])])
	var ahead_at := view.model.corners[int(u["next"])] if int(u["next"]) >= 0 else view.model.corners[int(u["corner"])]
	var way := view.stage.pixel(ahead_at) - at
	return way.normalized() if way.length() > 1.0 else Vector2.DOWN


## How far (px) the sign of unit `id` is off its place while they grope.
func _strays(id: int) -> Vector2:
	var k := view.marks.k()
	var t := _t - _takes - _n(&"BLACK") - _n(&"STRAY_AFTER")
	var on := clampf(t / _n(&"STRAY_TAKES"), 0.0, 1.0)
	var after := t - _n(&"STRAY_TAKES")
	if _pair.is_empty() or not (id in _pair["who"] or id in _pair["whom"]):
		return Vector2.ZERO if t < 0.0 else Vector2(sin(t * 7.0 + id), 0.4 * sin(t * 9.0 + id)) * _n(&"STRAY_SWAY") * k * maxf(0.0, 1.0 - t / _n(&"STRAY_ALL"))
	var way: Vector2 = _pair["way"]
	var back := exp(-maxf(after, 0.0) * 5.0)
	if id in _pair["who"]:
		return way * float(_pair["far"]) * (on * on if after < 0.0 else back * cos(after * 9.0))
	return Vector2.ZERO if after < 0.0 else way * _n(&"STRAY_KNOCK") * k * back * sin(minf(after * 14.0, PI))


## Of those the dark gets, the two signs that stand nearest to each other: one walks into the other. {who, whom: the units of each, way (1 long), far
## (px) until they touch}. Empty: none is near enough.
func _choose_pair(ids: Array, now: Dictionary) -> Dictionary:
	var at := {}
	for id: int in ids:
		var slot := view.marks.heaps.slot(id, 1.0)
		at[id] = view.marks.heaps.at(int(RaidBoardRams.unit_of(now, id)["corner"])) + Vector2(slot.x, slot.y)
	var room := view.look.unit_px * 1.7 * view.marks.k()
	var best := {}
	var least := _n(&"STRAY_REACH") * view.marks.k()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var way: Vector2 = at[ids[j]] - at[ids[i]]
			if way.length() > room * 0.5 and way.length() < least:
				least = way.length()
				best = {"who": ids.filter(func(id: int) -> bool: return (at[id] as Vector2).distance_to(at[ids[i]]) < 4.0), "whom": ids.filter(func(id: int) -> bool: return (at[id] as Vector2).distance_to(at[ids[j]]) < 4.0),
					"way": way.normalized(), "far": maxf(way.length() - room, room * 0.3), "at": (at[ids[i]] as Vector2) + way.normalized() * (maxf(way.length() - room, room * 0.3) + room * 0.5)}
	return best


## Where one has just walked into another: a burst of short strokes.
func draws(layer: StringName, on: Control) -> void:
	if layer != &"symbols" or _t == INF or _pair.is_empty() or view.at_event() or Settings.reduce_motion:
		return
	var t := (_t - _takes - _n(&"BLACK") - _n(&"STRAY_AFTER") - _n(&"STRAY_TAKES")) / _n(&"STRAY_BURST")
	if t < 0.0 or t > 1.0:
		return
	var k := view.marks.k()
	for i in STROKES:
		var way := Vector2.UP.rotated(TAU * (i + 0.3 * (i % 2)) / STROKES)
		on.draw_line(_pair["at"] + way * lerpf(8.0, 26.0, t) * k, _pair["at"] + way * lerpf(22.0, 32.0, t) * k, Palette.STICKER_DIE_CUT, 4.0 * k * (1.0 - t * 0.6), true)


func _tell() -> void:
	view.stage.props.dark_told[_corner] = run(_t)


func facts() -> Dictionary:
	return {} if _t == INF else {"settled": _takes + _n(&"BLACK") - _t}


func advance(delta: float) -> void:
	_clock += delta
	if _t == INF:
		return
	_t += delta
	if not _line.is_empty() and _t > _takes:  # by now they stand where they will stand
		_pair = _choose_pair(_line, view.marks.frame())
		_line = []
	_tell()
	_box(1.0 - smoothstep(0.0, _n(&"BOX_WHITE"), _t))
	_spits()
	if _t > _ends():
		_rest()


func _ends() -> float:
	return _takes + maxf(_n(&"DARK_ON"), _n(&"BLACK") + _n(&"TORCH_ALL") + _n(&"FEEL_AFTER") + _n(&"FEEL_TAKES") * 2.0 + _n(&"FEEL_STAYS"))


func finishes() -> void:
	_rest()


## The box burns out: its light is on whoever stands before it, by fits and starts, until it is black.
func _spits() -> void:
	if _lamps == null:
		return
	var fits := 1.0 if _t < _n(&"BOX_WHITE") else (0.55 if fmod(_t, _n(&"BOX_FITS")) < _n(&"BOX_FITS") * 0.45 else 0.12)
	var on := view.stage.props.sign_at("DARK%d" % _corner)
	if on == Vector3.INF or _t > _takes:
		view.stage.figures.glow_at = Vector4.ZERO
		view.stage.lamps.erase(&"box")
		return
	view.stage.figures.glow_at = Vector4(on.x, _n(&"BOX_LIT_HIGH") * view.look.metre, on.z, _n(&"BOX_REACH") * view.look.metre)
	view.stage.figures.glow_color = view.look.trap_color(DARK).lerp(Palette.NO_TINT, 0.5).srgb_to_linear() * _n(&"BOX_LIGHT") * fits
	view.stage.lamps[&"box"] = Vector4(on.x, on.z, _n(&"BOX_REACH") * view.look.metre, fits * _n(&"BOX_STREET"))


## No torch before it is dark; then they flicker on. The nearest to the trap feels its way: a step, and back, for the rules have not moved it.
func stands(units: Dictionary, _delta: float) -> void:
	if _t == INF:
		if _mine() and view.at_event() and view.stage.near() > 0.3 and not Settings.reduce_motion:
			_faces(units, subject(_now(), int(view.what()["corner"])))
		return
	var lamps: Array[Array] = []
	for id: int in _torches:
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		var since := _t - float(_torches[id])
		var head := view.stage.figures.head_of(id)
		if _t < _takes:
			var u: Dictionary = (q["unit"] as Dictionary).duplicate()
			u["dark"] = (q["at"] as Vector2).distance_to(view.model.corners[_corner]) < run(_t)  # the tubes beside it are out: nothing of them stays on it
			q["unit"] = u
		if id == _feels and view.at_event() and _mine() and int(view.what()["corner"]) == _corner and q["unit"]["kind"] == FACED:
			_gropes(units, id, since)
		elif since >= 0.0 and LAMPS.has(q["unit"]["kind"]):
			q["pose"] = {"head": Vector3(SEARCHES.z, SEARCHES.x * sin(since * TAU * SEARCHES.y + id * 2.1), 0.0) * smoothstep(0.0, 0.4, since)}
		var lit := since >= 0.0 and (since >= _n(&"TORCH_ON") or fmod(since / _n(&"TORCH_ON") * FLICKS, 1.0) <= 0.5)
		if not lit:
			q["torch"] = Vector2.ZERO  # it looks where it looked, and has no light
		elif head != Transform3D.IDENTITY:
			q["torch"] = Vector2(head.basis.z.x, head.basis.z.z).normalized()
		if id == _feels and not q.has("does"):
			var t := since - _n(&"FEEL_AFTER")
			var takes := _n(&"FEEL_TAKES")
			var goes := smoothstep(0.0, takes, t) - smoothstep(0.0, takes, t - takes - _n(&"FEEL_STAYS"))
			q["at"] += (q["look"] as Vector2) * view.look.body_high * view.stage.bulk * _n(&"FEEL_FAR") * goes
		if lit and LAMPS.has(q["unit"]["kind"]) and head != Transform3D.IDENTITY:
			lamps.append([head * (LAMPS[q["unit"]["kind"]] as Vector3), Vector2(head.basis.z.x, head.basis.z.z).normalized(), 1.0])
	if _lamps != null:
		_lamps.shine(lamps, view.stage.figures.facing.z)


## Unit `id` has seen what stands at the corner.
func _faces(units: Dictionary, id: int) -> void:
	if not units.has(id) or units[id]["unit"]["kind"] != FACED:
		return
	var way := ahead()
	units[id]["look"] = (_box_at(way) - (units[id]["at"] as Vector2)).normalized()
	units[id]["aims"] = true


## Before unit `id` the box blows: it starts back, an arm before its eyes; it stands so while it goes black; `since` seconds after its torch came on it
## bends low and feels its way toward us, its light first here, then there, and once into our eyes.
func _gropes(units: Dictionary, id: int, since: float) -> void:
	var q: Dictionary = units[id]
	var way := ahead()
	var spot: Vector2 = q["at"]
	_faces(units, id)
	var back := _n(&"BOX_BACK") * (1.0 - exp(-_t * 9.0))
	q["at"] = spot + way * back
	q["torch"] = (-way).rotated(_n(&"TORCH_SWINGS") * cos(maxf(0.0, since) * TAU / _n(&"TORCH_SWEEP")) * (1.0 - 0.5 * smoothstep(0.0, 1.0, since)))
	if since < 0.0:
		q["does"] = "DAZZLED"
		q["since"] = _t
		q["from"] = _box_at(way)
		return
	q["lit"] = _n(&"TORCH_LIT")
	var bends := smoothstep(0.0, 0.25, since)
	var step := sin(PI * clampf((since - _n(&"FEEL_AFTER")) / _n(&"FEEL_TAKES"), 0.0, 1.0))
	q["look"] = (q["look"] as Vector2).slerp(q["torch"], 0.5 * bends)
	q["pose"] = {"turn": Vector3(_n(&"FEEL_STOOP"), 0.0, 0.0) * bends, "hip": Vector3(0.0, -0.09, 0.02) * bends, "free": bends, "hand": Vector3(0.42, 1.02, 0.62 + 0.06 * sin(since * 7.0)),
		"lead": Vector3(0.05, 0.12 * step, 0.2 * bends), "head": Vector3(0.0, 0.25 * sin(since * 3.0), 0.0) * bends}
