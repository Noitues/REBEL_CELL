class_name GraffitiPaint
extends RefCounted
## NB1.1 / NB1b: the graffiti title as one `CanvasItem` call, for `NotebookPieces.draw_graffiti`'s slot (no child nodes, no
## shader, so it works inside any `draw` callback). Sedgwick Ave Display, built up into a wildstyle-lite piece in Godot:
## letters tilted a little and bouncing on the baseline, set overlapping, each with a block extrusion (a stepped drop shadow
## down and to the right), a near-black outer outline (so it separates from a white label box) and a thin white ring, a pink ->
## cyan fill stepped per letter, a shine stroke on each letter (NB1e: no sparkles or spikes).
## The drips are thin, in clumps, and in the outline's colour. Same text + seed = same picture (NbHash), no global RNG.
##
## `GraffitiPaint.paint(ci, base, text, px, seed)`; `base` is the text's baseline-left, as draw_graffiti's. Returns the width
## of the lettered word (the letters overlap, so a little under the plain string width; the flourishes hang outside it).
## NB1c: `style` picks a lighter form for the cover's tag wall (OUTLINE: ringed flat fill, SPRAY: flat spray with a glow,
## BLOCK: extruded), `xf` is the transform the call is drawn under (a rotated tag), `drip_col` the drips' colour (the outline's
## dark by default, the tag's own colour on a black cover). The drips are tapered running paint (`GraffitiTitle.draw_drip`).

enum Style { FULL, OUTLINE, SPRAY, BLOCK }

## Letters overlap: each advances this share of its width.
const OVERLAP_K := 0.93
## Per-letter tilt (radians, +-) and baseline bounce (share of px, +-).
const TILT_RAD := 0.085
const BOUNCE_K := 0.045
## The block extrusion: steps, and the offset of each step (share of px) down and right.
const EXTRUDE_STEPS := 6
const EXTRUDE_STEPS_BLOCK := 4
## The spray glow around a flat tag (share of px, alpha) and the thinner dark ring a spray tag keeps (share of DARK_K).
const SPRAY_GLOW_K := 0.3
const SPRAY_GLOW_ALPHA := 0.24
const SPRAY_RING_K := 0.55
const EXTRUDE_STEP_K := Vector2(0.011, 0.014)
const EXTRUDE_DARKEN := 0.62
## The shine stroke on a letter (share of px from the letter's centre / baseline), its width, alpha.
const SHINE_FROM_K := Vector2(-0.2, -0.2)
const SHINE_TO_K := Vector2(-0.05, -0.33)
const SHINE_W_K := 0.034
const SHINE_ALPHA := 0.8
## Paints `text` with its baseline-left at `base`; returns the lettered width (px).
static func paint(ci: CanvasItem, base: Vector2, text: String, px: int, p_seed: int = -1, drips: int = -1, style: Style = Style.FULL,
		col_a: Color = GraffitiTitle.COLOR_TOP, col_b: Color = GraffitiTitle.COLOR_BOTTOM, xf: Transform2D = Transform2D.IDENTITY,
		drip_col: Color = GraffitiTitle.OUTLINE_DARK) -> float:
	var f := GraffitiTitle.face()
	var sd: int = NbHash.seed_of(text) if p_seed < 0 else p_seed
	var full: bool = style == Style.FULL
	var white: float = maxf(2.0, float(px) * GraffitiTitle.WHITE_K) if style != Style.SPRAY else 0.0
	var dark: float = maxf(2.0, float(px) * GraffitiTitle.DARK_K * (SPRAY_RING_K if style == Style.SPRAY else 1.0))
	var lay: Array[Dictionary] = layout(f, text, px, sd)
	var width: float = 0.0
	if not lay.is_empty():
		var first: Dictionary = lay[0]
		var last: Dictionary = lay[lay.size() - 1]
		width = (float(last["x"]) + float(last["adv"]) * 0.5) - (float(first["x"]) - float(first["adv"]) * 0.5)
	var ext_col: Color = col_b.darkened(EXTRUDE_DARKEN)
	ci.draw_set_transform_matrix(xf)
	# 0. the spray glow of a flat tag
	if style == Style.SPRAY:
		for l in lay:
			_glyph(ci, f, l, base, px, Vector2.ZERO, Color(col_b, SPRAY_GLOW_ALPHA), dark + float(px) * SPRAY_GLOW_K * 0.5, xf)
	# 1. the block extrusion (far steps first), the farthest one outlined so the block reads as a solid
	var steps: int = EXTRUDE_STEPS if full else (EXTRUDE_STEPS_BLOCK if style == Style.BLOCK else 0)
	for k in range(steps, 0, -1):
		var off: Vector2 = EXTRUDE_STEP_K * float(px) * float(k)
		for l in lay:
			if k == steps:
				_glyph(ci, f, l, base, px, off, GraffitiTitle.OUTLINE_DARK, white + dark, xf)
			_glyph(ci, f, l, base, px, off, ext_col, 0.0, xf)
	# 2. the outlines: near-black outside, a thin white ring inside it
	for l in lay:
		_glyph(ci, f, l, base, px, Vector2.ZERO, GraffitiTitle.OUTLINE_DARK, white + dark, xf)
	# 3. the drips (under the fill)
	var list: Array = GraffitiTitle.drips_for(text, px, sd)
	if drips == 0:
		list = []
	elif drips > 0 and list.size() > drips:
		# a capped count keeps whole clumps spread along the word (an even stride over the letters), not just the leftmost ones
		var groups: Array = []
		for d in list:
			if groups.is_empty() or int((groups[groups.size() - 1] as Array)[0][0]) != int(d[0]):
				groups.append([])
			(groups[groups.size() - 1] as Array).append(d)
		var kept: Array = []
		var g: int = groups.size()
		var want: int = maxi(1, ceili(float(drips) / 2.5))
		for k in mini(want, g):
			for d in groups[int((float(k) + 0.5) * float(g) / float(mini(want, g)))]:
				kept.append(d)
		list = kept
	var by_index: Dictionary = {}  # text index -> its letter (a space is not a letter, so the indices differ after one)
	for ll in lay:
		by_index[int(ll["i"])] = ll
	for d in list:
		var l: Dictionary = by_index[int(d[0])]
		var o := Vector2(float(l["x"]) + (float(d[2]) - 0.5) * float(l["adv"]), float(l["dy"]) - float(px) * 0.05)
		GraffitiTitle.draw_drip(ci, base + o, float(d[1]), px, drip_col)
	if white > 0.0:
		for l in lay:
			_glyph(ci, f, l, base, px, Vector2.ZERO, GraffitiTitle.OUTLINE_WHITE, white, xf)
	# 5. the fill, one letter at a time, pink -> cyan across the word (cyan at the left)
	var n: int = maxi(lay.size() - 1, 1)
	for i in lay.size():
		_glyph(ci, f, lay[i], base, px, Vector2.ZERO, col_a.lerp(col_b, float(i) / float(n)), 0.0, xf)
	# 6. the shine on each letter (NB1e: no stars or sparkles, no spikes)
	if full:
		for l in lay:
			ci.draw_set_transform_matrix(xf * Transform2D(float(l["rot"]), base + Vector2(float(l["x"]), float(l["dy"]) - float(px) * 0.3)))
			var adv: float = l["adv"]
			ci.draw_line(Vector2(SHINE_FROM_K.x * adv * 1.4, SHINE_FROM_K.y * float(px)), Vector2(SHINE_TO_K.x * adv * 1.4, SHINE_TO_K.y * float(px)),
				Color(GraffitiTitle.OUTLINE_WHITE, SHINE_ALPHA), maxf(2.0, float(px) * SHINE_W_K), true)
		ci.draw_set_transform_matrix(xf)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	return width


## The letters' layout: one Dictionary per character (c, x: its centre along the baseline, adv, rot, dy: the bounce).
## Spaces advance but are not drawn. Pure: same (text, px, seed) = same list.
static func layout(f: Font, text: String, px: int, p_seed: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var x: float = 0.0
	for i in text.length():
		var ch: String = text.substr(i, 1)
		var adv: float = f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if ch != " " and ch != "\n":
			out.append({
				"c": ch, "i": i, "x": x + adv * 0.5, "adv": adv,
				"rot": NbHash.range_f(p_seed, i * 11 + 1, -TILT_RAD, TILT_RAD),
				"dy": NbHash.range_f(p_seed, i * 11 + 2, -BOUNCE_K, BOUNCE_K) * float(px),
			})
		x += adv * OVERLAP_K
	return out


## One letter, rotated about its own centre: filled (ring 0) or as an outline `ring` px out; drawn under `xf`.
static func _glyph(ci: CanvasItem, f: Font, l: Dictionary, base: Vector2, px: int, off: Vector2, col: Color, ring: float, xf: Transform2D) -> void:
	var adv: float = l["adv"]
	ci.draw_set_transform_matrix(xf * Transform2D(float(l["rot"]), base + Vector2(float(l["x"]), float(l["dy"]) - float(px) * 0.3) + off))
	var o := Vector2(-adv * 0.5, float(px) * 0.3)
	if ring > 0.0:
		ci.draw_string_outline(f, o, String(l["c"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(ceilf(ring * 2.0)), col)
	ci.draw_string(f, o, String(l["c"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	ci.draw_set_transform_matrix(xf)
