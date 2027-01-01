extends NbMotifCategory
## NB1j: the "hacking" image category: a CRT terminal with its keyboard, a cloned keycard with a skimmer on its edge, a USB stick, a
## binary eye (an iris ringed with 0 / 1 glyphs and traces), a padlock snapped open, a signal badge, and the NB1h chip and circuit
## glyph (NbMotifSmall). Painted with NbPainter like the skull and robots: bevelled lit plates, recesses, seams, glow, grit; hero
## detail when `p.hero`.


func _init() -> void:
	id = &"hacking"
	display_name = "Hacking"
	words = ["BOTNET", "FIREWALL", "PORT SCAN", "ROOT ACCESS", "ZERO DAY", "BACKDOOR", "DEFRAG", "DECRYPT", "EXPLOIT", "LOCKDOWN",
		"PAYLOAD", "BRUTE FORCE", "RELAY", "SUDO"]
	add_type(&"terminal", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"keycard", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"binary_eye", Tier.HERO | Tier.MID)
	add_type(&"lock_break", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"usb", Tier.MID | Tier.SMALL)
	add_type(&"signal", Tier.MID | Tier.SMALL)
	add_type(&"chip", Tier.MID | Tier.SMALL)
	add_type(&"circuit", Tier.MID | Tier.SMALL)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id:
		&"terminal":
			_terminal(p, col, col2, key)
		&"keycard":
			_keycard(p, col, col2, key)
		&"binary_eye":
			_binary_eye(p, col, col2, key)
		&"lock_break":
			_lock_break(p, col, col2, key)
		&"usb":
			_usb(p, col, col2, key)
		&"signal":
			_signal(p, col, col2, key)
		&"chip":
			NbMotifSmall.chip(p, col, col2, key)
		_:
			NbMotifSmall.circuit(p, col, col2, key)


## A "0" or "1" glyph of height `h` centred at `c`, tilted by `a`.
static func _digit(p: NbPainter, c: Vector2, h: float, a: float, one: bool, ink_col: Color) -> void:
	if one:
		p.stroke(xf(PackedVector2Array([Vector2(-h * 0.18, -h * 0.32), Vector2(0.0, -h * 0.5), Vector2(0.0, h * 0.5)]), a, c), h * 0.16, ink_col)
	else:
		p.stroke(xf(NbPainter.oval(Vector2.ZERO, Vector2(h * 0.26, h * 0.46), 12), a, c), h * 0.15, ink_col, true)


## The CRT: a back housing, the case with vents, bolts and a power light, a curved screen (code lines, a prompt and a hot cursor,
## scanlines, glare), a neck and a keyboard slab with three rows of keys; a cable out of the back.
static func _terminal(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var cable := NbPainter.smooth_line(PackedVector2Array([Vector2(0.8, -0.2), Vector2(1.02, 0.1), Vector2(0.96, 0.5), Vector2(1.06, 0.72)]), 2)
	tube(p, cable, 0.06, NbPainter.tone(col2, -0.8))
	var back := NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.66, -0.98, 1.5, 1.1), 0.2), 1)
	p.plate(back, NbPainter.tone(col, -0.9), 0.1, 0.9)
	for i in 4:
		p.seam(PackedVector2Array([Vector2(0.4 + 0.08 * float(i), -0.9), Vector2(0.4 + 0.08 * float(i), -0.7)]), col)
	# the keyboard and the neck
	var kb := PackedVector2Array([Vector2(-0.84, 0.6), Vector2(0.84, 0.6), Vector2(1.0, 0.96), Vector2(-1.0, 0.96)])
	p.plate(kb, NbPainter.tone(metal, 0.2), 0.07, 0.8)
	hero_finish(p, kb, metal, key + 3)
	var cols_n: int = 11 if p.hero else 9
	for r in 3:
		var y0: float = 0.65 + 0.095 * float(r)
		var half: float = 0.8 + 0.05 * float(r)
		var kw: float = half * 2.0 / float(cols_n)
		for c in cols_n:
			var kx: float = -half + kw * float(c)
			var lit: bool = NbHash.unit(key, 200 + r * 16 + c) < 0.08
			p.plate(NbPainter.cut_rect(Rect2(kx + kw * 0.1, y0, kw * 0.8, 0.07), 0.012), col2 if lit else NbPainter.tone(metal, 1.1), 0.018, 0.4)
	p.plate(NbPainter.cut_rect(Rect2(-0.22, 0.42, 0.44, 0.2), 0.04), NbPainter.tone(metal, -0.3), 0.05, 0.8)
	# the case and screen
	var case := NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.92, -0.84, 1.72, 1.34), 0.16), 1)
	p.plate(case, col, 0.18)
	hero_finish(p, case, col, key)
	var scr := NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.76, -0.68, 1.34, 0.98), 0.18), 2)
	p.recess(NbPainter.offset(scr, 0.05)[0], NbPainter.tone(col, -1.0), 0.05)
	p.fill1(scr, NbPainter.tone(col2, -2.9))
	var inner: PackedVector2Array = NbPainter.offset(scr, -0.06)[0]
	p.glow_poly(NbPainter.offset(scr, -0.2)[0], 0.14, col2, 0.16)
	var lines: int = 8 if p.hero else 5
	var lh: float = 0.68 / float(lines + 1)
	for i in lines:
		var x: float = -0.62 + (0.08 if i % 3 == 1 else 0.0)
		var y: float = -0.58 + lh * float(i)
		var words_n: int = 1 + NbHash.index(key, 140 + i, 3)
		for w in words_n:
			var ww: float = NbHash.range_f(key, 150 + i * 4 + w, 0.1, 0.34)
			if x + ww > 0.5:
				break
			for piece in NbPainter.inside(NbPainter.cut_rect(Rect2(x, y, ww, lh * 0.5), 0.0), inner):
				p.fill1(piece, Color(col2, 0.85 if w == 0 else 0.6))
			x += ww + 0.06
	var py: float = -0.58 + lh * float(lines)
	p.stroke(PackedVector2Array([Vector2(-0.62, py), Vector2(-0.56, py + lh * 0.25), Vector2(-0.62, py + lh * 0.5)]), p.inner_w(2.0), NbPainter.tone(col2, 1.0))
	p.fill1(NbPainter.cut_rect(Rect2(-0.5, py, 0.06, lh * 0.55), 0.0), NbPainter.tone(col2, 2.2))
	p.glow(Vector2(-0.47, py + lh * 0.3), 0.06, col2, 0.5)
	var gap: float = 0.035 if p.hero else 0.06
	var sy: float = -0.68
	while sy < 0.3:
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(-0.8, sy), Vector2(0.62, sy)]), scr):
			p.stroke(piece, p.inner_w(0.5), Color(ink, 0.3))
		sy += gap
	for piece in NbPainter.inside(NbPainter.oval(Vector2(-0.42, -0.5), Vector2(0.3, 0.1), 16, -0.35), scr):
		p.fill1(piece, Color(NbPainter.HOT, 0.22))
	for piece in NbPainter.inside(PackedVector2Array([Vector2(0.1, -0.7), Vector2(0.24, -0.7), Vector2(-0.3, 0.32), Vector2(-0.44, 0.32)]), scr):
		p.fill1(piece, Color(NbPainter.HOT, 0.06))
	# vents, bolts, the power light
	for i in 5:
		var y2: float = -0.56 + 0.09 * float(i)
		p.recess(NbPainter.cut_rect(Rect2(0.64, y2, 0.1, 0.04), 0.01), col, 0.012)
	for q in [Vector2(-0.84, -0.76), Vector2(0.72, -0.76), Vector2(-0.84, 0.42), Vector2(0.72, 0.42)]:
		p.bolt(q, 0.03, metal)
	p.glow(Vector2(0.69, 0.3), 0.08, col2, 0.6)
	p.disc(Vector2(0.69, 0.3), 0.03, NbPainter.tone(col2, 1.6))
	p.stipple(case, 60 if not p.hero else 200, 0.008, Color(ink, 0.35), key + 5)
	p.overspray(20, 1.0, 1.12, col, key)


## A keycard, tilted: rounded card, magnetic stripe, gold contact pad, hologram square, ID bars and a barcode, a punched slot, and a
## skimmer clipped to its edge (dark box, light, a wire with a glowing trace).
static func _keycard(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var a: float = -0.32 + NbHash.range_f(key, 1, -0.08, 0.08)
	var card: PackedVector2Array = xf(NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.86, -0.54, 1.72, 1.08), 0.16), 2), a)
	var wire := NbPainter.smooth_line(xf(PackedVector2Array([Vector2(-0.9, 0.36), Vector2(-1.06, 0.6), Vector2(-0.88, 0.9), Vector2(-0.6, 1.0)]), a), 2)
	tube(p, wire, 0.045, NbPainter.tone(col2, -0.8))
	p.plate(card, col, 0.14)
	hero_finish(p, card, col, key)
	var stripe := NbPainter.inside(xf(PackedVector2Array([Vector2(-1.0, -0.4), Vector2(1.0, -0.4), Vector2(1.0, -0.22), Vector2(-1.0, -0.22)]), a), card)
	for piece in stripe:
		p.fill1(piece, NbPainter.tone(ink, 0.6))
		p.fill(NbPainter.band(piece, Vector2(0.0, 0.03).rotated(a)), Color(NbPainter.HOT, 0.12))
	# the contact pad
	var pad := xf(NbPainter.cut_rect(Rect2(-0.66, -0.12, 0.34, 0.28), 0.05), a)
	var gold := NbPalette.H_D9B35A
	p.plate(pad, gold, 0.05, 0.7)
	for seg in [[Vector2(-0.49, -0.12), Vector2(-0.49, 0.16)], [Vector2(-0.66, 0.02), Vector2(-0.32, 0.02)], [Vector2(-0.58, -0.12), Vector2(-0.58, 0.02)], [Vector2(-0.4, 0.02), Vector2(-0.4, 0.16)]]:
		p.stroke(xf(PackedVector2Array(seg), a), p.inner_w(1.0), NbPainter.tone(gold, -2.0))
	# the hologram: stacked tone bands of the accent with a glint
	var holo := xf(NbPainter.cut_rect(Rect2(0.38, -0.14, 0.34, 0.3), 0.04), a)
	p.plate(holo, NbPainter.tone(col2, -0.4), 0.04, 0.6)
	for i in 4:
		for piece in NbPainter.inside(xf(PackedVector2Array([Vector2(0.38, -0.14 + 0.075 * float(i)), Vector2(0.72, -0.2 + 0.075 * float(i)), Vector2(0.72, -0.16 + 0.075 * float(i)), Vector2(0.38, -0.1 + 0.075 * float(i))]), a), holo):
			p.fill1(piece, Color(NbPainter.tone(col2, 1.6 - 0.6 * float(i)), 0.7))
	p.glow(Vector2(0.48, -0.06).rotated(a), 0.08, NbPainter.HOT, 0.4)
	# ID bars, barcode, punched slot
	for i in 3:
		var w: float = NbHash.range_f(key, 10 + i, 0.3, 0.62)
		p.fill1(xf(NbPainter.cut_rect(Rect2(-0.2, -0.1 + 0.11 * float(i), w * (1.0 if i == 0 else 0.7), 0.05), 0.01), a), Color(ink, 0.75 if i == 0 else 0.5))
	var bx: float = -0.66
	while bx < 0.66:
		var bw: float = 0.012 + 0.02 * NbHash.unit(key, 40 + int(bx * 100.0))
		p.fill1(xf(NbPainter.cut_rect(Rect2(bx, 0.26, bw, 0.16), 0.0), a), Color(ink, 0.85))
		bx += bw + 0.02 + 0.015 * NbHash.unit(key, 70 + int(bx * 100.0))
	p.recess(xf(NbPainter.smooth(NbPainter.cut_rect(Rect2(0.56, -0.48, 0.2, 0.07), 0.03), 1), a), col, 0.02)
	# the skimmer on the left edge
	var sk := xf(NbPainter.cut_rect(Rect2(-1.02, -0.08, 0.3, 0.5), 0.05), a)
	p.plate(sk, NbPainter.tone(metal_of(col), -0.6), 0.07, 0.9)
	for i in 3:
		p.seam(xf(PackedVector2Array([Vector2(-0.98, 0.04 + 0.1 * float(i)), Vector2(-0.78, 0.04 + 0.1 * float(i))]), a), metal_of(col))
	var led: Vector2 = Vector2(-0.87, -0.02).rotated(a)
	p.glow(led, 0.08, col2, 0.6)
	p.disc(led, 0.026, NbPainter.tone(col2, 1.8))
	var region: PackedVector2Array = NbPainter.offset(card, -0.06)[0]
	p.trace(region, Vector2(-0.74, 0.3).rotated(a), a, 0.5, col2, key * 7 + 1, 0.8 if p.hero else 1.0)
	p.overspray(16, 1.0, 1.12, col, key)


## The binary eye: armoured upper and lower lids, a dark glass eyeball, a ring (two on the hero) of 0 / 1 glyphs around a lit iris
## with aperture blades, the pupil and glints; circuit traces run out from both corners to pads.
static func _binary_eye(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var almond := PackedVector2Array()
	for i in 25:
		var t: float = float(i) / 24.0
		almond.append(Vector2(lerpf(-0.98, 0.98, t), -0.62 * pow(sin(t * PI), 0.8)))
	for i in range(23, 0, -1):
		var t2: float = float(i) / 24.0
		almond.append(Vector2(lerpf(-0.98, 0.98, t2), 0.52 * pow(sin(t2 * PI), 0.8)))
	# corner traces under everything
	var wide := PackedVector2Array([Vector2(-1.1, -1.1), Vector2(1.1, -1.1), Vector2(1.1, 1.1), Vector2(-1.1, 1.1)])
	for i in 4:
		var sx: float = -1.0 if i % 2 == 0 else 1.0
		p.trace(wide, Vector2(0.86 * sx, (-0.06 if i < 2 else 0.06)), (PI if sx < 0.0 else 0.0) + NbHash.range_f(key, 10 + i, -0.7, 0.7), 0.45, col2, key * 3 + i, 0.7 if p.hero else 1.0)
	p.plate(almond, col, 0.16)
	hero_finish(p, almond, col, key)
	var ball: PackedVector2Array = NbPainter.offset(almond, -0.13)[0]
	p.recess(ball, metal, 0.06)
	p.fill1(NbPainter.offset(ball, -0.03)[0], NbPainter.tone(col2, -3.0))
	var c := Vector2(NbHash.range_f(key, 3, -0.08, 0.08), 0.0)
	var ring_r: float = 0.4
	var rings: int = 2 if p.hero else 1
	for ri in rings:
		var rr: float = ring_r - 0.1 * float(ri)
		var n: int = 18 - 4 * ri
		for i in n:
			var a: float = TAU * float(i) / float(n) + 0.1 * float(ri)
			var q: Vector2 = c + Vector2(cos(a), sin(a)) * rr
			if not Geometry2D.is_point_in_polygon(q, ball):
				continue
			_digit(p, q, 0.09 - 0.015 * float(ri), a + PI * 0.5, NbHash.unit(key, 30 + ri * 40 + i) < 0.5, Color(col2, 0.85 - 0.25 * float(ri)))
	var ir: float = 0.22 if p.hero else 0.27
	p.glow(c, ir * 1.5, col2, 0.4)
	for piece in NbPainter.inside(NbPainter.oval(c, Vector2(ir, ir), 30), ball):
		p.fill1(piece, NbPainter.tone(col2, -0.6))
	var blades: int = 7
	for i in blades:
		var a2: float = TAU * float(i) / float(blades) + NbHash.range_f(key, 5, 0.0, 0.8)
		var tri := PackedVector2Array([c + Vector2(cos(a2), sin(a2)) * ir * 0.95, c + Vector2(cos(a2 + 0.9), sin(a2 + 0.9)) * ir * 0.95, c + Vector2(cos(a2 + 0.5), sin(a2 + 0.5)) * ir * 0.38])
		p.fill1(tri, NbPainter.tone(col2, 0.3 - 0.25 * float(i % 3)))
		p.stroke(PackedVector2Array([tri[0], tri[2]]), p.inner_w(0.7), Color(ink, 0.7))
	p.stroke(NbPainter.oval(c, Vector2(ir, ir), 30), p.inner_w(1.4), ink, true)
	p.disc(c, ir * 0.36, ink)
	p.disc(c, ir * 0.18, Color(col2, 0.6))
	p.disc(c + Vector2(-ir * 0.4, -ir * 0.45), ir * 0.16, NbPainter.HOT)
	p.disc(c + Vector2(ir * 0.35, ir * 0.3), ir * 0.07, Color(NbPainter.HOT, 0.7))
	# lid armour: a heavy upper lid plate with seams and bolts, a thin lower one
	var upper := PackedVector2Array()
	for i in 21:
		var t3: float = float(i) / 20.0
		upper.append(Vector2(lerpf(-1.0, 1.0, t3), -0.64 * pow(sin(t3 * PI), 0.8)))
	for i in range(19, 0, -1):
		var t4: float = float(i) / 20.0
		upper.append(Vector2(lerpf(-1.0, 1.0, t4), -0.4 * pow(sin(t4 * PI), 0.9)))
	p.plate(upper, NbPainter.tone(col, -0.3), 0.08, 0.9)
	for i in 3:
		var x: float = -0.4 + 0.4 * float(i)
		p.seam(PackedVector2Array([Vector2(x, -0.58 * pow(sin((x + 1.0) * 0.5 * PI), 0.8) - 0.02), Vector2(x, -0.42 * pow(sin((x + 1.0) * 0.5 * PI), 0.9) + 0.02)]), col)
	for sx in [-1.0, 1.0]:
		p.bolt(Vector2(0.62 * sx, -0.38), 0.03, metal)
	p.overspray(18, 1.0, 1.12, col, key)


## A padlock snapped open: the shackle broken at the top right (jagged ends lifted, a spark of the accent between), a body with a
## keyhole plate, seams, bolts and cracks, and a glitch slice shifted across it.
static func _lock_break(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = NbPainter.tone(metal_of(col), 1.0)
	var lift := Vector2(-0.12, -0.2)
	var left := PackedVector2Array()
	for i in 13:
		var a: float = PI + PI * 0.55 * float(i) / 12.0
		left.append(Vector2(cos(a) * 0.42, -0.12 + sin(a) * 0.66) + (lift * float(i) / 12.0))
	var right := PackedVector2Array()
	for i in 5:
		var a2: float = TAU - PI * 0.24 * float(4 - i) / 4.0
		right.append(Vector2(cos(a2) * 0.42, -0.12 + sin(a2) * 0.66))
	right.append(Vector2(0.42, 0.1))
	left.insert(0, Vector2(-0.42, 0.1))
	for sh in [left, right]:
		tube(p, sh, 0.15, metal)
	# jagged ends and the spark
	var e1: Vector2 = left[left.size() - 1]
	var e2: Vector2 = right[0]
	for e in [e1, e2]:
		p.fill1(PackedVector2Array([e + Vector2(-0.08, -0.03), e + Vector2(-0.02, -0.1), e + Vector2(0.03, -0.02), e + Vector2(0.09, -0.08), e + Vector2(0.06, 0.06), e + Vector2(-0.06, 0.06)]), NbPainter.tone(metal, -1.4))
	var mid: Vector2 = (e1 + e2) * 0.5
	p.glow(mid, 0.26, col2, 0.45)
	var star := PackedVector2Array()
	for i in 16:
		var a3: float = TAU * float(i) / 16.0
		star.append(mid + Vector2(cos(a3), sin(a3)) * (0.2 if i % 2 == 0 else 0.06) * (1.0 if i % 4 == 0 else 0.7))
	p.plate(star, NbPainter.tone(col2, 1.2), 0.02, 0.5)
	for i in 5:
		var a4: float = NbHash.range_f(key, 20 + i, -PI, 0.0)
		var q: Vector2 = mid + Vector2(cos(a4), sin(a4)) * NbHash.range_f(key, 30 + i, 0.24, 0.4)
		p.stroke(PackedVector2Array([q, q + Vector2(cos(a4), sin(a4)) * 0.08]), p.inner_w(1.6), NbPainter.tone(col2, 1.6))
	# the body
	var body := NbPainter.cut_rect(Rect2(-0.7, -0.02, 1.4, 0.98), 0.14)
	p.plate(body, col, 0.2)
	hero_finish(p, body, col, key)
	p.seam(PackedVector2Array([Vector2(-0.6, 0.12), Vector2(0.6, 0.12)]), col)
	p.seam(PackedVector2Array([Vector2(-0.6, 0.84), Vector2(0.6, 0.84)]), col)
	p.plate(NbPainter.oval(Vector2(0.0, 0.46), Vector2(0.22, 0.27), 24), NbPainter.tone(metal, 0.3), 0.06, 0.7)
	var hole := NbPainter.sym(PackedVector2Array([Vector2(0.0, 0.28), Vector2(0.09, 0.31), Vector2(0.11, 0.42), Vector2(0.05, 0.47), Vector2(0.09, 0.64), Vector2(0.0, 0.64)]))
	p.recess(hole, col, 0.04)
	p.glow(Vector2(0.0, 0.5), 0.1, col2, 0.45)
	for sx in [-1.0, 1.0]:
		for y in [0.06, 0.9]:
			p.bolt(Vector2(0.58 * sx, y), 0.035, metal)
	p.cracks(body, Vector2(0.3, 0.0), PI * 0.5 + 0.4, 0.6, col, key * 3 + 1, 4 if p.hero else 3, 0.6 if p.hero else 1.0)
	# the glitch slice: a band of the body shifted right, edged in the accent
	var y0: float = NbHash.range_f(key, 40, 0.22, 0.6)
	var slice := NbPainter.inside(PackedVector2Array([Vector2(-1.0, y0), Vector2(1.0, y0), Vector2(1.0, y0 + 0.07), Vector2(-1.0, y0 + 0.07)]), body)
	for piece in slice:
		var moved: PackedVector2Array = NbPainter.moved(piece, Vector2(0.09, 0.0))
		p.fill1(moved, NbPainter.tone(col, 0.6))
		p.stroke(moved, p.inner_w(1.0), col2, true)
	p.overspray(14, 1.0, 1.12, col, key)


## A USB stick, tilted: a metal plug with two square windows, a body with grip ribs and a status light, a hazard-striped label and a
## lanyard ring.
static func _usb(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = 0.5 + NbHash.range_f(key, 1, -0.1, 0.1)
	var metal: Color = NbPainter.tone(metal_of(col), 1.4)
	var plug := xf(NbPainter.cut_rect(Rect2(-0.26, -1.0, 0.52, 0.5), 0.03), a)
	p.plate(plug, metal, 0.08, 0.8)
	for sx in [-1.0, 1.0]:
		p.recess(xf(NbPainter.cut_rect(Rect2(0.07 * sx - 0.05, -0.86, 0.1, 0.1), 0.0), a), metal, 0.025)
	p.seam(xf(PackedVector2Array([Vector2(-0.26, -0.6), Vector2(0.26, -0.6)]), a), metal)
	var ring := xf(NbPainter.oval(Vector2(0.0, 0.86), Vector2(0.16, 0.16), 20), a)
	p.stroke(ring, 0.07, NbPainter.INK, true)
	p.stroke(ring, 0.035, NbPainter.tone(metal, 0.4), true)
	var body := xf(NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.36, -0.54, 0.72, 1.36), 0.14), 2), a)
	p.plate(body, col, 0.16)
	hero_finish(p, body, col, key)
	for i in 5:
		var y: float = -0.42 + 0.07 * float(i)
		p.seam(xf(PackedVector2Array([Vector2(-0.28, y), Vector2(0.28, y)]), a), col)
	var label := xf(NbPainter.cut_rect(Rect2(-0.26, 0.0, 0.52, 0.46), 0.04), a)
	p.plate(label, NbPainter.tone(col2, -1.6), 0.03, 0.6)
	for i in 5:
		var x: float = -0.4 + 0.16 * float(i)
		for piece in NbPainter.inside(xf(PackedVector2Array([Vector2(x, 0.3), Vector2(x + 0.08, 0.3), Vector2(x + 0.2, 0.44), Vector2(x + 0.12, 0.44)]), a), label):
			p.fill1(piece, NbPainter.tone(col2, 0.8))
	p.fill1(xf(NbPainter.cut_rect(Rect2(-0.18, 0.06, 0.36, 0.06), 0.0), a), Color(NbPainter.INK, 0.7))
	p.fill1(xf(NbPainter.cut_rect(Rect2(-0.18, 0.15, 0.22, 0.04), 0.0), a), Color(NbPainter.INK, 0.5))
	var led: Vector2 = Vector2(0.0, 0.64).rotated(a)
	p.glow(led, 0.1, col2, 0.6)
	p.disc(led, 0.035, NbPainter.tone(col2, 1.8))
	p.overspray(12, 1.0, 1.12, col, key)


## A signal badge: a hexagonal die-cut plate with bolts, three recessed arcs and a dot glowing in the accent, one arc broken by a
## glitch notch.
static func _signal(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var hex: PackedVector2Array = NbPainter.oval(Vector2.ZERO, Vector2(0.96, 0.96), 6, PI / 6.0)
	p.plate(hex, col, 0.16)
	hero_finish(p, hex, col, key)
	var inner: PackedVector2Array = NbPainter.oval(Vector2.ZERO, Vector2(0.78, 0.78), 6, PI / 6.0)
	p.recess(inner, NbPainter.tone(col, -1.2), 0.05)
	var base := Vector2(0.0, 0.42)
	var broken: int = NbHash.index(key, 3, 3)
	for i in 3:
		var r: float = 0.24 + 0.2 * float(i)
		var arc := PackedVector2Array()
		for q in 13:
			var a: float = deg_to_rad(-135.0 + 90.0 * float(q) / 12.0)
			if i == broken and q >= 7 and q <= 8:
				continue
			arc.append(base + Vector2(cos(a), sin(a)) * r)
		p.stroke(arc, 0.14, Color(col2, 0.18))
		p.stroke(arc, 0.09, NbPainter.INK)
		p.stroke(arc, 0.055, NbPainter.tone(col2, 0.4 - 0.35 * float(i)))
		p.stroke(NbPainter.moved(arc, NbPainter.LIGHT * 0.012), 0.015, NbPainter.tone(col2, 2.0))
	p.glow(base, 0.14, col2, 0.5)
	p.plate(NbPainter.oval(base, Vector2(0.075, 0.075), 16), col2, 0.03, 0.7)
	for q in hex:
		p.bolt(q * 0.84, 0.035, metal)
	p.overspray(12, 1.0, 1.12, col, key)
