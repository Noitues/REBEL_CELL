extends NbMotifCategory
## NB1k-c: the "space" image category (orbital debris and the station): a satellite with solar wings, a rocket on its flame, a ringed
## planet, an empty astronaut helmet (the visor shows only reflected stars and a planet, never a face), a comet, a ring station and a
## star chart. No people, no real agency or flag marks, no red.

## The gold foil of satellite and station bodies.
const FOIL := NbPalette.H_D9B35A
## The hot core of a rocket flame (yellow-white, never red).
const FLAME := NbPalette.H_FFE58A


func _init() -> void:
	id = &"space"
	display_name = "Space"
	words = ["ORBITAL", "ZERO G", "LAUNCH", "DEEP SPACE", "LIFTOFF", "VACUUM", "STARDUST", "COUNTDOWN", "APOGEE", "SIGNAL LOST",
		"NOVA", "DRIFT"]
	add_type(&"satellite", Tier.HERO | Tier.MID | Tier.SMALL)
	add_type(&"rocket", Tier.HERO | Tier.MID, false)
	add_type(&"astro_helmet", Tier.HERO | Tier.MID)
	add_type(&"station", Tier.HERO | Tier.MID)
	add_type(&"planet_ring", Tier.MID | Tier.SMALL)
	add_type(&"comet", Tier.MID | Tier.SMALL)
	add_type(&"star_map", Tier.MID | Tier.SMALL)


func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id:
		&"satellite":
			_satellite(p, col, col2, key)
		&"rocket":
			_rocket(p, col, col2, key)
		&"astro_helmet":
			_astro_helmet(p, col, col2, key)
		&"station":
			_station(p, col, col2, key)
		&"planet_ring":
			_planet_ring(p, col, col2, key)
		&"comet":
			_comet(p, col, col2, key)
		_:
			_star_map(p, col, col2, key)


## A solar panel wing: a frame plate split into cells (dark glass in the accent, a glint band across them), the frame bars.
static func _solar_wing(p: NbPainter, pts: PackedVector2Array, a: float, off: Vector2, cols: int, rows: int, rect: Rect2, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	p.plate(pts, NbPainter.tone(metal, 0.4), 0.04, 0.9)
	var cw: float = rect.size.x / float(cols)
	var rh: float = rect.size.y / float(rows)
	for r in rows:
		for c in cols:
			var cell := xf(NbPainter.cut_rect(Rect2(rect.position.x + cw * float(c) + 0.012, rect.position.y + rh * float(r) + 0.012, cw - 0.024, rh - 0.024), 0.0), a, off)
			var v: float = NbHash.range_f(key, 60 + r * 13 + c, -0.3, 0.3)
			p.fill1(cell, NbPainter.tone(col2, -2.0 + v))
			if p.hero:
				p.stroke(PackedVector2Array([cell[0].lerp(cell[3], 0.5), cell[1].lerp(cell[2], 0.5)]), p.inner_w(0.5), Color(col2, 0.3))
	var glint := xf(PackedVector2Array([Vector2(rect.position.x + rect.size.x * 0.2, rect.position.y), Vector2(rect.position.x + rect.size.x * 0.42, rect.position.y),
		Vector2(rect.position.x + rect.size.x * 0.3, rect.end.y), Vector2(rect.position.x + rect.size.x * 0.08, rect.end.y)]), a, off)
	for piece in NbPainter.inside(glint, pts):
		p.fill1(piece, Color(NbPainter.HOT, 0.18))


## A satellite, tilted: two solar wings on struts, a foil-wrapped bus (crinkle on the hero), a dish antenna with its feed horn, a
## sensor boom with a lit tip, thruster nubs and a status light.
static func _satellite(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var a: float = -0.35 + NbHash.range_f(key, 1, -0.1, 0.1)
	var small: bool = p.px_scale() < 40.0
	for sx in [-1.0, 1.0]:
		var strut := xf(PackedVector2Array([Vector2(0.24 * sx, 0.0), Vector2(0.42 * sx, 0.0)]), a)
		p.stroke(strut, 0.06, ink)
		p.stroke(strut, 0.03, NbPainter.tone(metal, 1.0))
		var r: Rect2 = Rect2(0.42, -0.28, 0.64, 0.56) if sx > 0.0 else Rect2(-1.06, -0.28, 0.64, 0.56)
		var wing := xf(NbPainter.cut_rect(r, 0.02), a)
		_solar_wing(p, wing, a, Vector2.ZERO, 2 if small else (5 if p.hero else 4), 2 if small else 3, r.grow(-0.03), col, col2, key + int(sx * 3.0))
	# the bus
	var bus := xf(NbPainter.cut_rect(Rect2(-0.26, -0.34, 0.52, 0.62), 0.06), a)
	var foil: Color = FOIL.lerp(col, 0.35)
	p.plate(bus, foil, 0.1)
	hero_finish(p, bus, foil, key)
	if p.hero:
		p.cracks(bus, Vector2(-0.1, -0.1).rotated(a), 0.6, 0.5, foil, key + 5, 3, 0.6)
		p.mottle(bus, foil, 40, 0.06, key + 6)
	for i in 3:
		p.seam(xf(PackedVector2Array([Vector2(-0.24, -0.14 + 0.16 * float(i)), Vector2(0.24, -0.14 + 0.16 * float(i))]), a), foil)
	# thrusters
	for q in [Vector2(-0.18, 0.3), Vector2(0.18, 0.3)]:
		p.plate(xf(PackedVector2Array([Vector2(q.x - 0.05, q.y), Vector2(q.x + 0.05, q.y), Vector2(q.x + 0.08, q.y + 0.1), Vector2(q.x - 0.08, q.y + 0.1)]), a), NbPainter.tone(metal, -0.2), 0.02, 0.7)
	# the dish
	var dish_c: Vector2 = Vector2(0.0, -0.56).rotated(a)
	p.stroke(PackedVector2Array([Vector2(0.0, -0.34).rotated(a), dish_c]), 0.07, ink)
	p.stroke(PackedVector2Array([Vector2(0.0, -0.34).rotated(a), dish_c]), 0.035, NbPainter.tone(metal, 0.8))
	var dish := PackedVector2Array()
	for i in 21:
		var t: float = float(i) / 20.0
		dish.append(Vector2(lerpf(-0.34, 0.34, t), -0.08 * sin(t * PI)))
	for i in range(20, -1, -1):
		var t2: float = float(i) / 20.0
		dish.append(Vector2(lerpf(-0.34, 0.34, t2), 0.1 - 0.02 * sin(t2 * PI)))
	dish = xf(NbPainter.moved(dish, Vector2(0.0, -0.66)), a)
	p.plate(dish, NbPainter.tone(metal, 1.2), 0.04, 0.9)
	p.fill1(xf(NbPainter.oval(Vector2(0.0, -0.66), Vector2(0.3, 0.05), 20), a), Color(NbPainter.tone(metal, -1.0), 0.6))
	var feed: Vector2 = Vector2(0.0, -0.86).rotated(a)
	p.stroke(PackedVector2Array([Vector2(-0.2, -0.64).rotated(a), feed, Vector2(0.2, -0.64).rotated(a)]), p.inner_w(1.4), ink)
	p.glow(feed, 0.08, col2, 0.6)
	p.disc(feed, 0.03, NbPainter.tone(col2, 1.6))
	# the boom
	var boom := xf(PackedVector2Array([Vector2(0.18, 0.28), Vector2(0.5, 0.78)]), a)
	p.stroke(boom, 0.05, ink)
	p.stroke(boom, 0.022, NbPainter.tone(metal, 1.0))
	p.glow(boom[1], 0.08, col2, 0.6)
	p.disc(boom[1], 0.03, NbPainter.tone(col2, 1.8))
	var led: Vector2 = Vector2(-0.14, -0.24).rotated(a)
	p.glow(led, 0.06, col2, 0.7)
	p.disc(led, 0.02, NbPainter.HOT)
	p.overspray(14, 1.0, 1.12, col, key)


## A rocket on its flame, tilted up-right: a nose cone, the body with a porthole, a band and panel seams, three fins, the nozzle bell
## and a layered flame (accent glow, the paint colour, a hot yellow-white core), smoke puffs at its end.
static func _rocket(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var a: float = 0.5 + NbHash.range_f(key, 1, -0.1, 0.1)
	# smoke and flame (behind, at the tail)
	var smoke: Color = NbMotifArt.BONE.lerp(col2, 0.15)
	for i in 5:
		var sx: float = (float(i) - 2.0) * 0.2 + NbHash.range_f(key, 10 + i, -0.04, 0.04)
		var sc: Vector2 = Vector2(sx, 0.86 + 0.05 * absf(float(i) - 2.0)).rotated(a)
		var sr: float = 0.14 - 0.025 * absf(float(i) - 2.0)
		var puff := NbPainter.rough(NbPainter.oval(sc, Vector2(sr, sr * 0.8), 16), sr * 0.15, key + i, 1)
		p.plate(puff, NbPainter.tone(smoke, -0.6 - 0.25 * absf(float(i) - 2.0)), 0.04, 0.6)
	var flame := xf(PackedVector2Array([Vector2(-0.16, 0.5), Vector2(0.16, 0.5), Vector2(0.1, 0.72), Vector2(0.04, 0.98), Vector2(0.0, 0.86), Vector2(-0.06, 1.02), Vector2(-0.12, 0.74)]), a)
	p.glow_poly(flame, 0.12, col2, 0.35)
	p.plate(NbPainter.smooth(flame, 1), col2, 0.03, 0.8)
	var core := xf(NbPainter.smooth(PackedVector2Array([Vector2(-0.09, 0.5), Vector2(0.09, 0.5), Vector2(0.03, 0.8), Vector2(-0.03, 0.8)]), 2), a)
	p.fill1(core, FLAME)
	p.fill1(xf(NbPainter.oval(Vector2(0.0, 0.56), Vector2(0.06, 0.08), 12), a), NbPainter.HOT)
	# fins
	for sx in [-1.0, 1.0]:
		var fin := xf(PackedVector2Array([Vector2(0.14 * sx, 0.06), Vector2(0.38 * sx, 0.34), Vector2(0.38 * sx, 0.5), Vector2(0.16 * sx, 0.38)]), a)
		p.plate(fin, NbPainter.tone(col2, -0.6), 0.05, 0.9)
	var nozzle := xf(PackedVector2Array([Vector2(-0.12, 0.36), Vector2(0.12, 0.36), Vector2(0.18, 0.54), Vector2(-0.18, 0.54)]), a)
	p.plate(nozzle, NbPainter.tone(metal, 0.4), 0.04, 0.9)
	# the body
	var body := PackedVector2Array()
	for i in 17:
		var t: float = float(i) / 16.0
		var y: float = lerpf(-0.98, 0.42, t)
		var hw: float = 0.2 * pow(sin(minf(t * 2.2, 1.0) * PI * 0.5), 0.8)
		body.append(Vector2(hw, y))
	body = xf(NbPainter.sym(body), a)
	p.plate(body, NbMotifArt.BONE.lerp(col, 0.25), 0.12)
	hero_finish(p, body, NbMotifArt.BONE.lerp(col, 0.25), key)
	for piece in NbPainter.inside(xf(PackedVector2Array([Vector2(0.04, -1.1), Vector2(0.4, -1.1), Vector2(0.4, 0.5), Vector2(0.04, 0.5)]), a), body):
		p.fill1(piece, Color(NbPainter.tone(col, -1.6), 0.3))
	var cone_cut := xf(PackedVector2Array([Vector2(-0.4, -1.1), Vector2(0.4, -1.1), Vector2(0.4, -0.6), Vector2(-0.4, -0.6)]), a)
	for piece in NbPainter.inside(cone_cut, body):
		p.shade(piece, col, 0.06)
	p.seam(xf(PackedVector2Array([Vector2(-0.2, -0.6), Vector2(0.2, -0.6)]), a), col)
	for piece in NbPainter.inside(xf(PackedVector2Array([Vector2(-0.4, 0.12), Vector2(0.4, 0.12), Vector2(0.4, 0.2), Vector2(-0.4, 0.2)]), a), body):
		p.fill1(piece, NbPainter.tone(col2, -0.4))
	if p.hero:
		for y in [-0.36, -0.12]:
			p.seam(xf(PackedVector2Array([Vector2(-0.2, y), Vector2(0.2, y)]), a), NbMotifArt.BONE)
		for y in [-0.5, -0.24, 0.0, 0.28]:
			p.bolt(Vector2(-0.14, y).rotated(a), 0.012, metal)
	var port: Vector2 = Vector2(0.0, -0.3).rotated(a)
	p.plate(NbPainter.oval(port, Vector2(0.11, 0.11), 20), NbPainter.tone(metal, 0.8), 0.03, 0.9)
	p.recess(NbPainter.oval(port, Vector2(0.075, 0.075), 18), metal, 0.02)
	p.fill1(NbPainter.oval(port, Vector2(0.06, 0.06), 16), NbPainter.tone(col2, -1.6))
	p.glow(port, 0.08, col2, 0.4)
	p.disc(port + Vector2(-0.025, -0.025), 0.018, NbPainter.HOT)
	p.stroke(xf(PackedVector2Array([Vector2(-0.12, -0.7), Vector2(-0.15, 0.36)]), a), 0.025, Color(NbPainter.HOT, 0.45))
	p.overspray(14, 1.0, 1.12, col, key)


## An empty astronaut helmet, three-quarter view: the shell with a ridge and side lamps, a big gold-dark visor reflecting stars, a
## planet arc and a window glint (no face behind it), the neck ring with its latches and a hose.
static func _astro_helmet(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var hose := NbPainter.smooth_line(PackedVector2Array([Vector2(0.62, 0.56), Vector2(0.96, 0.66), Vector2(1.02, 0.94), Vector2(0.8, 1.06)]), 2)
	tube(p, hose, 0.09, NbPainter.tone(col2, -0.9))
	if p.hero:
		for i in range(1, hose.size() - 1, 2):
			var d: Vector2 = (hose[i + 1] - hose[i - 1]).normalized().orthogonal()
			p.stroke(PackedVector2Array([hose[i] + d * 0.045, hose[i] - d * 0.045]), p.inner_w(0.8), Color(ink, 0.6))
	# the neck ring
	var ring := NbPainter.oval(Vector2(0.0, 0.72), Vector2(0.62, 0.22), 36)
	p.plate(ring, NbPainter.tone(metal, 0.6), 0.08, 1.0)
	p.recess(NbPainter.oval(Vector2(0.0, 0.7), Vector2(0.46, 0.12), 30), metal, 0.03)
	for x in [-0.46, 0.0, 0.46]:
		p.plate(NbPainter.cut_rect(Rect2(x - 0.05, 0.76 + absf(x) * -0.2, 0.1, 0.1), 0.02), NbPainter.tone(col2, -0.3), 0.02, 0.6)
	# the shell
	var shell := NbPainter.smooth(PackedVector2Array([Vector2(-0.12, -0.96), Vector2(0.46, -0.82), Vector2(0.78, -0.4), Vector2(0.8, 0.12),
		Vector2(0.58, 0.62), Vector2(-0.58, 0.62), Vector2(-0.8, 0.12), Vector2(-0.74, -0.44), Vector2(-0.48, -0.84)]), 3)
	var shell_col: Color = NbMotifArt.BONE.lerp(col, 0.3)
	p.plate(shell, shell_col, 0.16)
	hero_finish(p, shell, shell_col, key)
	for piece in NbPainter.inside(NbPainter.oval(Vector2(0.4, 0.2), Vector2(0.6, 0.7), 30), shell):
		p.fill1(piece, Color(NbPainter.tone(col, -1.4), 0.25))
	var ridge := NbPainter.smooth_line(PackedVector2Array([Vector2(-0.1, -0.94), Vector2(0.06, -0.82), Vector2(0.2, -0.7)]), 2)
	p.stroke(ridge, 0.1, ink)
	p.stroke(ridge, 0.065, NbPainter.tone(col, 0.2))
	p.stroke(NbPainter.moved(ridge, Vector2(-0.012, -0.012)), 0.02, Color(NbPainter.HOT, 0.5))
	# side lamp and antenna
	var lamp := NbPainter.cut_rect(Rect2(0.66, -0.36, 0.2, 0.3), 0.05)
	p.plate(lamp, NbPainter.tone(metal, 0.4), 0.04, 0.9)
	p.glow(Vector2(0.78, -0.2), 0.12, col2, 0.6)
	p.disc(Vector2(0.78, -0.2), 0.04, NbPainter.tone(col2, 1.8))
	tube(p, PackedVector2Array([Vector2(-0.62, -0.5), Vector2(-0.84, -0.96)]), 0.03, metal)
	p.disc(Vector2(-0.84, -0.98), 0.03, NbPainter.tone(col2, 1.4))
	# the visor
	var visor := NbPainter.smooth(PackedVector2Array([Vector2(-0.58, -0.4), Vector2(-0.1, -0.56), Vector2(0.5, -0.4), Vector2(0.6, 0.0),
		Vector2(0.4, 0.38), Vector2(-0.1, 0.44), Vector2(-0.56, 0.3), Vector2(-0.66, -0.04)]), 3)
	p.recess(NbPainter.offset(visor, 0.05)[0], NbPainter.tone(metal, 0.3), 0.04)
	p.fill1(visor, NbPainter.tone(col2, -3.0))
	for piece in NbPainter.inside(NbPainter.oval(Vector2(0.3, 0.3), Vector2(0.7, 0.5), 30), visor):
		p.fill1(piece, Color(FOIL, 0.16))
	var planet_c := Vector2(0.2 + NbHash.range_f(key, 2, -0.1, 0.1), 0.62)
	var planet := NbPainter.oval(planet_c, Vector2(0.56, 0.4), 30)
	for piece in NbPainter.inside(planet, visor):
		p.fill1(piece, Color(NbPainter.tone(col2, -0.8), 0.8))
		for lit in NbPainter.band(piece, Vector2(0.03, 0.04)):
			p.fill1(lit, Color(NbPainter.tone(col2, 1.4), 0.7))
	var stars: int = 22 if p.hero else 10
	var vin: PackedVector2Array = NbPainter.offset(visor, -0.06)[0]
	for i in stars:
		var s := Vector2(NbHash.range_f(key, 100 + i, -0.6, 0.6), NbHash.range_f(key, 140 + i, -0.5, 0.2))
		if Geometry2D.is_point_in_polygon(s, vin) and not Geometry2D.is_point_in_polygon(s, planet):
			var sr: float = NbHash.range_f(key, 180 + i, 0.008, 0.02)
			p.disc(s, sr, Color(NbPainter.HOT, 0.8))
	for piece in NbPainter.inside(PackedVector2Array([Vector2(-0.5, -0.5), Vector2(-0.22, -0.56), Vector2(-0.5, 0.2), Vector2(-0.64, 0.1)]), visor):
		p.fill1(piece, Color(NbPainter.HOT, 0.22))
	for piece in NbPainter.inside(PackedVector2Array([Vector2(-0.14, -0.58), Vector2(-0.06, -0.58), Vector2(-0.4, 0.3), Vector2(-0.46, 0.28)]), visor):
		p.fill1(piece, Color(NbPainter.HOT, 0.14))
	p.stroke(visor, p.inner_w(1.4), NbPainter.tone(col2, 0.4), true)
	p.stipple(shell, 60 if not p.hero else 220, 0.007, Color(ink, 0.3), key + 3)
	p.overspray(14, 1.0, 1.12, col, key)


## A ring station seen at an angle: the back half of the habitat ring, spokes to a hub with a docking spire and two solar arrays, then
## the front half of the ring over them with lit window bands and segment joints.
static func _station(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var tilt: float = -0.22 + NbHash.range_f(key, 1, -0.06, 0.06)
	var rx: float = 0.92
	var ry: float = 0.34
	var n: int = 48
	var segs: int = 12 if p.hero else 8
	# the ring as segments, the back ones first
	var back: Array[PackedVector2Array] = []
	var front: Array[PackedVector2Array] = []
	var walls: Array[PackedVector2Array] = []
	var drop := Vector2(0.0, 0.11)
	for i in segs:
		var a0: float = TAU * float(i) / float(segs) + 0.04
		var a1: float = TAU * float(i + 1) / float(segs) - 0.04
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		var m: int = maxi(2, n / segs)
		for j in m + 1:
			var t: float = lerpf(a0, a1, float(j) / float(m))
			outer.append(Vector2(cos(t) * rx, sin(t) * ry).rotated(tilt))
			inner.append(Vector2(cos(t) * (rx - 0.22), sin(t) * (ry - 0.1)).rotated(tilt))
		var wall := outer.duplicate()
		var under := NbPainter.moved(outer, drop)
		under.reverse()
		wall.append_array(under)
		inner.reverse()
		var seg := outer + inner
		if sin((a0 + a1) * 0.5) < 0.0:
			back.append(seg)
			var inner_wall := NbPainter.moved(inner, drop)
			inner_wall.reverse()
			p.plate(inner + inner_wall, NbPainter.tone(col, -1.8), 0.02, 0.7)
		else:
			front.append(seg)
			walls.append(wall)
	for s in back:
		p.plate(s, NbPainter.tone(col, -1.0), 0.04, 0.8)
	# solar arrays and spokes
	for sx in [-1.0, 1.0]:
		var r: Rect2 = Rect2(0.14, -0.98, 0.3, 0.42) if sx > 0.0 else Rect2(-0.44, 0.52, 0.3, 0.42)
		var arr := NbPainter.cut_rect(r, 0.02)
		p.plate(arr, NbPainter.tone(metal, 0.3), 0.03, 0.8)
		for c in 2:
			for rr in 3:
				p.fill1(NbPainter.cut_rect(Rect2(r.position.x + 0.03 + 0.125 * float(c), r.position.y + 0.03 + 0.125 * float(rr), 0.11, 0.11), 0.0), NbPainter.tone(col2, -2.0 + 0.2 * float(c + rr)))
		var mast := PackedVector2Array([Vector2.ZERO, Vector2(r.get_center().x, r.position.y + (r.size.y if sx > 0.0 else 0.0))])
		p.stroke(mast, 0.05, ink)
		p.stroke(mast, 0.025, NbPainter.tone(metal, 1.0))
	for i in 4:
		var a2: float = PI * 0.25 + PI * 0.5 * float(i)
		var e: Vector2 = Vector2(cos(a2) * (rx - 0.16), sin(a2) * (ry - 0.07)).rotated(tilt)
		tube(p, PackedVector2Array([Vector2(0.0, 0.04), e + Vector2(0.0, 0.04)]), 0.05, NbPainter.tone(metal, 0.6))
	# hub and spire
	var spire := PackedVector2Array([Vector2(-0.05, -0.1), Vector2(0.05, -0.1), Vector2(0.03, -0.62), Vector2(-0.03, -0.62)])
	p.plate(spire, NbPainter.tone(metal, 0.5), 0.02, 0.8)
	p.glow(Vector2(0.0, -0.64), 0.08, col2, 0.7)
	p.disc(Vector2(0.0, -0.64), 0.022, NbPainter.HOT)
	var hub_side := NbPainter.oval(Vector2(0.0, 0.1), Vector2(0.26, 0.15), 28, tilt)
	p.plate(hub_side, NbPainter.tone(col, -1.0), 0.05, 0.9)
	p.plate(capsule(Vector2(-0.24, 0.02).rotated(tilt), Vector2(0.24, 0.02).rotated(tilt), 0.08), NbPainter.tone(col, -0.6), 0.04, 0.8)
	var hub := NbPainter.oval(Vector2(0.0, -0.04), Vector2(0.26, 0.15), 28, tilt)
	p.plate(hub, col, 0.08)
	hero_finish(p, hub, col, key)
	p.plate(NbPainter.oval(Vector2(0.0, -0.1), Vector2(0.12, 0.08), 20, tilt), NbPainter.tone(col2, -0.4), 0.03, 0.7)
	p.disc(Vector2(-0.04, -0.13), 0.02, Color(NbPainter.HOT, 0.7))
	p.plate(NbPainter.oval(Vector2(0.0, 0.1), Vector2(0.14, 0.08), 20, tilt), NbPainter.tone(metal, 0.2), 0.03, 0.7)
	p.glow(Vector2(0.0, -0.02), 0.12, col2, 0.3)
	for i in 5:
		var q: Vector2 = Vector2(-0.14 + 0.07 * float(i), -0.02).rotated(tilt)
		p.disc(q, 0.016, Color(col2, 0.9) if NbHash.unit(key, 20 + i) < 0.6 else NbPainter.tone(col, -2.0))
	# the front of the ring
	for wl2 in walls:
		p.plate(wl2, NbPainter.tone(col, -1.4), 0.03, 0.9)
		var mid_line := PackedVector2Array()
		var hn: int = wl2.size() / 2
		for j in hn:
			mid_line.append(wl2[j].lerp(wl2[wl2.size() - 1 - j], 0.5))
		for j in range(0, mid_line.size() - 1):
			if NbHash.unit(key, 700 + j + wl2.size()) < 0.7:
				p.stroke(PackedVector2Array([mid_line[j], mid_line[j].lerp(mid_line[j + 1], 0.6)]), 0.03, Color(col2, 0.85))
	for si in front.size():
		var s2: PackedVector2Array = front[si]
		p.plate(s2, col, 0.06)
		hero_finish(p, s2, col, key + si)
		var half: int = s2.size() / 2
		var band := PackedVector2Array()
		for j in half:
			band.append(s2[j].lerp(s2[s2.size() - 1 - j], 0.45))
		var wl: float = 0.04
		for j in range(0, band.size() - 1):
			var lit: bool = NbHash.unit(key, 400 + si * 9 + j) < 0.65
			p.stroke(PackedVector2Array([band[j], band[j].lerp(band[j + 1], 0.7)]), wl, Color(col2, 0.9) if lit else Color(NbPainter.tone(col, -2.4), 0.9))
	for si in front.size():
		p.bolt(front[si][0].lerp(front[si][front[si].size() - 1], 0.5), 0.022, metal)
	p.stipple(hub, 30 if not p.hero else 90, 0.007, Color(ink, 0.3), key + 4)
	p.overspray(14, 1.0, 1.12, col, key)


## A ringed planet: the back of the ring, the banded globe (bands curve with it, a terminator shadow, a storm spot), then the front of
## the ring with its gaps, and a small moon.
static func _planet_ring(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var ink: Color = NbPainter.INK
	var tilt: float = -0.38 + NbHash.range_f(key, 1, -0.1, 0.1)
	var r: float = 0.56
	var back_ring: PackedVector2Array = _ring_half(tilt, false)
	var front_ring: PackedVector2Array = _ring_half(tilt, true)
	var ring_col: Color = NbPainter.tone(col2, 0.2)
	# back half of the ring
	p.plate(back_ring, NbPainter.tone(ring_col, -1.2), 0.03, 0.8)
	var globe := NbPainter.oval(Vector2.ZERO, Vector2(r, r), 40)
	p.plate(globe, col, 0.14)
	hero_finish(p, globe, col, key)
	for i in 5:
		var y: float = -0.4 + 0.2 * float(i) + NbHash.range_f(key, 10 + i, -0.03, 0.03)
		var band := NbPainter.oval(Vector2(0.0, y), Vector2(r * 1.1, 0.045 + 0.02 * float(i % 2)), 24, tilt * 0.5)
		for piece in NbPainter.inside(band, globe):
			p.fill1(piece, Color(NbPainter.tone(col, -0.8 if i % 2 == 0 else 0.6), 0.6))
	var spot := NbPainter.oval(Vector2(-0.16, 0.16), Vector2(0.1, 0.06), 16, tilt * 0.5)
	p.plate(spot, NbPainter.tone(col, 1.0), 0.02, 0.5)
	for piece in NbPainter.inside(NbPainter.oval(Vector2(0.3, 0.22), Vector2(0.56, 0.56), 32), globe):
		p.fill1(piece, Color(NbPainter.tone(col, -2.2), 0.4))
	p.fill1(NbPainter.oval(Vector2(-0.24, -0.3), Vector2(0.14, 0.07), 14, -0.6), Color(NbPainter.HOT, 0.35))
	# front half of the ring
	p.plate(front_ring, ring_col, 0.04, 0.8)
	for piece in NbPainter.band(front_ring, Vector2(0.0, -0.05).rotated(tilt)):
		p.fill1(piece, Color(NbPainter.tone(ring_col, -1.4), 0.4))
	var gap := NbPainter.oval(Vector2.ZERO, Vector2(0.9, 0.24), 48, tilt)
	var gap_front := PackedVector2Array()
	for i in 25:
		gap_front.append(gap[i])
	p.stroke(gap_front, p.inner_w(1.6), Color(ink, 0.7))
	var moon: Vector2 = Vector2(0.86, -0.62)
	p.plate(NbPainter.oval(moon, Vector2(0.12, 0.12), 16), NbPainter.tone(NbMotifArt.BONE, -0.8), 0.03, 0.8)
	p.overspray(12, 1.0, 1.12, col, key)


## One half of the planet's ring band (front = the near, lower half) as a closed band: the outer ellipse arc, then the inner one
## back.
static func _ring_half(tilt: float, front: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var a0: float = 0.0 if front else PI
	for i in 25:
		var t: float = a0 + PI * float(i) / 24.0
		out.append(Vector2(cos(t) * 1.06, sin(t) * 0.3).rotated(tilt))
	for i in range(24, -1, -1):
		var t2: float = a0 + PI * float(i) / 24.0
		out.append(Vector2(cos(t2) * 0.72, sin(t2) * 0.18).rotated(tilt))
	return out


## A comet: a long tail streaming up-right (layered strokes from the accent glow to the paint colour, fading), and an icy nucleus with
## craters, a lit side and a bright coma.
static func _comet(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var c := Vector2(-0.52, 0.52)
	var dir := Vector2(1.0, -0.8).normalized()
	var side: Vector2 = dir.orthogonal()
	var length: float = 1.6
	p.glow(c + dir * 0.6, 0.7, col2, 0.12)
	for layer in 3:
		var wk: float = 1.0 - 0.3 * float(layer)
		var lk: float = 1.0 - 0.16 * float(layer)
		var tail := PackedVector2Array()
		for i in 13:
			var t: float = float(i) / 12.0
			tail.append(c + dir * length * t * lk * 0.86 + side * (0.26 + 0.18 * t) * wk)
		# a ragged, flame-like end: tongues of seeded length across the tail's width
		for j in 7:
			var u: float = 1.0 - 2.0 * float(j + 1) / 8.0
			var reach: float = (0.86 + (0.14 if j % 2 == 0 else 0.0) * NbHash.range_f(key, 60 + layer * 8 + j, 0.4, 1.0)) * lk
			tail.append(c + dir * length * reach + side * u * 0.42 * wk)
		for i in range(12, -1, -1):
			var t2: float = float(i) / 12.0
			tail.append(c + dir * length * t2 * lk * 0.86 - side * (0.26 + 0.14 * t2) * wk)
		tail = NbPainter.smooth(tail, 1)
		if layer == 0:
			p.plate(tail, NbPainter.tone(col2, -0.8), 0.04, 0.6)
		else:
			p.fill1(tail, Color(NbPainter.tone(col2, 0.9 * float(layer) - 0.4), 0.75))
	for i in 7:
		var sp: float = (float(i) - 3.0) / 3.0
		var ln: float = length * NbHash.range_f(key, 10 + i, 0.6, 0.95)
		var mid: Vector2 = c + dir * ln * 0.5 + side * sp * 0.22
		var end: Vector2 = c + dir * ln + side * sp * 0.36
		var line := NbPainter.smooth_line(PackedVector2Array([c + side * sp * 0.16, mid, end]), 2)
		p.stroke(line, p.inner_w(1.6), Color(NbPainter.tone(col2, 1.6), 0.55))
	p.glow(c, 0.5, col2, 0.5)
	var nucleus := NbPainter.rough(NbPainter.oval(c, Vector2(0.36, 0.3), 22, 0.4), 0.05, key + 3, 1)
	p.plate(nucleus, col, 0.12)
	hero_finish(p, nucleus, col, key)
	p.tonal_steps(nucleus, col, 3, 0.03, 0.12)
	p.pits(nucleus, 7, Vector2(0.03, 0.06), col, key + 7)
	p.stipple(nucleus, 40, 0.008, Color(NbPainter.INK, 0.35), key + 8)
	for piece in NbPainter.inside(NbPainter.oval(c + Vector2(0.14, -0.12), Vector2(0.24, 0.2), 20), nucleus):
		p.fill1(piece, Color(NbPainter.tone(col2, 1.6), 0.4))
	p.disc(c + Vector2(0.16, -0.12), 0.04, Color(NbPainter.HOT, 0.8))
	for i in 6:
		var s := Vector2(NbHash.range_f(key, 30 + i, -0.98, 0.98), NbHash.range_f(key, 40 + i, -0.98, 0.98))
		if s.distance_to(c) < 0.5:
			continue
		var sr: float = NbHash.range_f(key, 50 + i, 0.02, 0.05)
		p.stroke(PackedVector2Array([s + Vector2(-sr, 0.0), s + Vector2(sr, 0.0)]), p.inner_w(1.2), Color(col2, 0.8))
		p.stroke(PackedVector2Array([s + Vector2(0.0, -sr), s + Vector2(0.0, sr)]), p.inner_w(1.2), Color(col2, 0.8))
	p.overspray(12, 1.0, 1.12, col, key)


## A star chart: a round bezel plate with degree ticks, a dark field with grid rings and a crosshair, a constellation of glowing stars
## joined by lines (seeded), a four-point lead star and a pointer needle.
static func _star_map(p: NbPainter, col: Color, col2: Color, key: int) -> void:
	var metal: Color = metal_of(col)
	var ink: Color = NbPainter.INK
	var bezel := NbPainter.oval(Vector2.ZERO, Vector2(0.98, 0.98), 48)
	p.plate(bezel, col, 0.12)
	hero_finish(p, bezel, col, key)
	for i in 24:
		var a: float = TAU * float(i) / 24.0
		var long: bool = i % 6 == 0
		p.stroke(PackedVector2Array([Vector2.from_angle(a) * 0.92, Vector2.from_angle(a) * (0.82 if long else 0.87)]), p.inner_w(1.6 if long else 1.0), NbPainter.tone(col, -2.0))
	var field := NbPainter.oval(Vector2.ZERO, Vector2(0.78, 0.78), 44)
	p.recess(field, col, 0.04)
	p.fill1(NbPainter.oval(Vector2.ZERO, Vector2(0.75, 0.75), 44), NbPainter.tone(col2, -3.0))
	for rr in [0.25, 0.5]:
		p.stroke(NbPainter.oval(Vector2.ZERO, Vector2(rr, rr), 32), p.inner_w(0.7), Color(col2, 0.3), true)
	p.stroke(PackedVector2Array([Vector2(-0.74, 0.0), Vector2(0.74, 0.0)]), p.inner_w(0.7), Color(col2, 0.3))
	p.stroke(PackedVector2Array([Vector2(0.0, -0.74), Vector2(0.0, 0.74)]), p.inner_w(0.7), Color(col2, 0.3))
	var n: int = 6
	var pts := PackedVector2Array()
	for i in n:
		var a2: float = TAU * float(i) / float(n) + NbHash.range_f(key, 10 + i, -0.4, 0.4)
		var d: float = NbHash.range_f(key, 20 + i, 0.2, 0.6)
		pts.append(Vector2.from_angle(a2) * d)
	var order := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4]])
	p.stroke(order, p.inner_w(2.0), Color(col2, 0.4))
	p.stroke(order, p.inner_w(1.0), NbPainter.tone(col2, 1.0))
	p.stroke(PackedVector2Array([pts[2], pts[5]]), p.inner_w(1.0), NbPainter.tone(col2, 0.6))
	for i in n:
		var sr: float = 0.03 + 0.02 * NbHash.unit(key, 30 + i)
		p.glow(pts[i], sr * 2.4, col2, 0.6)
		p.disc(pts[i], sr, NbPainter.tone(col2, 1.8))
	if p.hero:
		for i in 30:
			var s := Vector2(NbHash.range_f(key, 60 + i, -0.7, 0.7), NbHash.range_f(key, 100 + i, -0.7, 0.7))
			if s.length() < 0.72:
				p.disc(s, 0.006, Color(NbPainter.HOT, 0.6))
	var lead: Vector2 = pts[0]
	var star := PackedVector2Array()
	for i in 8:
		var a3: float = TAU * float(i) / 8.0 - PI * 0.5
		star.append(lead + Vector2.from_angle(a3) * (0.16 if i % 2 == 0 else 0.04))
	p.plate(star, NbPainter.tone(col2, 1.2), 0.02, 0.6)
	var needle := PackedVector2Array([Vector2(0.0, 0.0), lead * 0.85])
	p.stroke(needle, p.inner_w(1.6), Color(NbPainter.HOT, 0.6))
	p.plate(NbPainter.oval(Vector2.ZERO, Vector2(0.06, 0.06), 14), NbPainter.tone(metal, 0.8), 0.02, 0.8)
	p.fill1(NbPainter.oval(Vector2(-0.4, -0.66), Vector2(0.26, 0.06), 16, -0.5), Color(NbPainter.HOT, 0.3))
	p.overspray(12, 1.0, 1.12, col, key)
