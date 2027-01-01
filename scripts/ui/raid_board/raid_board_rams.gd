class_name RaidBoardRams
extends RaidBoardPart
## Roadblocks as the raid meets them: the bar slaps down or drives to its new street, whoever wanted through looks for another way, a truck
## takes a stripe off it with every step and at last breaks through and drives on. Its times are in content/config/raid_shots/walls.tres;
## RaidBoardWalls has the barricades themselves, RaidBoardWallMarks the bars on the map.

## A truck's plough meets the wall so far before its middle, and its tail is so far behind it (body heights).
const NOSE := 1.14
const TAIL := 0.82
## Trucks behind the first one keep this far apart (body heights).
const QUEUE := 2.1
## Who is on foot keeps so far behind the last truck's tail, from each other and, where there is no road behind it, beside it (body heights).
const CLEAR := 0.6
const APART := 0.9
const BESIDE := 1.0
## A truck's two headlamps: so far before its middle and beside it (body heights), and how far they shine (1: a torch; squared).
const LAMP_FORE := 1.0
const LAMP_SIDE := 0.3
const SHINES := 0.8
## What kinds of frame move a roadblock without breaking it.
const LIFTED := ["moved", "gate"]
const TRUCK := "TRUCK"
const GARAGE := "GARAGE"

## So far (px) the bar of a street is off its place just now: a car has run into it (RaidBoardSlam).
var nudges: Dictionary = {}
var _now: Dictionary = {}
var _before: Dictionary = {}
var _t := INF  # seconds since the frame came; INF: all of it has happened
var _ram := INF  # seconds since a truck set about its last blow; INF: none does
var _tick_of := 0.0  # seconds of the last tick: this part hears of it before the walls do
var _times := Vector3.ZERO  # how long it backs up, aims and charges
var _break: Dictionary = {}  # that blow: {street, us: the trucks, way: their way (city metres), mid: how far along it the wall is, from: where each stood on it}
var _aside: Array[int] = []  # who has to keep off the ground of its trucks (unit ids)
var _broken: Dictionary = {}  # street -> {blow: the way the truck drove (city), after: seconds until it breaks, old: since the frame before}
var _fresh: Dictionary = {}  # street -> seconds until its bar comes down
var _drive: Dictionary = {}  # {from: street, to: street, way: city metres}
var _ticks: Dictionary = {}  # unit id -> {was: corner it was going to, after: seconds}
var _jolts: Dictionary = {}  # unit id -> {way: city, after: seconds, px}


func _n(key: StringName) -> float:
	return view.look.number(key)


# --- what happened --------------------------------------------------------------------------

## The streets whose roadblock or gate a truck broke open between frames `before` and `now`.
static func broken(before: Dictionary, now: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if before.is_empty() or now["did"] in LIFTED:
		return out
	for e: float in before["roadblocks"]:
		if not (now["roadblocks"] as Array).has(e) and not (now["containers"] as Array).has(e) and not rammers(before, int(e)).is_empty():
			out.append(int(e))
	return out


## The trucks (ids) that ram street `e` in frame `f`, the first one first.
static func rammers(f: Dictionary, e: int) -> Array[int]:
	var out: Array[int] = []
	for u: Dictionary in f["units"]:
		if int(u["smash"]) == e and not u["out"]:
			out.append(int(u["id"]))
	IdSort.sort_ids(out)
	return out


## The steps a truck still needs for the roadblock of street `e` in frame `f`: `full` when none has begun.
static func left_of(f: Dictionary, e: int, full: int) -> int:
	var out := full
	for u: Dictionary in f.get("units", []):
		if int(u["smash"]) == e and not u["out"]:
			out = mini(out, int(u.get("smash_left", full)))
	return out


## The unit `id` of frame `f`, empty when it has none.
static func unit_of(f: Dictionary, id: int) -> Dictionary:
	for u: Dictionary in f.get("units", []):
		if int(u["id"]) == id:
			return u
	return {}


## Whether the cell holds a GARAGE: a truck needs longer for every roadblock.
func has_garage() -> bool:
	return (view.model.data["sites"] as Array).any(func(q: Dictionary) -> bool: return q["kind"] == GARAGE)


## How many stripes a whole roadblock has: the steps a truck needs for it.
func stripes() -> int:
	return roundi(_n(&"WALL_STEPS") + (_n(&"GARAGE_STEPS") if has_garage() else 0.0))


func opening(_model: RaidBoardModel) -> void:
	_now = {}
	_before = {}
	_t = INF
	_rest()
	_broken.clear()


func _rest() -> void:
	_ram = INF
	_break = {}
	_dim()
	_fresh.clear()
	_drive = {}
	_ticks.clear()
	_jolts.clear()


## Frame `now` is on the board, that follows on `before`; `jump`: as it is, not as it comes.
func shows(before: Dictionary, now: Dictionary, jump: bool) -> void:
	var still := jump or before.is_empty() or Settings.reduce_motion
	var event := _ram != INF and not still
	if not event:
		_rest()
	_before = {} if still else before
	_now = now
	_t = INF if still else 0.0
	var walls := view.stage.props.walls
	walls.ram_after = _n(&"WALL_MAP")
	for e: int in _broken.keys():  # what is left of it lies there until the next frame, and fades with that
		if still or _broken[e].has("old") or (now["roadblocks"] as Array).has(float(e)):
			_broken.erase(e)
		else:
			_broken[e]["old"] = 0.0
	if still:
		return
	var gone := broken(before, now)
	if event:
		walls.ram_after = maxf(0.0, _times.x + _times.y + _times.z - _ram + _tick_of)
	elif not gone.is_empty():
		_begin(gone[0], Vector3(0, 0, _n(&"WALL_MAP")), before)
	view.marks.hits.ram_after = walls.ram_after
	for e in gone:
		_broken[e] = {"blow": _way_at(before, e), "after": walls.ram_after}
	_news(before, now)


## What came, went and turned with the frame.
func _news(before: Dictionary, now: Dictionary) -> void:
	var came: Array[int] = []
	for e: float in now["roadblocks"]:
		if not (before["roadblocks"] as Array).has(e) and not view.stage.works.is_gate(int(e)):
			came.append(int(e))
	var went: Array[int] = []
	for e: float in before["roadblocks"]:
		if not (now["roadblocks"] as Array).has(e):
			went.append(int(e))
	var at_once := 0.0
	if now["did"] == "moved" and came.size() == 1 and went.size() == 1:
		_drive = {"from": went[0], "to": came[0], "way": way_between(view.model, went[0], came[0])}
		at_once = _n(&"WALL_DRIVE")
	for e in came:
		_fresh[e] = at_once
	var changed := came + went
	var down := at_once + (view.look.slap_seconds if not came.is_empty() else 0.0)
	if now["did"] == "gate":
		down = _n(&"GATE_MEET")
	if changed.is_empty():
		changed.append_array(_bridges(before, now))
		down = _n(&"BRIDGE_UP") if not changed.is_empty() else 0.0
	_turn_ticks(before, now, changed, down)
	for u: Dictionary in now["units"]:
		var was := unit_of(before, int(u["id"]))
		if was.is_empty() or u["out"] or int(u["corner"]) < 0 or int(was["corner"]) != int(u["corner"]):
			continue
		var at := view.model.corners[int(u["corner"])]
		if int(u["hold"]) > int(was["hold"]) and String(u["by"]) == "" and not changed.is_empty():
			_jolts[int(u["id"])] = {"way": (at - _nearest(changed, at)).normalized(), "after": down, "px": _n(&"JOLT_PX")}
		elif int(was["smash"]) >= 0 and now["did"] in LIFTED and int(u["smash"]) != int(was["smash"]):  # what it pushed against is gone
			_jolts[int(u["id"])] = {"way": _way_at(before, int(was["smash"])), "after": 0.0, "px": _n(&"JOLT_PX")}
		elif int(was["smash"]) >= 0 and _broken.has(int(was["smash"])) or (int(u["smash"]) >= 0 and now["did"] == "step" and _is_wall(int(u["smash"]))):
			_jolts[int(u["id"])] = {"way": _way_at(before if _broken.has(int(was["smash"])) else now, int(was["smash"]) if _broken.has(int(was["smash"])) else int(u["smash"])), "after": 0.0, "px": _n(&"NUDGE_PX")}
	if has_garage() and _first_ram(before, now):
		for i in (view.model.data["sites"] as Array).size():
			if view.model.data["sites"][i]["kind"] == GARAGE:
				view.marks.site_beat(i)


## Whether a truck sets about a roadblock in frame `now` that nobody rammed before.
func _first_ram(before: Dictionary, now: Dictionary) -> bool:
	return (now["units"] as Array).any(func(u: Dictionary) -> bool:
		return int(u["smash"]) >= 0 and _is_wall(int(u["smash"])) and rammers(before, int(u["smash"])).is_empty())


func _is_wall(e: int) -> bool:
	return (_now["roadblocks"] as Array).has(float(e)) or (_before.get("roadblocks", []) as Array).has(float(e))


## The streets of bridges that went up or came down.
static func _bridges(before: Dictionary, now: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for q: Array in now["closed_streets"]:
		if not (before["closed_streets"] as Array).any(func(w: Array) -> bool: return int(w[0]) == int(q[0])):
			out.append(int(q[0]))
	return out


## Who stands and has another way now looks there, the nearest to streets `changed` first, from `after` seconds on.
func _turn_ticks(before: Dictionary, now: Dictionary, changed: Array[int], after: float) -> void:
	var turned: Array[Array] = []  # [metres, id, corner it was going to]
	for u: Dictionary in now["units"]:
		var was := unit_of(before, int(u["id"]))
		if was.is_empty() or int(was["corner"]) != int(u["corner"]) or int(u["corner"]) < 0 or int(was["next"]) < 0 or int(u["next"]) < 0 or int(was["next"]) == int(u["next"]):
			continue
		var at := view.model.corners[int(u["corner"])]
		turned.append([at.distance_to(_nearest(changed, at)), int(u["id"]), int(was["next"])])
	turned.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	for i in turned.size():
		_ticks[turned[i][1]] = {"was": turned[i][2], "after": after + i * _n(&"TICK_APART")}


## The middle of that of `streets` that is nearest to city point `at` (`at` when there is none).
func _nearest(streets: Array[int], at: Vector2) -> Vector2:
	var out := at
	var least := INF
	for e in streets:
		var m := view.model.middle(e)[0]
		if m.distance_to(at) < least:
			least = m.distance_to(at)
			out = m
	return out


## The way (city) the first truck at street `e` rams it.
func _way_at(f: Dictionary, e: int) -> Vector2:
	for u: Dictionary in f["units"]:
		if int(u["smash"]) == e and int(u["corner"]) >= 0:
			var m := view.model.middle(e)
			return m[1] * signf((m[0] - view.model.corners[int(u["corner"])]).dot(m[1]))
	return Vector2.ZERO


## The way along the streets of `m` from the middle of street `from` to that of `to` (city metres), the shortest one; straight when none joins them.
static func way_between(m: RaidBoardModel, from: int, to: int) -> PackedVector2Array:
	var streets: Array = m.data["streets"]
	var far := {}  # corner -> metres
	var came := {}  # corner -> the one before
	var open := {int(streets[from]["a"]): PencilShapes.length_of(m.course(from)) * 0.5, int(streets[from]["b"]): PencilShapes.length_of(m.course(from)) * 0.5}
	while not open.is_empty():
		var n := -1
		for c: int in open:
			if n < 0 or open[c] < open[n] or (open[c] == open[n] and c < n):
				n = c
		far[n] = open[n]
		open.erase(n)
		if n == int(streets[to]["a"]) or n == int(streets[to]["b"]):
			var way: Array[int] = [n]
			while came.has(way[0]):
				way.push_front(came[way[0]])
			var out := PackedVector2Array([m.middle(from)[0]])
			out.append_array(m.path(way) if way.size() > 1 else PackedVector2Array([m.corners[n]]))
			out.append(m.middle(to)[0])
			return out
		for i in streets.size():
			var a := int(streets[i]["a"])
			var b := int(streets[i]["b"])
			var next := b if a == n else (a if b == n else -1)
			if next < 0 or far.has(next):
				continue
			var d: float = far[n] + PencilShapes.length_of(m.course(i))
			if d < float(open.get(next, INF)):
				open[next] = d
				came[next] = n
	return PackedVector2Array([m.middle(from)[0], m.middle(to)[0]])


# --- the blow that breaks it ----------------------------------------------------------------

## Cue {do: "part", what: "ram", aim: seconds}: the truck backs up from the wall it is about to break.
func cue(q: Dictionary) -> void:
	if q.get("what", "") != "ram" or Settings.reduce_motion:
		return
	var e := int(view.what().get("street", -1))
	if e >= 0:
		_begin(e, Vector3(_n(&"RAM_BACK"), float(q.get("aim", 0.0)), _n(&"RAM_RUSH")), view.marks.frame())


func _begin(e: int, times: Vector3, f: Dictionary) -> void:
	var us := rammers(f, e)
	if us.is_empty():
		return
	var first := unit_of(f, us[0])
	var a := int(first["corner"])
	var s: Dictionary = view.model.data["streets"][e]
	var b := int(s["b"]) if int(s["a"]) == a else int(s["a"])
	var way := view.model.path([a, b])
	var mid := PencilShapes.length_of(way) * 0.5
	if int(first["came"]) >= 0 and int(first["came"]) != b:  # room to back up
		var longer := view.model.path([int(first["came"]), a, b])
		mid += PencilShapes.length_of(longer) - PencilShapes.length_of(way)
		way = longer
	_break = {"street": e, "us": us, "way": way, "mid": mid, "from": {}}
	_times = times
	_aside.clear()
	_ram = 0.0
	view.stage.props.walls.hold_still(e)


## Where the middle of the first truck is, in metres past the wall it breaks, `t` seconds after it set about it: `times` it backs up, aims and
## charges; `from` where it stood, `hit` where its plough meets the wall, `run` how far it backs up from there, `past` where it stops, `on` in how
## many seconds; `hold` seconds it sticks in the wall; `roll` metres a second it never falls under once it is through.
static func along_at(t: float, times: Vector3, from: float, hit: float, run: float, past: float, on: float, hold: float, roll: float = 0.0) -> float:
	var back := hit - run if times.x > 0.0 else from
	if t < times.x:
		return lerpf(from, back, smoothstep(0.0, 1.0, t / times.x))
	t -= times.x + times.y
	if t < 0.0:
		return back
	if t < times.z:
		return lerpf(back, hit, pow(t / times.z, 2.0))
	t -= times.z + hold
	return lerpf(hit, past, 1.0 - pow(1.0 - clampf(t / on, 0.0, 1.0), 2.0)) + roll * maxf(0.0, t)


## Seconds from its first move to the crash.
func crash() -> float:
	return _times.x + _times.y + _times.z


## The trucks of the blow are where it has them, as long as the camera is down there.
func stands(units: Dictionary, _delta: float) -> void:
	if _ram == INF or _break.is_empty() or view.stage.near() < 0.01:
		_dim()
		return
	var h := view.look.body_high * view.stage.bulk
	var way: PackedVector2Array = _break["way"]
	var from: Dictionary = _break["from"]
	var us: Array = _break["us"]
	var hold := _n(&"RAM_STICK")
	var past := h * TAIL + _n(&"RAM_PAST")
	var tail := INF  # of the last truck, now and when it has backed up (metres along the way)
	var least := INF
	for i in us.size():
		if not units.has(us[i]):
			continue
		var q: Dictionary = units[us[i]]
		var at: Vector2 = q["at"]
		if not from.has(us[i]):
			from[us[i]] = _along(way, at) - float(_break["mid"])
		var behind := i * h * QUEUE
		var s := along_at(_ram, _times, minf(float(from[us[i]]) + behind, -h * NOSE), -h * NOSE, _n(&"RAM_RUN"), past, _n(&"RAM_ON"), hold, _n(&"RAM_ROLL")) - behind
		var d := maxf(0.0, float(_break["mid"]) + s)
		q["at"] = RaidBoardMarks.along(way, d)
		q["look"] = (RaidBoardMarks.along(way, d + 4.0) - RaidBoardMarks.along(way, maxf(0.0, d - 4.0))).normalized()
		q["ram"] = _tilt() if i == 0 else 0.0
		view.marks.spots()[us[i]] = q["at"]  # its next step begins there
		tail = minf(tail, float(_break["mid"]) + s - h * TAIL)
		var back := minf(float(from[us[i]]), -h * NOSE - behind)
		if _times.x > 0.0:
			back = minf(back, -h * NOSE - _n(&"RAM_RUN") - behind)
		least = minf(least, float(_break["mid"]) + back - h * TAIL)
		if i == 0:
			_shine(q["at"], q["look"], h)
	if tail < INF:
		_make_room(units, h, tail, least)


## Nobody shares a truck's ground: who stands where the trucks back up, wait and charge is behind them from the start, and comes up when they are
## through. `tail` is where the last one ends now, `least` where it ends when it has backed up.
func _make_room(units: Dictionary, h: float, tail: float, least: float) -> void:
	var way: PackedVector2Array = _break["way"]
	var ids := units.keys()
	IdSort.sort_ids(ids)
	var n := 0
	for id: int in ids:
		var q: Dictionary = units[id]
		if (_break["us"] as Array).has(id) or q.has("flat"):
			continue
		var d := _along(way, q["at"])
		var on := RaidBoardMarks.along(way, d)
		var off: Vector2 = q["at"] - on
		if not _aside.has(id):
			if off.length() > h * BESIDE or d < least - h * CLEAR or d > float(_break["mid"]) + h * NOSE:
				continue
			_aside.append(id)
		var behind := h * (CLEAR + n * APART)
		n += 1
		if least - behind < 0.0:  # no road behind it
			var ahead := (RaidBoardMarks.along(way, d + 4.0) - RaidBoardMarks.along(way, maxf(0.0, d - 4.0))).normalized()
			q["at"] = on + ahead.orthogonal() * h * BESIDE * (1.0 if n % 2 == 1 else -1.0)
		else:
			var comes := smoothstep(0.0, _n(&"RAM_FOLLOW"), _ram - crash())
			q["at"] = RaidBoardMarks.along(way, minf(lerpf(least - behind, d, comes), tail - behind)) + off * comes
		view.marks.spots()[id] = q["at"]


## The first truck's headlamps shine on the road before it, and go with it.
func _shine(at: Vector2, ahead: Vector2, h: float) -> void:
	var out := PackedVector4Array()
	for side: float in [-LAMP_SIDE, LAMP_SIDE]:
		var lamp := (at + ahead * h * LAMP_FORE + ahead.orthogonal() * h * side) * view.look.metre
		out.append(Vector4(lamp.x, lamp.y, ahead.x * SHINES, ahead.y * SHINES))
	view.stage.props.walls.headlights = out


func _dim() -> void:
	view.stage.props.walls.headlights = PackedVector4Array()


## How the first truck dips: nose down as it charges, hard as it hits, once more as its tail comes over the last slab.
func _tilt() -> float:
	var t := _ram - crash()
	if t < 0.0:
		return 0.35 * clampf(1.0 + t / maxf(0.01, _times.z), 0.0, 1.0)
	return maxf(exp(-t * 7.0), 0.55 * sin(PI * clampf((t - _n(&"RAM_ON") * 0.3) / (_n(&"RAM_ON") * 0.35), 0.0, 1.0)))


## How far (metres) along `way` the point nearest to `p` is.
static func _along(way: PackedVector2Array, p: Vector2) -> float:
	var best := 0.0
	var least := INF
	var d := 0.0
	for k in way.size() - 1:
		var on := Geometry2D.get_closest_point_to_segment(p, way[k], way[k + 1])
		if on.distance_to(p) < least:
			least = on.distance_to(p)
			best = d + way[k].distance_to(on)
		d += way[k].distance_to(way[k + 1])
	return best


# --- time -----------------------------------------------------------------------------------

func advance(delta: float) -> void:
	_tick_of = delta
	_t += delta
	if _ram != INF:
		_ram += delta
		view.stage.props.walls.glare(smoothstep(_times.x, _times.x + 0.1, _ram) if _times.x > 0.0 and _ram < crash() else 0.0)
	for q: Dictionary in _broken.values():
		q["after"] = float(q["after"]) - delta
		if q.has("old"):
			q["old"] = float(q["old"]) + delta


## Somebody pressed: all of the frame has happened.
func finishes() -> void:
	_t = INF
	for q: Dictionary in _broken.values():
		q["after"] = -INF
	if _ram != INF:
		_ram = maxf(_ram, crash() + _n(&"RAM_ON") * 2.0)
	view.stage.props.walls.finish()


func leave(phase_was: StringName) -> void:
	if phase_was == EVENT:
		_ram = INF
		_break = {}
		_dim()


# --- on the map -----------------------------------------------------------------------------

## What this part draws or does instead of the marks.
func takes(what: StringName) -> bool:
	return what == WALLS or what == PACE and _ram != INF  # the trucks need the ground: who is set free walks at once


## How unit `u` stands on the map now: {by: px off its place, tick: the way its white tick points}.
func symbol(u: Dictionary) -> Dictionary:
	var out := {}
	var id := int(u["id"])
	if _jolts.has(id):
		var q: Dictionary = _jolts[id]
		var t := _t - float(q["after"])
		var takes := _n(&"NUDGE")
		if t > 0.0 and t < takes:
			out["by"] = _on_screen(int(u["corner"]), q["way"]) * float(q["px"]) * view.marks.k() * sin(PI * pow(t / takes, 0.6))
	if _ticks.has(id):
		var q: Dictionary = _ticks[id]
		var share := smoothstep(0.0, 1.0, (_t - float(q["after"])) / _n(&"TICK_SWING"))
		if share < 1.0:
			var a := _tick(u, int(q["was"])).angle()
			out["tick"] = Vector2.from_angle(lerp_angle(a, _tick(u, int(u["next"])).angle(), share))
	return out


## The way (px) from the corner of unit `u` to corner `n`, as its street sets off.
func _tick(u: Dictionary, n: int) -> Vector2:
	var way := view.model.path([int(u["corner"]), n])
	return (view.stage.pixel(way[1]) - view.stage.pixel(view.model.corners[int(u["corner"])])).normalized() * (-1.0 if int(u["back"]) > 0 else 1.0)


func _on_screen(corner: int, way: Vector2) -> Vector2:
	var at := view.model.corners[corner]
	return (view.stage.pixel(at + way * 10.0) - view.stage.pixel(at)).normalized()


## The bars lie still once they are down and no one runs at them.
func beats(_layer: StringName) -> int:
	var down := _n(&"NUDGE") + _n(&"WALL_DRIVE") + view.look.slap_seconds
	for e: int in _fresh:
		down = maxf(down, float(_fresh[e]) + view.look.slap_seconds)
	return RaidBoardLayer.STILL if _t > down and _ram == INF and _broken.is_empty() else RaidBoardLayer.SETTLES


## The bars: under the sites and traps, but one that is rammed over them, for it is what matters just now.
func draws(layer: StringName, on: Control) -> void:
	var hot := layer == &"over"
	if not hot and layer != &"pieces" or _now.is_empty() or view.stage.near() >= 0.95:
		return
	var k := view.marks.k()
	var share := 1.0 - view.stage.near()
	var full := stripes()
	var color := view.look.border
	for e: int in _broken if hot else {}:
		_draw_broken(on, e, share)
	if hot and not _drive.is_empty() and _t < _n(&"WALL_DRIVE") + view.look.slap_seconds:
		var at := _place(int(_drive["from"]))
		RaidBoardWallMarks.print_of(on, at[0], at[1], view.look.barrier_px * k * share, clampf(_t / view.look.slap_seconds, 0.0, 1.0), color, k)
		if _t < _n(&"WALL_DRIVE"):
			_draw_driven(on, share, full)
	for e: float in _now["roadblocks"]:
		var street := int(e)
		var tight := covered(street)
		if hot != (tight or not rammers(_now, street).is_empty()):
			continue
		if view.stage.works.is_gate(street) or (view.marks.hands.held == RaidBoardHands.DRIVE and view.marks.hands.from == street):
			continue
		var since := _t - float(_fresh.get(street, -INF)) if _fresh.has(street) else INF
		if since < 0.0:
			continue
		var down := clampf(since / view.look.slap_seconds, 0.0, 1.0)
		var at := _place(street).duplicate()  # what is kept stays where it is: only this picture's bar gives
		var left := left_of(_now, street, full)
		if _t < _n(&"NUDGE") * 0.4 and not _before.is_empty():
			left = left_of(_before, street, full)
		elif _t < _n(&"NUDGE") and left < left_of(_before, street, full):
			at[0] += _on_screen_at(street, _way_at(_now, street)) * _n(&"NUDGE_PX") * k * sin(PI * (_t / _n(&"NUDGE") - 0.4) / 0.6)
		at[0] += nudges.get(street, Vector2.ZERO)
		if has_garage() and not tight:
			RaidBoardWallMarks.wreck(on, at[0], at[1] * _behind(street), view.look.barrier_px * k * share * 0.5, view.look.barrier_px * k * share, k * share)
		RaidBoardWallMarks.bar(on, at[0], at[1], view.look.barrier_px * k * share * lerpf(RaidBoardMarks.SLAP_FROM, 1.0, down * down), left, maxi(full, left), color, k * share)


## Whether street `e` is so short on the map that the tile of a trap at its end, or the sign of a site, would cover its bar: the bar then lies
## over it.
func covered(e: int) -> bool:
	var at := _place(e)[0]
	if view.marks.off_sites(at) < (view.look.site_px + view.look.barrier_px * 0.2) * view.marks.k():
		return true
	var street: Dictionary = view.model.data["streets"][e]
	for t: Dictionary in _now["traps"]:
		if int(t["corner"]) in [int(street["a"]), int(street["b"])] and view.stage.pixel(view.model.corners[int(t["corner"])]).distance_to(at) < (view.look.trap_px + view.look.barrier_px * 0.2) * view.marks.k():
			return true
	return false


## Where the bar of street `e` is on the screen, and the way its street runs there.
func _place(e: int) -> Array[Vector2]:
	return view.marks.bar_at(e)


func _on_screen_at(e: int, way: Vector2) -> Vector2:
	var m := view.model.middle(e)[0]
	return (view.stage.pixel(m + way * 10.0) - view.stage.pixel(m)).normalized() if way != Vector2.ZERO else Vector2.ZERO


## On which side of street `e` the wreck is chained (1 or -1): away from who rams it, else towards the site they go for.
func _behind(e: int) -> float:
	var m := view.model.middle(e)
	var way := _way_at(_now, e)
	if way == Vector2.ZERO:
		way = view.model.target_at((view.model.data["targets"] as Array).size() - 1) - m[0]
	return 1.0 if way.dot(m[1]) >= 0.0 else -1.0


func _draw_broken(on: Control, e: int, share: float) -> void:
	var q: Dictionary = _broken[e]
	var at := _place(e)
	var k := view.marks.k()
	var long := view.look.barrier_px * k * share
	if view.stage.works.is_gate(e):
		return
	if float(q["after"]) > 0.0:
		RaidBoardWallMarks.bar(on, at[0], at[1], long, 1, stripes(), view.look.border, k * share)
		return
	var fade := 1.0 - clampf(float(q.get("old", 0.0)) / _n(&"WALL_FADE"), 0.0, 1.0)
	if fade > 0.0:
		RaidBoardWallMarks.halves(on, at[0], at[1], _on_screen_at(e, q["blow"]), long, -float(q["after"]) / _n(&"WALL_MAP"), Color(view.look.border, fade), k * share)


## The bar on its way to its new street.
func _draw_driven(on: Control, share: float, full: int) -> void:
	var way: PackedVector2Array = _drive["way"]
	var long := PencilShapes.length_of(way)
	var d := long * smoothstep(0.0, 1.0, _t / _n(&"WALL_DRIVE"))
	var at := view.stage.pixel(RaidBoardMarks.along(way, d))
	var dir := view.stage.pixel(RaidBoardMarks.along(way, minf(long, d + 6.0))) - view.stage.pixel(RaidBoardMarks.along(way, maxf(0.0, d - 6.0)))
	RaidBoardWallMarks.bar(on, at, dir.normalized(), view.look.barrier_px * view.marks.k() * share * 1.15, full, full, view.look.border, view.marks.k() * share)
