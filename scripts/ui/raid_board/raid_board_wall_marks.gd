class_name RaidBoardWallMarks
extends RefCounted
## How roadblocks look on the raid's map: a striped bar across its street, one stripe for every step a truck still needs for it, so it wears as
## it is rammed; broken in two when it is through; the print it leaves where it was lifted; the chained wreck a GARAGE puts behind it.
## Drawing only, in px: RaidBoardRams says what is there.

## A bar's depth, a stripe's share of its cell, how far stripes lean (shares of the length).
const DEEP := 0.16
const STRIPE := 0.46
const LEAN := 0.05
## Half an edge, and how far the bar stands over its shadow (px at 1080p).
const EDGE := 5.0
const SHADOW := 4.0
## A bar that has lost stripes is so long at least.
const LEAST := 0.42
## The halves of a broken one: how far they skid (shares of the length), how much they turn (radians).
const SKID := 0.34
const TURN := 0.5
const DASHES := 5
## How far the leaves of an open gate have run out past their posts (share of a leaf).
const SLID := 0.75
## A gate that is rammed breaks open in the middle: so much of each leaf is off, and lies so far beyond it (shares of a leaf, of the length).
const BREAK := 0.34
const SCRAP := 0.5


## How long a bar with `left` of `full` stripes is (1: whole).
static func length_of(left: int, full: int) -> float:
	return 1.0 if left >= full else lerpf(LEAST, 1.0, float(left) / maxf(1.0, full))


## A roadblock at `at` (px) across a street that runs along `dir`, `length` px long when it is whole, with `left` of its `full` stripes.
static func bar(ci: CanvasItem, at: Vector2, dir: Vector2, length: float, left: int, full: int, color: Color, k: float) -> void:
	if not RaidBoardGlyphs.is_seen(at, dir, length):
		return
	var a := dir.orthogonal() * length * 0.5
	var t := dir * length * DEEP
	var long := length_of(left, full)
	var from := at - a  # it stands on the kerb of one side and is eaten from the other
	var to := from + a * 2.0 * long
	var box := PackedVector2Array([from - t, to - t, to + t, from + t])
	if left < full:  # torn, not cut
		box = PackedVector2Array([from - t, to - t, to - t * 0.35 - a * 0.16, to + t * 0.1 + a * 0.04, to + t * 0.5 - a * 0.12, to + t - a * 0.02, from + t])
	_plate(ci, box, color, k)
	var n := maxi(1, left)
	for i in n:
		var q := from + a * 2.0 * long * (i + 0.25) / n
		var w := a * 2.0 * long / n * STRIPE
		var lean := a * LEAN * 2.0
		var stripe := PackedVector2Array([q - t - lean, q + w - t - lean, q + w + t + lean, q + t + lean])
		if not Geometry2D.triangulate_polygon(stripe).is_empty():  # so small, or from its edge, that it has no inside
			ci.draw_colored_polygon(stripe, Palette.VINYL_INK)


## Nothing where it is seen from its edge, as the leaf of a bridge for a moment.
static func _plate(ci: CanvasItem, box: PackedVector2Array, color: Color, k: float) -> void:
	if Geometry2D.triangulate_polygon(box).is_empty():
		return
	var under := PackedVector2Array()
	for p in box:
		under.append(p + Vector2(0, SHADOW * k))
	RaidBoardGlyphs.outline(ci, under, Color(Palette.VINYL_EXTRUDE, color.a), EDGE * k)
	RaidBoardGlyphs.outline(ci, box, Color(Palette.STICKER_DIE_CUT, color.a), EDGE * k)
	ci.draw_colored_polygon(box, color)


## The same broken in two: `share` (0 to 1) of the way its halves skid along `blow`, the way the truck drove.
static func halves(ci: CanvasItem, at: Vector2, dir: Vector2, blow: Vector2, length: float, share: float, color: Color, k: float) -> void:
	if not RaidBoardGlyphs.is_seen(at, dir, length):
		return
	var gone := 1.0 - pow(1.0 - clampf(share, 0.0, 1.0), 2.0)
	for side: float in [-1.0, 1.0]:
		var a := dir.orthogonal() * length * 0.17
		var mid := at + dir.orthogonal() * side * length * lerpf(0.2, 0.34, gone) + blow * length * SKID * gone * (1.0 if side > 0.0 else 0.6)
		var turn := side * TURN * gone
		a = a.rotated(turn)
		var t := (dir * length * DEEP * 0.8).rotated(turn)
		var box := PackedVector2Array([mid - a - t, mid + a * 0.7 - t, mid + a * 1.1, mid + a * 0.6 + t, mid - a + t])
		_plate(ci, box, color, k)
		ci.draw_colored_polygon(PackedVector2Array([mid - a * 0.5 - t, mid - a * 0.05 - t, mid + a * 0.15 + t, mid - a * 0.3 + t]), Color(Palette.VINYL_INK, color.a))


## The print it leaves: its outline in dashes, `gone` (0 to 1) of it wiped off.
static func print_of(ci: CanvasItem, at: Vector2, dir: Vector2, length: float, gone: float, color: Color, k: float) -> void:
	var a := dir.orthogonal() * length * 0.5
	var t := dir * length * DEEP
	var ring := PackedVector2Array([at - a - t, at + a - t, at + a + t, at - a + t, at - a - t])
	var long := PencilShapes.length_of(ring)
	var step := long / (DASHES * 2.0)
	for i in DASHES * 2:
		if (i + 0.5) / (DASHES * 2.0) < gone:
			continue
		var part := PencilShapes.trim(ring, i * step, (i + 0.55) * step)
		if part.size() > 1:
			ci.draw_polyline(part, color, 2.5 * k, true)


## The wreck chained behind it, `back` px along `dir` from it: a car on its side of the street, and the chain to the bar.
static func wreck(ci: CanvasItem, at: Vector2, dir: Vector2, back: float, length: float, k: float) -> void:
	if not RaidBoardGlyphs.is_seen(at, dir, length):
		return
	var mid := at + dir * back
	var a := dir.orthogonal().rotated(0.22) * length * 0.44
	var t := dir.rotated(0.22) * length * 0.22
	for side: float in [-1.0, 1.0]:
		ci.draw_line(at + dir.orthogonal() * side * length * 0.22, mid + a * side * 0.6, Palette.VINYL_EXTRUDE, 5.0 * k, true)
		ci.draw_line(at + dir.orthogonal() * side * length * 0.22, mid + a * side * 0.6, Palette.TEXT_MID, 2.0 * k, true)
	_plate(ci, PackedVector2Array([mid - a - t * 0.6, mid - a * 0.6 - t, mid + a * 0.7 - t, mid + a - t * 0.5, mid + a + t, mid - a + t]), Palette.TEXT_MID, k)
	ci.draw_colored_polygon(PackedVector2Array([mid - a * 0.45 - t * 0.6, mid + a * 0.4 - t * 0.6, mid + a * 0.5 + t * 0.6, mid - a * 0.5 + t * 0.6]), Palette.VINYL_INK)


## A gate across street `dir` at `at`: its two leaves `open` (0 shut to 1) apart between two posts, bent `bent` (0 to 1) along `blow`; without
## its first leaf when it is `torn`. `lit`: how bright its bars are.
static func gate(ci: CanvasItem, at: Vector2, dir: Vector2, blow: Vector2, length: float, open: float, bent: float, torn: bool, color: Color, bars: Color, lit: float, k: float) -> void:
	var side_way := dir.orthogonal() * length * 0.5
	var leaves: Array[PackedVector2Array] = []
	var posts: Array[Vector2] = []
	for side: float in [-1.0, 1.0]:
		var post := at + side_way * side
		posts.append(post)
		if torn and side < 0.0:
			continue
		var slid := side_way * side * SLID * open
		var tip := at + slid + blow * length * 0.22 * bent + side_way * side * BREAK * smoothstep(0.0, 0.5, bent)
		if torn:  # what is left hangs on its post
			tip = post - side_way.rotated(0.9 * side) * side * 0.8
		leaves.append(PackedVector2Array([post + slid - side_way * side * 0.1, tip]))
	if bent > 0.0 and not torn:  # a bit of its steel lies beside the break
		var lies := at + blow * length * SCRAP + side_way * 0.55
		var half := side_way.rotated(0.7) * 0.2 * smoothstep(0.0, 0.5, bent)
		leaves.append(PackedVector2Array([lies - half, lies + half]))
	for c: Array in [[Palette.VINYL_EXTRUDE, 19.0, 10.0], [Palette.STICKER_DIE_CUT, 14.0, 7.5], [color, 9.0, 5.0], [Color(bars, bars.a * lit), 3.5, 2.5]]:
		for leaf in leaves:
			ci.draw_line(leaf[0], leaf[1], c[0], float(c[1]) * k, true)
		for post in posts:
			ci.draw_circle(post, float(c[2]) * k, Color(c[0], 1.0), true, -1.0, true)


## A bridge in the street that runs along `dir` at `at`, `up` (0 to 1): the road in two halves that stand up, lamps on their edges.
static func bridge(ci: CanvasItem, at: Vector2, dir: Vector2, length: float, up: float, road: Color, line: Color, lamp: Color, k: float) -> void:
	var across := dir.orthogonal() * length * 0.3
	if across.x < 0.0 or (is_zero_approx(across.x) and across.y < 0.0):
		across = -across
	for side: float in ([-1.0, 1.0] if dir.y >= 0.0 else [1.0, -1.0]):  # the nearer one last
		var foot := at + dir * side * length * 0.62
		var tip := foot - dir * side * length * lerpf(0.6, 0.24, up) + Vector2.UP * length * 0.62 * up
		_plate(ci, PackedVector2Array([foot - across, tip - across, tip + across, foot + across]), road, k * 0.8)
		var lean := (tip - foot) * 0.14
		for i in 2:
			var from := foot.lerp(tip, 0.2 + 0.42 * i)
			ci.draw_line(from, from + lean * 1.7, line, 4.0 * k, true)
		for rim: float in [-0.82, 0.82]:
			ci.draw_circle(tip + across * rim, 4.6 * k * up, Palette.VINYL_EXTRUDE, true, -1.0, true)
			ci.draw_circle(tip + across * rim, 3.2 * k * up, lamp, true, -1.0, true)
