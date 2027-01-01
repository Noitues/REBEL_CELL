class_name DefaceDraw
extends RefCounted
## Drawing helpers of the Deface v3 look (TAKEOVER_PORT_SPEC 2, 4; bible 2.9 / 3.18): a die-cut vinyl sticker
## (white die-cut grown round the body, ink keyline, the fill, the gloss band, Anton lettering), the program
## silhouettes (procedural placeholders until the per-program art lands: burst, shield, bomb, wriggle, spin, tag)
## and the 0/1 bits. Static and stateless; every number comes from DefaceLook. Callers draw inside their own
## `draw` callback.

## Silhouette ids (DefaceLook.kind_shapes).
const SHAPE_BURST := "burst"
const SHAPE_SHIELD := "shield"
const SHAPE_BOMB := "bomb"
const SHAPE_WRIGGLE := "wriggle"
const SHAPE_SPIN := "spin"
const SHAPE_TAG := "tag"
## Points round a round silhouette, and the burst's spikes and inner radius (share of the outer).
const ROUND_POINTS := 28
const BURST_SPIKES := 11
const BURST_INNER := 0.72
## The wriggle's waves along its edge and their depth (share of the half height).
const WRIGGLE_WAVES := 3.0
const WRIGGLE_DEPTH := 0.12
## The shield's shoulder (share of the height where the sides start to close).
const SHIELD_SHOULDER := 0.45
## The bomb's fuse stub (shares of the radius).
const FUSE := Vector2(0.35, 0.3)
## A tag's corner cut (share of the height).
const TAG_CUT := 0.3
## The sticker shadow's offset (px) and alpha.
const SHADOW_OFFSET := Vector2(3, 4)
const SHADOW_ALPHA := 0.45
## The text's horizontal padding inside a word sticker (share of the lettering px).
const WORD_PAD := 0.45
## Luminance weights for the greyed vinyl.
const LUMA := Vector3(0.299, 0.587, 0.114)


## Colour `c` as greyscale vinyl (bible DISABLED) at `alpha`.
static func grey(c: Color, alpha: float) -> Color:
	var l: float = c.r * LUMA.x + c.g * LUMA.y + c.b * LUMA.z
	return Color(l, l, l, c.a * alpha)


## The size of a word sticker's body (without the die-cut) for `word` at Anton `px`.
static func word_body(word: String, px: int) -> Vector2:
	var f: Font = Palette.display()
	var w: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return Vector2(w + px * WORD_PAD * 2.0, f.get_height(px))


## A word sticker centred on `at`, turned `tilt_deg`: shadow, die-cut, keyline, fill, gloss, Anton lettering
## (white on a dark fill, ink on a light one). `lift` raises it (px) and grows its shadow; `alpha` < 1 with
## `greyed` draws the can't-use vinyl.
static func word_sticker(ci: CanvasItem, at: Vector2, word: String, fill: Color, px: int, tilt_deg: float,
		look: DefaceLook, greyed: bool = false, lift: float = 0.0) -> Rect2:
	var body := word_body(word, px)
	var poly := rect_poly(Rect2(-body * 0.5, body), body.y * 0.3)
	var f: Font = Palette.display()
	ci.draw_set_transform(at + Vector2(0, -lift), deg_to_rad(tilt_deg), Vector2.ONE)
	die_cut(ci, poly, fill, look, look.die_cut_for(px), greyed, lift)
	var ink: Color = look.keyline if fill.get_luminance() > 0.6 else look.die_cut
	if greyed:
		ink = grey(ink, look.disabled_alpha)
	var base := Vector2(-body.x * 0.5 + px * WORD_PAD, f.get_ascent(px) - body.y * 0.5)
	ci.draw_string_outline(f, base, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(look.keyline_px * 2.0),
		grey(look.keyline, look.disabled_alpha) if greyed else look.keyline)
	ci.draw_string(f, base, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return Rect2(at - body * 0.5 - Vector2.ONE * look.die_cut_for(px), body + Vector2.ONE * look.die_cut_for(px) * 2.0)


## Draws silhouette `poly` (local px, current transform) as vinyl: shadow, white die-cut `border` px, ink keyline,
## `fill`, gloss band.
static func die_cut(ci: CanvasItem, poly: PackedVector2Array, fill: Color, look: DefaceLook, border: float,
		greyed: bool = false, lift: float = 0.0) -> void:
	var cut: Array = Geometry2D.offset_polygon(poly, border, Geometry2D.JOIN_ROUND)
	var cut_col: Color = grey(look.die_cut, look.disabled_alpha) if greyed else look.die_cut
	var key_col: Color = grey(look.keyline, look.disabled_alpha) if greyed else look.keyline
	var fill_col: Color = grey(fill, look.disabled_alpha) if greyed else fill
	for p in cut:
		var sh := PackedVector2Array()
		for v in p:
			sh.append(v + SHADOW_OFFSET * (1.0 + lift * 0.25))
		ci.draw_colored_polygon(sh, Color(Palette.CLEAR, SHADOW_ALPHA))
	for p in cut:
		ci.draw_colored_polygon(p, cut_col)
		ci.draw_polyline(_closed(p), key_col, look.keyline_px, true)
	ci.draw_colored_polygon(poly, fill_col)
	ci.draw_polyline(_closed(poly), key_col.lerp(fill_col, 0.5), look.keyline_px * 0.5, true)
	var r: Rect2 = PencilShapes.bounds(poly)
	var band := Rect2(r.position, Vector2(r.size.x, r.size.y * look.gloss_share))
	var gloss: Array = Geometry2D.intersect_polygons(poly, rect_poly(band, 0.0))
	for g in gloss:
		ci.draw_colored_polygon(g, Color(Palette.NO_TINT, look.gloss_alpha))


## A rectangle as a polygon with corners rounded by `radius` px.
static func rect_poly(r: Rect2, radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rad: float = minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var corners: Array[Vector2] = [r.position + Vector2(r.size.x - rad, rad), r.end - Vector2(rad, rad),
		r.position + Vector2(rad, r.size.y - rad), r.position + Vector2(rad, rad)]
	for k in 4:
		for t in 5:
			var a: float = -PI * 0.5 + (k + t / 4.0) * PI * 0.5
			pts.append(corners[k] + Vector2.from_angle(a) * rad)
	return pts


## The die-cut silhouette `shape` filling a box of `size` centred on the origin (procedural placeholder art).
static func silhouette(shape: String, size: Vector2) -> PackedVector2Array:
	var h := size * 0.5
	var pts := PackedVector2Array()
	match shape:
		SHAPE_BURST:
			for k in BURST_SPIKES * 2:
				var a: float = TAU * k / (BURST_SPIKES * 2.0) - PI * 0.5
				var rr: float = 1.0 if k % 2 == 0 else BURST_INNER
				pts.append(Vector2(cos(a) * h.x, sin(a) * h.y) * rr)
		SHAPE_SHIELD:
			pts.append(Vector2(-h.x, -h.y))
			pts.append(Vector2(h.x, -h.y))
			pts.append(Vector2(h.x, -h.y + size.y * SHIELD_SHOULDER))
			pts.append(Vector2(0, h.y))
			pts.append(Vector2(-h.x, -h.y + size.y * SHIELD_SHOULDER))
		SHAPE_BOMB:
			var rb: float = minf(h.x, h.y)
			for k in ROUND_POINTS:
				var a: float = TAU * k / ROUND_POINTS
				pts.append(Vector2(cos(a) * h.x, sin(a) * h.y))
			var fuse: Array = Geometry2D.merge_polygons(pts, rect_poly(Rect2(Vector2(h.x * 0.5, -h.y - rb * FUSE.y),
				Vector2(rb * FUSE.x, rb * FUSE.y * 2.0)), 2.0))
			if not fuse.is_empty():
				pts = fuse[0]
		SHAPE_WRIGGLE:
			for k in ROUND_POINTS * 2:
				var a: float = TAU * k / (ROUND_POINTS * 2.0)
				var wob: float = 1.0 + WRIGGLE_DEPTH * sin(a * WRIGGLE_WAVES * 2.0)
				var v := Vector2(cos(a), sin(a))
				var sq := Vector2(signf(v.x) * pow(absf(v.x), 0.6), signf(v.y) * pow(absf(v.y), 0.6))
				pts.append(Vector2(sq.x * h.x, sq.y * h.y) * wob)
		SHAPE_SPIN:
			for k in ROUND_POINTS:
				var a: float = TAU * k / ROUND_POINTS
				pts.append(Vector2(cos(a) * h.x, sin(a) * h.y))
		_:
			var c: float = size.y * TAG_CUT
			pts = PackedVector2Array([Vector2(-h.x + c, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x + c, h.y),
				Vector2(-h.x, 0)])
	return pts


## The 0/1 glyph of bit `k` of a burst seeded `seed` (deterministic, no RNG: a hash of the pair).
static func bit_glyph(seed: int, k: int) -> String:
	return "1" if (hash([seed, k]) & 1) == 1 else "0"


## Bits running round the rim from angle `a0` to `a1` (radians, the short way) at radius `r` round `centre`,
## `t` 0..1 through the run: each bit decodes white-hot (its first `hot` share), then takes `col`.
static func rim_bits(ci: CanvasItem, centre: Vector2, r: float, a0: float, a1: float, t: float, seed: int,
		look: DefaceLook, hot: float) -> void:
	var f: Font = Palette.mono()
	var span: float = wrapf(a1 - a0, -PI, PI)
	for k in look.bits_count:
		var lag: float = float(k) / maxf(1.0, look.bits_count) * 0.5
		var u: float = clampf((t - lag) / 0.5, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			continue
		var px: int = look.bits_px.x + (absi(hash([seed, k, 1])) % maxi(1, look.bits_px.y - look.bits_px.x + 1))
		var a: float = a0 + span * u
		var at: Vector2 = centre + Vector2.from_angle(a) * (r + (k % 3) * px * 0.5)
		var col: Color = Palette.WHITE_HOT if u < hot else look.bits_color
		col.a = 1.0 - u * 0.6
		ci.draw_string(f, at, bit_glyph(seed, k), HORIZONTAL_ALIGNMENT_CENTER, -1, px, col)


static func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var q := p.duplicate()
	if q.size() > 0:
		q.append(q[0])
	return q
