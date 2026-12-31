class_name RaidBoardStall
extends RaidBoardPart
## A roadblock that the MARKET throws up is a stall (board site_powers, shots 6 and 7), and the map says so: over its bar a striped awning drops open
## and warm bulbs go on along its edge, as long as it stands. As it comes, the marker of the MARKET has answered (RaidBoardSites) and whoever it stops
## has the beads of it one after another. What it is down in the street is RaidBoardMarket's. Its numbers are in content/config/raid_shots/above.tres.

## The awning, in lengths of its bar: how wide it is at its edge and at its back, how far it goes back, how far its flaps hang over the bar.
const WIDE := 0.62
const BACK := 0.5
const DEEP := 0.44
const FLAPS := 0.09
const STRIPES := 5
const BULBS := 4
const BULB := 0.065
const PUFFS := 7
const EDGE := 4.0

var _t := INF  # seconds since the new one came
var _new: Array[int] = []
var _us: Dictionary = {}  # unit id -> second it has its beads
var _now: Dictionary = {}


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_now = {}
	_rest()


func _rest() -> void:
	_t = INF
	_new.clear()
	_us.clear()


## The stalls of frame `now` that frame `before` had not.
static func fresh(before: Dictionary, now: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for e: float in now.get("stalls", []) if not before.is_empty() else []:
		if not (before.get("stalls", []) as Array).has(e):
			out.append(int(e))
	IdSort.sort_ids(out)
	return out


## Whom the stalls in streets `at` stop in frame `now`, the nearest first: those that are held longer than in `before`, and by no trap. Those of a combo
## (a bike that goes down before it, SPILL) have a scene of their own.
static func stopped(model: RaidBoardModel, before: Dictionary, now: Dictionary, at: Array[int]) -> Array[int]:
	var far := {}
	if at.is_empty():
		return []
	for u: Dictionary in now["units"]:
		if (now["combos"] as Array).any(func(c: Dictionary) -> bool: return (c["us"] as Array).has(u["id"])):
			continue
		var was := RaidBoardRams.unit_of(before, int(u["id"]))
		if not was.is_empty() and not u["out"] and int(u["corner"]) >= 0 and String(u["by"]) == "" and int(u["hold"]) > int(was["hold"]):
			far[int(u["id"])] = model.middle(at[0])[0].distance_to(model.corners[int(u["corner"])])
	var out: Array[int] = []
	out.assign(far.keys())
	out.sort_custom(func(a: int, b: int) -> bool: return far[a] < far[b] or (far[a] == far[b] and a < b))
	return out


func shows(before: Dictionary, frame: Dictionary, jump: bool) -> void:
	_rest()
	_now = frame
	var new := fresh(before, frame)
	if jump or new.is_empty() or Settings.reduce_motion or view.at_event():
		return
	_new = new
	_t = 0.0
	var us := stopped(view.model, before, frame, new)
	for i in us.size():
		_us[us[i]] = _n(&"STALL_BEADS") + i * _n(&"STALL_APART")


func met(u: Dictionary) -> float:
	return _t - float(_us[int(u["id"])]) if _us.has(int(u["id"])) else INF


func advance(delta: float) -> void:
	_t += delta


func finishes() -> void:
	_rest()


# --- drawing --------------------------------------------------------------------------------

## With its bar: a bar that is rammed, or that a sticker would cover, lies over the others (RaidBoardRams).
func draws(layer: StringName, on: Control) -> void:
	if not layer in [&"pieces", &"over"] or _now.is_empty() or view.stage.near() >= 0.95:
		return
	var rams: RaidBoardRams = null
	for p in view.marks.parts:
		if p is RaidBoardRams:
			rams = p
	for q: float in _now.get("stalls", []):
		var e := int(q)
		if not (_now["roadblocks"] as Array).has(q):
			continue
		var top := rams != null and (rams.covered(e) or not RaidBoardRams.rammers(_now, e).is_empty())
		if top == (layer == &"over"):
			_awning(on, e, _t if _new.has(e) else INF)


## The awning over the bar of street `e`, `since` seconds after it slapped down.
func _awning(on: Control, e: int, since: float) -> void:
	var share := 1.0 - view.stage.near()
	var k := view.marks.k() * share
	var long := view.look.barrier_px * k
	var q := view.marks.bar_at(e)
	if not RaidBoardGlyphs.is_seen(q[0], q[1], long):
		return
	var along := q[1].orthogonal()
	along = along if along.x > 0.0 or (is_zero_approx(along.x) and along.y > 0.0) else -along
	var up := along.orthogonal()  # it stands behind its bar, as the sign of a MARKET has it
	up = up if up.y < 0.0 else -up
	if since < _n(&"STALL_PUFF"):
		_puff(on, q[0], along, up, long, since / _n(&"STALL_PUFF"))
	var open := smoothstep(0.0, 1.0, (since - _n(&"AWNING_DROPS")) / _n(&"AWNING_TAKES"))
	if open <= 0.0:
		return
	var edge := q[0] + up * long * RaidBoardWallMarks.DEEP * 0.45
	var back := q[0] + up * long * DEEP * open
	var ring := PackedVector2Array([edge - along * long * WIDE, back - along * long * BACK, back + along * long * BACK, edge + along * long * WIDE])
	RaidBoardGlyphs.outline(on, ring, Palette.STICKER_DIE_CUT, EDGE * k)
	for i in STRIPES:
		var a := float(i) / STRIPES
		var b := float(i + 1) / STRIPES
		var tone := view.look.border if i % 2 == 0 else Palette.STICKER_DIE_CUT
		var flap := -up * long * FLAPS * open
		var l := ring[0].lerp(ring[3], a)
		var r := ring[0].lerp(ring[3], b)
		on.draw_colored_polygon(PackedVector2Array([ring[1].lerp(ring[2], a), ring[1].lerp(ring[2], b), r, r + flap * 0.6, (l + r) * 0.5 + flap * 1.4, l + flap * 0.6, l]), tone)
		if i > 0:
			on.draw_line(l, ring[1].lerp(ring[2], a), Palette.VINYL_INK, 1.5 * k, true)
	for i in BULBS:
		if since < _n(&"STALL_LIT") + i * _n(&"STALL_BULB"):
			break
		var at := ring[0].lerp(ring[3], (i + 1.0) / STRIPES) - up * long * FLAPS * 0.6
		var big := long * BULB
		on.draw_circle(at, big * 2.1, Color(view.look.lamp, 0.3), true, -1.0, true)
		on.draw_circle(at, big, view.look.lamp.lightened(0.45), true, -1.0, true)


## The dust it throws up as it comes down.
func _puff(on: Control, at: Vector2, along: Vector2, up: Vector2, long: float, gone: float) -> void:
	for i in PUFFS:
		var turn := PI * (i + 0.5) / PUFFS
		var way := along * cos(turn) - up * sin(turn) * 0.6
		var out := long * lerpf(0.45, 0.95, 1.0 - (1.0 - gone) * (1.0 - gone))
		on.draw_circle(at + way * out, long * 0.12 * (1.0 - gone * 0.6), Color(view.look.pavement.lightened(0.45), 0.75 * (1.0 - gone)), true, -1.0, true)
