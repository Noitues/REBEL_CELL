class_name RaidLine
extends RefCounted
## The one red line of a raid on its way to a place, in city metres (docs/storyboards/transitions/group_cityraid.md): dashed while it is only known, solid
## once it is real, one stroke over the city, and laid down into the streets they will walk when the camera tips over them. Pure maths; `strokes` gives what a
## pencil draws. A line is never changed after it is made.

const PIECES := 48
## How far the one stroke bows aside, as a share of its length.
const BOW := 0.12
## The front of the line lies down first: the last piece starts this share of the time later.
const LAG := 0.6

var _city := PackedVector2Array()
var _streets := PackedVector2Array()


## From `start` to `target`; `way` = the streets they take (empty: only the stroke is known). `down`: it lies in them from the start,
## for the map has shown it there before.
func _init(start: Vector2, target: Vector2, way: PackedVector2Array = PackedVector2Array(), down: bool = false) -> void:
	var bow := (target - start).orthogonal() * BOW
	_city = even(PencilShapes.bezier(start, (start + target) * 0.5 + bow, target))
	_streets = even(way) if way.size() > 1 else _city
	if down:
		_city = _streets


## The line in city metres, `laid` (0 to 1) of the way down into the streets.
func at(laid: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in PIECES + 1:
		var u := float(i) / PIECES
		out.append(_city[i].lerp(_streets[i], smoothstep(0.0, 1.0, clampf(laid * (1.0 + LAG) - u * LAG, 0.0, 1.0))))
	return out


## What the pencil draws, by key: the solid part ("come", with its head once all of it is solid) and the dashes of the rest ("dash0" ...). `px` = the line on
## the screen; `solid` 0 to 1; the ends keep `clear` px (x at the start, y at the target); `dash` = its length and the step to the next.
static func strokes(px: PackedVector2Array, solid: float, clear: Vector2, dash: Vector2, head: float) -> Dictionary:
	var out := {}
	var line := PencilShapes.trim(px, clear.x, PencilShapes.length_of(px) - clear.y)
	var long := PencilShapes.length_of(line)
	if solid >= 1.0:
		out["come"] = PencilShapes.arrow(line, head, 5)
		return out
	var run := solid * long
	if solid > 0.0:
		var done: Array[PackedVector2Array] = [PencilShapes.trim(line, 0.0, run)]
		out["come"] = done
	var n := 0
	while run + dash.x * 0.33 < long:
		var one: Array[PackedVector2Array] = [PencilShapes.trim(line, run, minf(run + dash.x, long))]
		out["dash%d" % n] = one
		run += dash.y
		n += 1
	return out


## The thin dashes of one way among several: the first `share` of them, the last with its head once all are there. `dash` = its length and the step to the next.
static func dashes(px: PackedVector2Array, share: float, clear: Vector2, dash: Vector2, head: float) -> Array[Array]:
	var line := PencilShapes.trim(px, clear.x, PencilShapes.length_of(px) - clear.y)
	var long := PencilShapes.length_of(line)
	var out: Array[Array] = []
	var many := maxi(1, floori((long - dash.x) / dash.y) + 1)
	for i in ceili(share * many):
		var to := long - (many - 1 - i) * dash.y  # the last one ends at the place
		var one := PencilShapes.trim(line, maxf(to - dash.x, 0.0), to)
		out.append(PencilShapes.arrow(one, head, 5) if i == many - 1 else [one])
	return out


## Whether one of `strokes` comes into `r`.
static func meets(strokes: Array, r: Rect2) -> bool:
	return strokes.any(func(s: PackedVector2Array) -> bool:
		return range(s.size()).any(func(i: int) -> bool: return r.has_point(s[i]) or (i > 0 and r.has_point(s[i].lerp(s[i - 1], 0.5)))))


## `line` as PIECES + 1 points, evenly along it.
static func even(line: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var long := PencilShapes.length_of(line)
	var k := 0
	var gone := 0.0
	for i in PIECES + 1:
		var want := long * i / PIECES
		while k < line.size() - 2 and gone + line[k].distance_to(line[k + 1]) < want:
			gone += line[k].distance_to(line[k + 1])
			k += 1
		out.append(line[k].move_toward(line[k + 1], want - gone))
	return out
