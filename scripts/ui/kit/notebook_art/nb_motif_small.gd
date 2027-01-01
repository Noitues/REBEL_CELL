class_name NbMotifSmall
extends RefCounted
## NB1h: the mid / small motif illustrations (gear, chip, lightning bolt, cyber eye, circuit glyph, spray can, padlock, terminal,
## antenna), painted into an `NbPainter` with the same treatment as the big heads scaled down: bevel shading from the top-left light,
## rim light and glints, recesses, heavy outer ink and thin inner lines, a few details each. Motif units as `NbMotifArt`.

const METAL := NbMotifArt.METAL
const HOT := NbMotifArt.HOT


static func gear(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var teeth: int = 9 + NbHash.index(key, 1, 3)
	var pts := PackedVector2Array()
	for i in teeth:
		var a0: float = TAU * float(i) / float(teeth)
		var step: float = TAU / float(teeth)
		for q in [[0.0, 0.76], [0.16, 0.76], [0.26, 1.0], [0.5, 1.0], [0.6, 0.76], [1.0, 0.76]]:
			var a: float = a0 + step * float(q[0])
			pts.append(Vector2(cos(a), sin(a)) * float(q[1]))
	p.plate(pts, col, 0.18)
	p.seam(NbPainter.oval(Vector2.ZERO, Vector2(0.62, 0.62), 32), col, true)
	var holes: int = 5
	for i in holes:
		var a: float = TAU * float(i) / float(holes) + 0.3
		p.recess(NbPainter.oval(Vector2(cos(a), sin(a)) * 0.44, Vector2(0.11, 0.11), 14), col, 0.04)
	p.plate(NbPainter.oval(Vector2.ZERO, Vector2(0.26, 0.26), 24), NbPainter.tone(METAL.lerp(col, 0.3), 0.6), 0.08, 0.7)
	p.recess(NbPainter.oval(Vector2.ZERO, Vector2(0.11, 0.11), 6), METAL, 0.03)
	p.glow(Vector2.ZERO, 0.08, col2, 0.5)
	p.overspray(14, 1.02, 1.12, col, key)


static func chip(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var b: float = 0.6
	var pin := NbPainter.tone(METAL, 1.6)
	for i in 5:
		var t: float = (float(i) - 2.0) * 0.22
		for r in [Rect2(t - 0.05, -b - 0.3, 0.1, 0.32), Rect2(t - 0.05, b - 0.02, 0.1, 0.32), Rect2(-b - 0.3, t - 0.05, 0.32, 0.1), Rect2(b - 0.02, t - 0.05, 0.32, 0.1)]:
			p.plate(NbPainter.cut_rect(r, 0.02), pin, 0.03, 0.5)
	var body := NbPainter.cut_rect(Rect2(-b, -b, b * 2.0, b * 2.0), 0.08)
	p.plate(body, NbPainter.tone(METAL.lerp(col, 0.35), -0.8), 0.14)
	var die := NbPainter.cut_rect(Rect2(-0.36, -0.36, 0.72, 0.72), 0.05)
	p.plate(die, col, 0.1, 0.7)
	var region: PackedVector2Array = NbPainter.offset(die, -0.05)[0]
	for i in 4:
		var st := Vector2(NbHash.range_f(key, 40 + i, -0.25, 0.25), NbHash.range_f(key, 45 + i, -0.25, 0.25))
		p.trace(region, st, NbHash.range_f(key, 50 + i, 0.0, TAU), 0.4, col2, key * 5 + i)
	p.recess(NbPainter.oval(Vector2(-b + 0.13, -b + 0.13), Vector2(0.06, 0.06), 12), col, 0.02)
	p.overspray(12, 1.0, 1.12, col, key)


static func bolt(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var pts := PackedVector2Array([Vector2(0.24, -1.0), Vector2(-0.56, 0.12), Vector2(-0.08, 0.12), Vector2(-0.3, 1.0), Vector2(0.6, -0.24), Vector2(0.1, -0.24)])
	p.glow_poly(pts, 0.16, col2, 0.35)
	p.plate(NbPainter.moved(pts, Vector2(0.1, 0.08)), NbPainter.tone(col2, -1.0), 0.05, 0.8)
	p.plate(pts, col, 0.16)
	p.seam(PackedVector2Array([Vector2(0.14, -0.72), Vector2(-0.32, 0.04)]), col)
	for i in 5:
		var a: float = NbHash.range_f(key, 60 + i, 0.0, TAU)
		var c := Vector2(cos(a), sin(a)) * NbHash.range_f(key, 66 + i, 0.6, 0.95)
		p.stroke(PackedVector2Array([c, c * 1.12]), p.inner_w(1.6), col2)
	p.overspray(12, 1.0, 1.12, col, key)


static func eye(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var lid := PackedVector2Array()
	for i in 17:
		var t: float = float(i) / 16.0
		lid.append(Vector2(lerpf(-1.0, 1.0, t), -0.56 * sin(t * PI)))
	for i in range(15, 0, -1):
		var t2: float = float(i) / 16.0
		lid.append(Vector2(lerpf(-1.0, 1.0, t2), 0.5 * sin(t2 * PI)))
	p.plate(lid, col, 0.16)
	var white: PackedVector2Array = NbPainter.offset(lid, -0.12)[0]
	p.shade(white, NbMotifArt.BONE.lerp(col2, 0.08), 0.12)
	p.fill(NbPainter.band(white, Vector2(0.0, 0.14)), Color(NbPainter.INK, 0.4))
	var r: float = 0.36
	for piece in NbPainter.inside(NbPainter.oval(Vector2.ZERO, Vector2(r, r), 30), white):
		p.fill1(piece, NbPainter.tone(col2, -0.6))
	for piece in NbPainter.inside(NbPainter.oval(Vector2.ZERO, Vector2(r * 0.78, r * 0.78), 28), white):
		p.fill1(piece, col2)
	for i in 10:
		var a: float = TAU * float(i) / 10.0
		p.stroke(PackedVector2Array([Vector2(cos(a), sin(a)) * r * 0.42, Vector2(cos(a), sin(a)) * r * 0.74]), p.inner_w(0.8), NbPainter.tone(col2, -1.4))
	p.disc(Vector2.ZERO, r * 0.4, NbPainter.INK)
	p.disc(Vector2(-0.1, -0.1), 0.07, HOT)
	p.disc(Vector2(0.08, 0.06), 0.03, Color(HOT, 0.7))
	p.stroke(PackedVector2Array([Vector2(-0.92, -0.04), Vector2(-0.6, -0.36), Vector2(0.0, -0.5), Vector2(0.6, -0.36), Vector2(0.92, -0.04)]), p.outer_w(0.8), NbPainter.INK)
	for i in 3:
		var x: float = 0.6 + 0.12 * float(i)
		p.pad(Vector2(x, 0.56 + 0.04 * float(i)), 0.04, col2)
	p.overspray(12, 1.0, 1.12, col, key)


static func circuit(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var hex: PackedVector2Array = NbPainter.oval(Vector2.ZERO, Vector2(0.96, 0.96), 6, PI / 6.0)
	p.plate(hex, col, 0.14)
	var board: PackedVector2Array = NbPainter.oval(Vector2.ZERO, Vector2(0.78, 0.78), 6, PI / 6.0)
	p.recess(board, NbPainter.tone(col, -1.0), 0.06)
	var region: PackedVector2Array = NbPainter.offset(board, -0.06)[0]
	for i in 6:
		var a: float = TAU * float(i) / 6.0 + PI / 6.0
		p.trace(region, Vector2(cos(a), sin(a)) * 0.24, a + NbHash.range_f(key, 70 + i, -0.4, 0.4), 0.5, col2, key * 3 + i)
	p.plate(NbPainter.cut_rect(Rect2(-0.2, -0.2, 0.4, 0.4), 0.04), NbPainter.tone(METAL, -0.6), 0.05, 0.7)
	p.glow(Vector2.ZERO, 0.12, col2, 0.5)
	p.overspray(12, 1.02, 1.12, col, key)


static func can(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	for i in 14:
		var a: float = NbHash.range_f(key, 90 + i, -1.2, 0.1)
		var d: float = NbHash.range_f(key, 110 + i, 0.25, 0.75)
		p.disc(Vector2(0.12, -0.78) + Vector2(cos(a), sin(a)) * d, NbHash.range_f(key, 130 + i, 0.015, 0.05), Color(col2, 0.75))
	var body := NbPainter.cut_rect(Rect2(-0.36, -0.36, 0.72, 1.3), 0.08)
	p.contour(body)
	p.fill1(body, col)
	var bands: Array = [[-0.36, -0.22, 1.2], [-0.22, -0.1, 0.5], [0.12, 0.24, -1.0], [0.24, 0.36, -2.0]]
	for b in bands:
		for piece in NbPainter.inside(PackedVector2Array([Vector2(float(b[0]), -1.0), Vector2(float(b[1]), -1.0), Vector2(float(b[1]), 1.0), Vector2(float(b[0]), 1.0)]), body):
			p.fill1(piece, NbPainter.tone(col, float(b[2])))
	p.stroke(PackedVector2Array([Vector2(-0.27, -0.28), Vector2(-0.27, 0.86)]), 0.04, Color(HOT, 0.75))
	var label := NbPainter.inside(PackedVector2Array([Vector2(-1.0, 0.08), Vector2(1.0, 0.08), Vector2(1.0, 0.46), Vector2(-1.0, 0.46)]), body)
	for piece in label:
		p.fill1(piece, NbPainter.tone(col2, -1.4))
	p.stroke(PackedVector2Array([Vector2(-0.24, 0.27), Vector2(0.24, 0.27)]), 0.06, col2)
	p.seam(PackedVector2Array([Vector2(-0.36, 0.08), Vector2(0.36, 0.08)]), col)
	p.seam(PackedVector2Array([Vector2(-0.36, 0.46), Vector2(0.36, 0.46)]), col)
	var shoulder := NbPainter.smooth(PackedVector2Array([Vector2(-0.36, -0.34), Vector2(-0.26, -0.56), Vector2(0.26, -0.56), Vector2(0.36, -0.34)]), 1)
	p.plate(shoulder, NbPainter.tone(METAL, 1.4), 0.06, 0.8)
	p.plate(NbPainter.cut_rect(Rect2(-0.08, -0.74, 0.16, 0.2), 0.03), NbPainter.tone(METAL, 0.6), 0.04, 0.7)
	p.plate(NbPainter.cut_rect(Rect2(0.02, -0.72, 0.12, 0.07), 0.01), col2, 0.02, 0.5)


static func lock(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var sh := PackedVector2Array()
	for i in 17:
		var a: float = PI + PI * float(i) / 16.0
		sh.append(Vector2(cos(a) * 0.4, -0.1 + sin(a) * 0.66))
	var metal := NbPainter.tone(METAL, 1.0)
	p.stroke(sh, 0.24, NbPainter.INK)
	p.stroke(sh, 0.16, NbPainter.tone(metal, -0.8))
	p.stroke(NbPainter.moved(sh, Vector2(-0.025, -0.02)), 0.07, metal)
	p.stroke(NbPainter.moved(sh, Vector2(-0.04, -0.035)), 0.025, Color(HOT, 0.8))
	var body := NbPainter.cut_rect(Rect2(-0.66, -0.12, 1.32, 1.0), 0.12)
	p.plate(body, col, 0.2)
	p.seam(PackedVector2Array([Vector2(-0.56, 0.06), Vector2(0.56, 0.06)]), col)
	p.seam(PackedVector2Array([Vector2(-0.56, 0.72), Vector2(0.56, 0.72)]), col)
	var hole := NbPainter.sym(PackedVector2Array([Vector2(0.0, 0.18), Vector2(0.1, 0.22), Vector2(0.12, 0.34), Vector2(0.06, 0.4), Vector2(0.1, 0.6), Vector2(0.0, 0.6)]))
	p.plate(NbPainter.oval(Vector2(0.0, 0.38), Vector2(0.2, 0.26), 22), NbPainter.tone(metal, 0.4), 0.06, 0.7)
	p.recess(hole, col, 0.04)
	p.glow(Vector2(0.0, 0.5), 0.08, col2, 0.4)
	for sx in [-1.0, 1.0]:
		for y in [0.0, 0.8]:
			p.bolt(Vector2(0.54 * sx, y), 0.04, metal)
	p.overspray(12, 1.0, 1.12, col, key)


static func terminal(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var base := NbPainter.sym(PackedVector2Array([Vector2(0.0, 0.62), Vector2(0.9, 0.62), Vector2(1.0, 0.92), Vector2(0.0, 0.92)]))
	p.plate(base, NbPainter.tone(col, -0.7), 0.06, 0.8)
	for i in 8:
		p.recess(NbPainter.cut_rect(Rect2(-0.74 + 0.19 * float(i), 0.7, 0.14, 0.08), 0.02), col, 0.012)
	var case := NbPainter.cut_rect(Rect2(-0.92, -0.8, 1.84, 1.38), 0.12)
	p.plate(case, col, 0.18)
	var scr := NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.74, -0.64, 1.48, 1.0), 0.14), 2)
	p.recess(NbPainter.offset(scr, 0.05)[0], NbPainter.tone(col, -1.0), 0.04)
	p.fill1(scr, NbPainter.tone(col2, -2.6))
	p.glow_poly(NbPainter.offset(scr, -0.18)[0], 0.12, col2, 0.18)
	var y: float = -0.5
	for i in 5:
		var w: float = NbHash.range_f(key, 140 + i, 0.4, 1.2)
		p.fill1(NbPainter.cut_rect(Rect2(-0.6, y, w, 0.07), 0.0), Color(col2, 0.9))
		y += 0.15
	p.fill1(NbPainter.cut_rect(Rect2(-0.6 + NbHash.range_f(key, 150, 0.2, 0.8), y, 0.1, 0.1), 0.0), NbPainter.tone(col2, 2.0))
	for i in 12:
		p.stroke(PackedVector2Array([Vector2(-0.74, -0.62 + 0.083 * float(i)), Vector2(0.74, -0.62 + 0.083 * float(i))]), p.inner_w(0.5), Color(NbPainter.INK, 0.35))
	p.fill1(NbPainter.oval(Vector2(-0.4, -0.46), Vector2(0.24, 0.08), 16, -0.4), Color(HOT, 0.3))
	p.bolt(Vector2(0.78, 0.48), 0.04, col2)


static func antenna(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal := NbPainter.tone(METAL, 0.8)
	for i in 3:
		var r: float = 0.34 + 0.22 * float(i)
		var arc := PackedVector2Array()
		for q in 9:
			var a: float = deg_to_rad(-140.0 + 100.0 * float(q) / 8.0)
			arc.append(Vector2(0.0, -0.5) + Vector2(cos(a), sin(a)) * r)
		p.stroke(arc, 0.12, Color(col2, 0.25))
		p.stroke(arc, 0.07, NbPainter.INK)
		p.stroke(arc, 0.04, NbPainter.tone(col2, 0.4 - 0.4 * float(i)))
	var tri := PackedVector2Array([Vector2(-0.46, 0.96), Vector2(0.46, 0.96), Vector2(0.08, 0.2), Vector2(-0.08, 0.2)])
	p.plate(tri, NbPainter.tone(col, -0.5), 0.1, 0.8)
	p.seam(PackedVector2Array([Vector2(-0.3, 0.7), Vector2(0.3, 0.7)]), col)
	var mast := NbPainter.cut_rect(Rect2(-0.07, -0.5, 0.14, 0.8), 0.02)
	p.plate(mast, metal, 0.05, 0.8)
	for i in 3:
		p.seam(PackedVector2Array([Vector2(-0.07, -0.3 + 0.2 * float(i)), Vector2(0.07, -0.3 + 0.2 * float(i))]), metal)
	var dish := NbPainter.oval(Vector2(0.0, -0.18), Vector2(0.46, 0.2), 28, -0.3)
	p.plate(dish, col, 0.1, 0.8)
	p.recess(NbPainter.oval(Vector2(0.03, -0.2), Vector2(0.32, 0.11), 24, -0.3), col, 0.04)
	p.glow(Vector2(0.0, -0.5), 0.14, col2, 0.5)
	p.plate(NbPainter.oval(Vector2(0.0, -0.5), Vector2(0.08, 0.08), 16), col2, 0.03, 0.7)
	p.overspray(10, 1.0, 1.12, col, key)
