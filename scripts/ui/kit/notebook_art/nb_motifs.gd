class_name NbMotifs
extends RefCounted
## NB1e: the painted cyberpunk motif library of the notebook cover, all drawn by code (polygons, strokes, translucent halos): a
## spray-painted look (a soft edge from two fainter wider passes under each shape, an overspray of fine dots, a couple of
## running drips). No hand-made images, no people: heads are robot / mech / mask heads.
##
## `NbMotifs.draw(ci, id, s, col, col2, key)` paints motif `id` (an `Id`) centred on the canvas item's current origin, within
## about +-s px (call under `draw_set_transform`). `col` is the main paint, `col2` the accent (eyes, lights, traces). Pure
## function of its arguments (the scatter uses NbHash with `key`). Draw calls only: legal inside any draw callback.

enum Id { SKULL, GEAR, CHIP, BOLT, ROBOT, MECH, EYE, CIRCUIT, CAN, LOCK, TERMINAL, ANTENNA }
const COUNT := 12
const NAMES: Array[String] = ["skull", "gear", "chip", "bolt", "robot", "mech", "eye", "circuit", "can", "lock", "terminal", "antenna"]
const INK := NbPalette.N_0p05_0p04_0p1_1p0
## Soft edge: the two outer passes grow by this share of s each and carry these alphas.
const SOFT_K := 0.06
const SOFT_ALPHA := Vector2(0.14, 0.3)
## Overspray: dots around the motif (count, radius share of s from the centre, dot radius px).
const SPRAY_DOTS := 16
const SPRAY_R_K := Vector2(0.95, 1.5)
const SPRAY_DOT_PX := Vector2(0.7, 1.9)
## Drips under the motif: the longest share of s.
const DRIP_LEN_K := Vector2(0.18, 0.55)
## Motifs that let no drip run off their bottom (the spray can and the antenna).
const NO_DRIPS: Array[int] = [Id.CAN, Id.ANTENNA]


## Paints motif `id` of half-size `s` (px) at the origin of the canvas item's current transform.
static func draw(ci: CanvasItem, id: int, s: float, col: Color, col2: Color, key: int) -> void:
	match id:
		Id.SKULL:
			_skull(ci, s, col, col2, key)
		Id.GEAR:
			_gear(ci, s, col, col2)
		Id.CHIP:
			_chip(ci, s, col, col2)
		Id.BOLT:
			_bolt(ci, s, col, col2)
		Id.ROBOT:
			_robot(ci, s, col, col2)
		Id.MECH:
			_mech(ci, s, col, col2)
		Id.EYE:
			_eye(ci, s, col, col2)
		Id.CIRCUIT:
			_circuit(ci, s, col, col2, key)
		Id.CAN:
			_can(ci, s, col, col2, key)
		Id.LOCK:
			_lock(ci, s, col, col2)
		Id.TERMINAL:
			_terminal(ci, s, col, col2)
		_:
			_antenna(ci, s, col, col2)
	_overspray(ci, s, col, key)
	if not NO_DRIPS.has(id):
		var n: int = 1 + NbHash.index(key, 5, 2)
		for i in n:
			var x: float = NbHash.range_f(key, 11 + i, -0.55, 0.55) * s
			var l: float = NbHash.range_f(key, 21 + i, DRIP_LEN_K.x, DRIP_LEN_K.y) * s
			GraffitiTitle.draw_drip(ci, Vector2(x, s * 0.82), l, int(s * 0.7), col)


## The bounding half-extent factor of every motif (they all stay inside s * this).
static func reach() -> float:
	return 1.1


## A regular-ish polygon: `n` points on radius `r` around `c`.
static func ngon(c: Vector2, r: float, n: int, rot: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a: float = rot + TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


## A rectangle with rounded corners as a polygon.
static func rrect(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners: Array = [
		[Vector2(r.end.x - rad, r.position.y + rad), -PI * 0.5],
		[Vector2(r.end.x - rad, r.end.y - rad), 0.0],
		[Vector2(r.position.x + rad, r.end.y - rad), PI * 0.5],
		[Vector2(r.position.x + rad, r.position.y + rad), PI],
	]
	for c in corners:
		for i in 5:
			var a: float = float(c[1]) + float(i) / 4.0 * PI * 0.5
			pts.append((c[0] as Vector2) + Vector2(cos(a), sin(a)) * rad)
	return pts


## The polygon pushed out from its centroid by `d` px.
static func grown(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= float(pts.size())
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + (p - c).normalized() * d)
	return out


## A painted shape: two faint wider passes (the soft spray edge), then the fill.
static func _blob(ci: CanvasItem, pts: PackedVector2Array, col: Color, s: float) -> void:
	ci.draw_colored_polygon(grown(pts, s * SOFT_K * 2.0), Color(col, SOFT_ALPHA.x))
	ci.draw_colored_polygon(grown(pts, s * SOFT_K), Color(col, SOFT_ALPHA.y))
	ci.draw_colored_polygon(pts, col)


## A painted stroke: the soft passes (wider, fainter), then the line.
static func _line(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	ci.draw_polyline(pts, Color(col, SOFT_ALPHA.x), w * 2.6, true)
	ci.draw_polyline(pts, Color(col, SOFT_ALPHA.y), w * 1.6, true)
	ci.draw_polyline(pts, col, w, true)


static func _disc(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c, r * 1.35, Color(col, SOFT_ALPHA.x))
	ci.draw_circle(c, r * 1.12, Color(col, SOFT_ALPHA.y))
	ci.draw_circle(c, r, col)


static func _overspray(ci: CanvasItem, s: float, col: Color, key: int) -> void:
	for i in SPRAY_DOTS:
		var a: float = NbHash.range_f(key, 300 + i, 0.0, TAU)
		var d: float = s * NbHash.range_f(key, 340 + i, SPRAY_R_K.x, SPRAY_R_K.y)
		ci.draw_circle(Vector2(cos(a), sin(a)) * d, NbHash.range_f(key, 380 + i, SPRAY_DOT_PX.x, SPRAY_DOT_PX.y), Color(col, 0.55))


static func _skull(ci: CanvasItem, s: float, col: Color, col2: Color, key: int) -> void:
	var bone: Color = col.lightened(0.5)
	_blob(ci, ngon(Vector2(0.0, -0.18 * s), 0.78 * s, 22), bone, s)
	_blob(ci, rrect(Rect2(-0.46 * s, 0.3 * s, 0.92 * s, 0.52 * s), 0.14 * s), bone, s)
	for sx in [-1.0, 1.0]:
		var e := Vector2(0.31 * s * sx, -0.12 * s)
		ci.draw_colored_polygon(ngon(e, 0.22 * s, 12), INK)
		_disc(ci, e + Vector2(0.03 * s * sx, 0.02 * s), 0.08 * s, col2)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(0.0, 0.08 * s), Vector2(-0.1 * s, 0.3 * s), Vector2(0.1 * s, 0.3 * s)]), INK)
	for i in 5:
		var x: float = (float(i) - 2.0) * 0.17 * s
		ci.draw_line(Vector2(x, 0.4 * s), Vector2(x, 0.8 * s), INK, maxf(1.5, s * 0.05))
	ci.draw_line(Vector2(-0.46 * s, 0.56 * s), Vector2(0.46 * s, 0.56 * s), INK, maxf(1.5, s * 0.05))
	# a circuit crack across the brow
	var j: float = NbHash.range_f(key, 7, -0.2, 0.2)
	_line(ci, PackedVector2Array([Vector2(0.15 * s, -0.78 * s), Vector2(0.28 * s, -0.55 * s + j * s), Vector2(0.55 * s, -0.5 * s), Vector2(0.62 * s, -0.3 * s)]), col2, maxf(1.5, s * 0.045))


static func _gear(ci: CanvasItem, s: float, col: Color, col2: Color) -> void:
	var teeth: int = 10
	var pts := PackedVector2Array()
	for i in teeth:
		var a0: float = TAU * float(i) / float(teeth)
		var step: float = TAU / float(teeth)
		for q in [[-0.5, 0.74], [-0.26, 1.0], [0.26, 1.0], [0.5, 0.74]]:
			var a: float = a0 + step * float(q[0]) * 0.5 + step * 0.5
			pts.append(Vector2(cos(a), sin(a)) * float(q[1]) * s)
	_blob(ci, pts, col, s)
	ci.draw_arc(Vector2.ZERO, 0.58 * s, 0.0, TAU, 28, INK, maxf(2.0, s * 0.06))
	ci.draw_colored_polygon(ngon(Vector2.ZERO, 0.32 * s, 18), INK)
	_disc(ci, Vector2.ZERO, 0.14 * s, col2)
	for i in 4:
		var a: float = TAU * float(i) / 4.0 + PI * 0.25
		ci.draw_line(Vector2(cos(a), sin(a)) * 0.36 * s, Vector2(cos(a), sin(a)) * 0.56 * s, INK, maxf(2.0, s * 0.07))


static func _chip(ci: CanvasItem, s: float, col: Color, col2: Color) -> void:
	var b: float = 0.58 * s
	for i in 5:
		var t: float = (float(i) - 2.0) * 0.22 * s
		_line(ci, PackedVector2Array([Vector2(t, -b - 0.3 * s), Vector2(t, -b)]), col, maxf(2.0, s * 0.07))
		_line(ci, PackedVector2Array([Vector2(t, b), Vector2(t, b + 0.3 * s)]), col, maxf(2.0, s * 0.07))
		_line(ci, PackedVector2Array([Vector2(-b - 0.3 * s, t), Vector2(-b, t)]), col, maxf(2.0, s * 0.07))
		_line(ci, PackedVector2Array([Vector2(b, t), Vector2(b + 0.3 * s, t)]), col, maxf(2.0, s * 0.07))
	_blob(ci, rrect(Rect2(-b, -b, b * 2.0, b * 2.0), 0.1 * s), col, s)
	var d: float = 0.34 * s
	ci.draw_rect(Rect2(-d, -d, d * 2.0, d * 2.0), INK)
	ci.draw_rect(Rect2(-d, -d, d * 2.0, d * 2.0), col2, false, maxf(1.5, s * 0.05))
	ci.draw_polyline(PackedVector2Array([Vector2(-d * 0.6, d * 0.5), Vector2(-d * 0.1, d * 0.5), Vector2(-d * 0.1, -d * 0.2), Vector2(d * 0.5, -d * 0.2)]), col2, maxf(1.5, s * 0.045))
	_disc(ci, Vector2(-b + 0.14 * s, -b + 0.14 * s), 0.05 * s, INK)


static func _bolt(ci: CanvasItem, s: float, col: Color, col2: Color) -> void:
	var pts := PackedVector2Array([Vector2(0.2 * s, -s), Vector2(-0.55 * s, 0.1 * s), Vector2(-0.08 * s, 0.1 * s), Vector2(-0.3 * s, s), Vector2(0.58 * s, -0.22 * s), Vector2(0.08 * s, -0.22 * s)])
	_line(ci, _shifted(pts, Vector2(0.12 * s, 0.1 * s)), col2, maxf(2.0, s * 0.06))
	_blob(ci, pts, col, s)
	var inner := PackedVector2Array()
	for p in pts:
		inner.append(p * 0.62 + Vector2(0.02 * s, -0.02 * s))
	ci.draw_colored_polygon(inner, col.lightened(0.45))


static func _shifted(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + by)
	out.append(pts[0] + by)
	return out


static func _robot(ci: CanvasItem, s: float, col: Color, col2: Color) -> void:
	_line(ci, PackedVector2Array([Vector2(0.0, -0.7 * s), Vector2(0.0, -0.95 * s)]), col, maxf(2.0, s * 0.06))
	_disc(ci, Vector2(0.0, -0.98 * s), 0.07 * s, col2)
	for sx in [-1.0, 1.0]:
		_blob(ci, rrect(Rect2(0.64 * s * sx - 0.1 * s, -0.3 * s, 0.2 * s, 0.5 * s), 0.05 * s), col.darkened(0.15), s)
	_blob(ci, rrect(Rect2(-0.68 * s, -0.72 * s, 1.36 * s, 1.3 * s), 0.22 * s), col, s)
	ci.draw_colored_polygon(rrect(Rect2(-0.52 * s, -0.4 * s, 1.04 * s, 0.38 * s), 0.12 * s), INK)
	for sx in [-1.0, 1.0]:
		_disc(ci, Vector2(0.24 * s * sx, -0.21 * s), 0.1 * s, col2)
	for i in 5:
		var x: float = (float(i) - 2.0) * 0.18 * s
		ci.draw_line(Vector2(x, 0.18 * s), Vector2(x, 0.46 * s), INK, maxf(1.5, s * 0.055))
	_blob(ci, rrect(Rect2(-0.28 * s, 0.6 * s, 0.56 * s, 0.22 * s), 0.05 * s), col.darkened(0.25), s)


static func _mech(ci: CanvasItem, s: float, col: Color, col2: Color) -> void:
	for sx in [-1.0, 1.0]:
		_blob(ci, PackedVector2Array([Vector2(0.45 * s * sx, -0.65 * s), Vector2(0.9 * s * sx, -1.0 * s), Vector2(0.78 * s * sx, -0.4 * s)]), col2, s)
	var face := PackedVector2Array([Vector2(-0.78 * s, -0.7 * s), Vector2(0.78 * s, -0.7 * s), Vector2(0.95 * s, -0.04 * s), Vector2(0.52 * s, 0.9 * s), Vector2(-0.52 * s, 0.9 * s), Vector2(-0.95 * s, -0.04 * s)])
	_blob(ci, face, col, s)
	for sx in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(0.1 * sx * s, -0.32 * s), Vector2(0.72 * sx * s, -0.42 * s), Vector2(0.62 * sx * s, -0.12 * s), Vector2(0.14 * sx * s, -0.1 * s)]), INK)
		ci.draw_line(Vector2(0.22 * sx * s, -0.24 * s), Vector2(0.6 * sx * s, -0.3 * s), col2, maxf(2.0, s * 0.07))
	ci.draw_line(Vector2(0.0, -0.7 * s), Vector2(0.0, 0.0), INK, maxf(2.0, s * 0.07))
	for i in 4:
		var y: float = (0.38 + 0.12 * float(i)) * s
		ci.draw_line(Vector2(-0.3 * s, y), Vector2(0.3 * s, y), INK, maxf(1.5, s * 0.05))


static func _eye(ci: CanvasItem, s: float, col: Color, col2: Color) -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var t: float = float(i) / 12.0
		pts.append(Vector2(lerpf(-s, s, t), -0.5 * s * sin(t * PI)))
	for i in range(11, 0, -1):
		var t2: float = float(i) / 12.0
		pts.append(Vector2(lerpf(-s, s, t2), 0.5 * s * sin(t2 * PI)))
	_blob(ci, pts, col, s)
	_disc(ci, Vector2.ZERO, 0.34 * s, col2)
	ci.draw_circle(Vector2.ZERO, 0.17 * s, INK)
	ci.draw_circle(Vector2(-0.07 * s, -0.07 * s), 0.05 * s, NbPalette.H_FFFFFF)
	for i in 5:
		var a: float = deg_to_rad(-70.0 + 35.0 * float(i))
		ci.draw_line(Vector2(sin(a) * 0.7 * s, -cos(a) * 0.5 * s), Vector2(sin(a) * 0.92 * s, -cos(a) * 0.8 * s), col, maxf(1.5, s * 0.05))
	for i in 3:
		var y: float = (float(i) - 1.0) * 0.14 * s
		ci.draw_line(Vector2(-0.3 * s, y), Vector2(0.3 * s, y), Color(INK, 0.5), 1.0)


static func _circuit(ci: CanvasItem, s: float, col: Color, col2: Color, key: int) -> void:
	var ring: PackedVector2Array = ngon(Vector2.ZERO, 0.95 * s, 6, PI / 6.0)
	var closed := PackedVector2Array(ring)
	closed.append(ring[0])
	_line(ci, closed, col, maxf(2.5, s * 0.09))
	var d: float = 0.22 * s
	ci.draw_rect(Rect2(-d, -d, d * 2.0, d * 2.0), INK)
	ci.draw_rect(Rect2(-d, -d, d * 2.0, d * 2.0), col2, false, maxf(1.5, s * 0.05))
	for i in 6:
		var a: float = TAU * float(i) / 6.0 + PI / 6.0
		var from := Vector2(cos(a), sin(a)) * 0.3 * s
		var mid := Vector2(cos(a), sin(a)) * (0.55 + 0.1 * NbHash.unit(key, 60 + i)) * s
		var to := Vector2(cos(a + 0.35), sin(a + 0.35)) * 0.78 * s
		_line(ci, PackedVector2Array([from, mid, to]), col2, maxf(1.5, s * 0.05))
		_disc(ci, to, 0.06 * s, col2)


static func _can(ci: CanvasItem, s: float, col: Color, col2: Color, key: int) -> void:
	for i in 9:
		var a: float = NbHash.range_f(key, 90 + i, -1.0, 0.2)
		var d: float = NbHash.range_f(key, 110 + i, 0.4, 0.95) * s
		ci.draw_circle(Vector2(0.15 * s + cos(a) * d, -0.7 * s + sin(a) * d * 0.7), NbHash.range_f(key, 130 + i, 1.0, 3.5), Color(col2, 0.7))
	_blob(ci, rrect(Rect2(-0.34 * s, -0.25 * s, 0.68 * s, 1.0 * s), 0.1 * s), col, s)
	_blob(ci, rrect(Rect2(-0.26 * s, -0.5 * s, 0.52 * s, 0.26 * s), 0.07 * s), col.lightened(0.35), s)
	ci.draw_rect(Rect2(-0.06 * s, -0.72 * s, 0.12 * s, 0.22 * s), col.lightened(0.5))
	ci.draw_rect(Rect2(-0.34 * s, 0.1 * s, 0.68 * s, 0.3 * s), INK)
	ci.draw_line(Vector2(-0.24 * s, 0.25 * s), Vector2(0.24 * s, 0.25 * s), col2, maxf(2.0, s * 0.07))
	ci.draw_line(Vector2(-0.18 * s, -0.15 * s), Vector2(-0.18 * s, 0.7 * s), NbPalette.N_1_1_1_0p4, maxf(2.0, s * 0.06))


static func _lock(ci: CanvasItem, s: float, col: Color, col2: Color) -> void:
	var sh := PackedVector2Array()
	for i in 17:
		var a: float = PI + PI * float(i) / 16.0
		sh.append(Vector2(cos(a) * 0.4 * s, -0.12 * s + sin(a) * 0.62 * s))
	_line(ci, sh, col.lightened(0.3), maxf(3.0, s * 0.14))
	_blob(ci, rrect(Rect2(-0.64 * s, -0.12 * s, 1.28 * s, 0.98 * s), 0.14 * s), col, s)
	ci.draw_circle(Vector2(0.0, 0.26 * s), 0.14 * s, INK)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-0.07 * s, 0.3 * s), Vector2(0.07 * s, 0.3 * s), Vector2(0.1 * s, 0.6 * s), Vector2(-0.1 * s, 0.6 * s)]), INK)
	_line(ci, PackedVector2Array([Vector2(-0.5 * s, 0.7 * s), Vector2(-0.3 * s, 0.7 * s)]), col2, maxf(2.0, s * 0.06))


static func _terminal(ci: CanvasItem, s: float, col: Color, col2: Color) -> void:
	var r := Rect2(-0.95 * s, -0.7 * s, 1.9 * s, 1.4 * s)
	_blob(ci, rrect(r, 0.1 * s), col, s)
	ci.draw_colored_polygon(rrect(Rect2(r.position + Vector2(0.1, 0.28) * s, r.size - Vector2(0.2, 0.38) * s), 0.04 * s), INK)
	for i in 3:
		ci.draw_circle(Vector2(r.position.x + (0.14 + 0.13 * float(i)) * s, r.position.y + 0.14 * s), 0.045 * s, INK)
	var f: Font = Palette.mono()
	var fs: int = maxi(int(s * 0.5), 6)
	ci.draw_string(f, Vector2(r.position.x + 0.2 * s, r.position.y + 0.72 * s), ">_", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col2)
	for i in 2:
		var w: float = (0.9 - 0.3 * float(i)) * s
		ci.draw_line(Vector2(r.position.x + 0.2 * s, r.position.y + (1.0 + 0.2 * float(i)) * s), Vector2(r.position.x + 0.2 * s + w, r.position.y + (1.0 + 0.2 * float(i)) * s), col2, maxf(1.5, s * 0.05))


static func _antenna(ci: CanvasItem, s: float, col: Color, col2: Color) -> void:
	_line(ci, PackedVector2Array([Vector2(0.0, 0.8 * s), Vector2(0.0, -0.3 * s)]), col, maxf(2.5, s * 0.09))
	_blob(ci, PackedVector2Array([Vector2(-0.4 * s, 0.9 * s), Vector2(0.4 * s, 0.9 * s), Vector2(0.0, 0.5 * s)]), col, s)
	_disc(ci, Vector2(0.0, -0.36 * s), 0.1 * s, col2)
	for k in 3:
		var r: float = (0.3 + 0.24 * float(k)) * s
		ci.draw_arc(Vector2(0.0, -0.36 * s), r, deg_to_rad(-135.0), deg_to_rad(-45.0), 12, Color(col2, 1.0 - 0.22 * float(k)), maxf(2.0, s * 0.06))
