class_name FwSenditStickerArt
extends RefCounted
## KVG2: the SEND IT BLOCK / PATCH die-cut stickers (cell side, hand-made) and the TAKEN / LOST red stamp (corp side, printed). Pure
## geometry plus draw helpers: the player calls them from its _draw. A sticker is a coloured slab with a white die-cut paper margin
## (DIE_CUT_PX, kit "card die-cut"), a soft drop shadow and a slight tilt per step; it has NO outline stroke (designer 2026-12-11).
## The stamp is the kit's stamp3: a torn red ring (FwTornRing, wvTornP) around the stamp glyph (atlas shape_01, -12 deg), with the word
## in stencil caps under it; ring radius, stroke and glyph scale keep the kit's ratios (mid_sendit placements). Same key = same shapes.

const SLAB := Vector2(98.0, 28.0)           ## the coloured slab, px at 1x
const CORNER_R := 7.0
const CORNER_STEPS := 4
const WOBBLE_PX := 1.1                      ## hand-cut wobble of the paper edge
const TILT_DEG := 5.0                       ## a slapped sticker lands up to this far off square
const SHADOW_OFFSET := Vector2(2.5, 4.0)
const SHADOW_ALPHA := 0.38
const GLOSS_ALPHA := 0.2
const GLOSS_H := 0.34                       ## the gloss band, share of the slab height
const WORD_PX := 19
const WORD_SPACING := 1
const ICON_PX := 22.0                       ## KVG4: the wheel's own type icon left of the word (kit refs/icons wedge_<TYPE>_ink)
const ICON_GAP := 5.0
const ICONS := {"block_sticker": "wedge_DEFEND_ink", "heal_sticker": "wedge_HEAL_ink"}   ## BLOCK = shield, PATCH = plus
const STAMP_R := 40.0                       ## ring radius px (kit: 39 to 54)
const STAMP_STROKE_K := 0.1316              ## ring stroke / radius (kit 7.09 / 53.857)
const STAMP_GLYPH_K := 0.01505              ## glyph scale / ring radius (kit 0.8105 / 53.857)
const STAMP_GLYPH_DY := -0.056              ## glyph offset up, share of the radius (kit -3 / 53.857)
const STAMP_ROT_DEG := -12.0
const STAMP_WORD_PX := 22
const STAMP_WORD_DY := 1.55                 ## the word's baseline, in ring radii below the centre
const STAMP_TORN_K := 4                     ## wvTornP map count (FwTornRing.filter_k = index mod 4)


## The deterministic stream of one sticker / stamp: keyed by the step's wedge and start time and the target wedge.
static func rng_for(st: Dictionary, target: int, tag: String) -> FwRng8:
	return FwRng8.keyed("kvg2|%s|%d|%d|%d" % [tag, int(st.get("wedge", -1)), roundi(float(st.get("t0", 0.0)) * 1000.0), target])


## The tilt of one sticker, in degrees (+- TILT_DEG).
static func tilt_deg(rng: FwRng8) -> float:
	return (rng.next() * 2.0 - 1.0) * TILT_DEG


## A rounded rectangle about the origin, `half` its half size, corners CORNER_R, every point nudged by up to `wobble` px (rng).
static func rounded_poly(half: Vector2, corner: float, wobble: float, rng: FwRng8) -> PackedVector2Array:
	var out := PackedVector2Array()
	var centres: Array[Vector2] = [Vector2(half.x - corner, -half.y + corner), Vector2(half.x - corner, half.y - corner),
			Vector2(-half.x + corner, half.y - corner), Vector2(-half.x + corner, -half.y + corner)]
	for c in 4:
		for s in CORNER_STEPS + 1:
			var a: float = deg_to_rad(-90.0 + 90.0 * (c + float(s) / CORNER_STEPS))
			var q: Vector2 = centres[c] + Vector2(cos(a), sin(a)) * corner
			out.append(q + Vector2(rng.next() - 0.5, rng.next() - 0.5) * 2.0 * wobble)
	return out


## The die-cut paper outline of a slab: the slab grown by FwKit.DIE_CUT_PX on every side, hand-cut.
static func paper_poly(rng: FwRng8, slab: Vector2 = SLAB) -> PackedVector2Array:
	var g: float = FwKit.DIE_CUT_PX
	return rounded_poly(slab * 0.5 + Vector2(g, g), CORNER_R + g * 0.5, WOBBLE_PX, rng)


## One sticker at `p`: shadow, paper margin, slab in `col`, gloss band, stencil `word` in `ink`. `sc` and `alpha` come from the timeline.
static func draw_sticker(ci: CanvasItem, p: Vector2, word: String, col: Color, paper: Color, ink: Color, sc: float, alpha: float, rng: FwRng8,
		icon: String = "") -> void:
	var tilt: float = tilt_deg(rng)
	var paper_pts: PackedVector2Array = paper_poly(rng)
	var slab_pts: PackedVector2Array = rounded_poly(SLAB * 0.5, CORNER_R, WOBBLE_PX * 0.5, rng)
	ci.draw_set_transform(p, deg_to_rad(tilt), Vector2.ONE * sc)
	var sh := PackedVector2Array()
	for q: Vector2 in paper_pts:
		sh.append(q + SHADOW_OFFSET)
	ci.draw_colored_polygon(sh, Color(FwKit.BLACK, SHADOW_ALPHA * alpha))
	ci.draw_colored_polygon(paper_pts, Color(paper, alpha))
	ci.draw_colored_polygon(slab_pts, Color(col, alpha))
	var gh: float = SLAB.y * GLOSS_H
	ci.draw_rect(Rect2(-SLAB.x * 0.5 + CORNER_R * 0.5, -SLAB.y * 0.5 + 2.0, SLAB.x - CORNER_R, gh), Color(FwKit.WHITE, GLOSS_ALPHA * alpha))
	var font: Font = FwKit.font_for("Big Shoulders Stencil Display", 900)
	var w: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD_PX).x
	var tex: Texture2D = FwKit.icon(icon) if icon != "" else null
	var x0: float = -w * 0.5
	if tex != null:   # icon + gap + word, centred together; the icon is already the kit's ink colour
		x0 += (ICON_PX + ICON_GAP) * 0.5
		ci.draw_texture_rect(tex, Rect2(Vector2(x0 - ICON_GAP - ICON_PX, -ICON_PX * 0.5), Vector2(ICON_PX, ICON_PX)), false, Color(FwKit.WHITE, alpha))
	ci.draw_string(font, Vector2(x0, WORD_PX * 0.34), word, HORIZONTAL_ALIGNMENT_LEFT, -1, WORD_PX, Color(ink, alpha))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## The placement rows of the stamp (kit stamp3: torn ring + glyph) at `pos`, radius `r`, colour `col`: what FwPlacements draws.
static func stamp_items(pos: Vector2, r: float, col: Color, k: int) -> Array[Dictionary]:
	var hex: String = "#" + col.to_html(false)
	return [
		{"class": "ring", "sprite": "disc_ring", "x": pos.x, "y": pos.y, "scale": r, "colour": hex, "alpha": col.a,
				"stroke_width_px": r * STAMP_STROKE_K, "filters": ["wvTornP%d" % (k % STAMP_TORN_K)]},
		{"class": "shape", "sprite": "shape_01", "x": pos.x, "y": pos.y + r * STAMP_GLYPH_DY, "scale": r * STAMP_GLYPH_K,
				"rot_deg": STAMP_ROT_DEG, "colour": hex, "alpha": col.a, "filters": []},
	]


## The TAKEN / LOST stamp about `p`, turned by `rot_rad` and sized by `sc` (1.0 = at rest), faded by `k`; torn-edge map `tk`.
static func draw_stamp(ci: CanvasItem, p: Vector2, word: String, col: Color, rot_rad: float, sc: float, k: float, tk: int) -> void:
	var c: Color = Color(col, k)
	var xf: Transform2D = Transform2D(rot_rad, Vector2.ONE * sc, 0.0, p) * Transform2D(0.0, -p)
	ci.draw_set_transform_matrix(xf)
	FwPlacements.draw_items(ci, stamp_items(p, STAMP_R, c, tk))
	ci.draw_set_transform_matrix(xf)
	var font: Font = FwKit.font_for("Big Shoulders Stencil Display", 900)
	var w: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, STAMP_WORD_PX).x
	ci.draw_string(font, p + Vector2(-w * 0.5, STAMP_R * STAMP_WORD_DY), word, HORIZONTAL_ALIGNMENT_LEFT, -1, STAMP_WORD_PX, c)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
