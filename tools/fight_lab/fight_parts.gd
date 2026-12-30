class_name FightParts
extends RefCounted
## PLACEHOLDER drawing of the stand-in fight, one function per part: wedge, sign, number, chip, reach line, needle, hub, card, SEND IT.
## No state, no time and no rule in here: each function draws what it is told on the canvas it is given.

static func bold() -> Font:
	return load(Palette.FONT_DISPLAY)


static var _plain: FontFile


## The body face as a copy without the distance field: the software renderer of the cloud machines draws that one as blocks.
static func plain() -> Font:
	if _plain == null:
		_plain = FontFile.new()
		_plain.data = FileAccess.get_file_as_bytes(Palette.FONT_BODY_MEDIUM)
	return _plain


## A text in the middle of `at`.
static func text(c: CanvasItem, at: Vector2, s: String, size: int, ink: Color, rim: Color = Color.TRANSPARENT, font: Font = null) -> void:
	var f := font if font != null else bold()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at + Vector2(-w * 0.5, (f.get_ascent(size) - f.get_descent(size)) * 0.5)
	if rim.a > 0.0:
		c.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * 0.24), rim)
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


static func sector(mid: Vector2, a: float, r0: float, r1: float, half: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in range(9):
		pts.append(mid + Vector2.from_angle(a + deg_to_rad(lerpf(-half, half, k / 8.0))) * r1)
	for k in range(9):
		pts.append(mid + Vector2.from_angle(a + deg_to_rad(lerpf(half, -half, k / 8.0))) * r0)
	return pts


## One wedge. `turned` 0..1: how far the other side's colour has run over it, from the hub to the rim. `dim` 0..1.
static func wedge(c: CanvasItem, mid: Vector2, a: float, us: bool, kind: String, turned: float, dim: float) -> void:
	_plate(c, mid, a, us, kind, FightLook.INNER, FightLook.OUTER)
	if turned > 0.0:
		_plate(c, mid, a, not us, kind, FightLook.INNER, lerpf(FightLook.INNER + 24.0, FightLook.OUTER, turned))
	if dim > 0.0:
		c.draw_colored_polygon(sector(mid, a, FightLook.INNER, FightLook.OUTER, 14.3), Color(0.02, 0.02, 0.05, dim))


static func _plate(c: CanvasItem, mid: Vector2, a: float, us: bool, kind: String, r0: float, r1: float) -> void:
	if us:
		c.draw_colored_polygon(sector(mid, a, r0, r1, 14.3), FightLook.EDGE)
		c.draw_colored_polygon(sector(mid, a, minf(r0 + 9.0, r1), maxf(r1 - 9.0, r0 + 9.0), 12.6), FightLook.OURS[kind])
	else:
		c.draw_colored_polygon(sector(mid, a, r0, r1, 14.3), FightLook.THEIRS_RIM)
		c.draw_colored_polygon(sector(mid, a, minf(r0 + 4.0, r1), maxf(r1 - 4.0, r0 + 4.0), 13.6), FightLook.THEIRS)


## The sign of a kind: arrow, shield, cross, diamond.
static func kind_sign(c: CanvasItem, kind: String, at: Vector2, r: float, ink: Color, filled: bool) -> void:
	var p := PackedVector2Array()
	match kind:
		"attack":
			for q: Vector2 in [Vector2(0, -1.1), Vector2(0.95, 0), Vector2(0.38, 0), Vector2(0.38, 1), Vector2(-0.38, 1), Vector2(-0.38, 0), Vector2(-0.95, 0)]:
				p.append(at + q * r)
		"defend":
			for q: Vector2 in [Vector2(-0.85, -0.9), Vector2(0.85, -0.9), Vector2(0.85, 0.2), Vector2(0, 1.1), Vector2(-0.85, 0.2)]:
				p.append(at + q * r)
		"heal":
			for q: Vector2 in [Vector2(-0.35, -1), Vector2(0.35, -1), Vector2(0.35, -0.35), Vector2(1, -0.35), Vector2(1, 0.35), Vector2(0.35, 0.35), Vector2(0.35, 1),
					Vector2(-0.35, 1), Vector2(-0.35, 0.35), Vector2(-1, 0.35), Vector2(-1, -0.35), Vector2(-0.35, -0.35)]:
				p.append(at + q * r)
		_:
			for q: Vector2 in [Vector2(0, -1.05), Vector2(1.05, 0), Vector2(0, 1.05), Vector2(-1.05, 0)]:
				p.append(at + q * r)
	if filled:
		c.draw_colored_polygon(p, ink)
	else:
		p.append(p[0])
		c.draw_polyline(p, ink, r * 0.22, true)


## A small label on the wedge (block, status).
static func chip(c: CanvasItem, at: Vector2, s: String, fill: Color, ink: Color) -> void:
	var w := bold().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, FightLook.CHIP).x + 18.0
	c.draw_rect(Rect2(at - Vector2(w, 42.0) * 0.5, Vector2(w, 42.0)), fill)
	text(c, at, s, FightLook.CHIP, ink)


## The line from a wedge to the one it reaches, `k` 0..1 of the way; harm is whole and has a head, help is dotted. `r` = where on the ring it runs.
static func reach(c: CanvasItem, mid: Vector2, a0: float, a1: float, harm: bool, k: float, alpha: float) -> void:
	var d := wrapf(a1 - a0, -PI, PI)
	var ink := Color(FightLook.HARM if harm else FightLook.HELP, alpha)
	var pts := PackedVector2Array()
	for i in range(int(24.0 * k) + 1):
		var s := i / 24.0
		pts.append(mid + Vector2.from_angle(a0 + d * s) * (FightLook.INNER - 8.0 - 46.0 * sin(PI * s)))
	if pts.size() < 2:
		return
	if harm:
		c.draw_polyline(pts, Color(0, 0, 0, alpha), 20.0)
		c.draw_polyline(pts, ink, 12.0)
	else:
		for i in range(0, pts.size(), 2):
			c.draw_circle(pts[i], 8.0, ink)
	if k >= 1.0:
		var tip := mid + Vector2.from_angle(a1) * (FightLook.INNER + 14.0)
		var out := Vector2.from_angle(a1)
		c.draw_colored_polygon(PackedVector2Array([tip, tip - out * 36.0 + out.orthogonal() * 24.0, tip - out * 36.0 - out.orthogonal() * 24.0]), ink)


## A needle outside the ring, on the screen. `threat` 0..1: theirs lies under it.
static func needle(c: CanvasItem, tip: Vector2, inward: Vector2, threat: float, push: float) -> void:
	var o := inward.orthogonal()
	tip += inward * 8.0 * push
	var ink := FightLook.PAPER.lerp(FightLook.HARM, threat)
	c.draw_colored_polygon(PackedVector2Array([tip + inward * 5.0, tip - inward * 36.0 + o * 20.0, tip - inward * 36.0 - o * 20.0]), Color.BLACK)
	c.draw_colored_polygon(PackedVector2Array([tip, tip - inward * 32.0 + o * 15.0, tip - inward * 32.0 - o * 15.0]), ink)


static func zone(c: CanvasItem, box: Rect2, edge: Color) -> void:
	c.draw_rect(box, FightLook.ZONE)
	c.draw_rect(box, edge, false, 2.0)


## A card of the hand: name, what it adds for each kind.
static func card(c: CanvasItem, at: Vector2, tilt: float, size: float, title: String, lines: Array, cost: int, shade: float) -> void:
	c.draw_set_transform(at, tilt, Vector2.ONE * size)
	c.draw_rect(Rect2(-68, -75, 142, 158), Color(0, 0, 0, 0.5))
	c.draw_rect(Rect2(-70, -78, 140, 156), FightLook.PAPER)
	c.draw_rect(Rect2(-64, -72, 128, 30), FightLook.PINK)
	text(c, Vector2(0, -57), title, 20, Palette.INK)
	if cost > 0:
		text(c, Vector2(54, -57), str(cost), 20, Palette.INK)
	for i in range(lines.size()):
		var y := -22.0 + 25.0 * i
		if lines.size() == 4:
			kind_sign(c, ["attack", "defend", "heal", "status"][i], Vector2(-46, y), 8.0, Palette.INK, true)
			c.draw_string(plain(), Vector2(-28, y + 6), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Palette.INK)
		else:
			c.draw_string(plain(), Vector2(-60, y + 4), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Palette.INK)
	if shade > 0.0:
		c.draw_rect(Rect2(-70, -78, 140, 156), Color(0.02, 0.02, 0.05, shade))
	c.draw_set_transform(Vector2.ZERO)


## SEND IT, pushed in by `k`.
static func send(c: CanvasItem, at: Vector2, k: float, live: float) -> void:
	c.draw_set_transform(at, -0.07, Vector2.ONE * (1.0 - 0.1 * k))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-104, -36), Vector2(100, -42), Vector2(106, 36), Vector2(-98, 44)]), Color(0, 0, 0, 0.6))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-108, -42), Vector2(96, -46), Vector2(102, 32), Vector2(-104, 38)]), FightLook.PAPER.darkened(0.6 * (1.0 - live)))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-101, -35), Vector2(90, -39), Vector2(94, 26), Vector2(-97, 31)]), FightLook.PINK.darkened(0.6 * (1.0 - live)))
	text(c, Vector2(-3, -5), "SEND IT", 42, Palette.INK)
	c.draw_set_transform(Vector2.ZERO)
