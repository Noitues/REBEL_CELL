extends NbMotifCategory
## NB1k: the "street" image category, the graffiti scene itself: the NB1h spray can (NbMotifSmall.can, adopted by calling it), a
## boombox with two speakers and a tape deck, a skateboard with grip tape and trucks, a traffic cone with reflective bands, a
## manhole cover glowing from below with steam, a fire hydrant, and an invented crown tag painted as a graffiti piece. Painted with
## NbPainter like the skull and robots: bevelled lit plates, recesses, seams, glow, grit; hero detail when `p.hero`. No people,
## no real marks.


func _init() -> void:
	id = &"street"
	display_name = "Street"
	words = ["STREETS", "BACK ALLEY", "KINGS", "THROW UP", "WILDSTYLE", "BOMBED", "CREW", "NIGHT RUN", "CORNER", "CONCRETE",
		"NO PARKING", "BLOCK PARTY"]
	add_type(&"boombox", Tier.HERO | Tier.MID, false)
	add_type(&"manhole", Tier.HERO | Tier.MID | Tier.SMALL, false)
	add_type(&"spray_can", Tier.MID | Tier.SMALL, false)
	add_type(&"skateboard", Tier.MID | Tier.SMALL)
	add_type(&"traffic_cone", Tier.MID | Tier.SMALL, false)
	add_type(&"fire_hydrant", Tier.MID | Tier.SMALL, false)
	add_type(&"tag_crown", Tier.MID | Tier.SMALL)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id:
		&"boombox":
			_boombox(p, col, col2, key)
		&"manhole":
			_manhole(p, col, col2, key)
		&"spray_can":
			NbMotifSmall.can(p, col, col2, key)
		&"skateboard":
			_skateboard(p, col, col2, key)
		&"traffic_cone":
			_traffic_cone(p, col, col2, key)
		&"fire_hydrant":
			_fire_hydrant(p, col, col2, key)
		_:
			_tag_crown(p, col, col2, key)


## Cylinder shading across `shape` from x0 to x1 (upright): a lit stripe left of centre, falling into shadow on the right.
static func _cyl(p: NbPainter, shape: PackedVector2Array, x0: float, x1: float, base: Color) -> void:
	var w: float = x1 - x0
	var bands: Array = [[0.0, 0.12, 0.9], [0.12, 0.3, 0.4], [0.62, 0.8, -0.7], [0.8, 0.92, -1.4], [0.92, 1.0, -2.1]]
	for b in bands:
		var bx0: float = x0 + w * float(b[0])
		var bx1: float = x0 + w * float(b[1])
		for piece in NbPainter.inside(PackedVector2Array([Vector2(bx0, -1.2), Vector2(bx1, -1.2), Vector2(bx1, 1.2), Vector2(bx0, 1.2)]), shape):
			p.fill1(piece, NbPainter.tone(base, float(b[2])))


## One boombox speaker at `c`, radius `r`: a metal surround, a recessed basket, a cone in falling tones with a neon ring, a dust cap
## with a glint; the hero gets a perforated grille over it.
static func _speaker(p: NbPainter, c: Vector2, r: float, metal: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	p.plate(NbPainter.oval(c, Vector2(r, r), 32), NbPainter.tone(metal, 0.5), 0.07, 0.9)
	var basket: PackedVector2Array = NbPainter.oval(c, Vector2(r * 0.84, r * 0.84), 32)
	p.recess(basket, metal, 0.05)
	p.glow_poly(NbPainter.oval(c, Vector2(r * 0.7, r * 0.7), 28), r * 0.12, col2, 0.18)
	for i in 4:
		var rr: float = r * (0.76 - 0.12 * float(i))
		p.fill1(NbPainter.oval(c + NbPainter.LIGHT * r * 0.03 * float(i), Vector2(rr, rr), 28), NbPainter.tone(metal, -1.6 + 0.35 * float(i)))
		p.stroke(NbPainter.oval(c + NbPainter.LIGHT * r * 0.03 * float(i), Vector2(rr, rr), 28), p.inner_w(0.8), Color(ink, 0.7), true)
	p.stroke(NbPainter.oval(c, Vector2(r * 0.79, r * 0.79), 30), p.inner_w(1.6), Color(col2, 0.8), true)
	p.plate(NbPainter.oval(c + NbPainter.LIGHT * r * 0.1, Vector2(r * 0.26, r * 0.26), 20), NbPainter.tone(metal, 0.4), r * 0.12, 0.7)
	p.disc(c + NbPainter.LIGHT * r * 0.18, r * 0.07, NbPainter.HOT)
	if p.hero:
		var step: float = r * 0.13
		var y: float = -r * 0.72
		while y <= r * 0.72:
			var x: float = -r * 0.72
			while x <= r * 0.72:
				var q := Vector2(x, y)
				if q.length() < r * 0.72 and q.length() > r * 0.3:
					p.disc(c + q, r * 0.022, Color(ink, 0.55))
				x += step
			y += step
		p.stipple(basket, 40, 0.006, Color(NbPainter.HOT, 0.3), key + 31)


## A boombox: a carry handle on posts, a bent antenna with a lit tip, a bevelled body with a button strip (one key lit), two
## speakers, a cassette deck with turning reels behind a window, a VU meter in the accent and rubber feet.
static func _boombox(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	# antenna and handle behind the body
	var tip := Vector2(1.02, -1.02)
	p.stroke(PackedVector2Array([Vector2(0.72, -0.5), tip]), 0.05, ink)
	p.stroke(PackedVector2Array([Vector2(0.72, -0.5), tip]), 0.022, NbPainter.tone(metal, 1.4))
	p.glow(tip, 0.1, col2, 0.6)
	p.disc(tip, 0.035, NbPainter.tone(col2, 1.6))
	var handle := NbPainter.smooth_line(PackedVector2Array([Vector2(-0.62, -0.5), Vector2(-0.6, -0.86), Vector2(0.6, -0.86), Vector2(0.62, -0.5)]), 2)
	tube(p, handle, 0.1, NbPainter.tone(metal, -0.4))
	for sx in [-1.0, 1.0]:
		p.plate(NbPainter.cut_rect(Rect2(0.62 * sx - 0.08, -0.66, 0.16, 0.16), 0.03), NbPainter.tone(metal, 0.4), 0.04, 0.8)
		p.bolt(Vector2(0.62 * sx, -0.58), 0.025, metal)
	# feet
	for sx2 in [-1.0, 1.0]:
		p.plate(NbPainter.cut_rect(Rect2(0.72 * sx2 - 0.14, 0.62, 0.28, 0.1), 0.03), NbPainter.tone(ink, 1.2), 0.03, 0.8)
	# the body
	var body := NbPainter.smooth(NbPainter.cut_rect(Rect2(-1.04, -0.54, 2.08, 1.2), 0.16), 1)
	p.plate(body, col, 0.18)
	hero_finish(p, body, col, key)
	p.seam(PackedVector2Array([Vector2(-0.96, -0.24), Vector2(0.96, -0.24)]), col)
	# the button strip
	var strip := NbPainter.cut_rect(Rect2(-0.9, -0.46, 1.8, 0.16), 0.03)
	p.recess(strip, NbPainter.tone(col, -0.6), 0.03)
	var lit: int = NbHash.index(key, 3, 6)
	for i in 6:
		var bx: float = -0.84 + 0.2 * float(i)
		p.plate(NbPainter.cut_rect(Rect2(bx, -0.43, 0.15, 0.1), 0.015), col2 if i == lit else NbPainter.tone(metal, 1.0 - 0.2 * float(i % 2)), 0.02, 0.5)
	for i in 4:
		p.recess(NbPainter.cut_rect(Rect2(0.42 + 0.11 * float(i), -0.43, 0.06, 0.1), 0.01), metal, 0.012)
	# speakers
	var r: float = 0.36
	_speaker(p, Vector2(-0.6, 0.2), r, metal, col2, key)
	_speaker(p, Vector2(0.6, 0.2), r, metal, col2, key + 7)
	# the tape deck: a door, a window with two reels and the tape between, the VU meter under it
	var door := NbPainter.cut_rect(Rect2(-0.2, -0.16, 0.4, 0.38), 0.04)
	p.plate(door, NbPainter.tone(metal, 0.2), 0.05, 0.8)
	var win := NbPainter.cut_rect(Rect2(-0.16, -0.1, 0.32, 0.18), 0.03)
	p.recess(win, metal, 0.03)
	p.fill1(NbPainter.offset(win, -0.02)[0], NbPainter.tone(col2, -2.4))
	var spin: float = NbHash.range_f(key, 9, 0.0, TAU)
	for sx3 in [-1.0, 1.0]:
		var rc := Vector2(0.075 * sx3, -0.01)
		p.disc(rc, 0.06, NbPainter.tone(ink, 1.4))
		p.stroke(NbPainter.oval(rc, Vector2(0.04, 0.04), 12), p.inner_w(1.0), NbPainter.tone(col2, 0.6), true)
		for j in 3:
			var a: float = spin + TAU * float(j) / 3.0
			p.stroke(PackedVector2Array([rc, rc + Vector2(cos(a), sin(a)) * 0.035]), p.inner_w(1.2), NbPainter.tone(col2, 1.2))
	for piece in NbPainter.inside(NbPainter.oval(Vector2(-0.06, -0.06), Vector2(0.12, 0.04), 12, -0.3), win):
		p.fill1(piece, Color(NbPainter.HOT, 0.22))
	var level: int = 3 + NbHash.index(key, 11, 4)
	for i in 7:
		var on: bool = i < level
		var seg := NbPainter.cut_rect(Rect2(-0.16 + 0.047 * float(i), 0.12, 0.036, 0.06), 0.0)
		p.fill1(seg, NbPainter.tone(col2, 0.8) if on else NbPainter.tone(ink, 1.0))
		if on:
			p.glow((seg[0] + seg[2]) * 0.5, 0.035, col2, 0.3)
	for q in [Vector2(-0.96, -0.46), Vector2(0.96, -0.46), Vector2(-0.96, 0.56), Vector2(0.96, 0.56)]:
		p.bolt(q, 0.03, metal)
	if p.hero:
		p.stipple(body, 180, 0.007, Color(ink, 0.35), key + 5)
		p.cracks(body, Vector2(-1.0, 0.5), -0.4, 0.4, col, key * 3 + 1, 3, 0.6)
	# sound rings off the speakers
	for sx4 in [-1.0, 1.0]:
		for i in 2:
			var arc := PackedVector2Array()
			for q2 in 9:
				var a2: float = deg_to_rad(-32.0 + 64.0 * float(q2) / 8.0) + (0.0 if sx4 > 0.0 else PI)
				arc.append(Vector2(0.6 * sx4, 0.2) + Vector2(cos(a2), sin(a2)) * (0.5 + 0.06 * float(i)))
			p.stroke(arc, 0.05, Color(col2, 0.22 - 0.08 * float(i)))
	p.overspray(22, 1.0, 1.12, col, key)


## A manhole cover seen at a low angle: a broken asphalt collar with cracks, a frame ring, the lid with a raised stud grid, rings and
## an invented centre medallion, two pick slots and the rim gap glowing from below, and steam rising off the slots.
static func _manhole(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var lid_col: Color = metal.lerp(col, 0.4)
	var ink: Color = NbPainter.INK
	var c := Vector2(0.0, 0.18)
	var asphalt: PackedVector2Array = NbPainter.rough(NbPainter.oval(c, Vector2(1.06, 0.8), 28), 0.05, key, 1)
	p.plate(asphalt, NbPainter.tone(metal, -1.3), 0.08, 0.9)
	p.stipple(asphalt, 260 if p.hero else 90, 0.01, Color(NbPainter.tone(metal, 0.6), 0.5), key + 3)
	p.cracks(asphalt, Vector2(-0.9, 0.4), PI * 0.9, 0.4, NbPainter.tone(metal, -1.3), key * 5 + 1, 3, 0.7 if p.hero else 1.0)
	p.cracks(asphalt, Vector2(0.86, 0.1), -0.2, 0.3, NbPainter.tone(metal, -1.3), key * 5 + 2, 2, 0.7 if p.hero else 1.0)
	# the frame and the glowing gap
	var frame: PackedVector2Array = NbPainter.oval(c, Vector2(0.92, 0.67), 40)
	p.plate(frame, NbPainter.tone(metal, 0.3), 0.06, 0.8)
	var gap: PackedVector2Array = NbPainter.oval(c, Vector2(0.84, 0.61), 40)
	p.fill1(gap, NbPainter.tone(col2, -1.0))
	p.glow_poly(gap, 0.06, col2, 0.25)
	p.fill1(NbPainter.oval(c + Vector2(0.0, 0.025), Vector2(0.83, 0.6), 40), NbPainter.tone(col2, 1.2))
	# the lid
	var lid: PackedVector2Array = NbPainter.oval(c + Vector2(0.0, -0.02), Vector2(0.8, 0.58), 40)
	p.plate(lid, lid_col, 0.12, 0.8)
	hero_finish(p, lid, lid_col, key)
	var field: PackedVector2Array = NbPainter.oval(c + Vector2(0.0, -0.02), Vector2(0.68, 0.49), 36)
	p.seam(field, lid_col, true)
	var step: float = 0.1 if p.hero else 0.16
	var y: float = -0.5
	var row: int = 0
	while y <= 0.5:
		var x: float = -0.7 + (step * 0.5 if row % 2 == 1 else 0.0)
		while x <= 0.7:
			var q := c + Vector2(x, y * 0.72)
			var in_med: bool = Vector2(x / 0.3, y / 0.3).length() < 1.05
			if Geometry2D.is_point_in_polygon(q, NbPainter.offset(field, -0.03)[0]) and not in_med:
				var stud := NbPainter.oval(q, Vector2(step * 0.3, step * 0.2), 4)
				p.plate(stud, NbPainter.tone(lid_col, 0.4), step * 0.12, 0.5)
			x += step
		y += step
		row += 1
	# the medallion: an invented ring of eight teeth around a hex nut and a lit core
	var med_r := Vector2(0.24, 0.17)
	var med := PackedVector2Array()
	for i in 16:
		var a: float = TAU * float(i) / 16.0
		var rr: float = 1.0 if i % 2 == 0 else 0.8
		med.append(c + Vector2(cos(a) * med_r.x, sin(a) * med_r.y) * rr + Vector2(0.0, -0.02))
	p.plate(med, NbPainter.tone(lid_col, 0.6), 0.05, 0.7)
	p.plate(NbPainter.oval(c + Vector2(0.0, -0.02), Vector2(0.12, 0.085), 6, PI / 6.0), NbPainter.tone(metal, 0.9), 0.04, 0.6)
	p.glow(c + Vector2(0.0, -0.02), 0.08, col2, 0.45)
	p.disc(c + Vector2(0.0, -0.02), 0.03, NbPainter.tone(col2, 1.6))
	# pick slots, lit from below, and steam
	for sx in [-1.0, 1.0]:
		var sc: Vector2 = c + Vector2(0.48 * sx, -0.3)
		var slot := NbPainter.smooth(NbPainter.cut_rect(Rect2(sc.x - 0.08, sc.y - 0.025, 0.16, 0.05), 0.02), 1)
		p.recess(slot, lid_col, 0.015)
		p.fill1(NbPainter.offset(slot, -0.01)[0], NbPainter.tone(col2, 0.8))
		p.glow(sc, 0.12, col2, 0.4)
	var puffs: int = 7 if p.hero else 4
	for i in puffs:
		var t: float = float(i) / float(puffs - 1)
		var sx2: float = -1.0 if i % 2 == 0 else 1.0
		var pc := Vector2(0.48 * sx2 + NbHash.range_f(key, 60 + i, -0.12, 0.12) + 0.2 * t * sx2, -0.38 - 0.62 * t)
		var pr: float = 0.08 + 0.1 * t
		var puff: PackedVector2Array = NbPainter.rough(NbPainter.oval(pc, Vector2(pr * 1.3, pr), 14), pr * 0.2, key + i, 1)
		p.fill1(puff, Color(NbPainter.tone(col2, 1.4), 0.28 - 0.16 * t))
		p.stroke(NbPainter.moved(puff, NbPainter.LIGHT * pr * 0.2), p.inner_w(0.8), Color(NbPainter.HOT, 0.18 - 0.1 * t), true)
	if p.hero:
		p.pits(lid, 70, Vector2(0.006, 0.016), lid_col, key + 9)
		p.stipple(lid, 120, 0.006, Color(ink, 0.4), key + 13)
	p.overspray(18, 1.0, 1.12, col, key)


## A skateboard on the diagonal: wheels and trucks under the deck, the deck with its kicktails, dark grip tape (grit stipple) cut by a
## zigzag stripe showing the paint, and the truck bolts.
static func _skateboard(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = -0.62 + NbHash.range_f(key, 1, -0.08, 0.08)
	var metal: Color = NbPainter.tone(metal_of(col), 1.0)
	var ink: Color = NbPainter.INK
	# wheels and trucks peek out on both sides
	for tx in [-0.56, 0.56]:
		p.plate(xf(NbPainter.cut_rect(Rect2(tx - 0.1, -0.4, 0.2, 0.8), 0.05), a), metal, 0.05, 0.8)
		for sy in [-1.0, 1.0]:
			var wc: Vector2 = Vector2(tx, 0.4 * sy).rotated(a)
			p.plate(NbPainter.oval(wc, Vector2(0.13, 0.13), 18), NbPainter.tone(col2, 0.6), 0.06, 0.9)
			p.recess(NbPainter.oval(wc, Vector2(0.05, 0.05), 12), metal, 0.015)
			p.disc(wc + NbPainter.LIGHT * 0.07, 0.022, Color(NbPainter.HOT, 0.7))
	# the deck
	var deck: PackedVector2Array = xf(capsule(Vector2(-0.86, 0.0), Vector2(0.86, 0.0), 0.27, 12), a)
	p.plate(deck, col, 0.1)
	var grip: PackedVector2Array = NbPainter.offset(deck, -0.05)[0]
	p.fill1(grip, NbPainter.tone(ink, 0.8))
	p.fill(NbPainter.band(grip, -NbPainter.LIGHT * 0.05), Color(NbPainter.tone(ink, 2.4), 0.6))
	p.stipple(grip, 140, 0.007, Color(NbPainter.tone(metal, 1.2), 0.45), key + 2)
	# the zigzag stripe through the grip
	var zig := PackedVector2Array()
	var n: int = 7
	for i in n + 1:
		zig.append(Vector2(-0.6 + 1.2 * float(i) / float(n), 0.1 if i % 2 == 0 else -0.1))
	var stripe: PackedVector2Array = xf(zig, a)
	p.stroke(stripe, 0.12, NbPainter.tone(col2, -0.4))
	p.stroke(stripe, 0.07, col2)
	p.stroke(NbPainter.moved(stripe, NbPainter.LIGHT * 0.02), 0.02, NbPainter.tone(col2, 2.0))
	for tx2 in [-0.56, 0.56]:
		for b in [Vector2(-0.05, -0.1), Vector2(0.05, -0.1), Vector2(-0.05, 0.1), Vector2(0.05, 0.1)]:
			p.bolt(Vector2(tx2 + b.x, b.y).rotated(a), 0.022, metal)
	p.overspray(14, 1.0, 1.12, col, key)


## A traffic cone: a square rubber base seen from above the front, the cone with cylinder shading, two curved reflective bands with
## scuffs, a lit tip ring, dirt toward the bottom.
static func _traffic_cone(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var base := PackedVector2Array([Vector2(-0.7, 0.62), Vector2(0.7, 0.62), Vector2(0.92, 0.96), Vector2(-0.92, 0.96)])
	p.plate(base, NbPainter.tone(metal_of(col), -0.6), 0.06, 0.9)
	p.seam(PackedVector2Array([Vector2(-0.86, 0.9), Vector2(0.86, 0.9)]), metal_of(col))
	var cone := PackedVector2Array()
	for i in 9:
		var t: float = float(i) / 8.0
		cone.append(Vector2(lerpf(-0.13, 0.13, t), -0.96 - 0.04 * sin(t * PI)))
	for i in 13:
		var t2: float = float(i) / 12.0
		cone.append(Vector2(lerpf(0.6, -0.6, t2), 0.76 + 0.08 * sin(t2 * PI)))
	p.contour(cone)
	p.fill1(cone, col)
	_cyl(p, cone, -0.6, 0.6, col)
	p.fill(NbPainter.band(cone, NbPainter.LIGHT * 0.06), NbPainter.tone(col, -2.0))
	# reflective bands, curving round the cone
	for bi in 2:
		var y0: float = -0.5 + 0.5 * float(bi)
		var hgt: float = 0.2 + 0.02 * float(bi)
		var poly := PackedVector2Array()
		for i in 13:
			var x: float = lerpf(-1.0, 1.0, float(i) / 12.0)
			poly.append(Vector2(x, y0 + 0.06 * (1.0 - x * x)))
		for i in range(12, -1, -1):
			var x2: float = lerpf(-1.0, 1.0, float(i) / 12.0)
			poly.append(Vector2(x2, y0 + hgt + 0.07 * (1.0 - x2 * x2)))
		var refl: Color = NbPainter.HOT.lerp(col2, 0.3)
		for piece in NbPainter.inside(poly, cone):
			p.fill1(piece, refl)
			_cyl(p, piece, -0.6, 0.6, refl)
			p.stroke(piece, p.inner_w(1.0), Color(ink, 0.8), true)
			p.glow_poly(piece, 0.03, col2, 0.12)
		for s in 3:
			var sx: float = NbHash.range_f(key, 20 + bi * 4 + s, -0.25, 0.25)
			var sy: float = y0 + 0.08 + NbHash.range_f(key, 30 + bi * 4 + s, 0.0, 0.1)
			p.stroke(PackedVector2Array([Vector2(sx, sy), Vector2(sx + 0.1, sy - 0.03)]), p.inner_w(1.0), Color(ink, 0.45))
	p.stroke(PackedVector2Array([Vector2(-0.07, -0.86), Vector2(-0.38, 0.7)]), 0.035, Color(NbPainter.HOT, 0.55))
	p.glow(Vector2(0.0, -0.96), 0.14, col2, 0.4)
	p.stipple(PackedVector2Array([Vector2(-0.6, 0.45), Vector2(0.6, 0.45), Vector2(0.6, 0.84), Vector2(-0.6, 0.84)]), 40, 0.01, Color(ink, 0.4), key + 4)
	p.overspray(14, 1.0, 1.12, col, key)


## A fire hydrant: a domed bonnet with its pentagon nut, a flange ring, a cylinder body, two side outlets with caps on chains and a
## big front pumper cap, a bolted base flange.
static func _fire_hydrant(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	# side outlets behind the body
	for sx in [-1.0, 1.0]:
		var outlet: PackedVector2Array = NbPainter.moved(NbPainter.cut_rect(Rect2(-0.2, -0.13, 0.4, 0.26), 0.04), Vector2(0.5 * sx, 0.0))
		p.plate(outlet, NbPainter.tone(col, -0.3), 0.07, 0.9)
		var cap: PackedVector2Array = NbPainter.cut_rect(Rect2(0.68 * sx - 0.1, -0.18, 0.2, 0.36), 0.05)
		p.plate(cap, NbPainter.tone(col, 0.2), 0.06, 0.9)
		p.plate(NbPainter.oval(Vector2(0.8 * sx, 0.0), Vector2(0.07, 0.07), 5, -PI * 0.5), NbPainter.tone(metal, 0.8), 0.03, 0.6)
		var chain := PackedVector2Array()
		for i in 6:
			chain.append(Vector2((0.72 - 0.06 * float(i)) * sx, 0.18 + 0.2 * sin(float(i) / 5.0 * PI)))
		for i in chain.size():
			p.stroke(NbPainter.oval(chain[i], Vector2(0.03, 0.02), 8, 0.6 * float(i % 2)), p.inner_w(1.6), NbPainter.tone(metal, 0.8), true)
	# the body
	var body := NbPainter.cut_rect(Rect2(-0.36, -0.5, 0.72, 1.24), 0.03)
	p.contour(body)
	p.fill1(body, col)
	_cyl(p, body, -0.36, 0.36, col)
	hero_finish(p, body, col, key)
	p.seam(PackedVector2Array([Vector2(-0.36, 0.5), Vector2(0.36, 0.5)]), col)
	# bonnet, flange ring, the nut
	var ring := NbPainter.cut_rect(Rect2(-0.46, -0.6, 0.92, 0.14), 0.04)
	p.contour(ring)
	p.fill1(ring, NbPainter.tone(col, 0.2))
	_cyl(p, ring, -0.46, 0.46, NbPainter.tone(col, 0.2))
	for i in 5:
		p.bolt(Vector2(-0.36 + 0.18 * float(i), -0.53), 0.025, metal)
	var dome := PackedVector2Array()
	for i in 17:
		var a: float = PI + PI * float(i) / 16.0
		dome.append(Vector2(cos(a) * 0.38, -0.6 + sin(a) * 0.3))
	p.contour(dome)
	p.fill1(dome, col)
	_cyl(p, dome, -0.38, 0.38, col)
	p.disc(Vector2(-0.14, -0.78), 0.04, Color(NbPainter.HOT, 0.6))
	p.plate(NbPainter.oval(Vector2(0.0, -0.94), Vector2(0.1, 0.08), 5, -PI * 0.5), NbPainter.tone(metal, 0.8), 0.04, 0.7)
	# the pumper cap
	var pc := Vector2(0.0, 0.1)
	p.plate(NbPainter.oval(pc, Vector2(0.26, 0.26), 24), NbPainter.tone(col, 0.3), 0.08, 0.9)
	p.plate(NbPainter.oval(pc, Vector2(0.12, 0.12), 5, -PI * 0.5), NbPainter.tone(metal, 0.9), 0.04, 0.7)
	p.seam(NbPainter.oval(pc, Vector2(0.2, 0.2), 20), col, true)
	# a sticker of the accent on the body and the base flange
	var tag := NbPainter.cut_rect(Rect2(-0.24, 0.36, 0.3, 0.1), 0.01)
	p.fill1(xf(tag, -0.15, Vector2(0.06, 0.0)), NbPainter.tone(col2, 0.2))
	p.stroke(xf(tag, -0.15, Vector2(0.06, 0.0)), p.inner_w(1.0), ink, true)
	var base := NbPainter.cut_rect(Rect2(-0.52, 0.72, 1.04, 0.2), 0.04)
	p.plate(base, NbPainter.tone(col, -0.4), 0.06, 0.9)
	for i in 4:
		p.bolt(Vector2(-0.39 + 0.26 * float(i), 0.82), 0.03, metal)
	p.stipple(body, 50 if not p.hero else 160, 0.008, Color(ink, 0.35), key + 5)
	p.overspray(14, 1.0, 1.12, col, key)


## An invented crown tag painted as a graffiti piece: a three-point crown with a block extrusion, a fat outline in the accent, a lit
## fill with a shine stroke, balls on the points, a band of gems, sparkle stars and spray mist.
static func _tag_crown(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = -0.12 + NbHash.range_f(key, 1, -0.06, 0.06)
	var ink: Color = NbPainter.INK
	var mid_h: float = NbHash.range_f(key, 2, -0.82, -0.7)
	var crown := PackedVector2Array([Vector2(-0.78, 0.6), Vector2(-0.92, -0.42), Vector2(-0.46, -0.02), Vector2(0.0, mid_h),
		Vector2(0.46, -0.02), Vector2(0.92, -0.42), Vector2(0.78, 0.6)])
	crown = xf(NbPainter.rough(crown, 0.02, key, 1), a)
	# spray mist
	p.stipple(NbPainter.offset(crown, 0.18)[0], 80, 0.012, Color(col2, 0.35), key + 7)
	# the block extrusion down-right
	var ext := Vector2(0.09, 0.11)
	for i in 5:
		var sh: PackedVector2Array = NbPainter.moved(crown, ext * float(5 - i) / 5.0)
		p.contour(sh, 1.2)
		p.fill1(sh, NbPainter.tone(col2, -1.8 + 0.2 * float(i)))
	# the fat accent outline, then the fill
	p.fill1(NbPainter.offset(crown, 0.07)[0], col2)
	p.stroke(NbPainter.offset(crown, 0.07)[0], p.inner_w(1.4), ink, true)
	p.plate(crown, col, 0.14, 0.6)
	for piece in NbPainter.inside(xf(PackedVector2Array([Vector2(-1.1, -1.0), Vector2(1.1, -1.0), Vector2(1.1, 0.05), Vector2(-1.1, 0.12)]), a), crown):
		p.fill1(piece, Color(NbPainter.tone(col, 1.0), 0.35))
	# the band and gems
	var band_y: float = 0.3
	p.seam(xf(PackedVector2Array([Vector2(-0.8, band_y), Vector2(0.8, band_y)]), a), col)
	for gi in 3:
		var gc: Vector2 = Vector2(-0.4 + 0.4 * float(gi), 0.45).rotated(a)
		var gem := NbPainter.oval(gc, Vector2(0.08, 0.08), 4)
		p.plate(gem, NbPainter.tone(col2, 0.4 if gi == 1 else -0.2), 0.03, 0.6)
		p.disc(gc + NbPainter.LIGHT * 0.03, 0.015, NbPainter.HOT)
	# balls on the points
	for q in [Vector2(-0.92, -0.42), Vector2(0.0, mid_h), Vector2(0.92, -0.42)]:
		var bc: Vector2 = (q + Vector2(0.0, -0.1)).rotated(a)
		p.plate(NbPainter.oval(bc, Vector2(0.1, 0.1), 16), col2, 0.04, 0.8)
		p.disc(bc + NbPainter.LIGHT * 0.04, 0.025, NbPainter.HOT)
	# the shine stroke and sparkles
	p.stroke(xf(PackedVector2Array([Vector2(-0.7, 0.4), Vector2(-0.78, -0.18)]), a), 0.04, Color(NbPainter.HOT, 0.8))
	p.disc(Vector2(-0.69, 0.5).rotated(a), 0.025, Color(NbPainter.HOT, 0.8))
	for si in 2:
		var sc: Vector2 = Vector2(0.6 - 1.5 * float(si), -0.78 + 0.4 * float(si)) + Vector2(NbHash.range_f(key, 40 + si, -0.05, 0.05), 0.0)
		var star := PackedVector2Array()
		var sr: float = 0.13 - 0.03 * float(si)
		for i in 8:
			var ang: float = TAU * float(i) / 8.0
			star.append(sc + Vector2(cos(ang), sin(ang)) * (sr if i % 2 == 0 else sr * 0.22))
		p.contour(star, 0.6)
		p.fill1(star, NbPainter.HOT)
		p.glow(sc, sr, col2, 0.3)
	p.overspray(26, 0.95, 1.12, col, key)
