extends NbMotifCategory
## NB1k-c: the "corporate" image category (corporate dystopia; only the game's own invented megacorps HALCYON, MERIDIAN, ORBITAL
## and SOLACE, never a real company mark): an arcology tower, a CCTV camera on its bracket, a barcoded ID badge, a security drone eye,
## a crashing stock arrow, the four invented corp seals and a credit chip. No people, no red (the accent lights everything that glows).

## The gold of contacts and seal rims.
const GOLD := NbPalette.H_D9B35A
## The four invented corp seals (`corp_seal` picks one by key).
const SEALS := 4


func _init() -> void:
	id = &"corporate"
	display_name = "Corporate"
	words = ["HALCYON", "MERIDIAN", "ORBITAL", "SOLACE", "CONFORM", "COMPLY", "CONSUME", "QUOTA", "PROPERTY OF", "NO EXIT",
		"OVERTIME", "AUDIT"]
	add_type(&"tower", Tier.HERO | Tier.MID, false)
	add_type(&"drone_eye", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"corp_seal", Tier.HERO | Tier.MID)
	add_type(&"cctv", Tier.MID | Tier.SMALL)
	add_type(&"barcode_badge", Tier.MID | Tier.SMALL)
	add_type(&"stock_arrow", Tier.MID | Tier.SMALL)
	add_type(&"credit_chip", Tier.MID | Tier.SMALL)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id:
		&"tower":
			_tower(p, col, col2, key)
		&"drone_eye":
			_drone_eye(p, col, col2, key)
		&"corp_seal":
			_corp_seal(p, col, col2, key)
		&"cctv":
			_cctv(p, col, col2, key)
		&"barcode_badge":
			_barcode_badge(p, col, col2, key)
		&"stock_arrow":
			_stock_arrow(p, col, col2, key)
		_:
			_credit_chip(p, col, col2, key)


## An arcology tower seen on its corner: low wings with antennas behind, a stepped main tower (a lit face and a shadow face split
## by the corner edge), a grid of windows (some lit in the accent, more on the hero), ribs, a crown with a logo disc and a spire
## with a beacon, a plinth.
static func _tower(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	p.glow(Vector2(0.0, -0.55), 0.6, col2, 0.14)
	# the wings behind
	var wing_l := NbPainter.cut_rect(Rect2(-0.86, 0.02, 0.5, 0.96), 0.06)
	var wing_r := NbPainter.cut_rect(Rect2(0.36, 0.22, 0.5, 0.76), 0.06)
	for w in [wing_l, wing_r]:
		p.plate(w, NbPainter.tone(col, -1.2), 0.06, 0.8)
		hero_finish(p, w, NbPainter.tone(col, -1.2), key + 7)
	for wi in 2:
		var r: Rect2 = Rect2(-0.82, 0.08, 0.42, 0.86) if wi == 0 else Rect2(0.4, 0.28, 0.42, 0.66)
		var gy: float = r.position.y + 0.04
		var row: int = 0
		while gy < r.end.y - 0.06:
			p.fill1(NbPainter.cut_rect(Rect2(r.position.x + 0.02, gy, r.size.x - 0.04, 0.035), 0.0), Color(NbPainter.tone(col, -2.4), 0.9))
			if NbHash.unit(key, 300 + wi * 40 + row) < 0.35:
				var lx: float = r.position.x + NbHash.range_f(key, 340 + wi * 40 + row, 0.04, r.size.x - 0.18)
				p.fill1(NbPainter.cut_rect(Rect2(lx, gy, 0.14, 0.035), 0.0), Color(col2, 0.7))
			gy += 0.1 if p.hero else 0.14
			row += 1
	tube(p, PackedVector2Array([Vector2(-0.7, 0.02), Vector2(-0.7, -0.26)]), 0.025, metal)
	p.glow(Vector2(-0.7, -0.28), 0.06, col2, 0.6)
	tube(p, PackedVector2Array([Vector2(0.72, 0.22), Vector2(0.72, 0.02)]), 0.025, metal)
	# the main tower
	var body := PackedVector2Array([Vector2(-0.22, -0.7), Vector2(0.22, -0.7), Vector2(0.22, -0.48), Vector2(0.3, -0.48),
		Vector2(0.3, -0.1), Vector2(0.4, -0.1), Vector2(0.4, 0.98), Vector2(-0.4, 0.98), Vector2(-0.4, -0.1), Vector2(-0.3, -0.1),
		Vector2(-0.3, -0.48), Vector2(-0.22, -0.48)])
	p.plate(body, col, 0.1)
	hero_finish(p, body, col, key)
	var corner_x: float = 0.06 + NbHash.range_f(key, 1, -0.03, 0.03)
	for piece in NbPainter.inside(PackedVector2Array([Vector2(corner_x, -0.8), Vector2(0.5, -0.8), Vector2(0.5, 1.0), Vector2(corner_x, 1.0)]), body):
		p.fill1(piece, Color(NbPainter.tone(col, -1.6), 0.55))
	var inner: PackedVector2Array = NbPainter.offset(body, -0.05)[0]
	var step_x: float = 0.07 if p.hero else 0.1
	var step_y: float = 0.06 if p.hero else 0.09
	var ww: float = step_x * 0.62
	var wh: float = step_y * 0.55
	var gy2: float = -0.64
	var ri: int = 0
	while gy2 < 0.9:
		var gx: float = -0.36
		var ci: int = 0
		while gx < 0.36:
			var a0 := Vector2(gx, gy2)
			var a1 := Vector2(gx + ww, gy2 + wh)
			if Geometry2D.is_point_in_polygon(a0, inner) and Geometry2D.is_point_in_polygon(a1, inner):
				var shadow_side: bool = gx + ww * 0.5 > corner_x
				var lit: bool = NbHash.unit(key, 500 + ri * 23 + ci) < (0.3 if p.hero else 0.22)
				var wr := NbPainter.cut_rect(Rect2(a0, a1 - a0), 0.0)
				if lit:
					p.fill1(wr, Color(col2, 0.7 if shadow_side else 0.95))
					p.fill1(NbPainter.cut_rect(Rect2(a0, Vector2(ww, wh * 0.35)), 0.0), Color(NbPainter.HOT, 0.35))
				else:
					p.fill1(wr, Color(NbPainter.tone(col, -2.6 if shadow_side else -2.0), 0.92))
			gx += step_x
			ci += 1
		gy2 += step_y
		ri += 1
	p.stroke(PackedVector2Array([Vector2(corner_x, -0.7), Vector2(corner_x, 0.98)]), p.inner_w(1.4), ink)
	p.stroke(PackedVector2Array([Vector2(corner_x - 0.02, -0.7), Vector2(corner_x - 0.02, 0.98)]), p.inner_w(1.0), Color(NbPainter.tone(col, 1.8), 0.6))
	for y in [-0.48, -0.1, 0.4]:
		p.seam(PackedVector2Array([Vector2(-0.4, y), Vector2(0.4, y)]), col)
	# a glass sheen down the lit face
	for piece in NbPainter.inside(PackedVector2Array([Vector2(-0.3, -0.7), Vector2(-0.18, -0.7), Vector2(-0.34, 0.98), Vector2(-0.4, 0.98)]), body):
		p.fill1(piece, Color(NbPainter.HOT, 0.1))
	# crown, logo and spire
	var crown := PackedVector2Array([Vector2(-0.24, -0.68), Vector2(-0.12, -0.86), Vector2(0.12, -0.86), Vector2(0.24, -0.68)])
	p.plate(crown, NbPainter.tone(metal, 0.6), 0.05, 0.9)
	var spire := PackedVector2Array([Vector2(0.0, -0.86), Vector2(0.0, -1.06)])
	p.stroke(spire, 0.045, ink)
	p.stroke(spire, 0.022, NbPainter.tone(metal, 1.2))
	p.glow(Vector2(0.0, -1.06), 0.09, col2, 0.8)
	p.disc(Vector2(0.0, -1.06), 0.022, NbPainter.HOT)
	var logo_c := Vector2(-0.06, -0.58)
	p.glow(logo_c, 0.14, col2, 0.4)
	p.plate(NbPainter.oval(logo_c, Vector2(0.08, 0.08), 20), NbPainter.tone(col2, -0.6), 0.025, 0.7)
	p.stroke(NbPainter.oval(logo_c, Vector2(0.045, 0.045), 16), p.inner_w(1.4), NbPainter.tone(col2, 1.8), true)
	# plinth
	var plinth := NbPainter.cut_rect(Rect2(-0.98, 0.92, 1.96, 0.14), 0.04)
	p.plate(plinth, metal, 0.05, 0.9)
	for x in [-0.8, -0.5, 0.5, 0.8]:
		p.bolt(Vector2(x, 0.99), 0.022, metal)
	p.stipple(body, 60 if not p.hero else 220, 0.007, Color(ink, 0.3), key + 5)
	p.overspray(14, 1.0, 1.12, col, key)


## A security drone eye: a floating orb with an equator band and side fins, a big lens with iris rings and aperture blades glowing in
## the accent, a short antenna, panel seams on the hero, and a faint scan cone under it (not at the small size).
static func _drone_eye(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var small: bool = p.px_scale() < 40.0
	var c := Vector2(0.0, -0.1)
	if not small:
		var cone := PackedVector2Array([c + Vector2(-0.12, 0.3), c + Vector2(0.12, 0.3), Vector2(0.62, 1.06), Vector2(-0.62, 1.06)])
		p.fill1(cone, Color(col2, 0.12))
		for i in 4:
			var y: float = 0.5 + 0.15 * float(i)
			var hw: float = lerpf(0.2, 0.6, (y - 0.2) / 0.86)
			p.stroke(PackedVector2Array([Vector2(-hw, y), Vector2(hw, y)]), p.inner_w(0.8), Color(col2, 0.35))
	# fins
	for sx in [-1.0, 1.0]:
		var fin := PackedVector2Array([Vector2(0.6 * sx, -0.26), Vector2(1.02 * sx, -0.42), Vector2(1.06 * sx, -0.32), Vector2(0.66 * sx, 0.04)])
		p.plate(fin, NbPainter.tone(metal, 0.3), 0.04, 0.9)
		p.glow(Vector2(1.0 * sx, -0.36), 0.05, col2, 0.6)
	# antenna
	tube(p, PackedVector2Array([Vector2(0.28, -0.72), Vector2(0.42, -0.98)]), 0.03, metal)
	p.disc(Vector2(0.42, -0.99), 0.035, ink)
	p.disc(Vector2(0.42, -0.99), 0.022, NbPainter.tone(col2, 1.2))
	var orb := NbPainter.oval(c, Vector2(0.7, 0.7), 48)
	p.plate(orb, col, 0.16)
	hero_finish(p, orb, col, key)
	for piece in NbPainter.inside(NbPainter.oval(c + Vector2(0.18, 0.2), Vector2(0.66, 0.6), 40), orb):
		p.fill1(piece, Color(NbPainter.tone(col, -1.8), 0.25))
	if p.hero:
		p.panel_seams(orb, col, metal, key + 41, 4)
	# equator band
	var band := PackedVector2Array()
	for i in 25:
		var t: float = float(i) / 24.0
		band.append(c + Vector2(lerpf(-0.7, 0.7, t), 0.08 + 0.12 * sin(t * PI)))
	for i in range(24, -1, -1):
		var t2: float = float(i) / 24.0
		band.append(c + Vector2(lerpf(-0.7, 0.7, t2) * 0.98, 0.2 + 0.14 * sin(t2 * PI)))
	for piece in NbPainter.inside(band, orb):
		p.plate(piece, NbPainter.tone(metal, 0.4), 0.03, 0.6)
	for i in 5:
		var x: float = -0.48 + 0.24 * float(i)
		p.bolt(c + Vector2(x, 0.2 + 0.13 * sin((x + 0.7) / 1.4 * PI)), 0.022, metal)
	# lens
	var lc: Vector2 = c + Vector2(NbHash.range_f(key, 2, -0.06, 0.06), -0.12)
	var lr: float = 0.34
	p.plate(NbPainter.oval(lc, Vector2(lr + 0.06, lr + 0.06), 36), NbPainter.tone(metal, -0.4), 0.05, 0.9)
	var glass := NbPainter.oval(lc, Vector2(lr, lr), 36)
	p.recess(glass, metal, 0.04)
	p.fill1(NbPainter.oval(lc, Vector2(lr - 0.03, lr - 0.03), 36), NbPainter.tone(col2, -2.8))
	p.glow(lc, lr * 0.9, col2, 0.45)
	var rings: int = 3 if p.hero else (2 if not small else 1)
	for i in rings:
		var rr: float = lr * (0.8 - 0.16 * float(i))
		p.stroke(NbPainter.oval(lc, Vector2(rr, rr), 30), p.inner_w(1.2), Color(col2, 0.8 - 0.15 * float(i)), true)
	var ir: float = lr * 0.42
	p.fill1(NbPainter.oval(lc, Vector2(ir, ir), 24), NbPainter.tone(col2, -0.2))
	for i in 6:
		var a: float = TAU * float(i) / 6.0 + NbHash.range_f(key, 3, 0.0, 1.0)
		var tri := PackedVector2Array([lc + Vector2.from_angle(a) * ir, lc + Vector2.from_angle(a + 1.0) * ir, lc + Vector2.from_angle(a + 0.55) * ir * 0.45])
		p.fill1(tri, Color(NbPainter.tone(col2, -1.6), 0.8))
		p.stroke(PackedVector2Array([tri[0], tri[2]]), p.inner_w(0.8), ink)
	p.disc(lc, ir * 0.4, ink)
	p.glow(lc, ir * 0.5, NbPainter.tone(col2, 1.6), 0.6)
	p.disc(lc + Vector2(-0.12, -0.13), 0.05, Color(NbPainter.HOT, 0.85))
	p.disc(lc + Vector2(0.1, 0.12), 0.02, Color(NbPainter.HOT, 0.5))
	p.fill1(NbPainter.oval(c + Vector2(-0.34, -0.46), Vector2(0.2, 0.08), 16, -0.7), Color(NbPainter.HOT, 0.3))
	p.stipple(orb, 50 if not p.hero else 200, 0.007, Color(ink, 0.3), key + 9)
	p.overspray(14, 1.0, 1.12, col, key)


## One of the four invented corp seals (by key): a milled metal rim, a ring of tick marks and dots where lettering would be, a raised
## field and its emblem: HALCYON a rising half-sun with rays, MERIDIAN a globe with meridian arcs, ORBITAL a world with a tilted orbit
## and a moon, SOLACE a drop above two ripples.
static func _corp_seal(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var which: int = NbHash.index(key, 1, SEALS)
	var rim := PackedVector2Array()
	var teeth: int = 48
	for i in teeth * 2:
		var a: float = TAU * float(i) / float(teeth * 2)
		rim.append(Vector2.from_angle(a) * (1.0 if i % 2 == 0 else 0.95))
	var gold: Color = GOLD.lerp(col, 0.25)
	p.plate(rim, gold, 0.12)
	hero_finish(p, rim, gold, key)
	var field := NbPainter.oval(Vector2.ZERO, Vector2(0.84, 0.84), 48)
	p.recess(field, gold, 0.04)
	p.plate(NbPainter.oval(Vector2.ZERO, Vector2(0.8, 0.8), 48), NbPainter.tone(col, -0.8), 0.05, 0.6)
	var ticks: int = 36 if p.hero else 24
	for i in ticks:
		var a2: float = TAU * float(i) / float(ticks)
		var long: bool = i % 3 == 0
		p.stroke(PackedVector2Array([Vector2.from_angle(a2) * 0.74, Vector2.from_angle(a2) * (0.64 if long else 0.69)]), p.inner_w(1.4 if long else 0.9), NbPainter.tone(gold, 0.6))
	for i in 4:
		p.disc(Vector2.from_angle(PI * 0.25 + PI * 0.5 * float(i)) * 0.69, 0.025, NbPainter.tone(col2, 1.0))
	var inner := NbPainter.oval(Vector2.ZERO, Vector2(0.58, 0.58), 44)
	p.plate(inner, col, 0.06, 0.8)
	p.glow(Vector2.ZERO, 0.4, col2, 0.18)
	match which:
		0:
			_seal_halcyon(p, col, col2, gold, key)
		1:
			_seal_meridian(p, col, col2, gold, key)
		2:
			_seal_orbital(p, col, col2, gold, key)
		_:
			_seal_solace(p, col, col2, gold, key)
	p.stroke(NbPainter.oval(Vector2.ZERO, Vector2(0.58, 0.58), 44), p.inner_w(1.2), ink, true)
	p.fill1(NbPainter.oval(Vector2(-0.38, -0.62), Vector2(0.3, 0.07), 16, -0.6), Color(NbPainter.HOT, 0.35))
	p.stipple(rim, 60 if not p.hero else 220, 0.007, Color(ink, 0.3), key + 4)
	p.overspray(14, 1.0, 1.12, col, key)


## HALCYON: a half-sun rising over a horizon bar, rays fanning up.
static func _seal_halcyon(p: NbPainter, _col: Color, col2: Color, gold: Color, _key: int) -> void:
	var hy: float = 0.14
	for i in 9:
		var a: float = PI + PI * (float(i) + 0.5) / 9.0
		var ray := PackedVector2Array([Vector2(0.0, hy) + Vector2.from_angle(a - 0.08) * 0.3, Vector2(0.0, hy) + Vector2.from_angle(a) * 0.5,
			Vector2(0.0, hy) + Vector2.from_angle(a + 0.08) * 0.3])
		p.plate(ray, NbPainter.tone(gold, 0.4), 0.015, 0.5)
	var sun := PackedVector2Array()
	for i in 21:
		sun.append(Vector2(0.0, hy) + Vector2.from_angle(PI + PI * float(i) / 20.0) * 0.24)
	p.glow(Vector2(0.0, hy - 0.08), 0.3, col2, 0.4)
	p.plate(sun, NbPainter.tone(col2, 0.4), 0.04, 0.8)
	p.plate(NbPainter.cut_rect(Rect2(-0.44, hy + 0.02, 0.88, 0.07), 0.02), gold, 0.025, 0.7)
	p.plate(NbPainter.cut_rect(Rect2(-0.32, hy + 0.14, 0.64, 0.05), 0.015), NbPainter.tone(gold, -0.4), 0.02, 0.6)


## MERIDIAN: a globe, its equator and meridian arcs.
static func _seal_meridian(p: NbPainter, _col: Color, col2: Color, gold: Color, _key: int) -> void:
	var globe := NbPainter.oval(Vector2.ZERO, Vector2(0.38, 0.38), 36)
	p.glow(Vector2.ZERO, 0.42, col2, 0.3)
	p.plate(globe, NbPainter.tone(col2, -0.8), 0.06, 0.8)
	for rx in [0.12, 0.26]:
		p.stroke(NbPainter.oval(Vector2.ZERO, Vector2(rx, 0.38), 30), p.inner_w(1.4), NbPainter.tone(gold, 0.8), true)
	p.stroke(PackedVector2Array([Vector2(0.0, -0.38), Vector2(0.0, 0.38)]), p.inner_w(1.6), NbPainter.tone(gold, 1.0))
	for y in [-0.2, 0.0, 0.2]:
		var hw: float = sqrt(maxf(0.0, 0.38 * 0.38 - y * y))
		p.stroke(PackedVector2Array([Vector2(-hw, y), Vector2(hw, y)]), p.inner_w(1.2 if y != 0.0 else 1.8), NbPainter.tone(gold, 0.8))
	p.disc(Vector2(-0.14, -0.16), 0.05, Color(NbPainter.HOT, 0.5))


## ORBITAL: a small world with a tilted orbit ring passing behind and in front of it, and a moon on the ring.
static func _seal_orbital(p: NbPainter, _col: Color, col2: Color, gold: Color, key: int) -> void:
	var tilt: float = -0.4
	var ring := NbPainter.oval(Vector2.ZERO, Vector2(0.48, 0.15), 40, tilt)
	p.stroke(ring, 0.07, NbPainter.INK, true)
	p.stroke(ring, 0.035, NbPainter.tone(gold, 0.2), true)
	var world := NbPainter.oval(Vector2.ZERO, Vector2(0.24, 0.24), 28)
	p.glow(Vector2.ZERO, 0.3, col2, 0.35)
	p.plate(world, NbPainter.tone(col2, -0.2), 0.05, 0.8)
	var front := PackedVector2Array()
	for i in 21:
		var a: float = PI * float(i) / 20.0
		front.append(Vector2(cos(a) * 0.48, sin(a) * 0.15).rotated(tilt))
	p.stroke(front, 0.07, NbPainter.INK)
	p.stroke(front, 0.035, NbPainter.tone(gold, 0.6))
	var ma: float = NbHash.range_f(key, 7, 0.4, 1.2)
	var moon: Vector2 = Vector2(cos(ma) * 0.48, sin(ma) * 0.15).rotated(tilt)
	p.plate(NbPainter.oval(moon, Vector2(0.07, 0.07), 14), NbPainter.tone(gold, 0.8), 0.02, 0.7)


## SOLACE: a drop over two widening ripples.
static func _seal_solace(p: NbPainter, _col: Color, col2: Color, gold: Color, _key: int) -> void:
	var drop := PackedVector2Array()
	for i in 25:
		var t: float = TAU * float(i) / 24.0
		var r: float = 0.18
		var q := Vector2(sin(t) * r * (1.0 - 0.6 * maxf(0.0, -cos(t))), -cos(t) * 0.3)
		drop.append(q + Vector2(0.0, -0.08))
	p.glow(Vector2(0.0, -0.06), 0.3, col2, 0.35)
	p.plate(NbPainter.smooth(drop, 1), NbPainter.tone(col2, 0.2), 0.04, 0.8)
	p.disc(Vector2(-0.06, -0.02), 0.03, Color(NbPainter.HOT, 0.7))
	for i in 2:
		var arc := PackedVector2Array()
		var rw: float = 0.26 + 0.12 * float(i)
		for j in 17:
			var a: float = PI * 0.15 + PI * 0.7 * float(j) / 16.0
			arc.append(Vector2(cos(a) * rw, 0.26 + sin(a) * 0.08 * (1.0 + float(i))))
		p.stroke(arc, 0.06, NbPainter.INK)
		p.stroke(arc, 0.03, NbPainter.tone(gold, 0.6 - 0.4 * float(i)))


## A CCTV camera on a wall bracket, looking down-left: a bolted wall plate, the arm and pivot, a cable, the housing under its sun
## hood, the lens with a lit core, side vents and a status light.
static func _cctv(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var a: float = 0.32 + NbHash.range_f(key, 1, -0.08, 0.08)
	var wall := NbPainter.cut_rect(Rect2(0.72, -0.62, 0.3, 0.74), 0.06)
	p.plate(wall, NbPainter.tone(metal, 0.2), 0.06, 0.9)
	for q in [Vector2(0.8, -0.54), Vector2(0.94, -0.54), Vector2(0.8, 0.04), Vector2(0.94, 0.04)]:
		p.bolt(q, 0.025, metal)
	var cable := NbPainter.smooth_line(PackedVector2Array([Vector2(0.5, 0.06), Vector2(0.62, 0.4), Vector2(0.86, 0.36), Vector2(0.9, 0.12)]), 2)
	tube(p, cable, 0.05, NbPainter.tone(col2, -1.0))
	p.plate(capsule(Vector2(0.78, -0.26), Vector2(0.34, -0.26), 0.07), NbPainter.tone(metal, 0.5), 0.04, 0.9)
	p.plate(NbPainter.cut_rect(Rect2(0.28, -0.3, 0.12, 0.3), 0.03), NbPainter.tone(metal, 0.1), 0.03, 0.8)
	p.plate(NbPainter.oval(Vector2(0.34, -0.02), Vector2(0.1, 0.1), 18), NbPainter.tone(metal, 0.8), 0.04, 0.9)
	p.bolt(Vector2(0.34, -0.02), 0.035, metal)
	var off := Vector2(-0.2, 0.18)
	var body := xf(NbPainter.cut_rect(Rect2(-0.5, -0.2, 0.9, 0.38), 0.05), a, off)
	var front := xf(PackedVector2Array([Vector2(-0.5, -0.2), Vector2(-0.76, -0.26), Vector2(-0.76, 0.24), Vector2(-0.5, 0.18)]), a, off)
	p.plate(front, NbPainter.tone(col, -0.5), 0.05, 0.9)
	p.plate(body, col, 0.1)
	hero_finish(p, body, col, key)
	var hood := xf(PackedVector2Array([Vector2(-0.9, -0.36), Vector2(0.46, -0.32), Vector2(0.46, -0.22), Vector2(-0.84, -0.26)]), a, off)
	p.plate(hood, NbPainter.tone(col, 0.4), 0.04, 0.9)
	for i in 4:
		var vx: float = -0.06 + 0.1 * float(i)
		p.recess(xf(NbPainter.cut_rect(Rect2(vx, -0.08, 0.05, 0.18), 0.01), a, off), col, 0.012)
	p.seam(xf(PackedVector2Array([Vector2(-0.4, 0.12), Vector2(0.32, 0.12)]), a, off), col)
	var lc: Vector2 = Vector2(-0.78, -0.01).rotated(a) + off
	var lens := NbPainter.oval(lc, Vector2(0.09, 0.2), 24, a)
	p.plate(NbPainter.oval(lc, Vector2(0.11, 0.24), 24, a), NbPainter.tone(metal, -0.4), 0.04, 0.9)
	p.recess(lens, metal, 0.03)
	p.glow(lc, 0.2, col2, 0.5)
	p.fill1(NbPainter.oval(lc, Vector2(0.05, 0.11), 18, a), NbPainter.tone(col2, -0.4))
	p.disc(lc, 0.035, ink)
	p.disc(lc + Vector2(-0.02, -0.05), 0.02, NbPainter.HOT)
	var led: Vector2 = Vector2(0.3, -0.12).rotated(a) + off
	p.glow(led, 0.07, col2, 0.7)
	p.disc(led, 0.022, NbPainter.tone(col2, 1.8))
	p.stroke(xf(PackedVector2Array([Vector2(-0.44, -0.14), Vector2(0.34, -0.14)]), a, off), 0.025, Color(NbPainter.HOT, 0.4))
	p.overspray(12, 1.0, 1.12, col, key)


## A corporate ID badge, tilted: the lanyard clip through a punched slot, a rounded card with an accent header stripe, a seal disc
## where a photo would be, ID bars, a chip and a barcode at the foot.
static func _barcode_badge(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var a: float = NbHash.range_f(key, 1, -0.22, 0.22)
	var strap := xf(PackedVector2Array([Vector2(-0.12, -1.08), Vector2(0.12, -1.08), Vector2(0.1, -0.76), Vector2(-0.1, -0.76)]), a)
	p.plate(strap, NbPainter.tone(col2, -0.8), 0.03, 0.8)
	p.plate(xf(NbPainter.cut_rect(Rect2(-0.14, -0.86, 0.28, 0.18), 0.04), a), NbPainter.tone(metal, 0.8), 0.04, 0.9)
	var card := xf(NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.62, -0.7, 1.24, 1.72), 0.14), 2), a)
	p.plate(card, NbMotifArt.BONE.lerp(col, 0.12), 0.1)
	hero_finish(p, card, NbMotifArt.BONE.lerp(col, 0.12), key)
	for piece in NbPainter.inside(xf(PackedVector2Array([Vector2(-0.7, -0.72), Vector2(0.7, -0.72), Vector2(0.7, -0.4), Vector2(-0.7, -0.4)]), a), card):
		p.shade(piece, col, 0.04)
	p.recess(xf(NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.16, -0.64, 0.32, 0.08), 0.04), 1), a), col, 0.02)
	var sc: Vector2 = Vector2(-0.24, -0.08).rotated(a)
	p.recess(xf(NbPainter.cut_rect(Rect2(-0.52, -0.34, 0.56, 0.54), 0.04), a), NbPainter.tone(col, -0.4), 0.03)
	p.glow(sc, 0.22, col2, 0.35)
	p.plate(NbPainter.oval(sc, Vector2(0.17, 0.17), 24), NbPainter.tone(col2, -0.3), 0.03, 0.7)
	p.stroke(NbPainter.oval(sc, Vector2(0.09, 0.09), 18), p.inner_w(1.4), NbPainter.tone(col2, 1.6), true)
	p.stroke(PackedVector2Array([sc + Vector2(-0.13, 0.0).rotated(a), sc + Vector2(0.13, 0.0).rotated(a)]), p.inner_w(1.0), NbPainter.tone(col2, 1.2))
	for i in 4:
		var w: float = NbHash.range_f(key, 10 + i, 0.2, 0.42)
		p.fill1(xf(NbPainter.cut_rect(Rect2(0.1, -0.3 + 0.12 * float(i), w * (1.0 if i == 0 else 0.8), 0.05), 0.01), a), Color(ink, 0.8 if i == 0 else 0.45))
	p.plate(xf(NbPainter.cut_rect(Rect2(0.3, 0.24, 0.22, 0.18), 0.03), a), GOLD, 0.03, 0.6)
	var bx: float = -0.5
	var bi: int = 0
	while bx < 0.5:
		var bw: float = 0.014 + 0.026 * NbHash.unit(key, 40 + bi)
		p.fill1(xf(NbPainter.cut_rect(Rect2(bx, 0.52, bw, 0.32), 0.0), a), Color(ink, 0.9))
		bx += bw + 0.018 + 0.02 * NbHash.unit(key, 90 + bi)
		bi += 1
	p.stroke(xf(PackedVector2Array([Vector2(-0.56, 0.68), Vector2(0.56, 0.68)]), a), p.inner_w(1.0), Color(col2, 0.7))
	p.fill1(xf(NbPainter.oval(Vector2(-0.3, -0.56), Vector2(0.22, 0.05), 14, -0.2), 0.0), Color(NbPainter.HOT, 0.3))
	p.overspray(12, 1.0, 1.12, col, key)


## A crashing stock chart: faint axes and candle bars behind, then a thick bevelled arrow that climbs, peaks and dives off the chart to
## the bottom right, its head glowing.
static func _stock_arrow(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var axis := PackedVector2Array([Vector2(-0.94, -0.9), Vector2(-0.94, 0.86), Vector2(0.94, 0.86)])
	p.stroke(axis, p.outer_w(1.2), ink)
	p.stroke(axis, p.inner_w(1.6), NbPainter.tone(col2, -0.6))
	for i in 7:
		var x: float = -0.78 + 0.25 * float(i)
		var h: float = NbHash.range_f(key, 10 + i, 0.2, 0.7)
		var y0: float = 0.8 - h
		var bar := NbPainter.cut_rect(Rect2(x, y0, 0.12, h), 0.0)
		p.plate(bar, Color(NbPainter.tone(col2, -1.4), 1.0), 0.02, 0.5)
		p.stroke(PackedVector2Array([Vector2(x + 0.06, y0 - 0.08), Vector2(x + 0.06, y0)]), p.inner_w(1.0), NbPainter.tone(col2, -0.6))
	var path := PackedVector2Array([Vector2(-0.86, 0.36), Vector2(-0.52, 0.0), Vector2(-0.32, 0.14), Vector2(-0.04, -0.52),
		Vector2(0.14, -0.3), Vector2(0.34, -0.62), Vector2(0.5, 0.1), Vector2(0.66, 0.44)])
	path[3].y += NbHash.range_f(key, 2, -0.08, 0.06)
	var w: float = 0.1
	var ribbon: Array[PackedVector2Array] = Geometry2D.offset_polyline(path, w, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT)
	var tip := Vector2(0.88, 0.92)
	var dir: Vector2 = (tip - path[path.size() - 1]).normalized()
	var base: Vector2 = path[path.size() - 1] - dir * 0.04
	var head := PackedVector2Array([tip, base + dir.orthogonal() * 0.26, base - dir.orthogonal() * 0.26])
	p.glow_poly(head, 0.1, col2, 0.3)
	for r in ribbon:
		p.plate(r, col, 0.07)
		hero_finish(p, r, col, key)
	p.plate(head, col, 0.08)
	p.stroke(NbPainter.moved(path, Vector2(-0.015, -0.03)), p.inner_w(1.4), Color(NbPainter.HOT, 0.45))
	for i in range(1, path.size() - 1):
		p.disc(path[i], 0.04, ink)
		p.disc(path[i], 0.022, NbPainter.tone(col2, 1.4))
	p.glow(tip - dir * 0.1, 0.12, col2, 0.5)
	p.overspray(12, 1.0, 1.12, col, key)


## A credit chip on the diagonal: a bevelled stick with a gold contact end, a lit readout showing bars, an invented credit mark (a
## hexagon with a slash) and grip ridges.
static func _credit_chip(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var a: float = -0.62 + NbHash.range_f(key, 1, -0.1, 0.1)
	var body := xf(NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.98, -0.34, 1.7, 0.68), 0.14), 1), a)
	var tip := xf(NbPainter.cut_rect(Rect2(0.66, -0.22, 0.38, 0.44), 0.06), a)
	p.plate(tip, GOLD, 0.05, 0.9)
	for i in 4:
		p.stroke(xf(PackedVector2Array([Vector2(0.76, -0.16 + 0.1 * float(i)), Vector2(1.0, -0.16 + 0.1 * float(i))]), a), p.inner_w(1.0), NbPainter.tone(GOLD, -2.0))
	p.plate(body, col, 0.12)
	hero_finish(p, body, col, key)
	var scr := xf(NbPainter.cut_rect(Rect2(-0.36, -0.2, 0.86, 0.3), 0.04), a)
	p.recess(scr, col, 0.03)
	p.fill1(NbPainter.offset(scr, -0.02)[0], NbPainter.tone(col2, -2.6))
	var n: int = 4 + NbHash.index(key, 3, 3)
	for i in n:
		var bh: float = NbHash.range_f(key, 20 + i, 0.06, 0.2)
		p.fill1(xf(NbPainter.cut_rect(Rect2(-0.3 + 0.11 * float(i), 0.06 - bh, 0.07, bh), 0.0), a), Color(col2, 0.9))
	p.glow(Vector2(0.1, -0.05).rotated(a), 0.22, col2, 0.25)
	var mc: Vector2 = Vector2(-0.66, 0.0).rotated(a)
	var hexa := NbPainter.oval(mc, Vector2(0.17, 0.17), 6, a)
	p.plate(hexa, NbPainter.tone(metal, 0.8), 0.03, 0.8)
	p.stroke(PackedVector2Array([mc + Vector2(-0.06, 0.1).rotated(a), mc + Vector2(0.06, -0.1).rotated(a)]), p.inner_w(2.2), ink)
	for i in 5:
		p.seam(xf(PackedVector2Array([Vector2(-0.3 + 0.12 * float(i), 0.18), Vector2(-0.3 + 0.12 * float(i), 0.28)]), a), col)
	p.stroke(xf(PackedVector2Array([Vector2(-0.84, -0.24), Vector2(0.5, -0.24)]), a), 0.03, Color(NbPainter.HOT, 0.45))
	p.overspray(10, 1.0, 1.12, col, key)
