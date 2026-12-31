extends NbMotifCategory
## NB1j: the "skulls" image category: the cyber skull of NB1h / NB1i (NbMotifArt.skull, C-arch teeth since NB1j), a cyborg skull
## (a bolted chrome plate and a lens over the far eye) and a rig skull (a netrunner headset with ear cups and a mic boom).

const CHROME_PLATE: Array[Vector2] = [
	Vector2(0.06, -1.02), Vector2(0.4, -0.98), Vector2(0.7, -0.8), Vector2(0.84, -0.48), Vector2(0.84, -0.14), Vector2(0.74, 0.06),
	Vector2(0.6, 0.2), Vector2(0.42, 0.16), Vector2(0.2, 0.12), Vector2(0.1, -0.12), Vector2(0.14, -0.4), Vector2(0.02, -0.62),
]


func _init() -> void:
	id = &"skulls"
	display_name = "Skulls"
	words = ["NO FUTURE", "DEAD DROP", "GHOST", "BONEYARD", "KILLZONE", "LAST RUN", "NEVER SLEEP", "TRUST NO ONE", "DEAD AIR",
		"REBEL CELL", "GRAVE SHIFT", "MEMENTO"]
	add_type(&"skull", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"cyborg_skull", Tier.HERO | Tier.MID)
	add_type(&"rig_skull", Tier.HERO | Tier.MID)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	NbMotifArt.skull(p, col, col2, key)
	match type_id:
		&"cyborg_skull":
			_chrome(p, col, col2, key)
		&"rig_skull":
			_headset(p, col, col2, key)


## The chrome half: a plate over the dome and the far eye (ragged bone edge, rivets along it, panel seams, vent slits), wires into the
## bone at its edge, and a lens where the eye was.
static func _chrome(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = NbPainter.tone(metal_of(col), 1.0)
	var plate: PackedVector2Array = NbPainter.rough(NbPainter.smooth(PackedVector2Array(CHROME_PLATE), 1), 0.012, key + 5, 1)
	# wires out of the plate's lower edge into the bone
	for i in 3:
		var a := Vector2(0.24 + 0.14 * float(i), 0.12)
		var wire := NbPainter.smooth_line(PackedVector2Array([a, a + Vector2(-0.04, 0.12), a + Vector2(0.02, 0.24 + 0.04 * float(i))]), 2)
		tube(p, wire, 0.03, NbPainter.tone(col2, -0.6))
	p.plate(plate, metal, 0.12, 0.8)
	hero_finish(p, plate, metal, key)
	p.panel_seams(plate, metal, metal, key + 7, 3)
	for i in 9:
		var q: Vector2 = plate[(i * plate.size()) / 9]
		p.bolt(q.lerp(Vector2(0.45, -0.4), 0.12), 0.022, metal)
	for i in 4:
		var y: float = -0.72 + 0.08 * float(i)
		p.recess(PackedVector2Array([Vector2(0.5, y), Vector2(0.72, y + 0.06), Vector2(0.72, y + 0.09), Vector2(0.5, y + 0.03)]), metal, 0.012)
	# the lens: a raised ring, a dark well, the glow and its hot core
	var e := Vector2(0.36, -0.1)
	p.plate(NbPainter.oval(e, Vector2(0.2, 0.18), 28), NbPainter.tone(metal, 0.6), 0.06, 0.8)
	p.recess(NbPainter.oval(e, Vector2(0.14, 0.125), 24), metal, 0.04)
	p.glow(e, 0.2, col2, 0.45)
	p.disc(e, 0.07, col2)
	p.disc(e, 0.03, NbPainter.tone(col2, 2.2))
	p.disc(e + NbPainter.LIGHT * 0.06, 0.018, NbPainter.HOT)
	for i in 6:
		var a2: float = TAU * float(i) / 6.0
		p.stroke(PackedVector2Array([e + Vector2(cos(a2), sin(a2)) * 0.09, e + Vector2(cos(a2), sin(a2)) * 0.13]), p.inner_w(0.8), NbPainter.INK)


## The rig: a band over the dome, ear cups with grilles and a status light, a mic boom to the mouth and a cable down from the far cup.
static func _headset(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var band := PackedVector2Array()
	for i in 21:
		var a: float = PI + PI * float(i) / 20.0
		band.append(Vector2(cos(a) * 0.86, -0.12 + sin(a) * 0.98))
	tube(p, band, 0.11, NbPainter.tone(col, -0.3))
	for i in range(3, 18, 3):
		var q: Vector2 = band[i]
		p.stroke(PackedVector2Array([q * 0.95 + Vector2(0.0, -0.006), q * 1.05 + Vector2(0.0, 0.006)]), p.inner_w(1.0), NbPainter.INK)
	var cable := NbPainter.smooth_line(PackedVector2Array([Vector2(0.92, 0.18), Vector2(0.98, 0.5), Vector2(0.86, 0.8), Vector2(0.96, 1.08)]), 2)
	tube(p, cable, 0.05, NbPainter.tone(col2, -0.8))
	for sx in [-1.0, 1.0]:
		var c := Vector2(0.86 * sx, -0.04)
		var cup := NbPainter.oval(c, Vector2(0.2, 0.3), 28)
		p.plate(cup, col, 0.1, 0.9)
		hero_finish(p, cup, col, key + int(sx * 5.0))
		p.plate(NbPainter.oval(c + Vector2(-0.02 * sx, 0.0), Vector2(0.13, 0.21), 24), NbPainter.tone(metal, 0.6), 0.05, 0.7)
		for i in 5:
			var y: float = c.y - 0.13 + 0.065 * float(i)
			p.recess(NbPainter.cut_rect(Rect2(c.x - 0.07 - 0.02 * sx, y, 0.14, 0.026), 0.01), metal, 0.01)
		p.glow(c + Vector2(0.0, -0.22), 0.06, col2, 0.6)
		p.disc(c + Vector2(0.0, -0.22), 0.022, NbPainter.tone(col2, 1.6))
	var boom := NbPainter.smooth_line(PackedVector2Array([Vector2(-0.84, 0.18), Vector2(-0.72, 0.5), Vector2(-0.46, 0.66), Vector2(-0.3, 0.68)]), 2)
	tube(p, boom, 0.045, metal)
	var mic := capsule(Vector2(-0.34, 0.68), Vector2(-0.2, 0.66), 0.055)
	p.plate(mic, NbPainter.tone(col, -0.4), 0.03, 0.7)
	p.glow(Vector2(-0.2, 0.66), 0.05, col2, 0.5)
