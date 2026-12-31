extends NbMotifCategory
## NB1j: the "medical" image category (street clinic, not a hospital brand): a syringe, a capsule with a tablet, a heart-monitor
## screen with its trace, a DNA helix, a biohazard badge, a staff with a cable serpent (rod-of-asclepius style), an implant chip with
## filaments and a med patch. The patch's plus is magenta, never red (no Red Cross emblem); no red at all.

## The plus on the med patch (designer 2026-11-26: "med-patch with a magenta cross plus, not red").
const PLUS_MAGENTA := NbPalette.H_FF3DA8


func _init() -> void:
	id = &"medical"
	display_name = "Medical"
	words = ["TRIAGE", "FLATLINE", "VITALS", "CLINIC", "IMPLANT", "PATCH UP", "MEDIC", "CODE BLUE", "RECOVERY", "BIOHAZARD",
		"QUARANTINE", "SUTURE", "DOSE"]
	add_type(&"syringe", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"biohazard", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"dna", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"staff", Tier.HERO | Tier.MID, false)
	add_type(&"heart_monitor", Tier.HERO | Tier.MID)
	add_type(&"capsule", Tier.MID | Tier.SMALL)
	add_type(&"implant", Tier.MID | Tier.SMALL)
	add_type(&"med_patch", Tier.MID | Tier.SMALL)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id:
		&"syringe":
			_syringe(p, col, col2, key)
		&"biohazard":
			_biohazard(p, col, col2, key)
		&"dna":
			_dna(p, col, col2, key)
		&"staff":
			_staff(p, col, col2, key)
		&"heart_monitor":
			_heart_monitor(p, col, col2, key)
		&"capsule":
			_capsule(p, col, col2, key)
		&"implant":
			_implant(p, col, col2, key)
		_:
			_med_patch(p, col, col2, key)


## A syringe on the diagonal: thumb pad, plunger rod, finger flange, a glass barrel (the dose in the accent, its meniscus, graduation
## marks, a highlight, bubbles on the hero), the hub and a needle with a glowing drop.
static func _syringe(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = -0.75 + NbHash.range_f(key, 1, -0.08, 0.08)
	var metal: Color = NbPainter.tone(metal_of(col), 1.2)
	var ink: Color = NbPainter.INK
	var needle := xf(PackedVector2Array([Vector2(0.66, 0.0), Vector2(1.08, 0.0)]), a)
	p.stroke(needle, 0.05, ink)
	p.stroke(needle, 0.022, NbPainter.tone(metal, 0.8))
	p.stroke(NbPainter.moved(needle, NbPainter.LIGHT * 0.006), 0.008, NbPainter.HOT)
	var tip: Vector2 = Vector2(1.1, 0.0).rotated(a)
	p.glow(tip + Vector2(0.0, 0.04), 0.07, col2, 0.6)
	p.plate(NbPainter.oval(tip + Vector2(0.0, 0.05), Vector2(0.025, 0.035), 10), col2, 0.01, 0.4)
	p.plate(xf(PackedVector2Array([Vector2(0.5, -0.1), Vector2(0.7, -0.04), Vector2(0.7, 0.04), Vector2(0.5, 0.1)]), a), metal, 0.03, 0.8)
	p.plate(xf(NbPainter.cut_rect(Rect2(-0.96, -0.05, 0.56, 0.1), 0.01), a), NbPainter.tone(metal, -0.2), 0.03, 0.8)
	p.plate(xf(NbPainter.smooth(NbPainter.cut_rect(Rect2(-1.04, -0.2, 0.1, 0.4), 0.04), 1), a), col, 0.04, 0.8)
	var barrel := xf(NbPainter.cut_rect(Rect2(-0.42, -0.2, 0.94, 0.4), 0.03), a)
	p.contour(barrel)
	p.fill1(barrel, Color(NbPainter.tone(col2, -2.6), 1.0))
	var level: float = NbHash.range_f(key, 2, -0.2, 0.1)
	var dose := xf(NbPainter.cut_rect(Rect2(level, -0.17, 0.5 - level, 0.34), 0.0), a)
	p.fill1(dose, Color(col2, 0.85))
	p.fill(NbPainter.band(dose, Vector2(0.0, 0.06).rotated(a)), Color(NbPainter.tone(col2, -1.0), 0.6))
	p.stroke(xf(PackedVector2Array([Vector2(level, -0.14), Vector2(level + 0.03, 0.0), Vector2(level, 0.14)]), a), p.inner_w(1.6), NbPainter.tone(col2, 1.8))
	p.plate(xf(NbPainter.cut_rect(Rect2(level - 0.08, -0.15, 0.08, 0.3), 0.01), a), NbPainter.tone(metal, -0.6), 0.02, 0.6)
	if p.hero:
		for i in 7:
			var b := Vector2(NbHash.range_f(key, 10 + i, level + 0.05, 0.46), NbHash.range_f(key, 20 + i, -0.1, 0.1)).rotated(a)
			var r: float = NbHash.range_f(key, 30 + i, 0.008, 0.02)
			p.stroke(NbPainter.oval(b, Vector2(r, r), 8), p.inner_w(0.5), Color(NbPainter.HOT, 0.6), true)
	for i in (9 if p.hero else 5):
		var x: float = -0.32 + 0.09 * float(i) * (5.0 / 9.0 if p.hero else 1.0) * 1.8
		if x > 0.46:
			break
		var long: bool = i % 2 == 0
		p.stroke(xf(PackedVector2Array([Vector2(x, -0.17), Vector2(x, -0.17 + (0.12 if long else 0.07))]), a), p.inner_w(1.0), Color(ink, 0.85))
	p.stroke(xf(PackedVector2Array([Vector2(-0.36, -0.11), Vector2(0.46, -0.11)]), a), 0.03, Color(NbPainter.HOT, 0.45))
	p.stroke(barrel, p.inner_w(1.2), NbPainter.tone(col2, 0.6), true)
	p.plate(xf(NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.5, -0.36, 0.1, 0.72), 0.04), 1), a), col, 0.05, 0.9)
	hero_finish(p, xf(NbPainter.cut_rect(Rect2(-0.5, -0.36, 0.1, 0.72), 0.04), a), col, key)
	p.overspray(12, 1.0, 1.12, col, key)


## The biohazard badge: a round plate ringed with hazard stripes, the three-crescent symbol in raised paint with its inner ring and a
## centre hole, bolts on the rim.
static func _biohazard(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var disc := NbPainter.oval(Vector2.ZERO, Vector2(0.98, 0.98), 48)
	p.plate(disc, NbPainter.tone(col2, -1.8), 0.14)
	hero_finish(p, disc, NbPainter.tone(col2, -1.8), key)
	var ring_in := NbPainter.oval(Vector2.ZERO, Vector2(0.8, 0.8), 48)
	for i in 24:
		var a0: float = TAU * float(i) / 24.0
		if i % 2 == 0:
			var wedge := PackedVector2Array([Vector2(cos(a0), sin(a0)) * 0.94, Vector2(cos(a0 + 0.2), sin(a0 + 0.2)) * 0.94, Vector2(cos(a0 + 0.32), sin(a0 + 0.32)) * 0.8, Vector2(cos(a0 + 0.12), sin(a0 + 0.12)) * 0.8])
			p.fill1(wedge, NbPainter.tone(col2, 0.4))
	p.stroke(ring_in, p.outer_w(0.8), ink, true)
	p.recess(NbPainter.oval(Vector2.ZERO, Vector2(0.78, 0.78), 48), NbPainter.tone(col2, -2.2), 0.05)
	# the symbol: three crescents (a disc less an offset disc and the centre), a ring through them
	var sym_col: Color = col
	var ring := NbPainter.oval(Vector2.ZERO, Vector2(0.36, 0.36), 40)
	p.stroke(ring, 0.1, ink, true)
	p.stroke(ring, 0.06, NbPainter.tone(sym_col, -0.4), true)
	var centre := NbPainter.oval(Vector2.ZERO, Vector2(0.1, 0.1), 20)
	for i in 3:
		var d := Vector2.from_angle(-PI * 0.5 + TAU * float(i) / 3.0)
		var outer := NbPainter.oval(d * 0.3, Vector2(0.34, 0.34), 36)
		var cut := NbPainter.oval(d * 0.42, Vector2(0.25, 0.25), 36)
		for cres in Geometry2D.clip_polygons(outer, cut):
			if Geometry2D.is_polygon_clockwise(cres):
				continue
			for piece in Geometry2D.clip_polygons(cres, NbPainter.oval(Vector2.ZERO, Vector2(0.13, 0.13), 20)):
				if Geometry2D.is_polygon_clockwise(piece):
					continue
				p.plate(piece, sym_col, 0.06, 0.8)
				hero_finish(p, piece, sym_col, key + i)
	p.recess(centre, NbPainter.tone(col2, -2.0), 0.03)
	p.glow(Vector2.ZERO, 0.12, col2, 0.4)
	for i in 4:
		p.bolt(Vector2.from_angle(PI * 0.25 + PI * 0.5 * float(i)) * 0.87, 0.035, metal_of(col))
	p.stipple(disc, 80 if not p.hero else 260, 0.008, Color(ink, 0.35), key + 3)
	p.overspray(14, 1.0, 1.12, col, key)


## A DNA double helix, tilted: two strands turning about each other (the back halves darker, under the rungs), base-pair rungs in two
## colours between them, the front halves over the rungs with a light.
static func _dna(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var tilt: float = 0.35 + NbHash.range_f(key, 1, -0.1, 0.1)
	var amp: float = 0.34
	var turns: float = 1.6
	var n: int = 64
	var segs: Array = [[], []]  # per strand: [PackedVector2Array segment, front: bool]
	for s in 2:
		var cur := PackedVector2Array()
		var front_prev: bool = true
		for i in n + 1:
			var y: float = lerpf(-0.98, 0.98, float(i) / float(n))
			var ph: float = (y + 1.0) * turns * PI + float(s) * PI
			var q := Vector2(amp * sin(ph), y).rotated(tilt)
			var front: bool = cos(ph) > 0.0
			if i > 0 and front != front_prev:
				cur.append(q)
				segs[s].append([cur, front_prev])
				cur = PackedVector2Array()
			cur.append(q)
			front_prev = front
		segs[s].append([cur, front_prev])
	var strand_cols: Array[Color] = [col, NbPainter.tone(col, -0.6)]
	for s in 2:
		for sg in segs[s]:
			if not sg[1] and (sg[0] as PackedVector2Array).size() > 1:
				tube(p, sg[0], 0.1, NbPainter.tone(strand_cols[s], -1.2))
	var rungs: int = 11 if p.hero else 8
	for i in rungs:
		var y2: float = lerpf(-0.86, 0.86, float(i) / float(rungs - 1))
		var ph2: float = (y2 + 1.0) * turns * PI
		var l := Vector2(amp * sin(ph2), y2).rotated(tilt)
		var r := Vector2(-amp * sin(ph2), y2).rotated(tilt)
		if l.distance_to(r) < 0.08:
			continue
		var m: Vector2 = (l + r) * 0.5
		var depth: float = absf(cos(ph2))
		var w: float = 0.06
		p.plate(capsule(l, m, w * 0.5), NbPainter.tone(col2, -0.3 - 0.5 * (1.0 - depth)), 0.02, 0.6)
		p.plate(capsule(m, r, w * 0.5), NbPainter.tone(col2, -1.4 - 0.5 * (1.0 - depth)), 0.02, 0.6)
		p.stroke(PackedVector2Array([m + (r - l).orthogonal().normalized() * 0.03, m - (r - l).orthogonal().normalized() * 0.03]), p.inner_w(1.0), NbPainter.INK)
	for s in 2:
		for sg in segs[s]:
			if sg[1] and (sg[0] as PackedVector2Array).size() > 1:
				tube(p, sg[0], 0.12, strand_cols[s])
	if p.hero:
		for s in 2:
			for sg in segs[s]:
				var pts: PackedVector2Array = sg[0]
				for j in range(2, pts.size() - 1, 4):
					if sg[1]:
						p.stroke(PackedVector2Array([pts[j] + Vector2(-0.05, 0.0).rotated(tilt), pts[j] + Vector2(0.05, 0.0).rotated(tilt)]), p.inner_w(0.7), Color(NbPainter.INK, 0.6))
	p.glow(Vector2(0.0, -0.98).rotated(tilt), 0.1, col2, 0.4)
	p.overspray(14, 1.0, 1.12, col, key)


## A staff with a cable serpent coiled round it (rod-of-asclepius style): a tapered rod with ring bands and a capped top, the
## segmented serpent passing behind and in front of it, its head at the top with a lit eye.
static func _staff(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = NbPainter.tone(metal_of(col), 0.6)
	var ink: Color = NbPainter.INK
	var n: int = 56
	var body := PackedVector2Array()
	var fronts: Array[bool] = []
	for i in n + 1:
		var t: float = float(i) / float(n)
		var y: float = lerpf(0.9, -0.5, t)
		var ph: float = t * 2.25 * TAU
		body.append(Vector2(0.3 * sin(ph) * (0.7 + 0.3 * t), y))
		fronts.append(cos(ph) > 0.0)
	var back_parts: Array[PackedVector2Array] = []
	var front_parts: Array[PackedVector2Array] = []
	var cur := PackedVector2Array([body[0]])
	for i in range(1, body.size()):
		cur.append(body[i])
		if fronts[i] != fronts[i - 1] or i == body.size() - 1:
			if fronts[i - 1]:
				front_parts.append(cur)
			else:
				back_parts.append(cur)
			cur = PackedVector2Array([body[i]])
	var snake: Color = col2
	for part in back_parts:
		tube(p, part, 0.13, NbPainter.tone(snake, -1.4))
	# the rod
	var rod := PackedVector2Array([Vector2(-0.07, -0.86), Vector2(0.07, -0.86), Vector2(0.05, 1.0), Vector2(-0.05, 1.0)])
	p.plate(rod, metal, 0.05, 0.9)
	hero_finish(p, rod, metal, key)
	for y in [-0.6, -0.1, 0.4, 0.84]:
		p.plate(NbPainter.cut_rect(Rect2(-0.1, y - 0.03, 0.2, 0.06), 0.015), NbPainter.tone(col, -0.2), 0.02, 0.6)
	p.plate(NbPainter.oval(Vector2(0.0, -0.9), Vector2(0.11, 0.09), 18), col, 0.04, 0.8)
	p.glow(Vector2(0.0, -0.92), 0.1, col2, 0.4)
	for part in front_parts:
		tube(p, part, 0.15, snake)
		for j in range(1, part.size() - 1, 2):
			var dir: Vector2 = (part[j + 1] - part[j - 1]).normalized().orthogonal()
			p.stroke(PackedVector2Array([part[j] + dir * 0.07, part[j] - dir * 0.07]), p.inner_w(1.0), Color(ink, 0.75))
	# the head at the top end, turned toward the viewer's left
	var hp: Vector2 = body[body.size() - 1] + Vector2(-0.04, -0.12)
	var head := NbPainter.smooth(PackedVector2Array([hp + Vector2(-0.24, 0.0), hp + Vector2(-0.08, -0.1), hp + Vector2(0.12, -0.08), hp + Vector2(0.14, 0.06), hp + Vector2(-0.06, 0.1)]), 2)
	p.plate(head, snake, 0.05, 0.9)
	p.seam(PackedVector2Array([hp + Vector2(-0.22, 0.02), hp + Vector2(0.0, 0.04)]), snake)
	var eye: Vector2 = hp + Vector2(-0.02, -0.03)
	p.disc(eye, 0.035, ink)
	p.glow(eye, 0.06, col, 0.6)
	p.disc(eye, 0.016, NbPainter.tone(col, 1.8))
	p.stroke(PackedVector2Array([hp + Vector2(-0.24, 0.02), hp + Vector2(-0.33, 0.04), hp + Vector2(-0.37, 0.0)]), p.inner_w(1.2), NbPainter.tone(col, 0.6))
	p.overspray(12, 1.0, 1.12, col, key)


## A heart-monitor screen: a bevelled case, a dark screen with a grid, the glowing trace (flat, a small bump, the spike, a wave),
## readout blocks and a status light, knobs under it.
static func _heart_monitor(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var case := NbPainter.smooth(NbPainter.cut_rect(Rect2(-1.0, -0.72, 2.0, 1.4), 0.16), 1)
	p.plate(case, col, 0.18)
	hero_finish(p, case, col, key)
	var scr := NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.86, -0.58, 1.34, 0.9), 0.08), 1)
	p.recess(NbPainter.offset(scr, 0.04)[0], NbPainter.tone(col, -1.0), 0.04)
	p.fill1(scr, NbPainter.tone(col2, -3.0))
	var gap: float = 0.09 if p.hero else 0.15
	var gx: float = -0.86 + gap
	while gx < 0.48:
		p.stroke(PackedVector2Array([Vector2(gx, -0.56), Vector2(gx, 0.3)]), p.inner_w(0.5), Color(col2, 0.2))
		gx += gap
	var gy: float = -0.58 + gap
	while gy < 0.32:
		p.stroke(PackedVector2Array([Vector2(-0.84, gy), Vector2(0.46, gy)]), p.inner_w(0.5), Color(col2, 0.2))
		gy += gap
	var base_y: float = -0.06
	var trace := PackedVector2Array()
	var beat: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.09, -0.06), Vector2(0.12, 0.0), Vector2(0.16, 0.0), Vector2(0.18, 0.06), Vector2(0.22, -0.4), Vector2(0.26, 0.2), Vector2(0.29, 0.0), Vector2(0.36, 0.0), Vector2(0.41, -0.09), Vector2(0.46, 0.0), Vector2(0.62, 0.0)]
	var x0: float = -0.84 + NbHash.range_f(key, 1, 0.0, 0.08)
	while x0 < 0.48:
		for b in beat:
			if x0 + b.x > 0.46:
				break
			trace.append(Vector2(x0 + b.x, base_y + b.y))
		x0 += 0.62
	p.stroke(trace, 0.09, Color(col2, 0.2))
	p.stroke(trace, 0.045, Color(col2, 0.5))
	p.stroke(trace, 0.02, NbPainter.tone(col2, 1.6))
	var last: Vector2 = trace[trace.size() - 1]
	p.glow(last, 0.08, col2, 0.7)
	p.disc(last, 0.02, NbPainter.HOT)
	for piece in NbPainter.inside(NbPainter.oval(Vector2(-0.5, -0.46), Vector2(0.34, 0.08), 16, -0.2), scr):
		p.fill1(piece, Color(NbPainter.HOT, 0.16))
	# the side readouts and the knobs
	for i in 3:
		var y: float = -0.54 + 0.2 * float(i)
		p.recess(NbPainter.cut_rect(Rect2(0.58, y, 0.32, 0.14), 0.02), col, 0.02)
		var w: float = NbHash.range_f(key, 5 + i, 0.1, 0.24)
		p.fill1(NbPainter.cut_rect(Rect2(0.62, y + 0.04, w, 0.06), 0.0), Color(col2, 0.8 - 0.2 * float(i)))
	p.glow(Vector2(0.74, 0.18), 0.08, col2, 0.6)
	p.disc(Vector2(0.74, 0.18), 0.03, NbPainter.tone(col2, 1.6))
	for i in 3:
		var kx: float = -0.6 + 0.3 * float(i)
		p.plate(NbPainter.oval(Vector2(kx, 0.5), Vector2(0.08, 0.08), 18), NbPainter.tone(metal, 0.8), 0.03, 0.7)
		p.stroke(PackedVector2Array([Vector2(kx, 0.5), Vector2(kx, 0.5) + Vector2.from_angle(NbHash.range_f(key, 9 + i, 0.0, TAU)) * 0.06]), p.inner_w(1.2), ink)
	for q in [Vector2(-0.9, -0.62), Vector2(0.9, -0.62), Vector2(-0.9, 0.58), Vector2(0.9, 0.58)]:
		p.bolt(q, 0.03, metal)
	p.overspray(16, 1.0, 1.12, col, key)


## A capsule (two halves, a seam, a light band) with a scored round tablet behind it.
static func _capsule(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = -0.6 + NbHash.range_f(key, 1, -0.15, 0.15)
	var tab := NbPainter.oval(Vector2(-0.5, 0.56), Vector2(0.42, 0.34), 32)
	p.plate(tab, NbMotifArt.BONE.lerp(col2, 0.15), 0.1, 0.9)
	p.seam(PackedVector2Array([Vector2(-0.84, 0.46), Vector2(-0.16, 0.68)]), NbMotifArt.BONE)
	var pill := xf(capsule(Vector2(-0.6, 0.0), Vector2(0.6, 0.0), 0.32, 14), a)
	p.contour(pill)
	var halves: Array = [[PackedVector2Array([Vector2(-1.2, -1.0), Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(-1.2, 1.0)]), col], [PackedVector2Array([Vector2(0.0, -1.0), Vector2(1.2, -1.0), Vector2(1.2, 1.0), Vector2(0.0, 1.0)]), col2]]
	for h in halves:
		for piece in NbPainter.inside(pill, xf(h[0], a)):
			p.shade(piece, h[1], 0.14)
	p.seam(xf(PackedVector2Array([Vector2(0.0, -0.31), Vector2(0.0, 0.31)]), a), col)
	p.stroke(xf(PackedVector2Array([Vector2(-0.5, -0.17), Vector2(0.5, -0.17)]), a), 0.06, Color(NbPainter.HOT, 0.55))
	p.disc(Vector2(-0.52, -0.16).rotated(a), 0.04, NbPainter.HOT)
	p.overspray(10, 1.0, 1.12, col, key)


## An implant chip: a glass capsule with a lit die and traces inside, a pulse light, filaments trailing out of one end to glowing tips.
static func _implant(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = 0.5 + NbHash.range_f(key, 1, -0.12, 0.12)
	for i in 5:
		var f0: Vector2 = Vector2(0.0, 0.4).rotated(a)
		var spread: float = (float(i) - 2.0) * 0.22
		var f1: Vector2 = f0 + Vector2(spread * 0.6, 0.24).rotated(a)
		var f2: Vector2 = f0 + Vector2(spread * 1.3 + NbHash.range_f(key, 10 + i, -0.1, 0.1), 0.4).rotated(a)
		var line := NbPainter.smooth_line(PackedVector2Array([f0, f1, f2]), 2)
		p.stroke(line, 0.05, NbPainter.INK)
		p.stroke(line, 0.022, NbPainter.tone(col2, -0.4))
		p.glow(f2, 0.06, col2, 0.6)
		p.disc(f2, 0.022, NbPainter.tone(col2, 1.6))
	var shell := xf(capsule(Vector2(0.0, -0.66), Vector2(0.0, 0.36), 0.34, 14), a)
	p.plate(shell, NbPainter.tone(metal_of(col), 0.8), 0.1)
	var glass := xf(capsule(Vector2(0.0, -0.54), Vector2(0.0, 0.24), 0.25, 12), a)
	p.recess(glass, metal_of(col), 0.04)
	p.fill1(NbPainter.offset(glass, -0.03)[0], NbPainter.tone(col2, -2.4))
	var die := xf(NbPainter.cut_rect(Rect2(-0.14, -0.3, 0.28, 0.4), 0.03), a)
	p.plate(die, col, 0.05, 0.7)
	var region: PackedVector2Array = NbPainter.offset(glass, -0.04)[0]
	for i in 3:
		p.trace(region, Vector2(0.0, -0.1 + 0.1 * float(i)).rotated(a), a + (PI if i % 2 == 0 else 0.0) + PI * 0.25, 0.3, col2, key * 5 + i)
	var led: Vector2 = Vector2(0.0, -0.42).rotated(a)
	p.glow(led, 0.1, col2, 0.6)
	p.disc(led, 0.03, NbPainter.tone(col2, 1.8))
	p.stroke(xf(PackedVector2Array([Vector2(-0.17, -0.5), Vector2(-0.17, 0.3)]), a), 0.04, Color(NbPainter.HOT, 0.4))
	for y in [-0.7, 0.4]:
		p.seam(xf(PackedVector2Array([Vector2(-0.3, y), Vector2(0.3, y)]), a), metal_of(col))
	p.overspray(10, 1.0, 1.12, col, key)


## A med patch: a rounded adhesive square (fabric stipple, a perforated border), a raised pad and a magenta plus on it.
static func _med_patch(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = NbHash.range_f(key, 1, -0.3, 0.3)
	var cloth: Color = NbMotifArt.BONE.lerp(col, 0.18)
	var patch := xf(NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.86, -0.86, 1.72, 1.72), 0.3), 2), a)
	p.plate(patch, cloth, 0.12)
	p.stipple(patch, 160, 0.008, Color(NbPainter.tone(cloth, -1.4), 0.5), key + 3)
	var border: PackedVector2Array = NbPainter.offset(patch, -0.1)[0]
	for i in range(0, border.size(), 2):
		p.disc(border[i], 0.018, Color(NbPainter.tone(cloth, -2.0), 0.8))
	var pad := xf(NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.52, -0.52, 1.04, 1.04), 0.16), 1), a)
	p.plate(pad, NbPainter.tone(cloth, 0.4), 0.08, 0.7)
	var plus := PackedVector2Array([
		Vector2(-0.12, -0.42), Vector2(0.12, -0.42), Vector2(0.12, -0.12), Vector2(0.42, -0.12), Vector2(0.42, 0.12), Vector2(0.12, 0.12),
		Vector2(0.12, 0.42), Vector2(-0.12, 0.42), Vector2(-0.12, 0.12), Vector2(-0.42, 0.12), Vector2(-0.42, -0.12), Vector2(-0.12, -0.12),
	])
	plus = xf(plus, a)
	p.glow_poly(plus, 0.08, PLUS_MAGENTA, 0.25)
	p.plate(plus, PLUS_MAGENTA, 0.07, 0.8)
	p.fill1(NbPainter.oval(Vector2(-0.3, -0.62).rotated(a), Vector2(0.22, 0.06), 14, a - 0.3), Color(NbPainter.HOT, 0.4))
	p.overspray(10, 1.0, 1.12, col2, key)
