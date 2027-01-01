class_name RaidBoardSlam
extends RaidBoardPart
## A roadblock comes down on the map with all its weight (board docs/storyboards/raid/roadblock.md, D): it lands, the ground jumps and dust runs out from under it, a car that was on its
## way there brakes too late and nudges it. In the picture in which it lands their line breaks at it, and the way round is written at once. View only; RaidBoardRams draws the
## bar, RaidBoardRoute the line. Its numbers are in content/config/raid_shots/hand.tres.

## A car seen from above: half its width and half its length (shares of the bar), and how far its lamps shine.
const CAR := Vector2(0.17, 0.33)
const BEAM := 1.7
const PUFFS := 20
const DEEP_ENOUGH := RaidBoardWallMarks.DEEP

var _e := -1  # the street it came down on
var _t := INF
var _side := 1.0  # the car comes from there along the street's own way
var _car := false
var _from := -1  # the corner their old line came to the bar from, -1: it did not go through here
var _struck := false


func _n(key: StringName) -> float:
	return view.look.number(key)


func opening(_model: RaidBoardModel) -> void:
	_stop()


func _stop() -> void:
	if _e >= 0:
		_rams().nudges.erase(_e)
	_e = -1
	_t = INF


func finishes() -> void:
	_stop()


func _rams() -> RaidBoardRams:
	for p in view._parts:
		if p is RaidBoardRams:
			return p
	return null


## The street a roadblock came down on between frames `before` and `now`, -1: on none.
static func came(before: Dictionary, now: Dictionary) -> int:
	if before.is_empty() or now["did"] != "roadblock":
		return -1
	for e: float in now["roadblocks"]:
		if not (before["roadblocks"] as Array).has(e):
			return int(e)
	return -1


## The corner from which a line of frame `f` runs into street `e`, -1 when none does.
func comes_from(f: Dictionary, e: int) -> int:
	var street: Dictionary = view.model.data["streets"][e]
	var ends := [int(street["a"]), int(street["b"])]
	for way: Array in f["routes"]:
		for i in range(1, way.size()):
			if ends.has(int(way[i - 1])) and ends.has(int(way[i])):
				return int(way[i - 1])
	return -1


## Their line stands until the bar has landed on it.
func waits(before: Dictionary, now: Dictionary) -> Dictionary:
	var e := came(before, now)
	return {"line": view.look.slap_seconds} if e >= 0 and before["routes"] != now["routes"] and not Settings.reduce_motion else {}


func shown(before: Dictionary, now: Dictionary, jump: bool) -> void:
	_stop()
	view.marks.route.cut = {}
	var e := came(before, now)
	if e < 0 or jump or Settings.reduce_motion or view.stage.near() > 0.05:
		return
	_e = e
	_t = 0.0
	_struck = false
	_from = comes_from(before, e)
	var m := view.model.middle(e)
	_side = 1.0
	if _from >= 0:  # the car comes the other way
		_side = -signf((view.model.corners[_from] - m[0]).dot(m[1]))
		view.marks.route.cut = {"at": view.marks.bar_at(e)[0], "gap": view.look.barrier_px * _n(&"SLAM_GAP"), "kick": view.look.barrier_px * _n(&"SLAM_KICK"), "stays": _n(&"SLAM_ENDS")}
	var long := PencilShapes.length_of(view.model.course(e))
	_car = view.stage.px(long) * 0.5 > view.look.barrier_px * view.marks.k() * (CAR.y * 2.0 + 0.4)


func advance(delta: float) -> void:
	if _e < 0:
		return
	_t += delta
	var lands := view.look.slap_seconds
	if _t >= lands and not _struck:
		_struck = true
		view.marks.hits.knock(Vector2(0.0, 1.0), _n(&"SLAM_KNOCK"))
	var since := _t - _n(&"SLAM_NUDGE")
	if _car and since > 0.0:  # it gives, and stands a little askew from then on until the next frame
		var gives := (1.0 - exp(-since * 16.0)) * (1.0 + 0.5 * exp(-since * 7.0) * cos(since * 26.0))
		_rams().nudges[_e] = _way() * -_side * _n(&"SLAM_GIVES") * view.marks.k() * gives * (1.0 - smoothstep(0.0, 1.0, (_t - _n(&"SLAM_GONE") + 0.3) / 0.3))
	if _t >= _n(&"SLAM_GONE"):
		_stop()


## The way the street runs on the screen.
func _way() -> Vector2:
	return view.marks.bar_at(_e)[1]


func draws(layer: StringName, on: Control) -> void:
	if _e < 0 or layer != &"under":
		return
	var share := 1.0 - view.stage.near()
	var at := view.marks.bar_at(_e)
	var bar := view.look.barrier_px * view.marks.k() * share
	if share < 0.05 or not RaidBoardGlyphs.is_seen(at[0], at[1], bar * 4.0):
		return
	_draw_dust(on, at[0], at[1], bar)
	if _car:
		_draw_car(on, at[0], at[1] * _side, bar)


## The street's edges jump, and dust runs out from under the bar to both sides.
func _draw_dust(on: Control, at: Vector2, way: Vector2, bar: float) -> void:
	var t := (_t - view.look.slap_seconds) / _n(&"SLAM_DUST")
	if t < 0.0 or t >= 1.0:
		return
	var out := 1.0 - pow(1.0 - t, 3.0)
	var tone := view.look.dust_color
	for i in PUFFS:
		var side := 1.0 if i % 2 == 0 else -1.0
		var across := (i / (PUFFS - 1.0) - 0.5) * 1.15
		var far := lerpf(0.2, 0.55 + 0.5 * RaidBoardEffects.luck(i * 7 + _e), out)
		var p := at + way.orthogonal() * bar * across * (1.0 + 0.25 * out) + way * side * bar * far
		on.draw_circle(p, bar * (0.09 + 0.12 * RaidBoardEffects.luck(i * 3 + _e)) * (0.6 + 0.8 * out), Color(tone, 0.95 * pow(1.0 - t, 1.5)))
	var shake := sin(t * 34.0) * exp(-t * 5.0) * bar * 0.09
	for side: float in [-1.0, 1.0]:
		var edge := PackedVector2Array()
		for i in 13:
			var s := (i / 12.0 - 0.5) * 2.0
			edge.append(at + way * bar * 2.6 * s + way.orthogonal() * side * bar * 0.62 + way.orthogonal() * shake * (1.0 - absf(s)) * (1.0 if i % 2 == 0 else -1.0))
		on.draw_polyline(edge, Color(view.look.border, 0.8 * (1.0 - t)), 2.0 * view.marks.k(), true)


## Where the front of the car is before the bar (shares of its length) at `t`: it comes fast, brakes late, touches, and backs off again.
func _car_at(t: float) -> float:
	var touch := _n(&"SLAM_NUDGE")
	var stands := DEEP_ENOUGH
	if t < touch:
		var left := touch - t
		return stands + 1.1 * left / touch * 2.6 * lerpf(1.0, 0.45, smoothstep(0.35, 0.0, left))
	var off := maxf(0.0, t - _n(&"SLAM_BACKS"))
	return stands + _n(&"SLAM_OFF") * off * off


func _draw_car(on: Control, at: Vector2, way: Vector2, bar: float) -> void:
	var t := _t
	var seen := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.0, 1.0, (t - _n(&"SLAM_GONE") + 0.3) / 0.3))
	if seen <= 0.0:
		return
	var brakes := t > _n(&"SLAM_BRAKES") and t < _n(&"SLAM_BACKS")
	var nudge: Vector2 = _rams().nudges.get(_e, Vector2.ZERO)
	var front := at + nudge + way * bar * _car_at(t)
	var skew := 0.14 * smoothstep(_n(&"SLAM_BRAKES"), _n(&"SLAM_NUDGE"), t)  # it slews as it brakes
	var back := way.rotated(skew)
	var side := back.orthogonal()
	var w := side * bar * CAR.x
	var l := back * bar * CAR.y * 2.0
	var k := view.marks.k()
	for s: float in [-1.0, 1.0]:  # its lamps on the road, up to the bar
		var lamp := front + w * s * 0.7
		var far := minf(BEAM, maxf(0.0, _car_at(t) - DEEP_ENOUGH) + 0.05) * bar
		if far > 2.0:
			on.draw_primitive(PackedVector2Array([lamp, lamp - back * far + side * far * 0.22, lamp - back * far - side * far * 0.22]), PackedColorArray([Color(Palette.STICKER_DIE_CUT, 0.55 * seen), Color(Palette.STICKER_DIE_CUT, 0.0), Color(Palette.STICKER_DIE_CUT, 0.0)]), PackedVector2Array())
	if t > _n(&"SLAM_BRAKES"):  # its tyres write how late it was
		var far := maxf(0.0, _car_at(_n(&"SLAM_BRAKES")) - _car_at(minf(t, _n(&"SLAM_NUDGE")))) * bar
		for s: float in [-1.0, 1.0]:
			on.draw_line(at + way * bar * DEEP_ENOUGH + l * 0.8 + w * s * 0.8, at + way * bar * DEEP_ENOUGH + l * 0.8 + w * s * 0.8 + way * far, Color(Palette.VINYL_INK, 0.7 * seen), 3.0 * k, true)
	var body := PackedVector2Array([front - w * 0.75, front + w * 0.75, front + w + l * 0.14, front + w + l * 0.9, front + w * 0.8 + l, front - w * 0.8 + l, front - w + l * 0.9, front - w + l * 0.14])
	RaidBoardGlyphs.outline(on, body, Color(Palette.VINYL_EXTRUDE, seen), 3.0 * k)
	on.draw_colored_polygon(body, Color(Palette.TEXT_MID, seen))
	on.draw_colored_polygon(PackedVector2Array([front - w * 0.7 + l * 0.3, front + w * 0.7 + l * 0.3, front + w * 0.6 + l * 0.75, front - w * 0.6 + l * 0.75]), Color(Palette.VINYL_INK, seen))
	for s: float in [-1.0, 1.0]:
		var tail := front + l + w * s * 0.6
		if brakes:
			on.draw_primitive(PackedVector2Array([tail, tail + back * bar * 0.7 + side * bar * 0.26, tail + back * bar * 0.7 - side * bar * 0.26]), PackedColorArray([Color(view.look.enemy, 0.7 * seen), Color(view.look.enemy, 0.0), Color(view.look.enemy, 0.0)]), PackedVector2Array())
		on.draw_line(tail - w * 0.25, tail + w * 0.25, Color(view.look.enemy.lightened(0.3 if brakes else 0.0), seen), (4.0 if brakes else 2.5) * k)
