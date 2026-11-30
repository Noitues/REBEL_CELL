class_name TalentPictograms
extends RefCounted
## PTT3 (designer 2026-11-29: art-pass makes the art new items need, in the existing kits): one pictogram for each talent tag of
## `b_talent_wheel_config.tres` (DAMAGE, SNIPE, BOMBARD, SHRED, SLOW, BLOCK, MEND, SUPPORT, ECON, KIT) and one neutral "talent" pictogram
## for a talent with no tag. The same shape as `HqStickerKit.motif`: ink strokes and a paper highlight in a square `r`, bold enough to
## read at the inner ring's size. Silhouettes only: no words, no letters, no people. Pure drawing; changes nothing.

## The key prefix a pictogram wears in `HqStickerKit.motif` (which hands any key with it to `draw`).
const PREFIX := "tal_"
## The key of the neutral pictogram (no tag).
const NEUTRAL := "tal_neutral"
## The tags the kit has a pictogram for (the config's tag list; the test pins the two together).
const TAGS: PackedStringArray = ["DAMAGE", "SNIPE", "BOMBARD", "SHRED", "SLOW", "BLOCK", "MEND", "SUPPORT", "ECON", "KIT"]
## A pictogram's line width as a share of its square.
const LINE := 0.095


## The motif key of a talent tag ("SNIPE" -> "tal_SNIPE"); a tag the kit lacks, or "", gives the neutral key.
static func key_of(tag: String) -> String:
	return PREFIX + tag if TAGS.has(tag) else NEUTRAL


## Does the kit draw `key` (a "tal_..." key)?
static func has_key(key: String) -> bool:
	return key == NEUTRAL or (key.begins_with(PREFIX) and TAGS.has(key.trim_prefix(PREFIX)))


static func _p(r: Rect2, u: float, v: float) -> Vector2:
	return r.position + Vector2(u, v) * r.size


static func _pts(r: Rect2, uv: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in uv:
		out.append(_p(r, float((q as Array)[0]), float((q as Array)[1])))
	return out


## An ellipse as a uv list (centre u0 v0, radii ru rv), `n` points.
static func _ell(u0: float, v0: float, ru: float, rv: float, n: int = 16) -> Array:
	var out: Array = []
	for i in n:
		var t: float = TAU * float(i) / float(n)
		out.append([u0 + ru * cos(t), v0 + rv * sin(t)])
	return out


## Draws the pictogram of `key` (a "tal_..." key; anything else draws the neutral one) in square `r`: ink strokes, `hi` the paper highlight.
static func draw(ci: CanvasItem, key: String, r: Rect2, ink: Color, hi: Color, a: float = 1.0) -> void:
	var w: float = maxf(1.5, r.size.x * LINE)
	var c := Color(ink, a)
	var h := Color(hi, a)
	match key.trim_prefix(PREFIX):
		"DAMAGE":
			# an impact burst: a jagged star, a paper spark in the middle
			var b: Array = []
			for i in 16:
				var t: float = TAU * float(i) / 16.0
				var rr: float = 0.46 if i % 2 == 0 else 0.22
				b.append([0.5 + rr * sin(t), 0.5 - rr * cos(t)])
			ci.draw_colored_polygon(_pts(r, b), c)
			ci.draw_colored_polygon(_pts(r, _ell(0.5, 0.5, 0.1, 0.1, 8)), h)
		"SNIPE":
			# a crosshair: a ring, four ticks that cross it, a dot
			ci.draw_arc(_p(r, 0.5, 0.5), r.size.x * 0.3, 0.0, TAU, 24, c, w, true)
			ci.draw_line(_p(r, 0.5, 0.04), _p(r, 0.5, 0.36), c, w)
			ci.draw_line(_p(r, 0.5, 0.64), _p(r, 0.5, 0.96), c, w)
			ci.draw_line(_p(r, 0.04, 0.5), _p(r, 0.36, 0.5), c, w)
			ci.draw_line(_p(r, 0.64, 0.5), _p(r, 0.96, 0.5), c, w)
			ci.draw_colored_polygon(_pts(r, _ell(0.5, 0.5, 0.07, 0.07, 8)), c)
		"BOMBARD":
			# a round shell with a fuse and a spark
			ci.draw_colored_polygon(_pts(r, _ell(0.45, 0.6, 0.33, 0.33, 20)), c)
			ci.draw_polyline(_pts(r, [[0.62, 0.34], [0.7, 0.22], [0.8, 0.2]]), c, w, true)
			ci.draw_line(_p(r, 0.84, 0.08), _p(r, 0.84, 0.26), c, w * 0.8)
			ci.draw_line(_p(r, 0.75, 0.17), _p(r, 0.93, 0.17), c, w * 0.8)
			ci.draw_arc(_p(r, 0.45, 0.6), r.size.x * 0.2, PI * 1.05, PI * 1.5, 8, h, w * 0.8, true)
		"SHRED":
			# three slashes torn through a plate: tapered gashes, leaning
			for i in 3:
				var x: float = 0.18 + 0.27 * float(i)
				ci.draw_colored_polygon(_pts(r, [[x + 0.14, 0.06], [x + 0.2, 0.08], [x + 0.04, 0.94], [x - 0.04, 0.9]]), c)
		"SLOW":
			# an hourglass: two triangles on a pair of bars, a thread of sand
			ci.draw_colored_polygon(_pts(r, [[0.24, 0.14], [0.76, 0.14], [0.5, 0.5]]), c)
			ci.draw_colored_polygon(_pts(r, [[0.5, 0.5], [0.76, 0.86], [0.24, 0.86]]), c)
			ci.draw_line(_p(r, 0.16, 0.1), _p(r, 0.84, 0.1), c, w * 1.1)
			ci.draw_line(_p(r, 0.16, 0.9), _p(r, 0.84, 0.9), c, w * 1.1)
			ci.draw_colored_polygon(_pts(r, [[0.38, 0.8], [0.62, 0.8], [0.5, 0.66]]), h)
		"BLOCK":
			# a shield with a paper divide down the middle
			ci.draw_colored_polygon(_pts(r, [[0.5, 0.06], [0.86, 0.2], [0.82, 0.58], [0.5, 0.94], [0.18, 0.58], [0.14, 0.2]]), c)
			ci.draw_line(_p(r, 0.5, 0.2), _p(r, 0.5, 0.8), h, w * 0.7)
		"MEND":
			# a plaster: a slanted pad, a plus on it
			var pad: Array = [[0.14, 0.34], [0.34, 0.14], [0.86, 0.66], [0.66, 0.86]]
			ci.draw_colored_polygon(_pts(r, pad), c)
			ci.draw_line(_p(r, 0.42, 0.42), _p(r, 0.58, 0.58), h, w * 0.7)
			ci.draw_line(_p(r, 0.58, 0.42), _p(r, 0.42, 0.58), h, w * 0.7)
		"SUPPORT":
			# a mast sending out two arcs
			ci.draw_line(_p(r, 0.5, 0.42), _p(r, 0.5, 0.92), c, w * 1.2)
			ci.draw_line(_p(r, 0.3, 0.92), _p(r, 0.7, 0.92), c, w * 1.2)
			ci.draw_colored_polygon(_pts(r, _ell(0.5, 0.42, 0.1, 0.1, 10)), c)
			for i in 2:
				var rad: float = r.size.x * (0.2 + 0.16 * float(i))
				ci.draw_arc(_p(r, 0.5, 0.42), rad, PI * 1.12, PI * 1.88, 10, c, w * 0.8, true)
		"ECON":
			# two coins: one behind, one in front with a paper rim and a diamond stamp
			ci.draw_colored_polygon(_pts(r, _ell(0.62, 0.38, 0.3, 0.3, 20)), c)
			ci.draw_colored_polygon(_pts(r, _ell(0.4, 0.6, 0.36, 0.36, 22)), h)
			ci.draw_colored_polygon(_pts(r, _ell(0.4, 0.6, 0.31, 0.31, 22)), c)
			ci.draw_arc(_p(r, 0.4, 0.6), r.size.x * 0.22, 0.0, TAU, 20, h, w * 0.6, true)
			ci.draw_colored_polygon(_pts(r, [[0.4, 0.5], [0.48, 0.6], [0.4, 0.7], [0.32, 0.6]]), h)
		"KIT":
			# a crate with a carry handle and a clasp
			ci.draw_polyline(_pts(r, [[0.3, 0.32], [0.3, 0.14], [0.7, 0.14], [0.7, 0.32]]), c, w, true)
			ci.draw_rect(Rect2(_p(r, 0.08, 0.32), r.size * Vector2(0.84, 0.58)), c)
			ci.draw_line(_p(r, 0.08, 0.54), _p(r, 0.92, 0.54), h, w * 0.5)
			ci.draw_rect(Rect2(_p(r, 0.43, 0.48), r.size * Vector2(0.14, 0.14)), h)
		_:
			# neutral: a four-point spark
			ci.draw_colored_polygon(_pts(r, [[0.5, 0.04], [0.6, 0.4], [0.96, 0.5], [0.6, 0.6], [0.5, 0.96], [0.4, 0.6], [0.04, 0.5], [0.4, 0.4]]), c)
			ci.draw_colored_polygon(_pts(r, _ell(0.5, 0.5, 0.07, 0.07, 8)), h)
