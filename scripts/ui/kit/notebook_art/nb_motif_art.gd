class_name NbMotifArt
extends RefCounted
## NB1h: the motif illustrations, painted into an `NbPainter` in motif units (half-size 1, origin at the centre, y down). Each is
## built like a spray-painted sticker illustration: anatomy / armour as layered shapes, region shading from the top-left light,
## recesses with depth, rim light and glints, heavy outer ink and thin inner linework, then detail (seams, bolts, vents, cracks,
## circuit traces with pads and vias) and spray grit. Seeded variants by `key` (proportions, which details, which design).
## Generic sci-fi only: no person, no franchise character, insignia or logo.

## Bone, gunmetal and glass bases (tinted per motif with its paint colour).
const BONE := NbPalette.N_0p94_0p92_0p86_1p0
const METAL := NbPalette.N_0p33_0p33_0p43_1p0
const HOT := NbPalette.H_FFFFFF
## The share of the paint colour mixed into bone and metal.
const BONE_TINT := 0.12
const METAL_TINT := 0.22
## The number of robot head designs (`robot` picks one by key).
const ROBOT_DESIGNS := 3
## NB1i: the cover's one hero image (painter `hero`, at least HERO_PX result pixels per motif unit) gets the hero layers: a thinner
## contour, many tonal steps, pitting, a fine hairline crack network, sharp thin traces, deep stepped sockets; seams and wear on robots.
const HERO_PX := 96.0
## Hero detail counts: cracks, traces, pits, socket depth rings, tonal steps and extra panel seams on robots (the painter adds wear
## to every hero plate).
const HERO_CRACKS := 11
const HERO_TRACES := 16
const HERO_PITS := 320
const HERO_SOCKET_RINGS := 5
const HERO_STEPS := 7
const HERO_SEAMS := 6
## NB1j: the teeth (designer 2026-11-26: "Give the overall teeth group a C shaped like the reference. Make the teeth go from bigger to
## littler from center out. Give each tooth a tooth shape"): TEETH_N per row (hero / plain) set on an arch of radius TEETH_R seen from
## the front, spread +-TEETH_SPREAD radians, so the teeth narrow toward the sides as the arch turns away; the bite line sits at
## TEETH_BITE_Y and lifts by TEETH_LIFT at the sides (the C of nb_ref_2); centre tooth heights TEETH_H (upper, lower), shrinking by
## TEETH_SHRINK toward the sides; a tooth fills TEETH_FILL of its slot (the rest is a dark gap).
const TEETH_N := Vector2i(10, 8)
const TEETH_R := 0.4
const TEETH_SPREAD := 1.2
const TEETH_BITE_Y := 0.655
const TEETH_LIFT := 0.1
const TEETH_H := Vector2(0.17, 0.135)
const TEETH_SHRINK := 0.4
const TEETH_FILL := 0.86


## True when `p` paints the hero image at a size that holds the hero layers (see HERO_PX).
static func is_hero(p: NbPainter) -> bool:
	return p.hero


static func _j(key: int, i: int, amt: float) -> float:
	return NbHash.range_f(key, 900 + i, -amt, amt)


## A glowing eye / lens: dark socket, coloured glow, hot core, halo.
static func _lit_eye(p: NbPainter, pts: PackedVector2Array, col2: Color, d: float) -> void:
	p.recess(pts, NbPainter.INK, d)
	var core: Array[PackedVector2Array] = NbPainter.offset(pts, -d * 0.55)
	p.glow_poly(pts, d * 1.6, col2, 0.28)
	for c in core:
		p.fill1(c, col2)
		for hc in NbPainter.offset(c, -d * 0.35):
			p.fill1(hc, NbPainter.tone(col2, 2.2))
	p.stroke(pts, p.inner_w(), NbPainter.INK, true)


# --- SKULL -----------------------------------------------------------------------------------------

## A cyber skull like nb_ref_2: cranium, brow ridge, deep angular sockets, nasal cavity, cheekbones and their hollows, teeth, jaw;
## heavy ink shadow with hatching and stipple on the side away from the light, cracks and etched circuit traces with pads and vias;
## 3-4 bone tones plus glints.
static func skull(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var bone: Color = BONE.lerp(col, BONE_TINT)
	var ink: Color = NbPainter.INK
	var hero: bool = is_hero(p)
	var cmul: float = 0.85 if hero else 1.0
	var hgap: float = 0.017 if hero else 0.03
	var wide: float = 1.0 + _j(key, 1, 0.05)
	var jaw_h: float = _j(key, 2, 0.04)
	var cran_r := PackedVector2Array([
		Vector2(0.0, -1.04), Vector2(0.38 * wide, -1.0), Vector2(0.66 * wide, -0.86), Vector2(0.82 * wide, -0.52),
		Vector2(0.82 * wide, -0.18), Vector2(0.72 * wide, -0.02), Vector2(0.8 * wide, 0.1), Vector2(0.72 * wide, 0.26),
		Vector2(0.54, 0.32), Vector2(0.44, 0.46), Vector2(0.36, 0.56), Vector2(0.0, 0.58),
	])
	var cranium: PackedVector2Array = NbPainter.smooth(NbPainter.sym(cran_r), 2)
	if hero:  # a worn, slightly broken outline instead of a clean cartoon curve
		cranium = NbPainter.rough(cranium, 0.004, key + 51, 2)
	var jaw: PackedVector2Array = NbPainter.smooth(NbPainter.sym(PackedVector2Array([
		Vector2(0.0, 0.48), Vector2(0.48, 0.4), Vector2(0.58, 0.28), Vector2(0.58, 0.6 + jaw_h), Vector2(0.46, 0.84 + jaw_h),
		Vector2(0.26, 0.98 + jaw_h), Vector2(0.0, 1.02 + jaw_h),
	])), 2)
	var dark_side := PackedVector2Array([Vector2(0.18, -1.2), Vector2(1.2, -1.2), Vector2(1.2, 1.2), Vector2(-0.1, 1.2), Vector2(0.3, 0.2)])
	# the jaw (behind the cheekbones): plate, shadow with hatching, chin ridge (the mouth and teeth come after the nose)
	p.plate(jaw, NbPainter.tone(bone, -0.4), 0.16, cmul)
	for piece in NbPainter.inside(jaw, NbPainter.sym(PackedVector2Array([Vector2(0.0, 0.86 + jaw_h), Vector2(0.38, 0.8), Vector2(0.64, 0.56), Vector2(0.7, 1.2), Vector2(0.0, 1.2)]))):
		p.fill1(piece, Color(NbPainter.tone(bone, -1.6), 0.6))
		p.hatch(piece, 0.04, -0.7, p.inner_w(0.7), Color(ink, 0.55))
	for piece in NbPainter.inside(jaw, dark_side):
		p.fill1(piece, Color(ink, 0.28))
	for sx in [-1.0, 1.0]:
		p.stroke(NbPainter.smooth_line(PackedVector2Array([Vector2(0.52 * sx, 0.36), Vector2(0.5 * sx, 0.6 + jaw_h), Vector2(0.4 * sx, 0.8 + jaw_h)]), 2), p.inner_w(1.2), ink)
	# the cranium with its tones: plate, heavy shadow side (ink wash, hatching, stipple), temple and cheek hollows
	p.plate(cranium, bone, 0.26, cmul)
	if hero:  # many small tonal steps, mottled bone, pits
		p.tonal_steps(cranium, bone, HERO_STEPS, 0.04, 0.14)
		p.stipple(cranium, 900, 0.006, Color(NbPainter.tone(bone, 1.2), 0.55), key + 23)
		p.stipple(cranium, 700, 0.005, Color(NbPainter.tone(bone, -1.8), 0.5), key + 29)
		p.mottle(cranium, bone, 140, 0.12, key + 19)
		p.pits(cranium, HERO_PITS, Vector2(0.003, 0.011), bone, key + 31)
		p.pits(jaw, floori(HERO_PITS * 0.25), Vector2(0.003, 0.01), bone, key + 37)
	for piece in NbPainter.inside(cranium, NbPainter.smooth(PackedVector2Array([Vector2(0.5, -1.1), Vector2(1.0, -0.6), Vector2(1.0, 0.4), Vector2(0.5, 0.5), Vector2(0.6, -0.2)]), 2)):
		p.fill1(piece, Color(ink, 0.32))
		p.hatch(piece, hgap, -0.8, p.inner_w(0.7 if not hero else 0.5), Color(ink, 0.5))
		if hero:
			p.hatch(piece, hgap * 1.6, 0.4, p.inner_w(0.4), Color(ink, 0.3))
	var temple := NbPainter.smooth(PackedVector2Array([Vector2(0.56, -0.5), Vector2(0.9, -0.42), Vector2(0.86, 0.04), Vector2(0.64, 0.0), Vector2(0.56, -0.2)]), 2)
	var cheek := NbPainter.smooth(PackedVector2Array([Vector2(0.3, 0.22), Vector2(0.7, 0.24), Vector2(0.58, 0.36), Vector2(0.42, 0.5), Vector2(0.26, 0.4)]), 2)
	for sx in [1.0, -1.0]:
		var dark_k: float = 1.0 if sx > 0.0 else 0.3  # the right side is away from the light
		for region in [temple, cheek]:
			var reg: PackedVector2Array = region if sx > 0.0 else NbPainter.mirror(region)
			for piece in NbPainter.inside(reg, cranium):
				p.fill1(piece, Color(NbPainter.tone(bone, -1.6), 0.8 * dark_k))
				p.hatch(piece, hgap, -0.75, p.inner_w(0.7 if not hero else 0.5), Color(ink, 0.6 * dark_k))
				p.stipple(piece, 90 if not hero else 260, 0.012 if not hero else 0.006, Color(ink, 0.6), key + int(sx * 3.0))
		# cheekbone contour, the temporal line, the canine ridge, the cheekbone light
		p.stroke(NbPainter.smooth_line(PackedVector2Array([Vector2(0.5 * sx, 0.1), Vector2(0.72 * sx, 0.16), Vector2(0.62 * sx, 0.3), Vector2(0.46 * sx, 0.34)]), 2), p.inner_w(1.8), ink)
		p.stroke(NbPainter.smooth_line(PackedVector2Array([Vector2(0.48 * sx, -0.8), Vector2(0.66 * sx, -0.5), Vector2(0.68 * sx, -0.18), Vector2(0.62 * sx, 0.02)]), 2), p.inner_w(1.1), Color(ink, 0.8))
		p.stroke(NbPainter.smooth_line(PackedVector2Array([Vector2(0.12 * sx, 0.4), Vector2(0.22 * sx, 0.44), Vector2(0.3 * sx, 0.5)]), 1), p.inner_w(1.0), ink)
		p.stroke(NbPainter.smooth_line(PackedVector2Array([Vector2(0.36 * sx, 0.16), Vector2(0.62 * sx, 0.14)]), 1), p.inner_w(1.6), Color(NbPainter.tone(bone, 1.6), 0.9 if sx < 0.0 else 0.5))
	# forehead light pool and glint
	p.fill1(NbPainter.oval(Vector2(-0.3, -0.64), Vector2(0.3, 0.18), 24, -0.35), Color(NbPainter.tone(bone, 1.6), 0.75 if not hero else 0.4))
	p.fill1(NbPainter.oval(Vector2(-0.4, -0.74), Vector2(0.09, 0.05), 16, -0.5), Color(NbPainter.HOT, 0.9 if not hero else 0.55))
	# cracks and circuit traces etched into the bone
	var inner: Array[PackedVector2Array] = NbPainter.offset(cranium, -0.05)
	var etch: PackedVector2Array = inner[0] if not inner.is_empty() else cranium
	var trace_side: float = 1.0 if NbHash.unit(key, 5) < 0.6 else -1.0
	var n_tr: int = HERO_TRACES if hero else 9
	for i in n_tr:
		var st := Vector2(trace_side * NbHash.range_f(key, 40 + i, 0.08, 0.72), NbHash.range_f(key, 50 + i, -0.94, -0.36))
		if hero and i >= 9:  # the hero's traces also run down the temple and around the socket on the trace side
			st = Vector2(trace_side * NbHash.range_f(key, 140 + i, 0.4, 0.76), NbHash.range_f(key, 150 + i, -0.4, 0.1))
		var head: float = (-PI * 0.5 + trace_side * NbHash.range_f(key, 60 + i, 0.3, 1.2)) if i % 3 != 2 else (PI * 0.5 + trace_side * 0.5)
		p.trace(etch, st, head, NbHash.range_f(key, 70 + i, 0.4, 0.8) * (0.8 if hero else 1.0), col2, key * 13 + i, 0.55 if hero else 1.0)
	var n_cr: int = HERO_CRACKS if hero else 4
	for i in n_cr:
		var cs := Vector2(-trace_side * NbHash.range_f(key, 80 + i, 0.0, 0.6), NbHash.range_f(key, 85 + i, -1.0, -0.5))
		var ch: float = PI * 0.5 + _j(key, 20 + i, 0.7)
		var cl: float = NbHash.range_f(key, 88 + i, 0.45, 0.8)
		if hero and i >= 4:  # hairlines from the sockets, the cheekbones and the jaw line too
			cs = Vector2(NbHash.range_f(key, 160 + i, -0.7, 0.7), NbHash.range_f(key, 170 + i, -0.5, 0.4))
			ch += _j(key, 180 + i, 2.0)
			cl *= 0.6
		p.cracks(cranium, cs, ch, cl, bone, key * 7 + i, 4 if hero else 3, 0.5 if hero else 1.0)
	# brow ridges, deep angular sockets (with a glow by seed), the nasal cavity
	var sock_r := NbPainter.smooth(PackedVector2Array([
		Vector2(0.07, -0.26), Vector2(0.28, -0.38), Vector2(0.56, -0.38), Vector2(0.64, -0.2), Vector2(0.56, 0.02), Vector2(0.36, 0.12),
		Vector2(0.16, 0.08), Vector2(0.07, -0.06),
	]), 1)
	var glow_eyes: bool = NbHash.unit(key, 6) < 0.6
	for sx in [1.0, -1.0]:
		var sock: PackedVector2Array = sock_r if sx > 0.0 else NbPainter.mirror(sock_r)
		if hero:  # ragged bone at the socket rim
			sock = NbPainter.rough(sock, 0.014, key + 53 + int(sx), 2)
		var brow := PackedVector2Array([Vector2(0.04 * sx, -0.4), Vector2(0.3 * sx, -0.5), Vector2(0.62 * sx, -0.42), Vector2(0.66 * sx, -0.3), Vector2(0.3 * sx, -0.36), Vector2(0.06 * sx, -0.3)])
		p.fill1(brow, Color(NbPainter.tone(bone, 1.2 if sx < 0.0 else 0.0), 0.85))
		p.fill(NbPainter.offset(sock, p.outer_w(0.9 if not hero else 0.45)), ink)
		p.fill1(sock, NbPainter.tone(bone, -4.0 if not hero else -5.5))
		p.fill(NbPainter.band(sock, NbPainter.LIGHT * 0.06), Color(NbPainter.tone(bone, -2.0), 0.35))
		for core in NbPainter.offset(NbPainter.moved(sock, NbPainter.LIGHT * 0.02), -0.05):
			p.fill1(core, ink)
		if hero:  # depth: rings stepping darker toward a deep point up under the brow, a dim lit wall low on the far side
			for ri in HERO_SOCKET_RINGS:
				for ring in NbPainter.offset(NbPainter.moved(sock, NbPainter.LIGHT * 0.012 * float(ri + 1)), -0.02 * float(ri + 1)):
					p.fill1(ring, Color(NbPainter.tone(ink, -1.0), 0.5))
			for wall in NbPainter.band(sock, NbPainter.LIGHT * 0.035):
				p.fill1(wall, Color(NbPainter.tone(bone, -2.4), 0.45))
		if glow_eyes:
			var e := Vector2(0.34 * sx, -0.08)
			p.glow(e, 0.14, col2, 0.45)
			p.disc(e, 0.05, col2)
			p.disc(e + Vector2(-0.014, -0.014), 0.02, NbPainter.HOT)
	var nose := NbPainter.smooth(NbPainter.sym(PackedVector2Array([Vector2(0.0, 0.08), Vector2(0.08, 0.16), Vector2(0.13, 0.32), Vector2(0.07, 0.39), Vector2(0.0, 0.34)])), 1)
	if hero:
		nose = NbPainter.rough(nose, 0.01, key + 57, 1)
	p.fill(NbPainter.offset(nose, p.outer_w(0.6)), ink)
	p.recess(nose, bone, 0.07)
	if hero:
		for core in NbPainter.offset(NbPainter.moved(nose, NbPainter.LIGHT * 0.01), -0.025):
			p.fill1(core, Color(ink, 0.85))
	p.stroke(PackedVector2Array([Vector2(0.0, 0.2), Vector2(0.0, 0.35)]), p.inner_w(1.6), NbPainter.tone(bone, -1.0))
	# NB1j: the mouth: two rows of tooth-shaped teeth on a C-shaped arch, largest at the centre
	_teeth(p, bone, key, hero)
	# sutures on the dome, grit
	p.seam(NbPainter.smooth_line(PackedVector2Array([Vector2(0.0, -1.0), Vector2(0.05, -0.88), Vector2(-0.03, -0.76), Vector2(0.03, -0.62), Vector2(-0.01, -0.52)]), 1), bone)
	p.stipple(cranium, 140, 0.01, Color(NbPainter.tone(bone, -2.4), 0.7), key + 17)
	if hero:  # a zig-zag coronal suture
		var sut := PackedVector2Array()
		for i in 15:
			var t: float = float(i) / 14.0
			sut.append(Vector2(lerpf(-0.6, 0.6, t), -0.78 + 0.32 * (t - 0.5) * (t - 0.5) + (0.015 if i % 2 == 0 else -0.015)))
		for piece in Geometry2D.intersect_polyline_with_polygon(sut, etch):
			p.seam(piece, bone)
	p.overspray(30, 0.95, 1.12, bone, key)


## NB1j: the teeth of one row (`upper`) of `n` on the C-shaped arch, centre out: one Dictionary per tooth, left to right, with "pos"
## (the tooth's point on the bite line), "w" (crown width), "h" (height bite to root), "rot" (its tilt, square to the bite curve) and
## "t" (-1 left end .. 1 right end). Widths and heights fall from the centre out.
static func teeth_arch(n: int, upper: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var half: float = float(n - 1) * 0.5
	var step: float = TEETH_SPREAD * 2.0 / float(n)
	for i in n:
		var t: float = (float(i) - half) / half
		var th: float = t * TEETH_SPREAD * float(n - 1) / float(n)
		var x: float = TEETH_R * sin(th)
		var y: float = TEETH_BITE_Y - TEETH_LIFT * sin(th) * sin(th)
		var size: float = 1.0 - TEETH_SHRINK * absf(t)
		var w: float = TEETH_R * cos(th) * step * TEETH_FILL * (0.8 + 0.2 * size) * (1.0 if upper else 0.9)
		var h: float = (TEETH_H.x if upper else TEETH_H.y) * size
		var slope: float = -2.0 * TEETH_LIFT * sin(th) * cos(th) / (TEETH_R * cos(th))
		out.append({"pos": Vector2(x, y + (0.0 if upper else 0.006)), "w": w, "h": h, "rot": atan(slope), "t": t})
	return out


## One tooth outline (motif units) from its arch entry: a rounded crown at the bite line, sides tapering toward the root, upper teeth
## growing up (y < 0 locally), lower ones down.
static func tooth_shape(e: Dictionary, upper: bool) -> PackedVector2Array:
	var w: float = e["w"]
	var h: float = e["h"]
	var sy: float = -1.0 if upper else 1.0
	var ctl := PackedVector2Array([
		Vector2(-0.36 * w, h), Vector2(-0.47 * w, 0.62 * h), Vector2(-0.5 * w, 0.3 * h), Vector2(-0.44 * w, 0.08 * h),
		Vector2(-0.22 * w, -0.02 * h), Vector2(0.22 * w, -0.02 * h), Vector2(0.44 * w, 0.08 * h), Vector2(0.5 * w, 0.3 * h),
		Vector2(0.47 * w, 0.62 * h), Vector2(0.36 * w, h),
	])
	var pts := PackedVector2Array()
	for q in NbPainter.smooth(ctl, 2):
		pts.append(Vector2(q.x, q.y * sy).rotated(float(e["rot"])) + (e["pos"] as Vector2))
	return pts


## NB1j: the mouth of the skull: an ink cavity hugging both rows, each tooth painted on its own (bevel, darker toward the sides where
## the arch turns away, a shadow at the gum, a glint on the crown), then the gum line: bone scallops over the roots. Hero: more teeth,
## enamel stipple, a hairline crack or a chip on a few, and (by seed) one chrome tooth.
static func _teeth(p: NbPainter, bone: Color, key: int, hero: bool) -> void:
	var ink: Color = NbPainter.INK
	var n: int = TEETH_N.x if hero else TEETH_N.y
	var rows: Array = [[true, teeth_arch(n, true)], [false, teeth_arch(n, false)]]
	# the cavity: along the roots of the upper row, round the end, back along the roots of the lower row
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	for e in rows[0][1]:
		top.append((e["pos"] as Vector2) + Vector2(0.0, -float(e["h"]) * 0.86))
	for e in rows[1][1]:
		bot.append((e["pos"] as Vector2) + Vector2(0.0, float(e["h"]) * 0.86))
	var end_x: float = TEETH_R * sin(TEETH_SPREAD) + 0.035
	var end_y: float = TEETH_BITE_Y - TEETH_LIFT * sin(TEETH_SPREAD) * sin(TEETH_SPREAD)
	var cav := PackedVector2Array([Vector2(-end_x, end_y)])
	cav.append_array(top)
	cav.append(Vector2(end_x, end_y))
	bot.reverse()
	cav.append_array(bot)
	cav = NbPainter.smooth(cav, 2)
	p.fill(NbPainter.offset(cav, p.outer_w(0.5)), ink)
	p.fill1(cav, NbPainter.tone(ink, -1.0))
	var chrome: int = NbHash.index(key, 75, n) if hero and NbHash.unit(key, 76) < 0.5 else -1
	for row in rows:
		var upper: bool = row[0]
		var arch: Array = row[1]
		for i in arch.size():
			var e: Dictionary = arch[i]
			var t: float = e["t"]
			var w: float = e["w"]
			var h: float = e["h"]
			var shape: PackedVector2Array = tooth_shape(e, upper)
			var away: float = 0.55 * absf(t) + (0.35 if t > 0.0 else 0.0)  # the arch turns away; the right side is away from the light
			var tooth_col: Color = NbPainter.tone(bone, -away - (0.0 if upper else 0.25))
			if upper and i == chrome:
				tooth_col = NbPainter.tone(METAL, 1.4)
			p.plate(shape, tooth_col, w * 0.2, 0.42 if hero else 0.5)
			# the side turned away from the viewer, the gum shadow at the root, the crown glint
			var out_dir := Vector2(signf(t) if absf(t) > 0.01 else 1.0, 0.0)
			for piece in NbPainter.band(shape, -out_dir * w * 0.3):
				p.fill1(piece, Color(NbPainter.tone(tooth_col, -1.4), 0.55))
			var root_y: float = (e["pos"] as Vector2).y + (-h if upper else h)
			var root_box := PackedVector2Array([
				Vector2(-1.0, root_y), Vector2(1.0, root_y), Vector2(1.0, root_y + (h * 0.42 if upper else -h * 0.42)),
				Vector2(-1.0, root_y + (h * 0.42 if upper else -h * 0.42)),
			])
			for piece in NbPainter.inside(shape, root_box):
				p.fill1(piece, Color(ink, 0.32))
			var crown: Vector2 = (e["pos"] as Vector2) + Vector2(-w * 0.18, (-h * 0.3) if upper else (h * 0.3))
			p.fill1(NbPainter.oval(crown, Vector2(w * 0.13, h * 0.12), 10), Color(NbPainter.HOT, (0.75 if i != chrome else 0.95) * (1.0 - 0.6 * absf(t))))
			if hero:
				p.stipple(shape, 14, 0.004, Color(NbPainter.tone(tooth_col, -2.0), 0.6), key + i * 7 + (0 if upper else 3))
				if NbHash.unit(key, 300 + i + (0 if upper else 40)) < 0.22:  # a hairline crack down the crown
					var c0: Vector2 = (e["pos"] as Vector2) + Vector2(w * 0.1, (-h * 0.9) if upper else (h * 0.9))
					var c1: Vector2 = (e["pos"] as Vector2) + Vector2(-w * 0.05, (-h * 0.15) if upper else (h * 0.15))
					p.stroke(PackedVector2Array([c0, c0.lerp(c1, 0.5) + Vector2(w * 0.08, 0.0), c1]), p.inner_w(0.45), Color(ink, 0.8))
	# the gum line: a bone scallop over each root (dipping between the teeth), the upper one in skull bone, the lower in the jaw's
	for row in rows:
		var upper2: bool = row[0]
		var arch2: Array = row[1]
		var sy: float = -1.0 if upper2 else 1.0
		var edge := PackedVector2Array()
		for i in arch2.size():
			var e2: Dictionary = arch2[i]
			var q: Vector2 = e2["pos"]
			var hh: float = e2["h"]
			var ww: float = e2["w"]
			edge.append(q + Vector2(-ww * 0.62, sy * hh * 0.7))
			edge.append(q + Vector2(-ww * 0.3, sy * hh * 0.86))
			edge.append(q + Vector2(ww * 0.3, sy * hh * 0.86))
			edge.append(q + Vector2(ww * 0.62, sy * hh * 0.7))
		var gum := PackedVector2Array([edge[0] + Vector2(-0.04, sy * 0.05)])
		gum.append_array(edge)
		gum.append(edge[edge.size() - 1] + Vector2(0.04, sy * 0.05))
		var far := PackedVector2Array()
		for i in range(edge.size() - 1, -1, -1):
			far.append(edge[i] + Vector2(0.0, sy * 0.04))
		gum.append_array(far)
		gum = NbPainter.smooth(gum, 1)
		p.fill1(gum, NbPainter.tone(bone, -0.9 if upper2 else -1.1))
		p.hatch(gum, 0.02 if hero else 0.03, -0.8, p.inner_w(0.5), Color(ink, 0.35))
		p.stroke(NbPainter.smooth_line(edge, 1), p.inner_w(1.3 if not hero else 1.0), ink)
		if hero:
			p.stipple(gum, 40, 0.005, Color(NbPainter.tone(bone, -2.0), 0.5), key + (61 if upper2 else 67))


# --- ROBOT HEADS -----------------------------------------------------------------------------------

## NB1i: at hero scale a robot / mech shell gets more tonal steps, extra panel seams with rivets, scratches, chipped edges and grime
## (nothing at the smaller sizes, where it would only muddy the shape). Painted right after the shell, under its fittings.
static func _hero_wear(p: NbPainter, shell: PackedVector2Array, col: Color, metal: Color, key: int) -> void:
	if not is_hero(p):
		return
	p.tonal_steps(shell, col, HERO_STEPS - 2, 0.035, 0.1)
	p.panel_seams(shell, col, metal, key, HERO_SEAMS)
	p.pits(shell, floori(HERO_PITS * 0.3), Vector2(0.004, 0.01), col, key + 3)

## A robot head; the design (sentinel, boxer, raptor) comes from `key`, proportions vary with it.
static func robot(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match NbHash.index(key, 3, ROBOT_DESIGNS):
		0:
			_sentinel(p, col, col2, key)
		1:
			_boxer(p, col, col2, key)
		_:
			_raptor(p, col, col2, key)
	p.overspray(22, 0.98, 1.12, col, key)


## Sentinel: crested helmet, swept ear fins, V brow over angular glowing eyes, a lit faceplate with a grille, cheek armour, cables.
static func _sentinel(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = METAL.lerp(col, METAL_TINT)
	var fin_h: float = _j(key, 1, 0.08)
	# the neck under the jaw
	for i in 3:
		var y: float = 0.6 + 0.12 * float(i)
		p.plate(NbPainter.cut_rect(Rect2(-0.24 + 0.03 * float(i), y, 0.48 - 0.06 * float(i), 0.1), 0.03), NbPainter.tone(metal, -0.4), 0.03, 0.6)
	# ear fins and ear pods
	for sx in [-1.0, 1.0]:
		var fin := PackedVector2Array([Vector2(0.62 * sx, -0.34), Vector2(0.9 * sx, -0.98 + fin_h), Vector2(0.96 * sx, -0.86 + fin_h), Vector2(0.84 * sx, -0.3)])
		p.plate(fin, col, 0.06, 0.8)
		var pod := NbPainter.cut_rect(Rect2(minf(0.6 * sx, 0.86 * sx), -0.42, 0.26, 0.56), 0.06)
		p.plate(pod, metal, 0.07, 0.8)
		for i in 3:
			p.seam(PackedVector2Array([Vector2(0.64 * sx, -0.28 + 0.14 * float(i)), Vector2(0.82 * sx, -0.28 + 0.14 * float(i))]), metal)
	# helmet shell
	var helm := NbPainter.smooth(NbPainter.sym(PackedVector2Array([
		Vector2(0.0, -0.84), Vector2(0.34, -0.8), Vector2(0.58, -0.62), Vector2(0.68, -0.34), Vector2(0.68, 0.06), Vector2(0.6, 0.38),
		Vector2(0.4, 0.56), Vector2(0.0, 0.6),
	])), 1)
	p.plate(helm, col, 0.2)
	_hero_wear(p, helm, col, metal, key + 5)
	p.seam(NbPainter.smooth_line(PackedVector2Array([Vector2(-0.5, -0.62), Vector2(-0.2, -0.5), Vector2(0.2, -0.5), Vector2(0.5, -0.62)]), 2), col)
	# crest
	var crest := PackedVector2Array([Vector2(0.0, -1.04 - fin_h * 0.5), Vector2(0.11, -0.7), Vector2(0.09, -0.4), Vector2(-0.09, -0.4), Vector2(-0.11, -0.7)])
	p.plate(crest, NbPainter.tone(col, 0.6), 0.05, 0.8)
	p.seam(PackedVector2Array([Vector2(0.0, -0.95), Vector2(0.0, -0.44)]), col)
	# brow V and the eyes under it
	var brow := NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.22), Vector2(0.22, -0.32), Vector2(0.62, -0.42), Vector2(0.64, -0.26), Vector2(0.22, -0.14), Vector2(0.0, -0.06)]))
	var visor := NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.6, -0.28), Vector2(0.58, 0.04), Vector2(0.0, 0.08)]))
	p.recess(visor, metal, 0.06)
	for sx in [-1.0, 1.0]:
		var eye := PackedVector2Array([Vector2(0.12 * sx, -0.06), Vector2(0.5 * sx, -0.2), Vector2(0.48 * sx, -0.06), Vector2(0.16 * sx, 0.02)])
		_lit_eye(p, eye, col2, 0.035)
	p.plate(brow, NbPainter.tone(col, -0.3), 0.06, 0.9)
	# cheek armour with vents
	for sx in [-1.0, 1.0]:
		var ch := PackedVector2Array([Vector2(0.3 * sx, 0.1), Vector2(0.62 * sx, 0.02), Vector2(0.58 * sx, 0.34), Vector2(0.34 * sx, 0.5)])
		p.plate(ch, NbPainter.tone(col, -0.5), 0.07, 0.8)
		for i in 3:
			var y: float = 0.16 + 0.09 * float(i)
			p.recess(PackedVector2Array([Vector2(0.4 * sx, y), Vector2(0.54 * sx, y - 0.03), Vector2(0.54 * sx, y + 0.01), Vector2(0.4 * sx, y + 0.04)]), col, 0.015)
		p.bolt(Vector2(0.56 * sx, 0.07), 0.028, metal)
	# faceplate with the grille
	var face := NbPainter.sym(PackedVector2Array([Vector2(0.0, 0.04), Vector2(0.18, 0.08), Vector2(0.3, 0.22), Vector2(0.26, 0.52), Vector2(0.14, 0.68), Vector2(0.0, 0.72)]))
	p.plate(face, NbPainter.tone(metal, 1.2), 0.08)
	for i in 3:
		var y: float = 0.26 + 0.11 * float(i)
		p.recess(NbPainter.cut_rect(Rect2(-0.17 + 0.02 * float(i), y, 0.34 - 0.04 * float(i), 0.05), 0.015), metal, 0.02)
	p.seam(PackedVector2Array([Vector2(0.0, -0.06), Vector2(0.0, 0.2)]), metal)
	p.stipple(helm, 60, 0.01, Color(NbPainter.INK, 0.35), key + 5)


## Boxer: a heavy bevelled box head, two lens eyes (one bigger), speaker grille mouth, ear pods, antenna, rivets, neck rings.
static func _boxer(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = METAL.lerp(col, METAL_TINT)
	var big_eye: float = 1.0 if NbHash.unit(key, 7) < 0.5 else -1.0
	# neck and cables
	for i in 3:
		var y: float = 0.58 + 0.12 * float(i)
		p.plate(NbPainter.cut_rect(Rect2(-0.26 + 0.03 * float(i), y, 0.52 - 0.06 * float(i), 0.1), 0.03), NbPainter.tone(metal, -0.4), 0.03, 0.6)
	for sx in [-1.0, 1.0]:
		var cab := NbPainter.smooth_line(PackedVector2Array([Vector2(0.3 * sx, 0.56), Vector2(0.5 * sx, 0.8), Vector2(0.62 * sx, 1.04)]), 2)
		p.stroke(cab, 0.1, NbPainter.INK)
		p.stroke(cab, 0.065, NbPainter.tone(col2, -1.2))
		p.stroke(NbPainter.moved(cab, Vector2(-0.015, -0.01)), 0.018, NbPainter.tone(col2, 0.5))
	# antennae
	var ant_x: float = _j(key, 3, 0.25)
	p.stroke(PackedVector2Array([Vector2(ant_x, -0.66), Vector2(ant_x, -1.0)]), 0.06, NbPainter.INK)
	p.stroke(PackedVector2Array([Vector2(ant_x, -0.66), Vector2(ant_x, -0.98)]), 0.03, NbPainter.tone(metal, 1.0))
	p.glow(Vector2(ant_x, -1.0), 0.12, col2, 0.4)
	p.plate(NbPainter.oval(Vector2(ant_x, -1.0), Vector2(0.06, 0.06), 16), col2, 0.03, 0.6)
	if NbHash.unit(key, 8) < 0.6:
		var x2: float = 0.42 * (1.0 if ant_x < 0.0 else -1.0)
		p.stroke(PackedVector2Array([Vector2(x2, -0.66), Vector2(x2 * 1.15, -0.86)]), 0.05, NbPainter.INK)
		p.stroke(PackedVector2Array([Vector2(x2, -0.66), Vector2(x2 * 1.15, -0.85)]), 0.022, NbPainter.tone(metal, 1.0))
		p.bolt(Vector2(x2 * 1.15, -0.88), 0.035, col)
	# ear pods
	for sx in [-1.0, 1.0]:
		p.plate(NbPainter.oval(Vector2(0.8 * sx, -0.08), Vector2(0.16, 0.24), 24), NbPainter.tone(col, -0.4), 0.06, 0.8)
		p.recess(NbPainter.oval(Vector2(0.82 * sx, -0.08), Vector2(0.07, 0.13), 18), col, 0.025)
		p.bolt(Vector2(0.82 * sx, -0.08), 0.03, metal)
	# the head box
	var w: float = 0.7 + _j(key, 4, 0.04)
	var head := NbPainter.cut_rect(Rect2(-w, -0.72, w * 2.0, 1.32), 0.16)
	p.plate(head, col, 0.22)
	_hero_wear(p, head, col, metal, key + 9)
	p.seam(PackedVector2Array([Vector2(-w + 0.1, -0.54), Vector2(w - 0.1, -0.54)]), col)
	for i in 6:
		var x: float = lerpf(-w + 0.16, w - 0.16, float(i) / 5.0)
		p.bolt(Vector2(x, -0.63), 0.022, metal)
	# eye panel and lens eyes
	var panel := NbPainter.cut_rect(Rect2(-w + 0.12, -0.44, (w - 0.12) * 2.0, 0.42), 0.06)
	p.recess(panel, metal, 0.05)
	for sx in [-1.0, 1.0]:
		var big: bool = sx == big_eye
		var r: float = 0.19 if big else 0.14
		var c := Vector2(0.3 * sx, -0.23)
		p.plate(NbPainter.oval(c, Vector2(r, r), 28), NbPainter.tone(metal, 0.8), 0.05, 0.8)
		p.recess(NbPainter.oval(c, Vector2(r * 0.72, r * 0.72), 24), metal, r * 0.2)
		p.glow(c, r * 0.9, col2, 0.35)
		p.disc(c, r * 0.48, col2)
		p.disc(c, r * 0.22, NbPainter.tone(col2, 2.0))
		p.disc(c + NbPainter.LIGHT * r * 0.45, r * 0.12, NbPainter.HOT)
	# mouth grille
	var grille := NbPainter.cut_rect(Rect2(-0.4, 0.1, 0.8, 0.36), 0.05)
	p.plate(grille, NbPainter.tone(metal, 0.6), 0.05, 0.8)
	for row in 3:
		for c2 in 7:
			var hc := Vector2(-0.3 + 0.1 * float(c2), 0.18 + 0.1 * float(row))
			p.recess(NbPainter.oval(hc, Vector2(0.03, 0.03), 10), metal, 0.012)
	# panel seams, scratches and grit
	for sx in [-1.0, 1.0]:
		p.seam(PackedVector2Array([Vector2((w - 0.08) * sx, -0.4), Vector2((w - 0.08) * sx, 0.44)]), col)
		p.bolt(Vector2((w - 0.1) * sx, 0.5), 0.028, metal)
	for i in 4:
		var a := Vector2(NbHash.range_f(key, 120 + i, -0.6, 0.6), NbHash.range_f(key, 125 + i, -0.5, 0.5))
		p.stroke(PackedVector2Array([a, a + Vector2(0.12, -0.05)]), p.inner_w(0.8), Color(NbPainter.tone(col, 2.0), 0.7))
	p.stipple(head, 80, 0.01, Color(NbPainter.INK, 0.35), key + 9)


## Raptor: a swept, pointed head with back-swept horn blades, a crest ridge, stacked slit eyes, layered cheek plates, chin vents.
static func _raptor(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = METAL.lerp(col, METAL_TINT)
	var horn: float = _j(key, 5, 0.08)
	for sx in [-1.0, 1.0]:
		var bl := PackedVector2Array([Vector2(0.36 * sx, -0.6), Vector2(0.98 * sx, -1.0 - horn), Vector2(0.7 * sx, -0.5), Vector2(0.6 * sx, -0.3)])
		p.plate(bl, NbPainter.tone(col2, -0.3), 0.06, 0.8)
		p.seam(PackedVector2Array([Vector2(0.44 * sx, -0.56), Vector2(0.88 * sx, -0.94 - horn)]), col2)
		var intake := NbPainter.cut_rect(Rect2(minf(0.56 * sx, 0.8 * sx), -0.2, 0.24, 0.36), 0.05)
		p.plate(intake, metal, 0.05, 0.8)
		for i in 4:
			p.seam(PackedVector2Array([Vector2(0.6 * sx, -0.12 + 0.08 * float(i)), Vector2(0.76 * sx, -0.12 + 0.08 * float(i))]), metal)
	var head := NbPainter.sym(PackedVector2Array([
		Vector2(0.0, -0.9), Vector2(0.22, -0.78), Vector2(0.5, -0.54), Vector2(0.64, -0.22), Vector2(0.6, 0.12), Vector2(0.42, 0.42),
		Vector2(0.18, 0.84), Vector2(0.0, 0.96),
	]))
	p.plate(head, col, 0.22)
	_hero_wear(p, head, col, metal, key + 9)
	var ridge := NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.98), Vector2(0.08, -0.8), Vector2(0.07, -0.3), Vector2(0.0, -0.22)]))
	p.plate(ridge, NbPainter.tone(col, 0.7), 0.04, 0.7)
	# eye band and stacked slit eyes
	var band := NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.34), Vector2(0.56, -0.42), Vector2(0.6, -0.12), Vector2(0.0, -0.06)]))
	p.recess(band, metal, 0.05)
	var quad: bool = NbHash.unit(key, 9) < 0.5
	for sx in [-1.0, 1.0]:
		var e1 := PackedVector2Array([Vector2(0.08 * sx, -0.18), Vector2(0.5 * sx, -0.36), Vector2(0.46 * sx, -0.26), Vector2(0.1 * sx, -0.12)])
		_lit_eye(p, e1, col2, 0.025)
		if quad:
			var e2 := PackedVector2Array([Vector2(0.24 * sx, -0.14), Vector2(0.52 * sx, -0.22), Vector2(0.5 * sx, -0.16), Vector2(0.26 * sx, -0.1)])
			_lit_eye(p, e2, col2, 0.015)
	# layered cheek plates
	for sx in [-1.0, 1.0]:
		for i in 3:
			var y: float = 0.0 + 0.15 * float(i)
			var pl := PackedVector2Array([Vector2((0.14 + 0.03 * float(i)) * sx, y), Vector2((0.58 - 0.08 * float(i)) * sx, y - 0.04), Vector2((0.52 - 0.1 * float(i)) * sx, y + 0.14), Vector2((0.18 + 0.02 * float(i)) * sx, y + 0.18)])
			p.plate(pl, NbPainter.tone(col, -0.25 * float(i + 1)), 0.05, 0.6)
	# chin with vents
	var chin := NbPainter.sym(PackedVector2Array([Vector2(0.0, 0.46), Vector2(0.14, 0.5), Vector2(0.1, 0.86), Vector2(0.0, 0.94)]))
	p.plate(chin, NbPainter.tone(metal, 1.0), 0.05, 0.7)
	for i in 4:
		var y: float = 0.54 + 0.08 * float(i)
		p.recess(NbPainter.cut_rect(Rect2(-0.08 + 0.01 * float(i), y, 0.16 - 0.02 * float(i), 0.04), 0.01), metal, 0.012)
	p.seam(NbPainter.smooth_line(PackedVector2Array([Vector2(-0.46, -0.5), Vector2(0.0, -0.62), Vector2(0.46, -0.5)]), 2), col)
	for sx in [-1.0, 1.0]:
		p.bolt(Vector2(0.5 * sx, 0.08), 0.026, metal)
	p.stipple(head, 70, 0.01, Color(NbPainter.INK, 0.35), key + 11)


# --- MECH MASK -------------------------------------------------------------------------------------

## A mech battle mask: an armoured dome with a blade crest (by seed), side armour blocks with sensor rods, a heavy brow over a
## visor with angular eyes, a lit faceplate with a vented muzzle, segmented cheek tubes and a pointed chin guard.
static func mech(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = METAL.lerp(col, METAL_TINT)
	var ink: Color = NbPainter.INK
	var crest: bool = NbHash.unit(key, 4) < 0.65
	var rod_h: float = _j(key, 6, 0.1)
	# side armour blocks with sensor rods (behind the dome)
	for sx in [-1.0, 1.0]:
		var rod_top := Vector2(0.84 * sx, -0.92 + rod_h)
		p.stroke(PackedVector2Array([Vector2(0.8 * sx, -0.4), rod_top]), 0.07, ink)
		p.stroke(PackedVector2Array([Vector2(0.8 * sx, -0.4), rod_top]), 0.03, NbPainter.tone(metal, 1.2))
		p.glow(rod_top, 0.08, col2, 0.5)
		p.disc(rod_top, 0.03, col2)
		var block := NbPainter.cut_rect(Rect2(minf(0.62 * sx, 0.94 * sx), -0.5, 0.32, 0.7), 0.08)
		p.plate(block, NbPainter.tone(col, -0.5), 0.08, 0.9)
		for i in 4:
			var y: float = -0.36 + 0.12 * float(i)
			p.recess(NbPainter.cut_rect(Rect2(minf(0.7 * sx, 0.88 * sx), y, 0.18, 0.05), 0.012), col, 0.016)
	# the dome
	var helm := NbPainter.smooth(NbPainter.sym(PackedVector2Array([
		Vector2(0.0, -0.9), Vector2(0.34, -0.86), Vector2(0.58, -0.7), Vector2(0.7, -0.44), Vector2(0.72, -0.12), Vector2(0.64, 0.12),
		Vector2(0.0, 0.12),
	])), 1)
	p.plate(helm, col, 0.24)
	_hero_wear(p, helm, col, metal, key + 13)
	p.seam(NbPainter.smooth_line(PackedVector2Array([Vector2(-0.68, -0.3), Vector2(0.0, -0.42), Vector2(0.68, -0.3)]), 2), col)
	for sx in [-1.0, 1.0]:
		p.seam(NbPainter.smooth_line(PackedVector2Array([Vector2(0.14 * sx, -0.86), Vector2(0.3 * sx, -0.62), Vector2(0.36 * sx, -0.38)]), 2), col)
		p.bolt(Vector2(0.56 * sx, -0.5), 0.03, metal)
		p.bolt(Vector2(0.62 * sx, -0.18), 0.03, metal)
	if crest:
		var bl := NbPainter.sym(PackedVector2Array([Vector2(0.0, -1.08), Vector2(0.07, -0.9), Vector2(0.11, -0.56), Vector2(0.0, -0.48)]))
		p.plate(bl, col2, 0.05, 0.9)
		p.seam(PackedVector2Array([Vector2(0.0, -1.0), Vector2(0.0, -0.54)]), col2)
	else:
		p.plate(NbPainter.cut_rect(Rect2(-0.1, -0.9, 0.2, 0.46), 0.04), NbPainter.tone(col, 0.5), 0.05, 0.8)
	p.plate(NbPainter.oval(Vector2(0.0, -0.5), Vector2(0.1, 0.08), 18), NbPainter.tone(metal, 1.0), 0.03, 0.7)
	p.glow(Vector2(0.0, -0.5), 0.06, col2, 0.5)
	# the faceplate
	var face := NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.32), Vector2(0.54, -0.32), Vector2(0.58, 0.04), Vector2(0.46, 0.4), Vector2(0.22, 0.66), Vector2(0.0, 0.72)]))
	p.plate(face, NbPainter.tone(metal, 1.1), 0.16)
	var visor := NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.24), Vector2(0.52, -0.26), Vector2(0.5, -0.02), Vector2(0.0, 0.04)]))
	p.recess(visor, metal, 0.05)
	for sx in [-1.0, 1.0]:
		var eye := PackedVector2Array([Vector2(0.1 * sx, -0.1), Vector2(0.46 * sx, -0.2), Vector2(0.42 * sx, -0.06), Vector2(0.12 * sx, -0.02)])
		_lit_eye(p, eye, col2, 0.03)
	var brow := NbPainter.sym(PackedVector2Array([Vector2(0.0, -0.4), Vector2(0.62, -0.38), Vector2(0.6, -0.24), Vector2(0.14, -0.2), Vector2(0.0, -0.12)]))
	p.plate(brow, NbPainter.tone(col, -0.3), 0.06, 0.9)
	# cheek tubes from the muzzle to the side blocks
	for sx in [-1.0, 1.0]:
		var tube := NbPainter.smooth_line(PackedVector2Array([Vector2(0.18 * sx, 0.36), Vector2(0.5 * sx, 0.34), Vector2(0.72 * sx, 0.14)]), 2)
		p.stroke(tube, 0.15, ink)
		p.stroke(tube, 0.11, NbPainter.tone(metal, -0.4))
		p.stroke(NbPainter.moved(tube, Vector2(-0.015, -0.025)), 0.03, NbPainter.tone(metal, 1.4))
		for i in range(1, tube.size() - 1, 2):
			var q: Vector2 = tube[i]
			p.stroke(PackedVector2Array([q + Vector2(0.0, -0.055), q + Vector2(0.0, 0.055)]), p.inner_w(1.2), ink)
	# the muzzle: vents set in a recess, and the chin guard
	var muzzle := NbPainter.cut_rect(Rect2(-0.24, 0.12, 0.48, 0.34), 0.06)
	p.plate(muzzle, NbPainter.tone(metal, 0.3), 0.06, 0.8)
	for i in 5:
		var x: float = -0.16 + 0.08 * float(i)
		p.recess(NbPainter.cut_rect(Rect2(x - 0.025, 0.17, 0.05, 0.24 - 0.04 * absf(float(i) - 2.0)), 0.012), metal, 0.014)
	var chin := NbPainter.sym(PackedVector2Array([Vector2(0.0, 0.48), Vector2(0.22, 0.52), Vector2(0.14, 0.74), Vector2(0.0, 0.86)]))
	p.plate(chin, NbPainter.tone(metal, 0.6), 0.07, 0.9)
	p.seam(PackedVector2Array([Vector2(0.0, 0.52), Vector2(0.0, 0.8)]), metal)
	p.stipple(helm, 80, 0.01, Color(ink, 0.35), key + 13)
	p.overspray(22, 0.98, 1.12, col, key)
