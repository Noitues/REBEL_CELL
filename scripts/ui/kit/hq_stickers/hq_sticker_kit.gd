class_name HqStickerKit
extends RefCounted
## HQ1 (designer 2026-11-29: new stickers for the PCW1 pieces): the HQ sticker kit, drawn procedurally on any CanvasItem. One plate
## (the hq_ig5 finish: a drop shadow, a white die-cut edge, an ink keyline, a bevelled field with a gloss and a sheen) and the
## pictograms the PCW1 pieces wear: one motif for each of the six cell doctrines, the REPAIR pick's wrench and the BENCH tag's bench.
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
## A pictogram's line width as a share of its square.
const LINE := 0.085
## The doctrine ids the kit has a motif for (the suffix after `b_cell_doctrine_`).
const MOTIFS: PackedStringArray = ["discipline", "ghost", "hardline", "leak", "open_source", "scorched"]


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


## A doctrine sticker: the plate in the doctrine tag's colour, its motif in a square at the left, the name (fitted to its room, two
## lines at most) and the tag word beside it. `off` greys it (a cracked wedge); returns the face rect.
static func doctrine(ci: CanvasItem, r: Rect2, doctrine_id: String, words: String, tag_word: String, tint: Color, font: Font,
		fs: int, off: bool = false) -> Rect2:
	var a: float = 0.55 if off else 1.0
	var face: Rect2 = plate(ci, r, Palette.DISABLED if off else tint, a)
	var m: float = face.size.y * 0.9
	var mr := Rect2(face.position + Vector2(face.size.y * 0.06, (face.size.y - m) * 0.5), Vector2(m, m))
	motif(ci, motif_key(doctrine_id), mr, Palette.INK, Palette.PAPER, a)
	var tx: float = mr.end.x + face.size.y * 0.08
	var tw: float = face.end.x - tx - 2.0
	var px: int = fs
	while px > 7 and _longest(font, words, px) > tw:
		px -= 1
	var lines: int = words.count(" ") + 1
	var th: float = font.get_height(px)
	var cy: float = face.get_center().y
	var top: float = cy - (th * minf(2.0, float(lines)) + th * 0.5) * 0.5
	ci.draw_multiline_string(font, Vector2(tx, top + font.get_ascent(px)), words, HORIZONTAL_ALIGNMENT_LEFT, tw, px, 2, Color(Palette.INK, a))
	var tpx: int = maxi(6, px - 3)
	ci.draw_string(font, Vector2(tx, face.end.y - face.size.y * 0.08), tag_word, HORIZONTAL_ALIGNMENT_LEFT, tw, tpx,
		Color(Palette.INK, 0.7 * a))
	return face


## The widest word of `words` at `px` (the fit test).
static func _longest(font: Font, words: String, px: int) -> float:
	var w: float = 0.0
	for part in words.split(" "):
		w = maxf(w, font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return w


## The REPAIR pick (the sticker on the wedge REPAIR will mend): a pink plate, a wrench in a square at the left, the word. Returns
## the width it wants for `h` tall at font `fs`.
static func repair_pick_size(font: Font, words: String, fs: int, h: float) -> Vector2:
	return Vector2(h + font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + h * 0.5, h)


## Draws the REPAIR pick in `r`.
static func repair_pick(ci: CanvasItem, r: Rect2, words: String, font: Font, fs: int) -> void:
	var face: Rect2 = plate(ci, r, Palette.CELL_PINK)
	var m: float = face.size.y * 0.92
	wrench(ci, Rect2(face.position + Vector2(face.size.y * 0.04, (face.size.y - m) * 0.5), Vector2(m, m)), Palette.INK)
	ci.draw_string(font, Vector2(face.position.x + m + face.size.y * 0.12, face.get_center().y + font.get_ascent(fs) * 0.36), words,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.INK)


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
		"scorched":
			# a flame with a hot core
			var f: Array = [[0.5, 0.06], [0.64, 0.34], [0.74, 0.28], [0.82, 0.56], [0.7, 0.88], [0.5, 0.94], [0.3, 0.88], [0.18, 0.62],
				[0.28, 0.46], [0.38, 0.52]]
			ci.draw_colored_polygon(_pts(r, f), c)
			ci.draw_colored_polygon(_pts(r, [[0.5, 0.5], [0.6, 0.7], [0.55, 0.84], [0.45, 0.84], [0.4, 0.7]]), h)
		_:
			ci.draw_arc(_p(r, 0.5, 0.5), r.size.x * 0.34, 0.0, TAU, 20, c, w, true)


## A wrench: a slanted handle ending in an open jaw ring (ink on the plate).
static func wrench(ci: CanvasItem, r: Rect2, ink: Color) -> void:
	var w: float = maxf(2.0, r.size.x * 0.17)
	ci.draw_line(_p(r, 0.2, 0.84), _p(r, 0.56, 0.48), ink, w, true)
	var c: Vector2 = _p(r, 0.66, 0.38)
	ci.draw_arc(c, r.size.x * 0.22, deg_to_rad(-20.0), deg_to_rad(250.0), 16, ink, w, true)
	ci.draw_circle(_p(r, 0.2, 0.84), w * 0.7, ink)


## A bench: the seat, the backrest and two legs.
static func bench(ci: CanvasItem, r: Rect2, ink: Color) -> void:
	var w: float = maxf(2.0, r.size.x * 0.14)
	ci.draw_line(_p(r, 0.12, 0.34), _p(r, 0.88, 0.34), ink, w)
	ci.draw_line(_p(r, 0.1, 0.58), _p(r, 0.9, 0.58), ink, w * 1.2)
	ci.draw_line(_p(r, 0.22, 0.58), _p(r, 0.18, 0.88), ink, w)
	ci.draw_line(_p(r, 0.78, 0.58), _p(r, 0.82, 0.88), ink, w)
