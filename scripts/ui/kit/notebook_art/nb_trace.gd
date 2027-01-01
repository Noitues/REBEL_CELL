class_name NbTrace
extends RefCounted
## NB1.4: hand-drawn circuit traces for the talent page (ref 6): a route between two points that
## runs straight, turns at 45 degrees and straight again, with a pen's small wobble; and `draw()`
## which inks it as parallel lanes (a bus) in a colour with a dark edge and a pale core line.
## Pure geometry plus one draw helper: `NbTrace.route(a, b, seed)` then `NbTrace.draw(canvas, pts, ...)`.

const WOBBLE := 0.8
const STEP := 10.0


## A route from `a` to `b`: horizontal first, a 45-degree jog, then horizontal into `b`, with the pen
## wobble added. Same (a, b, seed) = same route.
static func route(a: Vector2, b: Vector2, p_seed: int) -> PackedVector2Array:
	var corners := PackedVector2Array([a])
	var dy: float = b.y - a.y
	var dx: float = b.x - a.x
	var jog_x: float = a.x + dx * NbHash.range_f(p_seed, 1, 0.3, 0.6)
	if absf(dy) < 1.0:
		corners.append(b)
	else:
		var run: float = absf(dy)
		var x0: float = jog_x - run * 0.5 * signf(dx)
		corners.append(Vector2(x0, a.y))
		corners.append(Vector2(x0 + run * signf(dx), b.y))
		corners.append(b)
	return _wobble(_subdivide(corners), p_seed)


static func _subdivide(c: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([c[0]])
	for i in range(1, c.size()):
		var seg: Vector2 = c[i] - c[i - 1]
		var n: int = maxi(1, int(seg.length() / STEP))
		for k in range(1, n + 1):
			out.append(c[i - 1] + seg * (float(k) / float(n)))
	return out


static func _wobble(p: PackedVector2Array, p_seed: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		var end: bool = i == 0 or i == p.size() - 1
		var j := Vector2(NbHash.unit(p_seed, 100 + i * 2) - 0.5, NbHash.unit(p_seed, 101 + i * 2) - 0.5) * 2.0 * WOBBLE
		out.append(p[i] if end else p[i] + j)
	return out


## The polyline shifted sideways by `off` px (per-point averaged normals).
static func offset(p: PackedVector2Array, off: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size():
		var d: Vector2 = p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]
		out.append(p[i] + Vector2(-d.y, d.x).normalized() * off)
	return out


## Inks `pts` on `ci` as `lanes` parallel lines `gap` px apart: dark edge, colour body, pale core.
static func draw(ci: CanvasItem, pts: PackedVector2Array, color: Color, lanes: int = 3, gap: float = 6.0, width: float = 3.0) -> void:
	for l in lanes:
		var o: float = (float(l) - float(lanes - 1) * 0.5) * gap
		var line := offset(pts, o)
		ci.draw_polyline(line, NbPalette.N_0p05_0p04_0p1_0p9, width + 2.0, true)
		ci.draw_polyline(line, color, width, true)
		ci.draw_polyline(line, NbPalette.N_1_1_1_0p35, maxf(1.0, width * 0.3), true)
