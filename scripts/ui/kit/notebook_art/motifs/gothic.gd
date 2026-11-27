extends NbMotifCategory
## NB1k: the "gothic" image category, cathedral-tech with no religious-org symbols (no crosses, no real sigils): a stone-and-steel
## gargoyle bot, a pointed-arch window with circuit tracery, a raven drone, a candelabra of neon candles, an iron key, a server coffin
## and a coil of thorn wire. Painted with NbPainter like the skull and robots; hero detail when `p.hero`.

## Weathered stone (tinted per motif with its paint colour) and the share of paint in it.
const STONE := NbPalette.H_B9B4A6
const STONE_TINT := 0.16


func _init() -> void:
	id = &"gothic"
	display_name = "Gothic"
	words = ["NIGHTFALL", "REQUIEM", "GRAVEYARD", "CRYPT", "ETERNAL", "VESPER", "HOLLOW", "CATACOMB", "OBSIDIAN", "NOCTURNE",
		"SHADOW", "WRAITH"]
	add_type(&"gargoyle_bot", Tier.HERO | Tier.MID)
	add_type(&"stained_window", Tier.HERO | Tier.MID, false)
	add_type(&"raven_drone", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"coffin_case", Tier.HERO | Tier.MID)
	add_type(&"candelabra", Tier.MID | Tier.SMALL, false)
	add_type(&"iron_key", Tier.MID | Tier.SMALL)
	add_type(&"thorn_wire", Tier.MID | Tier.SMALL)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id:
		&"gargoyle_bot":
			_gargoyle(p, col, col2, key)
		&"stained_window":
			_window(p, col, col2, key)
		&"raven_drone":
			_raven(p, col, col2, key)
		&"coffin_case":
			_coffin(p, col, col2, key)
		&"candelabra":
			_candelabra(p, col, col2, key)
		&"iron_key":
			_key(p, col, col2, key)
		_:
			_thorn_wire(p, col, col2, key)


## The stone of a motif painted in `col`.
static func stone_of(col: Color) -> Color:
	return STONE.lerp(col, STONE_TINT)


## A tapered band along the polyline `pts`: width `w0` at its start, `w1` at its end (a horn, a thorn, a feather).
static func taper(pts: PackedVector2Array, w0: float, w1: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n: int = pts.size()
	for i in n:
		var d: Vector2 = (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var nrm := Vector2(-d.y, d.x)
		var w: float = lerpf(w0, w1, float(i) / float(n - 1)) * 0.5
		left.append(pts[i] + nrm * w)
		right.append(pts[i] - nrm * w)
	right.reverse()
	left.append_array(right)
	return left


## The gargoyle bot, front on: ridged stone horns and bat ears, a stone head with a heavy steel brow plate, deep sockets with lit
## lenses, a snout with nostrils, an open mouth with fangs and tusks in a bolted steel jaw, cracks and a trace in the steel.
static func _gargoyle(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var stone: Color = stone_of(col)
	var metal: Color = NbPainter.tone(metal_of(col), 0.6)
	var ink: Color = NbPainter.INK
	var curl: float = NbHash.range_f(key, 1, -0.06, 0.06)
	# horns and ears behind the head
	for sx in [-1.0, 1.0]:
		var spine := NbPainter.smooth_line(PackedVector2Array([Vector2(0.34 * sx, -0.62), Vector2(0.62 * sx, -0.84), Vector2((0.9 + curl) * sx, -0.86),
			Vector2((1.02 + curl) * sx, -1.06)]), 2)
		var horn: PackedVector2Array = taper(spine, 0.3, 0.02)
		p.plate(horn, NbPainter.tone(stone, -0.4), 0.08, 0.9)
		for i in range(2, spine.size() - 2, 2):
			var d: Vector2 = (spine[i + 1] - spine[i - 1]).normalized()
			var nrm := Vector2(-d.y, d.x)
			var w: float = lerpf(0.3, 0.02, float(i) / float(spine.size() - 1)) * 0.5
			p.seam(PackedVector2Array([spine[i] + nrm * w * 0.9, spine[i] - nrm * w * 0.9]), stone)
		var ear := PackedVector2Array([Vector2(0.62 * sx, -0.34), Vector2(1.04 * sx, -0.5), Vector2(0.9 * sx, -0.22), Vector2(0.98 * sx, -0.06),
			Vector2(0.68 * sx, 0.06)])
		p.plate(ear, stone, 0.08, 0.9)
		p.recess(PackedVector2Array([Vector2(0.7 * sx, -0.28), Vector2(0.92 * sx, -0.4), Vector2(0.84 * sx, -0.14), Vector2(0.72 * sx, -0.04)]), stone, 0.03)
	# the head
	var head: PackedVector2Array = NbPainter.smooth(NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.8), Vector2(0.42, -0.74), Vector2(0.7, -0.44),
		Vector2(0.74, -0.04), Vector2(0.6, 0.3), Vector2(0.5, 0.72), Vector2(0.26, 0.96), Vector2(0.0, 1.0)])), 2)
	p.plate(head, stone, 0.18)
	hero_finish(p, head, stone, key)
	p.cracks(head, Vector2(-0.5, -0.6), PI * 0.4, 0.7, stone, key * 3 + 1, 4 if p.hero else 2, 0.6 if p.hero else 1.0)
	# cheek hollows
	for sx in [-1.0, 1.0]:
		var hollow := NbPainter.oval(Vector2(0.46 * sx, 0.18), Vector2(0.16, 0.2), 18, 0.3 * sx)
		p.fill1(hollow, Color(NbPainter.tone(stone, -1.6), 0.45))
	# sockets and lenses
	for sx in [-1.0, 1.0]:
		var sock := PackedVector2Array([Vector2(0.1 * sx, -0.3), Vector2(0.5 * sx, -0.4), Vector2(0.56 * sx, -0.16), Vector2(0.18 * sx, -0.06)])
		p.recess(NbPainter.smooth(sock, 1), stone, 0.06)
		var e := Vector2(0.34 * sx, -0.22)
		p.glow(e, 0.2, col2, 0.55)
		var lens := PackedVector2Array([e + Vector2(-0.14 * sx, 0.0), e + Vector2(0.12 * sx, -0.07), e + Vector2(0.1 * sx, 0.05)])
		p.fill1(lens, col2)
		var core: Array[PackedVector2Array] = NbPainter.offset(lens, -0.02)
		p.fill1(core[0] if core.size() > 0 else lens, NbPainter.tone(col2, 1.8))
		p.disc(e + Vector2(-0.02 * sx, -0.02), 0.016, NbPainter.HOT)
	# the steel brow plate
	var brow := NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.36), Vector2(0.3, -0.5), Vector2(0.66, -0.56), Vector2(0.7, -0.44), Vector2(0.36, -0.36),
		Vector2(0.0, -0.22)]))
	p.plate(brow, metal, 0.08, 0.9)
	p.seam(PackedVector2Array([Vector2(0.0, -0.36), Vector2(0.0, -0.24)]), metal)
	for sx in [-1.0, 1.0]:
		p.bolt(Vector2(0.56 * sx, -0.5), 0.025, metal)
		p.bolt(Vector2(0.22 * sx, -0.38), 0.022, metal)
	# the snout
	var snout := NbPainter.smooth(NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.2), Vector2(0.12, -0.12), Vector2(0.24, 0.12), Vector2(0.22, 0.26),
		Vector2(0.0, 0.3)])), 1)
	p.plate(snout, NbPainter.tone(stone, 0.3), 0.08, 0.8)
	for sx in [-1.0, 1.0]:
		p.recess(NbPainter.oval(Vector2(0.1 * sx, 0.2), Vector2(0.05, 0.035), 12, 0.4 * sx), stone, 0.02)
	# the steel jaw and the open mouth
	var jaw := NbPainter.sym(PackedVector2Array([Vector2(0.0, 0.36), Vector2(0.44, 0.34), Vector2(0.52, 0.56), Vector2(0.34, 0.9), Vector2(0.0, 0.96)]))
	p.plate(jaw, metal, 0.1, 0.9)
	p.panel_seams(jaw, metal, metal, key + 7, 2)
	var mouth := NbPainter.smooth(NbPainter.sym(PackedVector2Array([Vector2(0.0, 0.4), Vector2(0.36, 0.42), Vector2(0.3, 0.66), Vector2(0.0, 0.74)])), 1)
	p.recess(mouth, metal, 0.05)
	p.glow(Vector2(0.0, 0.58), 0.2, col2, 0.3)
	var fang_col: Color = NbPainter.tone(NbMotifArt.BONE.lerp(col, NbMotifArt.BONE_TINT), -0.2)
	var n: int = 5 if p.hero else 3
	for i in n:
		var t: float = (float(i) + 0.5) / float(n) * 2.0 - 1.0
		var x: float = t * 0.26
		var big: bool = i == 0 or i == n - 1
		var h: float = 0.16 if big else 0.08
		var w: float = 0.05 if big else 0.035
		p.plate(PackedVector2Array([Vector2(x - w, 0.42), Vector2(x + w, 0.42), Vector2(x, 0.42 + h)]), fang_col, 0.02, 0.6)
	for sx in [-1.0, 1.0]:
		var tusk := NbPainter.smooth_line(PackedVector2Array([Vector2(0.24 * sx, 0.72), Vector2(0.3 * sx, 0.56), Vector2(0.4 * sx, 0.44)]), 1)
		p.plate(taper(tusk, 0.09, 0.01), fang_col, 0.02, 0.7)
		p.bolt(Vector2(0.4 * sx, 0.78), 0.025, metal)
	var region: PackedVector2Array = NbPainter.offset(jaw, -0.04)[0]
	p.trace(region, Vector2(-0.2, 0.86), 0.0, 0.4, col2, key * 5 + 3, 0.7 if p.hero else 1.0)
	p.stipple(head, 80 if not p.hero else 260, 0.008, Color(ink, 0.3), key + 5)
	p.overspray(22, 1.0, 1.12, col, key)


## The lancet window outline (a pointed arch on a rectangle) of half-width `hw`, springline at `spring`, foot at `foot`.
static func lancet(hw: float, spring: float, foot: float, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.append(Vector2(-hw, foot))
	out.append(Vector2(hw, foot))
	var cx: float = hw - r
	var top: float = acos(clampf(-cx / r, -1.0, 1.0))
	for i in 13:
		var t: float = top * float(i) / 12.0
		out.append(Vector2(cx + cos(t) * r, spring - sin(t) * r))
	for i in range(11, -1, -1):
		var t2: float = top * float(i) / 12.0
		out.append(Vector2(-cx - cos(t2) * r, spring - sin(t2) * r))
	return out


## A pointed-arch window: a stone frame with a sill, the glass in panes of the paint and accent tones split by lead cames, two lancets
## under a rose of six lobes, circuit traces running through the tracery and a glow on the stone.
static func _window(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var stone: Color = stone_of(col)
	var ink: Color = NbPainter.INK
	var outer: PackedVector2Array = lancet(0.76, -0.16, 0.86, 1.0)
	var glass: PackedVector2Array = lancet(0.58, -0.16, 0.78, 0.82)
	p.glow_poly(glass, 0.24, col2, 0.18)
	p.plate(outer, stone, 0.16)
	hero_finish(p, outer, stone, key)
	for i in 5:
		var y: float = 0.66 - 0.3 * float(i)
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(-0.8, y), Vector2(0.8, y)]), outer):
			p.seam(piece, stone)
	p.recess(NbPainter.offset(glass, 0.03)[0], stone, 0.05)
	p.fill1(glass, NbPainter.tone(col2, -2.6))
	# panes: a grid in the glass, each a tone of the paint or the accent
	var rows: int = 7
	var cols_n: int = 4
	for r in rows:
		for c in cols_n:
			var x0: float = -0.58 + 1.16 * float(c) / float(cols_n)
			var y0: float = -1.0 + 1.78 * float(r) / float(rows)
			var cell := PackedVector2Array([Vector2(x0, y0), Vector2(x0 + 0.29, y0), Vector2(x0 + 0.29, y0 + 0.254), Vector2(x0, y0 + 0.254)])
			var h: float = NbHash.unit(key, 100 + r * 8 + c)
			var tint: Color = col2 if h < 0.55 else col
			var lift: float = NbHash.range_f(key, 140 + r * 8 + c, -1.0, 0.8)
			for piece in NbPainter.inside(cell, glass):
				p.fill1(piece, Color(NbPainter.tone(tint, lift), 0.9))
				p.fill(NbPainter.band(piece, NbPainter.LIGHT * -0.05), Color(NbPainter.HOT, 0.12))
			if (r + c) % 2 == 0:
				for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x0 + 0.29, y0 + 0.254)]), glass):
					p.stroke(piece, p.inner_w(1.2), ink)
	for r in rows + 1:
		var y: float = -1.0 + 1.78 * float(r) / float(rows)
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(-0.6, y), Vector2(0.6, y)]), glass):
			p.stroke(piece, p.inner_w(2.0), ink)
	for c in [-0.29, 0.29]:
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(c, -1.0), Vector2(c, 0.8)]), glass):
			p.stroke(piece, p.inner_w(2.0), ink)
	# the stone mullion and the two lancet heads
	var mull := NbPainter.cut_rect(Rect2(-0.05, -0.2, 0.1, 0.98), 0.0)
	p.plate(mull, stone, 0.04, 0.8)
	for sx in [-1.0, 1.0]:
		var head: PackedVector2Array = lancet(0.25, -0.06, 0.0, 0.4)
		var arch := PackedVector2Array()
		for i in range(2, head.size()):
			arch.append(head[i] + Vector2(0.29 * sx, 0.0))
		p.stroke(arch, 0.07, ink)
		p.stroke(arch, 0.045, NbPainter.tone(stone, 0.2))
		p.stroke(NbPainter.moved(arch, NbPainter.LIGHT * 0.01), 0.012, NbPainter.tone(stone, 1.6))
	# the rose: a stone ring with six lobes and a lit hub
	var rc := Vector2(0.0, -0.52)
	p.glow(rc, 0.3, col2, 0.4)
	for i in 6:
		var t: float = TAU * float(i) / 6.0 + PI / 6.0
		var lobe := NbPainter.oval(rc + Vector2(cos(t), sin(t)) * 0.13, Vector2(0.08, 0.08), 16)
		p.fill1(lobe, Color(NbPainter.tone(col, 0.6 if i % 2 == 0 else -0.2), 0.9))
		p.stroke(lobe, 0.03, ink, true)
	p.stroke(NbPainter.oval(rc, Vector2(0.24, 0.24), 28), 0.08, ink, true)
	p.stroke(NbPainter.oval(rc, Vector2(0.24, 0.24), 28), 0.05, NbPainter.tone(stone, 0.3), true)
	p.plate(NbPainter.oval(rc, Vector2(0.06, 0.06), 6), NbPainter.tone(col2, 0.8), 0.02, 0.7)
	p.disc(rc, 0.022, NbPainter.HOT)
	# circuit traces through the glass
	var lower: PackedVector2Array = NbPainter.offset(glass, -0.04)[0]
	for i in (4 if p.hero else 2):
		var sx2: float = -0.45 + 0.3 * float(i)
		p.trace(lower, Vector2(sx2, 0.7), -PI * 0.5 + NbHash.range_f(key, 20 + i, -0.4, 0.4), 0.6, col2, key * 3 + i, 0.7 if p.hero else 1.0)
	# the sill
	var sill := NbPainter.cut_rect(Rect2(-0.9, 0.84, 1.8, 0.16), 0.04)
	p.plate(sill, NbPainter.tone(stone, 0.3), 0.06, 0.9)
	if p.hero:
		p.cracks(outer, Vector2(0.62, 0.2), PI * 0.6, 0.6, stone, key * 7 + 1, 3, 0.6)
	p.overspray(18, 1.0, 1.12, col, key)


## A raven drone in profile on a cable: a body of layered metal feather plates, a folded wing with a joint bolt, a tail fan, a head
## with a sharp steel beak, a glowing lens eye and an antenna, gripping talons; status lights along the wing.
static func _raven(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var dark: Color = NbPainter.tone(col, -1.4)
	var ink: Color = NbPainter.INK
	# the perch cable
	var perch := NbPainter.smooth_line(PackedVector2Array([Vector2(-1.04, 0.6), Vector2(0.0, 0.66), Vector2(1.04, 0.58)]), 2)
	tube(p, perch, 0.06, NbPainter.tone(metal, -0.4))
	# tail fan
	for i in 4:
		var ta: float = 0.5 + 0.16 * float(i) + NbHash.range_f(key, 1, -0.05, 0.05)
		var base := Vector2(0.42, 0.24)
		var tip: Vector2 = base + Vector2(cos(ta), sin(ta)) * 0.66
		var feather: PackedVector2Array = taper(PackedVector2Array([base, base.lerp(tip, 0.5), tip]), 0.16, 0.06)
		p.plate(feather, NbPainter.tone(dark, -0.3 + 0.2 * float(i % 2)), 0.04, 0.8)
		p.seam(PackedVector2Array([base, tip]), dark)
	# talons
	for x in [-0.12, 0.12]:
		var leg := PackedVector2Array([Vector2(x, 0.4), Vector2(x - 0.04, 0.6)])
		tube(p, leg, 0.04, metal)
		for t in [-0.5, 0.0, 0.5]:
			var claw := NbPainter.smooth_line(PackedVector2Array([Vector2(x - 0.04, 0.6), Vector2(x - 0.04 + 0.1 * sin(t + 0.3) - 0.04, 0.64), Vector2(x - 0.04 + 0.12 * sin(t + 0.3) - 0.06, 0.7)]), 1)
			p.stroke(claw, 0.03, ink)
	# the body
	var body: PackedVector2Array = NbPainter.smooth(PackedVector2Array([Vector2(-0.52, -0.34), Vector2(-0.1, -0.42), Vector2(0.4, -0.2), Vector2(0.62, 0.16),
		Vector2(0.4, 0.38), Vector2(-0.1, 0.46), Vector2(-0.46, 0.28), Vector2(-0.6, 0.0)]), 2)
	p.plate(body, dark, 0.14)
	hero_finish(p, body, dark, key)
	for i in (6 if p.hero else 3):
		var y: float = -0.1 + 0.1 * float(i % 3)
		var x: float = -0.4 + 0.12 * floorf(float(i) / 3.0)
		p.stroke(NbPainter.smooth_line(PackedVector2Array([Vector2(x, y), Vector2(x + 0.06, y + 0.06), Vector2(x, y + 0.1)]), 1), p.inner_w(1.0), Color(ink, 0.6))
	# the folded wing: overlapping feather plates
	var wing_root := Vector2(-0.24, -0.2)
	for i in 5:
		var t: float = float(4 - i) / 4.0
		var tip := Vector2(0.86 - 0.12 * t, 0.12 + 0.12 * t)
		var root: Vector2 = wing_root + Vector2(0.1 * float(4 - i), 0.06 * float(4 - i))
		var feather: PackedVector2Array = taper(NbPainter.smooth_line(PackedVector2Array([root, root.lerp(tip, 0.5) + Vector2(0.0, -0.06), tip]), 1), 0.24, 0.05)
		p.plate(feather, NbPainter.tone(metal, 0.2 - 0.18 * float(i)), 0.05, 0.8)
		p.seam(PackedVector2Array([root.lerp(tip, 0.2), root.lerp(tip, 0.9)]), metal)
	var shoulder: PackedVector2Array = NbPainter.oval(Vector2(-0.14, -0.14), Vector2(0.2, 0.15), 20, 0.3)
	p.plate(shoulder, metal, 0.06, 0.8)
	p.bolt(Vector2(-0.14, -0.14), 0.035, metal)
	for i in 3:
		var lq := Vector2(0.06 + 0.16 * float(i), 0.0 + 0.04 * float(i))
		p.glow(lq, 0.05, col2, 0.6)
		p.disc(lq, 0.016, NbPainter.tone(col2, 1.6))
	# the head, beak, eye and antenna
	var hc := Vector2(-0.56, -0.44)
	var ant := NbPainter.smooth_line(PackedVector2Array([hc + Vector2(0.08, -0.16), hc + Vector2(0.18, -0.36), hc + Vector2(0.32, -0.5)]), 1)
	p.stroke(ant, 0.03, ink)
	p.stroke(ant, 0.014, metal)
	p.glow(ant[ant.size() - 1], 0.06, col2, 0.7)
	p.disc(ant[ant.size() - 1], 0.02, NbPainter.tone(col2, 1.6))
	var head: PackedVector2Array = NbPainter.oval(hc, Vector2(0.26, 0.22), 26, -0.2)
	p.plate(head, dark, 0.1)
	var beak := PackedVector2Array([hc + Vector2(-0.12, -0.12), hc + Vector2(-0.56, 0.04), hc + Vector2(-0.12, 0.1)])
	p.plate(beak, NbPainter.tone(metal, 0.8), 0.04, 0.9)
	p.seam(PackedVector2Array([hc + Vector2(-0.12, 0.0), hc + Vector2(-0.46, 0.04)]), metal)
	var eye: Vector2 = hc + Vector2(-0.02, -0.06)
	p.recess(NbPainter.oval(eye, Vector2(0.07, 0.07), 14), dark, 0.02)
	p.glow(eye, 0.14, col2, 0.6)
	p.disc(eye, 0.04, col2)
	p.disc(eye + NbPainter.LIGHT * 0.015, 0.014, NbPainter.HOT)
	p.overspray(16, 1.0, 1.12, col, key)


## A server coffin: the six-sided case with corner bolts and hinge plates, a recessed lid with rows of server blades (slots and
## status lights in the accent), a vent grille, a glowing status strip down the middle, panel seams and cables out of its foot.
static func _coffin(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var a: float = NbHash.range_f(key, 1, -0.1, 0.1)
	for i in 3:
		var x: float = -0.2 + 0.2 * float(i)
		var cable := NbPainter.smooth_line(PackedVector2Array([Vector2(x, 0.9), Vector2(x + 0.1, 1.0), Vector2(x + 0.28, 1.04), Vector2(x + 0.46, 1.0)]), 2)
		tube(p, xf(cable, a), 0.045, NbPainter.tone(col2, -0.9 + 0.3 * float(i)))
	var shape := PackedVector2Array([Vector2(-0.34, -1.0), Vector2(0.34, -1.0), Vector2(0.64, -0.46), Vector2(0.42, 0.96), Vector2(-0.42, 0.96),
		Vector2(-0.64, -0.46)])
	var case: PackedVector2Array = xf(shape, a)
	p.plate(case, col, 0.16)
	hero_finish(p, case, col, key)
	var lid: PackedVector2Array = NbPainter.offset(case, -0.1)[0]
	p.recess(lid, col, 0.04)
	p.fill1(NbPainter.offset(lid, -0.03)[0], NbPainter.tone(metal, -0.6))
	if p.hero:
		p.panel_seams(lid, metal, metal, key + 4, 4)
	# server blades
	var rows: int = 7 if p.hero else 5
	for r in rows:
		var y: float = -0.66 + 1.2 * float(r) / float(rows)
		var w: float = 0.42 - 0.08 * absf(float(r) - 1.2) / float(rows)
		var blade := xf(NbPainter.cut_rect(Rect2(-w, y, w * 2.0 - 0.12, 0.12), 0.015), a)
		p.plate(blade, NbPainter.tone(metal, 0.4), 0.03, 0.7)
		var slot := xf(NbPainter.cut_rect(Rect2(-w + 0.04, y + 0.035, w * 1.2, 0.05), 0.0), a)
		p.recess(slot, metal, 0.012)
		for j in 3:
			var on: bool = NbHash.unit(key, 60 + r * 4 + j) < 0.6
			var lq: Vector2 = Vector2(w - 0.32 + 0.07 * float(j), y + 0.06).rotated(a)
			if on:
				p.glow(lq, 0.04, col2, 0.6)
			p.disc(lq, 0.016, NbPainter.tone(col2, 1.4) if on else NbPainter.tone(metal, -1.0))
	# the vent grille at the head and the status strip
	for i in 5:
		var vy: float = -0.86 + 0.04 * float(i)
		p.recess(xf(NbPainter.cut_rect(Rect2(-0.2, vy, 0.4, 0.022), 0.0), a), col, 0.008)
	var strip := xf(NbPainter.cut_rect(Rect2(0.3, -0.62, 0.06, 1.3), 0.02), a)
	p.glow_poly(strip, 0.06, col2, 0.35)
	p.plate(strip, NbPainter.tone(col2, 0.4), 0.02, 0.6)
	# bolts and hinges
	for q in shape:
		p.bolt(q.rotated(a) * 0.9, 0.03, metal)
	for y in [-0.3, 0.5]:
		var hinge := xf(NbPainter.cut_rect(Rect2(-0.66, y, 0.12, 0.18), 0.02), a)
		p.plate(hinge, NbPainter.tone(metal, 0.8), 0.03, 0.8)
	p.stipple(case, 60 if not p.hero else 200, 0.008, Color(ink, 0.3), key + 5)
	p.overspray(18, 1.0, 1.12, col, key)


## A neon candle: a wax tube of the accent with a drip, its flame a lit teardrop with a hot core.
static func _candle(p: NbPainter, base: Vector2, h: float, col2: Color, key: int) -> void:
	var top: Vector2 = base + Vector2(0.0, -h)
	p.glow(top + Vector2(0.0, h * 0.4), 0.16, col2, 0.3)
	var stick := NbPainter.cut_rect(Rect2(base.x - 0.055, top.y, 0.11, h), 0.01)
	p.plate(stick, NbPainter.tone(col2, -0.2), 0.03, 0.8)
	p.stroke(PackedVector2Array([Vector2(base.x - 0.02, top.y + 0.02), Vector2(base.x - 0.02, base.y - 0.02)]), 0.02, Color(NbPainter.tone(col2, 2.0), 0.8))
	var dy: float = NbHash.range_f(key, 3, 0.1, 0.3) * h
	p.stroke(PackedVector2Array([top + Vector2(0.05, 0.0), top + Vector2(0.06, dy)]), 0.03, NbPainter.tone(col2, 0.6))
	var f: Vector2 = top + Vector2(0.0, -0.1)
	var flame := NbPainter.smooth(PackedVector2Array([f + Vector2(0.0, -0.13), f + Vector2(0.05, 0.0), f + Vector2(0.0, 0.07), f + Vector2(-0.05, 0.0)]), 2)
	p.glow(f, 0.2, col2, 0.55)
	p.fill1(flame, NbPainter.tone(col2, 1.0))
	p.fill1(NbPainter.offset(flame, -0.018)[0], NbPainter.tone(col2, 2.4))
	p.stroke(PackedVector2Array([top, top + Vector2(0.0, -0.04)]), 0.012, NbPainter.INK)


## A candelabra: a stepped foot, a knopped stem, two curled arms to drip cups, three neon candles (the middle one taller).
static func _candelabra(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = NbPainter.tone(metal_of(col), 0.8)
	var foot := PackedVector2Array([Vector2(-0.4, 0.98), Vector2(0.4, 0.98), Vector2(0.26, 0.84), Vector2(-0.26, 0.84)])
	p.plate(foot, metal, 0.06, 0.9)
	for sx in [-1.0, 1.0]:
		var arm := NbPainter.smooth_line(PackedVector2Array([Vector2(0.0, 0.2), Vector2(0.3 * sx, 0.3), Vector2(0.6 * sx, 0.16), Vector2(0.64 * sx, -0.1)]), 2)
		tube(p, arm, 0.07, metal)
		var curl := NbPainter.smooth_line(PackedVector2Array([Vector2(0.34 * sx, 0.3), Vector2(0.4 * sx, 0.44), Vector2(0.3 * sx, 0.48), Vector2(0.26 * sx, 0.4)]), 2)
		tube(p, curl, 0.035, metal)
	var stem := PackedVector2Array([Vector2(0.0, 0.84), Vector2(0.0, -0.3)])
	tube(p, stem, 0.09, metal)
	for y in [0.62, 0.22]:
		p.plate(NbPainter.oval(Vector2(0.0, y), Vector2(0.1, 0.06), 16), metal, 0.03, 0.8)
	for c in [Vector2(-0.64, -0.1), Vector2(0.0, -0.3), Vector2(0.64, -0.1)]:
		p.plate(PackedVector2Array([c + Vector2(-0.14, -0.04), c + Vector2(0.14, -0.04), c + Vector2(0.08, 0.06), c + Vector2(-0.08, 0.06)]), metal, 0.03, 0.8)
	_candle(p, Vector2(-0.64, -0.14), 0.4, col2, key + 1)
	_candle(p, Vector2(0.64, -0.14), 0.4, col2, key + 2)
	_candle(p, Vector2(0.0, -0.34), 0.5, col2, key + 3)
	p.overspray(12, 1.0, 1.12, col, key)


## An iron key on the diagonal: a ring bow with an inner ring, three spikes and a lit gem; a collared shaft; a notched bit with a
## glowing data strip.
static func _key(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = -0.78 + NbHash.range_f(key, 1, -0.08, 0.08)
	var metal: Color = NbPainter.tone(metal_of(col), 0.4)
	var bc: Vector2 = Vector2(-0.6, 0.0).rotated(a)
	for i in 3:
		var t: float = a + PI + (float(i) - 1.0) * 0.7
		var dir := Vector2(cos(t), sin(t))
		var spike := PackedVector2Array([bc + dir.rotated(0.22) * 0.3, bc + dir * 0.5, bc + dir.rotated(-0.22) * 0.3])
		p.plate(spike, metal, 0.03, 0.8)
	var shaft := xf(PackedVector2Array([Vector2(-0.34, 0.0), Vector2(0.98, 0.0)]), a)
	tube(p, shaft, 0.17, metal)
	for x in [-0.26, 0.24]:
		p.plate(xf(NbPainter.cut_rect(Rect2(x, -0.13, 0.09, 0.26), 0.02), a), NbPainter.tone(metal, 0.4), 0.03, 0.8)
	var bit := xf(PackedVector2Array([Vector2(0.44, 0.04), Vector2(1.0, 0.04), Vector2(1.0, 0.46), Vector2(0.88, 0.46), Vector2(0.88, 0.3),
		Vector2(0.76, 0.3), Vector2(0.76, 0.54), Vector2(0.6, 0.54), Vector2(0.6, 0.36), Vector2(0.44, 0.36)]), a)
	p.plate(bit, col, 0.08, 0.9)
	var data := xf(NbPainter.cut_rect(Rect2(0.5, 0.12, 0.44, 0.06), 0.0), a)
	p.glow_poly(data, 0.04, col2, 0.4)
	p.fill1(data, NbPainter.tone(col2, 1.0))
	var ring := NbPainter.oval(bc, Vector2(0.34, 0.34), 28)
	ring.append(ring[0])
	tube(p, ring, 0.17, metal)
	var inner := NbPainter.oval(bc, Vector2(0.17, 0.17), 20)
	inner.append(inner[0])
	tube(p, inner, 0.045, NbPainter.tone(metal, 0.6))
	p.glow(bc, 0.16, col2, 0.5)
	p.plate(NbPainter.oval(bc, Vector2(0.075, 0.075), 6, a), NbPainter.tone(col2, 0.4), 0.025, 0.7)
	p.disc(bc + NbPainter.LIGHT * 0.025, 0.016, NbPainter.HOT)
	if p.hero:
		p.pits(ring, 30, Vector2(0.004, 0.009), metal, key + 3)
	p.overspray(12, 1.0, 1.12, col, key)


## A coil of thorn wire on the diagonal: a twisted strand looping round in front and behind (back halves darker), curved thorns with
## lit tips along it.
static func _thorn_wire(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = -0.5 + NbHash.range_f(key, 1, -0.08, 0.08)
	var metal: Color = NbPainter.tone(metal_of(col), 0.6)
	var loops: int = 5
	var pts := PackedVector2Array()
	var n: int = loops * 24
	for i in n + 1:
		var t: float = float(i) / float(n)
		var ang: float = TAU * float(loops) * t
		pts.append(Vector2(lerpf(-0.7, 0.7, t) + sin(ang) * 0.24, cos(ang) * 0.46))
	# the twisted core strand through the coil, with its thorns, drawn between the back and front halves
	var core := PackedVector2Array()
	var core2 := PackedVector2Array()
	for i in 41:
		var t2: float = float(i) / 40.0
		var x: float = lerpf(-1.04, 1.04, t2)
		core.append(Vector2(x, sin(t2 * TAU * 6.0) * 0.025).rotated(a))
		core2.append(Vector2(x, -sin(t2 * TAU * 6.0) * 0.025).rotated(a))
	# back halves first (cos < 0 after the turn: the far side), then the fronts
	for pass_i in 2:
		var run := PackedVector2Array()
		for i in pts.size():
			var ang2: float = TAU * float(loops) * float(i) / float(n)
			var front: bool = sin(ang2) >= 0.0
			if front == (pass_i == 1):
				run.append(pts[i].rotated(a))
			elif run.size() > 1:
				tube(p, run, 0.06, NbPainter.tone(metal, -1.0) if pass_i == 0 else metal)
				run = PackedVector2Array()
			else:
				run = PackedVector2Array()
		if run.size() > 1:
			tube(p, run, 0.06, NbPainter.tone(metal, -1.0) if pass_i == 0 else metal)
		if pass_i == 0:
			_core(p, core, core2, col, col2, metal, key, a)


## The core strand of the thorn wire: two twisted wires and curved thorns along them, some tips lit.
static func _core(p: NbPainter, core: PackedVector2Array, core2: PackedVector2Array, col: Color, col2: Color, metal: Color, key: int, a: float) -> void:
	tube(p, core, 0.05, NbPainter.tone(metal, -0.4))
	tube(p, core2, 0.04, NbPainter.tone(metal, 0.4))
	var d := Vector2(1.0, 0.0).rotated(a)
	var thorns: int = 12 if p.hero else 8
	for i in thorns:
		var q: Vector2 = Vector2(lerpf(-0.9, 0.9, (float(i) + 0.5) / float(thorns)), 0.0).rotated(a)
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var nrm := Vector2(-d.y, d.x) * side
		var tip: Vector2 = q + nrm * 0.2 + d * 0.08
		var thorn: PackedVector2Array = taper(NbPainter.smooth_line(PackedVector2Array([q - d * 0.03, q + nrm * 0.1, tip]), 1), 0.09, 0.008)
		p.plate(thorn, NbPainter.tone(col, -0.4), 0.025, 0.7)
		if NbHash.unit(key, 30 + i) < 0.5:
			p.glow(tip, 0.06, col2, 0.6)
			p.disc(tip, 0.014, NbPainter.tone(col2, 1.8))
	p.overspray(12, 1.0, 1.12, col, key)
