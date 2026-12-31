class_name DefaceSegGlyph
extends RefCounted
## Critic fight r1 (G4, v3 plates): the wedge type pictograms of the takeover wheel, drawn as flat line glyphs over the
## numeral (ICE asterisk, NODE tri-node, FIREWALL bricks, CACHE coil, TURRET reticle, SPAWNER circled plus, RELAY
## two-way arrows, CORE diamond). A type with no glyph draws nothing. View only.

## Line width share of the glyph size, the dot radius share, the coil's ring count.
const LINE_SHARE := 0.09
const DOT_SHARE := 0.16
const COIL_RINGS := 3
const ARC_POINTS := 20


## Draws type `t`'s glyph centred on `c`, `size` px across, in `col`, on canvas item `ci`.
static func draw(ci: CanvasItem, t: String, c: Vector2, size: float, col: Color) -> void:
	var r: float = size * 0.5
	var w: float = maxf(1.5, size * LINE_SHARE)
	match t.to_upper():
		"ICE":
			for k in 4:
				var d := Vector2.from_angle(PI * 0.25 * k) * r
				ci.draw_line(c - d, c + d, col, w, true)
		"NODE":
			var pts: Array[Vector2] = [c + Vector2(0, -r * 0.8), c + Vector2(-r * 0.8, r * 0.6), c + Vector2(r * 0.8, r * 0.6)]
			for k in 3:
				ci.draw_line(pts[k], pts[(k + 1) % 3], col, w, true)
			for q in pts:
				ci.draw_circle(q, r * DOT_SHARE * 1.6, col)
		"FIREWALL":
			var h: float = r * 0.5
			for row in 3:
				var y: float = c.y - r + row * h * 1.33
				ci.draw_rect(Rect2(c.x - r, y, r * 2.0, h), col, false, w)
				var off: float = r * 0.5 if row % 2 == 0 else r
				ci.draw_line(Vector2(c.x - r + off, y), Vector2(c.x - r + off, y + h), col, w)
				if row % 2 == 0:
					ci.draw_line(Vector2(c.x + r * 0.5, y), Vector2(c.x + r * 0.5, y + h), col, w)
		"CACHE":
			for k in COIL_RINGS:
				var y: float = c.y - r * 0.7 + k * r * 0.7
				ci.draw_arc(Vector2(c.x, y), r * 0.9, 0.0, PI, ARC_POINTS, col, w, true)
			ci.draw_line(c + Vector2(-r * 0.9, -r * 0.7), c + Vector2(-r * 0.9, r * 0.7), col, w)
			ci.draw_line(c + Vector2(r * 0.9, -r * 0.7), c + Vector2(r * 0.9, r * 0.7), col, w)
		"TURRET":
			ci.draw_arc(c, r * 0.7, 0.0, TAU, ARC_POINTS * 2, col, w, true)
			for k in 4:
				var d := Vector2.from_angle(PI * 0.5 * k)
				ci.draw_line(c + d * r * 0.35, c + d * r, col, w)
			ci.draw_circle(c, r * DOT_SHARE, col)
		"SPAWNER":
			ci.draw_arc(c, r * 0.85, 0.0, TAU, ARC_POINTS * 2, col, w, true)
			ci.draw_line(c + Vector2(-r * 0.5, 0), c + Vector2(r * 0.5, 0), col, w)
			ci.draw_line(c + Vector2(0, -r * 0.5), c + Vector2(0, r * 0.5), col, w)
		"RELAY":
			for k in 2:
				var y: float = c.y + (r * 0.35 if k == 0 else -r * 0.35)
				var dir: float = 1.0 if k == 0 else -1.0
				var tip := Vector2(c.x + dir * r, y)
				ci.draw_line(Vector2(c.x - dir * r, y), tip, col, w)
				ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(dir * w, 0), tip + Vector2(-dir * r * 0.4, -r * 0.3),
					tip + Vector2(-dir * r * 0.4, r * 0.3)]), col)
		"CORE":
			var dm := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.75, 0), c + Vector2(0, r), c + Vector2(-r * 0.75, 0), c + Vector2(0, -r)])
			ci.draw_polyline(dm, col, w, true)
			ci.draw_circle(c, r * DOT_SHARE, col)
