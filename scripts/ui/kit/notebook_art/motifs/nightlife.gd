extends NbMotifCategory
## NB1k-d: the "neon nightlife" image category (the city after dark): a hanging neon sign (text-free: a crescent moon, a sparkle and
## a glass glyph in lit tubes, one segment by seed dead), an invented arcade cabinet, a vinyl record half out of its sleeve, a
## cocktail glass, two tumbling dice, slot reels (invented symbols, no gambling brand) and a noodle box with chopsticks and steam.
## Painted with NbPainter like the skull and robots: bevelled lit plates, recesses, seams, glow, grit; hero detail when `p.hero`.
## No red: the danger hues stay magenta / orange, the lemon and lamps are yellow.

## The lemon wheel on the glass, the reel stars and the coin lamps (yellow, never red).
const LEMON := NbPalette.H_FFE58A
## Chopstick wood and the noodles.
const WOOD := NbPalette.H_8E6A2E
const NOODLE := NbPalette.H_F6EC8B


func _init() -> void:
	id = &"nightlife"
	display_name = "Neon Nightlife"
	words = ["AFTER DARK", "NIGHT OWL", "LAST CALL", "NEON", "JACKPOT", "DOWNTOWN", "ALL NIGHT", "BASS DROP", "AFTERPARTY",
		"LIGHTS OUT", "MIDNIGHT", "ENCORE"]
	add_type(&"neon_sign", Tier.HERO | Tier.MID)
	add_type(&"arcade_cab", Tier.HERO | Tier.MID, false)
	add_type(&"vinyl", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"cocktail", Tier.MID | Tier.SMALL)
	add_type(&"dice", Tier.MID | Tier.SMALL)
	add_type(&"slot_reels", Tier.MID | Tier.SMALL, false)
	add_type(&"noodle_box", Tier.MID | Tier.SMALL)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id:
		&"neon_sign":
			_neon_sign(p, col, col2, key)
		&"arcade_cab":
			_arcade_cab(p, col, col2, key)
		&"vinyl":
			_vinyl(p, col, col2, key)
		&"cocktail":
			_cocktail(p, col, col2, key)
		&"dice":
			_dice(p, col, col2, key)
		&"slot_reels":
			_slot_reels(p, col, col2, key)
		_:
			_noodle_box(p, col, col2, key)


## A neon tube along `pts` of width `w` in `c`: when `lit`, two halos, the ink bed, the tube, a hot core; dead, a dark glass tube
## with a dull highlight.
static func _neon(p: NbPainter, pts: PackedVector2Array, w: float, c: Color, lit: bool, closed: bool = false) -> void:
	if lit:
		p.stroke(pts, w * 5.0, Color(c, 0.07), closed)
		p.stroke(pts, w * 2.8, Color(c, 0.18), closed)
	p.stroke(pts, w + p.outer_w(0.6) * 2.0, NbPainter.INK, closed)
	if lit:
		p.stroke(pts, w, c, closed)
		p.stroke(pts, w * 0.5, NbPainter.tone(c, 2.0), closed)
		p.stroke(pts, w * 0.18, Color(NbPainter.HOT, 0.9), closed)
	else:
		p.stroke(pts, w, NbPainter.tone(c, -2.4), closed)
		p.stroke(NbPainter.moved(pts, NbPainter.LIGHT * w * 0.22), w * 0.22, Color(NbPainter.tone(c, -0.8), 0.7), closed)


## A star of `n` points (outer radius `ro`, inner `ri`) about `c`, turned by `rot`.
static func _star(c: Vector2, ro: float, ri: float, n: int, rot: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n * 2:
		var a: float = rot - PI * 0.5 + PI * float(i) / float(n)
		out.append(c + Vector2(cos(a), sin(a)) * (ro if i % 2 == 0 else ri))
	return out


## A crescent moon about `c` (radius `r`, the bite toward the upper right).
static func _crescent(c: Vector2, r: float) -> PackedVector2Array:
	var cut := NbPainter.oval(c + Vector2(r * 0.45, -r * 0.2), Vector2(r * 0.82, r * 0.82), 40)
	for poly in Geometry2D.clip_polygons(NbPainter.oval(c, Vector2(r, r), 40), cut):
		if not Geometry2D.is_polygon_clockwise(poly):
			return poly
	return NbPainter.oval(c, Vector2(r, r), 40)


## A chain of oval links from `a` to `b` (link length `l`), each an ink ring with a metal ring on it.
static func _chain(p: NbPainter, a: Vector2, b: Vector2, l: float, metal: Color) -> void:
	var n: int = maxi(2, ceili(a.distance_to(b) / l))
	var ang: float = (b - a).angle()
	for i in n:
		var c: Vector2 = a.lerp(b, (float(i) + 0.5) / float(n))
		var flat: bool = i % 2 == 1
		var link: PackedVector2Array = xf(NbPainter.oval(Vector2.ZERO, Vector2(l * 0.62, l * (0.12 if flat else 0.3)), 12), ang, c)
		p.stroke(link, l * 0.26, NbPainter.INK, true)
		p.stroke(link, l * 0.12, NbPainter.tone(metal, 0.8 if flat else 0.2), true)


## The neon sign: a lit wall spill, two chains to a bracket, a bevelled frame with bolts round a dark recessed panel, a tube border, a
## crescent moon with a sparkle, a glass glyph with an olive, a script squiggle under them (one stretch dead by seed), tube clips and
## a cable to the transformer; glass glare on the hero.
static func _neon_sign(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = NbPainter.tone(metal_of(col), 0.6)
	var ink: Color = NbPainter.INK
	var sway: float = NbHash.range_f(key, 1, -0.05, 0.05)
	p.glow(Vector2(0.0, 0.0), 1.05, col2, 0.22)
	# the bracket bar and the chains
	var bar := NbPainter.cut_rect(Rect2(-0.92, -1.08, 1.84, 0.09), 0.02)
	p.plate(bar, NbPainter.tone(metal, -0.4), 0.04, 0.8)
	for sx in [-1.0, 1.0]:
		p.bolt(Vector2(0.84 * sx, -1.035), 0.025, metal)
		_chain(p, Vector2(0.62 * sx, -1.0), Vector2(0.7 * sx + sway, -0.66), 0.09, metal)
	# the frame and panel
	var board := NbPainter.cut_rect(Rect2(-1.0 + sway, -0.68, 2.0, 1.4), 0.12)
	p.plate(board, NbPainter.tone(col, -0.2), 0.12)
	hero_finish(p, board, NbPainter.tone(col, -0.2), key)
	var panel: PackedVector2Array = NbPainter.offset(board, -0.1)[0]
	p.recess(panel, NbPainter.tone(col, -1.0), 0.05)
	var dark: Color = NbPainter.tone(col2, -3.3)
	var inner: PackedVector2Array = NbPainter.offset(panel, -0.03)[0]
	p.fill1(inner, dark)
	if p.hero:
		p.mottle(inner, dark, 40, 0.12, key + 7)
		p.stipple(inner, 220, 0.006, Color(NbPainter.HOT, 0.06), key + 8)
	for q in [Vector2(-0.92, -0.6), Vector2(0.92, -0.6), Vector2(-0.92, 0.64), Vector2(0.92, 0.64)]:
		p.bolt(q + Vector2(sway, 0.0), 0.03, metal)
	var o := Vector2(sway, 0.0)
	# the tube border
	var border := NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.78 + sway, -0.48, 1.56, 1.0), 0.16), 2)
	p.glow_poly(border, 0.08, col2, 0.18)
	_neon(p, border, 0.035, col2, true, true)
	# the crescent moon and its sparkle (in the main paint)
	var mc := Vector2(-0.4, -0.06) + o
	p.glow(mc, 0.34, col, 0.16)
	_neon(p, _crescent(mc, 0.3), 0.045, NbPainter.tone(col, 0.6), true, true)
	var sp := Vector2(-0.12, -0.3) + o
	_neon(p, _star(sp, 0.11, 0.03, 4), 0.025, NbPainter.tone(col, 0.6), true, true)
	# the glass glyph (in the accent): bowl, stem, foot, an olive on a pick
	var gc := Vector2(0.38, -0.08) + o
	var bowl := PackedVector2Array([gc + Vector2(-0.24, -0.22), gc + Vector2(0.24, -0.22), gc + Vector2(0.0, 0.06)])
	var glass_lit: bool = NbHash.unit(key, 3) > 0.12
	_neon(p, bowl, 0.04, col2, glass_lit, true)
	_neon(p, PackedVector2Array([gc + Vector2(0.0, 0.06), gc + Vector2(0.0, 0.26)]), 0.04, col2, glass_lit)
	_neon(p, PackedVector2Array([gc + Vector2(-0.13, 0.27), gc + Vector2(0.13, 0.27)]), 0.04, col2, glass_lit)
	_neon(p, PackedVector2Array([gc + Vector2(0.16, -0.34), gc + Vector2(-0.04, -0.1)]), 0.022, NbPainter.tone(col, 0.6), true)
	_neon(p, NbPainter.oval(gc + Vector2(0.06, -0.22), Vector2(0.045, 0.045), 12), 0.028, NbPainter.tone(col, 0.6), true, true)
	# the script squiggle underneath: a lit run with a dead stretch
	var dead0: int = 4 + NbHash.index(key, 4, 10)
	var run := PackedVector2Array()
	var parts: Array = []
	for i in 25:
		var t: float = float(i) / 24.0
		var q := Vector2(lerpf(-0.6, 0.6, t), 0.34 + 0.05 * sin(t * TAU * 2.5)) + o
		run.append(q)
		if i == dead0 or i == dead0 + 5:
			parts.append([run, i == dead0])
			run = PackedVector2Array([q])
	parts.append([run, true])
	for pt in parts:
		if (pt[0] as PackedVector2Array).size() > 1:
			_neon(p, pt[0], 0.032, col2, pt[1])
	# tube clips
	for q in [Vector2(-0.78, -0.1), Vector2(0.78, 0.1), Vector2(-0.2, -0.48), Vector2(0.3, 0.52)]:
		p.bolt(q + o, 0.018, metal)
	# glare across the glass
	if p.hero:
		for piece in NbPainter.inside(PackedVector2Array([Vector2(0.1, -0.6), Vector2(0.3, -0.6), Vector2(-0.3, 0.6), Vector2(-0.5, 0.6)]), inner):
			p.fill1(NbPainter.moved(piece, o), Color(NbPainter.HOT, 0.05))
		p.panel_seams(board, NbPainter.tone(col, -0.2), metal, key + 9, 2)
	# the cable to the transformer
	var cable := NbPainter.smooth_line(PackedVector2Array([Vector2(0.7, 0.7) + o, Vector2(0.78, 0.9), Vector2(0.6, 1.02), Vector2(0.86, 1.08)]), 2)
	tube(p, cable, 0.045, NbPainter.tone(metal, -0.6))
	p.plate(NbPainter.cut_rect(Rect2(-0.3 + sway, 0.72, 0.36, 0.14), 0.03), NbPainter.tone(metal, -0.5), 0.04, 0.8)
	p.glow(Vector2(-0.22 + sway, 0.79), 0.05, col2, 0.6)
	p.stipple(board, 60 if not p.hero else 200, 0.008, Color(ink, 0.35), key + 5)
	p.overspray(20, 1.0, 1.12, col, key)


## The arcade cabinet (invented): a lit marquee with a bolt emblem and stars, a deep bezel round a CRT (a brick-and-paddle game in
## pixel blocks, scanlines, glare), a jutting control panel with a joystick and four buttons, a coin door with two lit slots, a kick
## plate; a darker side face with stripe art and lit edge trim.
static func _arcade_cab(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var dx := Vector2(0.22, -0.1)
	# the side face (behind the front)
	var side := PackedVector2Array([Vector2(0.6, -1.0), Vector2(0.6, -1.0) + dx, Vector2(0.6, 1.04) + dx, Vector2(0.6, 1.04)])
	p.plate(side, NbPainter.tone(col, -1.3), 0.06, 0.9)
	for i in 3:
		var y: float = -0.2 + 0.18 * float(i)
		for piece in NbPainter.inside(PackedVector2Array([Vector2(0.6, y), Vector2(0.82, y - 0.24), Vector2(0.82, y - 0.16), Vector2(0.6, y + 0.08)]), side):
			p.fill1(piece, Color(NbPainter.tone(col2, -0.6 + 0.4 * float(i)), 0.85))
	# the front body
	var front := PackedVector2Array([Vector2(-0.6, -1.0), Vector2(0.6, -1.0), Vector2(0.6, 1.04), Vector2(-0.6, 1.04)])
	p.plate(front, col, 0.14)
	hero_finish(p, front, col, key)
	# the marquee
	var mq := NbPainter.cut_rect(Rect2(-0.54, -0.96, 1.08, 0.28), 0.04)
	p.recess(mq, NbPainter.tone(col, -0.8), 0.03)
	var mq_in: PackedVector2Array = NbPainter.offset(mq, -0.025)[0]
	p.fill1(mq_in, NbPainter.tone(col2, -0.6))
	p.glow_poly(mq_in, 0.06, col2, 0.25)
	for i in 3:
		for piece in NbPainter.inside(PackedVector2Array([Vector2(-0.6, -0.86 + 0.06 * float(i)), Vector2(0.6, -0.92 + 0.06 * float(i)), Vector2(0.6, -0.9 + 0.06 * float(i)), Vector2(-0.6, -0.84 + 0.06 * float(i))]), mq_in):
			p.fill1(piece, Color(NbPainter.tone(col2, 1.4), 0.35))
	var bolt_glyph := PackedVector2Array([Vector2(0.04, -0.94), Vector2(-0.1, -0.8), Vector2(-0.01, -0.8), Vector2(-0.06, -0.7), Vector2(0.1, -0.85), Vector2(0.01, -0.85)])
	p.plate(bolt_glyph, NbPainter.tone(col, 0.8), 0.015, 0.6)
	for sx in [-1.0, 1.0]:
		p.fill1(_star(Vector2(0.32 * sx, -0.82), 0.07, 0.025, 4), NbPainter.HOT)
		p.glow(Vector2(0.32 * sx, -0.82), 0.08, NbPainter.HOT, 0.3)
	# the bezel and screen
	var bezel := NbPainter.cut_rect(Rect2(-0.54, -0.64, 1.08, 0.72), 0.06)
	p.recess(bezel, NbPainter.tone(col, -0.6), 0.08)
	p.fill1(NbPainter.offset(bezel, -0.04)[0], NbPainter.tone(ink, 0.3))
	var scr := NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.44, -0.56, 0.88, 0.56), 0.1), 2)
	p.fill1(scr, NbPainter.tone(col2, -3.0))
	p.glow_poly(NbPainter.offset(scr, -0.12)[0], 0.1, col2, 0.14)
	var rows: int = 4
	var cols_n: int = 8
	var bw: float = 0.76 / float(cols_n)
	var row_cols: Array[Color] = [col, NbPainter.tone(col2, 0.6), LEMON, NbPainter.tone(col, 1.0)]
	for r in rows:
		for c in cols_n:
			if NbHash.unit(key, 60 + r * 8 + c) < 0.18:
				continue
			var br := NbPainter.cut_rect(Rect2(-0.38 + bw * float(c) + 0.008, -0.5 + 0.055 * float(r), bw - 0.016, 0.04), 0.0)
			p.fill1(br, row_cols[r])
			p.fill1(NbPainter.cut_rect(Rect2(-0.38 + bw * float(c) + 0.008, -0.5 + 0.055 * float(r), bw - 0.016, 0.012), 0.0), Color(NbPainter.HOT, 0.4))
	var bx: float = NbHash.range_f(key, 7, -0.3, 0.3)
	p.fill1(NbPainter.cut_rect(Rect2(bx - 0.1, -0.1, 0.2, 0.035), 0.0), NbPainter.tone(col2, 1.4))
	var ball := Vector2(bx + NbHash.range_f(key, 8, -0.2, 0.2), -0.24)
	p.glow(ball, 0.05, NbPainter.HOT, 0.5)
	p.fill1(NbPainter.cut_rect(Rect2(ball.x - 0.02, ball.y - 0.02, 0.04, 0.04), 0.0), NbPainter.HOT)
	var gap: float = 0.03 if p.hero else 0.05
	var sy: float = -0.56
	while sy < 0.0:
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(-0.5, sy), Vector2(0.5, sy)]), scr):
			p.stroke(piece, p.inner_w(0.5), Color(ink, 0.35))
		sy += gap
	for piece in NbPainter.inside(NbPainter.oval(Vector2(-0.2, -0.46), Vector2(0.22, 0.07), 16, -0.3), scr):
		p.fill1(piece, Color(NbPainter.HOT, 0.2))
	# the control panel
	var cp := PackedVector2Array([Vector2(-0.6, 0.1), Vector2(0.6, 0.1), Vector2(0.7, 0.3), Vector2(-0.7, 0.3)])
	p.plate(cp, NbPainter.tone(metal, 0.5), 0.06, 0.9)
	p.plate(PackedVector2Array([Vector2(-0.7, 0.3), Vector2(0.7, 0.3), Vector2(0.7, 0.38), Vector2(-0.7, 0.38)]), NbPainter.tone(metal, -0.6), 0.03, 0.9)
	var js := Vector2(-0.38, 0.2)
	p.disc(js + Vector2(0.0, 0.01), 0.07, Color(ink, 0.6))
	tube(p, PackedVector2Array([js, js + Vector2(0.02, -0.18)]), 0.035, NbPainter.tone(metal, 1.2))
	var knob := NbPainter.oval(js + Vector2(0.02, -0.2), Vector2(0.075, 0.075), 18)
	p.plate(knob, NbPainter.tone(col, 0.6), 0.04, 0.8)
	p.disc(js + Vector2(-0.005, -0.23), 0.02, NbPainter.HOT)
	for i in 4:
		var bc := Vector2(-0.04 + 0.15 * float(i), 0.2 - 0.03 * float(i % 2))
		var lit: bool = NbHash.unit(key, 20 + i) < 0.5
		var bcol: Color = col2 if i % 2 == 0 else NbPainter.tone(col, 0.8)
		if lit:
			p.glow(bc, 0.08, bcol, 0.4)
		p.plate(NbPainter.oval(bc, Vector2(0.05, 0.035), 16), bcol if lit else NbPainter.tone(bcol, -1.0), 0.02, 0.7)
	# the coin door and kick plate
	var door := NbPainter.cut_rect(Rect2(-0.26, 0.5, 0.52, 0.36), 0.03)
	p.plate(door, NbPainter.tone(metal, 0.2), 0.05, 0.9)
	for sx in [-1.0, 1.0]:
		var slot := NbPainter.cut_rect(Rect2(0.12 * sx - 0.06, 0.56, 0.12, 0.14), 0.02)
		p.plate(slot, NbPainter.tone(LEMON, -0.6), 0.02, 0.6)
		p.glow(Vector2(0.12 * sx, 0.63), 0.09, LEMON, 0.35)
		p.recess(NbPainter.cut_rect(Rect2(0.12 * sx - 0.008, 0.58, 0.016, 0.1), 0.0), LEMON, 0.006)
		p.recess(NbPainter.cut_rect(Rect2(0.12 * sx - 0.05, 0.76, 0.1, 0.05), 0.01), metal, 0.015)
	p.bolt(Vector2(0.0, 0.8), 0.025, metal)
	p.plate(NbPainter.cut_rect(Rect2(-0.6, 0.96, 1.2, 0.08), 0.0), NbPainter.tone(metal, -0.8), 0.03, 0.9)
	# edge trim lit in the accent
	for edge in [[Vector2(-0.6, -1.0), Vector2(-0.6, 1.0)], [Vector2(0.6, -1.0), Vector2(0.6, 1.0)]]:
		p.stroke(PackedVector2Array(edge), 0.05, Color(col2, 0.2))
		p.stroke(PackedVector2Array(edge), 0.018, NbPainter.tone(col2, 1.2))
	if p.hero:
		p.panel_seams(PackedVector2Array([Vector2(-0.6, 0.4), Vector2(0.6, 0.4), Vector2(0.6, 0.94), Vector2(-0.6, 0.94)]), col, metal, key + 3, 2)
		for q in [Vector2(-0.52, 0.46), Vector2(0.52, 0.46), Vector2(-0.52, 0.9), Vector2(0.52, 0.9)]:
			p.bolt(q, 0.022, metal)
	p.stipple(front, 60 if not p.hero else 200, 0.008, Color(ink, 0.35), key + 5)
	p.overspray(18, 1.0, 1.12, col, key)


## A vinyl record half out of its sleeve: the sleeve (a big invented sun-and-bands graphic, a ring-wear mark, a torn corner), the
## black disc with groove rings, two sheen wedges and a rim light, the label (rings and a little crescent mark) and the spindle hole.
static func _vinyl(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var a: float = -0.1 + NbHash.range_f(key, 1, -0.06, 0.06)
	var sleeve := xf(NbPainter.cut_rect(Rect2(-1.0, -0.98, 1.36, 1.36), 0.04), a)
	p.plate(sleeve, col, 0.12)
	hero_finish(p, sleeve, col, key)
	var sun := xf(NbPainter.oval(Vector2(-0.32, -0.3), Vector2(0.4, 0.4), 32), a)
	for piece in NbPainter.inside(sun, NbPainter.offset(sleeve, -0.06)[0]):
		p.fill1(piece, NbPainter.tone(col2, -0.2))
	for i in 4:
		var y: float = -0.28 + 0.1 * float(i)
		for piece in NbPainter.inside(xf(PackedVector2Array([Vector2(-1.0, y), Vector2(0.4, y), Vector2(0.4, y + 0.045), Vector2(-1.0, y + 0.045)]), a), sun):
			p.fill1(piece, NbPainter.tone(col, -0.4))
	for i in 3:
		p.fill1(xf(NbPainter.cut_rect(Rect2(-0.9, 0.12 + 0.07 * float(i), 0.5 - 0.12 * float(i), 0.04), 0.0), a), Color(ink, 0.7 - 0.15 * float(i)))
	p.stroke(xf(NbPainter.oval(Vector2(-0.28, -0.3), Vector2(0.56, 0.56), 40), a), p.inner_w(2.0), Color(NbPainter.tone(col, -1.2), 0.45), true)
	# the record
	var c := Vector2(0.3, 0.2)
	var r: float = 0.78
	var disc := NbPainter.oval(c, Vector2(r, r), 56)
	p.contour(disc, 1.1)
	p.fill1(disc, NbPainter.tone(ink, 0.5))
	var grooves: int = 14 if p.hero else (8 if p.px_scale() > 40.0 else 4)
	for i in grooves:
		var gr: float = lerpf(0.36, r - 0.04, float(i) / float(grooves - 1))
		p.stroke(NbPainter.oval(c, Vector2(gr, gr), 48), p.inner_w(0.7), Color(NbPainter.tone(ink, 1.6 + 0.6 * float(i % 2)), 0.6), true)
	for base_a in [-PI * 0.75, PI * 0.25]:
		var wedge := PackedVector2Array([c])
		for j in 9:
			var aa: float = base_a - 0.3 + 0.6 * float(j) / 8.0
			wedge.append(c + Vector2(cos(aa), sin(aa)) * (r - 0.03))
		for piece in NbPainter.inside(wedge, NbPainter.oval(c, Vector2(r, r), 56)):
			p.fill1(piece, Color(NbPainter.HOT, 0.14 if base_a < 0.0 else 0.07))
	var rim := PackedVector2Array()
	for j in 17:
		var ra: float = PI + PI * 0.5 * float(j) / 16.0 - 0.2
		rim.append(c + Vector2(cos(ra), sin(ra)) * (r - 0.02))
	p.stroke(rim, p.inner_w(2.0), Color(NbPainter.HOT, 0.5))
	if p.hero:
		p.stipple(disc, 140, 0.005, Color(NbPainter.HOT, 0.25), key + 6)
		for i in 4:
			var sa: float = NbHash.range_f(key, 30 + i, 0.0, TAU)
			var sr: float = NbHash.range_f(key, 40 + i, 0.4, 0.7)
			var arc := PackedVector2Array()
			for j in 5:
				var t: float = sa + 0.06 * float(j)
				arc.append(c + Vector2(cos(t), sin(t)) * (sr + 0.004 * float(j)))
			p.stroke(arc, p.inner_w(0.6), Color(NbPainter.HOT, 0.4))
	# the label
	var label := NbPainter.oval(c, Vector2(0.28, 0.28), 36)
	p.plate(label, col2, 0.05, 0.8)
	p.fill(NbPainter.band(NbPainter.oval(c, Vector2(0.27, 0.27), 36), Vector2(0.0, 0.06)), Color(NbPainter.tone(col2, -1.2), 0.5))
	p.seam(NbPainter.oval(c, Vector2(0.2, 0.2), 32), col2, true)
	var mc := c + Vector2(-0.08, -0.1)
	p.fill1(_crescent(mc, 0.075), NbPainter.tone(col, 0.2))
	for i in 2:
		p.fill1(NbPainter.cut_rect(Rect2(c.x - 0.12, c.y + 0.08 + 0.05 * float(i), 0.24 - 0.08 * float(i), 0.025), 0.0), Color(ink, 0.6))
	p.recess(NbPainter.oval(c, Vector2(0.035, 0.035), 12), NbPainter.tone(col2, -1.0), 0.015)
	p.overspray(16, 1.0, 1.12, col, key)


## A cocktail glass: a glass bowl (faint body, rim ellipse, edge highlights) with the drink in the accent (its surface, a deeper
## band, bubbles), a stem and foot, a lemon wheel on the rim and two olives on a pick in the main paint.
static func _cocktail(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var glass := Color(NbPainter.HOT, 0.16)
	var top: float = -0.62
	var tip := Vector2(0.0, 0.2)
	var bowl := NbPainter.smooth(PackedVector2Array([Vector2(-0.84, top), Vector2(0.84, top), Vector2(0.12, 0.12), tip, Vector2(-0.12, 0.12)]), 1)
	p.glow(Vector2(0.0, -0.2), 0.8, col2, 0.18)
	# the pick behind the drink surface
	var pk0 := Vector2(-0.46, -0.98)
	var pk1 := Vector2(0.06, -0.08)
	p.stroke(PackedVector2Array([pk0, pk1]), 0.06, ink)
	p.stroke(PackedVector2Array([pk0, pk1]), 0.03, NbPainter.tone(WOOD, 1.2))
	# the stem and foot
	var foot := NbPainter.oval(Vector2(0.0, 0.88), Vector2(0.44, 0.11), 28)
	p.contour(foot)
	p.fill1(foot, NbPainter.tone(col2, -2.2))
	p.fill1(NbPainter.oval(Vector2(0.0, 0.86), Vector2(0.4, 0.08), 28), glass)
	p.stroke(PackedVector2Array([Vector2(-0.3, 0.84), Vector2(0.1, 0.81)]), p.inner_w(1.6), Color(NbPainter.HOT, 0.6))
	var stem := NbPainter.cut_rect(Rect2(-0.045, 0.12, 0.09, 0.74), 0.0)
	p.contour(stem)
	p.fill1(stem, NbPainter.tone(col2, -2.0))
	p.fill1(NbPainter.cut_rect(Rect2(-0.03, 0.12, 0.025, 0.74), 0.0), Color(NbPainter.HOT, 0.55))
	# the bowl and the drink
	p.contour(bowl, 1.0)
	p.fill1(bowl, NbPainter.tone(col2, -2.6))
	var lvl: float = -0.44 + NbHash.range_f(key, 2, -0.04, 0.04)
	var drink: Array[PackedVector2Array] = NbPainter.inside(PackedVector2Array([Vector2(-1.0, lvl), Vector2(1.0, lvl), Vector2(1.0, 0.3), Vector2(-1.0, 0.3)]), NbPainter.offset(bowl, -0.03)[0])
	for piece in drink:
		p.fill1(piece, col2)
		p.fill(NbPainter.band(piece, Vector2(-0.12, -0.06)), Color(NbPainter.tone(col2, -1.2), 0.55))
		p.tonal_steps(piece, col2, 3, 0.04, 0.12)
	var half_w: float = 0.84 * (lvl - 0.2) / (top - 0.2) - 0.03
	p.fill1(NbPainter.oval(Vector2(0.0, lvl), Vector2(half_w, 0.05), 24), NbPainter.tone(col2, 1.4))
	p.stroke(NbPainter.oval(Vector2(0.0, lvl), Vector2(half_w, 0.05), 24), p.inner_w(1.0), NbPainter.tone(col2, 2.2), true)
	for i in (7 if p.px_scale() > 40.0 else 3):
		var b := Vector2(NbHash.range_f(key, 10 + i, -0.3, 0.3), NbHash.range_f(key, 20 + i, lvl + 0.08, 0.0))
		var br: float = NbHash.range_f(key, 30 + i, 0.012, 0.028)
		p.stroke(NbPainter.oval(b, Vector2(br, br), 8), p.inner_w(0.7), Color(NbPainter.HOT, 0.7), true)
	# the rim and glass lights
	p.stroke(NbPainter.oval(Vector2(0.0, top), Vector2(0.84, 0.07), 32), p.outer_w(0.6), ink, true)
	p.fill1(NbPainter.oval(Vector2(0.0, top), Vector2(0.82, 0.055), 32), glass)
	p.stroke(NbPainter.oval(Vector2(0.0, top), Vector2(0.82, 0.055), 32), p.inner_w(1.2), Color(NbPainter.HOT, 0.8), true)
	p.stroke(PackedVector2Array([Vector2(-0.7, top + 0.08), Vector2(-0.16, 0.04)]), 0.03, Color(NbPainter.HOT, 0.55))
	p.stroke(PackedVector2Array([Vector2(0.62, top + 0.14), Vector2(0.4, -0.2)]), 0.015, Color(NbPainter.HOT, 0.35))
	# the olives on the pick
	for i in 2:
		var oc: Vector2 = pk0.lerp(pk1, 0.62 + 0.2 * float(i))
		var olive := NbPainter.oval(oc, Vector2(0.09, 0.075), 16, 0.9)
		p.plate(olive, col, 0.04, 0.8)
		p.disc(oc + Vector2(0.03, 0.02), 0.025, NbPainter.tone(col, -1.6))
	p.stroke(PackedVector2Array([pk0, pk0.lerp(pk1, 0.08)]), 0.08, NbPainter.tone(col, 0.6))
	# the lemon wheel on the rim
	var lc := Vector2(0.72, top - 0.06)
	var lw := NbPainter.oval(lc, Vector2(0.22, 0.22), 28)
	p.plate(lw, LEMON, 0.04, 0.9)
	var pulp: PackedVector2Array = NbPainter.oval(lc, Vector2(0.17, 0.17), 28)
	p.fill1(pulp, NbPainter.tone(LEMON, 0.6))
	for i in 8:
		var la: float = TAU * float(i) / 8.0 + 0.2
		p.stroke(PackedVector2Array([lc, lc + Vector2(cos(la), sin(la)) * 0.17]), p.inner_w(1.4), NbPainter.tone(LEMON, -1.0))
	p.recess(NbPainter.cut_rect(Rect2(lc.x - 0.03, lc.y + 0.12, 0.06, 0.12), 0.0), LEMON, 0.01)
	p.overspray(14, 1.0, 1.12, col, key)


## A die point for face corner `f` spanned by `u` and `v` at face coordinates (`a`, `b`) in 0..1.
static func _fp(f: Vector2, u: Vector2, v: Vector2, a: float, b: float) -> Vector2:
	return f + u * a + v * b


## The pips of value `n` on the face at `f` spanned by `u`, `v`: recessed projected discs.
static func _pips(p: NbPainter, f: Vector2, u: Vector2, v: Vector2, n: int, face_col: Color) -> void:
	var lay: Dictionary = {
		1: [Vector2(0.5, 0.5)],
		2: [Vector2(0.27, 0.27), Vector2(0.73, 0.73)],
		3: [Vector2(0.27, 0.27), Vector2(0.5, 0.5), Vector2(0.73, 0.73)],
		4: [Vector2(0.27, 0.27), Vector2(0.73, 0.27), Vector2(0.27, 0.73), Vector2(0.73, 0.73)],
		5: [Vector2(0.27, 0.27), Vector2(0.73, 0.27), Vector2(0.5, 0.5), Vector2(0.27, 0.73), Vector2(0.73, 0.73)],
		6: [Vector2(0.27, 0.24), Vector2(0.73, 0.24), Vector2(0.27, 0.5), Vector2(0.73, 0.5), Vector2(0.27, 0.76), Vector2(0.73, 0.76)],
	}
	var pr: float = 0.11 if n != 1 else 0.15
	for q in lay[n]:
		var pip := PackedVector2Array()
		for i in 14:
			var t: float = TAU * float(i) / 14.0
			pip.append(_fp(f, u, v, q.x + cos(t) * pr, q.y + sin(t) * pr))
		p.recess(pip, face_col, 0.012)


## One die: a cube seen from above at `c` (half-size `s`, turned `rot`), three shaded faces with rounded silhouette, lit top edges
## and pips; the face values (`key`) never put opposite faces side by side.
static func _die(p: NbPainter, c: Vector2, s: float, rot: float, col: Color, key: int) -> void:
	var ex := Vector2(0.866, -0.5).rotated(rot) * s
	var ey := Vector2(-0.866, -0.5).rotated(rot) * s
	var ez := Vector2(0.0, -1.0).rotated(rot) * s
	var o: Vector2 = c - (ex + ey + ez) * 0.5
	var hexa := PackedVector2Array([o, o + ex, o + ex + ez, o + ex + ey + ez, o + ey + ez, o + ey])
	p.contour(NbPainter.smooth(hexa, 1), 1.0)
	var right := PackedVector2Array([o, o + ex, o + ex + ez, o + ez])
	var left := PackedVector2Array([o, o + ez, o + ey + ez, o + ey])
	var top := PackedVector2Array([o + ez, o + ex + ez, o + ex + ey + ez, o + ey + ez])
	var tc: Color = NbPainter.tone(col, 0.9)
	var lc: Color = col
	var rc: Color = NbPainter.tone(col, -1.1)
	p.fill1(NbPainter.smooth(hexa, 1), rc)
	p.shade(top, tc, 0.04)
	p.shade(left, lc, 0.04)
	p.shade(right, rc, 0.04)
	p.stroke(PackedVector2Array([o + ey + ez, o + ez, o + ex + ez]), p.inner_w(1.6), Color(NbPainter.HOT, 0.55))
	p.stroke(PackedVector2Array([o, o + ez]), p.inner_w(1.0), Color(NbPainter.HOT, 0.3))
	var vt: int = 1 + 5 * NbHash.index(key, 1, 2)
	var vl: int = 2 + 3 * NbHash.index(key, 2, 2)
	var vr: int = 3 + NbHash.index(key, 3, 2)
	_pips(p, o + ez, ex, ey, vt, tc)
	_pips(p, o + ez, ey, -ez, vl, lc)
	_pips(p, o + ez, ex, -ez, vr, rc)


## Two dice tumbling: a cast shadow, motion arcs in the accent, a big die low left and a smaller one high right.
static func _dice(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	p.fill1(NbPainter.oval(Vector2(-0.24, 0.92), Vector2(0.6, 0.1), 24), Color(NbPainter.INK, 0.35))
	for i in 3:
		var arc := NbPainter.smooth_line(PackedVector2Array([Vector2(0.1 + 0.08 * float(i), 0.1 + 0.1 * float(i)), Vector2(0.3 + 0.1 * float(i), -0.3 + 0.05 * float(i)), Vector2(0.5, -0.5 + 0.12 * float(i))]), 2)
		p.stroke(arc, 0.07, Color(col2, 0.15))
		p.stroke(arc, 0.025, Color(NbPainter.tone(col2, 1.0), 0.75))
	p.glow(Vector2(0.56, -0.5), 0.42, col2, 0.25)
	_die(p, Vector2(0.56, -0.5), 0.42, 0.42 + NbHash.range_f(key, 1, -0.1, 0.1), NbPainter.tone(col, 0.2), key + 11)
	_die(p, Vector2(-0.3, 0.3), 0.62, -0.12 + NbHash.range_f(key, 2, -0.08, 0.08), col, key + 23)
	p.overspray(14, 1.0, 1.12, col, key)


## One reel symbol `kind` (0 seven, 1 diamond, 2 star, 3 bar) at `c`, height `h`, clipped to the reel window `clip`.
static func _reel_symbol(p: NbPainter, kind: int, c: Vector2, h: float, clip: PackedVector2Array, col: Color, col2: Color) -> void:
	var ink: Color = NbPainter.INK
	match kind:
		0:
			var seven := PackedVector2Array([c + Vector2(-0.4, -0.42) * h, c + Vector2(0.4, -0.42) * h, c + Vector2(-0.08, 0.46) * h])
			for piece in Geometry2D.intersect_polyline_with_polygon(seven, clip):
				p.stroke(piece, h * 0.34, ink)
				p.stroke(piece, h * 0.2, col)
				p.stroke(NbPainter.moved(piece, NbPainter.LIGHT * h * 0.04), h * 0.06, NbPainter.tone(col, 2.0))
		1:
			var dia := PackedVector2Array([c + Vector2(0.0, -0.5) * h, c + Vector2(0.4, 0.0) * h, c + Vector2(0.0, 0.5) * h, c + Vector2(-0.4, 0.0) * h])
			for piece in NbPainter.inside(dia, clip):
				p.contour(piece, 0.6)
				p.shade(piece, col2, h * 0.08)
		2:
			for piece in NbPainter.inside(_star(c, h * 0.5, h * 0.22, 5), clip):
				p.contour(piece, 0.6)
				p.shade(piece, LEMON, h * 0.08)
		_:
			for piece in NbPainter.inside(NbPainter.cut_rect(Rect2(c.x - h * 0.45, c.y - h * 0.22, h * 0.9, h * 0.44), h * 0.06), clip):
				p.contour(piece, 0.6)
				p.shade(piece, NbPainter.tone(ink, 1.2), h * 0.06)
				p.stroke(PackedVector2Array([c + Vector2(-0.3, 0.0) * h, c + Vector2(0.3, 0.0) * h]), h * 0.08, NbPainter.tone(col2, 0.8))


## Slot reels (no brand): a cabinet with an arched topper and a row of bulbs, three reel windows (cylinder shading, three symbols
## each, the centre row on a lit payline: three sevens by seed), a coin tray and a lever with a ball top.
static func _slot_reels(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = NbPainter.tone(metal_of(col), 0.8)
	var ink: Color = NbPainter.INK
	# the lever (behind the cabinet side)
	var lever := PackedVector2Array([Vector2(0.84, 0.18), Vector2(1.0, 0.1), Vector2(1.0, -0.66)])
	tube(p, lever, 0.05, metal)
	p.plate(NbPainter.oval(Vector2(1.0, -0.74), Vector2(0.1, 0.1), 18), col2, 0.04, 0.8)
	p.disc(Vector2(0.97, -0.77), 0.025, NbPainter.HOT)
	p.plate(NbPainter.cut_rect(Rect2(0.82, 0.06, 0.1, 0.22), 0.02), NbPainter.tone(metal, -0.4), 0.03, 0.8)
	# the topper and body
	var topper := PackedVector2Array()
	for i in 17:
		var a: float = PI + PI * float(i) / 16.0
		topper.append(Vector2(cos(a) * 0.86, -0.62 + sin(a) * 0.36))
	p.plate(topper, NbPainter.tone(col, 0.4), 0.08, 0.9)
	var body := NbPainter.cut_rect(Rect2(-0.9, -0.64, 1.76, 1.6), 0.08)
	p.plate(body, col, 0.14)
	hero_finish(p, body, col, key)
	for i in 7:
		var ba: float = PI + PI * (float(i) + 1.0) / 8.0
		var bq := Vector2(cos(ba) * 0.7, -0.64 + sin(ba) * 0.24)
		var lit: bool = (i + NbHash.index(key, 1, 2)) % 2 == 0
		if lit:
			p.glow(bq, 0.08, LEMON, 0.45)
		p.plate(NbPainter.oval(bq, Vector2(0.04, 0.04), 10), LEMON if lit else NbPainter.tone(LEMON, -1.6), 0.015, 0.6)
	# the reel windows
	var win := NbPainter.cut_rect(Rect2(-0.78, -0.48, 1.52, 0.8), 0.06)
	p.recess(win, NbPainter.tone(col, -0.8), 0.07)
	var jackpot: bool = NbHash.unit(key, 2) < 0.3
	for r in 3:
		var rx: float = -0.72 + 0.48 * float(r)
		var reel := NbPainter.cut_rect(Rect2(rx, -0.42, 0.44, 0.68), 0.02)
		var face: Color = NbMotifArt.BONE.lerp(col, NbMotifArt.BONE_TINT)
		p.fill1(reel, face)
		for i in 4:
			var bh: float = 0.05 + 0.03 * float(i)
			p.fill1(NbPainter.cut_rect(Rect2(rx, -0.42, 0.44, bh), 0.0), Color(NbPainter.SHADOW_HUE, 0.12))
			p.fill1(NbPainter.cut_rect(Rect2(rx, 0.26 - bh, 0.44, bh), 0.0), Color(NbPainter.SHADOW_HUE, 0.14))
		for j in 3:
			var kind: int = NbHash.index(key, 10 + r * 3 + j, 4)
			if j == 1 and jackpot:
				kind = 0
			_reel_symbol(p, kind, Vector2(rx + 0.22, -0.08 + 0.34 * float(j - 1)), 0.26, reel, col, col2)
		p.fill1(NbPainter.cut_rect(Rect2(rx + 0.03, -0.42, 0.06, 0.68), 0.0), Color(NbPainter.HOT, 0.25))
		p.stroke(PackedVector2Array([Vector2(rx + 0.44, -0.42), Vector2(rx + 0.44, 0.26)]), p.inner_w(2.0), ink)
	var pay := PackedVector2Array([Vector2(-0.8, -0.08), Vector2(0.76, -0.08)])
	p.stroke(pay, 0.06, Color(col2, 0.2))
	p.stroke(pay, 0.016, NbPainter.tone(col2, 1.4))
	for piece in NbPainter.inside(PackedVector2Array([Vector2(-0.6, -0.48), Vector2(-0.4, -0.48), Vector2(-0.7, 0.32), Vector2(-0.9, 0.32)]), win):
		p.fill1(piece, Color(NbPainter.HOT, 0.08))
	# the panel under the reels, the tray
	p.seam(PackedVector2Array([Vector2(-0.84, 0.44), Vector2(0.8, 0.44)]), col)
	for i in 3:
		var bc := Vector2(-0.4 + 0.26 * float(i), 0.54)
		p.plate(NbPainter.cut_rect(Rect2(bc.x - 0.08, bc.y - 0.04, 0.16, 0.08), 0.02), col2 if i == 1 else NbPainter.tone(col2, -1.2), 0.02, 0.6)
	var tray := NbPainter.cut_rect(Rect2(-0.5, 0.7, 1.0, 0.18), 0.04)
	p.recess(tray, metal, 0.05)
	if p.px_scale() > 40.0:
		for i in 4:
			p.plate(NbPainter.oval(Vector2(-0.3 + 0.16 * float(i) + NbHash.range_f(key, 40 + i, -0.03, 0.03), 0.82), Vector2(0.06, 0.025), 12), LEMON, 0.01, 0.5)
	for q in [Vector2(-0.82, -0.56), Vector2(0.78, -0.56), Vector2(-0.82, 0.88), Vector2(0.78, 0.88)]:
		p.bolt(q, 0.026, metal)
	p.stipple(body, 50 if not p.px_scale() > 96.0 else 180, 0.008, Color(ink, 0.35), key + 5)
	p.overspray(14, 1.0, 1.12, col, key)


## A noodle box: back flaps open, two chopsticks and a noodle mass in the dark mouth, the tapered front and side faces with fold
## seams and an invented wave seal in the accent, the front flap folded out, noodles over the lip, a wire handle and steam curls.
static func _noodle_box(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var metal: Color = NbPainter.tone(metal_of(col), 1.2)
	var tl := Vector2(-0.6, -0.26)
	var tr := Vector2(0.56, -0.26)
	var br := Vector2(0.4, 0.94)
	var bl := Vector2(-0.44, 0.94)
	var dep := Vector2(0.26, -0.14)
	# steam behind
	for i in 3:
		var sx: float = -0.3 + 0.3 * float(i) + NbHash.range_f(key, 1 + i, -0.05, 0.05)
		var curl := NbPainter.smooth_line(PackedVector2Array([Vector2(sx, -0.5), Vector2(sx + 0.1, -0.66), Vector2(sx - 0.06, -0.82), Vector2(sx + 0.08, -1.02)]), 2)
		p.stroke(curl, 0.1, Color(col2, 0.12))
		p.stroke(curl, 0.035, Color(NbPainter.tone(col2, 1.4), 0.6))
	# the back flaps
	var back_l := PackedVector2Array([tl + dep, tl + dep + Vector2(-0.12, -0.36), tl + dep + Vector2(0.5, -0.36), tl + dep + Vector2(0.56, 0.0)])
	var back_r := PackedVector2Array([tr + dep + Vector2(-0.56, 0.0), tr + dep + Vector2(-0.5, -0.34), tr + dep + Vector2(0.12, -0.34), tr + dep])
	p.plate(back_l, NbPainter.tone(col, -0.9), 0.05, 0.9)
	p.plate(back_r, NbPainter.tone(col, -0.6), 0.05, 0.9)
	# the mouth, the chopsticks and noodles inside
	var mouth := PackedVector2Array([tl, tr, tr + dep, tl + dep])
	p.contour(mouth)
	p.fill1(mouth, NbPainter.tone(col, -2.6))
	for i in 2:
		var c0 := Vector2(-0.06 + 0.12 * float(i), -0.2)
		var c1 := Vector2(0.62 + 0.14 * float(i), -1.04 + 0.04 * float(i))
		p.stroke(PackedVector2Array([c0, c1]), 0.07, ink)
		p.stroke(PackedVector2Array([c0, c1]), 0.045, NbPainter.tone(WOOD, 0.4 + 0.4 * float(i)))
		p.stroke(NbPainter.moved(PackedVector2Array([c0, c1]), NbPainter.LIGHT * 0.012), 0.012, NbPainter.tone(WOOD, 2.0))
	for i in (9 if p.px_scale() > 40.0 else 5):
		var nx: float = lerpf(-0.5, 0.56, float(i) / 8.0)
		var strand := NbPainter.smooth_line(PackedVector2Array([Vector2(nx, -0.24), Vector2(nx + 0.06, -0.32), Vector2(nx + 0.14, -0.28)]), 1)
		p.stroke(strand, 0.05, NbPainter.tone(NOODLE, -1.4))
		p.stroke(strand, 0.03, NOODLE)
	# the side and front faces
	var side_f := PackedVector2Array([tr, tr + dep, br + Vector2(0.18, -0.12), br])
	p.plate(side_f, NbPainter.tone(col, -1.1), 0.06, 0.9)
	var front := PackedVector2Array([tl, tr, br, bl])
	p.plate(front, NbPainter.tone(col, 0.5), 0.12)
	hero_finish(p, front, NbPainter.tone(col, 0.5), key)
	for i in 2:
		var fx: float = -0.2 + 0.4 * float(i)
		p.seam(PackedVector2Array([Vector2(fx * 1.1, -0.2), Vector2(fx * 0.8, 0.88)]), NbPainter.tone(col, 0.5))
	var seal_c := Vector2(-0.04, 0.32)
	var seal := NbPainter.oval(seal_c, Vector2(0.26, 0.26), 32)
	p.plate(seal, col2, 0.04, 0.8)
	p.stroke(NbPainter.oval(seal_c, Vector2(0.2, 0.2), 28), p.inner_w(1.4), NbPainter.tone(col2, -1.6), true)
	for i in 3:
		var wv := PackedVector2Array()
		for j in 9:
			var t: float = float(j) / 8.0
			wv.append(seal_c + Vector2(lerpf(-0.14, 0.14, t), -0.08 + 0.08 * float(i) + 0.025 * sin(t * TAU * 1.5)))
		p.stroke(wv, p.inner_w(2.2), NbPainter.tone(col2, -2.0))
	# the front flap folded out over the lip
	var flap := PackedVector2Array([tl, tr, tr + Vector2(0.1, -0.16), tl + Vector2(-0.1, -0.16)])
	p.plate(flap, NbPainter.tone(col, 0.9), 0.04, 0.9)
	for i in 2:
		var hang := NbPainter.smooth_line(PackedVector2Array([Vector2(-0.3 + 0.44 * float(i), -0.38), Vector2(-0.24 + 0.44 * float(i), -0.2), Vector2(-0.28 + 0.44 * float(i), -0.02), Vector2(-0.22 + 0.44 * float(i), 0.1)]), 2)
		p.stroke(hang, 0.06, NbPainter.tone(NOODLE, -1.6))
		p.stroke(hang, 0.035, NOODLE)
		p.stroke(NbPainter.moved(hang, NbPainter.LIGHT * 0.008), 0.01, NbPainter.HOT)
	# the wire handle
	var handle := PackedVector2Array()
	for i in 13:
		var ha: float = PI + PI * float(i) / 12.0
		handle.append(Vector2(-0.02, -0.3) + Vector2(cos(ha) * 0.66, sin(ha) * 0.48))
	p.stroke(handle, 0.04, ink)
	p.stroke(handle, 0.018, metal)
	for sx in [-1.0, 1.0]:
		p.bolt(Vector2(-0.02 + 0.66 * sx * 0.98, -0.28), 0.022, metal)
	p.stipple(front, 40 if not p.hero else 160, 0.008, Color(ink, 0.3), key + 5)
	p.overspray(14, 1.0, 1.12, col, key)
