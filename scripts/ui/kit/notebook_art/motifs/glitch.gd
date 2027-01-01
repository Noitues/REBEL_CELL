extends NbMotifCategory
## NB1k-d: the "glitch / data" image category (corruption and data as objects): a broken error dialog (warning badge, colour-split
## ghosts, shifted slices, cracks and pixel debris), a dead-pixel cluster on a screen shard, a data cube shedding cubelets and bits,
## an invented ring code, a loading spinner with a stuck segment, a pointer with a pixel trail and click ripples, and a data
## cassette with its tape pulled out. Painted with NbPainter like the skull and robots: bevelled lit plates, recesses, seams, glow,
## grit; hero detail when `p.hero`. No red: the warning is orange, the split ghosts magenta / accent.

## The warning badge on the error dialog (orange means danger).
const WARN := NbPalette.H_FF8A2A
## Cassette tape and the reel hubs / label card.
const TAPE := NbPalette.H_4A3715
const CARD := NbPalette.H_F4F1E8


func _init() -> void:
	id = &"glitch"
	display_name = "Glitch / Data"
	words = ["ERROR", "CORRUPT", "NULL", "OVERFLOW", "BUFFER", "PACKET LOSS", "GLITCH", "SEGFAULT", "REBOOT", "KERNEL", "STATIC",
		"BITROT"]
	add_type(&"error_window", Tier.HERO | Tier.MID)
	add_type(&"data_cube", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"cassette", Tier.HERO | Tier.MID)
	add_type(&"dead_pixel", Tier.MID | Tier.SMALL)
	add_type(&"data_glyph", Tier.MID | Tier.SMALL)
	add_type(&"loading_ring", Tier.MID | Tier.SMALL)
	add_type(&"cursor", Tier.MID | Tier.SMALL, false)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id:
		&"error_window":
			_error_window(p, col, col2, key)
		&"data_cube":
			_data_cube(p, col, col2, key)
		&"cassette":
			_cassette(p, col, col2, key)
		&"dead_pixel":
			_dead_pixel(p, col, col2, key)
		&"data_glyph":
			_data_glyph(p, col, col2, key)
		&"loading_ring":
			_loading_ring(p, col, col2, key)
		_:
			_cursor(p, col, col2, key)


## A "0" or "1" glyph of height `h` at `c`.
static func _bit(p: NbPainter, c: Vector2, h: float, one: bool, ink_col: Color) -> void:
	if one:
		p.stroke(PackedVector2Array([c + Vector2(-h * 0.18, -h * 0.32), c + Vector2(0.0, -h * 0.5), c + Vector2(0.0, h * 0.5)]), h * 0.16, ink_col)
	else:
		p.stroke(NbPainter.oval(c, Vector2(h * 0.26, h * 0.46), 12), h * 0.15, ink_col, true)


## A pixel square of side `s` at `c` (bevelled, lit), `glow_a` > 0 adds a halo.
static func _px(p: NbPainter, c: Vector2, s: float, base: Color, glow_a: float = 0.0) -> void:
	if glow_a > 0.0:
		p.glow(c, s * 1.2, base, glow_a)
	p.plate(NbPainter.cut_rect(Rect2(c.x - s * 0.5, c.y - s * 0.5, s, s), s * 0.08), base, s * 0.16, 0.6)


## The error dialog: a drop shadow, magenta / accent colour-split ghosts, the bevelled window (a title bar in the main paint with
## title marks and three buttons, the close one lit), an orange warning badge with its mark, message bars and two buttons (one
## focused), shifted glitch slices edged in the split colours, an impact crack and pixel debris off the corner.
static func _error_window(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var frame_c: Color = NbPainter.tone(metal_of(col), 1.8)
	var win := NbPainter.cut_rect(Rect2(-1.0, -0.78, 1.96, 1.5), 0.05)
	p.fill1(NbPainter.moved(win, Vector2(0.06, 0.08)), Color(ink, 0.35))
	p.fill1(NbPainter.moved(win, Vector2(-0.05, 0.0)), Color(col, 0.45))
	p.fill1(NbPainter.moved(win, Vector2(0.05, 0.02)), Color(col2, 0.45))
	p.plate(win, frame_c, 0.1)
	hero_finish(p, win, frame_c, key)
	# the title bar
	var bar := NbPainter.cut_rect(Rect2(-0.92, -0.7, 1.8, 0.22), 0.02)
	p.plate(bar, col, 0.05, 0.8)
	for piece in NbPainter.inside(NbPainter.cut_rect(Rect2(-0.92, -0.7, 1.8, 0.07), 0.0), bar):
		p.fill1(piece, Color(NbPainter.tone(col, 1.6), 0.5))
	p.fill1(NbPainter.cut_rect(Rect2(-0.84, -0.62, 0.08, 0.07), 0.0), NbPainter.HOT)
	p.fill1(NbPainter.cut_rect(Rect2(-0.7, -0.61, 0.5, 0.05), 0.0), Color(NbPainter.HOT, 0.75))
	for i in 3:
		var bx: float = 0.36 + 0.17 * float(i)
		var bt := NbPainter.cut_rect(Rect2(bx, -0.66, 0.14, 0.14), 0.02)
		var close: bool = i == 2
		p.plate(bt, NbPainter.tone(col2, -0.4) if close else frame_c, 0.03, 0.6)
		var bc := Vector2(bx + 0.07, -0.59)
		match i:
			0:
				p.stroke(PackedVector2Array([bc + Vector2(-0.035, 0.03), bc + Vector2(0.035, 0.03)]), p.inner_w(2.0), ink)
			1:
				p.stroke(NbPainter.cut_rect(Rect2(bc.x - 0.035, bc.y - 0.035, 0.07, 0.07), 0.0), p.inner_w(1.6), ink, true)
			_:
				p.glow(bc, 0.1, col2, 0.4)
				p.stroke(PackedVector2Array([bc + Vector2(-0.035, -0.035), bc + Vector2(0.035, 0.035)]), p.inner_w(2.2), NbPainter.HOT)
				p.stroke(PackedVector2Array([bc + Vector2(0.035, -0.035), bc + Vector2(-0.035, 0.035)]), p.inner_w(2.2), NbPainter.HOT)
	# the body
	var body := NbPainter.cut_rect(Rect2(-0.92, -0.44, 1.8, 1.08), 0.0)
	p.recess(body, frame_c, 0.03)
	p.fill1(NbPainter.offset(body, -0.02)[0], NbPainter.tone(frame_c, 0.6))
	# the warning badge
	var wc := Vector2(-0.56, -0.08)
	var tri: PackedVector2Array = NbPainter.offset(PackedVector2Array([wc + Vector2(0.0, -0.24), wc + Vector2(0.24, 0.17), wc + Vector2(-0.24, 0.17)]), 0.04)[0]
	p.glow(wc, 0.32, WARN, 0.3)
	p.plate(tri, WARN, 0.05, 0.9)
	p.stroke(PackedVector2Array([wc + Vector2(0.0, -0.12), wc + Vector2(0.0, 0.04)]), 0.06, ink)
	p.disc(wc + Vector2(0.0, 0.12), 0.035, ink)
	# message bars and buttons
	for i in 3:
		var w: float = NbHash.range_f(key, 10 + i, 0.6, 0.9) * (1.0 if i < 2 else 0.6)
		p.fill1(NbPainter.cut_rect(Rect2(-0.18, -0.26 + 0.13 * float(i), w, 0.06), 0.0), Color(ink, 0.7))
	for i in 2:
		var b := NbPainter.cut_rect(Rect2(0.02 + 0.44 * float(i), 0.3, 0.38, 0.2), 0.03)
		p.plate(b, NbPainter.tone(frame_c, 0.4), 0.04, 0.7)
		p.fill1(NbPainter.cut_rect(Rect2(0.13 + 0.44 * float(i), 0.38, 0.16, 0.04), 0.0), Color(ink, 0.7))
		if i == 0:
			p.stroke(NbPainter.offset(b, 0.025)[0], p.inner_w(1.6), col2, true)
	# glitch slices: bands of the window shifted, edged in the split colours, with stray pixels at their ends
	var slices: int = 3 if p.hero else 2
	for s in slices:
		var y0: float = NbHash.range_f(key, 20 + s, -0.6, 0.55)
		var hgt: float = NbHash.range_f(key, 30 + s, 0.035, 0.07)
		var dx: float = NbHash.range_f(key, 40 + s, 0.08, 0.16) * (1.0 if s % 2 == 0 else -1.0)
		var band := NbPainter.inside(PackedVector2Array([Vector2(-1.1, y0), Vector2(1.1, y0), Vector2(1.1, y0 + hgt), Vector2(-1.1, y0 + hgt)]), win)
		for piece in band:
			p.fill1(piece, NbPainter.tone(ink, 0.4))
			var mv: PackedVector2Array = NbPainter.moved(piece, Vector2(dx, 0.0))
			p.fill1(mv, NbPainter.tone(frame_c, 0.6) if s % 2 == 0 else Color(NbPainter.tone(col, 0.4), 0.85))
			p.stroke(PackedVector2Array([Vector2(-1.0 + dx, y0), Vector2(0.96 + dx, y0)]), p.inner_w(1.4), Color(col, 0.9))
			p.stroke(PackedVector2Array([Vector2(-1.0 + dx, y0 + hgt), Vector2(0.96 + dx, y0 + hgt)]), p.inner_w(1.4), Color(col2, 0.9))
		var ex: float = 0.96 + dx if dx > 0.0 else -1.0 + dx
		for j in 3:
			_px(p, Vector2(ex + (0.06 * float(j + 1)) * signf(dx), y0 + hgt * 0.5 + NbHash.range_f(key, 50 + s * 4 + j, -0.04, 0.04)), 0.045 - 0.01 * float(j), col2 if j % 2 == 0 else col)
	# the crack and debris
	p.cracks(body, Vector2(0.5, 0.1), PI + NbHash.range_f(key, 3, -0.6, 0.6), 0.7, frame_c, key * 3 + 1, 4 if p.hero else 3, 0.6 if p.hero else 1.0)
	for i in (7 if p.hero else 4):
		var q := Vector2(0.9 + 0.06 * float(i % 3), 0.62 + 0.1 * floorf(float(i) / 3.0)) + Vector2(NbHash.range_f(key, 60 + i, -0.03, 0.05), NbHash.range_f(key, 70 + i, 0.0, 0.06))
		_px(p, q, 0.07 - 0.008 * float(i), [col, col2, frame_c][i % 3], 0.3 if i % 3 == 1 else 0.0)
	if p.hero:
		p.stipple(win, 220, 0.006, Color(ink, 0.35), key + 5)
		for i in 10:
			var ny: float = NbHash.range_f(key, 80 + i, -0.4, 0.6)
			var nx: float = NbHash.range_f(key, 90 + i, -0.9, 0.5)
			p.stroke(PackedVector2Array([Vector2(nx, ny), Vector2(nx + NbHash.range_f(key, 100 + i, 0.05, 0.3), ny)]), p.inner_w(0.8), Color(col2 if i % 2 == 0 else col, 0.5))
	p.overspray(18, 1.0, 1.12, col, key)


## The faces of a cube at `c` (half-size `s`, turned `rot`): [origin, ex, ey, ez] for the projection used by `_cube_faces`.
static func _iso(c: Vector2, s: float, rot: float) -> Array[Vector2]:
	var ex := Vector2(0.866, -0.5).rotated(rot) * s
	var ey := Vector2(-0.866, -0.5).rotated(rot) * s
	var ez := Vector2(0.0, -1.0).rotated(rot) * s
	return [c - (ex + ey + ez) * 0.5, ex, ey, ez]


## A small solid cube (cubelet) of half-size `s` at `c`: three shaded faces with a contour and lit edges.
static func _cubelet(p: NbPainter, c: Vector2, s: float, rot: float, base: Color) -> void:
	var b: Array[Vector2] = _iso(c, s, rot)
	var o: Vector2 = b[0]
	var ex: Vector2 = b[1]
	var ey: Vector2 = b[2]
	var ez: Vector2 = b[3]
	p.contour(PackedVector2Array([o, o + ex, o + ex + ez, o + ex + ey + ez, o + ey + ez, o + ey]), 0.7)
	p.fill1(PackedVector2Array([o + ez, o + ex + ez, o + ex + ey + ez, o + ey + ez]), NbPainter.tone(base, 1.0))
	p.fill1(PackedVector2Array([o, o + ez, o + ey + ez, o + ey]), base)
	p.fill1(PackedVector2Array([o, o + ex, o + ex + ez, o + ez]), NbPainter.tone(base, -1.1))
	p.stroke(PackedVector2Array([o + ey + ez, o + ez, o + ex + ez]), p.inner_w(1.0), Color(NbPainter.HOT, 0.6))


## The data cube: falling pixel rain under it, a big cube (three shaded faces, each an inset panel with a 3x3 grid of seams, glowing
## edges in the accent, a lit port on the top), a broken corner (a dark socket) with cubelets drifting off it and bits around.
static func _data_cube(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var rot: float = NbHash.range_f(key, 1, -0.06, 0.06)
	var b: Array[Vector2] = _iso(Vector2(-0.08, 0.12), 0.66, rot)
	var o: Vector2 = b[0]
	var ex: Vector2 = b[1]
	var ey: Vector2 = b[2]
	var ez: Vector2 = b[3]
	# pixel rain under the cube
	for i in (7 if p.px_scale() > 40.0 else 4):
		var rx: float = lerpf(-0.6, 0.5, float(i) / 6.0) + NbHash.range_f(key, 10 + i, -0.04, 0.04)
		for j in 4:
			var ry: float = 0.62 + 0.11 * float(j) + NbHash.range_f(key, 20 + i, 0.0, 0.1)
			if ry < 1.08:
				p.fill1(NbPainter.cut_rect(Rect2(rx, ry, 0.04, 0.06), 0.0), Color(col2, 0.7 - 0.16 * float(j)))
	p.glow(Vector2(-0.08, 0.12), 0.9, col2, 0.2)
	var hexa := PackedVector2Array([o, o + ex, o + ex + ez, o + ex + ey + ez, o + ey + ez, o + ey])
	p.contour(hexa, 1.1)
	var faces: Array = [
		[PackedVector2Array([o + ez, o + ex + ez, o + ex + ey + ez, o + ey + ez]), o + ez, ex, ey, NbPainter.tone(col, 0.9)],
		[PackedVector2Array([o, o + ez, o + ey + ez, o + ey]), o + ez, ey, -ez, col],
		[PackedVector2Array([o, o + ex, o + ex + ez, o + ez]), o + ez, ex, -ez, NbPainter.tone(col, -1.1)],
	]
	for fi in faces.size():
		var f: Array = faces[fi]
		var poly: PackedVector2Array = f[0]
		var fo: Vector2 = f[1]
		var u: Vector2 = f[2]
		var v: Vector2 = f[3]
		var fc: Color = f[4]
		p.shade(poly, fc, 0.08)
		hero_finish(p, poly, fc, key + fi)
		var inset := PackedVector2Array([fo + u * 0.1 + v * 0.1, fo + u * 0.9 + v * 0.1, fo + u * 0.9 + v * 0.9, fo + u * 0.1 + v * 0.9])
		p.recess(inset, fc, 0.025)
		p.fill1(NbPainter.offset(inset, -0.015)[0], NbPainter.tone(fc, -0.4))
		for g in 2:
			var t: float = 0.1 + 0.8 * float(g + 1) / 3.0
			p.seam(PackedVector2Array([fo + u * t + v * 0.1, fo + u * t + v * 0.9]), fc)
			p.seam(PackedVector2Array([fo + u * 0.1 + v * t, fo + u * 0.9 + v * t]), fc)
		for cell in 9:
			if NbHash.unit(key, 200 + fi * 9 + cell) < 0.22:
				var cu: float = 0.1 + 0.8 * (float(cell % 3) + 0.5) / 3.0
				var cv: float = 0.1 + 0.8 * (floorf(float(cell) / 3.0) + 0.5) / 3.0
				var hw: float = 0.8 / 6.0 * 0.7
				var lit_cell := PackedVector2Array([fo + u * (cu - hw) + v * (cv - hw), fo + u * (cu + hw) + v * (cv - hw), fo + u * (cu + hw) + v * (cv + hw), fo + u * (cu - hw) + v * (cv + hw)])
				p.fill1(lit_cell, Color(col2, 0.75))
		if p.hero:
			p.trace(inset, fo + u * 0.2 + v * 0.5, u.angle(), 0.5, col2, key * 5 + fi, 0.8)
	# the broken corner: a dark socket at the top-right corner of the top face, cubelets drifting off
	var cnr: Vector2 = o + ez + ex
	var sock := PackedVector2Array([cnr, cnr + ey * 0.34, cnr + ey * 0.34 - ex * 0.34, cnr - ex * 0.34])
	p.recess(sock, NbPainter.tone(col, 0.9), 0.03)
	p.glow(cnr - ex * 0.17 + ey * 0.17, 0.12, col2, 0.5)
	for i in 3:
		var d: Vector2 = Vector2(0.14 + 0.13 * float(i), -0.2 - 0.12 * float(i))
		_cubelet(p, cnr + d, 0.12 - 0.025 * float(i), rot + 0.3 * float(i + 1), NbPainter.tone(col, 0.3))
	# glowing edges
	var edges: Array = [[o + ey + ez, o + ez, o + ex + ez], [o + ez, o], [o + ex, o + ex + ez], [o + ey, o + ey + ez], [o + ey, o, o + ex]]
	for e in edges:
		var pts := PackedVector2Array(e)
		p.stroke(pts, 0.06, Color(col2, 0.2))
		p.stroke(pts, 0.018, NbPainter.tone(col2, 1.2))
	# the port on the top face
	var pc: Vector2 = o + ez + ex * 0.4 + ey * 0.55
	var port := PackedVector2Array()
	for i in 20:
		var t2: float = TAU * float(i) / 20.0
		port.append(pc + ex * cos(t2) * 0.16 + ey * sin(t2) * 0.16)
	p.recess(port, NbPainter.tone(col, 0.9), 0.02)
	p.glow(pc, 0.12, col2, 0.55)
	p.disc(pc, 0.03, NbPainter.HOT)
	# bits around
	for i in (6 if p.px_scale() > 40.0 else 3):
		var ba: float = -PI * 0.9 + PI * 0.75 * float(i) / 5.0
		var bq := Vector2(-0.08, 0.0) + Vector2(cos(ba) * 0.95, sin(ba) * 0.95)
		_bit(p, bq, 0.11, NbHash.unit(key, 300 + i) < 0.5, Color(col2, 0.85))
	p.stipple(hexa, 50 if not p.hero else 180, 0.008, Color(ink, 0.35), key + 5)
	p.overspray(16, 1.0, 1.12, col, key)


## The data cassette: the shell with screws and grip ribs, a label card (accent band, written marks), the window (smoked glass,
## two spoked hubs with tape wound unevenly, glare), the lower bridge with its holes, and the tape pulled out in loose loops
## with data glints on it.
static func _cassette(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var metal: Color = NbPainter.tone(metal_of(col), 1.0)
	var a: float = -0.12 + NbHash.range_f(key, 1, -0.05, 0.05)
	var shell := xf(NbPainter.cut_rect(Rect2(-1.0, -0.64, 2.0, 1.28), 0.08), a)
	p.plate(shell, col, 0.14)
	hero_finish(p, shell, col, key)
	for sx in [-1.0, 1.0]:
		for i in 4:
			p.seam(xf(PackedVector2Array([Vector2(0.9 * sx, -0.3 + 0.1 * float(i)), Vector2(0.96 * sx, -0.3 + 0.1 * float(i))]), a), col)
	for q in [Vector2(-0.9, -0.54), Vector2(0.9, -0.54), Vector2(-0.9, 0.54), Vector2(0.9, 0.54), Vector2(0.0, 0.52)]:
		p.bolt(q.rotated(a), 0.03, metal)
	# the label card
	var card := xf(NbPainter.cut_rect(Rect2(-0.82, -0.56, 1.64, 0.84), 0.04), a)
	p.plate(card, CARD.lerp(col, 0.06), 0.04, 0.8)
	p.fill1(xf(NbPainter.cut_rect(Rect2(-0.82, 0.08, 1.64, 0.14), 0.0), a), col2)
	p.fill1(xf(NbPainter.cut_rect(Rect2(-0.82, 0.08, 1.64, 0.03), 0.0), a), NbPainter.tone(col2, 1.4))
	var scr := NbPainter.smooth_line(PackedVector2Array([Vector2(-0.72, -0.46), Vector2(-0.6, -0.5), Vector2(-0.48, -0.44), Vector2(-0.34, -0.5), Vector2(-0.2, -0.45), Vector2(-0.06, -0.49)]), 2)
	p.stroke(xf(scr, a), p.inner_w(2.4), Color(NbPainter.tone(col, -1.0), 0.9))
	p.fill1(xf(NbPainter.cut_rect(Rect2(0.4, -0.5, 0.32, 0.08), 0.01), a), col)
	# the window and reels
	var win := xf(NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.62, -0.38, 1.24, 0.42), 0.14), 1), a)
	p.recess(win, CARD, 0.03)
	p.fill1(NbPainter.offset(win, -0.02)[0], NbPainter.tone(col2, -3.0))
	var wound: Array[float] = [NbHash.range_f(key, 2, 0.2, 0.26), NbHash.range_f(key, 3, 0.12, 0.17)]
	for i in 2:
		var rc: Vector2 = Vector2(-0.32 + 0.64 * float(i), -0.16).rotated(a)
		for piece in NbPainter.inside(NbPainter.oval(rc, Vector2(wound[i], wound[i]), 28), win):
			p.fill1(piece, TAPE)
			p.stroke(piece, p.inner_w(0.8), Color(NbPainter.tone(TAPE, 1.4), 0.6), true)
		var hub := NbPainter.oval(rc, Vector2(0.1, 0.1), 20)
		p.plate(hub, CARD, 0.025, 0.7)
		for t in 6:
			var ta: float = TAU * float(t) / 6.0 + a + NbHash.range_f(key, 4 + i, 0.0, 1.0)
			p.stroke(PackedVector2Array([rc + Vector2(cos(ta), sin(ta)) * 0.04, rc + Vector2(cos(ta), sin(ta)) * 0.085]), p.inner_w(2.0), NbPainter.tone(CARD, -2.0))
		p.disc(rc, 0.035, ink)
	for piece in NbPainter.inside(xf(PackedVector2Array([Vector2(-0.2, -0.36), Vector2(-0.06, -0.36), Vector2(-0.26, 0.04), Vector2(-0.4, 0.04)]), a), win):
		p.fill1(piece, Color(NbPainter.HOT, 0.16))
	# the lower bridge
	var bridge := xf(PackedVector2Array([Vector2(-0.62, 0.36), Vector2(0.62, 0.36), Vector2(0.72, 0.64), Vector2(-0.72, 0.64)]), a)
	p.plate(bridge, NbPainter.tone(col, -0.5), 0.05, 0.9)
	for q in [Vector2(-0.44, 0.5), Vector2(0.44, 0.5)]:
		p.recess(NbPainter.oval(q.rotated(a), Vector2(0.06, 0.06), 14), NbPainter.tone(col, -0.5), 0.02)
	for q in [Vector2(-0.2, 0.5), Vector2(0.2, 0.5)]:
		p.recess(xf(NbPainter.cut_rect(Rect2(q.x - 0.04, q.y - 0.04, 0.08, 0.08), 0.01), a), NbPainter.tone(col, -0.5), 0.015)
	# the tape pulled out in loops
	var loop := PackedVector2Array()
	var n: int = 40
	for i in n + 1:
		var t3: float = float(i) / float(n)
		var base := Vector2(lerpf(-0.1, 0.86, t3), lerpf(0.6, 0.86, t3))
		var ph: float = t3 * TAU * 2.0 + NbHash.range_f(key, 6, 0.0, 1.0)
		loop.append(base + Vector2(0.16 * cos(ph), 0.14 * sin(ph)))
	loop = NbPainter.smooth_line(xf(loop, a * 0.5), 1)
	p.stroke(loop, 0.1, ink)
	p.stroke(loop, 0.065, TAPE)
	p.stroke(NbPainter.moved(loop, NbPainter.LIGHT * 0.012), 0.014, Color(NbPainter.tone(TAPE, 2.4), 0.8))
	for i in (6 if p.hero else 3):
		var q: Vector2 = loop[int(float(loop.size() - 1) * (0.15 + 0.14 * float(i)))]
		p.glow(q, 0.05, col2, 0.6)
		p.fill1(NbPainter.cut_rect(Rect2(q.x - 0.015, q.y - 0.015, 0.03, 0.03), 0.0), NbPainter.tone(col2, 1.6))
	if p.hero:
		p.panel_seams(shell, col, metal, key + 9, 2)
	p.stipple(shell, 60 if not p.hero else 200, 0.008, Color(ink, 0.35), key + 5)
	p.overspray(18, 1.0, 1.12, col, key)


## A dead-pixel cluster: a jagged shard of dark screen glass (bevelled, cracked), a blob of pixel squares on it (stuck lit in the
## accent, hot white or the main paint, dead ones dark), faint subpixel stripes, and a few pixels drifting off.
static func _dead_pixel(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var glass: Color = NbPainter.tone(col2, -3.0)
	var shard := NbPainter.rough(PackedVector2Array([Vector2(-0.92, -0.7), Vector2(0.2, -0.96), Vector2(0.94, -0.5), Vector2(0.86, 0.56), Vector2(0.2, 0.92), Vector2(-0.86, 0.7)]), 0.08, key, 2)
	p.plate(shard, NbPainter.tone(metal_of(col), -0.4), 0.08)
	var face: PackedVector2Array = NbPainter.offset(shard, -0.08)[0]
	p.fill1(face, glass)
	if p.px_scale() > 40.0:
		var sy: float = -0.9
		while sy < 0.9:
			for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(-1.0, sy), Vector2(1.0, sy)]), face):
				p.stroke(piece, p.inner_w(0.5), Color(col2, 0.12))
			sy += 0.05
	p.cracks(face, Vector2(0.7, 0.4), PI + 0.4, 0.6, glass, key * 3 + 2, 3, 1.0)
	var grid: int = 6
	var s: float = 0.2
	for j in grid:
		for i in grid:
			var c := Vector2(-0.5 + s * float(i), -0.5 + s * float(j))
			var d: float = c.length() / 0.62 + NbHash.range_f(key, 100 + j * grid + i, -0.35, 0.35)
			if d > 1.0:
				continue
			var roll: float = NbHash.unit(key, 200 + j * grid + i)
			var base: Color
			var g: float = 0.0
			if roll < 0.35:
				base = col2
				g = 0.25
			elif roll < 0.5:
				base = NbPainter.tone(NbPainter.HOT, -0.2)
				g = 0.2
			elif roll < 0.75:
				base = col
				g = 0.15
			else:
				base = NbPainter.tone(ink, 0.8)
			_px(p, c, s * 0.9, base, g)
			if p.px_scale() > 40.0 and g > 0.0:
				for k in 3:
					p.fill1(NbPainter.cut_rect(Rect2(c.x - s * 0.36 + s * 0.26 * float(k), c.y - s * 0.34, s * 0.16, s * 0.68), 0.0), Color([col, col2, NbPainter.HOT][k], 0.22))
	for i in 3:
		var q := Vector2(0.62 + 0.14 * float(i), -0.7 - 0.08 * float(i))
		_px(p, q, s * (0.6 - 0.12 * float(i)), col2 if i % 2 == 0 else col, 0.3)
	p.stipple(face, 40, 0.008, Color(NbPainter.HOT, 0.12), key + 5)
	p.overspray(14, 1.0, 1.12, col, key)


## The ring code (invented, not a standard code): a round badge in the main paint, a dark recessed face, four rings of seeded arc
## segments in the accent on an ink bed, three square orientation marks on the outer ring, a lit hub.
static func _data_glyph(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var disc := NbPainter.oval(Vector2.ZERO, Vector2(0.98, 0.98), 48)
	p.plate(disc, col, 0.14)
	hero_finish(p, disc, col, key)
	var face := NbPainter.oval(Vector2.ZERO, Vector2(0.82, 0.82), 48)
	p.recess(face, NbPainter.tone(col, -0.8), 0.05)
	p.fill1(NbPainter.oval(Vector2.ZERO, Vector2(0.78, 0.78), 48), NbPainter.tone(col2, -3.1))
	p.glow(Vector2.ZERO, 0.7, col2, 0.16)
	var rings: int = 4
	for ri in rings:
		var r: float = 0.26 + 0.13 * float(ri)
		var segs: int = 10 + 4 * ri
		var a0: float = 0.0
		while a0 < TAU - 0.05:
			var span: float = TAU / float(segs) * float(1 + NbHash.index(key, ri * 40 + int(a0 * 10.0), 3))
			var on: bool = NbHash.unit(key, 500 + ri * 40 + int(a0 * 10.0)) < 0.62
			if on:
				var arc := PackedVector2Array()
				var steps: int = maxi(2, int(span / 0.12))
				for k in steps + 1:
					var aa: float = a0 + (span - 0.12) * float(k) / float(steps)
					arc.append(Vector2(cos(aa), sin(aa)) * r)
				p.stroke(arc, 0.1, ink)
				p.stroke(arc, 0.065, NbPainter.tone(col2, 0.2 - 0.25 * float(ri % 2)))
				p.stroke(NbPainter.moved(arc, NbPainter.LIGHT * 0.012), 0.016, Color(NbPainter.tone(col2, 2.0), 0.8))
			a0 += span
	for i in 3:
		var ma: float = -PI * 0.5 + TAU * float(i) / 3.0 + 0.4
		var mc := Vector2(cos(ma), sin(ma)) * 0.68
		p.plate(NbPainter.cut_rect(Rect2(mc.x - 0.07, mc.y - 0.07, 0.14, 0.14), 0.02), CARD, 0.03, 0.7)
		p.fill1(NbPainter.cut_rect(Rect2(mc.x - 0.03, mc.y - 0.03, 0.06, 0.06), 0.0), ink)
	p.plate(NbPainter.oval(Vector2.ZERO, Vector2(0.14, 0.14), 20), NbPainter.tone(col, 0.4), 0.04, 0.8)
	p.glow(Vector2.ZERO, 0.1, col2, 0.6)
	p.disc(Vector2.ZERO, 0.045, NbPainter.tone(col2, 1.8))
	for i in 4:
		p.bolt(Vector2.from_angle(PI * 0.25 + PI * 0.5 * float(i)) * 0.9, 0.03, metal_of(col))
	p.overspray(12, 1.0, 1.12, col, key)


## The loading spinner: a bezel ring in the main paint round a dark face, twelve radial pill segments fading from a hot head along a
## tail, one segment stuck out of place (shifted, in the main paint), three dots in the hub.
static func _loading_ring(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var outer := NbPainter.oval(Vector2.ZERO, Vector2(0.98, 0.98), 48)
	p.plate(outer, col, 0.14)
	hero_finish(p, outer, col, key)
	var face := NbPainter.oval(Vector2.ZERO, Vector2(0.8, 0.8), 48)
	p.recess(face, NbPainter.tone(col, -0.8), 0.06)
	p.fill1(NbPainter.oval(Vector2.ZERO, Vector2(0.76, 0.76), 48), NbPainter.tone(col2, -3.1))
	var n: int = 12
	var head: int = NbHash.index(key, 1, n)
	var stuck: int = (head + 5 + NbHash.index(key, 2, 4)) % n
	for i in n:
		var ang: float = -PI * 0.5 + TAU * float(i) / float(n)
		var age: int = (head - i + n) % n
		var d := Vector2(cos(ang), sin(ang))
		var a0: Vector2 = d * 0.4
		var a1: Vector2 = d * 0.64
		var c: Color = NbPainter.tone(col2, 1.4 - 0.5 * float(age))
		if i == stuck:
			var off := Vector2(NbHash.range_f(key, 3, 0.06, 0.12), NbHash.range_f(key, 4, -0.08, 0.08))
			p.plate(capsule(a0 + off, a1 + off, 0.06), col, 0.03, 0.7)
			p.stroke(capsule(a0, a1, 0.06), p.inner_w(1.0), Color(col2, 0.5), true)
			continue
		if age < 4:
			p.glow((a0 + a1) * 0.5, 0.18 - 0.03 * float(age), col2, 0.35 - 0.07 * float(age))
		if age > 7:
			c = NbPainter.tone(col2, -2.4)
		p.plate(capsule(a0, a1, 0.06), c, 0.03, 0.7)
	if p.px_scale() > 40.0:
		var gap: float = 0.05
		var sy: float = -0.76
		while sy < 0.76:
			for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([Vector2(-0.8, sy), Vector2(0.8, sy)]), face):
				p.stroke(piece, p.inner_w(0.5), Color(ink, 0.3))
			sy += gap
	for i in 3:
		p.disc(Vector2(-0.12 + 0.12 * float(i), 0.0), 0.035, NbPainter.tone(col2, 0.6 - 0.6 * float(i)))
	for piece in NbPainter.inside(NbPainter.oval(Vector2(-0.3, -0.4), Vector2(0.3, 0.1), 16), face):
		p.fill1(piece, Color(NbPainter.HOT, 0.12))
	p.overspray(12, 1.0, 1.12, col, key)


## The pointer: a pixel-stepped trail of fading ghosts in the accent, the arrow (bevelled in the main paint, a lighter inner face,
## its edge lit), click ripples at the tip and a glitch slice shifted across the tail.
static func _cursor(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var arrow := PackedVector2Array([Vector2(-0.6, -0.98), Vector2(-0.6, 0.42), Vector2(-0.25, 0.08), Vector2(-0.01, 0.6), Vector2(0.22, 0.49), Vector2(-0.02, -0.01), Vector2(0.44, -0.01)])
	for i in 3:
		var k: float = float(3 - i)
		var ghost: PackedVector2Array = NbPainter.moved(arrow, Vector2(0.16, 0.14) * k)
		p.fill1(ghost, Color(col2, 0.12 + 0.08 * float(i)))
		p.stroke(ghost, p.inner_w(1.0), Color(col2, 0.25 + 0.1 * float(i)), true)
	var tip := Vector2(-0.6, -0.98)
	for i in 2:
		var rr: float = 0.16 + 0.12 * float(i)
		var ring := PackedVector2Array()
		for j in 13:
			var ra: float = PI * 0.6 + PI * 1.3 * float(j) / 12.0
			ring.append(tip + Vector2(cos(ra), sin(ra)) * rr)
		p.stroke(ring, 0.05, Color(col2, 0.25))
		p.stroke(ring, 0.018, NbPainter.tone(col2, 1.0 - 0.6 * float(i)))
	p.plate(arrow, col, 0.14)
	hero_finish(p, arrow, col, key)
	var inner: Array[PackedVector2Array] = NbPainter.offset(arrow, -0.1)
	if not inner.is_empty():
		p.fill1(inner[0], Color(NbPainter.tone(col, 0.9), 0.6))
	p.glow(tip + Vector2(0.06, 0.12), 0.12, NbPainter.HOT, 0.5)
	var y0: float = NbHash.range_f(key, 1, 0.12, 0.36)
	for piece in NbPainter.inside(PackedVector2Array([Vector2(-1.0, y0), Vector2(1.0, y0), Vector2(1.0, y0 + 0.07), Vector2(-1.0, y0 + 0.07)]), arrow):
		var mv: PackedVector2Array = NbPainter.moved(piece, Vector2(0.1, 0.0))
		p.fill1(mv, NbPainter.tone(col, 0.6))
		p.stroke(mv, p.inner_w(1.0), col2, true)
	p.overspray(12, 1.0, 1.12, col, key)
