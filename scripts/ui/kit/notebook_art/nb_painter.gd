class_name NbPainter
extends RefCounted
## NB1h: the small procedural painter behind the notebook motifs. A motif is painted once into an RGBA image (CPU, headless-safe,
## no render target) in motif units (the motif's half-size `s` = 1, origin at the centre, y down), then cached as a texture and
## drawn. The painter stacks the layers an illustrator would: ink silhouette (heavy outer contour), a base tone, region shading
## (light from the top-left: two shadow bands on the bottom-right, a rim light band and a specular glint on the top-left), recesses
## (ambient-occlusion dark with a cast-shadow band and a bounce-lit wall), thin inner ink linework (seams carved with a light edge),
## hatching and stipple in the shadow, and spray grit. Pure: the same calls paint the same pixels.
##
## Polygons are filled by an even-odd scanline (spans written with native `Image.fill_rect` / `blend_rect`), so holes work; shapes
## are combined with `Geometry2D` (offset, clip, intersect), so shading bands follow any silhouette.

## The light comes from the top-left (unit vector, image space, y down).
const LIGHT := Vector2(-0.7071, -0.7071)
## Ink of every contour and the shadow hue the dark tones lean to.
const INK := NbPalette.N_0p05_0p04_0p1_1p0
const SHADOW_HUE := NbPalette.N_0p16_0p06_0p32_1p0
## The hottest highlight (glints, lens cores).
const HOT := NbPalette.H_FFFFFF
## Tone steps: darken per shadow step and the lean toward SHADOW_HUE; lighten per light step.
const DARK_STEP := 0.24
const HUE_STEP := 0.14
const LIGHT_STEP := 0.3
## Heavy outer contour and thin inner line widths (motif units) and their floors in pixels.
const OUTER_W := 0.05
const INNER_W := 0.014
const OUTER_MIN_PX := 1.6
const INNER_MIN_PX := 0.8
## A bevel's band widths as shares of its depth `d`: deep shadow, rim light, specular glint.
const DEEP_K := 0.4
const RIM_K := 0.5
const SPEC_K := 0.2
## The broad form shadow and light pool of a plate (shares of `d`) and their alpha: the volume between the edge bands.
const FORM_K := 2.4
const POOL_K := 1.5
const FORM_ALPHA := 0.5
## Plates at least DETAIL_MIN_D deep get form hatching in their shadow (band HATCH_K x d, gap, alpha) and SCRATCHES wear marks.
const DETAIL_MIN_D := 0.15
const HATCH_K := 1.7
const HATCH_GAP := 0.032
const HATCH_ALPHA := 0.32
const SCRATCHES := 4
## NB1i: on the hero image every plate at least HERO_WEAR_MIN_D deep gets wear (scratches, chipped edges, grime): this many marks per
## square motif unit of its box, within HERO_WEAR_N.
const HERO_WEAR_MIN_D := 0.05
const HERO_WEAR_DENSITY := 70.0
const HERO_WEAR_N := Vector2i(4, 26)
## NB1i: the hero image's ink contours are this share of the usual weight (finer, less cartoon at its large size).
const HERO_CONTOUR_K := 0.7

var img: Image
## Pixels per motif unit, the image side and the image centre (pixels).
var k: float
var side: int
var centre: Vector2
## Supersampling: the canvas is `ss` x the result size (`result` filters it down), so edges come out smooth.
var ss: int
var out_side: int
## NB1i: painting the cover's one hero image (the motif adds its hero-scale layers: see NbMotifArt.is_hero).
var hero: bool = false


## A blank (transparent) canvas for a motif of half-size `half_px` pixels (of the result), `reach` motif units from the centre to
## each edge, painted at `p_ss` x and filtered down by `result`.
func _init(half_px: float, reach: float, p_ss: int = 1) -> void:
	ss = maxi(p_ss, 1)
	out_side = maxi(int(ceil(2.0 * reach * maxf(half_px, 1.0))), 2)
	side = out_side * ss
	k = maxf(half_px, 1.0) * float(ss)
	centre = Vector2(float(side), float(side)) * 0.5
	img = Image.create(side, side, false, Image.FORMAT_RGBA8)


## The painted image at the result size (the supersampled canvas filtered down).
func result() -> Image:
	if ss > 1:
		img.resize(out_side, out_side, Image.INTERPOLATE_LANCZOS)
		ss = 1
		side = out_side
	return img


## The outer contour width (motif units) at this size: OUTER_W * `mul`, never thinner than OUTER_MIN_PX.
func outer_w(mul: float = 1.0) -> float:
	return maxf(OUTER_W * mul, OUTER_MIN_PX * float(ss) / k)


## The thin inner line width (motif units) at this size.
func inner_w(mul: float = 1.0) -> float:
	return maxf(INNER_W * mul, INNER_MIN_PX * float(ss) / k)


## A tone of `c`: n < 0 shadow steps (darker, leaning violet), n > 0 light steps.
static func tone(c: Color, n: float) -> Color:
	if n < 0.0:
		return c.darkened(-n * DARK_STEP).lerp(SHADOW_HUE, minf(-n * HUE_STEP, 0.6))
	return c.lightened(n * LIGHT_STEP)


# --- geometry helpers (motif units) ---------------------------------------------------------------

## The polygon from its right half (x >= 0, top to bottom), mirrored to the left: a symmetric shape.
static func sym(right: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(right)
	for i in range(right.size() - 1, -1, -1):
		var p: Vector2 = right[i]
		if absf(p.x) > 0.0001:
			out.append(Vector2(-p.x, p.y))
	return out


## The polygon mirrored left-right.
static func mirror(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(pts.size() - 1, -1, -1):
		out.append(Vector2(-pts[i].x, pts[i].y))
	return out


## Chaikin corner cutting of a closed polygon (`iters` rounds): organic curves from a control polygon.
static func smooth(pts: PackedVector2Array, iters: int = 2) -> PackedVector2Array:
	var cur := PackedVector2Array(pts)
	for _i in iters:
		var nxt := PackedVector2Array()
		var n: int = cur.size()
		for j in n:
			var a: Vector2 = cur[j]
			var b: Vector2 = cur[(j + 1) % n]
			nxt.append(a.lerp(b, 0.25))
			nxt.append(a.lerp(b, 0.75))
		cur = nxt
	return cur


## NB1i: a roughened copy of a closed polygon: each vertex pushed in or out by up to `amt` (seeded), after `subdiv` midpoint splits,
## so a smooth outline reads as worn, broken bone or dented metal.
static func rough(pts: PackedVector2Array, amt: float, key: int, subdiv: int = 1) -> PackedVector2Array:
	var cur := PackedVector2Array(pts)
	for _i in subdiv:
		var nxt := PackedVector2Array()
		for j in cur.size():
			nxt.append(cur[j])
			nxt.append(cur[j].lerp(cur[(j + 1) % cur.size()], 0.5))
		cur = nxt
	var out := PackedVector2Array()
	var n: int = cur.size()
	for j in n:
		var t: Vector2 = cur[(j + 1) % n] - cur[(j - 1 + n) % n]
		var nrm := Vector2(-t.y, t.x).normalized()
		out.append(cur[j] + nrm * NbHash.range_f(key, 2600 + j, -amt, amt))
	return out


## Chaikin smoothing of an open polyline (ends kept).
static func smooth_line(pts: PackedVector2Array, iters: int = 2) -> PackedVector2Array:
	var cur := PackedVector2Array(pts)
	for _i in iters:
		if cur.size() < 3:
			return cur
		var nxt := PackedVector2Array([cur[0]])
		for j in cur.size() - 1:
			nxt.append(cur[j].lerp(cur[j + 1], 0.25))
			nxt.append(cur[j].lerp(cur[j + 1], 0.75))
		nxt.append(cur[cur.size() - 1])
		cur = nxt
	return cur


## `n` points on an ellipse (radii `r`) around `c`.
static func oval(c: Vector2, r: Vector2, n: int = 24, rot: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a: float = rot + TAU * float(i) / float(n)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


## A rectangle with cut (bevelled) corners.
static func cut_rect(r: Rect2, cut: float) -> PackedVector2Array:
	return PackedVector2Array([
		r.position + Vector2(cut, 0.0), Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.position.y + cut),
		Vector2(r.end.x, r.end.y - cut), Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x + cut, r.end.y),
		Vector2(r.position.x, r.end.y - cut), Vector2(r.position.x, r.position.y + cut),
	])


static func moved(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + by)
	return out


## The polygon(s) grown (d > 0) or shrunk (d < 0) by `d` motif units, round joins.
static func offset(pts: PackedVector2Array, d: float) -> Array[PackedVector2Array]:
	return Geometry2D.offset_polygon(pts, d, Geometry2D.JOIN_ROUND)


## The part of `pts` inside `clip` (several pieces possible).
static func inside(pts: PackedVector2Array, clip: PackedVector2Array) -> Array[PackedVector2Array]:
	return Geometry2D.intersect_polygons(pts, clip)


## The band of `pts` on the side away from `dir`: what is left of the shape once a copy moved by `dir` covers it.
static func band(pts: PackedVector2Array, dir: Vector2) -> Array[PackedVector2Array]:
	return Geometry2D.clip_polygons(pts, moved(pts, dir))


# --- raster ----------------------------------------------------------------------------------------

## Fills polygons (motif units; even-odd across all of them, so a later ring is a hole) with `col` (alpha < 1 blends).
func fill(polys: Array, col: Color) -> void:
	var px: Array = []
	for poly in polys:
		var q := PackedVector2Array()
		for p in (poly as PackedVector2Array):
			q.append(centre + p * k)
		px.append(q)
	_fill_px(px, col)


func fill1(poly: PackedVector2Array, col: Color) -> void:
	fill([poly], col)


## A stroke along `pts` of width `w` (motif units), round caps and joins.
func stroke(pts: PackedVector2Array, w: float, col: Color, closed: bool = false) -> void:
	if pts.size() < 2:
		return
	var line := PackedVector2Array(pts)
	if closed:
		line.append(pts[0])
	var polys: Array[PackedVector2Array] = Geometry2D.offset_polyline(line, w * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
	fill(polys, col)


## A filled disc.
func disc(c: Vector2, r: float, col: Color) -> void:
	var n: int = clampi(int(r * k * 1.2), 8, 48)
	fill1(oval(c, Vector2(r, r), n), col)


## A soft glow: discs of falling alpha out to `r` (alpha `a` at the core).
func glow(c: Vector2, r: float, col: Color, a: float = 0.35) -> void:
	for i in 4:
		var t: float = 1.0 - float(i) * 0.22
		disc(c, r * t, Color(col, a * (0.3 + 0.2 * float(i))))


## A glow along a polygon: grown copies of falling alpha.
func glow_poly(pts: PackedVector2Array, grow: float, col: Color, a: float = 0.3) -> void:
	for i in 3:
		fill(offset(pts, grow * (1.0 - float(i) * 0.33)), Color(col, a * (0.35 + 0.25 * float(i))))


func _fill_px(polys: Array, col: Color) -> void:
	var edges: Array[Vector4] = []
	var ymin: float = INF
	var ymax: float = -INF
	for poly in polys:
		var pts: PackedVector2Array = poly
		var n: int = pts.size()
		if n < 3:
			continue
		for i in n:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % n]
			if absf(a.y - b.y) < 0.0001:
				continue
			if a.y > b.y:
				var t: Vector2 = a
				a = b
				b = t
			edges.append(Vector4(a.y, b.y, a.x, (b.x - a.x) / (b.y - a.y)))
			ymin = minf(ymin, a.y)
			ymax = maxf(ymax, b.y)
	if edges.is_empty():
		return
	edges.sort_custom(func(p: Vector4, q: Vector4) -> bool: return p.x < q.x)
	var opaque: bool = col.a >= 0.999
	var strip: Image = null
	if not opaque:
		strip = Image.create(side, 1, false, Image.FORMAT_RGBA8)
		strip.fill(col)
	var y0: int = maxi(0, int(floor(ymin)))
	var y1: int = mini(side - 1, int(ceil(ymax)))
	var active: Array[Vector4] = []
	var nxt: int = 0
	for y in range(y0, y1 + 1):
		var sy: float = float(y) + 0.5
		while nxt < edges.size() and edges[nxt].x <= sy:
			active.append(edges[nxt])
			nxt += 1
		var xs := PackedFloat32Array()
		var keep: Array[Vector4] = []
		for ed in active:
			if ed.y > sy:
				keep.append(ed)
				if ed.x <= sy:
					xs.append(ed.z + (sy - ed.x) * ed.w)
		active = keep
		xs.sort()
		var i: int = 0
		while i + 1 < xs.size():
			var xa: int = maxi(0, int(round(xs[i])))
			var xb: int = mini(side, int(round(xs[i + 1])))
			if xb > xa:
				if opaque:
					img.fill_rect(Rect2i(xa, y, xb - xa, 1), col)
				else:
					img.blend_rect(strip, Rect2i(0, 0, xb - xa, 1), Vector2i(xa, y))
			i += 2


# --- illustration layers ---------------------------------------------------------------------------

## The heavy ink contour under a shape (or several): grown by the outer width.
func contour(pts: PackedVector2Array, mul: float = 1.0) -> void:
	fill(offset(pts, outer_w(mul * (HERO_CONTOUR_K if hero else 1.0))), INK)


## A bevelled, lit plate: ink contour, base tone, two shadow bands (bottom-right), rim light and a specular glint (top-left).
## `d` is the bevel depth (motif units); `mul` scales the contour.
func plate(pts: PackedVector2Array, base: Color, d: float, mul: float = 1.0) -> void:
	contour(pts, mul)
	shade(pts, base, d)


## The shading stack of `plate` without the contour (for a part painted over another).
func shade(pts: PackedVector2Array, base: Color, d: float) -> void:
	fill1(pts, base)
	fill(band(pts, LIGHT * d * FORM_K), Color(tone(base, -1.0), FORM_ALPHA))
	fill(band(pts, -LIGHT * d * POOL_K), Color(tone(base, 1.0), FORM_ALPHA * 0.7))
	fill(band(pts, LIGHT * d), tone(base, -1.0))
	fill(band(pts, LIGHT * d * DEEP_K), tone(base, -2.0))
	fill(band(pts, -LIGHT * d * RIM_K), tone(base, 1.0))
	var glint: Array[PackedVector2Array] = band(pts, -LIGHT * d * SPEC_K)
	var bb: Rect2 = _bounds(pts)
	var corner := PackedVector2Array([bb.position - Vector2.ONE, Vector2(bb.get_center().x, bb.position.y - 1.0), Vector2(bb.position.x - 1.0, bb.get_center().y)])
	for g in glint:
		fill(inside(g, corner), tone(base, 2.4))
	if hero and d >= HERO_WEAR_MIN_D:
		var wk: int = int(bb.position.x * 997.0) * 5 + int(bb.position.y * 991.0) * 11 + 7
		wear(pts, base, wk, clampi(int(bb.get_area() * HERO_WEAR_DENSITY), HERO_WEAR_N.x, HERO_WEAR_N.y))
	if d >= DETAIL_MIN_D:
		var seedk: int = int(bb.position.x * 1000.0) * 7 + int(bb.position.y * 1000.0) * 13 + int(bb.size.x * 1000.0)
		for piece in band(pts, LIGHT * d * HATCH_K):
			hatch(piece, HATCH_GAP, PI * 0.25, inner_w(0.6), Color(INK, HATCH_ALPHA))
		for i in SCRATCHES:
			var a := bb.position + Vector2(NbHash.unit(seedk, 500 + i), NbHash.unit(seedk, 520 + i)) * bb.size
			var dir := Vector2.from_angle(NbHash.range_f(seedk, 540 + i, -0.6, 0.6)) * NbHash.range_f(seedk, 560 + i, 0.05, 0.14)
			for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, a + dir, a + dir * 1.6 + Vector2(0.0, 0.02)]), pts):
				stroke(piece, inner_w(0.7), Color(tone(base, 2.2), 0.7))
				stroke(moved(piece, -LIGHT * inner_w(0.7)), inner_w(0.5), Color(tone(base, -2.0), 0.6))


## A recess (eye socket, vent, slot): a deep dark fill, the lit far wall (bottom-right) and the cast shadow under the near rim.
func recess(pts: PackedVector2Array, wall: Color, d: float) -> void:
	fill1(pts, tone(wall, -3.2))
	fill(band(pts, LIGHT * d), tone(wall, -1.6))
	fill(band(pts, -LIGHT * d * 0.6), Color(INK, 0.85))
	stroke(pts, inner_w(), INK, true)


## A carved seam: a thin ink line with a light edge below-right of it.
func seam(pts: PackedVector2Array, surface: Color, closed: bool = false) -> void:
	var w: float = inner_w()
	stroke(moved(pts, -LIGHT * w * 1.1), w * 0.9, tone(surface, 1.4), closed)
	stroke(pts, w, INK, closed)


## A bolt / rivet: a small lit dome with a ring.
func bolt(c: Vector2, r: float, metal: Color) -> void:
	disc(c, r + outer_w(0.35), INK)
	disc(c, r, tone(metal, -0.6))
	disc(c + LIGHT * r * 0.18, r * 0.7, metal)
	disc(c + LIGHT * r * 0.4, r * 0.28, tone(metal, 2.5))


## Hatching inside `region`: parallel lines `gap` apart at `angle`, width `w`.
func hatch(region: PackedVector2Array, gap: float, angle: float, w: float, col: Color) -> void:
	var bb: Rect2 = _bounds(region)
	var r: float = bb.size.length()
	var dir := Vector2(cos(angle), sin(angle))
	var nrm := Vector2(-dir.y, dir.x)
	var c: Vector2 = bb.get_center()
	var t: float = -r * 0.5
	while t <= r * 0.5:
		var a: Vector2 = c + nrm * t - dir * r
		var b: Vector2 = c + nrm * t + dir * r
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), region):
			stroke(piece, w, col)
		t += gap
	return


## Stipple: `n` seeded dots (radius `r` motif units) inside `region`.
func stipple(region: PackedVector2Array, n: int, r: float, col: Color, key: int) -> void:
	var bb: Rect2 = _bounds(region)
	var rp: int = maxi(1, int(round(r * k)))
	for i in n:
		var p := bb.position + Vector2(NbHash.unit(key, 700 + i * 2), NbHash.unit(key, 701 + i * 2)) * bb.size
		if Geometry2D.is_point_in_polygon(p, region):
			_dot(p, rp, col)


## A spray-paint dot (pixel square) at motif point `p`.
func _dot(p: Vector2, rp: int, col: Color) -> void:
	var q: Vector2 = centre + p * k
	var x: int = int(q.x) - rp / 2
	var y: int = int(q.y) - rp / 2
	if x < 0 or y < 0 or x + rp > side or y + rp > side:
		return
	if col.a >= 0.999:
		img.fill_rect(Rect2i(x, y, rp, rp), col)
	else:
		var sq := Image.create(rp, rp, false, Image.FORMAT_RGBA8)
		sq.fill(col)
		img.blend_rect(sq, Rect2i(0, 0, rp, rp), Vector2i(x, y))


## Overspray: seeded dots in a ring (radii `r0`..`r1`) around the centre.
func overspray(n: int, r0: float, r1: float, col: Color, key: int) -> void:
	for i in n:
		var a: float = NbHash.range_f(key, 300 + i, 0.0, TAU)
		var d: float = NbHash.range_f(key, 340 + i, r0, r1)
		var rp: int = 1 + NbHash.index(key, 380 + i, maxi(2, int(k * 0.03)))
		_dot(Vector2(cos(a), sin(a)) * d, rp, Color(col, NbHash.range_f(key, 420 + i, 0.35, 0.75)))


## A crack network: from `start`, a jagged branching walk (seeded by `key`), clipped to `region`, carved (ink plus a light edge).
## NB1i: `w_mul` thins the lines (a fine hairline network at hero size).
func cracks(region: PackedVector2Array, start: Vector2, heading: float, length: float, surface: Color, key: int, depth: int = 3, w_mul: float = 1.0) -> void:
	var lines: Array[PackedVector2Array] = []
	_crack_walk(lines, start, heading, length, key, depth)
	for l in lines:
		for piece in Geometry2D.intersect_polyline_with_polygon(l, region):
			var w: float = inner_w((1.1 if l.size() > 4 else 0.8) * w_mul)
			stroke(moved(piece, -LIGHT * w), w * 0.8, Color(tone(surface, 1.5), 0.55))
			stroke(piece, w, INK)


func _crack_walk(out: Array[PackedVector2Array], p0: Vector2, heading: float, length: float, key: int, depth: int) -> void:
	var pts := PackedVector2Array([p0])
	var p: Vector2 = p0
	var a: float = heading
	var steps: int = 4 + NbHash.index(key, 1, 4)
	var step: float = length / float(steps)
	for i in steps:
		a += NbHash.range_f(key, 10 + i, -0.7, 0.7)
		p += Vector2(cos(a), sin(a)) * step * NbHash.range_f(key, 30 + i, 0.6, 1.3)
		pts.append(p)
		if depth > 0 and NbHash.unit(key, 50 + i) < 0.35:
			var side_a: float = a + (0.9 if NbHash.unit(key, 70 + i) < 0.5 else -0.9)
			_crack_walk(out, p, side_a, length * 0.45, key * 31 + i * 7 + 3, depth - 1)
	out.append(pts)


## A circuit trace etched into a surface: a PCB route (45-degree turns) from `start`, seeded, clipped to `region`, with solder pads
## at the ends and a via or two along it. Glow in `col`, ink bed under it. NB1i: `w_mul` sharpens (thins) the trace and its pads.
func trace(region: PackedVector2Array, start: Vector2, heading: float, length: float, col: Color, key: int, w_mul: float = 1.0) -> void:
	var pts := PackedVector2Array([start])
	var p: Vector2 = start
	var a: float = snappedf(heading, PI * 0.25)
	var steps: int = 3 + NbHash.index(key, 2, 3)
	for i in steps:
		var l: float = length / float(steps) * NbHash.range_f(key, 90 + i, 0.5, 1.4)
		p += Vector2(cos(a), sin(a)) * l
		pts.append(p)
		a += PI * 0.25 * (1.0 if NbHash.unit(key, 110 + i) < 0.5 else -1.0)
	var w: float = inner_w(1.25 * w_mul)
	for piece in Geometry2D.intersect_polyline_with_polygon(pts, region):
		stroke(piece, w * 3.2, Color(col, 0.18 * w_mul))
		stroke(piece, w * 2.0, INK)
		stroke(piece, w, col)
	for i in [0, pts.size() - 1]:
		if Geometry2D.is_point_in_polygon(pts[i], region):
			pad(pts[i], w * 2.2, col)
	if pts.size() > 3 and Geometry2D.is_point_in_polygon(pts[2], region):
		disc(pts[2], w * 1.3, INK)
		disc(pts[2], w * 0.75, tone(col, 1.5))


## A solder pad / via: an ink ring, the pad and a drilled hole.
func pad(c: Vector2, r: float, col: Color) -> void:
	disc(c, r * 1.35, INK)
	disc(c, r, col)
	disc(c + LIGHT * r * 0.25, r * 0.45, tone(col, 2.0))
	disc(c, r * 0.4, INK)


# --- NB1i hero-scale detail -------------------------------------------------------------------------

## Result pixels per motif unit (the on-screen detail budget: hero images get the finer layers).
func px_scale() -> float:
	return k / float(ss)


## NB1i: stepped form tones: `n` thin shadow bands stacked toward the bottom-right (each `step` deep, alpha `a`) and half as many
## light bands toward the top-left, so a surface turns in many small tonal steps instead of two flat ones.
func tonal_steps(pts: PackedVector2Array, base: Color, n: int, step: float, a: float) -> void:
	for i in n:
		fill(band(pts, LIGHT * step * float(i + 1)), Color(tone(base, -0.7 - 0.12 * float(i)), a))
	for i in floori(float(n) * 0.5):
		fill(band(pts, -LIGHT * step * float(i + 1)), Color(tone(base, 0.8), a * 0.8))


## NB1i: pitting: `n` seeded pits (radius between `r.x` and `r.y`) inside `region`: a dark hollow with its lit far wall bottom-right
## and a few pin-pricks, the porous texture of old bone or corroded metal.
func pits(region: PackedVector2Array, n: int, r: Vector2, surface: Color, key: int) -> void:
	var bb: Rect2 = _bounds(region)
	for i in n:
		var c := bb.position + Vector2(NbHash.unit(key, 1300 + i * 3), NbHash.unit(key, 1301 + i * 3)) * bb.size
		if not Geometry2D.is_point_in_polygon(c, region):
			continue
		var rr: float = lerpf(r.x, r.y, NbHash.unit(key, 1302 + i * 3))
		if rr * px_scale() < 1.2:
			_dot(c, maxi(1, int(round(rr * k))), Color(tone(surface, -2.6), 0.75))
			continue
		disc(c, rr, Color(tone(surface, -2.8), 0.8))
		disc(c - LIGHT * rr * 0.4, rr * 0.55, Color(tone(surface, 0.6), 0.55))
		disc(c + LIGHT * rr * 0.15, rr * 0.45, Color(INK, 0.6))


## NB1i: mottling: `n` seeded soft blotches (radius up to `r`, irregular ovals) of a slightly darker or lighter tone inside `region`, so
## a big surface is never one flat colour (stained bone, weathered paint).
func mottle(region: PackedVector2Array, base: Color, n: int, r: float, key: int) -> void:
	var bb: Rect2 = _bounds(region)
	for i in n:
		var c := bb.position + Vector2(NbHash.unit(key, 2100 + i * 4), NbHash.unit(key, 2101 + i * 4)) * bb.size
		var rr: float = r * NbHash.range_f(key, 2102 + i * 4, 0.3, 1.0)
		var dark: bool = NbHash.unit(key, 2103 + i * 4) < 0.6
		var blot := oval(c, Vector2(rr, rr * NbHash.range_f(key, 2400 + i, 0.4, 1.0)), 10, NbHash.range_f(key, 2500 + i, 0.0, PI))
		for piece in inside(blot, region):
			fill1(piece, Color(tone(base, -1.2 if dark else 0.9), 0.1))


## NB1i: wear on a plate: `n` scratches (a light gouge with a dark lip), edge chips along its rim (dark nicks with a lit lower lip)
## and grime toward the bottom; all clipped to `pts`, seeded by `key`.
func wear(pts: PackedVector2Array, base: Color, key: int, n: int) -> void:
	var bb: Rect2 = _bounds(pts)
	for i in n:
		var a := bb.position + Vector2(NbHash.unit(key, 1500 + i), NbHash.unit(key, 1540 + i)) * bb.size
		var dir := Vector2.from_angle(NbHash.range_f(key, 1580 + i, -0.9, 0.9)) * NbHash.range_f(key, 1620 + i, 0.04, 0.18)
		var line := PackedVector2Array([a, a + dir * 0.5 + Vector2(0.0, NbHash.range_f(key, 1660 + i, -0.01, 0.01)), a + dir])
		for piece in Geometry2D.intersect_polyline_with_polygon(line, pts):
			stroke(moved(piece, -LIGHT * inner_w(0.4)), inner_w(0.45), Color(tone(base, -2.0), 0.6))
			stroke(piece, inner_w(0.45), Color(tone(base, 1.6), 0.45))
	var m: int = pts.size()
	for i in floori(float(n) * 0.5):
		var j: int = NbHash.index(key, 1700 + i, m)
		var e: Vector2 = pts[j].lerp(pts[(j + 1) % m], NbHash.unit(key, 1740 + i))
		var rr: float = NbHash.range_f(key, 1780 + i, 0.012, 0.03)
		var chip := oval(e, Vector2(rr * 1.4, rr), 7, NbHash.range_f(key, 1820 + i, 0.0, PI))
		for piece in inside(chip, pts):
			fill1(piece, Color(tone(base, -3.0), 0.9))
			stroke(moved(piece, -LIGHT * rr * 0.35), inner_w(0.4), Color(tone(base, 1.8), 0.6))
	for piece in band(pts, LIGHT * (bb.size.y * 0.12)):
		stipple(piece, n * 10, 0.006, Color(tone(base, -2.6), 0.5), key + 41)


## NB1i: extra panel seams across a plate: `n` seeded straight cuts (horizontal, vertical or 45 degrees) clipped to `pts`, a rivet
## at each end inside the plate.
func panel_seams(pts: PackedVector2Array, surface: Color, metal: Color, key: int, n: int) -> void:
	var bb: Rect2 = _bounds(pts)
	for i in n:
		var a := bb.position + Vector2(NbHash.unit(key, 1900 + i), NbHash.unit(key, 1930 + i)) * bb.size
		var ang: float = PI * 0.25 * float(NbHash.index(key, 1960 + i, 4))
		var l: float = NbHash.range_f(key, 1990 + i, 0.15, 0.4)
		var b: Vector2 = a + Vector2.from_angle(ang) * l
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), pts):
			seam(piece, surface)
			for q in [piece[0], piece[piece.size() - 1]]:
				if Geometry2D.is_point_in_polygon(q, pts):
					bolt(q, 0.016, metal)


static func _bounds(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r
