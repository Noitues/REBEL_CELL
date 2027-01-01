class_name PanelPictograms
extends RefCounted
## VP1P (designer 3A "visual pass on text-heavy panels", 4A): the pictograms the VP1 rows still borrowed from the talent set. Four bench
## assist classes (SAPPER, HACKER, GUNNER, FIXER) and the Autoclave boss panel's six (held wedges, barrier, quarantine, sealed, wiped, only
## move END TURN). Same grammar as `TalentPictograms`: one solid silhouette in `ink`, knock-outs in the field colour `hi`, no stroke, gap or
## knock-out under MIN_PX frame px. No words, no people, no red. Pure drawing; changes nothing.

## The key prefix a pictogram of this kit wears.
const PREFIX := "pnl_"
## The keys, in sheet order (bench classes, then the boss panel).
const KEYS: PackedStringArray = ["pnl_sapper", "pnl_hacker", "pnl_gunner", "pnl_fixer", "pnl_held", "pnl_barrier", "pnl_quarantine",
	"pnl_sealed", "pnl_wiped", "pnl_endturn"]
## The bench assist class ids (as `BFightAssistPanel` rows carry them) -> key.
const CLASS_KEYS: Dictionary = {"SAPPER": "pnl_sapper", "HACKER": "pnl_hacker", "GUNNER": "pnl_gunner", "FIXER": "pnl_fixer"}
const MIN_PX := 3.0
const W_BOLD := 0.13
const W_MID := 0.1


## The key of bench assist class `cls` ("SAPPER" -> "pnl_sapper"); "" when the kit has none (the caller keeps its stand-in).
static func class_key(cls: String) -> String:
	return String(CLASS_KEYS.get(cls.to_upper(), ""))


## Does the kit draw `key`?
static func has_key(key: String) -> bool:
	return KEYS.has(key)


static func _p(r: Rect2, u: float, v: float) -> Vector2:
	return r.position + Vector2(u, v) * r.size


static func _pts(r: Rect2, uv: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in uv:
		out.append(_p(r, float((q as Array)[0]), float((q as Array)[1])))
	return out


static func _rect(r: Rect2, u0: float, v0: float, u1: float, v1: float) -> PackedVector2Array:
	return _pts(r, [[u0, v0], [u1, v0], [u1, v1], [u0, v1]])


static func _fill(ci: CanvasItem, poly: PackedVector2Array, col: Color) -> void:
	if poly.size() >= 3 and not Geometry2D.triangulate_polygon(poly).is_empty():
		ci.draw_colored_polygon(poly, col)


static func _bar(ci: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	ci.draw_line(a, b, col, w, true)
	ci.draw_circle(a, w * 0.5, col, true, -1.0, true)
	ci.draw_circle(b, w * 0.5, col, true, -1.0, true)


## A pie slice centred (u, v), radius `rad` (shares of the square), from `a0` to `a1` degrees.
static func _slice(r: Rect2, u: float, v: float, rad: float, a0: float, a1: float) -> PackedVector2Array:
	var out := PackedVector2Array([_p(r, u, v)])
	var n: int = 10
	for i in n + 1:
		var t: float = deg_to_rad(lerpf(a0, a1, float(i) / float(n)))
		out.append(_p(r, u + rad * cos(t), v + rad * sin(t)))
	return out


## Draws pictogram `key` in square `r`: `ink` the silhouette, `hi` the field colour for the knock-outs, both at `alpha`. `px_scale` is
## frame px per local px. A key the kit lacks draws nothing.
static func draw(ci: CanvasItem, key: String, r: Rect2, ink: Color, hi: Color, alpha: float = 1.0, px_scale: float = 1.0) -> void:
	var fg := Color(ink, alpha)
	var bg := Color(hi, alpha)
	var s: float = r.size.x
	var wb: float = maxf(MIN_PX / px_scale, s * W_BOLD)
	var wm: float = maxf(MIN_PX / px_scale, s * W_MID)
	# the thinnest knock-out / gap as a share of the square
	var kn: float = maxf(0.1, MIN_PX / px_scale / s)
	match key:
		"pnl_sapper":
			# a charge pack: three sticks (knocked-out slits between), a fuse curling up to a four-point spark
			_fill(ci, _rect(r, 0.06, 0.4, 0.94, 0.96), fg)
			_fill(ci, _rect(r, 0.3 - kn * 0.5, 0.4, 0.3 + kn * 0.5, 0.96), bg)
			_fill(ci, _rect(r, 0.7 - kn * 0.5, 0.4, 0.7 + kn * 0.5, 0.96), bg)
			ci.draw_polyline(_pts(r, [[0.5, 0.42], [0.5, 0.26], [0.7, 0.2]]), fg, wm, true)
			_fill(ci, PackedVector2Array([_p(r, 0.82, 0.0), _p(r, 0.9, 0.12), _p(r, 1.0, 0.2), _p(r, 0.9, 0.28), _p(r, 0.82, 0.4), _p(r, 0.74, 0.28), _p(r, 0.64, 0.2), _p(r, 0.74, 0.12)]), fg)
		"pnl_hacker":
			# a plug-in jack: a solid head with two pin slots knocked out, a neck, a cable curling off to one side
			_fill(ci, _rect(r, 0.2, 0.04, 0.8, 0.46), fg)
			_fill(ci, _rect(r, 0.3, 0.04, 0.3 + kn, 0.24), bg)
			_fill(ci, _rect(r, 0.7 - kn, 0.04, 0.7, 0.24), bg)
			_fill(ci, _rect(r, 0.36, 0.46, 0.64, 0.6), fg)
			ci.draw_polyline(_pts(r, [[0.5, 0.58], [0.5, 0.78], [0.22, 0.78], [0.22, 0.96]]), fg, wb, true)
		"pnl_gunner":
			# a pistol: a long slide with a knocked-out sight notch, a slanted grip, a trigger
			_fill(ci, _rect(r, 0.04, 0.2, 0.96, 0.5), fg)
			_fill(ci, _rect(r, 0.14, 0.2, 0.14 + kn, 0.3), bg)
			_fill(ci, _pts(r, [[0.1, 0.5], [0.46, 0.5], [0.38, 0.97], [0.14, 0.97]]), fg)
			_bar(ci, _p(r, 0.62, 0.52), _p(r, 0.62, 0.7), wm, fg)
		"pnl_fixer":
			# a wrench (round head with a knocked-out jaw, round-ended handle) and a hex bolt head low right
			_bar(ci, _p(r, 0.16, 0.84), _p(r, 0.58, 0.42), wb * 1.2, fg)
			ci.draw_circle(_p(r, 0.66, 0.34), s * 0.26, fg, true, -1.0, true)
			var jaw: float = maxf(kn, 0.25)
			_fill(ci, _pts(r, [[0.66, 0.34], [0.66 + jaw * 0.5 + 0.1, 0.34 - jaw - 0.12], [0.66 + jaw + 0.22, 0.34 - jaw * 0.5 - 0.02]]), bg)
			var hex := PackedVector2Array()
			for i in 6:
				var t: float = TAU * float(i) / 6.0
				hex.append(_p(r, 0.8 + 0.18 * cos(t), 0.8 + 0.18 * sin(t)))
			_fill(ci, hex, fg)
		"pnl_held":
			# a fan of three wedge slices (gaps between) pinned by a solid hold bar under the apex
			var gap_deg: float = rad_to_deg(kn / 0.62)
			var each: float = (110.0 - 2.0 * gap_deg) / 3.0
			for i in 3:
				var s0: float = 215.0 + float(i) * (each + gap_deg)
				_fill(ci, _slice(r, 0.5, 0.78, 0.8, s0, s0 + each), fg)
			_fill(ci, _rect(r, 0.12, 0.84, 0.88, 0.97), fg)
		"pnl_barrier":
			# a brick wall: two courses with staggered joints, knocked out of one solid block
			var mid: float = 0.5 - kn * 0.5
			_fill(ci, _rect(r, 0.04, 0.12, 0.96, 0.88), fg)
			_fill(ci, _rect(r, 0.04, mid, 0.96, mid + kn), bg)
			_fill(ci, _rect(r, 0.34 - kn * 0.5, 0.12, 0.34 + kn * 0.5, mid), bg)
			_fill(ci, _rect(r, 0.66 - kn * 0.5, mid + kn, 0.66 + kn * 0.5, 0.88), bg)
		"pnl_quarantine":
			# a dashed box, outline only: four corner brackets with a gap on every side
			var arm: float = 0.3
			for c in [[0.06, 0.06, 1.0, 1.0], [0.94, 0.06, -1.0, 1.0], [0.06, 0.94, 1.0, -1.0], [0.94, 0.94, -1.0, -1.0]]:
				var cu: float = c[0]
				var cv: float = c[1]
				ci.draw_polyline(_pts(r, [[cu + c[2] * arm, cv], [cu, cv], [cu, cv + c[3] * arm]]), fg, wb, true)
				ci.draw_circle(_p(r, cu + c[2] * arm, cv), wb * 0.5, fg, true, -1.0, true)
				ci.draw_circle(_p(r, cu, cv + c[3] * arm), wb * 0.5, fg, true, -1.0, true)
		"pnl_sealed":
			# a closed padlock: a thick shackle, a solid body, a keyhole knocked out
			ci.draw_polyline(_pts(r, [[0.3, 0.46], [0.3, 0.22], [0.38, 0.08], [0.62, 0.08], [0.7, 0.22], [0.7, 0.46]]), fg, wb, true)
			_fill(ci, _rect(r, 0.12, 0.42, 0.88, 0.96), fg)
			_fill(ci, _rect(r, 0.5 - kn * 0.5, 0.56, 0.5 + kn * 0.5, 0.82), bg)
		"pnl_wiped":
			# a wedge with a cleansing sweep through it: a bold arc, a gap halo where it crosses, an arrow head at its end
			_fill(ci, _slice(r, 0.5, 0.97, 0.9, -118.0, -62.0), fg)
			var c0: Vector2 = _p(r, 0.5, 1.35)
			var rad: float = s * 0.75
			ci.draw_arc(c0, rad, deg_to_rad(-127.0), deg_to_rad(-60.0), 20, bg, wb + 2.0 * maxf(kn * s, 1.0), true)
			ci.draw_arc(c0, rad, deg_to_rad(-127.0), deg_to_rad(-62.0), 20, fg, wb, true)
			var tip: Vector2 = c0 + Vector2.from_angle(deg_to_rad(-45.0)) * rad
			var dir: Vector2 = Vector2.from_angle(deg_to_rad(45.0))
			var ah: float = s * 0.17
			var back: Vector2 = tip - dir * ah * 1.3
			ci.draw_colored_polygon(PackedVector2Array([tip, back + dir.orthogonal() * ah, back - dir.orthogonal() * ah]), fg)
		"pnl_endturn":
			# a turn-end arrow into a stop bar
			var stop_w: float = maxf(0.14, MIN_PX / px_scale / s)
			var tip_x: float = 1.0 - stop_w - kn
			_fill(ci, _rect(r, 1.0 - stop_w, 0.06, 1.0, 0.94), fg)
			_fill(ci, _pts(r, [[tip_x - 0.32, 0.18], [tip_x, 0.5], [tip_x - 0.32, 0.82]]), fg)
			_fill(ci, _rect(r, 0.0, 0.5 - wb / s * 0.5, tip_x - 0.2, 0.5 + wb / s * 0.5), fg)
