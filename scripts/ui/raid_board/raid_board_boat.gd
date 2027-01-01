class_name RaidBoardBoat
extends RaidBoardPart
## The HARBOR takes evidence away as a new group comes (board site_powers): once they stand on their corner its marker beats, a boat leaves the quay
## with its lamp on, two sheets tear off the evidence and land on its deck, and it is gone behind the next bridge. It is not burned: no fire. It
## never holds anything up; a press or the next frame ends it. Its numbers are in content/config/raid_shots/above.tres.

const BOAT := "boat"
## The boat: its half width (share of its length), where its cabin and its lamp are (shares of half its length, 1: the bow).
const BEAM := 0.21
const CABIN := Vector2(-0.62, -0.08)
const LAMP_AT := 0.62
const OUTLINE := 4.5
## The wake: so far apart it ends (lengths of the boat).
const WAKE_WIDE := 0.42
## A sheet: its size (px at 1080p) and the lines on it; how far aside it flies (share of its way); its size on the deck (shares of the boat's length).
const SHEET := Vector2(20, 27)
const LINES := 4
const ARC := 0.16
const ON_DECK := Vector2(0.24, 0.3)
## So close (px at 1080p) to the edge of the picture or a panel the boat does not start.
const ROOM := 26.0
## The bank is looked at in pieces this long (px) when a free stretch of river is searched.
const PIECE := 12.0

var _t := INF  # seconds since the marker beat; less than 0: it is still to come
var _took := 0
var _site := -1
var _way := PackedVector2Array()  # where it goes (city metres)
var _bridged := false  # it ends behind a bridge
var _counted := false
var _middle := PackedVector2Array()  # of the river


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_t = INF
	_middle.clear()


## How many sheets the boat takes with frame `f`.
static func takes_of(f: Dictionary) -> int:
	return int(f["boat"]["took"]) if f.get("boat") is Dictionary and not (f["boat"] as Dictionary).is_empty() else 0


func shows(_before: Dictionary, _frame: Dictionary, _jump: bool) -> void:
	_end()


## The new group is on its way: its sheets stay on the stack until the boat comes for them.
func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_took = takes_of(now)
	if jump or before.is_empty() or _took <= 0:
		return
	_site = RaidBoardSites.site_of(view.model, now, BOAT, Vector2.ZERO)
	if Settings.reduce_motion or _site < 0:
		return
	view.fuse.keep(_took)
	_t = -1.0
	_counted = false
	_way.clear()


## Everything it does has happened.
func _end() -> void:
	if _t == INF:
		return
	_t = INF
	if not _counted:
		view.fuse.give(_took)
	_counted = true


## A press is never only for the boat.
func pressed() -> bool:
	if _t >= 0.0:
		_end()
	return false


func advance(delta: float) -> void:
	if _t == INF:
		return
	if _t < 0.0:
		if view.cues.running() or view.marks.walking() or view.at_event() or view.stage.near() > 0.0:
			return
		_t = 0.0
		_course()
		view.marks.site_beat(_site)
		return
	_t += delta
	if not _counted and _t >= _n(&"BOAT_COUNTS"):
		_counted = true
		view.fuse.give(_took)
	if _t >= _n(&"BOAT_SECONDS"):
		_end()


# --- where it goes --------------------------------------------------------------------------

## The middle of the river (city metres), from its one end to the other.
static func middle_of(river: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var half := river.size() / 2
	for i in half:
		var least := INF
		var there := river[i]
		for j in range(half, river.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(river[i], river[j], river[j + 1])
			var far := q.distance_squared_to(river[i])
			if far < least:
				least = far
				there = q
		out.append((river[i] + there) * 0.5)
	return out


## The stretch of `line` (px) that begins at its free point nearest to `from` and goes the way that is longer free, `most` px at most; empty when it
## is not even `least` px long. `is_free`: whether a point of the picture can be seen.
static func stretch(line: PackedVector2Array, from: Vector2, least: float, most: float, is_free: Callable) -> PackedVector2Array:
	var fine := PackedVector2Array()
	for i in line.size() - 1:
		var n := maxi(1, ceili(line[i].distance_to(line[i + 1]) / PIECE))
		for j in n:
			fine.append(line[i].lerp(line[i + 1], float(j) / n))
	var start := -1
	for i in fine.size():
		if is_free.call(fine[i]) and (start < 0 or fine[i].distance_to(from) < fine[start].distance_to(from)):
			start = i
	var best := PackedVector2Array()
	for step: int in [1, -1] if start >= 0 else []:
		var out := PackedVector2Array([fine[start]])
		var long := 0.0
		var i := start + step
		while i >= 0 and i < fine.size() and long < most and is_free.call(fine[i]):
			long += fine[i].distance_to(out[-1])
			out.append(fine[i])
			i += step
		if PencilShapes.length_of(out) > PencilShapes.length_of(best):
			best = out
	return best if PencilShapes.length_of(best) >= least else PackedVector2Array()


## Along the river where it can be seen near the site, to the next bridge; else from the site towards the river, out of the picture.
func _course() -> void:
	if _middle.is_empty():
		_middle = middle_of(view.model.city.river)
	var k := view.marks.k()
	var walls := _panels()
	var seen := Rect2(Vector2.ZERO, view.size).grow(-ROOM * k)
	var is_free := func(p: Vector2) -> bool: return seen.has_point(p) and not walls.any(func(r: Rect2) -> bool: return r.grow(ROOM * k).has_point(p))
	var from := _site_at()
	var line := PackedVector2Array()
	for p in _middle:
		line.append(view.stage.pixel(p))
	var way := stretch(line, from.clamp(seen.position, seen.end), _n(&"BOAT_LEAST") * k, _n(&"BOAT_FAR") * k, is_free)
	_bridged = false
	if way.is_empty() or way[0].distance_to(from.clamp(seen.position, seen.end)) > _n(&"BOAT_NEAR") * k:
		var to := line[0]
		for p in line:
			if p.distance_to(from) < to.distance_to(from):
				to = p
		way = PackedVector2Array([from, from + (to - from).normalized() * _n(&"BOAT_FAR") * k])
	else:
		way = _to_bridge(way)
	_way.clear()
	for p in way:
		_way.append(view.stage.city_point(p))


## `way` (px) as far as the first bridge of the city over it that is not at its very beginning.
func _to_bridge(way: PackedVector2Array) -> PackedVector2Array:
	var city := view.model.city
	var out := PackedVector2Array([way[0]])
	var long := 0.0
	for i in range(1, way.size()):
		long += way[i].distance_to(way[i - 1])
		for e in city.kinds.size() if long > _n(&"BOAT_LEAST") * view.marks.k() else 0:
			if city.kinds[e] != RaidBoardCity.Kind.BRIDGE:
				continue
			for j in city.courses[e].size() - 1:
				var hit: Variant = Geometry2D.segment_intersects_segment(way[i - 1], way[i], view.stage.pixel(city.courses[e][j]), view.stage.pixel(city.courses[e][j + 1]))
				if hit != null:
					out.append(hit)
					_bridged = true
					return out
		out.append(way[i])
	return out


## What covers the map: the order, the hand, the crew, the evidence and the big button.
func _panels() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c: Control in [view._paper, view._hand, view.crew, view.fuse, view.go, view.page_tab, view._extra]:
		if c != null and c.visible:
			var r := c.get_rect()
			for q in c.get_children():
				if q is Control and (q as Control).visible:
					r = r.merge(Rect2(c.position + (q as Control).position, (q as Control).size))
			out.append(r)
	return out


func _site_at() -> Vector2:
	var s: Dictionary = view.model.data["sites"][_site]
	return view.stage.pixel(Vector2(s["x"], s["y"]))


# --- drawing --------------------------------------------------------------------------------

func draws(layer: StringName, on: Control) -> void:
	if _t < 0.0 or _t == INF or _way.size() < 2 or view.stage.near() > 0.0:
		return
	if layer == &"pieces":
		_boat(on)
		_marker(on)
	elif layer == &"symbols":
		for i in _took:
			_sheet(on, i)


## How far along its way the boat is (px from its beginning) `t` seconds after the beat, and that way in the picture.
func _course_at(t: float) -> Array:
	var way := PackedVector2Array()
	for p in _way:
		way.append(view.stage.pixel(p))
	var share := clampf((t - _n(&"BOAT_GOES")) / (_n(&"BOAT_SECONDS") - _n(&"BOAT_GOES")), 0.0, 1.0)
	var over := _n(&"BOAT_PX") * view.marks.k()  # until its stern is through as well
	return [way, (PencilShapes.length_of(way) + over) * share * lerpf(share, 1.0, 0.55)]


## The place and the direction `far` px along `way`; past its end it goes straight on.
static func _on_way(way: PackedVector2Array, far: float) -> Array[Vector2]:
	var long := PencilShapes.length_of(way)
	var part := PencilShapes.trim(way, clampf(far - 6.0, 0.0, long - 12.0), clampf(far + 6.0, 12.0, long))
	var dir := (part[part.size() - 1] - part[0]).normalized()
	if far <= long:
		return [PencilShapes.trim(way, 0.0, maxf(far, 0.5))[-1], dir]
	return [way[way.size() - 1] + dir * (far - long), dir]


func _boat(on: Control) -> void:
	var k := view.marks.k()
	var q := _course_at(_t)
	var way: PackedVector2Array = q[0]
	var at := _on_way(way, q[1])
	var half := _n(&"BOAT_PX") * k * 0.5
	var a := at[1] * half
	var b := at[1].orthogonal() * half * 2.0 * BEAM
	var hull := PackedVector2Array([at[0] - a - b * 0.7, at[0] + a * 0.35 - b, at[0] + a, at[0] + a * 0.35 + b, at[0] - a + b * 0.7])
	var wake: Array[PackedVector2Array] = []
	var run := minf(float(q[1]), _n(&"WAKE_PX") * k)
	for side: float in [-1.0, 1.0] if run > half else []:
		var line := PackedVector2Array()
		for i in 8:
			var s := i / 7.0
			var w := _on_way(way, float(q[1]) - half * 0.8 - run * s)
			line.append(w[0] + w[1].orthogonal() * side * half * 2.0 * lerpf(BEAM * 0.6, WAKE_WIDE, s))
		wake.append(line)
	var over: Variant = null
	if _bridged:  # what is past the bridge is not seen
		var end := _on_way(way, PencilShapes.length_of(way))
		var wide := end[1].orthogonal() * half * 40.0
		over = PackedVector2Array([end[0] - wide, end[0] + wide, end[0] + wide - end[1] * half * 40.0, end[0] - wide - end[1] * half * 40.0])
	for line in wake:
		for part: PackedVector2Array in [line] if over == null else Geometry2D.intersect_polyline_with_polygon(line, over):
			if part.size() > 1:
				on.draw_polyline(part, Palette.VINYL_EXTRUDE, 6.0 * k, true)
				on.draw_polyline(part, view.look.plan_line, 2.5 * k, true)
	_fill(on, hull, over, true, view.look.border)
	var c := at[1].orthogonal() * half * 2.0 * BEAM * 0.55
	_fill(on, PackedVector2Array([at[0] + a * CABIN.x - c, at[0] + a * CABIN.y - c, at[0] + a * CABIN.y + c, at[0] + a * CABIN.x + c]), over, false, Palette.VINYL_INK)
	for i in _took:
		if _t >= _n(&"SHEET_GOES") + i * _n(&"SHEET_APART") + _n(&"SHEET_FLIES"):
			var mid := at[0] + a * (0.12 + 0.05 * i)
			var u := at[1].rotated(0.35 - 0.6 * i) * half * ON_DECK.x
			var v := u.orthogonal() * ON_DECK.y / ON_DECK.x
			_fill(on, PackedVector2Array([mid - u - v, mid + u - v, mid + u + v, mid - u + v]), over, false, Palette.PAPER)
	var lamp := at[0] + a * LAMP_AT
	if over == null or Geometry2D.is_point_in_polygon(lamp, over):
		on.draw_circle(lamp, 13.0 * k, Color(view.look.lamp, 0.3), true, -1.0, true)
		on.draw_circle(lamp, 4.0 * k, Palette.STICKER_DIE_CUT, true, -1.0, true)


## A piece of the boat, as much of it as `over` (px, or null: all) leaves.
func _fill(on: Control, shape: PackedVector2Array, over: Variant, lined: bool, color: Color) -> void:
	var k := view.marks.k()
	for part: PackedVector2Array in [shape] if over == null else Geometry2D.intersect_polygons(shape, over):
		if lined:
			RaidBoardGlyphs.outline(on, part, Palette.VINYL_EXTRUDE, OUTLINE * 2.0 * k)
			RaidBoardGlyphs.outline(on, part, Palette.STICKER_DIE_CUT, OUTLINE * k)
		on.draw_colored_polygon(part, color)


## The site's own marker where the map leaves it out: a panel may lie near it, or it is not in the picture; then it stands at the quay.
func _marker(on: Control) -> void:
	var at := _site_at()
	var k := view.marks.k()
	var r := view.look.site_px * k * (1.0 + view.marks.beat_of(_site))
	var marks := view.marks
	var inside := Rect2(Vector2.ZERO, view.size).grow(-r).has_point(at)
	if inside and not marks.keep_clear.any(func(q: Rect2) -> bool: return q.grow(view.look.site_px * k).has_point(at)):
		return
	if not inside or _panels().any(func(q: Rect2) -> bool: return q.grow(r * 0.6).has_point(at)):
		var way: PackedVector2Array = _course_at(0.0)[0]
		var side := _on_way(way, 0.0)[1].orthogonal()
		at = way[0] + side * r * 1.7 * (1.0 if (way[0] + side).distance_to(view.size * 0.5) < way[0].distance_to(view.size * 0.5) else -1.0)
	on.draw_circle(at + Vector2(0, 4) * k, r, Palette.VINYL_EXTRUDE, true, -1.0, true)
	on.draw_circle(at, r, Palette.STICKER_DIE_CUT, true, -1.0, true)
	on.draw_circle(at, r * 0.86, view.look.border, true, -1.0, true)
	RaidBoardGlyphs.site(on, "HARBOR", at, r * 0.56, Palette.VINYL_INK)


## Sheet `i` on its way from the stack to the deck: it tears off, turns over as it flies, and lies there; the boat takes it along.
func _sheet(on: Control, i: int) -> void:
	var k := view.marks.k()
	var goes := _n(&"SHEET_GOES") + i * _n(&"SHEET_APART")
	var share := (_t - goes) / _n(&"SHEET_FLIES")
	if share <= 0.0 or share >= 1.0:
		return
	var all := maxf(1.0, float(view.model.data["evidence"]))
	var from := view.fuse.position + view.fuse.place_of(1.0 - (int(view.marks.frame()["evidence"]) + _took - i - 0.5) / all) + Vector2(0, SHEET.y * 0.5)
	var q := _course_at(goes + _n(&"SHEET_FLIES"))
	var to := _on_way(q[0], q[1])[0]
	var along := share * share * (3.0 - 2.0 * share)
	var aside := (to - from).orthogonal() * ARC  # by way of the middle of the picture: the panels stand at its edges
	if aside.dot(view.size * 0.5 - (from + to) * 0.5) < 0.0:
		aside = -aside
	var at := from.lerp(to, along) + aside * sin(along * PI)
	var turned := cos(share * TAU * 1.5 + i)
	on.draw_set_transform(at, lerpf(0.0, 1.9 + i, share), Vector2(maxf(0.2, absf(turned)), 1.0) * k * lerpf(1.6, 0.8, along))
	on.draw_rect(Rect2(-SHEET * 0.5 - Vector2.ONE * 3.0, SHEET + Vector2.ONE * 6.0), Palette.VINYL_EXTRUDE)
	on.draw_rect(Rect2(-SHEET * 0.5, SHEET), Palette.PAPER if turned > 0.0 else Palette.PAPER_ALT)
	for j in LINES if turned > 0.0 else 0:
		var y := -SHEET.y * 0.5 + 5.0 + j * 5.5
		on.draw_line(Vector2(-SHEET.x * 0.35, y), Vector2(SHEET.x * (0.35 if j % 2 == 0 else 0.12), y), Color(Palette.INK, 0.6), 1.6)
	on.draw_set_transform(Vector2.ZERO)
