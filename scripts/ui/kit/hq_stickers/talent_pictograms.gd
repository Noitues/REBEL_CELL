class_name TalentPictograms
extends RefCounted
## PTT3 (designer 2026-11-29: art-pass makes the art new items need, in the existing kits): one pictogram for each talent tag of
## `b_talent_wheel_config.tres` (DAMAGE, SNIPE, BOMBARD, SHRED, SLOW, BLOCK, MEND, SUPPORT, ECON, KIT) and one neutral "talent" pictogram
## for a talent with no tag. The same shape as `HqStickerKit.motif`: ink strokes and a paper highlight in a square `r`, bold enough to
## read at the inner ring's size. Silhouettes only: no words, no letters, no people. Pure drawing; changes nothing.
##
## PTT8 (designer 2026-11-30, "Ship it"): the drawings are the bold one-colour silhouettes of the approved PTT7 look (same keys): each
## one solid shape in `ink`, the only inner shapes knock-outs in the sticker's own `hi` field colour, and no stroke, gap or knock-out
## under MIN_PX frame px wide.

## The key prefix a pictogram wears in `HqStickerKit.motif` (which hands any key with it to `draw`).
const PREFIX := "tal_"
## The key of the neutral pictogram (no tag).
const NEUTRAL := "tal_neutral"
## The tags the kit has a pictogram for (the config's tag list; the test pins the two together).
const TAGS: PackedStringArray = ["DAMAGE", "SNIPE", "BOMBARD", "SHRED", "SLOW", "BLOCK", "MEND", "SUPPORT", "ECON", "KIT"]
## The thinnest stroke, knock-out or gap at 1x (frame px).
const MIN_PX := 3.0
## Stroke weights as shares of the square (floored at MIN_PX frame px).
const W_BOLD := 0.13
const W_MID := 0.1
## Circle segment counts.
const RING_N := 40
const DISC_N := 28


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


static func _ell(r: Rect2, u0: float, v0: float, ru: float, rv: float, n: int = DISC_N) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var t: float = TAU * float(i) / float(n)
		out.append(_p(r, u0 + ru * cos(t), v0 + rv * sin(t)))
	return out


## A stroke width: `share` of the square, never under MIN_PX at 1x (`px_scale` = frame px per local px).
static func _w(r: Rect2, share: float, px_scale: float) -> float:
	return maxf(MIN_PX / px_scale, r.size.x * share)


static func _fill(ci: CanvasItem, poly: PackedVector2Array, col: Color) -> void:
	if poly.size() >= 3 and not Geometry2D.triangulate_polygon(poly).is_empty():
		ci.draw_colored_polygon(poly, col)


## A thick line with round caps.
static func _bar(ci: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	ci.draw_line(a, b, col, w, true)
	ci.draw_circle(a, w * 0.5, col, true, -1.0, true)
	ci.draw_circle(b, w * 0.5, col, true, -1.0, true)


## An n-point star centred (u, v): outer radius `ro`, inner `ri`, first point straight up turned `turn` rad.
static func _star(r: Rect2, u: float, v: float, n: int, ro: float, ri: float, turn: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n * 2:
		var t: float = TAU * float(i) / float(n * 2) - PI * 0.5 + turn
		var rr: float = ro if i % 2 == 0 else ri
		out.append(_p(r, u + rr * cos(t), v + rr * sin(t)))
	return out


## Draws the pictogram `key` (a "tal_..." key; anything else is the neutral spark) in square `r`: `ink` the silhouette, `hi` the
## sticker's fill for the knock-outs, both at alpha `alpha`. `px_scale` is frame px per local px (1 unless the canvas is scaled).
static func draw(ci: CanvasItem, key: String, r: Rect2, ink: Color, hi: Color, alpha: float = 1.0, px_scale: float = 1.0) -> void:
	var fg := Color(ink, alpha)
	var bg := Color(hi, alpha)
	var s: float = r.size.x
	var wb: float = _w(r, W_BOLD, px_scale)
	var wm: float = _w(r, W_MID, px_scale)
	match key.trim_prefix(PREFIX):
		"DAMAGE":
			# an impact burst: one solid eight-point star
			_fill(ci, _star(r, 0.5, 0.5, 8, 0.5, 0.25, 0.2), fg)
		"SNIPE":
			# a crosshair: a heavy ring, four posts that cross it, a solid centre dot
			ci.draw_arc(_p(r, 0.5, 0.5), s * 0.31, 0.0, TAU, RING_N, fg, wb, true)
			for d in [[0.5, 0.03, 0.5, 0.3], [0.5, 0.7, 0.5, 0.97], [0.03, 0.5, 0.3, 0.5], [0.7, 0.5, 0.97, 0.5]]:
				ci.draw_line(_p(r, d[0], d[1]), _p(r, d[2], d[3]), fg, wb, true)
			ci.draw_circle(_p(r, 0.5, 0.5), maxf(s * 0.09, MIN_PX / px_scale), fg, true, -1.0, true)
		"BOMBARD":
			# a round shell, a thick fuse, a four-point spark
			_fill(ci, _ell(r, 0.42, 0.6, 0.36, 0.36), fg)
			_fill(ci, _pts(r, [[0.52, 0.2], [0.72, 0.3], [0.64, 0.42], [0.46, 0.34]]), fg)
			ci.draw_polyline(_pts(r, [[0.64, 0.28], [0.72, 0.17], [0.8, 0.15]]), fg, wm, true)
			_fill(ci, _star(r, 0.84, 0.15, 4, 0.16, 0.06), fg)
		"SHRED":
			# three claw slashes: thick tapered gashes leaning right
			for i in 3:
				var x: float = 0.2 + 0.3 * float(i)
				var g := PackedVector2Array()
				var n: int = 8
				for j in n + 1:
					var t: float = float(j) / float(n)
					var wd: float = 0.05 + 0.065 * sin(PI * t)
					g.append(_p(r, x + 0.16 - 0.32 * t - wd, 0.04 + 0.92 * t))
				for j in n + 1:
					var t: float = 1.0 - float(j) / float(n)
					var wd: float = 0.05 + 0.065 * sin(PI * t)
					g.append(_p(r, x + 0.16 - 0.32 * t + wd, 0.04 + 0.92 * t))
				_fill(ci, g, fg)
		"SLOW":
			# an hourglass: two plates and the two glass halves meeting at a waist
			_fill(ci, _pts(r, [[0.12, 0.04], [0.88, 0.04], [0.88, 0.17], [0.12, 0.17]]), fg)
			_fill(ci, _pts(r, [[0.12, 0.83], [0.88, 0.83], [0.88, 0.96], [0.12, 0.96]]), fg)
			_fill(ci, _pts(r, [[0.2, 0.17], [0.8, 0.17], [0.56, 0.5], [0.44, 0.5]]), fg)
			_fill(ci, _pts(r, [[0.44, 0.5], [0.56, 0.5], [0.8, 0.83], [0.2, 0.83]]), fg)
		"BLOCK":
			# a heater shield, one solid silhouette
			_fill(ci, _pts(r, [[0.5, 0.03], [0.7, 0.08], [0.9, 0.1], [0.9, 0.42], [0.83, 0.65], [0.68, 0.84], [0.5, 0.97],
				[0.32, 0.84], [0.17, 0.65], [0.1, 0.42], [0.1, 0.1], [0.3, 0.08]]), fg)
		"MEND":
			# a heavy plus, the arms rounded
			_bar(ci, _p(r, 0.5, 0.16), _p(r, 0.5, 0.84), s * 0.3, fg)
			_bar(ci, _p(r, 0.16, 0.5), _p(r, 0.84, 0.5), s * 0.3, fg)
		"SUPPORT":
			# a broadcast mast: a solid A-frame, a ball on top, two arcs each side
			_fill(ci, _pts(r, [[0.5, 0.42], [0.74, 0.97], [0.26, 0.97]]), fg)
			ci.draw_circle(_p(r, 0.5, 0.34), s * 0.1, fg, true, -1.0, true)
			for i in 2:
				var rad: float = s * (0.2 + 0.15 * float(i))
				ci.draw_arc(_p(r, 0.5, 0.34), rad, deg_to_rad(140.0), deg_to_rad(220.0), 12, fg, wm, true)
				ci.draw_arc(_p(r, 0.5, 0.34), rad, deg_to_rad(-40.0), deg_to_rad(40.0), 12, fg, wm, true)
		"ECON":
			# a coin stack seen from the side (three fat coins a little out of line, MIN_PX gaps) and one whole coin face in front of
			# it, the stack cut clear of the face by a MIN_PX gap, a diamond stamp knocked out of the face
			var th: float = s * 0.17
			var gap: float = maxf(s * 0.085, MIN_PX / px_scale)
			var step: float = th + gap
			var face: PackedVector2Array = _ell(r, 0.68, 0.62, 0.3, 0.3)
			var hole: PackedVector2Array = Geometry2D.offset_polygon(face, gap)[0]
			for i in 3:
				var dx: float = [0.0, 0.06, -0.03][i]
				var y: float = r.position.y + 0.86 * s - step * float(i)
				var a: Vector2 = Vector2(r.position.x + (0.06 + dx) * s, y)
				var b: Vector2 = Vector2(r.position.x + (0.6 + dx) * s, y)
				var coin: PackedVector2Array = Geometry2D.offset_polyline(PackedVector2Array([a, b]), th * 0.5, Geometry2D.JOIN_ROUND,
					Geometry2D.END_ROUND)[0]
				for p in Geometry2D.clip_polygons(coin, hole):
					if Geometry2D.is_polygon_clockwise(p) == Geometry2D.is_polygon_clockwise(coin):
						_fill(ci, p, fg)
			_fill(ci, face, fg)
			_fill(ci, _pts(r, [[0.68, 0.48], [0.8, 0.62], [0.68, 0.76], [0.56, 0.62]]), bg)
		"KIT":
			# a carry case: a solid body, a thick handle, a band knocked out across it
			_fill(ci, _pts(r, [[0.05, 0.3], [0.95, 0.3], [0.95, 0.9], [0.05, 0.9]]), fg)
			ci.draw_polyline(_pts(r, [[0.3, 0.32], [0.3, 0.12], [0.7, 0.12], [0.7, 0.32]]), fg, wm, true)
			_fill(ci, _pts(r, [[0.05, 0.53], [0.95, 0.53], [0.95, 0.53 + maxf(0.1, MIN_PX / px_scale / s)], [0.05, 0.53 + maxf(0.1, MIN_PX / px_scale / s)]]), bg)
		_:
			# neutral: a solid four-point spark
			_fill(ci, _star(r, 0.5, 0.5, 4, 0.5, 0.2), fg)
