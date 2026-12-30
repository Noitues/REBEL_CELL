class_name RaidHouseKit
extends RefCounted
## Builds the house at a raid's site from inked, gritty low-poly parts (metres, y up): walls of crooked triangles, windows with depth,
## boxes, pipes, cables. What a part is, and which window lights it, travels with every point (raid_house.gdshader).

## What a part is: CUSTOM1.x.
enum Part { WALL, PANE, SHUTTER, NEON, LAMP, ROOF, CLOTH, IRON, PAVING, SIGN }

## A side that is no edge is this far off.
const NOT_NEAR := 1000.0
## How far a pane lies behind its wall, and how much its frame is wide.
const DEEP := 0.75
const FRAME := 0.42

var _st := SurfaceTool.new()
var _wobble: float
var _part := Part.WALL
var _order := 2.0  # when the window that lights this turns (0 first, 1 last; 2 = none does)
var _seed := 0.0
var _mid := Vector3.ZERO  # that window's middle, its half size, and the way along its wall
var _half := Vector2.ZERO
var _along := Vector3.RIGHT
var _n := 0
## Every window: [its middle, its half size, its order].
var windows: Array[Array] = []


func _init(wobble: float) -> void:
	_wobble = wobble
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		_st.set_custom_format(i, SurfaceTool.CUSTOM_RGBA_FLOAT)


func commit() -> ArrayMesh:
	return _st.commit()


## The next parts are `part`, of number `seed` (its flicker, its dirt), lit by no window.
func use(part: Part, seed_no: float = 0.0) -> void:
	_part = part
	_seed = seed_no
	_order = 2.0
	_half = Vector2.ZERO


## Where point `p` really is: a little off, the same for every part that meets there.
func _off(p: Vector3) -> Vector3:
	var q := (p * 4.0).round()
	return p + Vector3(_luck(q, 1.0), _luck(q, 5.0) * 0.6, _luck(q, 9.0)) * _wobble


static func _luck(q: Vector3, salt: float) -> float:
	return fposmod(sin(q.dot(Vector3(12.9898, 78.233, 37.719)) + salt * 4.1414) * 43758.5453, 1.0) - 0.5


## A triangle that looks along `n`; `hard[i]`: the side opposite corner `i` is inked; `outs`: the way out at each corner (zero: no line round it).
func tri(at: Array[Vector3], hard: Array[bool], n: Vector3, color: Color, outs: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]) -> void:
	var order := [0, 1, 2]
	if (at[1] - at[0]).cross(at[2] - at[0]).dot(n) > 0.0:
		order = [0, 2, 1]
	_n += 1
	var tone := fposmod(sin(_n * 91.7) * 4375.85, 1.0)
	for i: int in order:
		var far := Color(NOT_NEAR, NOT_NEAR, NOT_NEAR, 1.0)
		for k in 3:
			if hard[k]:
				far[k] = at[i].distance_to(Geometry3D.get_closest_point_to_segment_uncapped(at[i], at[(k + 1) % 3], at[(k + 2) % 3])) if i == k else 0.0
		var to := at[i] - _mid
		_st.set_color(color)
		_st.set_normal(n)
		_st.set_uv(Vector2(outs[i].x, outs[i].y))
		_st.set_uv2(Vector2(outs[i].z, tone))
		_st.set_custom(0, far)
		_st.set_custom(1, Color(_part, _order, _seed, 0.0))
		_st.set_custom(2, Color(to.dot(_along), to.y, _half.x, _half.y))
		_st.add_vertex(_off(at[i]))


## A four-sided face; `sides[i]`: the side from corner i to the next is inked.
func quad(q: Array[Vector3], n: Vector3, color: Color, sides: Array[bool] = [true, true, true, true], outs: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]) -> void:
	tri([q[0], q[1], q[2]], [sides[1], false, sides[0]], n, color, [outs[0], outs[1], outs[2]])
	tri([q[0], q[2], q[3]], [sides[2], sides[3], false], n, color, [outs[0], outs[2], outs[3]])


## The same without ink, broken into four crooked facets round a point of its own, each tilted a little.
func rough(q: Array[Vector3], n: Vector3, color: Color) -> void:
	var share := 0.5 + _luck(q[0] + q[2], 3.0) * 0.4
	var mid := q[0].lerp(q[2], share).lerp(q[1].lerp(q[3], share), 0.5)
	for i in 4:
		var a := q[i]
		var b := q[(i + 1) % 4]
		var lean := n + Vector3(_luck(a + b, 2.0), _luck(a + b, 4.0), _luck(a + b, 6.0)) * 0.16
		tri([a, b, mid], [false, false, false], lean.normalized() if lean.dot(n) > 0.0 else n, color)


## A box round `at`, `size` big, turned by `turn` (radians), inked and lined all round.
func box(at: Vector3, size: Vector3, color: Color, turn: Vector3 = Vector3.ZERO) -> void:
	var b := Basis.from_euler(turn)
	var s := size * 0.5
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = 1.0
			var q: Array[Vector3] = []
			var outs: Array[Vector3] = []
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var corner := n + u * c.x + v * c.y
				q.append(at + b * (corner * s))
				outs.append(b * corner)
			quad(q, b * n, color, [true, true, true, true], outs)


## Something round and upright: `sides` faces from radius `low` at `foot` to radius `high`, `up` metres higher, and its lid.
func drum(foot: Vector3, low: float, high: float, up: float, color: Color, sides: int = 10) -> void:
	var top := foot + Vector3(0, up, 0)
	for k in sides:
		var a := Vector3(cos(TAU * k / sides), 0, sin(TAU * k / sides))
		var b := Vector3(cos(TAU * (k + 1) / sides), 0, sin(TAU * (k + 1) / sides))
		var lift := Vector3(0, 1, 0)
		quad([foot + a * low, foot + b * low, top + b * high, top + a * high], ((a + b) * up + lift * (low - high) * 2.0).normalized(), color, [true, false, true, false], [a - lift, b - lift, b + lift, a + lift])
		if high > 0.05:
			tri([top + a * high, top + b * high, top], [false, false, true], Vector3.UP, color)


## A thin bar from `a` to `b`, `thick` metres.
func bar(a: Vector3, b: Vector3, thick: float, color: Color) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	var side := d.cross(Vector3.UP if absf(d.normalized().y) < 0.9 else Vector3.RIGHT).normalized() * thick * 0.5
	var over := side.cross(d).normalized() * thick * 0.5
	var ring: Array[Vector3] = [side + over, over - side, -side - over, side - over]
	for k in 4:
		var p := ring[k]
		var q := ring[(k + 1) % 4]
		quad([a + p, a + q, b + q, b + p], (p + q).normalized(), color, [false, false, false, false], [p.normalized(), q.normalized(), q.normalized(), p.normalized()])


## A cable from `a` to `b` that hangs `sag` metres down in its middle.
func cable(a: Vector3, b: Vector3, sag: float, thick: float, color: Color) -> void:
	var last := a
	for k in range(1, 9):
		var s := k / 8.0
		var p := a.lerp(b, s) - Vector3(0, sag * 4.0 * s * (1.0 - s), 0)
		bar(last, p, thick, color)
		last = p


## A wall's piece `wide` x `high` with its lower left corner at `foot`, running along `along` and looking along `out`, with a window of
## `size` in it, `lift` metres over its foot, that turns when `order` comes.
func window(foot: Vector3, along: Vector3, out: Vector3, wide: float, high: float, size: Vector2, lift: float, order: float, seed_no: float, wall: Color, trim: Color, part: Part = Part.PANE) -> void:
	_order = order
	_seed = seed_no
	_half = size * 0.5
	_along = along
	_mid = foot + along * wide * 0.5 + Vector3.UP * (lift + size.y * 0.5)
	windows.append([_mid, _half, order])
	var up := Vector3.UP
	var a := foot
	var b := foot + along * wide
	var c := b + up * high
	var d := a + up * high
	var l := _mid - along * _half.x - up * _half.y
	var r := l + along * size.x
	var s := r + up * size.y
	var t := l + up * size.y
	_part = Part.WALL
	rough([a, b, r, l], out, wall)
	rough([b, c, s, r], out, wall)
	rough([c, d, t, s], out, wall)
	rough([d, a, l, t], out, wall)
	var inward := -out * DEEP
	quad([l, r, r + inward, l + inward], up, wall.darkened(0.2), [true, false, true, false])
	quad([t, s, s + inward, t + inward], -up, wall.darkened(0.6), [true, false, true, false])
	quad([l, t, t + inward, l + inward], along, wall.darkened(0.3), [true, false, true, false])
	quad([r, s, s + inward, r + inward], -along, wall.darkened(0.45), [true, false, true, false])
	_part = part
	quad([l + inward, r + inward, s + inward, t + inward], out, wall)
	if part == Part.PANE:
		_part = Part.IRON
		var at := _mid - out * (DEEP - 0.12)
		var turn := Vector3(0, atan2(out.x, out.z), 0)
		box(at + up * size.y * 0.12, Vector3(size.x, FRAME * 0.6, 0.2), trim.darkened(0.45), turn)
		if size.x > 3.2:
			box(at, Vector3(FRAME * 0.6, size.y, 0.2), trim.darkened(0.45), turn)
		_part = Part.WALL
		box(_mid - up * (_half.y + 0.28) + out * 0.25, Vector3(size.x + 1.0, 0.5, 1.1), trim, turn)
		box(_mid + up * (_half.y + 0.3) + out * 0.08, Vector3(size.x + 0.7, 0.6, 0.6), trim.darkened(0.12), turn)
	use(Part.WALL)


## A bare piece of wall.
func plain(foot: Vector3, along: Vector3, out: Vector3, wide: float, high: float, color: Color) -> void:
	var b := foot + along * wide
	rough([foot, b, b + Vector3.UP * high, foot + Vector3.UP * high], out, color)
