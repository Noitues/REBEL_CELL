extends NbMotifCategory
## NB1k: the "weapons and gear" image category (kit, no real-world gun models): a mono-blade with a glowing edge, a stun baton with
## arcing electrodes, an EMP charge puck, an armour vest plate (the plate alone, no torso), goggles on a strap, an energy cell and a
## quad drone. Painted with NbPainter like the skull and robots: bevelled lit plates, recesses, seams, glow, grit; hero detail when
## `p.hero`.


func _init() -> void:
	id = &"gear_kit"
	display_name = "Weapons and Gear"
	words = ["ARMED", "LOADOUT", "GEAR UP", "OVERKILL", "HOT SWAP", "STRIKE", "BREACH", "RECON", "HEAVY", "PAYDAY", "SALVO"]
	add_type(&"mono_blade", Tier.HERO | Tier.MID)
	add_type(&"armor_plate", Tier.HERO | Tier.MID)
	add_type(&"drone", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"stun_baton", Tier.MID | Tier.SMALL)
	add_type(&"emp_charge", Tier.MID | Tier.SMALL, false)
	add_type(&"goggles", Tier.MID | Tier.SMALL)
	add_type(&"ammo_cell", Tier.MID | Tier.SMALL)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id:
		&"mono_blade":
			_mono_blade(p, col, col2, key)
		&"armor_plate":
			_armor_plate(p, col, col2, key)
		&"drone":
			_drone(p, col, col2, key)
		&"stun_baton":
			_stun_baton(p, col, col2, key)
		&"emp_charge":
			_emp_charge(p, col, col2, key)
		&"goggles":
			_goggles(p, col, col2, key)
		_:
			_ammo_cell(p, col, col2, key)


## An electric arc from `a` to `b`: a seeded zigzag with a glow, an accent body and a hot core.
static func _arc(p: NbPainter, a: Vector2, b: Vector2, col2: Color, key: int, n: int = 6) -> void:
	var pts := PackedVector2Array([a])
	var nrm: Vector2 = (b - a).orthogonal().normalized()
	for i in range(1, n):
		var t: float = float(i) / float(n)
		pts.append(a.lerp(b, t) + nrm * NbHash.range_f(key, 500 + i, -1.0, 1.0) * (a.distance_to(b) * 0.16))
	pts.append(b)
	p.stroke(pts, maxf(p.inner_w(7.0), 0.09), Color(col2, 0.22))
	p.stroke(pts, maxf(p.inner_w(3.0), 0.04), NbPainter.tone(col2, 0.6))
	p.stroke(pts, maxf(p.inner_w(1.2), 0.016), NbPainter.HOT)


## Cylinder shading across `shape` between x0 and x1 in the frame turned by `a`: a lit stripe left of centre into shadow at the right.
static func _cyl(p: NbPainter, shape: PackedVector2Array, x0: float, x1: float, base: Color, a: float) -> void:
	var w: float = x1 - x0
	var bands: Array = [[0.0, 0.12, 0.9], [0.12, 0.3, 0.4], [0.62, 0.8, -0.7], [0.8, 0.92, -1.4], [0.92, 1.0, -2.1]]
	for b in bands:
		var bx0: float = x0 + w * float(b[0])
		var bx1: float = x0 + w * float(b[1])
		var strip: PackedVector2Array = xf(PackedVector2Array([Vector2(bx0, -1.6), Vector2(bx1, -1.6), Vector2(bx1, 1.6), Vector2(bx0, 1.6)]), a)
		for piece in NbPainter.inside(strip, shape):
			p.fill1(piece, NbPainter.tone(base, float(b[2])))


## A mono-blade on the diagonal: a hex pommel with a lit gem, a wrapped grip, a guard plate with vents, and a long tanto blade: bright
## upper flat, darker lower flat, a fuller groove, an etched trace by the guard and the monomolecular edge glowing in the accent;
## sparks off the edge on the hero.
static func _mono_blade(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = -PI * 0.25 + NbHash.range_f(key, 1, -0.06, 0.06)
	var metal: Color = NbPainter.tone(metal_of(col), 1.6)
	var ink: Color = NbPainter.INK
	# the blade
	var blade := xf(PackedVector2Array([Vector2(-0.5, -0.11), Vector2(1.12, -0.11), Vector2(1.4, 0.03), Vector2(1.1, 0.13), Vector2(-0.5, 0.13)]), a)
	p.glow_poly(blade, 0.08, col2, 0.12)
	p.plate(blade, metal, 0.06, 0.9)
	hero_finish(p, blade, metal, key)
	for piece in NbPainter.inside(xf(PackedVector2Array([Vector2(-0.6, 0.02), Vector2(1.5, 0.02), Vector2(1.5, 0.3), Vector2(-0.6, 0.3)]), a), blade):
		p.fill1(piece, Color(NbPainter.tone(metal, -1.2), 0.75))
	p.seam(xf(PackedVector2Array([Vector2(-0.4, -0.04), Vector2(0.96, -0.04)]), a), metal)
	p.stroke(xf(PackedVector2Array([Vector2(-0.4, -0.085), Vector2(1.1, -0.085)]), a), p.inner_w(1.4), Color(NbPainter.HOT, 0.8))
	var edge := xf(PackedVector2Array([Vector2(-0.46, 0.11), Vector2(1.08, 0.11), Vector2(1.36, 0.03)]), a)
	p.stroke(edge, p.inner_w(6.0), Color(col2, 0.25))
	p.stroke(edge, p.inner_w(2.6), NbPainter.tone(col2, 0.8))
	p.stroke(edge, p.inner_w(1.0), NbPainter.HOT)
	p.trace(blade, Vector2(-0.4, -0.06).rotated(a), a, 0.5, col2, key * 7 + 1, 0.7 if p.hero else 1.0)
	if p.hero:
		for i in 6:
			var t: float = NbHash.range_f(key, 40 + i, 0.0, 1.0)
			var q: Vector2 = Vector2(lerpf(-0.2, 1.1, t), 0.13).rotated(a)
			var d: Vector2 = Vector2(NbHash.range_f(key, 50 + i, -0.3, 0.3), 1.0).normalized().rotated(a)
			p.stroke(PackedVector2Array([q, q + d * NbHash.range_f(key, 60 + i, 0.06, 0.14)]), p.inner_w(1.4), NbPainter.tone(col2, 1.6))
	# the guard
	var guard := xf(NbPainter.cut_rect(Rect2(-0.62, -0.28, 0.14, 0.56), 0.05), a)
	p.plate(guard, col, 0.06, 0.9)
	for i in 3:
		p.recess(xf(NbPainter.cut_rect(Rect2(-0.59, -0.18 + 0.12 * float(i), 0.08, 0.05), 0.01), a), col, 0.012)
	# the grip and its wrap
	var grip := xf(NbPainter.cut_rect(Rect2(-1.18, -0.09, 0.56, 0.18), 0.04), a)
	p.plate(grip, NbPainter.tone(ink, 1.2), 0.05, 0.9)
	for i in 6:
		var x: float = -1.14 + 0.09 * float(i)
		var wrap := xf(PackedVector2Array([Vector2(x, -0.09), Vector2(x + 0.05, -0.09), Vector2(x + 0.09, 0.09), Vector2(x + 0.04, 0.09)]), a)
		p.fill1(wrap, NbPainter.tone(col, -0.4))
		p.stroke(wrap, p.inner_w(0.8), ink, true)
		p.stroke(NbPainter.moved(PackedVector2Array([wrap[0], wrap[1]]), -NbPainter.LIGHT * 0.006), p.inner_w(0.8), NbPainter.tone(col, 0.8))
	# the pommel
	var pc: Vector2 = Vector2(-1.26, 0.0).rotated(a)
	p.plate(NbPainter.oval(pc, Vector2(0.13, 0.13), 6, a), col, 0.05, 0.9)
	p.glow(pc, 0.12, col2, 0.5)
	p.disc(pc, 0.05, NbPainter.tone(col2, 1.0))
	p.disc(pc + NbPainter.LIGHT * 0.02, 0.016, NbPainter.HOT)
	p.overspray(18, 1.0, 1.12, col, key)


## An armour vest plate, the plate alone: a neck scoop, shoulder straps with buckles, armholes; a raised chest plate with ribs, rows
## of webbing with stitching, an invented chevron badge in the accent, and impact dents with cracks (more on the hero).
static func _armor_plate(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var right := PackedVector2Array([Vector2(0.0, -0.56), Vector2(0.26, -0.62), Vector2(0.38, -0.98), Vector2(0.68, -0.98),
		Vector2(0.72, -0.62), Vector2(0.88, -0.36), Vector2(0.88, 0.76), Vector2(0.62, 0.98), Vector2(0.0, 1.0)])
	var vest: PackedVector2Array = NbPainter.smooth(NbPainter.sym(right), 1)
	p.plate(vest, col, 0.2)
	hero_finish(p, vest, col, key)
	# shoulder straps and buckles
	for sx in [-1.0, 1.0]:
		var strap := NbPainter.cut_rect(Rect2(0.53 * sx - 0.11, -0.94, 0.22, 0.34), 0.03)
		p.plate(strap, NbPainter.tone(col, -1.0), 0.04, 0.7)
		p.plate(NbPainter.cut_rect(Rect2(0.53 * sx - 0.09, -0.78, 0.18, 0.1), 0.02), NbPainter.tone(metal, 1.0), 0.03, 0.7)
		p.recess(NbPainter.cut_rect(Rect2(0.53 * sx - 0.05, -0.76, 0.1, 0.05), 0.0), metal, 0.01)
	# the raised chest plate with ribs
	var chest := NbPainter.smooth(NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.4), Vector2(0.5, -0.36), Vector2(0.6, -0.1),
		Vector2(0.56, 0.2), Vector2(0.0, 0.28)])), 1)
	p.plate(chest, NbPainter.tone(col, 0.3), 0.1, 0.8)
	for i in 3:
		var y: float = -0.24 + 0.14 * float(i)
		p.seam(PackedVector2Array([Vector2(-0.42 + 0.02 * float(i), y), Vector2(0.42 - 0.02 * float(i), y)]), NbPainter.tone(col, 0.3))
	# the badge: an invented chevron stack
	for i in 2:
		var cy: float = -0.3 + 0.08 * float(i)
		var chev := PackedVector2Array([Vector2(-0.12, cy), Vector2(0.0, cy + 0.07), Vector2(0.12, cy)])
		p.stroke(chev, 0.06, ink)
		p.stroke(chev, 0.032, NbPainter.tone(col2, 0.6 - 0.4 * float(i)))
	p.glow(Vector2(0.0, -0.26), 0.12, col2, 0.25)
	# webbing rows with stitching
	for r in 3:
		var y0: float = 0.36 + 0.17 * float(r)
		var row := NbPainter.inside(PackedVector2Array([Vector2(-1.0, y0), Vector2(1.0, y0), Vector2(1.0, y0 + 0.11), Vector2(-1.0, y0 + 0.11)]), NbPainter.offset(vest, -0.08)[0])
		for piece in row:
			p.plate(piece, NbPainter.tone(col, -0.8), 0.03, 0.5)
		for c in 5:
			var x: float = -0.56 + 0.28 * float(c)
			p.stroke(PackedVector2Array([Vector2(x, y0 + 0.01), Vector2(x, y0 + 0.1)]), p.inner_w(1.0), Color(ink, 0.8))
		var st: float = -0.7
		while st < 0.7:
			p.stroke(PackedVector2Array([Vector2(st, y0 + 0.02), Vector2(st + 0.03, y0 + 0.02)]), p.inner_w(0.7), Color(NbPainter.tone(col, 1.2), 0.8))
			st += 0.06
	# impact dents
	var dents: int = 4 if p.hero else 2
	for i in dents:
		var dc := Vector2(NbHash.range_f(key, 20 + i, -0.6, 0.6), NbHash.range_f(key, 30 + i, -0.3, 0.2))
		var dr: float = NbHash.range_f(key, 40 + i, 0.04, 0.07)
		p.recess(NbPainter.rough(NbPainter.oval(dc, Vector2(dr, dr), 10), dr * 0.25, key + i, 0), col, dr * 0.5)
		p.stroke(NbPainter.oval(dc + NbPainter.LIGHT * dr * 0.3, Vector2(dr * 1.2, dr * 1.2), 12), p.inner_w(0.8), Color(NbPainter.tone(col, 1.6), 0.6), true)
		p.cracks(vest, dc, NbHash.range_f(key, 50 + i, 0.0, TAU), 0.22, col, key * 5 + i, 2, 0.6 if p.hero else 1.0)
	for q in [Vector2(-0.78, -0.3), Vector2(0.78, -0.3), Vector2(-0.78, 0.7), Vector2(0.78, 0.7)]:
		p.bolt(q, 0.032, metal)
	p.stipple(vest, 60 if not p.hero else 220, 0.008, Color(ink, 0.35), key + 5)
	p.overspray(18, 1.0, 1.12, col, key)


## A quad drone from above: four arms out to motor hubs, rotor discs blurred in the accent with two blades each inside guard rings, a
## bevelled body with a battery panel and vents, nav lights and a camera gimbal with a lit lens.
static func _drone(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var hubs: Array[Vector2] = [Vector2(-0.66, -0.6), Vector2(0.66, -0.6), Vector2(-0.66, 0.62), Vector2(0.66, 0.62)]
	for h in hubs:
		tube(p, PackedVector2Array([Vector2(h.x * 0.3, h.y * 0.3), h]), 0.12, NbPainter.tone(metal, 0.2))
	var rr: float = 0.36
	for i in hubs.size():
		var h2: Vector2 = hubs[i]
		var guard: PackedVector2Array = NbPainter.oval(h2, Vector2(rr + 0.04, rr + 0.04), 28)
		p.stroke(guard, 0.07, ink, true)
		p.stroke(guard, 0.035, NbPainter.tone(metal, 0.6), true)
		p.stroke(NbPainter.moved(guard, NbPainter.LIGHT * 0.01), 0.01, Color(NbPainter.HOT, 0.6), true)
		p.fill1(NbPainter.oval(h2, Vector2(rr, rr), 28), Color(NbPainter.tone(col2, 0.8), 0.16))
		for ring in 3:
			p.stroke(NbPainter.oval(h2, Vector2(rr * (0.5 + 0.18 * float(ring)), rr * (0.5 + 0.18 * float(ring))), 24), p.inner_w(0.7), Color(col2, 0.22), true)
		var ang: float = NbHash.range_f(key, 10 + i, 0.0, PI)
		for s in [-1.0, 1.0]:
			var tipb: Vector2 = h2 + Vector2(cos(ang), sin(ang)) * rr * 0.92 * s
			var side: Vector2 = Vector2(cos(ang), sin(ang)).orthogonal() * 0.04
			var blade := PackedVector2Array([h2 + side, tipb + side * 0.5, tipb - side * 0.8, h2 - side])
			p.fill1(blade, Color(NbPainter.tone(ink, 1.6), 0.8))
			p.stroke(blade, p.inner_w(0.7), ink, true)
		p.plate(NbPainter.oval(h2, Vector2(0.09, 0.09), 14), NbPainter.tone(metal, 0.8), 0.04, 0.8)
		p.disc(h2, 0.03, NbPainter.tone(metal, -1.0))
	# the body
	var body := NbPainter.smooth(NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.42), Vector2(0.26, -0.4), Vector2(0.4, -0.2),
		Vector2(0.4, 0.22), Vector2(0.26, 0.44), Vector2(0.0, 0.48)])), 1)
	p.plate(body, col, 0.14)
	hero_finish(p, body, col, key)
	if p.hero:
		p.panel_seams(body, col, metal, key + 3, 3)
	var bat := NbPainter.cut_rect(Rect2(-0.2, -0.3, 0.4, 0.34), 0.05)
	p.plate(bat, NbPainter.tone(col, -0.6), 0.05, 0.7)
	var charge: int = 2 + NbHash.index(key, 4, 3)
	for i in 4:
		p.fill1(NbPainter.cut_rect(Rect2(-0.14 + 0.075 * float(i), -0.2, 0.055, 0.14), 0.0), NbPainter.tone(col2, 0.6) if i < charge else NbPainter.tone(ink, 1.0))
	for i in 3:
		p.recess(NbPainter.cut_rect(Rect2(-0.16 + 0.12 * float(i), 0.1, 0.08, 0.04), 0.01), col, 0.01)
	# the camera gimbal and nav lights
	var cam := Vector2(0.0, 0.32)
	p.plate(NbPainter.oval(cam, Vector2(0.11, 0.1), 18), NbPainter.tone(metal, -0.4), 0.04, 0.8)
	p.glow(cam, 0.12, col2, 0.5)
	p.disc(cam, 0.05, NbPainter.tone(col2, -0.6))
	p.disc(cam, 0.025, NbPainter.tone(col2, 1.2))
	p.disc(cam + NbPainter.LIGHT * 0.03, 0.012, NbPainter.HOT)
	for sx in [-1.0, 1.0]:
		var nl: Vector2 = Vector2(0.3 * sx, -0.32)
		p.glow(nl, 0.07, col2, 0.55)
		p.disc(nl, 0.022, NbPainter.tone(col2, 1.6))
	p.overspray(18, 1.0, 1.12, col, key)


## A stun baton on the diagonal: a ribbed rubber grip with a lanyard ring and a lit button, a segmented shaft with a power ring, and a
## head with two prong electrodes and arcs crackling between them.
static func _stun_baton(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = -PI * 0.25 + NbHash.range_f(key, 1, -0.06, 0.06)
	var metal: Color = NbPainter.tone(metal_of(col), 1.2)
	var ink: Color = NbPainter.INK
	var ring := xf(NbPainter.oval(Vector2(-1.3, 0.0), Vector2(0.09, 0.09), 14), a)
	p.stroke(ring, 0.06, ink, true)
	p.stroke(ring, 0.03, metal, true)
	# the shaft
	var shaft := xf(NbPainter.cut_rect(Rect2(-0.4, -0.14, 1.12, 0.28), 0.04), a)
	p.contour(shaft)
	p.fill1(shaft, NbPainter.tone(metal, -0.2))
	_cyl(p, shaft, -0.14, 0.14, NbPainter.tone(metal, -0.2), a + PI * 0.5)
	for i in 3:
		p.seam(xf(PackedVector2Array([Vector2(-0.1 + 0.26 * float(i), -0.14), Vector2(-0.1 + 0.26 * float(i), 0.14)]), a), metal)
	var pr := xf(NbPainter.cut_rect(Rect2(0.5, -0.17, 0.08, 0.34), 0.01), a)
	p.plate(pr, col2, 0.02, 0.7)
	p.glow(Vector2(0.53, 0.0).rotated(a), 0.12, col2, 0.4)
	# the head and prongs
	for sy in [-1.0, 1.0]:
		var prong := xf(NbPainter.cut_rect(Rect2(0.86, 0.12 * sy - 0.05, 0.3, 0.1), 0.03), a)
		p.plate(prong, NbPainter.tone(metal, 1.0), 0.03, 0.8)
	var head := xf(NbPainter.cut_rect(Rect2(0.7, -0.22, 0.2, 0.44), 0.06), a)
	p.plate(head, col, 0.06, 0.9)
	var t1: Vector2 = Vector2(1.16, -0.12).rotated(a)
	var t2: Vector2 = Vector2(1.16, 0.12).rotated(a)
	p.glow((t1 + t2) * 0.5, 0.24, col2, 0.4)
	_arc(p, t1, t2, col2, key, 5)
	_arc(p, t1 + Vector2(0.02, -0.02), t2 + Vector2(0.06, 0.02), col2, key + 3, 5)
	for i in 4:
		var aa: float = a + NbHash.range_f(key, 20 + i, -1.2, 1.2)
		var q0: Vector2 = (t1 + t2) * 0.5
		p.stroke(PackedVector2Array([q0 + Vector2(cos(aa), sin(aa)) * 0.12, q0 + Vector2(cos(aa), sin(aa)) * 0.2]), p.inner_w(1.4), NbPainter.tone(col2, 1.4))
	# the grip
	var grip := xf(NbPainter.cut_rect(Rect2(-1.22, -0.18, 0.84, 0.36), 0.08), a)
	p.plate(grip, NbPainter.tone(col, -0.6), 0.07, 0.9)
	hero_finish(p, grip, NbPainter.tone(col, -0.6), key)
	for i in 7:
		var x: float = -1.12 + 0.1 * float(i)
		p.seam(xf(PackedVector2Array([Vector2(x, -0.17), Vector2(x, 0.17)]), a), NbPainter.tone(col, -0.6))
	var btn: Vector2 = Vector2(-0.48, -0.18).rotated(a)
	p.plate(NbPainter.oval(btn, Vector2(0.05, 0.05), 12), col2, 0.02, 0.7)
	p.glow(btn, 0.06, col2, 0.4)
	p.overspray(16, 1.0, 1.12, col, key)


## An EMP charge: a squat puck seen from above the front, its side band hazard-striped with vents, the top with a ring of lit
## segments around a glass dome over a glowing core, an arming toggle, and shock rings round it.
static func _emp_charge(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var rx: float = 0.86
	var ry: float = 0.42
	var top_c := Vector2(0.0, -0.12)
	var side_h: float = 0.36
	for i in 2:
		p.stroke(NbPainter.oval(top_c + Vector2(0.0, side_h * 0.5), Vector2(rx + 0.12 + 0.1 * float(i), ry + 0.1 + 0.08 * float(i)), 36), 0.04 - 0.012 * float(i), Color(col2, 0.3 - 0.12 * float(i)), true)
	var side := PackedVector2Array()
	for i in 19:
		var t: float = PI * float(i) / 18.0
		side.append(top_c + Vector2(cos(t) * rx, sin(t) * ry + side_h))
	for i in 19:
		var t2: float = PI - PI * float(i) / 18.0
		side.append(top_c + Vector2(cos(t2) * rx, -sin(t2) * ry * 0.0))
	p.contour(side)
	p.fill1(side, NbPainter.tone(col, -0.5))
	_cyl(p, side, -rx, rx, NbPainter.tone(col, -0.5), 0.0)
	# hazard stripes on the side band
	for i in 9:
		var x: float = -0.9 + 0.22 * float(i)
		var stripe := PackedVector2Array([Vector2(x, 0.0), Vector2(x + 0.1, 0.0), Vector2(x + 0.2, 0.7), Vector2(x + 0.1, 0.7)])
		for piece in NbPainter.inside(stripe, NbPainter.offset(side, -0.04)[0]):
			p.fill1(piece, Color(NbPainter.tone(col2, -0.4), 0.85))
	for i in 5:
		var vx: float = -0.5 + 0.25 * float(i)
		p.recess(NbPainter.cut_rect(Rect2(vx - 0.04, top_c.y + side_h + ry * 0.35, 0.08, 0.05), 0.01), col, 0.01)
	# the top
	var top: PackedVector2Array = NbPainter.oval(top_c, Vector2(rx, ry), 36)
	p.plate(top, col, 0.08, 0.9)
	p.seam(NbPainter.oval(top_c, Vector2(rx * 0.86, ry * 0.84), 32), col, true)
	var segs: int = 12
	var lit: int = 5 + NbHash.index(key, 3, 7)
	for i in segs:
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = a0 + TAU / float(segs) * 0.7
		var seg := PackedVector2Array([top_c + Vector2(cos(a0) * rx * 0.72, sin(a0) * ry * 0.72), top_c + Vector2(cos(a1) * rx * 0.72, sin(a1) * ry * 0.72),
			top_c + Vector2(cos(a1) * rx * 0.56, sin(a1) * ry * 0.56), top_c + Vector2(cos(a0) * rx * 0.56, sin(a0) * ry * 0.56)])
		p.fill1(seg, NbPainter.tone(col2, 0.8) if i < lit else NbPainter.tone(ink, 1.2))
		p.stroke(seg, p.inner_w(0.7), ink, true)
	var dome: PackedVector2Array = NbPainter.oval(top_c + Vector2(0.0, -0.04), Vector2(0.3, 0.2), 24)
	p.glow(top_c, 0.3, col2, 0.45)
	p.plate(dome, NbPainter.tone(col2, -0.6), 0.06, 0.8)
	p.disc(top_c + Vector2(0.0, -0.02), 0.08, NbPainter.tone(col2, 1.2))
	p.disc(top_c + Vector2(0.0, -0.02), 0.04, NbPainter.HOT)
	for piece in NbPainter.inside(NbPainter.oval(top_c + Vector2(-0.1, -0.12), Vector2(0.12, 0.04), 12, -0.3), dome):
		p.fill1(piece, Color(NbPainter.HOT, 0.5))
	# the arming toggle
	var tb: Vector2 = top_c + Vector2(0.58, -0.04)
	p.plate(NbPainter.cut_rect(Rect2(tb.x - 0.06, tb.y - 0.04, 0.12, 0.08), 0.02), NbPainter.tone(metal, 0.4), 0.02, 0.7)
	tube(p, PackedVector2Array([tb, tb + Vector2(0.1, -0.2)]), 0.04, NbPainter.tone(metal, 1.0))
	p.disc(tb + Vector2(0.1, -0.2), 0.035, col2)
	p.overspray(16, 1.0, 1.12, col, key)


## Goggles: a strap across behind with stitching, a frame holding two lenses with a nose notch, vents on the brow, a lens tint in the
## accent with stacked reflections and a hot glare streak, bolts at the hinges.
static func _goggles(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var strap := PackedVector2Array([Vector2(-1.08, -0.16), Vector2(1.08, -0.16), Vector2(1.08, 0.14), Vector2(-1.08, 0.14)])
	p.plate(strap, NbPainter.tone(ink, 1.4), 0.04, 0.8)
	var st: float = -1.04
	while st < 1.04:
		for y in [-0.12, 0.1]:
			p.stroke(PackedVector2Array([Vector2(st, y), Vector2(st + 0.04, y)]), p.inner_w(0.8), Color(NbPainter.tone(col, 0.6), 0.8))
		st += 0.08
	var lc: Array[Vector2] = [Vector2(-0.44, 0.0), Vector2(0.44, 0.0)]
	var lr := Vector2(0.36, 0.3)
	var frame: PackedVector2Array = Geometry2D.merge_polygons(NbPainter.offset(NbPainter.oval(lc[0], lr, 28), 0.12)[0], NbPainter.offset(NbPainter.oval(lc[1], lr, 28), 0.12)[0])[0]
	var notch := PackedVector2Array([Vector2(-0.16, 0.5), Vector2(0.0, 0.18), Vector2(0.16, 0.5)])
	var cut: Array[PackedVector2Array] = Geometry2D.clip_polygons(frame, NbPainter.smooth(notch, 1))
	if not cut.is_empty():
		frame = cut[0]
	p.plate(frame, col, 0.12)
	hero_finish(p, frame, col, key)
	for i in 3:
		p.recess(NbPainter.cut_rect(Rect2(-0.12 + 0.09 * float(i), -0.32, 0.05, 0.08), 0.01), col, 0.012)
	for i in 2:
		var c: Vector2 = lc[i]
		var lens: PackedVector2Array = NbPainter.oval(c, lr, 28)
		p.recess(NbPainter.offset(lens, 0.03)[0], col, 0.03)
		p.fill1(lens, NbPainter.tone(col2, -1.6))
		for b in 3:
			for piece in NbPainter.inside(NbPainter.oval(c + Vector2(0.0, lr.y * (0.3 - 0.25 * float(b))), Vector2(lr.x * (1.0 - 0.2 * float(b)), lr.y * 0.7), 24), lens):
				p.fill1(piece, Color(NbPainter.tone(col2, -0.8 + 0.6 * float(b)), 0.5))
		p.glow(c + Vector2(0.06, 0.08), 0.2, col2, 0.25)
		for piece2 in NbPainter.inside(PackedVector2Array([c + Vector2(-0.14, -0.34), c + Vector2(-0.02, -0.34), c + Vector2(-0.24, 0.34), c + Vector2(-0.36, 0.34)]), lens):
			p.fill1(piece2, Color(NbPainter.HOT, 0.45))
		p.disc(c + Vector2(0.16, -0.12), 0.03, NbPainter.HOT)
		p.stroke(lens, p.inner_w(1.2), ink, true)
	for sx in [-1.0, 1.0]:
		p.bolt(Vector2(0.88 * sx, 0.0), 0.035, metal)
	p.overspray(14, 1.0, 1.12, col, key)


## An energy cell, tilted: ribbed end caps with a contact pin and a base pad, a glass window over glowing fluid (its level line,
## bubbles), a label band with charge bars.
static func _ammo_cell(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = 0.38 + NbHash.range_f(key, 1, -0.08, 0.08)
	var metal: Color = NbPainter.tone(metal_of(col), 1.0)
	var ink: Color = NbPainter.INK
	var w: float = 0.34
	# the glass body
	var glass := xf(NbPainter.cut_rect(Rect2(-w + 0.04, -0.6, (w - 0.04) * 2.0, 1.2), 0.02), a)
	p.contour(glass)
	p.fill1(glass, NbPainter.tone(col2, -2.2))
	var level: float = NbHash.range_f(key, 2, -0.36, -0.1)
	var fluid := xf(NbPainter.cut_rect(Rect2(-w + 0.04, level, (w - 0.04) * 2.0, 0.6 - level), 0.0), a)
	p.glow_poly(fluid, 0.05, col2, 0.25)
	p.fill1(fluid, NbPainter.tone(col2, 0.2))
	_cyl(p, fluid, -w, w, NbPainter.tone(col2, 0.2), a)
	p.stroke(xf(PackedVector2Array([Vector2(-w + 0.04, level), Vector2(w - 0.04, level)]), a), p.inner_w(1.6), NbPainter.tone(col2, 1.8))
	for i in 6:
		var bc := Vector2(NbHash.range_f(key, 10 + i, -0.2, 0.2), NbHash.range_f(key, 20 + i, level + 0.08, 0.5))
		var br: float = NbHash.range_f(key, 30 + i, 0.015, 0.04)
		p.stroke(NbPainter.oval(bc.rotated(a), Vector2(br, br), 10), p.inner_w(0.8), NbPainter.tone(col2, 1.6), true)
	for piece in NbPainter.inside(xf(NbPainter.cut_rect(Rect2(-w * 0.7, -0.6, 0.07, 1.2), 0.0), a), glass):
		p.fill1(piece, Color(NbPainter.HOT, 0.4))
	# the label band
	var label := xf(NbPainter.cut_rect(Rect2(-w - 0.01, 0.1, (w + 0.01) * 2.0, 0.24), 0.0), a)
	p.contour(label, 0.6)
	p.fill1(label, NbPainter.tone(col, -0.4))
	_cyl(p, label, -w, w, NbPainter.tone(col, -0.4), a)
	var bars: int = 2 + NbHash.index(key, 5, 3)
	for i in 4:
		p.fill1(xf(NbPainter.cut_rect(Rect2(-0.2 + 0.1 * float(i), 0.16, 0.07, 0.12), 0.0), a), NbPainter.tone(col2, 0.8) if i < bars else Color(ink, 0.8))
	# the caps
	for top in [true, false]:
		var y0: float = -0.86 if top else 0.6
		var cap := xf(NbPainter.cut_rect(Rect2(-w, y0, w * 2.0, 0.26), 0.06), a)
		p.contour(cap)
		p.fill1(cap, col)
		_cyl(p, cap, -w, w, col, a)
		hero_finish(p, cap, col, key + (0 if top else 9))
		for i in 3:
			var yy: float = y0 + 0.07 + 0.06 * float(i)
			p.seam(xf(PackedVector2Array([Vector2(-w, yy), Vector2(w, yy)]), a), col)
	var pin := xf(NbPainter.cut_rect(Rect2(-0.1, -1.0, 0.2, 0.15), 0.03), a)
	p.plate(pin, metal, 0.04, 0.8)
	p.glow(Vector2(0.0, -0.98).rotated(a), 0.1, col2, 0.45)
	p.plate(xf(NbPainter.cut_rect(Rect2(-0.18, 0.86, 0.36, 0.1), 0.02), a), NbPainter.tone(metal, -0.6), 0.03, 0.8)
	p.overspray(14, 1.0, 1.12, col, key)
