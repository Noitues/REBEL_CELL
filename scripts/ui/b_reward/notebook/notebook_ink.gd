class_name NotebookInk
extends RefCounted
## Reward A2: the felt-tip marks written on the loot notebook's pages (concept alt_d2nb: hbox, scribble_under,
## pencil_circle, arrow_hand): a hand box whose strokes overshoot the corners, an underline, a circle that runs a
## little past its start, an arrow with a bent shaft. Drawn with the page's pen inks (NotebookLook) by any CanvasItem
## inside its draw callback. The wobble is a hash of the mark's `seed`, never a random call, so a mark is the same on
## every frame and in every capture. These are ink, not grease pencil (the wax is GreasePencilMark's alone).

## Points per stroke segment and the circle's points per turn.
const SEGMENT_POINTS := 3
const CIRCLE_POINTS := 48


## A hash share in -1..1 for (`seed`, `i`).
static func jitter(seed: int, i: int) -> float:
	return float(absi(hash([seed, i])) % 2001) / 1000.0 - 1.0


## A stroke from `a` to `b` with its middle nudged by the look's wobble.
static func stroke(ci: CanvasItem, a: Vector2, b: Vector2, ink: Color, px: float, seed: int, look: NotebookLook) -> void:
	var pts := PackedVector2Array()
	var n: int = SEGMENT_POINTS
	var nrm: Vector2 = (b - a).orthogonal().normalized()
	for i in n:
		var t: float = float(i) / float(n - 1)
		var bow: float = sin(t * PI) * look.mark_wobble * jitter(seed, i)
		pts.append(a.lerp(b, t) + nrm * bow)
	ci.draw_polyline(pts, ink, px, true)


## A hand box round `r`: four strokes, each overshooting its corners a little.
static func hand_box(ci: CanvasItem, r: Rect2, ink: Color, px: float, seed: int, look: NotebookLook) -> void:
	var o: float = look.mark_overshoot
	var w: float = look.mark_wobble
	var tl: Vector2 = r.position
	var br: Vector2 = r.end
	stroke(ci, Vector2(tl.x - o, tl.y + w * jitter(seed, 1)), Vector2(br.x + o, tl.y + w * jitter(seed, 2)), ink, px, seed + 11, look)
	stroke(ci, Vector2(br.x + w * jitter(seed, 3), tl.y - o), Vector2(br.x + w * jitter(seed, 4), br.y + o), ink, px, seed + 13, look)
	stroke(ci, Vector2(br.x + o, br.y + w * jitter(seed, 5)), Vector2(tl.x - o, br.y + w * jitter(seed, 6)), ink, px, seed + 17, look)
	stroke(ci, Vector2(tl.x + w * jitter(seed, 7), br.y + o), Vector2(tl.x + w * jitter(seed, 8), tl.y - o), ink, px, seed + 19, look)


## An underline under words from `x0` to `x1` at `y` (`twice`: a second, shorter stroke under it).
static func underline(ci: CanvasItem, x0: float, x1: float, y: float, ink: Color, px: float, seed: int, look: NotebookLook,
		twice: bool = false) -> void:
	stroke(ci, Vector2(x0, y + jitter(seed, 21)), Vector2(x1, y + jitter(seed, 22) * 2.0), ink, px, seed, look)
	if twice:
		stroke(ci, Vector2(x0 + px * 3.0, y + px * 2.6), Vector2(x1 - px * 1.5, y + px * 2.2), ink, px * 0.8, seed + 1, look)


## A circle round `centre` (radii `radii`) that runs `turns` round (a little past its start), its radius breathing.
static func circle(ci: CanvasItem, centre: Vector2, radii: Vector2, ink: Color, px: float, turns: float, seed: int,
		look: NotebookLook) -> void:
	var n: int = maxi(8, roundi(CIRCLE_POINTS * turns))
	var a0: float = PI * (0.9 + 0.2 * jitter(seed, 31))
	var pts := PackedVector2Array()
	for i in n + 1:
		var t: float = float(i) / float(n)
		var a: float = a0 + t * TAU * turns
		var k: float = 1.0 + 0.04 * sin(t * TAU * 2.0 + jitter(seed, 32) * PI) + 0.03 * t
		pts.append(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y) * k)
	ci.draw_polyline(pts, ink, px, true)


## An arrow from `a` to `b`, its shaft bent sideways by `bend` (a share of its length), a two-stroke head `head` px.
static func arrow(ci: CanvasItem, a: Vector2, b: Vector2, bend: float, ink: Color, px: float, head: float) -> void:
	var mid: Vector2 = a.lerp(b, 0.5) + (b - a).orthogonal() * bend
	var pts := PackedVector2Array()
	var n: int = 16
	for i in n + 1:
		var t: float = float(i) / float(n)
		pts.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
	ci.draw_polyline(pts, ink, px, true)
	var dir: Vector2 = (b - pts[n - 1]).normalized()
	ci.draw_line(b, b - dir.rotated(0.5) * head, ink, px, true)
	ci.draw_line(b, b - dir.rotated(-0.5) * head, ink, px, true)
