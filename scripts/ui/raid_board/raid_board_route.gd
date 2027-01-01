class_name RaidBoardRoute
extends RefCounted
## The column's way in, in red grease pencil: from where each group stands to the site it goes for, as a hand draws it, and broken where a
## model stands on it. It changes only where the way changed: the wrong part is wiped, the right one written (look.route_wipe, route_write), and
## as they walk it is used up from behind. The marks tell it of each frame (`turn_to`), of the time (`advance`), and lay it (`write`).

const MAX_WAY := 60
## A route is drawn in lengths of this (px at 1080p) and drifts by this, in two slow waves so long (metres): the same street, the same line.
const HAND_STEP := 22.0
const HAND_DRIFT := 2.2
const WAVES := Vector2(390.0, 1050.0)
const ROUTE_GRAIN := 0.6
## How far round a model (share of its height) the pencil keeps off.
const MODEL_R := 0.62
const HEAD := 38.0
## So wide it is (in the pencil's own width).
const WIDE := 1.2
## Under it a dark edge, so wide on each side (px).
const EDGE := 4.0
## Its point stays so far off the sign (in its ring).
const OFF_RING := 1.42
## Its point is so wide (half, in HEAD).
const HEAD_WIDE := 0.62
## A roadblock counts for its point so far back from it, and it stops so far before that (in HEAD).
const BAR_NEAR := 3.0
const BAR_OFF := 0.55
## A dot on it where they stop, so large (px, half), the next one larger; none so near to the point of the arrow (in HEAD).
const STOP_R := 13.0
const NEXT_R := 17.0
const STOPS_OFF := 1.4
## Past a sign it does not go to it makes a bow, so far off its middle (in its size).
const BOW := 2.05
## So far (px) its point stays off the plate under the site's sign.
const PLATE_OFF := 12.0

var _round: Array = []  # what `round_models` was asked last, and what it said
var _broken: Array[PackedVector2Array] = []
var look: RaidBoardLookData
## How far a part has all of them written (0 to 1); less than 0: they write themselves.
var drawn := -1.0
var _flat: Array[Dictionary] = []  # their points and dots: line, from (its share), and head, or at and r (px)
## What has just come down on the wrong part (RaidBoardSlam): {at, gap, kick (px at 1080p): it breaks there, its ends spring apart, stays: seconds they lie there}. The new part is written at
## once then. Empty: it is wiped first.
var cut: Dictionary = {}
var _marks: RaidBoardMarks
## Of each route: way (corners, with those they have passed), gone (how many of them those are), passes (how many more with this frame's
## walk), old (the way before, empty when all of it is right), kept (how many corners at its start and end are the same), whole (nothing of it is: the one before
## is wiped by its own clock, and this one is there once it is written), t (seconds since it changed).
var _lines: Array[Dictionary] = []
var _next: Array = []  # the ways it turns to
var _next_in := 0.0  # in so many seconds; 0: it has
var _was: Array[Dictionary] = []  # what it was before it turned last


func _init(p_marks: RaidBoardMarks) -> void:
	_marks = p_marks
	look = p_marks.look


## What of route `was` (corners) is wrong in route `now`: `gone`, how many corners at its start they have passed; `head` and `tail`, how many
## corners the rest of it shares with `now` at the start and at the end. Head and tail never overlap.
static func change(was: Array, now: Array) -> Dictionary:
	var gone := maxi(0, was.find(now[0])) if not now.is_empty() else 0
	var rest := was.slice(gone)
	var most := mini(rest.size(), now.size())
	var head := 0
	while head < most and rest[head] == now[head]:
		head += 1
	var tail := 0
	while tail < most - head and rest[rest.size() - 1 - tail] == now[now.size() - 1 - tail]:
		tail += 1
	return {"gone": gone, "head": head, "tail": tail}


## The routes are `ways` from this frame on; `jump`: they are there at once; `wait`: seconds the old ones still stand.
func turn_to(ways: Array, jump: bool, wait: float = 0.0) -> void:
	_change()
	if wait > 0.0 and not jump:
		_next = ways
		_next_in = wait
		return
	_turn(ways, jump)


## What it has just turned to waits `wait` seconds more, with the old ones there until then: what shuts the way is seen first.
func hold_back(wait: float) -> void:
	if _next_in > 0.0 or wait <= 0.0 or not _lines.any(func(q: Dictionary) -> bool: return not (q["old"] as Array).is_empty()):
		return
	_next = _lines.map(func(q: Dictionary) -> Array: return q["way"])
	_next_in = wait
	_lines = _was


## What it waited with happens now.
func _change() -> void:
	if _next_in > 0.0:
		_next_in = 0.0
		_turn(_next, false)


func _turn(ways: Array, jump: bool) -> void:
	var before := _lines
	_was = _lines
	_lines = []
	for i in ways.size():
		var now: Array = (ways[i] as Array).slice(0, MAX_WAY)
		var line := {"way": now, "gone": 0, "passes": 0, "old": [], "kept": Vector2i.ZERO, "whole": false, "t": 0.0}
		_lines.append(line)
		if jump or i >= before.size() or now.size() < 2:
			continue
		var was: Dictionary = before[i]
		var passed := int(was["gone"]) + int(was["passes"])
		var left: Array = (was["way"] as Array).slice(passed)
		var d := change(left, now)
		if int(d["head"]) == now.size() and left.size() - int(d["gone"]) == now.size():  # the same way, only shorter
			line["way"] = was["way"]
			line["gone"] = passed
			line["passes"] = d["gone"]
		elif left.size() > 1:
			line["old"] = left.slice(int(d["gone"]))
			line["kept"] = Vector2i(d["head"], d["tail"])
			line["whole"] = int(d["head"]) < 2 and int(d["tail"]) == 0


## Whether it changes just now: then it has to be laid again.
func moving() -> bool:
	return _next_in > 0.0 or _lines.any(func(q: Dictionary) -> bool: return not (q["old"] as Array).is_empty() or int(q["passes"]) > 0)


func advance(delta: float) -> void:
	if _next_in > 0.0:
		if delta < _next_in:
			_next_in -= delta
			return
		delta -= _next_in
		_change()
	for q in _lines:
		q["t"] = float(q["t"]) + delta
		if float(q["t"]) >= _changes():
			q["old"] = []
		if int(q["passes"]) > 0 and not _marks.walking():
			q["gone"] = int(q["gone"]) + int(q["passes"])
			q["passes"] = 0


## Seconds a change takes.
func _changes() -> float:
	return look.route_wipe + look.route_write if cut.is_empty() else maxf(look.route_write, float(cut["stays"]) + look.route_wipe)


## All of it is there at once.
func finish() -> void:
	advance(INF)


## Lays the routes of the frame in `pencil`.
func write(pencil: PencilSet) -> void:
	_flat.clear()
	for i in _lines.size():
		_write(pencil, i, _lines[i])


func _write(pencil: PencilSet, i: int, q: Dictionary) -> void:
	var way: Array = q["way"]
	var gone := int(q["gone"])
	var ahead := gone + int(q["passes"])
	if way.size() - ahead < 2 or (_next_in <= 0.0 and _sent_back(int(way[ahead]))):
		return  # sent back: the arrows on the street say where it goes
	var from := 0.0
	var walked := 0.0
	if _marks.stage.near() > 0.5:  # it starts past the model
		way = way.slice(ahead)
		from = _marks.stage.px(look.body_high * _marks.stage.bulk * 0.7)
	else:
		walked = lerpf(_length(way, gone), _length(way, ahead), _marks.walk_share())
	var on_map := _marks.stage.near() <= 0.5
	var px := _pixels(way)
	if on_map:
		px = at_sign(px, int(way[-1]))
	var stop := 0.0 if on_map else look.site_px * (look.site_big * RaidBoardMarks.CROSS_R * 1.3 + 0.6) * _marks.k()
	var total := PencilShapes.length_of(px)
	if total - walked <= stop + HEAD * 1.5 * _marks.k():
		return
	var shaft := by_hand(PencilShapes.trim(px, minf(from, (total - stop) * 0.5), total - stop), i)
	var long := PencilShapes.length_of(shaft)
	var strokes := PencilShapes.arrow(shaft, HEAD * _marks.k(), i + 1)
	if on_map:  # its point lies on it, flat
		strokes = [PencilShapes.trim(shaft, 0.0, long - HEAD * 0.7 * _marks.k())]
	var old: Array = q["old"]
	if not old.is_empty():
		var kept: Vector2i = q["kept"]
		var t: float = q["t"]
		var here := _middle(way, kept, total - stop) * long
		var fresh := [PencilShapes.trim(shaft, here.x, here.y)] as Array[PackedVector2Array]
		if kept.y == 0:  # it goes somewhere else: its point is new too
			fresh.append_array(strokes.slice(1))
			strokes = [] as Array[PackedVector2Array]
		else:
			strokes[0] = PencilShapes.trim(shaft, here.y, long)
		if kept.x > 1:
			strokes.push_front(PencilShapes.trim(shaft, 0.0, here.x))
		_lay(pencil, "route%d_new" % i, fresh, i, clampf((t - (look.route_wipe if cut.is_empty() else 0.0)) / look.route_write, 0.0, 1.0))
		var opx := at_sign(_pixels(old), int(old[-1])) if on_map else _pixels(old)
		var olong := PencilShapes.length_of(opx) - stop
		if olong > maxf(stop, HEAD * _marks.k()) and not q["whole"]:
			var before := by_hand(PencilShapes.trim(opx, 0.0, olong), i)
			var there := _middle(old, kept, olong) * PencilShapes.length_of(before)
			var wrong := PencilShapes.trim(before, there.x, there.y)
			if cut.is_empty():
				_lay(pencil, "route%d_old" % i, [wrong] as Array[PackedVector2Array], i, 1.0, clampf(t / look.route_wipe, 0.0, 1.0))
			else:
				var ends := _torn(wrong) if wrong.size() > 1 else ([] as Array[PackedVector2Array])  # the new way may leave nothing of the old one
				for e in ends.size():
					_lay(pencil, "route%d_end%d" % [i, e], [ends[e]] as Array[PackedVector2Array], i, 1.0, clampf((t - float(cut["stays"])) / look.route_wipe, 0.0, 1.0))
	if strokes.is_empty():
		return
	var line := _lay(pencil, "route%d" % i, strokes, i, drawn if drawn >= 0.0 else (1.0 if q["whole"] else PencilSet.AUTO))
	line.wiped_share = clampf(walked / (total - stop) * long / maxf(1.0, line.total_length()), 0.0, 1.0)
	if on_map and _next_in <= 0.0 and old.is_empty():
		_lay_flat(way.slice(ahead), shaft, line)


## The point of the way they walk, that goes along `shaft` (px), and the dots on it: flat, on its middle. Each is there once `line` has got to it.
func _lay_flat(way: Array, shaft: PackedVector2Array, line: GreasePencilMark) -> void:
	var long := PencilShapes.length_of(shaft)
	var tip := shaft[-1]
	var d := RaidBoardMarks.along(shaft, long - HEAD * _marks.k()).direction_to(tip)
	var foot := tip - d * HEAD * _marks.k()
	var side := d.orthogonal() * HEAD * HEAD_WIDE * _marks.k()
	_flat.append({"line": line, "shaft": PencilShapes.trim(shaft, 0.0, long - HEAD * 0.7 * _marks.k())})
	_flat.append({"line": line, "from": 0.98, "head": PackedVector2Array([tip, foot + side, foot - side])})
	if _marks.walking():
		return  # the dots come with the next frame
	for at in stops(way, shaft):
		_flat.append({"line": line, "from": at.z / way.size(), "at": Vector2(at.x, at.y), "r": (NEXT_R if at.z == 1.0 else STOP_R) * _marks.k()})


## Draws on `ci` the dark edge under the ways, as far as they are written and not yet walked.
func draw_bed(ci: CanvasItem) -> void:
	for q in _flat:
		if q.has("shaft") and is_instance_valid(q["line"]):
			var line := q["line"] as GreasePencilMark
			var long := PencilShapes.length_of(q["shaft"])
			var part := PencilShapes.trim(q["shaft"], long * line.wiped_share, long * line.progress)
			if part.size() > 1:
				ci.draw_polyline(part, Palette.VINYL_EXTRUDE, line.width() + EDGE * 2.0 * _marks.k(), true)


## Draws on `ci` the dots, or (`heads`) the points of the ways.
func draw_flat(ci: CanvasItem, heads: bool) -> void:
	for q in _flat:
		if q.has("shaft") or q.has("head") != heads or not is_instance_valid(q["line"]) or (q["line"] as GreasePencilMark).progress < float(q["from"]):
			continue
		if heads:
			RaidBoardGlyphs.outline(ci, q["head"], Palette.VINYL_EXTRUDE, 5.0 * _marks.k())
			ci.draw_colored_polygon(q["head"], Palette.PENCIL_THREAT)
		else:
			ci.draw_circle(q["at"], float(q["r"]) + EDGE * _marks.k(), Palette.VINYL_EXTRUDE, true, -1.0, true)
			ci.draw_circle(q["at"], q["r"], Palette.PENCIL_THREAT, true, -1.0, true)


## Where on `shaft` (px) who walks `way` stops: x, y, z after how many streets. That is the end of their next step, and wherever a turn of theirs ends;
## the corners they only pass have none, nor has the site.
func stops(way: Array, shaft: PackedVector2Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var f := _marks.frame()
	var turn := maxi(0, int(f["round"]) - (1 if f["phase"] == "run" else 0))
	var left := _marks.stage.in_use.turn_long(turn) - (float(f["step"]) if f["phase"] == "run" else 0.0)
	var long := PencilShapes.length_of(shaft)
	var gone := 0.0
	for n in range(1, way.size() - 1):
		gone += _marks.stage.in_use.cost(int(way[n - 1]), int(way[n]))
		var ends := gone >= left
		while gone >= left:
			turn += 1
			left += _marks.stage.in_use.turn_long(turn)
		if n > 1 and not ends:
			continue
		var corner := _marks.stage.pixel(_marks.model.corners[int(way[n])])
		var best := INF
		var at := corner
		var past := 0.0
		var far := 0.0
		for j in range(1, shaft.size()):
			var p := Geometry2D.get_closest_point_to_segment(corner, shaft[j - 1], shaft[j])
			if p.distance_to(corner) < best - 0.01:
				best = p.distance_to(corner)
				at = p
				far = past + shaft[j - 1].distance_to(p)
			past += shaft[j - 1].distance_to(shaft[j])
		if far < long - HEAD * STOPS_OFF * _marks.k():
			out.append(Vector3(at.x, at.y, n))
	return out


## `px` with a bow round every sign of ours it passes and does not go to: the shorter way round.
func _bowed(px: PackedVector2Array, goal: int) -> PackedVector2Array:
	var sites: Array = _marks.model.data["sites"]
	var out := px
	for i in sites.size():
		var t := _marks.aimed_at(i)
		if t >= 0 and int(_marks.model.data["targets"][t]["corner"]) == goal:
			continue
		var mid := _marks.site_pixel(i)
		var r := _marks.site_r(i) * BOW
		if out.size() < 2 or out[0].distance_to(mid) <= r or out[-1].distance_to(mid) <= r:
			continue
		var into := -1
		var from := -1
		for j in range(1, out.size()):
			if Geometry2D.get_closest_point_to_segment(mid, out[j - 1], out[j]).distance_to(mid) < r - 0.1:
				into = j if into < 0 else into
				from = j
		if into < 0:
			continue
		var a := out[into - 1].lerp(out[into], maxf(0.0, Geometry2D.segment_intersects_circle(out[into - 1], out[into], mid, r)))
		var b := out[from].lerp(out[from - 1], maxf(0.0, Geometry2D.segment_intersects_circle(out[from], out[from - 1], mid, r)))
		var turn := wrapf((b - mid).angle() - (a - mid).angle(), -PI, PI)
		var way := out.slice(0, into)
		var n := maxi(2, ceili(absf(turn) / 0.3))
		for j in n + 1:
			way.append(mid + (a - mid).rotated(turn * j / n))
		way.append_array(out.slice(from))
		out = way
	return out


## `line` (px) as it lies when it is broken at `cut`: its two ends, each from the break on, sprung aside.
func _torn(line: PackedVector2Array) -> Array[PackedVector2Array]:
	var at: Vector2 = cut["at"]
	var gap := float(cut["gap"]) * _marks.k()
	var long := PencilShapes.length_of(line)
	var there := 0.0
	var best := INF
	var step := gap * 0.25
	for i in ceili(long / step) + 1:
		var off := RaidBoardMarks.along(line, minf(long, i * step)).distance_to(at)
		if off < best:
			best = off
			there = minf(long, i * step)
	var out: Array[PackedVector2Array] = []
	if best > gap * 2.0:  # it did not go through here
		return [line]
	for side: float in [-1.0, 1.0]:
		var end := PencilShapes.trim(line, 0.0, there - gap) if side < 0.0 else PencilShapes.trim(line, there + gap, long)
		if end.size() < 2:
			continue
		if side < 0.0:
			end.reverse()
		var whole := by_hand(end, 1)
		var off := (whole[0] - at).normalized().orthogonal() * float(cut["kick"]) * _marks.k()
		for i in whole.size():
			whole[i] += off * pow(maxf(0.0, 1.0 - whole[i].distance_to(whole[0]) / (gap * 4.0)), 2.0) if i > 0 else off
		out.append(whole)
	return out


## From where to where (shares of its first `long` px) route `way` is not what the other one is: past the `kept.x` corners they share at the
## start, before the `kept.y` at the end.
func _middle(way: Array, kept: Vector2i, long: float) -> Vector2:
	return (Vector2(_length(way, maxi(0, kept.x - 1)), _length(way, way.size() - maxi(1, kept.y))) / long).clamp(Vector2.ZERO, Vector2.ONE)


func _lay(pencil: PencilSet, key: String, strokes: Array[PackedVector2Array], i: int, progress: float = PencilSet.AUTO, wiped: float = 0.0) -> GreasePencilMark:
	strokes = strokes.filter(func(s: PackedVector2Array) -> bool: return s.size() > 1)
	var line := pencil.stroke(key, round_models(strokes), GreasePencilMark.Ink.THREAT, progress, wiped, false, i + 1, i == 0, WIDE)
	line.edge_grain = ROUTE_GRAIN  # wax, as our own yellow is
	line.core_break = ROUTE_GRAIN
	return line


## Whether one of those at corner `n`, where the route starts, was sent back.
func _sent_back(n: int) -> bool:
	return (_marks.frame()["units"] as Array).any(func(u: Dictionary) -> bool: return int(u["corner"]) == n and not u["out"] and int(u["back"]) > 0)


## The way `px`, that goes to corner `n`: straight down its street to the site there, up to the ring of its sign or its plate, whichever it meets first; where the
## sign stands beside, into the corner itself. Without a target there it is as it was.
func at_sign(px: PackedVector2Array, n: int) -> PackedVector2Array:
	px = _bowed(px, n)
	var targets: Array = _marks.model.data["targets"]
	for t in targets.size():
		if int(targets[t]["corner"]) != n or px.size() < 2:
			continue
		var mid := _marks.target_pixel(t)
		var ring := look.site_px * look.site_big * RaidBoardMarks.CROSS_R * OFF_RING * _marks.k()
		var plate := _marks.heaps.name_box(mid, targets[t]["name"]).grow(PLATE_OFF * _marks.k()) if _marks.heaps.life_px(targets[t]["name"]) > 0.0 else Rect2()
		for i in range(1, px.size()):
			var a := px[i - 1]
			var into := INF
			var share := Geometry2D.segment_intersects_circle(a, px[i], mid, ring)
			if share >= 0.0:
				into = share * a.distance_to(px[i])
			var ends := [plate.position, Vector2(plate.end.x, plate.position.y), plate.end, Vector2(plate.position.x, plate.end.y)]
			for j in 4 if plate.has_area() else 0:
				var hit: Variant = Geometry2D.segment_intersects_segment(a, px[i], ends[j], ends[(j + 1) % 4])
				if hit != null:
					into = minf(into, a.distance_to(hit))
			if into != INF:
				var out := px.slice(0, i)
				out.append(a.move_toward(px[i], into))
				return _before_bars(out)
		var inside := px[-1].distance_to(mid) < ring or plate.has_point(px[-1])
		return PackedVector2Array([px[0], px[0]]) if inside else px  # they stand at it: there is no way to draw
	return px


## `px` up to the first roadblock on its last piece: its point never lies on one.
func _before_bars(px: PackedVector2Array) -> PackedVector2Array:
	var long := PencilShapes.length_of(px)
	var end := long
	for e: float in _marks.frame()["roadblocks"]:
		var bar := _marks.bar_at(int(e))[0]
		var past := 0.0
		for i in range(1, px.size()):
			var p := Geometry2D.get_closest_point_to_segment(bar, px[i - 1], px[i])
			var at := past + px[i - 1].distance_to(p)
			if p.distance_to(bar) < look.barrier_px * 0.4 * _marks.k() and at > long - HEAD * BAR_NEAR * _marks.k():
				end = minf(end, at - HEAD * BAR_OFF * _marks.k())
			past += px[i - 1].distance_to(px[i])
	return px if end >= long or end <= HEAD * 2.0 * _marks.k() else PencilShapes.trim(px, 0.0, end)


## Where (px) a way of theirs comes to the sign of target `t`; INF: none does.
func enters(t: int) -> Vector2:
	for q in _lines:
		var way: Array = q["way"]
		if way.size() > 1 and int(way[-1]) == int(_marks.model.data["targets"][t]["corner"]):
			return at_sign(_pixels(way), int(way[-1]))[-1]
	return Vector2.INF


## How far (px) `p` is from the nearest way they still have before them on the map; INF without one.
func off(p: Vector2) -> float:
	return off_lines(p, ahead())


## The ways they still have before them on the map (px). Whoever asks for many places reads them once.
func ahead() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for q in _lines:
		out.append(at_sign(_pixels((q["way"] as Array).slice(int(q["gone"]) + int(q["passes"]))), int((q["way"] as Array).back()) if not (q["way"] as Array).is_empty() else -1))
	return out


## How far (px) `p` is from the nearest of `lines`; INF without one.
static func off_lines(p: Vector2, lines: Array[PackedVector2Array]) -> float:
	var out := INF
	for px in lines:
		for i in range(1, px.size()):
			out = minf(out, p.distance_to(Geometry2D.get_closest_point_to_segment(p, px[i - 1], px[i])))
	return out


## The last of each way they still have before them, on the map, as places (px) nothing should be written on: `far` px back from its end, each `half` wide.
func ends(far: float, half: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for q in _lines:
		var px := at_sign(_pixels((q["way"] as Array).slice(int(q["gone"]) + int(q["passes"]))), int((q["way"] as Array).back()) if not (q["way"] as Array).is_empty() else -1)
		var long := PencilShapes.length_of(px)
		var d := 0.0
		while px.size() > 1 and d < minf(far, long):
			out.append(Rect2(RaidBoardMarks.along(px, long - d), Vector2.ZERO).grow(half))
			d += half * 2.0
	return out


func _pixels(way: Array) -> PackedVector2Array:
	var px := PackedVector2Array()
	for p in _marks.model.path(way):
		px.append(_marks.stage.pixel(p))
	return px


## How long (px) the first `n` streets of `way` are.
func _length(way: Array, n: int) -> float:
	return PencilShapes.length_of(_pixels(way.slice(0, n + 1))) if n > 0 else 0.0


## `px` as a hand draws it: it drifts a little and takes its corners round. Counted from its end, and by where in the city it is, so what
## two ways share looks the same in both.
func by_hand(px: PackedVector2Array, seed: int) -> PackedVector2Array:
	var step := HAND_STEP * _marks.k()
	var long := PencilShapes.length_of(px)
	var out := PackedVector2Array([px[0]])
	var steps := ceili(long / step)
	var far := PackedFloat64Array()
	for i in range(steps, -1, -1):
		far.append(long - i * step)
	var on := RaidBoardMarks.alongs(px, far)
	for i in range(1, steps):
		var way := (on[i + 1] - on[i - 1]).normalized()
		var p := on[i]
		var at := _marks.stage.city_point(p)
		out.append(p + way.orthogonal() * (sin((at.x + at.y * 0.7) * TAU / WAVES.x + seed) + 0.6 * sin((at.y - at.x * 0.6) * TAU / WAVES.y + seed * 2.0)) * HAND_DRIFT * _marks.k())
	out.append(px[px.size() - 1])
	return out


## `lines` (px) broken where a model stands on them, so nothing is drawn over the light it wears.
func round_models(lines: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	if _marks.stage.near() <= 0.5:
		return lines
	var r := _marks.stage.px(look.body_high * _marks.stage.bulk * MODEL_R)
	var out: Array[PackedVector2Array] = []
	var stand := PackedVector2Array()  # the middles of the models (px)
	for at: Vector2 in _marks.spots().values():
		stand.append(_marks.stage.pixel(at) - Vector2(0, r * 0.8))
	var here := [lines, r, stand]
	if here == _round:
		return _broken
	for line in lines:
		var near := PackedVector2Array()  # those it can come to
		var box := PencilShapes.bounds(line).grow(r + 1.0)
		for at in stand:
			if box.has_point(at):
				near.append(at)
		var run := PackedVector2Array()
		var long := PencilShapes.length_of(line)
		var steps := maxi(1, ceili(long / (r * 0.12)))
		var far := PackedFloat64Array()
		for i in steps + 1:
			far.append(long * i / steps)
		var on := RaidBoardMarks.alongs(line, far)
		for i in steps + 1:
			var p := on[i]
			var free := true
			for at in near:
				if p.distance_to(at) <= r:
					free = false
					break
			if free:
				run.append(p)
			if (not free or i == steps) and not run.is_empty():
				if run.size() > 2 or long < r:
					out.append(run)
				run = PackedVector2Array()
	_round = here
	_broken = out
	return out
