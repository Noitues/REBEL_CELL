class_name TalentStickerKit
extends RefCounted
## PTT8 (designer 2026-11-30, "Ship it" for PTT7): the drawing kit of the talent wheel as printed D stickers laid straight on the
## notebook page, no card behind them. Empty slots are dashed ink cut guides (`dashed`). A sticker: ink 3 px die-cut with a 1.5 px paper
## kiss-cut line inset 2 px, a 2 px darker lip, a hard (2,3) 25 % ink shadow, the class's own faces with a 3 px halftone, the rest a 4 %
## grain, the tag's fill from the wheel config (`BTalentWheelConfigData.tag_colors`). Icons are the bold silhouettes of TalentPictograms.
## The seam is an acid highlighter with a 1.5 px ink edge. Pure drawing on any CanvasItem (the item needs `texture_repeat` ENABLED);
## deterministic (hash noise, no RNG). Tuning numbers are the constants below (the approved look, ptt7_sheet.png).

## The sticker fill colour that takes a paper icon (the rest take ink: on purple ink 4.8:1 beats paper 3.4:1).
const PAPER_ICON_ON: Array[Color] = [Palette.INK]
## The highlighter seam's ink edge (px; 0 = none).
const SEAM_EDGE_PX := 1.5

## Light comes from the top-left (used for the faint face gradient and the slot's inner shadow).
const LIGHT := Vector2(-0.6, -0.8)
const SHADOW_DIR := Vector2(0.45, 0.89)

## The dashed cut guide over the notebook (designer 2026-11-30): ink #111111 at 70 %, 2 px, dash 8 / gap 5 (frame px at 1x).
const DASH_COL := Color(Palette.INK, 0.7)
const DASH_PX := 2.0
const DASH_ON := 8.0
const DASH_OFF := 5.0

## A sticker: corner rounding (share of short side), the ink die-cut (px), the paper kiss-cut line (px) and its inset from the edge (px).
const ROUND := 0.09
const DIE_PX := 3.0
const KISS_PX := 1.5
const KISS_INSET := 2.0
## The bottom-edge lip (px) and how much darker than the edge ink it is.
const LIP_PX := 2.0
const LIP_DARK := 0.6
## The cast shadow: offset (px), ink alpha, blur (px, <= 2).
const SHADOW_OFF := Vector2(2.0, 3.0)
const SHADOW_A := 0.25
const SHADOW_BLUR := 1.5
## The face: a faint top-left light (lift / shade), the pink halftone (dot px, pitch px, angle, darker share), the ink grain alpha.
const FACE_LIFT := 0.05
const FACE_SHADE := 0.05
const DOT_PX := 3.0
const DOT_PITCH := 4.6
const DOT_ANGLE := 15.0
const DOT_DARK := 0.18
const INK_GRAIN_A := 0.04
## Hand placement: the largest turn (deg) and nudge (px) a sticker sits off its slot.
const JIT_DEG := 0.55
const JIT_PX := 0.9

## The highlighter: wobble (px), streak alpha, the ragged ends (teeth across the width, depth px).
const HI_WOBBLE := 0.5
const HI_STREAK_A := 0.12
const HI_TEETH := 4
const HI_TOOTH_PX := 2.2

const GRAIN_N := 128
const DOT_N := 16

## The fill of a sticker whose talent carries `tag`: the config's tag colour (black for BLOCK, KIT and untagged). `cfg` defaults to the
## shipped wheel config.
static func tag_fill(tag: String, cfg: BTalentWheelConfigData = null) -> Color:
	var c: BTalentWheelConfigData = cfg if cfg != null else BTalentWheelConfigData.shipped()
	return c.color_of(tag) if c != null else Palette.INK


## The icon colour on `field`: paper on black, ink on the rest (the higher WCAG contrast of the two).
static func icon_ink(field: Color) -> Color:
	return Palette.PAPER if PAPER_ICON_ON.has(field) else Palette.INK


## The WCAG contrast ratio of two colours (for the notes).
static func contrast(a: Color, b: Color) -> float:
	var la: float = _lum(a)
	var lb: float = _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _lum(c: Color) -> float:
	var l: Color = c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


static var _speck: ImageTexture = null
static var _dot: ImageTexture = null


## A deterministic hash in 0..1 of (x, y, s).
static func hash01(x: int, y: int, s: int = 0) -> float:
	var h: int = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	h = h ^ (h >> 16)
	return float(h & 0xffff) / 65535.0


## The ink face's grain: white speckle of mean alpha 0.5 (modulate by 2 x the wanted mean).
static func speck() -> ImageTexture:
	if _speck != null:
		return _speck
	var im := Image.create(GRAIN_N, GRAIN_N, false, Image.FORMAT_RGBA8)
	for y in GRAIN_N:
		for x in GRAIN_N:
			var v: float = hash01(x, y, 23) * 0.6 + (hash01(x / 3, y / 3, 29)) * 0.4
			im.set_pixel(x, y, Color(Palette.NO_TINT, v))
	_speck = ImageTexture.create_from_image(im)
	return _speck


## One halftone cell: a round dot DOT_PX / DOT_PITCH of the cell across.
static func dot() -> ImageTexture:
	if _dot != null:
		return _dot
	var im := Image.create(DOT_N, DOT_N, false, Image.FORMAT_RGBA8)
	var c: float = float(DOT_N) * 0.5
	var r: float = float(DOT_N) * DOT_PX / DOT_PITCH * 0.5
	for y in DOT_N:
		for x in DOT_N:
			var d: float = Vector2(float(x) + 0.5 - c, float(y) + 0.5 - c).length()
			im.set_pixel(x, y, Color(Palette.NO_TINT, clampf(r - d + 0.5, 0.0, 1.0)))
	_dot = ImageTexture.create_from_image(im)
	return _dot


# ------------------------------------------------------------------ polygon helpers

static func shift(poly: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(p + by)
	return out


## `poly` turned `deg` round `about` and moved by `by`.
static func turn(poly: PackedVector2Array, about: Vector2, deg: float, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var t: Transform2D = Transform2D(deg_to_rad(deg), about + by) * Transform2D(0.0, -about)
	for p in poly:
		out.append(t * p)
	return out


## `poly` grown by `d` px (shrunk when negative), round joins, the largest piece.
static func grow(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var best := PackedVector2Array()
	for p in Geometry2D.offset_polygon(poly, d, Geometry2D.JOIN_ROUND):
		if not Geometry2D.is_polygon_clockwise(p) == Geometry2D.is_polygon_clockwise(poly):
			continue
		if p.size() > best.size():
			best = p
	return best if best.size() >= 3 else poly


## `poly` with its corners rounded to radius `r`.
static func rounded(poly: PackedVector2Array, r: float) -> PackedVector2Array:
	return grow(grow(poly, -r), r)


static func fill(ci: CanvasItem, poly: PackedVector2Array, col: Color) -> void:
	if poly.size() >= 3 and not Geometry2D.triangulate_polygon(poly).is_empty():
		ci.draw_colored_polygon(poly, col)


## `poly` filled with a linear light: `lit` toward LIGHT, `dark` on the far side, over `c` +- `reach`.
static func fill_lit(ci: CanvasItem, poly: PackedVector2Array, lit: Color, dark: Color, c: Vector2, reach: float) -> void:
	if poly.size() < 3 or Geometry2D.triangulate_polygon(poly).is_empty():
		return
	var cols := PackedColorArray()
	for p in poly:
		var t: float = clampf(0.5 - (p - c).dot(LIGHT) / (2.0 * reach), 0.0, 1.0)
		cols.append(lit.lerp(dark, t))
	ci.draw_polygon(poly, cols)


## `poly` textured with `tex` repeating every `pitch` px, turned `deg`, modulated by `col`.
static func fill_tex(ci: CanvasItem, poly: PackedVector2Array, tex: Texture2D, pitch: float, deg: float, col: Color) -> void:
	if poly.size() < 3 or Geometry2D.triangulate_polygon(poly).is_empty():
		return
	var uvs := PackedVector2Array()
	var t := Transform2D(deg_to_rad(deg), Vector2.ZERO)
	for p in poly:
		uvs.append((t * p) / pitch)
	ci.draw_colored_polygon(poly, col, uvs, tex)


## The part of `poly` that `poly` moved by `by` leaves uncovered: the rim facing away from `by`.
static func rim(poly: PackedVector2Array, by: Vector2) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for p in Geometry2D.clip_polygons(poly, shift(poly, by)):
		if not Geometry2D.is_polygon_clockwise(p) == Geometry2D.is_polygon_clockwise(poly):
			continue
		out.append(p)
	return out


static func _loop(poly: PackedVector2Array) -> PackedVector2Array:
	var loop := PackedVector2Array(poly)
	loop.append(poly[0])
	return loop


# ------------------------------------------------------------------ the dashed cut guides

## A dashed cut-here guide round closed `poly`, drawn straight on the notebook (no fill): DASH_COL, `w` px, `dash` on / `gap` off
## (local px; the caller converts from frame px). The pattern runs on round the corners so the dashes stay even.
static func dashed(ci: CanvasItem, poly: PackedVector2Array, w: float, dash: float, gap: float) -> void:
	if poly.size() < 2:
		return
	var loop: PackedVector2Array = _loop(poly)
	var period: float = dash + gap
	var walked: float = 0.0
	var run := PackedVector2Array()
	for i in loop.size() - 1:
		var p: Vector2 = loop[i]
		var q: Vector2 = loop[i + 1]
		var seg: float = p.distance_to(q)
		var t: float = 0.0
		while t < seg:
			var ph: float = fmod(walked + t, period)
			var on: bool = ph < dash
			var step: float = (dash - ph) if on else (period - ph)
			var t1: float = minf(seg, t + step)
			if on:
				if run.is_empty():
					run.append(p.lerp(q, t / seg))
				run.append(p.lerp(q, t1 / seg))
			elif run.size() >= 2:
				ci.draw_polyline(run, DASH_COL, w, true)
				run = PackedVector2Array()
			else:
				run = PackedVector2Array()
			t = t1
		walked += seg
	if run.size() >= 2:
		ci.draw_polyline(run, DASH_COL, w, true)


# ------------------------------------------------------------------ stickers

## The rounded die-cut outline of a raw sticker polygon (corners rounded by ROUND of `s`, the sticker's short side).
static func die_shape(poly: PackedVector2Array, s: float) -> PackedVector2Array:
	return rounded(poly, s * ROUND)


## The shadow a sticker of outline `outer` casts on the card: ink 25 % at (2,3), blurred <= 2 px (drawn for every sticker first).
static func shadow(ci: CanvasItem, outer: PackedVector2Array, scale: float = 1.0) -> void:
	var off: Vector2 = SHADOW_OFF * scale
	fill(ci, grow(shift(outer, off), SHADOW_BLUR * scale), Color(Palette.INK, SHADOW_A * 0.4))
	fill(ci, shift(outer, off), Color(Palette.INK, SHADOW_A * 0.75))


## A sticker's body: the darker lip on the bottom edge, the ink die-cut with the paper kiss-cut line inside it, the printed face in
## `tint` (the class's own, `dots`: a halftone 18 % darker, lighter on black; the rest: a 4 % grain). Returns the face polygon.
static func body(ci: CanvasItem, outer: PackedVector2Array, s: float, tint: Color, dots: bool, lip: float = LIP_PX) -> PackedVector2Array:
	fill(ci, shift(outer, Vector2(0.0, lip)), Palette.INK.darkened(LIP_DARK))
	fill(ci, outer, Palette.INK)
	fill(ci, grow(outer, -KISS_INSET), Palette.PAPER)
	fill(ci, grow(outer, -(KISS_INSET + KISS_PX)), Palette.INK)
	var face: PackedVector2Array = grow(outer, -(DIE_PX + KISS_PX))
	fill_lit(ci, face, tint.lightened(FACE_LIFT), tint.darkened(FACE_SHADE), _centroid(face), s)
	if not dots:
		fill_tex(ci, face, speck(), float(GRAIN_N) * 0.5, 0.0, Color(Palette.NO_TINT, INK_GRAIN_A * 2.0))
	elif tint == Palette.INK:
		fill_tex(ci, face, dot(), DOT_PITCH, DOT_ANGLE, tint.lightened(DOT_DARK))
	else:
		fill_tex(ci, face, dot(), DOT_PITCH, DOT_ANGLE, tint.darkened(DOT_DARK))
	return face


static func _centroid(poly: PackedVector2Array) -> Vector2:
	var s := Vector2.ZERO
	for p in poly:
		s += p
	return s / maxf(1.0, float(poly.size()))


## The printed icon `key` in square `r` on a face of `field`: a bold solid silhouette (TalentPictograms) in `icon_ink(field)`, knock-outs in the
## field. `px_scale` = frame px per local px.
static func icon(ci: CanvasItem, key: String, r: Rect2, field: Color, px_scale: float = 1.0) -> void:
	if PanelPictograms.has_key(key):  # VP1P: the panel pictograms (class assists, Autoclave rows)
		PanelPictograms.draw(ci, key, r, icon_ink(field), field, 1.0, px_scale)
		return
	TalentPictograms.draw(ci, key, r, icon_ink(field), field, 1.0, px_scale)


## The BENCH tag centred at `at`, turned `deg` (upright on the lower half), `sz` big: a small paper sticker, ink border and lettering.
static func bench_tag(ci: CanvasItem, at: Vector2, deg: float, sz: Vector2, words: String, font: Font, fs: int) -> void:
	var rot: float = deg
	if deg > 90.0 and deg < 270.0:
		rot += 180.0
	var t := Transform2D(deg_to_rad(rot), at)
	var hs: Vector2 = sz * 0.5 + Vector2(2.0, 2.0)
	var box := PackedVector2Array([t * Vector2(-hs.x, -hs.y), t * Vector2(hs.x, -hs.y), t * Vector2(hs.x, hs.y), t * Vector2(-hs.x, hs.y)])
	var outer: PackedVector2Array = rounded(box, hs.y * 0.35)
	shadow(ci, outer, 0.5)
	fill(ci, shift(outer, Vector2(0.0, 1.0)), Palette.INK.darkened(LIP_DARK))
	fill(ci, outer, Palette.INK)
	fill(ci, grow(outer, -1.2), Palette.PAPER)
	ci.draw_set_transform(at, deg_to_rad(rot), Vector2.ONE)
	var m: float = sz.y * 0.8
	HqStickerKit.bench(ci, Rect2(Vector2(-sz.x * 0.5 + 1.0, -m * 0.5), Vector2(m, m)), Palette.INK)
	ci.draw_string(font, Vector2(-sz.x * 0.5 + m + 2.5, font.get_ascent(fs) * 0.36), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.INK)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The BENCH tag's size for `words` at font size `fs`.
static func bench_size(font: Font, words: String, fs: int) -> Vector2:
	var s: Vector2 = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var h: float = s.y * 0.95
	return Vector2(h * 0.8 + 3.5 + s.x + 2.0, h)


# ------------------------------------------------------------------ the highlighter seam

## An acid highlighter stroke along polyline `pts`, `w` px wide, in `col`, edged SEAM_EDGE_PX in ink: wobbling edges, ragged hand-cut ends (a few uneven teeth
## across the width), faint felt streaks. `seed` varies the hand.
static func highlighter(ci: CanvasItem, pts: PackedVector2Array, w: float, col: Color, seed: int) -> void:
	var n: int = pts.size()
	if n < 2:
		return
	var nrm: Array[Vector2] = []
	for i in n:
		var a: Vector2 = pts[maxi(0, i - 1)]
		var b: Vector2 = pts[mini(n - 1, i + 1)]
		nrm.append((b - a).orthogonal().normalized())
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in n:
		left.append(pts[i] + nrm[i] * (w * 0.5 + (hash01(i, seed, 3) - 0.5) * 2.0 * HI_WOBBLE))
		right.append(pts[i] - nrm[i] * (w * 0.5 + (hash01(i, seed, 5) - 0.5) * 2.0 * HI_WOBBLE))
	var poly := PackedVector2Array(left)
	poly.append_array(_ragged(pts[n - 1], nrm[n - 1], (pts[n - 1] - pts[n - 2]).normalized(), w, seed * 7 + 1, true))
	right.reverse()
	poly.append_array(right)
	poly.append_array(_ragged(pts[0], nrm[0], (pts[0] - pts[1]).normalized(), w, seed * 7 + 2, false))
	fill(ci, poly, col)
	if SEAM_EDGE_PX > 0.0:
		ci.draw_polyline(_loop(grow(poly, SEAM_EDGE_PX * 0.5)), Palette.INK, SEAM_EDGE_PX, true)
	for j in 3:
		var off: float = (float(j) - 1.0) * w * 0.3 + (hash01(j, seed, 9) - 0.5) * w * 0.1
		var s := PackedVector2Array()
		for i in n:
			s.append(pts[i] + nrm[i] * off)
		ci.draw_polyline(s, Color(col.darkened(0.3), HI_STREAK_A), 1.0, true)


## The teeth of a ragged end at `p` (normal `nm`, outward `out`), walked from the left edge to the right (`from_left`) or back.
static func _ragged(p: Vector2, nm: Vector2, out: Vector2, w: float, seed: int, from_left: bool) -> PackedVector2Array:
	var res := PackedVector2Array()
	var steps: int = HI_TEETH * 2
	for i in range(1, steps):
		var f: float = float(i) / float(steps)
		var side: float = 0.5 - f if from_left else f - 0.5
		var depth: float = HI_TOOTH_PX * (0.5 + hash01(i, seed, 41)) if i % 2 == 1 else -HI_TOOTH_PX * 0.3 * hash01(i, seed, 43)
		res.append(p + nm * side * w + out * depth)
	return res


# ------------------------------------------------------------------ the core sticker

## The round core sticker: `body` on the disc `poly` (diameter `d`) in pink, the ink bullseye ring (at `bull_at` of the radius, `bull_px`
## wide) round `c`, then the icon `key` in square `r`. `r_core` is the disc's radius.
static func core(ci: CanvasItem, c: Vector2, r_core: float, poly: PackedVector2Array, key: String, r: Rect2, bull_at: float,
		bull_px: float, px_scale: float = 1.0) -> void:
	body(ci, poly, r_core * 2.0, Palette.CELL_PINK, true)
	ci.draw_arc(c, r_core * bull_at, 0.0, TAU, 72, Palette.INK, bull_px, true)
	icon(ci, key, r, Palette.CELL_PINK, px_scale)
