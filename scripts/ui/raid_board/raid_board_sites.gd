class_name RaidBoardSites
extends RaidBoardPart
## A site of ours does something for us (board site_powers): its own marker answers first with one beat, then it happens. All of it on the map; the
## camera never moves, a press ends it. A container without a named combo: the light of the yard's crane turns to the street, the shadow opens over
## the street and whoever stands there, the container lies across it. One from an OVERPASS is the same, with the overpass as its marker. Every
## container that lies in a street is drawn here on the map. Its numbers are in content/config/raid_shots/above.tres.

const CONTAINER := "container"
const STALL := "stall"
const DROP := &"CONTAINER"
## The beam is so wide at the crane (share of its width in the street), and turns in from so far (radians).
const BEAM_FROM := 0.12
const TURNS := 0.7
## From so near on the containers themselves are seen.
const SEEN_FROM := 0.05
## So many steps of light across the beam and the pool it makes, no blur.
const BANDS := 3
## A container on the map: its depth and the gap of its ribs (shares of its length), how far it lies off the square (radians).
const DEEP := 0.21
const RIBS := 7
const ASKEW := 0.12
const OUTLINE := 5.0

var _t := INF  # seconds since the container was sent for
var _street := -1
var _from := Vector2.INF  # the marker it comes from (city metres)
var _feature := -1  # the overpass it comes from, -1: a yard
var _clear: Dictionary = {}  # street -> whether its container lies clear of somebody (RaidBoardDrops.has_left)
var _lit: Dictionary = {}  # site -> seconds its marker is still lit (reduce motion)


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_clear.clear()
	_rest()


func _rest() -> void:
	_t = INF
	_street = -1
	_from = Vector2.INF
	_feature = -1
	_lit.clear()


## The site (its place in the raid's `sites`) that did `act` in frame `f`, of several the one nearest to `at`; -1: the frame names none.
static func site_of(model: RaidBoardModel, f: Dictionary, act: String, at: Vector2) -> int:
	var out := -1
	var least := INF
	var l: Variant = f.get("by")
	for q: Dictionary in l if l is Array else []:
		if q["act"] != act:
			continue
		for i in (model.data["sites"] as Array).size():
			var s: Dictionary = model.data["sites"][i]
			var far := at.distance_to(Vector2(s["x"], s["y"]))
			if s["kind"] == q.get("site", "") and (q["names"] as Array).has(s["name"]) and far < least:
				least = far
				out = i
	return out


## The overpass whose container came down between frames `before` and `now`, or -1.
static func overpass_of(model: RaidBoardModel, before: Dictionary, now: Dictionary) -> int:
	for i in (model.data["features"] as Array).size():
		if model.data["features"][i]["type"] == "OVERPASS" and (now["used"] as Array).has(float(i)) and not (before["used"] as Array).has(float(i)):
			return i
	return -1


func shows(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	_rest()
	var boxes := view.stage.props.boxes
	boxes.at_leisure()
	var e := RaidBoardMarks.fresh_box(before, frame)
	if not jump and not view.at_event():
		_answers(before, frame)
	if jump or e < 0 or view.at_event():
		return
	var at := RaidBoardDrops.spot(view.model, e, _n(&"DROP_IN"))
	_feature = overpass_of(view.model, before, frame)
	if _feature >= 0:
		_from = view.model.middle(int(view.model.data["features"][_feature]["street"]))[0]
	else:
		var i := site_of(view.model, frame, CONTAINER, at)
		if i >= 0:
			var s: Dictionary = view.model.data["sites"][i]
			_from = Vector2(s["x"], s["y"])
			_beat(i)
	if Settings.reduce_motion:
		return
	_t = 0.0
	_street = e
	boxes.on_the_map(_n(&"MAP_DROP"), _n(&"MAP_DROP") - _n(&"DROP_FALLS") - view.look.beat_seconds, _n(&"MAP_DUST"))
	view.cues.begin(view.look.list(DROP))


## The markers of what else sites of ours do in `frame`: a stall of the MARKET, the traps of a RADIO MAST as planning starts.
func _answers(before: Dictionary, frame: Dictionary) -> void:
	for e in RaidBoardStall.fresh(before, frame):
		var i := site_of(view.model, frame, STALL, view.model.middle(e)[0])
		if i >= 0:
			_beat(i)
	if RaidBoardRadio.starts(before, frame):
		for i in RaidBoardRadio.masts(view.model, frame):
			_beat(i)


## The marker of site `i` answers.
func _beat(i: int) -> void:
	view.marks.site_beat(i)
	if Settings.reduce_motion:
		_lit[i] = _n(&"MARKER_LIT")


func advance(delta: float) -> void:
	_t += delta
	view.stage.props.boxes.seen = view.stage.near() > SEEN_FROM
	for i: int in _lit.keys():
		_lit[i] = float(_lit[i]) - delta
		if float(_lit[i]) <= 0.0:
			_lit.erase(i)


## A press: the container lies there and who was under it is in digits, at once.
func pressed() -> bool:
	if _street < 0 or not view.cues.running():
		return false
	var left := maxf(0.0, _n(&"MAP_DROP") - _t)
	if left > 0.0:
		view.stage.props.boxes.advance(left)
		view.marks._fall(left)
	_t = INF
	view.marks.hits.clear()
	view.cues.advance(_n(&"CUT"))
	return true


# --- drawing --------------------------------------------------------------------------------

func draws(layer: StringName, on: Control) -> void:
	var share := 1.0 - view.stage.near()
	if share <= SEEN_FROM:
		return
	match layer:
		&"under":
			_light(on, share)
		&"pieces":
			for e: int in view.stage.props.boxes.down:
				if e != _street or _t >= _n(&"MAP_DROP"):
					_box(on, e, 1.0, share)
			_answer(on, share)
		&"symbols":
			if _t < _n(&"MAP_DROP"):
				_falls(on, share)


## Marks that are lit: a ring round the marker (reduce motion), the overpass as it beats.
func _answer(on: Control, share: float) -> void:
	var k := view.marks.k() * share
	for i: int in _lit:
		var s: Dictionary = view.model.data["sites"][i]
		on.draw_arc(view.stage.pixel(Vector2(s["x"], s["y"])), view.look.site_px * k * _n(&"LIT_RING"), 0.0, TAU, 40, view.look.lamp, 4.0 * k, true)
	if _feature >= 0 and _t < _n(&"MAP_DROP"):
		var beat := 1.0 + _n(&"OVERPASS_BEAT") * sin(clampf(_t / view.look.beat_seconds, 0.0, 1.0) * PI)
		RaidBoardGlyphs.feature(on, "OVERPASS", view.stage.pixel(_from), 11.0 * k * beat, view.look.plan_line, false)


## The light of the crane: it turns to the street during the beat, stays on it, and is off once the container lies there.
func _light(on: Control, share: float) -> void:
	var ends := _n(&"MAP_DROP") + _n(&"BEAM_OFF")
	if _street < 0 or _t >= ends or _from == Vector2.INF:
		return
	var there := _place(_street)[0]
	var k := view.marks.k() * share
	var turned := smoothstep(0.0, 1.0, _t / view.look.beat_seconds)
	var strong := _n(&"BEAM") * minf(1.0, (ends - _t) / _n(&"BEAM_OFF"))
	var wide := _n(&"BEAM_WIDE") * k
	if _feature < 0:
		var from := view.stage.pixel(_from)
		var way := (there - from).rotated(-TURNS * (1.0 - turned)) * lerpf(0.4, 1.0, turned)
		var side := way.normalized().orthogonal()
		for i in BANDS:
			var w := wide * (1.0 - float(i) / BANDS)
			on.draw_colored_polygon(PackedVector2Array([from - side * w * BEAM_FROM, from + side * w * BEAM_FROM, from + way + side * w, from + way - side * w]), Color(view.look.lamp, strong / BANDS))
	if turned >= 1.0:
		for i in BANDS:
			on.draw_circle(there, wide * (1.35 - 0.3 * i), Color(view.look.lamp, strong / BANDS), true, -1.0, true)


## What still falls: its shadow opens over the street and the symbols, then the container comes down on them, from large to its size.
func _falls(on: Control, share: float) -> void:
	var opens := (_t - view.look.beat_seconds) / (_n(&"MAP_DROP") - view.look.beat_seconds - _n(&"DROP_FALLS"))
	if opens <= 0.0:
		return
	var grown := lerpf(_n(&"DROP_SHADE_FROM"), 1.0, smoothstep(0.0, 1.0, minf(1.0, opens)))
	var q := _place(_street)
	for i in BANDS:
		on.draw_colored_polygon(_outline(q[0], q[1], _long(share) * grown * (1.3 - 0.15 * i)), Color(Palette.VINYL_EXTRUDE, _n(&"DROP_DARK") / BANDS * 1.4))
	var left := (_n(&"MAP_DROP") - _t) / _n(&"DROP_FALLS")
	if left < 1.0:
		_box(on, _street, 1.0 + (_n(&"BOX_FROM") - 1.0) * (1.0 - (1.0 - left) * (1.0 - left)), share)


## The container across street `e`: ours, as a roadblock is, but a steel box with ribs, and larger. `big`: so many times its size.
func _box(on: Control, e: int, big: float, share: float) -> void:
	var q := _place(e)
	var long := _long(share) * big
	if not RaidBoardGlyphs.is_seen(q[0], q[1], long):
		return
	var k := view.marks.k() * share
	var ring := _outline(q[0], q[1], long)
	var under := PackedVector2Array()
	for p in ring:
		under.append(p + Vector2(0, OUTLINE * k))
	RaidBoardGlyphs.outline(on, under, Palette.VINYL_EXTRUDE, OUTLINE * k)
	RaidBoardGlyphs.outline(on, ring, Palette.STICKER_DIE_CUT, OUTLINE * k)
	on.draw_colored_polygon(ring, view.look.border)
	for i in RIBS:
		var s := (i + 0.7) / (RIBS + 0.4)
		on.draw_line(ring[0].lerp(ring[1], s).lerp(ring[3].lerp(ring[2], s), 0.2), ring[0].lerp(ring[1], s).lerp(ring[3].lerp(ring[2], s), 0.8), Palette.VINYL_INK, 2.6 * k, true)


func _long(share: float) -> float:
	return _n(&"BOX_PX") * view.marks.k() * share


## Where the container of street `e` lies on the map (px), and which way it is long: across the street.
func _place(e: int) -> Array[Vector2]:
	var inside := _n(&"DROP_IN")
	if not _clear.has(e):
		_clear[e] = RaidBoardDrops.has_left(view.model, e)
	if _clear[e]:
		inside = maxf(inside, _n(&"BOX_CLEAR") * view.marks.k() / view.stage.px(1.0))
	var at := RaidBoardDrops.spot(view.model, e, inside)
	var way := RaidBoardDrops.way(view.model, e, inside)
	var on_map := view.stage.pixel(at)
	return [on_map, (view.stage.pixel(at + way) - on_map).normalized().orthogonal().rotated(ASKEW)]


static func _outline(at: Vector2, along: Vector2, long: float) -> PackedVector2Array:
	var a := along * long * 0.5
	var b := along.orthogonal() * long * DEEP
	return PackedVector2Array([at - a - b, at + a - b, at + a + b, at - a + b])
