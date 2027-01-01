class_name HqStickerKit
extends RefCounted
## HQ1 (designer 2026-11-29: new stickers for the PCW1 pieces): the HQ sticker kit, drawn procedurally on any CanvasItem. One plate
## (the hq_ig5 finish: a drop shadow, a white die-cut edge, an ink keyline, a bevelled field with a gloss and a sheen) and the
## pictograms the PCW1 pieces wear: one motif for each of the six cell doctrines (HQ2: worn as a wedge-shaped sticker on the /root wheel) and the BENCH tag's bench.
## Stickers are paper, never holo: no shader, no new red, no faces. Pure drawing; changes nothing.

## The plate's finish (the screen's hq_ig5 values): drop shadow offset (share of the short side) and alpha, the die-cut edge and the
## keyline (px share of the short side, with a floor of one px), the bevel width (share), its light and dark lifts, the gloss and
## the sheen alphas.
const DROP := Vector2(0.0, 0.05)
const DROP_A := 0.45
const CORNER := 0.14
const DIE := 0.07
const KEYLINE := 0.025
const BEVEL := 0.06
const BEVEL_LIGHT := 0.22
const BEVEL_DARK := 0.3
const GLOSS_A := 0.07
const SHEEN_A := 0.17
const SHEEN_W := 0.2
const RIM_A := 0.85
## HQ2: a wedge sticker's inset inside its wedge (share of the ring's depth), its arc's steps and its pictogram's share of the sticker's
## short side.
const W_INSET := 0.05
const W_ARC_STEPS := 10
const W_ICON := 0.8
## PTT3: the core sticker's pictogram (share of the radius), the pen loop's wobble (px), waves, line width (px) and alpha.
const CORE_ICON := 1.15
const PEN_WOBBLE := 0.5
const PEN_WAVES := 3.0
const PEN_PX := 2.5
const PEN_A := 0.95
## A pictogram's line width as a share of its square.
const LINE := 0.085
## The doctrine ids the kit has a motif for (the suffix after `b_cell_doctrine_`).
const MOTIFS: PackedStringArray = ["discipline", "ghost", "hardline", "leak", "open_source", "scorched", "entrench"]


## The motif key of a doctrine content id ("b_cell_doctrine_ghost" -> "ghost").
static func motif_key(doctrine_id: String) -> String:
	return doctrine_id.trim_prefix("b_cell_doctrine_")


## The die-cut plate of `r` in `tint` at alpha `a`; returns the face rect (inside the keyline and the bevel).
static func plate(ci: CanvasItem, r: Rect2, tint: Color, a: float = 1.0) -> Rect2:
	var s: float = minf(r.size.x, r.size.y)
	var cr: int = maxi(2, roundi(s * CORNER))
	var sh := StyleBoxFlat.new()
	sh.bg_color = Color(Palette.INK, DROP_A * a)
	sh.set_corner_radius_all(cr)
	ci.draw_style_box(sh, Rect2(r.position + DROP * s, r.size))
	var e := StyleBoxFlat.new()
	e.bg_color = Color(Palette.STICKER_DIE_CUT, a)
	e.set_corner_radius_all(cr)
	ci.draw_style_box(e, r)
	var die: float = maxf(1.0, s * DIE)
	var k := StyleBoxFlat.new()
	k.bg_color = Color(Palette.INK, a)
	k.set_corner_radius_all(maxi(1, cr - 1))
	ci.draw_style_box(k, r.grow(-die))
	var key: float = maxf(1.0, s * KEYLINE)
	var fr: Rect2 = r.grow(-die - key)
	var bw: float = maxf(2.0, s * BEVEL)
	var bv := StyleBoxFlat.new()
	bv.bg_color = Color(tint.darkened(BEVEL_DARK), a)
	bv.border_color = Color(tint.lightened(BEVEL_LIGHT), a)
	bv.border_width_top = int(bw)
	bv.border_width_left = maxi(1, int(bw) - 1)
	bv.set_corner_radius_all(maxi(1, cr - 2))
	ci.draw_style_box(bv, fr)
	var face := Rect2(fr.position + Vector2(bw - 1.0, bw), fr.size - Vector2(bw * 2.0 - 1.0, bw * 2.0))
	var fld := StyleBoxFlat.new()
	fld.bg_color = Color(tint, a)
	fld.set_corner_radius_all(maxi(1, cr - 3))
	ci.draw_style_box(fld, face)
	ci.draw_rect(Rect2(face.position + Vector2(1.0, 1.0), Vector2(face.size.x - 2.0, face.size.y * 0.4)), Color(Palette.PAPER, GLOSS_A * a))
	var sw: float = face.size.x * SHEEN_W
	var x0: float = face.position.x + face.size.x * 0.58
	var lean: float = face.size.y * 0.6
	var band := PackedVector2Array([Vector2(x0, face.position.y), Vector2(x0 + sw, face.position.y), Vector2(x0 + sw - lean, face.end.y),
		Vector2(x0 - lean, face.end.y)])
	var box := PackedVector2Array([face.position, Vector2(face.end.x, face.position.y), face.end, Vector2(face.position.x, face.end.y)])
	for poly in Geometry2D.intersect_polygons(band, box):
		ci.draw_colored_polygon(poly, Color(Palette.PAPER, SHEEN_A * a))
	ci.draw_line(face.position + Vector2(float(cr) - 3.0, 0.5), Vector2(face.end.x - float(cr) + 3.0, face.position.y + 0.5),
		Color(tint.lightened(0.6), RIM_A * a), 1.0, true)
	return face


## HQ2 (designer 2026-11-29): a doctrine sticker is the wedge itself: an annular sector from `r0` to `r1` around `c`, centred on compass
## `deg_mid` and `span` degrees wide, die-cut like the plate (a drop shadow, a white edge, an ink keyline, a bevel, a gloss), the doctrine
## colour filling it, its pictogram upright in the middle and no words. `off` greys it (a cracked wedge). Returns the polygon of the
## sticker's outer edge (the die-cut). `die_col`: the die-cut edge's colour (white by default; PTT1d's talent wheel passes Palette.INK).
static func doctrine_wedge(ci: CanvasItem, c: Vector2, r0: float, r1: float, deg_mid: float, span: float, doctrine_id: String,
		tint: Color, off: bool = false, die_col: Color = Palette.STICKER_DIE_CUT) -> PackedVector2Array:
	var a: float = 0.55 if off else 1.0
	var base: Color = Palette.DISABLED if off else tint
	var outer: PackedVector2Array = wedge_outer(c, r0, r1, deg_mid, span)
	var s: float = minf(r1 - r0, (r0 + r1) * 0.5 * deg_to_rad(span))
	_fill(ci, _shift(outer, DROP * s), Color(Palette.INK, DROP_A * a))
	_fill(ci, outer, Color(die_col, a))
	var key: PackedVector2Array = shrink(outer, maxf(1.0, s * DIE))
	_fill(ci, key, Color(Palette.INK, a))
	var bev: PackedVector2Array = shrink(key, maxf(1.0, s * KEYLINE))
	var bw: float = maxf(2.0, s * BEVEL)
	_fill(ci, bev, Color(base.lightened(BEVEL_LIGHT), a))
	for poly in Geometry2D.clip_polygons(bev, _shift(bev, Vector2(0.0, -bw))):
		_fill(ci, poly, Color(base.darkened(BEVEL_DARK), a))
	var face: PackedVector2Array = shrink(bev, bw * 0.8)
	_fill(ci, face, Color(base, a))
	var gloss: PackedVector2Array = sector(c, (r0 + r1) * 0.5, r1 + s, deg_mid, span + 4.0, W_ARC_STEPS)
	for poly in Geometry2D.intersect_polygons(face, gloss):
		_fill(ci, poly, Color(Palette.PAPER, GLOSS_A * a))
	var mid: Vector2 = polar(c, (r0 + r1) * 0.5, deg_mid)
	var m: float = s * W_ICON
	motif(ci, motif_key(doctrine_id), Rect2(mid - Vector2(m, m) * 0.5, Vector2(m, m)), Palette.INK, Palette.PAPER, a)
	return outer


## The die-cut edge of a wedge sticker: the wedge's sector pulled in by the inset (inside the wedge on every side).
static func wedge_outer(c: Vector2, r0: float, r1: float, deg_mid: float, span: float) -> PackedVector2Array:
	return sector(c, r0 + (r1 - r0) * W_INSET, r1 - (r1 - r0) * W_INSET, deg_mid, span * (1.0 - W_INSET), W_ARC_STEPS)


## The compass point (degrees clockwise from up) at radius `r` round `c`.
static func polar(c: Vector2, r: float, deg: float) -> Vector2:
	var t: float = deg_to_rad(deg)
	return c + Vector2(sin(t), -cos(t)) * r


## The annular sector from `r0` to `r1`, centred on compass `deg_mid`, `span` degrees wide: the outer arc clockwise, then the inner back.
static func sector(c: Vector2, r0: float, r1: float, deg_mid: float, span: float, steps: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in steps + 1:
		pts.append(polar(c, r1, deg_mid - span * 0.5 + span * float(i) / float(steps)))
	for i in steps + 1:
		pts.append(polar(c, r0, deg_mid + span * 0.5 - span * float(i) / float(steps)))
	return pts


## `poly` pulled in by `d` px on every side (rounded corners), the largest piece when it splits.
static func shrink(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var best := PackedVector2Array()
	for p in Geometry2D.offset_polygon(poly, -d, Geometry2D.JOIN_ROUND):
		if Geometry2D.is_polygon_clockwise(p) == Geometry2D.is_polygon_clockwise(poly) and p.size() > best.size():
			best = p
	return best if best.size() >= 3 else poly


static func _shift(poly: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(p + by)
	return out


static func _fill(ci: CanvasItem, poly: PackedVector2Array, col: Color) -> void:
	if poly.size() >= 3 and not Geometry2D.triangulate_polygon(poly).is_empty():
		ci.draw_colored_polygon(poly, col)


## PTT3: the round core sticker of the talent wheel: a disc at `c`, radius `r`, die-cut like `doctrine_wedge` (a drop shadow, an edge in
## `die_col`, an ink keyline, a bevel, the colour `tint`), the pictogram `key` (a `motif` key, e.g. "tal_DAMAGE") on it. `off` greys it.
static func core_sticker(ci: CanvasItem, c: Vector2, r: float, tint: Color, die_col: Color = Palette.STICKER_DIE_CUT, key: String = "",
		off: bool = false) -> void:
	var a: float = 0.55 if off else 1.0
	var base: Color = Palette.DISABLED if off else tint
	var inner: float = 1.0 - DIE - KEYLINE
	ci.draw_circle(c + DROP * r, r, Color(Palette.INK, DROP_A * a))
	ci.draw_circle(c, r, Color(die_col, a))
	ci.draw_circle(c, r * (1.0 - DIE), Color(Palette.INK, a))
	ci.draw_circle(c, r * inner, Color(base.lightened(BEVEL_LIGHT), a))
	ci.draw_circle(c + Vector2(0.0, r * BEVEL), r * (inner - BEVEL), Color(base.darkened(BEVEL_DARK), a))
	ci.draw_circle(c + Vector2(0.0, r * BEVEL * 0.4), r * (inner - BEVEL * 1.4), Color(base, a))
	var m: float = r * CORE_ICON
	motif(ci, key, Rect2(c - Vector2(m, m) * 0.5, Vector2(m, m)), Palette.INK, Palette.PAPER, a)


## PTT3: the BENCH tag drawn at compass angle `deg` (its text turned upright on the lower half), centred on `at`, `sz` big
## (`bench_tag_size`).
static func bench_tag_rot(ci: CanvasItem, at: Vector2, deg: float, sz: Vector2, words: String, font: Font, fs: int) -> void:
	var rot: float = deg_to_rad(deg)
	if deg > 90.0 and deg < 270.0:
		rot += PI
	ci.draw_set_transform(at, rot, Vector2.ONE)
	bench_tag(ci, Rect2(-sz * 0.5, sz), words, font, fs)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## PTT3: a closed pen loop round `poly`: one ink line with a slow wobble (`seed` sets its phase) that closes on itself.
static func pen_loop(ci: CanvasItem, poly: PackedVector2Array, seed: int) -> void:
	var n: int = poly.size()
	if n < 3:
		return
	var pts := PackedVector2Array()
	for i in n:
		var t: float = float(i) / float(n)
		var nrm: Vector2 = (poly[(i + 1) % n] - poly[(i - 1 + n) % n]).orthogonal().normalized()
		pts.append(poly[i] + nrm * sin(TAU * (PEN_WAVES + seed % 3) * t + float(seed)) * PEN_WOBBLE)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(Palette.INK, PEN_A), PEN_PX, true)


## The BENCH tag: an amber plate, a bench in a square at the left, the word.
static func bench_tag_size(font: Font, words: String, fs: int) -> Vector2:
	var sz: Vector2 = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var h: float = sz.y + fs * 0.7
	return Vector2(h + sz.x + h * 0.3, h)


## Draws the BENCH tag in `r`.
static func bench_tag(ci: CanvasItem, r: Rect2, words: String, font: Font, fs: int) -> void:
	var face: Rect2 = plate(ci, r, Palette.CRT_AMBER)
	var m: float = face.size.y * 0.92
	bench(ci, Rect2(face.position + Vector2(face.size.y * 0.02, (face.size.y - m) * 0.5), Vector2(m, m)), Palette.INK)
	ci.draw_string(font, Vector2(face.position.x + m + face.size.y * 0.06, face.get_center().y + font.get_ascent(fs) * 0.36), words,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.INK)


## The point at (u, v) in 0..1 of square `r`.
static func _p(r: Rect2, u: float, v: float) -> Vector2:
	return r.position + Vector2(u, v) * r.size


static func _pts(r: Rect2, uv: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in uv:
		out.append(_p(r, float((q as Array)[0]), float((q as Array)[1])))
	return out


## The pictogram of motif `key` (one of MOTIFS) in square `r`: ink strokes, `hi` the paper highlight.
static func motif(ci: CanvasItem, key: String, r: Rect2, ink: Color, hi: Color, a: float = 1.0) -> void:
	var w: float = maxf(1.5, r.size.x * LINE)
	var c := Color(ink, a)
	var h := Color(hi, a)
	match key:
		"discipline":
			# rank chevrons: three stacked, the top one filled
			for i in 3:
				var y: float = 0.22 + 0.24 * float(i)
				var v := _pts(r, [[0.16, y + 0.16], [0.5, y - 0.04], [0.84, y + 0.16]])
				ci.draw_polyline(v, c, w * 1.2, true)
			ci.draw_colored_polygon(_pts(r, [[0.3, 0.9], [0.7, 0.9], [0.5, 0.78]]), c)
		"ghost":
			var g: Array = [[0.2, 0.86], [0.2, 0.46]]
			for i in 9:
				var t: float = PI + PI * float(i) / 8.0
				g.append([0.5 + 0.3 * cos(t), 0.46 + 0.3 * sin(t)])
			g.append_array([[0.8, 0.86], [0.7, 0.76], [0.6, 0.86], [0.5, 0.76], [0.4, 0.86], [0.3, 0.76]])
			ci.draw_colored_polygon(_pts(r, g), c)
			# a fading trail of dashes (no face: a sheet that is going)
			for i in 3:
				var y: float = 0.4 + 0.18 * float(i)
				ci.draw_line(_p(r, 0.04, y), _p(r, 0.13 - 0.03 * float(i), y), h, w * 0.8)
			ci.draw_line(_p(r, 0.4, 0.56), _p(r, 0.62, 0.56), h, w * 0.7)
		"hardline":
			# a plug and its cable: the cable runs in from the left, the plug's body, three pins
			ci.draw_polyline(_pts(r, [[0.04, 0.78], [0.2, 0.78], [0.34, 0.52]]), c, w * 1.1, true)
			ci.draw_rect(Rect2(_p(r, 0.34, 0.3), r.size * Vector2(0.46, 0.4)), c)
			ci.draw_rect(Rect2(_p(r, 0.8, 0.4), r.size * Vector2(0.14, 0.2)), c)
			for i in 3:
				ci.draw_line(_p(r, 0.42 + 0.12 * float(i), 0.36), _p(r, 0.42 + 0.12 * float(i), 0.62), h, w * 0.6)
		"leak":
			# a drop falling from a split pipe, a ripple under it
			ci.draw_line(_p(r, 0.12, 0.14), _p(r, 0.88, 0.14), c, w * 1.4)
			var d: Array = [[0.5, 0.26]]
			for i in 13:
				var t: float = -0.55 * PI + 1.9 * PI * float(i) / 12.0 - 0.18 * PI
				d.append([0.5 + 0.2 * cos(t), 0.62 + 0.2 * sin(t)])
			ci.draw_colored_polygon(_pts(r, d), c)
			ci.draw_line(_p(r, 0.42, 0.58), _p(r, 0.46, 0.7), h, w * 0.7)
			ci.draw_arc(_p(r, 0.5, 0.92), r.size.x * 0.2, PI * 1.1, PI * 1.9, 10, c, w * 0.7, true)
		"open_source":
			# </> : the angle brackets and the slash
			ci.draw_polyline(_pts(r, [[0.34, 0.26], [0.1, 0.5], [0.34, 0.74]]), c, w * 1.3, true)
			ci.draw_polyline(_pts(r, [[0.66, 0.26], [0.9, 0.5], [0.66, 0.74]]), c, w * 1.3, true)
			ci.draw_line(_p(r, 0.57, 0.2), _p(r, 0.43, 0.8), c, w * 1.1)
		"entrench":
			# a dug-in emplacement: a low parapet of stacked sandbags (three below, two offset above) on a ground line with a trench
			# dip in front of it; each bag a pillow with a paper seam
			for row in 2:
				var ys: float = 0.66 - 0.22 * float(row)
				var xs: Array = [0.22, 0.5, 0.78] if row == 0 else [0.36, 0.64]
				for cx in xs:
					var bag: Array = []
					for i in 16:
						var t: float = TAU * float(i) / 16.0
						var ct: float = cos(t)
						var st: float = sin(t)
						bag.append([float(cx) + 0.13 * signf(ct) * pow(absf(ct), 0.6), ys + 0.1 * signf(st) * pow(absf(st), 0.8)])
					ci.draw_colored_polygon(_pts(r, bag), c)
					ci.draw_line(_p(r, float(cx) - 0.07, ys - 0.02), _p(r, float(cx) + 0.07, ys - 0.02), h, w * 0.5)
			ci.draw_polyline(_pts(r, [[0.04, 0.9], [0.3, 0.9], [0.4, 0.96], [0.6, 0.96], [0.7, 0.9], [0.96, 0.9]]), c, w * 0.9, true)
		"scorched":
			# a flame with a hot core
			var f: Array = [[0.5, 0.06], [0.64, 0.34], [0.74, 0.28], [0.82, 0.56], [0.7, 0.88], [0.5, 0.94], [0.3, 0.88], [0.18, 0.62],
				[0.28, 0.46], [0.38, 0.52]]
			ci.draw_colored_polygon(_pts(r, f), c)
			ci.draw_colored_polygon(_pts(r, [[0.5, 0.5], [0.6, 0.7], [0.55, 0.84], [0.45, 0.84], [0.4, 0.7]]), h)
		_:
			if TalentPictograms.has_key(key):
				TalentPictograms.draw(ci, key, r, ink, hi, a)
			else:
				ci.draw_arc(_p(r, 0.5, 0.5), r.size.x * 0.34, 0.0, TAU, 20, c, w, true)


## A bench: the seat, the backrest and two legs.
static func bench(ci: CanvasItem, r: Rect2, ink: Color) -> void:
	var w: float = maxf(2.0, r.size.x * 0.14)
	ci.draw_line(_p(r, 0.12, 0.34), _p(r, 0.88, 0.34), ink, w)
	ci.draw_line(_p(r, 0.1, 0.58), _p(r, 0.9, 0.58), ink, w * 1.2)
	ci.draw_line(_p(r, 0.22, 0.58), _p(r, 0.18, 0.88), ink, w)
	ci.draw_line(_p(r, 0.78, 0.58), _p(r, 0.82, 0.88), ink, w)
