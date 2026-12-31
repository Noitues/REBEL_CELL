class_name RaidBoardBeads
extends RefCounted
## What a unit's symbol tells besides what it is: one bead per step it is still held, in the colour of what holds it, and where it goes next; and
## what is done to a trap that a scout cuts: a bite out of its sticker for each step, two grey halves at the end. A bead that is gone pops, those
## a commander frees burst all at once as its ring runs through them, and the one POWER adds comes late.
## Its clock comes from RaidBoardHold; without it, and with less motion, everything is as it ends.

const BEAD := Vector2(6.5, 17.0)
## Beads on the map: how far apart, how big, and their dark rim (px).
const APART := 10.0
const ROUND := 4.2
const RIM := 6.0
## One bead with a number in it is so much bigger.
const COUNTED := 1.9
## A trap's sticker (RaidBoardGlyphs.trap_sticker): how far its white edge and its colour reach, how round its corners are, how it hangs.
const EDGE := 1.2
const PRINT := 0.96
const CORNER := 0.34
const HANGS := -0.09
## Where the scout bites, one after another (radians from where it stands), how deep each goes into the sticker and how big it is (radii).
const BITES: Array[float] = [0.0, 0.75, -0.75]
const BITE_AT := 1.0
const BITE_R := 0.52
const BITE_SIDES := 9
## A scout stands so far beside the sticker it cuts (its own radii).
const BESIDE := 1.8
## With each bite its glyph gives way so far (radii), and becomes so much smaller.
const GIVES_WAY := 0.13
const SHRINKS := 0.09
## The halves of a cut sticker: how far each falls (radii), and how far it turns (radians).
const FALLS := 0.55
const TURNS := 0.35
## The way next: an arrow this far from the symbol (radii), so long and half so wide; as a bar, before a corner that is shut, so thick and half so wide.
const TICK_AT := 2.3
const TICK_AGAIN := 0.75  # so far before it stands the one that POWER adds
const TICK_LONG := 0.76
const TICK_WIDE := 0.54
## Its dark rim (radii); who stands this near to the line it points along is passed first.
const TICK_RIM := 0.17
const TICK_CLEAR := 1.5
## Whoever stands no further than this before it (radii) is passed too.
const TICK_REACH := 3.0
## And its tip stays so far from the middle of the next one (radii).
const TICK_OFF := 1.35
## With less room than this (radii, to its tip) there is no arrow.
const TICK_LEAST := 1.7
const BAR_THICK := 0.24
const BAR_WIDE := 0.8
## The bolt beside the bead that POWER adds, and the light of it (bead sizes).
const BOLT: Array[Vector2] = [Vector2(0.3, -1.5), Vector2(-0.7, 0.2), Vector2(-0.05, 0.2), Vector2(-0.3, 1.5), Vector2(0.7, -0.35), Vector2(0.05, -0.35)]
const BOLT_AT := Vector2(1.9, -1.7)
const FLICK := 2.6

var look: RaidBoardLookData
## Somebody moves the clock (RaidBoardHold).
var ticks := false
var _marks: RaidBoardMarks
var ticked := PackedVector2Array()  # where arrows are drawn in this picture (px)
var _now: Dictionary = {}
var _was: Dictionary = {}  # unit id -> the unit in the frame before; empty when this one was shown at once
var _age := INF  # seconds since this frame came
var _freed: Dictionary = {}  # unit id -> the commander that frees it in this frame
var _cut: Dictionary = {}  # corner -> {kind, way}: the trap that was cut through in this frame
var _shut: Dictionary = {}  # corners nobody enters
var _bars: Dictionary = {}  # unit id -> how far (0 to 1) its tick is a bar
var _beside: Dictionary = {}  # unit id -> how far (0 to 1) it stands beside the trap it cuts
var _trail: Dictionary = {}  # id of a bike -> [city point, age] each, the newest last
var _seen: Dictionary = {}  # unit id -> where its symbol was drawn last (px)


func _init(p_marks: RaidBoardMarks) -> void:
	_marks = p_marks
	look = p_marks.look


## The colour of what holds unit `held`; what holds it that is no trap is ours, and lime.
func color_of(held: Dictionary) -> Color:
	return look.trap_color(String(held["by"])) if String(held["by"]) != "" else look.border


# --- the clock -----------------------------------------------------------------------------

## Everything moves on by `delta` seconds.
func advance(delta: float) -> void:
	_turn()
	_age += delta
	for u: Dictionary in _now.get("units", []):
		var id := int(u["id"])
		_bars[id] = move_toward(_bars.get(id, _bar_goal(u)), _bar_goal(u), delta / look.number(&"HOLD_TICK_TURNS"))
		if _age < look.number(&"HOLD_HALVES") and _cut.has(int(u["corner"])):
			continue  # it waits until the halves are down
		_beside[id] = move_toward(_beside.get(id, _cuts(u)), _cuts(u), delta / look.step_seconds)
	for id: int in _trail.keys():
		for q: Array in _trail[id]:
			q[1] += delta
		_trail[id] = (_trail[id] as Array).filter(func(q: Array) -> bool: return q[1] < look.number(&"HOLD_STREAK"))
		if (_trail[id] as Array).is_empty():
			_trail.erase(id)


## Another frame is on the board: what is new in it.
func _turn() -> void:
	if is_same(_now, _marks.frame()):
		return
	var before := _marks._before
	_now = _marks.frame()
	_was = {}
	_freed.clear()
	_cut.clear()
	_shut.clear()
	for q: Array in _now["closed_corners"]:
		_shut[int(q[0])] = true
	if not ticks or before.is_empty() or _marks._was.is_empty():  # shown at once
		_age = INF
		_bars.clear()
		_beside.clear()
		_trail.clear()
		return
	_age = 0.0
	for u: Dictionary in before["units"]:
		_was[int(u["id"])] = u
	for q: Array in _now.get("freed", []):
		_freed[int(q[0])] = int(q[1])
	if not _freed.is_empty():
		_marks.wait(look.number(&"HOLD_FREE_WAITS"))
	for n: int in cut_through(before, _now):
		_cut[n] = {"kind": "", "way": Vector2.LEFT}
		for t: Dictionary in before["traps"]:
			if int(t["corner"]) == n:
				_cut[n]["kind"] = t["kind"]
		for u: Dictionary in before["units"]:
			if u.has("cut") and int(u["corner"]) == n:
				_cut[n]["way"] = _side(u)


## The corners whose trap a scout has cut through between frames `before` and `now`: it is gone, and nobody sprang it.
static func cut_through(before: Dictionary, now: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if before.is_empty() or now["did"] == "trap_sprung":
		return out
	var there := (now["traps"] as Array).map(func(t: Dictionary) -> int: return int(t["corner"]))
	for t: Dictionary in before["traps"]:
		var n := int(t["corner"])
		if not there.has(n) and (before["units"] as Array).any(func(u: Dictionary) -> bool: return u.has("cut") and int(u["corner"]) == n and not u["out"]):
			out.append(n)
	return out


## How many bites are out of the trap at corner `n` in frame `f`: one as the scout has found it, one more each step it cuts.
static func bites_at(f: Dictionary, n: int, steps: int) -> int:
	for u: Dictionary in f["units"]:
		if u.has("cut") and int(u["corner"]) == n and not u["out"]:
			return clampi(steps + 1 - int(u["cut"]), 1, steps)
	return 0


func _cuts(u: Dictionary) -> float:
	return 1.0 if u.has("cut") else 0.0


func _bar_goal(u: Dictionary) -> float:
	return 1.0 if waits(u) else 0.0


## Whether unit `u` waits before a corner that is shut.
func waits(u: Dictionary) -> bool:
	return int(u["hold"]) == 0 and int(u["next"]) >= 0 and _shut.has(int(u["next"]))


## Which side of its trap scout `u` stands on (screen): the one it came from.
func _side(u: Dictionary) -> Vector2:
	var way := Vector2.ZERO
	if int(u["came"]) >= 0:
		way = _marks.stage.pixel(_marks.model.corners[int(u["came"])]) - _marks.stage.pixel(_marks.model.corners[int(u["corner"])])
	return way.normalized() if way.length() > 0.01 else Vector2.LEFT


## In how many seconds the ring of the one that frees unit `id` runs through it (less than 0: so long ago).
func _ring_in(id: int) -> float:
	var from := _at(_freed[id])
	var most := 0.01
	for other: int in _freed:
		most = maxf(most, _at(other).distance_to(_at(_freed[other])))
	return look.number(&"HOLD_RING") * _at(id).distance_to(from) / most - _age


## Where the symbol of unit `id` is (px): where it was drawn last, else its corner.
func _at(id: int) -> Vector2:
	if _seen.has(id):
		return _seen[id]
	for u: Dictionary in _now["units"]:
		if int(u["id"]) == id and int(u["corner"]) >= 0:
			return _marks.stage.pixel(_marks.model.corners[int(u["corner"])])
	return Vector2.ZERO


# --- under a unit --------------------------------------------------------------------------

## How far (px) the symbol of unit `u` is off its place: beside the trap it cuts, not on it; up a little as it is free.
func off(u: Dictionary) -> Vector2:
	_turn()
	var id := int(u["id"])
	var out := Vector2.ZERO
	var share: float = _beside.get(id, _cuts(u))
	if share > 0.0:
		out += _side(u) * smoothstep(0.0, 1.0, share) * (look.trap_px * EDGE + look.unit_px * BESIDE) * _marks.k()
	var free := _free_since(u)
	if free >= 0.0 and free < look.number(&"HOLD_HOP_SECONDS"):
		out.y -= look.number(&"HOLD_HOP") * _marks.k() * sin(free / look.number(&"HOLD_HOP_SECONDS") * PI)
	return out


## Seconds since unit `u` got free in this frame (less than 0: not yet; INF: it did not).
func _free_since(u: Dictionary) -> float:
	var id := int(u["id"])
	if _freed.has(id):
		return -_ring_in(id)
	return _age if _was.has(id) and int(_was[id]["hold"]) > 0 and int(u["hold"]) == 0 else INF


## Red streaks behind the bikes on their way: where they were a moment ago.
func streaks(on: CanvasItem) -> void:
	_turn()
	if _marks.stage.near() >= 0.5:
		return
	var r := look.unit_px * _marks.k() * 0.42
	for id: int in _trail:
		var trail: Array = _trail[id]
		for i in trail.size() - 1:
			var left := 1.0 - float(trail[i][1]) / look.number(&"HOLD_STREAK")
			on.draw_line(_marks.stage.pixel(trail[i][0]), _marks.stage.pixel(trail[i + 1][0]), Color(look.enemy, 0.75 * left), maxf(1.0, r * 2.0 * left), true)


## Under the symbol of unit `u` at `at` (px), `r` big: how long it is held.
func below(on: CanvasItem, u: Dictionary, at: Vector2, r: float) -> void:
	_turn()
	var id := int(u["id"])
	_seen[id] = at
	if u["kind"] == "BIKE" and not _was.is_empty() and _marks.walks(id):
		if not _trail.has(id):
			_trail[id] = []
		(_trail[id] as Array).append([_marks.stage.city_point(at), 0.0])
	var held := _marks.held(u)
	if _freed.has(id) and _ring_in(id) > 0.0:
		held = _was.get(id, held)
	var free := _free_since(u)
	var row := at + Vector2(0, r * 1.5)
	if int(held["hold"]) > 0:
		_row(on, u, held, row, APART * _marks.k(), ROUND * _marks.k(), RIM * _marks.k(), true)
		return
	if free < look.number(&"HOLD_POP") and _was.has(id):
		_burst(on, _was[id], row, APART * _marks.k(), ROUND * _marks.k(), free)


## Where unit `u` at `at` (px), `r` big, goes next, unless it is held.
func next(on: CanvasItem, u: Dictionary, at: Vector2, r: float, mates: PackedVector2Array, others: PackedVector2Array) -> void:
	_turn()
	var id := int(u["id"])
	var held := _marks.held(u)
	if _freed.has(id) and _ring_in(id) > 0.0:
		held = _was.get(id, held)
	var free := _free_since(u)
	if int(held["hold"]) <= 0 and int(u["next"]) >= 0 and _now["phase"] == "run" and not _marks.walking():
		_tick(on, u, at, r, mates, others, clampf(free / look.number(&"HOLD_TICK_TURNS"), 0.05, 1.0) if free != INF else 1.0)


## Where unit `u` goes next: an arrow, or a bar when nobody gets in there. `open` = how far it has unfolded.
func _tick(on: CanvasItem, u: Dictionary, at: Vector2, r: float, mates: PackedVector2Array, others: PackedVector2Array, open: float) -> void:
	var way := _marks.model.path([int(u["corner"]), int(u["next"])])
	var d := (_marks.stage.pixel(way[1]) - _marks.stage.pixel(_marks.model.corners[int(u["corner"])])).normalized() * (-1.0 if int(u["back"]) > 0 else 1.0)
	d = _marks._told(u).get("tick", d)
	var bar: float = _bars.get(int(u["id"]), _bar_goal(u))
	var past := 0.0
	for turn in mates.size():  # past the first, then past whom it would lie on now
		var was := past
		for m in mates:
			var on_way := (m - at).dot(d)
			if absf((m - at).cross(d)) < r * TICK_CLEAR and on_way > past and on_way < past + r * TICK_REACH:
				past = on_way
		if past == was:
			break
	var goes := r * TICK_AT + past
	for m in others:  # nor does it touch the next one
		if absf((m - at).cross(d)) < r * TICK_CLEAR and (m - at).dot(d) > past:
			goes = minf(goes, (m - at).dot(d) - r * TICK_OFF)
	if goes < past + r * TICK_LEAST:
		return  # they stand shoulder to shoulder: the one before it says where to
	var tip := at + d * goes
	if Array(ticked).any(func(p: Vector2) -> bool: return p.distance_to(tip) < r):
		return  # one arrow says it for all who go there
	ticked.append(tip)
	var c := Palette.STICKER_DIE_CUT if int(u["id"]) == _marks.first else _marks._tint(u)  # white: only the nearest to the site
	_arrow(on, tip, d, r, bar, open, c)
	var arrows := _marks.stage.props.arrows
	var again := tip + d * r * TICK_AGAIN
	if arrows.added and bar < 0.5 and int(u["back"]) > 0 and int((_was.get(int(u["id"]), {}) as Dictionary).get("back", 0)) <= 0 \
			and not Array(others).any(func(m: Vector2) -> bool: return m.distance_to(again) < r * TICK_OFF):  # our POWER sends it a step further
		_arrow(on, again, d, r * (1.0 + 0.25 * arrows.flick), 0.0, 1.0, c.lerp(Palette.STICKER_DIE_CUT, arrows.flick))
		if arrows.flick > 0.0:
			_bolt(on, again, r * 0.3, (1.0 - arrows.flick) * look.number(&"HOLD_POWER_LIGHT"))


## An arrow with its tip at `tip` (px) that points along `d`, `r` = how big its symbol is, `bar` = how much of a bar it is, `open` = how far it has unfolded.
func _arrow(on: CanvasItem, tip: Vector2, d: Vector2, r: float, bar: float, open: float, c: Color) -> void:
	var side := d.orthogonal() * r * open
	var foot := tip - d * r * lerpf(TICK_LONG, BAR_THICK, bar) * open
	var wide := lerpf(TICK_WIDE, BAR_WIDE, bar)
	var head := lerpf(0.02, BAR_WIDE, bar)
	var rim := r * TICK_RIM * open
	var over := d.orthogonal() * rim
	on.draw_colored_polygon(PackedVector2Array([tip + side * head + d * rim * 1.6 + over * 0.4, tip - side * head + d * rim * 1.6 - over * 0.4, foot - side * wide - d * rim - over * 1.5, foot + side * wide - d * rim + over * 1.5]), Palette.VINYL_INK)
	on.draw_colored_polygon(PackedVector2Array([tip + side * head, tip - side * head, foot - side * wide, foot + side * wide]), c)


## A row of beads in the middle of `at` for unit `u`, held as `held` says: `gap` apart, `big` with a dark `rim` round each (px); `pops`: they come one by one.
func _row(on: CanvasItem, u: Dictionary, held: Dictionary, at: Vector2, gap: float, big: float, rim: float, pops: bool) -> void:
	var id := int(u["id"])
	var c := color_of(held)
	var n := int(held["hold"])
	var new := _marks.since(u)
	var fresh := not _was.is_empty() and new != INF and new >= 0.0
	var late := _late(u) if fresh else INF  # seconds since POWER's bead came
	var shown := n - 1 if fresh and late < 0.0 else n
	var most := _most(u)
	var gone := _age if not fresh and not _freed.has(id) and _was.has(id) and int(_was[id]["hold"]) == n + 1 else INF
	var popping := gone < look.number(&"HOLD_POP")
	var flick := late >= 0.0 and late < look.number(&"HOLD_POWER_LIGHT")
	if shown > most:
		var grown := COUNTED * (_come(new) if fresh and pops else 1.0) * (1.25 if popping or flick else 1.0)
		on.draw_circle(at, rim * grown, Palette.VINYL_INK, true, -1.0, true)
		on.draw_circle(at, big * grown * 1.15, c, true, -1.0, true)
		var font := Palette.display()
		var px := maxi(1, roundi(big * grown * 2.0))
		on.draw_string(font, at + Vector2(-font.get_string_size(str(shown), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5, font.get_ascent(px) * 0.4), str(shown), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.VINYL_INK)
		if flick:
			_bolt(on, at + Vector2(big * grown, 0), big, late)
		return
	var wide := float(shown)  # the row closes up as the last one has gone
	if popping and n < most:
		wide += 1.0 - smoothstep(0.4, 1.0, gone / look.number(&"HOLD_POP"))
	for i in shown:
		var p := at + Vector2((i - (wide - 1.0) * 0.5) * gap, 0)
		var s := 1.0
		if fresh and pops:
			s = _come(new - i * 0.02)
		if fresh and i == n - 1 and late != INF:
			s = _come(late) * (1.25 if flick else 1.0)
		if s <= 0.0:
			continue
		on.draw_circle(p, rim * s, Palette.VINYL_INK, true, -1.0, true)
		on.draw_circle(p, big * s, c, true, -1.0, true)
		if i == n - 1 and flick:
			_bolt(on, p, big, late)
	if popping and n < most:
		_pop(on, at + Vector2((n - (wide - 1.0) * 0.5) * gap, 0), big, c, gone)


## How many beads unit `u` has at most before one bead with the number in it stands for them: fewer on the map where others are held at the same
## corner, whose rows would run into its own.
func _most(u: Dictionary) -> int:
	var crowd := _marks.stage.near() < 0.5 and (_now["units"] as Array).any(func(o: Dictionary) -> bool:
		return int(o["id"]) != int(u["id"]) and int(o["corner"]) == int(u["corner"]) and int(o["hold"]) > 0 and not o["out"])
	return int(look.number(&"HOLD_BEADS_CROWD" if crowd else &"HOLD_BEADS"))


## How big a bead is `since` seconds after it came: it overshoots a little.
func _come(since: float) -> float:
	var s := clampf(since / look.number(&"HOLD_BEAD_COMES"), 0.0, 1.0)
	return s * (1.0 + 0.6 * sin(s * PI))


## All the beads of `held` are gone at once, `since` seconds ago.
func _burst(on: CanvasItem, held: Dictionary, at: Vector2, gap: float, big: float, since: float) -> void:
	var n := int(held["hold"])
	if n > _most(held):
		_pop(on, at, big * COUNTED, color_of(held), since)
		return
	for i in n:
		_pop(on, at + Vector2((i - (n - 1) * 0.5) * gap, 0), big, color_of(held), since)


## A bead that is gone: a ring that opens and thins out.
func _pop(on: CanvasItem, at: Vector2, big: float, c: Color, since: float) -> void:
	var s := clampf(since / look.number(&"HOLD_POP"), 0.0, 1.0)
	if s < 1.0:
		on.draw_arc(at, big * lerpf(1.0, 2.6, s), 0.0, TAU, 14, Color(c, 1.0 - s), maxf(1.0, big * 0.8 * (1.0 - s)), true)


# --- what POWER adds -----------------------------------------------------------------------

## The sites (index) whose POWER makes trap `kind` last a step longer in `frame` (none: the one at hand).
func power_for(kind: String, frame: Dictionary = {}) -> Array[int]:
	var out: Array[int] = []
	var called := String(_marks.model.book.of("sites", "POWER").get("name", ""))
	if called == "" or not String((_marks.model.data.get("trap_words", {}) as Dictionary).get(kind, "")).contains(called):
		return out
	for i in (_marks.model.data["sites"] as Array).size():
		if _marks.model.data["sites"][i]["kind"] == "POWER" and RaidBoardModel.who_at(frame if not frame.is_empty() else _now, i) != "":
			out.append(i)
	return out


## Seconds since the bead that POWER adds to unit `u` came (less than 0: it is still to come; INF: there is none). It comes after everybody has theirs.
func _late(u: Dictionary) -> float:
	if String(u["by"]) == "" or power_for(String(u["by"])).is_empty():
		return INF
	return -_marks.reaches().y - look.number(&"HOLD_POWER_AFTER")


## A small bolt and a blue-white light at the bead at `p` (px), `t` seconds old.
func _bolt(on: CanvasItem, p: Vector2, big: float, t: float) -> void:
	var left := 1.0 - t / look.number(&"HOLD_POWER_LIGHT")
	on.draw_circle(p, big * FLICK, Color(Palette.STICKER_DIE_CUT.lerp(look.trap_color("FOAM"), 0.5), 0.45 * left), true, -1.0, true)
	var out := PackedVector2Array()
	for q in BOLT:
		out.append(p + (q + BOLT_AT) * big)
	on.draw_colored_polygon(out, Palette.STICKER_DIE_CUT)
	out.append(out[0])
	on.draw_polyline(out, Palette.VINYL_INK, maxf(1.0, big * 0.25), true)


# --- under a model -------------------------------------------------------------------------

## Under a model that is held: one bead per step it still holds, in the colour of what holds it. On the map: what is left of a sticker that was cut
## through, and the ring of a commander that frees somebody.
func under_models(on: CanvasItem) -> void:
	_turn()
	_halves(on)
	_ring(on)
	if _marks.stage.near() < 0.5 or (_marks.at_door and _now["phase"] == "done"):  # nobody counts any more
		return
	var k := _marks.k()
	var told := PackedVector2Array()
	for u: Dictionary in _now["units"]:
		var id := int(u["id"])
		var held := _marks.held(u)
		if _freed.has(id) and _ring_in(id) > 0.0:
			held = _was.get(id, held)
		var bursts := _was.has(id) and _free_since(u) < look.number(&"HOLD_POP")
		if (int(held["hold"]) <= 0 and not bursts) or not _marks.spots().has(id) or (_marks.walks(id) and not bursts):
			continue
		var at := _marks.stage.pixel(_marks.spots()[id]) + Vector2(0, BEAD.y * 0.5 * k + _marks.stage.figures.below(id) * _marks.stage.px(1.0))  # clear of its feet
		if Array(told).any(func(p: Vector2) -> bool: return p.distance_to(at) < BEAD.y * 2.4 * k):
			continue  # one tag tells it for all who stand together
		told.append(at)
		if int(held["hold"]) <= 0:
			_burst(on, _was[id], at, BEAD.y * 0.46 * k, BEAD.x * 0.56 * k, _free_since(u))
			continue
		var n := mini(int(look.number(&"HOLD_BEADS")), int(held["hold"]))
		if n == int(held["hold"]):
			var pill := Vector2((n - 1) * BEAD.y * 0.23, 0) * k
			for end: Vector2 in [-pill, pill]:
				on.draw_circle(at + end, BEAD.x * k, Palette.VINYL_INK, true, -1.0, true)
			on.draw_line(at - pill, at + pill, Palette.VINYL_INK, BEAD.x * 2.0 * k)
		_row(on, u, held, at, BEAD.y * 0.46 * k, BEAD.x * 0.56 * k, BEAD.x * 0.8 * k, true)


## The commander's order: a red ring that runs from its star to those it frees, and no further.
func _ring(on: CanvasItem) -> void:
	var takes := look.number(&"HOLD_RING")
	if _freed.is_empty() or _age >= takes:
		return
	var flat := sin(deg_to_rad(look.pitch_deg))
	var from := {}  # commander -> how far its ring goes
	for id: int in _freed:
		from[_freed[id]] = maxf(from.get(_freed[id], 0.0), _at(id).distance_to(_at(_freed[id])))
	var most := 0.01
	for by: int in from:
		most = maxf(most, from[by])
	for by: int in from:
		var r := minf(from[by], most * _age / takes) + look.unit_px * _marks.k()
		var line := PackedVector2Array()
		for i in 49:
			line.append(_at(by) + Vector2.RIGHT.rotated(TAU * i / 48.0) * r * Vector2(1.0, flat))
		on.draw_polyline(line, Palette.VINYL_INK, 8.0 * _marks.k(), true)
		on.draw_polyline(line, look.enemy, 4.5 * _marks.k(), true)


# --- the trap a scout cuts -----------------------------------------------------------------

## The sticker of trap `t` at `at` (px), `r` big, in `color`: with a bite out of it for each step a scout has cut it.
func trap(on: CanvasItem, t: Dictionary, at: Vector2, r: float, color: Color, lift: float, alpha: float) -> void:
	_turn()
	var n := int(t["corner"])
	var bites := bites_at(_now, n, int(look.number(&"HOLD_CUT_STEPS")))
	var way := Vector2.LEFT
	for u: Dictionary in _now["units"]:
		if u.has("cut") and int(u["corner"]) == n:
			way = _side(u)
			if _marks.walks(int(u["id"])):  # it is not there yet
				bites = 0
	if bites == 0:
		RaidBoardGlyphs.trap_sticker(on, t["kind"], at, r, color, lift, 0.0, alpha)
		return
	bitten(on, t["kind"], at, r, color, bites, way)


## A trap's sticker with `bites` out of its rim on the side `way`: what is under it shows there, and its white edge goes round them.
static func bitten(on: CanvasItem, kind: String, at: Vector2, r: float, color: Color, bites: int, way: Vector2) -> void:
	for q: Array in [[EDGE, 0.0, Vector2(0.1, 0.16), Color(Palette.VINYL_EXTRUDE, 0.6)], [EDGE, 0.0, Vector2.ZERO, Palette.STICKER_DIE_CUT], [PRINT, EDGE - PRINT, Vector2.ZERO, color]]:
		for part in _gnawed(sheet(r * float(q[0])), r, bites, way, float(q[1])):
			var there := Transform2D(0.0, at + (q[2] as Vector2) * r) * part
			if not Geometry2D.triangulate_polygon(there).is_empty():  # a torn-off sliver has no inside
				on.draw_colored_polygon(there, q[3])
	RaidBoardGlyphs.piece(on, kind, at - way * GIVES_WAY * bites * r, r * (0.62 - SHRINKS * bites), Palette.VINYL_INK)


## The outline of a sticker `r` big, as it hangs.
static func sheet(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 4:
		for k in 6:
			out.append((Vector2.ONE.rotated(TAU * i / 4.0) * r * (1.0 - CORNER) + Vector2.RIGHT.rotated(TAU * i / 4.0 + PI * 0.5 * k / 5.0) * r * CORNER).rotated(HANGS))
	return out


## `ring` without its first `bites` on the side `way`, each `more` bigger (radii).
static func _gnawed(ring: PackedVector2Array, r: float, bites: int, way: Vector2, more: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = [ring]
	for i in mini(bites, BITES.size()):
		var mid := way.rotated(BITES[i]) * r * BITE_AT * EDGE
		var bite := PackedVector2Array()
		for k in BITE_SIDES:  # torn, not punched
			bite.append(mid + Vector2.RIGHT.rotated(TAU * k / BITE_SIDES) * r * (BITE_R + more) * (1.0 if k % 2 == 0 else 0.86))
		var left: Array[PackedVector2Array] = []
		for part in out:
			for p in Geometry2D.clip_polygons(part, bite):
				if not Geometry2D.is_polygon_clockwise(p):
					left.append(p)
		out = left
	return out


## What is left of a sticker that was cut through in this frame: two halves that fall apart and go grey. No light: it is a loss.
func _halves(on: CanvasItem) -> void:
	var takes := look.number(&"HOLD_HALVES")
	if _cut.is_empty() or _age >= takes:
		return
	var s := _age / takes
	var r := look.trap_px * _marks.k()
	for n: int in _cut:
		var way: Vector2 = _cut[n]["way"]
		var at := _marks.stage.pixel(_marks.model.corners[n])
		var color := look.trap_color(_cut[n]["kind"]).lerp(Palette.DISABLED, smoothstep(0.0, 0.5, s))
		var alpha := 1.0 - smoothstep(0.6, 1.0, s)
		for side: float in [-1.0, 1.0]:
			var over := way.orthogonal() * side
			var half := PackedVector2Array([way * r * 3.0, way * r * 3.0 + over * r * 3.0, -way * r * 3.0 + over * r * 3.0, -way * r * 3.0, -way * r * 0.4 + over * r * 0.12, over * r * -0.1])
			var put := Transform2D(side * TURNS * s, at + (over * 0.6 + Vector2.DOWN * 0.5) * FALLS * r * s * s)
			for q: Array in [[EDGE, 0.0, Palette.STICKER_DIE_CUT], [PRINT, EDGE - PRINT, color]]:
				for part in _gnawed(sheet(r * float(q[0])), r, BITES.size(), way, float(q[1])):
					for p in Geometry2D.intersect_polygons(part, half):
						if p.size() > 2:
							on.draw_colored_polygon(put * p, Color(q[2] as Color, alpha))
