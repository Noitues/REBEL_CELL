extends NbMotifCategory
## NB1k: the "rebel" image category, the cell's own resistance imagery with invented marks only: a megaphone with sound rings, a cut
## spray stencil of the cell mark (a broken hex cell struck by a bolt), a snapped chain, a signal flare, a torn wanted poster with a
## humanoid non-human face (an original smiling mask, a bot, a mech or a skull, by seed), the cell's burst star and a street
## barricade. Painted with NbPainter like the skull and robots; no raised fist (a body part), no real flags or emblems, orange and
## magenta for danger, never new red.

## The wanted poster's face (designer 2026-11-26: "replace the wanted poster with anon face, guy fawkes, bots, robots, skulls, etc.
## something humanoid"): FACE_MASK an original smiling mask (not the Guy Fawkes design), FACE_BOT / FACE_MECH the robot heads, FACE_SKULL.
enum Face { FACE_MASK, FACE_BOT, FACE_MECH, FACE_SKULL }
const FACES := 4
## The face painted at this share of the motif size inside the poster's photo, its centre there.
const FACE_SCALE := 0.46
const FACE_AT := Vector2(0.0, -0.1)
## The flare's flame (orange means danger; yellow core).
const FLAME := NbPalette.H_FF8A2A
const FLAME_CORE := NbPalette.H_FFE85A
## Paper of the poster and cardboard of the stencil.
const PAPER := NbPalette.H_F4F1E8
const CARD := NbPalette.H_B9B4A6


func _init() -> void:
	id = &"rebel"
	display_name = "Rebel"
	words = ["REBEL CELL", "RESIST", "NO MASTERS", "UPRISING", "SABOTAGE", "UNDERGROUND", "BREAK FREE", "CELL BLOCK", "RIOT",
		"DISSENT", "OFF GRID", "STAND UP"]
	add_type(&"megaphone", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"spray_stencil", Tier.HERO | Tier.MID)
	add_type(&"wanted_poster", Tier.HERO | Tier.MID)
	add_type(&"barricade", Tier.HERO | Tier.MID, false)
	add_type(&"broken_chain", Tier.MID | Tier.SMALL)
	add_type(&"flare", Tier.MID | Tier.SMALL)
	add_type(&"cell_star", Tier.MID | Tier.SMALL)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id:
		&"megaphone":
			_megaphone(p, col, col2, key)
		&"spray_stencil":
			_spray_stencil(p, col, col2, key)
		&"wanted_poster":
			_wanted_poster(p, col, col2, key)
		&"barricade":
			_barricade(p, col, col2, key)
		&"broken_chain":
			_broken_chain(p, col, col2, key)
		&"flare":
			_flare(p, col, col2, key)
		_:
			_cell_star(p, col, col2, key)


## The face the wanted poster of `key` shows (a Face value).
static func face_of(key: int) -> int:
	return NbHash.index(key, 77, FACES)


## The cell mark: six stencil pieces of a hex ring (bridges left between them) and a lightning bolt through it, centred at `c`,
## radius `r`, turned by `a`.
static func cell_mark(c: Vector2, r: float, a: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var gap: float = 0.13
	for i in 6:
		var a0: float = TAU * float(i) / 6.0 + gap
		var a1: float = TAU * float(i + 1) / 6.0 - gap
		var seg := PackedVector2Array()
		for t in [a0, a1]:
			seg.append(Vector2(cos(t), sin(t)) * r)
		for t in [a1, a0]:
			seg.append(Vector2(cos(t), sin(t)) * r * 0.74)
		out.append(xf(seg, a, c))
	var bolt := PackedVector2Array([Vector2(0.12, -1.0), Vector2(-0.34, 0.08), Vector2(-0.04, 0.08), Vector2(-0.16, 1.0), Vector2(0.34, -0.14),
		Vector2(0.04, -0.14), Vector2(0.2, -1.0)])
	var scaled := PackedVector2Array()
	for q in bolt:
		scaled.append(q * r * 0.62)
	out.append(xf(scaled, a, c))
	return out


## A megaphone, tilted: a rear grip body with a cap, a pistol grip with a trigger, the bell with hazard bands, the mouth (a lit rim, a
## dark throat with a grille and a speaker glow), a strap and sound rings in the accent.
static func _megaphone(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = -0.3 + NbHash.range_f(key, 1, -0.08, 0.08)
	var off := Vector2(-0.06, 0.06)
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	# sound rings beyond the mouth
	for i in 3:
		var r: float = 0.5 + 0.16 * float(i)
		var arc := PackedVector2Array()
		for q in 11:
			var t: float = deg_to_rad(-38.0 + 76.0 * float(q) / 10.0)
			arc.append(Vector2(0.18 + cos(t) * r, sin(t) * r * 1.1))
		arc = xf(arc, a, off)
		p.stroke(arc, 0.1, Color(col2, 0.16))
		p.stroke(arc, 0.06, ink)
		p.stroke(arc, 0.032, NbPainter.tone(col2, 0.6 - 0.4 * float(i)))
		p.stroke(NbPainter.moved(arc, NbPainter.LIGHT * 0.01), 0.01, NbPainter.tone(col2, 2.0))
	# the strap
	var strap := NbPainter.smooth_line(xf(PackedVector2Array([Vector2(-0.68, -0.18), Vector2(-0.5, -0.6), Vector2(0.0, -0.66), Vector2(0.3, -0.42)]), a, off), 2)
	tube(p, strap, 0.05, NbPainter.tone(col2, -1.2))
	# the grip and the trigger
	var grip := xf(PackedVector2Array([Vector2(-0.52, 0.12), Vector2(-0.3, 0.12), Vector2(-0.36, 0.78), Vector2(-0.6, 0.78)]), a, off)
	p.plate(NbPainter.smooth(grip, 1), NbPainter.tone(metal, -0.4), 0.08, 0.9)
	for i in 4:
		var y: float = 0.34 + 0.1 * float(i)
		p.seam(xf(PackedVector2Array([Vector2(-0.56 + 0.01 * float(i), y), Vector2(-0.34, y)]), a, off), metal)
	var trig := xf(PackedVector2Array([Vector2(-0.26, 0.14), Vector2(-0.16, 0.16), Vector2(-0.2, 0.36), Vector2(-0.28, 0.32)]), a, off)
	p.plate(trig, NbPainter.tone(col2, -0.6), 0.03, 0.7)
	# the rear body and its cap
	var body := xf(NbPainter.cut_rect(Rect2(-0.84, -0.22, 0.72, 0.44), 0.08), a, off)
	p.plate(body, col, 0.12)
	hero_finish(p, body, col, key)
	for x in [-0.62, -0.4]:
		p.seam(xf(PackedVector2Array([Vector2(x, -0.2), Vector2(x, 0.2)]), a, off), col)
	p.plate(xf(NbPainter.oval(Vector2(-0.86, 0.0), Vector2(0.08, 0.24), 18), a, off), NbPainter.tone(metal, 0.4), 0.05, 0.8)
	var led: Vector2 = Vector2(-0.5, -0.06).rotated(a) + off
	p.glow(led, 0.08, col2, 0.6)
	p.disc(led, 0.026, NbPainter.tone(col2, 1.8))
	# the bell
	var bell := xf(PackedVector2Array([Vector2(-0.16, -0.24), Vector2(0.58, -0.62), Vector2(0.58, 0.62), Vector2(-0.16, 0.24)]), a, off)
	p.plate(bell, col, 0.16)
	hero_finish(p, bell, col, key + 7)
	for i in 2:
		var x0: float = 0.06 + 0.26 * float(i)
		var band := xf(PackedVector2Array([Vector2(x0, -1.0), Vector2(x0 + 0.1, -1.0), Vector2(x0 + 0.1, 1.0), Vector2(x0, 1.0)]), a, off)
		for piece in NbPainter.inside(band, bell):
			p.fill1(piece, NbPainter.tone(col2, -0.2))
			for j in 6:
				var sy: float = -0.7 + 0.26 * float(j)
				var stripe := xf(PackedVector2Array([Vector2(x0, sy), Vector2(x0 + 0.1, sy + 0.08), Vector2(x0 + 0.1, sy + 0.2), Vector2(x0, sy + 0.12)]), a, off)
				for s2 in NbPainter.inside(stripe, piece):
					p.fill1(s2, Color(ink, 0.85))
			p.stroke(piece, p.inner_w(1.0), ink, true)
	if p.hero:
		p.stipple(bell, 160, 0.007, Color(ink, 0.3), key + 9)
	# the mouth: rim, throat, grille, the speaker glow
	var rim := xf(NbPainter.oval(Vector2(0.6, 0.0), Vector2(0.16, 0.64), 32), a, off)
	p.plate(rim, NbPainter.tone(metal, 0.8), 0.07, 0.9)
	var throat := xf(NbPainter.oval(Vector2(0.62, 0.0), Vector2(0.11, 0.54), 28), a, off)
	p.recess(throat, metal, 0.05)
	p.glow(Vector2(0.64, 0.0).rotated(a) + off, 0.24, col2, 0.4)
	var cone := xf(NbPainter.oval(Vector2(0.63, 0.0), Vector2(0.06, 0.24), 20), a, off)
	p.plate(cone, NbPainter.tone(col2, -0.4), 0.03, 0.6)
	var gap: float = 0.05 if p.hero else 0.08
	var gy: float = -0.5
	while gy < 0.5:
		for piece in Geometry2D.intersect_polyline_with_polygon(xf(PackedVector2Array([Vector2(0.4, gy), Vector2(0.8, gy)]), a, off), throat):
			p.stroke(piece, p.inner_w(1.0), Color(ink, 0.6))
		gy += gap
	p.disc(Vector2(0.6, -0.2).rotated(a) + off, 0.03, NbPainter.HOT)
	p.bolt(Vector2(0.54, -0.52).rotated(a) + off, 0.03, metal)
	p.bolt(Vector2(0.54, 0.52).rotated(a) + off, 0.03, metal)
	p.overspray(18, 1.0, 1.12, col, key)


## A spray stencil: a tilted cardboard plate with rough edges, taped corners and a dog-ear, the cell mark cut out of it (the paint of
## the accent sprayed through the cuts onto the wall behind), spray haze round it and a speckle of overspray on the card.
static func _spray_stencil(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = NbHash.range_f(key, 1, -0.22, 0.22)
	var ink: Color = NbPainter.INK
	var card: Color = CARD.lerp(col, 0.18)
	p.glow(Vector2(0.06, 0.04), 1.0, col2, 0.16)
	var sheet: PackedVector2Array = NbPainter.rough(xf(NbPainter.cut_rect(Rect2(-0.84, -0.84, 1.68, 1.68), 0.0), a), 0.02, key + 3, 3)
	p.plate(sheet, card, 0.1)
	hero_finish(p, sheet, card, key)
	p.mottle(sheet, card, 24, 0.18, key + 4)
	# the cuts: a recess with the wall's spray glowing through
	var mark: Array[PackedVector2Array] = cell_mark(Vector2(0.0, 0.02).rotated(a), 0.62, a)
	for cut in mark:
		p.recess(cut, card, 0.04)
		var shrunk: Array[PackedVector2Array] = NbPainter.offset(cut, -0.025)
		var lit: PackedVector2Array = shrunk[0] if shrunk.size() > 0 else cut
		p.fill1(lit, NbPainter.tone(col2, -0.3))
		p.stipple(lit, 50 if p.hero else 16, 0.01, Color(NbPainter.tone(col2, 1.6), 0.8), key + 11)
		p.fill(NbPainter.band(lit, NbPainter.LIGHT * -0.03), Color(NbPainter.tone(col2, 1.2), 0.5))
	# overspray specks of the accent round the cuts, on the card
	var halo: PackedVector2Array = NbPainter.oval(Vector2.ZERO, Vector2(0.78, 0.78), 24)
	for piece in NbPainter.inside(halo, sheet):
		p.stipple(piece, 220 if p.hero else 70, 0.009, Color(col2, 0.55), key + 13)
	# a dog-ear at the lower right and tape at two corners
	var c: Vector2 = Vector2(0.84, 0.84).rotated(a)
	var ear := PackedVector2Array([c + Vector2(-0.3, 0.0).rotated(a), c, c + Vector2(0.0, -0.3).rotated(a)])
	var fold := PackedVector2Array([c + Vector2(-0.3, 0.0).rotated(a), c + Vector2(-0.3, -0.3).rotated(a), c + Vector2(0.0, -0.3).rotated(a)])
	p.fill1(ear, NbPainter.tone(col2, -2.6))
	p.plate(fold, NbPainter.tone(card, 0.8), 0.04, 0.7)
	for q in [Vector2(-0.84, -0.84), Vector2(0.84, -0.84)]:
		var tq: Vector2 = q.rotated(a)
		var ta: float = a + (0.78 if q.x < 0.0 else -0.78)
		var tape := xf(NbPainter.cut_rect(Rect2(-0.24, -0.08, 0.48, 0.16), 0.0), ta, tq)
		p.fill1(tape, Color(NbPainter.tone(PAPER, -0.4), 0.78))
		p.stroke(tape, p.inner_w(0.8), Color(ink, 0.4), true)
		p.fill(NbPainter.band(tape, Vector2(0.0, 0.03).rotated(ta)), Color(NbPainter.HOT, 0.25))
	p.stroke(PackedVector2Array([Vector2(-0.6, 0.66).rotated(a), Vector2(0.4, 0.66).rotated(a)]), p.inner_w(1.0), Color(ink, 0.35))
	p.overspray(26, 0.96, 1.12, col2, key)


## Paints the poster's face (`face`, a Face value) at FACE_SCALE about `at`: the painter's scale and centre are shifted for the call
## and put back after, so the robot, mech and skull paint as they do on their own.
static func _face(p: NbPainter, face: int, at: Vector2, col: Color, col2: Color, key: int) -> void:
	var k0: float = p.k
	var c0: Vector2 = p.centre
	var h0: bool = p.hero
	p.centre = c0 + at * k0
	p.k = k0 * FACE_SCALE
	p.hero = false
	match face:
		Face.FACE_BOT:
			NbMotifArt.robot(p, col, col2, key)
		Face.FACE_MECH:
			NbMotifArt.mech(p, col, col2, key)
		Face.FACE_SKULL:
			NbMotifArt.skull(p, col, col2, key)
		_:
			mask(p, col, col2, key)
	p.k = k0
	p.centre = c0
	p.hero = h0


## An original smiling mask (no human face: a porcelain mask; not the Guy Fawkes design): a strap behind, an egg-shaped shell with
## raised brows and cheeks, arched eye slits (happy, dark, a glint of the accent inside), painted thin brows, a wide crescent grin cut
## with curled corners, a diamond under one eye in the accent, blush in the paint, a crack from the brow.
static func mask(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var shell_col: Color = NbPalette.H_F4F2EC.lerp(col, 0.1)
	var strap := NbPainter.smooth_line(PackedVector2Array([Vector2(-1.02, -0.36), Vector2(-0.6, -0.26), Vector2(0.6, -0.26), Vector2(1.02, -0.36)]), 2)
	tube(p, strap, 0.08, NbPainter.tone(col2, -1.6))
	var shell: PackedVector2Array = NbPainter.smooth(NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.98), Vector2(0.52, -0.9), Vector2(0.82, -0.56),
		Vector2(0.84, -0.08), Vector2(0.7, 0.42), Vector2(0.42, 0.8), Vector2(0.0, 0.96)])), 2)
	p.plate(shell, shell_col, 0.16)
	p.tonal_steps(shell, shell_col, 4, 0.04, 0.1)
	# raised cheeks and brow ridges
	for sx in [-1.0, 1.0]:
		var cheek := NbPainter.oval(Vector2(0.44 * sx, 0.18), Vector2(0.22, 0.17), 20)
		p.shade(cheek, NbPainter.tone(shell_col, 0.2), 0.08)
		p.glow(Vector2(0.44 * sx, 0.22), 0.2, col, 0.22)
		var ridge := PackedVector2Array()
		for i in 9:
			var t: float = float(i) / 8.0
			ridge.append(Vector2(sx * lerpf(0.12, 0.66, t), -0.42 - 0.14 * sin(t * PI)))
		p.stroke(NbPainter.moved(ridge, Vector2(0.0, 0.03)), p.inner_w(2.4), Color(NbPainter.tone(shell_col, -1.4), 0.5))
		p.stroke(ridge, p.inner_w(1.6), ink)
		# the eye slit: an arch, wide in the middle, pointed at the ends
		var slit := PackedVector2Array()
		for i in 13:
			var t2: float = float(i) / 12.0
			slit.append(Vector2(sx * lerpf(0.14, 0.62, t2), -0.14 - 0.17 * sin(t2 * PI)))
		for i in range(11, 0, -1):
			var t3: float = float(i) / 12.0
			slit.append(Vector2(sx * lerpf(0.14, 0.62, t3), -0.14 - 0.06 * sin(t3 * PI)))
		p.recess(slit, shell_col, 0.04)
		p.disc(Vector2(0.4 * sx, -0.2), 0.03, Color(col2, 0.9))
		p.glow(Vector2(0.4 * sx, -0.2), 0.06, col2, 0.5)
	# the nose ridge
	p.stroke(PackedVector2Array([Vector2(0.04, -0.3), Vector2(0.06, 0.12), Vector2(-0.04, 0.2)]), p.inner_w(1.4), Color(NbPainter.tone(shell_col, -1.6), 0.6))
	# the grin: a crescent cut with curled corners
	var grin := PackedVector2Array()
	for i in 17:
		var t4: float = float(i) / 16.0
		grin.append(Vector2(lerpf(-0.5, 0.5, t4), 0.3 + 0.22 * sin(t4 * PI)))
	for i in range(15, 0, -1):
		var t5: float = float(i) / 16.0
		grin.append(Vector2(lerpf(-0.5, 0.5, t5), 0.32 + 0.08 * sin(t5 * PI)))
	p.recess(grin, shell_col, 0.035)
	for sx in [-1.0, 1.0]:
		var curl := NbPainter.smooth_line(PackedVector2Array([Vector2(0.5 * sx, 0.3), Vector2(0.62 * sx, 0.22), Vector2(0.6 * sx, 0.12), Vector2(0.52 * sx, 0.14)]), 2)
		p.stroke(curl, p.inner_w(1.8), ink)
	# the diamond under one eye, blush specks, the crack
	var dx: float = -0.42 if NbHash.unit(key, 5) < 0.5 else 0.42
	var dia := PackedVector2Array([Vector2(dx, -0.02), Vector2(dx + 0.07, 0.1), Vector2(dx, 0.22), Vector2(dx - 0.07, 0.1)])
	p.plate(dia, col2, 0.025, 0.6)
	p.cracks(shell, Vector2(0.3, -0.86), PI * 0.5 + 0.3, 0.5, shell_col, key * 5 + 2, 3, 1.0)
	p.stipple(shell, 60, 0.008, Color(ink, 0.25), key + 8)


## The poster header word, lettered with stroked polylines (a unit box, y down) so it never depends on a font being warmed.
const HEADER_WORD := "WANTED"
const HEADER_GLYPHS := {
	"W": [[Vector2(0, 0), Vector2(0.25, 1), Vector2(0.5, 0.3), Vector2(0.75, 1), Vector2(1, 0)]],
	"A": [[Vector2(0, 1), Vector2(0.5, 0), Vector2(1, 1)], [Vector2(0.2, 0.65), Vector2(0.8, 0.65)]],
	"N": [[Vector2(0, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]],
	"T": [[Vector2(0, 0), Vector2(1, 0)], [Vector2(0.5, 0), Vector2(0.5, 1)]],
	"E": [[Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)], [Vector2(0, 0.5), Vector2(0.8, 0.5)]],
	"D": [[Vector2(0, 0), Vector2(0, 1), Vector2(0.6, 1), Vector2(1, 0.7), Vector2(1, 0.3), Vector2(0.6, 0)]],
}
## A header letter's box and stroke width (motif units).
const HEADER_LETTER := Vector2(0.15, 0.14)
const HEADER_STROKE := 0.03
## NB1m: below this letter height (result px) the header is a plain bar: strokes of a smaller WANTED blur into a garbled word.
const HEADER_MIN_LETTER_PX := 8.0


## NB1m: whether a poster painted at `px_per_unit` result pixels per motif unit letters its header (else a plain bar).
static func header_lettered(px_per_unit: float) -> bool:
	return HEADER_LETTER.y * px_per_unit >= HEADER_MIN_LETTER_PX


## A torn wanted poster pinned to the wall: rough paper with a ripped-off corner, creases and stains, an ink header band with knocked-
## out block letters, a mugshot frame (a dark height chart behind a mask, bot, mech or skull by seed), a reward strip with a barcode,
## a stamp ring in the paint and push pins.
static func _wanted_poster(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = NbHash.range_f(key, 1, -0.12, 0.12)
	var ink: Color = NbPainter.INK
	var paper: Color = PAPER.lerp(col, 0.08)
	var outline := PackedVector2Array([Vector2(-0.8, -1.0), Vector2(0.8, -1.0), Vector2(0.8, 0.62), Vector2(0.62, 0.7), Vector2(0.56, 0.86),
		Vector2(0.4, 0.92), Vector2(0.34, 1.0), Vector2(-0.8, 1.0)])
	var sheet: PackedVector2Array = NbPainter.rough(xf(outline, a), 0.016, key + 3, 3)
	p.fill1(NbPainter.moved(sheet, Vector2(0.05, 0.05)), Color(ink, 0.35))
	p.plate(sheet, paper, 0.06, 0.9)
	p.mottle(sheet, paper, 40 if p.hero else 16, 0.2, key + 4)
	if p.hero:
		p.stipple(sheet, 260, 0.006, Color(NbPainter.tone(paper, -2.0), 0.35), key + 5)
	for seg in [[Vector2(-0.8, -0.18), Vector2(0.8, -0.24)], [Vector2(-0.1, -1.0), Vector2(0.02, 1.0)]]:
		for piece in Geometry2D.intersect_polyline_with_polygon(xf(PackedVector2Array(seg), a), sheet):
			p.seam(piece, paper)
	# the header band with knocked-out block letters
	var head := xf(NbPainter.cut_rect(Rect2(-0.68, -0.9, 1.36, 0.24), 0.02), a)
	p.fill1(head, NbPainter.tone(ink, 0.4))
	if header_lettered(p.k / float(p.ss)):
		for i in HEADER_WORD.length():
			var gx: float = -0.6 + 0.2 * float(i)
			for line: Array in HEADER_GLYPHS[HEADER_WORD[i]]:
				var pts := PackedVector2Array()
				for q: Vector2 in line:
					pts.append(xf(PackedVector2Array([Vector2(gx + q.x * HEADER_LETTER.x, -0.85 + q.y * HEADER_LETTER.y)]), a)[0])
				p.stroke(pts, HEADER_STROKE, paper)
	else:
		# NB1m: too small to letter cleanly: a plain header bar with one paper rule, never garbled strokes
		p.stroke(xf(PackedVector2Array([Vector2(-0.56, -0.78), Vector2(0.56, -0.78)]), a), HEADER_STROKE * 0.6, Color(paper, 0.7))
	# the mugshot: frame, the height chart, the face
	var frame := xf(NbPainter.cut_rect(Rect2(-0.56, -0.6, 1.12, 1.0), 0.02), a)
	p.plate(frame, NbPainter.tone(col2, -2.4), 0.04, 0.8)
	var ph: PackedVector2Array = NbPainter.offset(frame, -0.04)[0]
	for i in 9:
		var y: float = -0.52 + 0.1 * float(i)
		var long: bool = i % 2 == 0
		for piece in NbPainter.inside(xf(PackedVector2Array([Vector2(-0.56, y), Vector2(0.56, y), Vector2(0.56, y + 0.01), Vector2(-0.56, y + 0.01)]), a), ph):
			p.fill1(piece, Color(col2, 0.3 if long else 0.15))
	p.glow(FACE_AT.rotated(a), 0.42, col2, 0.25)
	_face(p, face_of(key), FACE_AT.rotated(a), col, col2, key)
	# the reward strip and barcode
	var strip := xf(NbPainter.cut_rect(Rect2(-0.62, 0.5, 0.9, 0.14), 0.0), a)
	p.fill1(strip, NbPainter.tone(col, -0.4))
	p.fill1(xf(NbPainter.cut_rect(Rect2(-0.56, 0.54, 0.5, 0.06), 0.0), a), Color(paper, 0.9))
	var bx: float = -0.62
	while bx < 0.1:
		var bw: float = 0.012 + 0.018 * NbHash.unit(key, 40 + int(bx * 100.0))
		p.fill1(xf(NbPainter.cut_rect(Rect2(bx, 0.72, bw, 0.14), 0.0), a), Color(ink, 0.85))
		bx += bw + 0.018
	# the stamp ring
	var sc: Vector2 = Vector2(0.48, 0.52).rotated(a)
	var sa: float = a + NbHash.range_f(key, 7, -0.6, 0.6)
	p.stroke(NbPainter.oval(sc, Vector2(0.2, 0.2), 24), 0.035, Color(col, 0.8), true)
	p.stroke(NbPainter.oval(sc, Vector2(0.15, 0.15), 24), p.inner_w(1.2), Color(col, 0.7), true)
	p.fill1(xf(_star(5, 0.1, 0.04), sa, sc), Color(col, 0.8))
	# push pins at the top corners
	for q in [Vector2(-0.7, -0.96), Vector2(0.7, -0.96)]:
		var pq: Vector2 = q.rotated(a)
		p.disc(pq + Vector2(0.03, 0.04), 0.06, Color(ink, 0.4))
		p.plate(NbPainter.oval(pq, Vector2(0.06, 0.06), 16), col2, 0.03, 0.8)
		p.disc(pq + NbPainter.LIGHT * 0.025, 0.016, NbPainter.HOT)
	p.overspray(14, 1.0, 1.12, col, key)


## A star outline of `n` points (outer radius `r0`, inner `r1`), the first point up.
static func _star(n: int, r0: float, r1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n * 2:
		var t: float = -PI * 0.5 + PI * float(i) / float(n)
		var r: float = r0 if i % 2 == 0 else r1
		out.append(Vector2(cos(t), sin(t)) * r)
	return out


## A street barricade: a tyre stack and a propped corrugated sheet behind, a ribbed drum, the sawhorse barrier with a hazard-striped
## board and a beacon on it, a row of sandbags in front, all on a cast shadow.
static func _barricade(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	p.fill1(NbPainter.oval(Vector2(0.0, 0.9), Vector2(1.04, 0.14), 28), Color(ink, 0.45))
	# the corrugated sheet, propped at an angle
	var sheet := PackedVector2Array([Vector2(-0.36, -0.86), Vector2(0.38, -0.96), Vector2(0.5, 0.5), Vector2(-0.3, 0.56)])
	p.plate(sheet, NbPainter.tone(metal, 0.3), 0.08, 0.9)
	hero_finish(p, sheet, metal, key)
	for i in 8:
		var t: float = (float(i) + 0.5) / 8.0
		var top: Vector2 = sheet[0].lerp(sheet[1], t)
		var bot: Vector2 = sheet[3].lerp(sheet[2], t)
		p.seam(PackedVector2Array([top, bot]), metal)
		p.stroke(PackedVector2Array([top + Vector2(0.03, 0.0), bot + Vector2(0.03, 0.0)]), p.inner_w(2.0), Color(NbPainter.tone(metal, -1.4), 0.4))
	p.cracks(sheet, Vector2(0.2, -0.9), PI * 0.5, 0.5, metal, key * 3 + 1, 2, 0.8)
	# the tyre stack (left)
	for i in 2:
		var c := Vector2(-0.68, 0.62 - 0.28 * float(i))
		var tyre := NbPainter.oval(c, Vector2(0.32, 0.15), 28)
		p.plate(tyre, NbPainter.tone(ink, 0.9), 0.06, 0.9)
		for j in 7:
			var tx: float = c.x - 0.26 + 0.086 * float(j)
			p.stroke(PackedVector2Array([Vector2(tx, c.y + 0.02), Vector2(tx + 0.03, c.y + 0.12)]), p.inner_w(1.0), Color(NbPainter.tone(ink, 2.0), 0.7))
		p.recess(NbPainter.oval(c + Vector2(0.0, -0.03), Vector2(0.15, 0.05), 20), NbPainter.tone(ink, 1.4), 0.02)
	# the drum (right)
	var drum := NbPainter.cut_rect(Rect2(0.46, -0.08, 0.5, 0.86), 0.04)
	p.plate(drum, NbPainter.tone(col2, -0.8), 0.12)
	hero_finish(p, drum, NbPainter.tone(col2, -0.8), key + 5)
	for y in [0.12, 0.5]:
		p.stroke(PackedVector2Array([Vector2(0.46, y), Vector2(0.96, y)]), 0.04, ink)
		p.stroke(PackedVector2Array([Vector2(0.47, y - 0.012), Vector2(0.95, y - 0.012)]), 0.012, NbPainter.tone(col2, 1.2))
	p.plate(NbPainter.oval(Vector2(0.71, -0.08), Vector2(0.25, 0.06), 20), NbPainter.tone(col2, -0.3), 0.03, 0.8)
	var label := NbPainter.cut_rect(Rect2(0.56, 0.2, 0.3, 0.22), 0.02)
	p.fill1(label, NbPainter.tone(PAPER, -0.5))
	p.fill1(NbPainter.oval(Vector2(0.71, 0.31), Vector2(0.07, 0.07), 3, -PI * 0.5), FLAME)
	p.stroke(NbPainter.oval(Vector2(0.71, 0.31), Vector2(0.07, 0.07), 3, -PI * 0.5), p.inner_w(1.2), ink, true)
	# the sawhorse: legs, the striped board, the beacon
	for sx in [-1.0, 1.0]:
		for dx in [-0.12, 0.12]:
			var leg := PackedVector2Array([Vector2(0.56 * sx, 0.0), Vector2(0.56 * sx + dx, 0.78)])
			tube(p, leg, 0.07, metal)
	var board := NbPainter.cut_rect(Rect2(-0.98, -0.16, 1.96, 0.26), 0.03)
	p.plate(board, NbPalette.H_F4F2EC.lerp(col, 0.1), 0.08)
	var sx2: float = -1.2
	while sx2 < 1.0:
		var stripe := PackedVector2Array([Vector2(sx2, 0.1), Vector2(sx2 + 0.14, 0.1), Vector2(sx2 + 0.34, -0.16), Vector2(sx2 + 0.2, -0.16)])
		for piece in NbPainter.inside(stripe, board):
			p.fill1(piece, col)
			p.shade(piece, col, 0.04)
		sx2 += 0.28
	p.stroke(board, p.outer_w(0.6), ink, true)
	if p.hero:
		p.wear(board, col, key + 17, 18)
	for q in [Vector2(-0.88, -0.03), Vector2(0.88, -0.03)]:
		p.bolt(q, 0.03, metal)
	var bc := Vector2(-0.3, -0.26)
	p.plate(NbPainter.cut_rect(Rect2(-0.4, -0.22, 0.2, 0.08), 0.02), NbPainter.tone(ink, 1.0), 0.03, 0.8)
	p.glow(bc, 0.34, col2, 0.5)
	p.plate(NbPainter.smooth(NbPainter.cut_rect(Rect2(-0.38, -0.44, 0.16, 0.22), 0.06), 1), NbPainter.tone(col2, 0.6), 0.05, 0.8)
	p.disc(bc + Vector2(-0.03, -0.06), 0.025, NbPainter.HOT)
	# sandbags along the front
	var cloth: Color = CARD.lerp(col, 0.12)
	for i in 5:
		var c2 := Vector2(-0.84 + 0.42 * float(i), 0.74 + 0.03 * float(i % 2))
		var bag: PackedVector2Array = NbPainter.rough(NbPainter.oval(c2, Vector2(0.23, 0.13), 22), 0.012, key + 30 + i, 0)
		p.plate(bag, cloth, 0.07, 0.9)
		p.stroke(PackedVector2Array([c2 + Vector2(-0.16, -0.02), c2 + Vector2(0.16, -0.04)]), p.inner_w(0.9), Color(ink, 0.5))
		if p.hero:
			p.stipple(bag, 40, 0.006, Color(NbPainter.tone(cloth, -1.8), 0.5), key + 40 + i)
	p.overspray(16, 1.0, 1.12, col, key)


## A chain snapped in the middle, on a diagonal: two whole links each side (face-on rings and edge-on bars), the broken half links
## with jagged ends lifted apart, a spark of the accent in the gap.
static func _broken_chain(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = -0.62 + NbHash.range_f(key, 1, -0.06, 0.06)
	var metal: Color = NbPainter.tone(metal_of(col), 1.0)
	var ink: Color = NbPainter.INK
	for side in [-1.0, 1.0]:
		var far := capsule(Vector2(0.72 * side, 0.0), Vector2(0.98 * side, 0.0), 0.15, 8)
		far.append(far[0])
		tube(p, xf(far, a), 0.11, metal)
		var edge := xf(capsule(Vector2(0.44 * side, 0.0), Vector2(0.66 * side, 0.0), 0.045, 6), a)
		p.plate(edge, NbPainter.tone(metal, -0.3), 0.04, 0.9)
		# the broken half: a C opening toward the gap, its two ends jagged and lifted
		var half := PackedVector2Array()
		var lift: float = 0.06 * side
		for i in 11:
			var t: float = PI * 0.5 + PI * float(i) / 10.0
			var q := Vector2(0.2 * side + cos(t) * 0.16 * side, sin(t) * 0.15)
			half.append(q + Vector2(0.0, -lift * absf(q.y) * 2.0))
		half.insert(0, half[0] + Vector2(-0.04 * side, 0.0))
		half.append(half[half.size() - 1] + Vector2(-0.04 * side, 0.0))
		tube(p, xf(half, a), 0.11, metal)
		for e in [half[0], half[half.size() - 1]]:
			var ec: Vector2 = e.rotated(a)
			p.fill1(PackedVector2Array([ec + Vector2(-0.04, -0.03), ec + Vector2(0.0, -0.06), ec + Vector2(0.04, -0.02), ec + Vector2(0.03, 0.04),
				ec + Vector2(-0.03, 0.03)]), NbPainter.tone(metal, -1.6))
			p.disc(ec + NbPainter.LIGHT * 0.02, 0.012, NbPainter.tone(col2, 1.6))
	p.glow(Vector2.ZERO, 0.4, col2, 0.5)
	var star := PackedVector2Array()
	for i in 16:
		var t2: float = TAU * float(i) / 16.0
		star.append(Vector2(cos(t2), sin(t2)) * (0.22 if i % 2 == 0 else 0.06) * (1.0 if i % 4 == 0 else 0.65))
	p.plate(star, NbPainter.tone(col2, 1.2), 0.02, 0.5)
	p.disc(Vector2.ZERO, 0.04, NbPainter.HOT)
	for i in 6:
		var t3: float = NbHash.range_f(key, 20 + i, 0.0, TAU)
		var q2 := Vector2(cos(t3), sin(t3)) * NbHash.range_f(key, 30 + i, 0.26, 0.44)
		p.stroke(PackedVector2Array([q2, q2 * 1.22]), p.inner_w(1.6), NbPainter.tone(col2, 1.6))
	p.overspray(12, 1.0, 1.12, col, key)


## A signal flare on the diagonal: a striker cap and ring bands on a paper-wrapped tube, the burning head (a big orange glow, flame
## tongues, a yellow-white core), sparks and a smoke trail.
static func _flare(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = -0.8 + NbHash.range_f(key, 1, -0.1, 0.1)
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var head: Vector2 = Vector2(0.62, 0.0).rotated(a) + Vector2(-0.08, 0.08)
	# smoke curling up from the head
	var smoke := NbPainter.smooth_line(PackedVector2Array([head, head + Vector2(-0.2, -0.24), head + Vector2(-0.04, -0.5), head + Vector2(-0.28, -0.8)]), 2)
	for i in smoke.size():
		var t: float = float(i) / float(smoke.size() - 1)
		p.disc(smoke[i], 0.06 + 0.12 * t, Color(NbPainter.tone(col2, -2.2), 0.12))
	p.glow(head, 0.6, FLAME, 0.4)
	# the tube
	var body := xf(capsule(Vector2(-0.86, 0.0), Vector2(0.5, 0.0), 0.15, 8), a, Vector2(-0.08, 0.08))
	p.plate(body, col, 0.12)
	hero_finish(p, body, col, key)
	var wrap := xf(NbPainter.cut_rect(Rect2(-0.36, -0.15, 0.6, 0.3), 0.0), a, Vector2(-0.08, 0.08))
	for piece in NbPainter.inside(wrap, body):
		p.fill1(piece, NbPainter.tone(PAPER, -0.3))
		p.shade(piece, NbPainter.tone(PAPER, -0.3), 0.06)
		for j in 4:
			var sx: float = -0.3 + 0.14 * float(j)
			for s2 in NbPainter.inside(xf(PackedVector2Array([Vector2(sx, -0.2), Vector2(sx + 0.06, -0.2), Vector2(sx + 0.12, 0.2), Vector2(sx + 0.06, 0.2)]), a, Vector2(-0.08, 0.08)), piece):
				p.fill1(s2, Color(col, 0.85))
		p.stroke(piece, p.inner_w(1.0), ink, true)
	var cap := xf(NbPainter.cut_rect(Rect2(-0.96, -0.17, 0.24, 0.34), 0.06), a, Vector2(-0.08, 0.08))
	p.plate(cap, NbPainter.tone(metal, 0.4), 0.05, 0.9)
	for x in [-0.9, -0.8]:
		p.seam(xf(PackedVector2Array([Vector2(x, -0.15), Vector2(x, 0.15)]), a, Vector2(-0.08, 0.08)), metal)
	p.stroke(xf(PackedVector2Array([Vector2(0.36, -0.15), Vector2(0.36, 0.15)]), a, Vector2(-0.08, 0.08)), 0.04, NbPainter.tone(ink, 0.6))
	# the flame
	for i in 7:
		var t2: float = a + NbHash.range_f(key, 10 + i, -1.1, 1.1)
		var ln: float = NbHash.range_f(key, 20 + i, 0.22, 0.42)
		var dir := Vector2(cos(t2), sin(t2))
		var nrm := Vector2(-dir.y, dir.x)
		var tongue := PackedVector2Array([head + nrm * 0.07, head + dir * ln * 0.6 + nrm * 0.05, head + dir * ln, head + dir * ln * 0.6 - nrm * 0.04, head - nrm * 0.07])
		p.fill1(NbPainter.smooth(tongue, 1), Color(FLAME, 0.85))
	p.disc(head, 0.16, FLAME)
	p.disc(head, 0.11, FLAME_CORE)
	p.disc(head, 0.05, NbPainter.HOT)
	for i in 8:
		var t3: float = NbHash.range_f(key, 40 + i, 0.0, TAU)
		var q := head + Vector2(cos(t3), sin(t3)) * NbHash.range_f(key, 50 + i, 0.24, 0.5)
		p.disc(q, NbHash.range_f(key, 60 + i, 0.012, 0.026), FLAME_CORE)
	p.overspray(12, 1.0, 1.12, col, key)


## The cell's burst star (invented: five faceted points, one tone each side of a ridge, ten short burst rays between them, a broken
## ring and a hex cell in the middle with a glowing core); not a national or party star.
static func _cell_star(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var a: float = NbHash.range_f(key, 1, -0.15, 0.15)
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	# burst rays and the broken ring
	for i in 10:
		var t: float = a - PI * 0.5 + PI * float(i) / 5.0 + PI / 5.0
		var r0: float = 0.6
		var r1: float = 0.98 if i % 2 == 0 else 0.84
		var w: float = 0.05
		var dir := Vector2(cos(t), sin(t))
		var nrm := Vector2(-dir.y, dir.x)
		var ray := PackedVector2Array([dir * r0 + nrm * w, dir * r1, dir * r0 - nrm * w])
		p.plate(ray, NbPainter.tone(col2, -0.2), 0.02, 0.7)
	for i in 5:
		var arc := PackedVector2Array()
		for q in 9:
			var t2: float = a - PI * 0.5 + TAU * float(i) / 5.0 + 0.24 + (TAU / 5.0 - 0.48) * float(q) / 8.0
			arc.append(Vector2(cos(t2), sin(t2)) * 0.74)
		p.stroke(arc, 0.08, ink)
		p.stroke(arc, 0.045, NbPainter.tone(metal, 0.6))
		p.stroke(NbPainter.moved(arc, NbPainter.LIGHT * 0.012), 0.012, NbPainter.tone(metal, 2.0))
	# the star, faceted
	var outline: PackedVector2Array = xf(_star(5, 0.98, 0.4), a)
	p.glow_poly(outline, 0.1, col, 0.25)
	p.contour(outline)
	for i in 5:
		var tip: Vector2 = outline[i * 2]
		var lv: Vector2 = outline[(i * 2 + 9) % 10]
		var rv: Vector2 = outline[i * 2 + 1]
		for f in 2:
			var face := PackedVector2Array([Vector2.ZERO, tip, lv if f == 0 else rv])
			var n: Vector2 = ((face[1] + face[2]) * 0.5).normalized()
			var lit: float = -n.dot(NbPainter.LIGHT)
			p.fill1(face, NbPainter.tone(col, lit * 1.2 + (0.4 if f == 0 else -0.4)))
		p.stroke(PackedVector2Array([Vector2.ZERO, tip]), p.inner_w(1.0), Color(ink, 0.6))
	p.stroke(outline, p.inner_w(1.0), Color(NbPainter.tone(col, 2.0), 0.6), true)
	if p.hero:
		p.mottle(outline, col, 30, 0.12, key + 3)
		p.pits(outline, 40, Vector2(0.004, 0.01), col, key + 4)
	# the hex cell with its core
	var hex: PackedVector2Array = NbPainter.oval(Vector2.ZERO, Vector2(0.22, 0.22), 6, a + PI / 6.0)
	p.plate(hex, NbPainter.tone(metal, 0.2), 0.05, 0.8)
	p.recess(NbPainter.oval(Vector2.ZERO, Vector2(0.15, 0.15), 6, a + PI / 6.0), metal, 0.03)
	p.glow(Vector2.ZERO, 0.2, col2, 0.6)
	p.disc(Vector2.ZERO, 0.06, col2)
	p.disc(Vector2.ZERO, 0.025, NbPainter.HOT)
	p.overspray(14, 1.0, 1.12, col, key)
