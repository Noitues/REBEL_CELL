class_name RaidBoardFan
extends RefCounted
## Where the stickers of our traps lie on the map. One lies on its corner. Where they lie so close that they hide the red line between them, they fan out
## beside the street, each with a short pointer to its corner; so does one whose corner is under the large sign of a place they come for. One that has gone aside stays there as long as its place is free.

## So near (in the size of a sticker) another one makes it a stack.
const CLOSE := 2.9
## It is tried in so many directions, so far off its corner (in its size).
const WAYS := 16
const FAR: Array[float] = [1.7, 2.3, 2.9]
const FAR_OF_SIGN: Array[float] = [1.7, 2.3, 2.9, 3.6, 4.4, 5.2]
## So much room (in its size, from its middle) it wants to the red line, to another sticker and to a street in play.
const OFF_RED := 1.75
const OFF_OTHER := 2.5
const OFF_STREET := 1.0
## What a px too near costs, and a px of way.
const RED_COSTS := 20.0
const OTHER_COSTS := 20.0
const STREET_COSTS := 1.0
## The lines of a sign's crosshair reach so far (in its ring); a px on it, on the plate or a roadblock beside it costs so much.
const SIGN_LONG := 1.1
const SIGN_COSTS := 30.0

var _marks: RaidBoardMarks
var _known: Array = []
var _red: Array[PackedVector2Array] = []  # the red line, and the streets in play (px)
var _streets: Array[PackedVector2Array] = []
var _signs: Array[Vector3] = []  # the large signs: where (px), and how far they reach
var _boxes: Array[Rect2] = []  # the plate and the roadblocks (px)
var _offs: Dictionary[int, Vector2] = {}  # corner -> how far it lies off it (px at 1080)


func _init(marks: RaidBoardMarks) -> void:
	_marks = marks


## Where the sticker of the trap on corner `n` lies (px).
func at(n: int) -> Vector2:
	return _marks._at(n) + off(n)


## How far (px) it lies off its corner; down in the street they all lie on it.
func off(n: int) -> Vector2:
	if _marks.stage.near() >= 0.5:
		return Vector2.ZERO
	_lay()
	return (_offs.get(n, Vector2.ZERO) as Vector2) * _marks.k() * (1.0 - smoothstep(0.05, 0.5, _marks.stage.near()))


## How far (px at 1080) it lay off its corner in the picture before: for one that was just sprung.
func last(n: int) -> Vector2:
	return _offs.get(n, Vector2.ZERO)


func _lay() -> void:
	var f := _marks.frame()
	if _marks.stage.near() > 0.05:
		return
	var now := [f, roundf(_marks.stage.px(100.0)), _marks.walking(), _marks.still]
	if not _known.is_empty() and is_same(_known[0], now[0]) and _known[1] == now[1] and _known[2] == now[2] and _known[3] == now[3]:
		return
	_known = now
	var r := _marks.look.trap_px * _marks.k()
	var corners: Array[int] = []
	for t: Dictionary in f["traps"]:
		corners.append(int(t["corner"]))
	IdSort.sort_ids(corners)
	_read_signs(f)
	var covered := corners.filter(func(n: int) -> bool: return _on_sign(_marks._at(n), r) > 0.0)
	_red = _marks.route.ahead() if corners.size() > 1 or not covered.is_empty() else ([] as Array[PackedVector2Array])
	_streets = []
	var were := _offs
	_offs = {}
	var lies := {}
	for n in corners:
		lies[n] = _marks._at(n)
	for n in corners:
		var home := _marks._at(n)
		if not covered.has(n) and not corners.any(func(o: int) -> bool: return o != n and _marks._at(o).distance_to(home) < r * CLOSE):
			continue
		if were.has(n) and _costs(n, home + were[n] * _marks.k(), lies, r) < r:
			_offs[n] = were[n]
			lies[n] = home + were[n] * _marks.k()
			continue
		var least := _costs(n, home, lies, r)
		if RaidBoardRoute.off_lines(home, _red) >= r * OFF_RED and not covered.has(n):
			continue  # it hides nothing of the red line
		for far in FAR if not covered.has(n) else FAR_OF_SIGN:
			for i in WAYS:
				var by := Vector2.from_angle(TAU * i / WAYS) * r * far
				var costs := by.length() + _costs(n, home + by, lies, r)
				if costs < least - 0.5:
					least = costs
					_offs[n] = by / _marks.k()
					lies[n] = home + by


func _read_signs(f: Dictionary) -> void:
	_signs = []
	_boxes = []
	if f["phase"] == "crew" or _marks._over_now:
		return
	for i in (_marks.model.data["sites"] as Array).size():
		if _marks.aimed_at(i) >= 0 and _marks.ring_r(i) > _marks.site_r(i):
			var at := _marks.site_pixel(i)
			_signs.append(Vector3(at.x, at.y, _marks.ring_r(i) * SIGN_LONG))
	for t in (_marks.model.data["targets"] as Array).size():
		var called: String = _marks.model.data["targets"][t]["name"]
		if _marks.heaps.life_px(called) > 0.0:
			_boxes.append(_marks.heaps.name_box(_marks.target_pixel(t), called))
	for e: float in f["roadblocks"]:
		_boxes.append(_marks.bar_box(int(e)))


## How far (px) a sticker of size `r` at `p` lies on a large sign.
func _on_sign(p: Vector2, r: float) -> float:
	var out := 0.0
	for s in _signs:
		out += maxf(0.0, s.z + r - p.distance_to(Vector2(s.x, s.y)))
	return out


func _costs(n: int, p: Vector2, lies: Dictionary, r: float) -> float:
	var out := maxf(0.0, r * OFF_RED - RaidBoardRoute.off_lines(p, _red)) * RED_COSTS + _on_sign(p, r) * SIGN_COSTS
	for box in _boxes if not _signs.is_empty() else ([] as Array[Rect2]):
		out += maxf(0.0, r - p.distance_to(p.clamp(box.position, box.end))) * SIGN_COSTS
	for o: int in lies:
		if o != n:
			out += maxf(0.0, r * OFF_OTHER - p.distance_to(lies[o])) * OTHER_COSTS
	if _streets.is_empty():
		for e in _marks.stage.in_use.light.size():
			if _marks.stage.in_use.light[e] > 0.0:
				var line := PackedVector2Array()
				for q in _marks.model.course(e):
					line.append(_marks.stage.pixel(q))
				_streets.append(line)
	for line in _streets:
		out += maxf(0.0, r * OFF_STREET - RaidBoardRoute.off_lines(p, [line] as Array[PackedVector2Array])) * STREET_COSTS
	var room := Rect2(Vector2.ZERO, _marks.size).grow(-r)
	out += p.distance_to(p.clamp(room.position, room.end)) * RED_COSTS
	for panel in _marks.keep_clear:
		if panel.grow(r).has_point(p):
			out += r * RED_COSTS
	return out
