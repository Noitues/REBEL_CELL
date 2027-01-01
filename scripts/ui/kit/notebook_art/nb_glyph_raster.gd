class_name NbGlyphRaster
extends RefCounted
## NB1g: letter shapes as pixels, by code. The font's glyph outlines (TextServer contours: lines, quadratic and cubic curves, in px
## around the baseline origin, y down) are flattened to polygons and filled (non-zero winding) into a byte mask, so a per-pixel
## pass (`DripPass`) can read where the ink is without a render target: it works headless, in a draw callback and under a test.
## Pure and cached per (font, glyph, size); no Node, no RNG.

const CURVE_STEPS_MIN := 4
const CURVE_STEPS_MAX := 16
## Px per curve step.
const CURVE_STEP_PX := 12.0
const CACHE_MAX := 512

static var _cache: Dictionary = {}


## The outline of `ch` at `px`: one flattened polygon per contour, around the glyph's baseline-left origin (y down). Empty when the
## font has no outline for it (a space).
static func glyph_polys(f: Font, ch: String, px: int) -> Array[PackedVector2Array]:
	var key: String = "%s|%s|%d" % [f.resource_path, ch, px]
	if _cache.has(key):
		return _cache[key]
	var out: Array[PackedVector2Array] = []
	var rids: Array[RID] = f.get_rids()
	var ts: TextServer = TextServerManager.get_primary_interface()
	if not rids.is_empty():
		var rid: RID = rids[0]
		var gi: int = ts.font_get_glyph_index(rid, px, ch.unicode_at(0), 0)
		var c: Dictionary = ts.font_get_glyph_contours(rid, px, gi)
		var pts: PackedVector3Array = c.get("points", PackedVector3Array())
		var ends: PackedInt32Array = c.get("contours", PackedInt32Array())
		var start: int = 0
		for e in ends:
			var poly: PackedVector2Array = _flatten(pts.slice(start, e + 1), px)
			if poly.size() >= 3:
				out.append(poly)
			start = e + 1
	if _cache.size() >= CACHE_MAX:
		_cache.clear()
	_cache[key] = out
	return out


## One contour (x, y, type: 0 on-curve, 1 conic control, 2 cubic control) as a polyline.
static func _flatten(src: PackedVector3Array, px: int) -> PackedVector2Array:
	var pts: Array[Vector3] = []
	# two conic controls in a row imply an on-curve point halfway between them
	for i in src.size():
		var p: Vector3 = src[i]
		var q: Vector3 = src[(i + 1) % src.size()]
		pts.append(p)
		if p.z == 1.0 and q.z == 1.0:
			pts.append(Vector3((p.x + q.x) * 0.5, (p.y + q.y) * 0.5, 0.0))
	var first: int = -1
	for i in pts.size():
		if pts[i].z == 0.0:
			first = i
			break
	var out := PackedVector2Array()
	if first < 0 or pts.size() < 3:
		return out
	var rot: Array[Vector3] = pts.slice(first) + pts.slice(0, first)
	var steps: int = clampi(int(float(px) / CURVE_STEP_PX), CURVE_STEPS_MIN, CURVE_STEPS_MAX)
	var n: int = rot.size()
	var i: int = 0
	var cur := Vector2(rot[0].x, rot[0].y)
	out.append(cur)
	while i < n:
		var nxt: Vector3 = rot[(i + 1) % n]
		if nxt.z == 0.0:
			var e := Vector2(nxt.x, nxt.y)
			if i + 1 < n:
				out.append(e)
			cur = e
			i += 1
		elif nxt.z == 1.0:
			var c1 := Vector2(nxt.x, nxt.y)
			var en: Vector3 = rot[(i + 2) % n]
			var e2 := Vector2(en.x, en.y)
			for s in range(1, steps + 1):
				var t: float = float(s) / float(steps)
				var a: Vector2 = cur.lerp(c1, t)
				var b: Vector2 = c1.lerp(e2, t)
				if i + 2 < n or s < steps:
					out.append(a.lerp(b, t))
			cur = e2
			i += 2
		else:
			var c1b := Vector2(nxt.x, nxt.y)
			var c2n: Vector3 = rot[(i + 2) % n]
			var c2 := Vector2(c2n.x, c2n.y)
			var en2: Vector3 = rot[(i + 3) % n]
			var e3 := Vector2(en2.x, en2.y)
			for s in range(1, steps + 1):
				var t2: float = float(s) / float(steps)
				if i + 3 < n or s < steps:
					out.append(_cubic(cur, c1b, c2, e3, t2))
			cur = e3
			i += 3
	return out


static func _cubic(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return p0 * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + p3 * (t * t * t)


## Fills `polys` (already in mask pixels) into `mask` (w x h bytes, 255 = ink) with the non-zero winding rule, and lowers
## `bottoms[x]` to the row just under the lowest ink of every column it touches (`bottoms` starts at -1 = no ink).
static func fill(polys: Array[PackedVector2Array], mask: PackedByteArray, bottoms: PackedInt32Array, w: int, h: int) -> void:
	var rows: Dictionary = {}  # row -> Array of Vector2(x, winding direction)
	for poly in polys:
		var m: int = poly.size()
		for i in m:
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % m]
			if a.y == b.y:
				continue
			var dir: float = 1.0 if b.y > a.y else -1.0
			var y0: float = minf(a.y, b.y)
			var y1: float = maxf(a.y, b.y)
			# rows whose centre (y + 0.5) lies in [y0, y1)
			var r0: int = maxi(int(ceilf(y0 - 0.5)), 0)
			var r1: int = mini(int(ceilf(y1 - 0.5)) - 1, h - 1)
			for r in range(r0, r1 + 1):
				var yc: float = float(r) + 0.5
				var x: float = a.x + (b.x - a.x) * (yc - a.y) / (b.y - a.y)
				if not rows.has(r):
					rows[r] = []
				(rows[r] as Array).append(Vector2(x, dir))
	for r in rows:
		var xs: Array = rows[r]
		IdSort.sort_ids(xs)
		var wind: int = 0
		for k in xs.size() - 1:
			wind += int((xs[k] as Vector2).y)
			if wind != 0:
				var x0: int = maxi(int(roundf((xs[k] as Vector2).x)), 0)
				var x1: int = mini(int(roundf((xs[k + 1] as Vector2).x)), w)
				for x in range(x0, x1):
					mask[int(r) * w + x] = 255
					if bottoms[x] < int(r) + 1:
						bottoms[x] = int(r) + 1
