class_name FightPapers
extends RefCounted
## The papers round the ring, as on the plates: ours handmade (OPERATIVE, BENCH ASSIST), theirs a stolen document of the corporation with
## its unknown lines blacked out. Each function draws what it is told; no state.

## What the plate shows of the AUTOCLAVE's sheet; "" is a line under a black bar.
const BOSS_LINES: Array[String] = ["SECOND BARRIER", "", "REGROWTH", "FAST MENDING", "DEFUSING BARRIER"]


static func _say(c: CanvasItem, f: Font, at: Vector2, s: String, size: int, ink: Color) -> void:
	c.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


## Top left: who it is, the turn, how many wedges are theirs, the status it puts on us.
static func enemy(c: CanvasItem, x: float, d: Dictionary) -> void:
	var name: String = d["enemy"]
	var size := 47 if name.length() < 13 else 36
	c.draw_string_outline(FightParts.bold(), Vector2(28 + x, 61), name, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(FightLook.CORP, 0.3))
	_say(c, FightParts.bold(), Vector2(28 + x, 61), name, size, FightLook.TITLE)
	c.draw_set_transform(Vector2(58 + x, 116), -0.05)
	c.draw_rect(Rect2(-29, -30, 62, 65), Color(0, 0, 0, 0.5))
	c.draw_rect(Rect2(-31, -32, 62, 64), FightLook.PAPER)
	c.draw_rect(Rect2(-31, -32, 62, 19), FightLook.OURS)
	c.draw_arc(Vector2(0, -22), 5.0, 0, TAU, 16, FightLook.INK, 1.5)
	c.draw_polyline(PackedVector2Array([Vector2(0, -25), Vector2(0, -22), Vector2(3, -22)]), FightLook.INK, 1.2)
	FightParts.text(c, Vector2(0, 8), str(d["turn"]), 38, FightLook.INK)
	c.draw_set_transform(Vector2.ZERO)
	var mid := Vector2(136 + x, 118)
	for i in 8:
		c.draw_arc(mid, 25.0, TAU * i / 8.0 + 0.08, TAU * (i + 1) / 8.0 - 0.1, 8, FightLook.CORP, 5.0)
	FightParts.text(c, mid + Vector2(0, -1), str(12 - int(d["ours"])), 32, FightLook.CORP)
	var tape := Rect2(53 + x, 157, 124, 28)
	c.draw_rect(tape, FightLook.INK)
	for i in 12: # hazard stripes on the ends and along the edges
		var at := tape.position.x + i * 11.0
		var whole := i < 2 or i > 8
		for band: Array in ([[0.0, 28.0]] if whole else [[0.0, 4.0], [24.0, 28.0]]):
			var s0 := (28.0 - float(band[0])) * 0.4
			var s1 := (28.0 - float(band[1])) * 0.4
			c.draw_colored_polygon(PackedVector2Array([Vector2(at + s0, tape.position.y + float(band[0])), Vector2(at + s0 + 6, tape.position.y + float(band[0])),
				Vector2(at + s1 + 6, tape.position.y + float(band[1])), Vector2(at + s1, tape.position.y + float(band[1]))]), FightLook.OURS)
	FightParts.text(c, tape.get_center(), d["signature"], 17, FightLook.HARM, Color.TRANSPARENT, FightParts.mono())


## Bottom left: our health, and how many wedges we may lose for nothing.
static func operative(c: CanvasItem, x: float, d: Dictionary) -> void:
	var o := Vector2(x, 0)
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(35, 586), o + Vector2(238, 582), o + Vector2(242, 665), o + Vector2(38, 669)]), Color(0, 0, 0, 0.5))
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(31, 582), o + Vector2(234, 578), o + Vector2(238, 660), o + Vector2(34, 664)]), FightLook.PAPER)
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(35, 586), o + Vector2(230, 582), o + Vector2(233, 656), o + Vector2(38, 660)]), FightLook.PANEL)
	_say(c, FightParts.bold(), o + Vector2(48, 606), "OPERATIVE", 17, FightLook.OURS)
	FightParts.mark(c, "heart", o + Vector2(67, 637), 17.0, FightLook.INK)
	FightParts.mark(c, "heart", o + Vector2(67, 636), 13.5, Color("#F43E66"))
	FightParts.stencil(c, o + Vector2(111, 631), str(d["health"]), 38, FightLook.WHITE, FightLook.PANEL, false)
	_say(c, FightParts.plain(), o + Vector2(141, 622), "FREE LOSSES", 10, FightLook.MUTED)
	for i in int(d["shields"]):
		FightParts.mark(c, "shield", o + Vector2(156 + 30 * i, 640), 13.0, FightLook.THEIRS[1])
	if int(d["shields"]) == 0:
		_say(c, FightParts.plain(), o + Vector2(141, 644), "none", 13, FightLook.MUTED)


## Left: the crew who can help, on taped graph paper.
static func bench(c: CanvasItem, x: float, helpers: Array) -> void:
	if helpers.is_empty():
		return
	var o := Vector2(x, 0)
	var foot := 262.0 + 40.0 * helpers.size()
	FightParts.torn(c, PackedVector2Array([o + Vector2(35, 205), o + Vector2(287, 201), o + Vector2(289, foot + 8), o + Vector2(38, foot + 10)]), Color(0, 0, 0, 0.5), 1.0)
	FightParts.torn(c, PackedVector2Array([o + Vector2(31, 200), o + Vector2(283, 196), o + Vector2(285, foot), o + Vector2(33, foot + 4)]), FightLook.PAPER, 1.0, 3.0)
	for i in 20:
		c.draw_line(o + Vector2(44 + 12 * i, 206), o + Vector2(44 + 12 * i, foot - 3), Color(FightLook.CORP, 0.14), 1.0)
	for i in int((foot - 210.0) / 12.0):
		c.draw_line(o + Vector2(36, 210 + 12 * i), o + Vector2(280, 208 + 12 * i), Color(FightLook.CORP, 0.14), 1.0)
	for i in helpers.size():
		c.draw_circle(o + Vector2(39, 240 + 56 * i), 3.5, FightLook.INK)
	for at: Array in [[Vector2(100, 200), -0.08], [Vector2(222, 201), 0.05]]:
		c.draw_set_transform(o + at[0], at[1])
		c.draw_rect(Rect2(-25, -8, 50, 16), Color(FightLook.TAPE, 0.85))
	c.draw_set_transform(o + Vector2(116, 224), -0.02)
	c.draw_rect(Rect2(-72, -14, 146, 28), Color(FightLook.TAPE, 0.9))
	FightParts.text(c, Vector2.ZERO, "BENCH ASSIST", 19, FightLook.INK, Color.TRANSPARENT, FightParts.marker())
	c.draw_set_transform(Vector2.ZERO)
	var y := 246.0
	for h: Dictionary in helpers:
		var free := int(h["uses_left"]) > 0 and int(h["rests"]) == 0
		var row := Rect2(o + Vector2(48, y), Vector2(216, 34))
		c.draw_rect(row.grow_individual(-2, -2, 2, 4), Color(0, 0, 0, 0.35))
		c.draw_rect(row.grow(1.5), FightLook.WHITE)
		c.draw_rect(row, FightLook.OURS if free else FightLook.DEAD)
		c.draw_circle(row.position + Vector2(19, 17), 12.0, FightLook.INK)
		FightParts.text(c, row.position + Vector2(19, 16), String(h["cls"]).left(1), 15, FightLook.OURS if free else FightLook.DEAD)
		_say(c, FightParts.bold(), row.position + Vector2(38, 25), h["cls"], 20, FightLook.INK)
		for i in int(h["uses_left"]) if free else 0:
			c.draw_line(row.position + Vector2(180 + 6 * i, 10), row.position + Vector2(178 + 6 * i, 24), FightLook.INK, 2.4)
		y += 40.0


## Right: what we stole about it. `phase` 0 = no boss; else the phase it is in, of three.
static func document(c: CanvasItem, x: float, d: Dictionary, phase: int) -> void:
	var boss := phase > 0
	var tall := 404.0 if boss else 190.0
	var o := Vector2(940 + x, 178)
	c.draw_set_transform(o, 0.012)
	var ink := FightLook.DOC_INK
	c.draw_colored_polygon(PackedVector2Array([Vector2(5, 6), Vector2(336, 6), Vector2(336, tall - 16), Vector2(316, tall + 5), Vector2(5, tall + 5)]), Color(0, 0, 0, 0.5))
	c.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(331, 0), Vector2(331, tall - 22), Vector2(309, tall), Vector2(0, tall)]), FightLook.DOC)
	c.draw_colored_polygon(PackedVector2Array([Vector2(331, tall - 22), Vector2(309, tall), Vector2(312, tall - 20)]), FightLook.DOC.darkened(0.12))
	c.draw_arc(Vector2(19, 19), 10.0, 0, TAU, 24, ink, 2.0)
	c.draw_rect(Rect2(13, 16.5, 12, 5), FightLook.CORP)
	c.draw_rect(Rect2(16.5, 13, 5, 12), FightLook.CORP)
	_say(c, FightParts.plain(), Vector2(38, 21), "SOLACE", 19, ink)
	_say(c, FightParts.mono(), Vector2(38, 34), "RS-7A", 11, FightLook.DOC_GREY)
	var bx := 231.0
	for i in 34:
		var w := 1.0 + floorf(FightParts.jot(i * 1.9) * 3.0)
		if bx + w < 321.0:
			c.draw_rect(Rect2(bx, 10, w, 22), ink)
		bx += w + 1.0 + floorf(FightParts.jot(i * 5.1) * 2.0)
	for at: float in [146.0, 203.0]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(at - 26, 0), Vector2(at + 26, -2), Vector2(at + 25, 13), Vector2(at - 25, 16)]), Color(FightLook.TAPE, 0.95))
	c.draw_line(Vector2(8, 38), Vector2(322, 38), ink, 1.5)
	c.draw_line(Vector2(8, 41), Vector2(322, 41), ink, 1.0)
	var name: String = d["enemy"]
	_say(c, FightParts.plain(), Vector2(12, 69), name, 27 if name.length() < 13 else 21, ink)
	if boss:
		_phases(c, phase)
	c.draw_line(Vector2(8, 98 if boss else 82), Vector2(322, 98 if boss else 82), FightLook.DOC_GREY, 1.0)
	c.draw_multiline_string(FightParts.plain(), Vector2(12, 117 if boss else 106), d["rule"], HORIZONTAL_ALIGNMENT_LEFT, 308, 15 if boss else 18, 5, ink)
	if boss:
		_wheels(c)
		_lines(c)
	c.draw_set_transform(Vector2.ZERO)


## Its phases: the one it is in with our pen round it, those to come blacked out.
static func _phases(c: CanvasItem, phase: int) -> void:
	for i in 3:
		var box := Rect2(205 + 38 * i, 47, 28, 28)
		if i < phase:
			c.draw_rect(box, FightLook.DOC_INK if i == phase - 1 else FightLook.DOC_GREY)
			FightParts.text(c, box.get_center(), str(i + 1), 21, FightLook.DOC, Color.TRANSPARENT, FightParts.mono())
		else:
			bar(c, box.grow(1.5), i + 3.0)
	var ring := PackedVector2Array()
	for i in 21:
		ring.append(Vector2(219 + 38 * (phase - 1), 61) + Vector2.from_angle(TAU * i / 20.0 - 1.0) * (21.0 + i * 0.06))
	FightParts.pen(c, ring, FightLook.OURS, 3.4, 5.0, false)


## The turn of its barriers: now, then, after.
static func _wheels(c: CanvasItem) -> void:
	c.draw_line(Vector2(8, 192), Vector2(322, 192), FightLook.DOC_GREY, 1.0)
	for i in 3:
		var at := Vector2(54 + 108 * i, 236)
		FightParts.text(c, at + Vector2(0, -34), ["NOW", "THEN", "AFTER"][i], 14, FightLook.DOC_INK, Color.TRANSPARENT, FightParts.mono())
		c.draw_circle(at, 22.0, FightLook.WHITE)
		c.draw_arc(at, 22.0, 0, TAU, 32, FightLook.DOC_INK, 1.5)
		for k in 12:
			var out := Vector2.from_angle(TAU * k / 12.0)
			c.draw_line(at + out * 18.0, at + out * 22.0, FightLook.DOC_INK, 1.0)
		for side: float in [-1.0, 1.0]:
			c.draw_rect(Rect2(at + Vector2(side * 22.0 - 6.0, -3), Vector2(12, 6)), FightLook.CORP)
		var a := -2.0 + i * PI / 6.0 * 1.5
		for side: float in [0.0, PI]:
			if i == 0:
				c.draw_circle(at + Vector2.from_angle(a + side) * 11.0, 4.6, FightLook.DOC_INK)
			else:
				c.draw_arc(at + Vector2.from_angle(a + side) * 11.0, 4.2, 0, TAU, 14, FightLook.DOC_INK, 1.4)
		if i < 2:
			c.draw_line(at + Vector2(31, 0), at + Vector2(74, 0), FightLook.DOC_INK, 1.2)
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(79, 0), at + Vector2(72, -4), at + Vector2(72, 4)]), FightLook.DOC_INK)
	var ring := PackedVector2Array()
	for i in 21:
		ring.append(Vector2(54, 236) + Vector2.from_angle(TAU * i / 20.0) * 28.0)
	FightParts.pen(c, ring, FightLook.OURS, 3.4, 9.0, false)


static func _lines(c: CanvasItem) -> void:
	c.draw_line(Vector2(8, 272), Vector2(322, 272), FightLook.DOC_INK, 1.6)
	for i in BOSS_LINES.size():
		var y := 292.0 + 24.0 * i
		if BOSS_LINES[i] == "":
			bar(c, Rect2(38, y - 15, 236, 18), 7.0)
		else:
			_say(c, FightParts.mono(), Vector2(44, y), BOSS_LINES[i], 17, FightLook.DOC_INK)
			c.draw_rect(Rect2(14, y - 11, 13, 9), FightLook.CORP)
			c.draw_rect(Rect2(14, y - 11, 13, 9), FightLook.DOC_INK, false, 1.2)
			c.draw_polyline(PackedVector2Array([Vector2(290, y - 7), Vector2(293, y - 3), Vector2(299, y - 11)]), FightLook.DOC_INK, 2.0)
		c.draw_rect(Rect2(288, y - 13, 13, 13), FightLook.DOC_INK, false, 1.2)
		c.draw_line(Vector2(10, y + 7), Vector2(320, y + 7), Color(FightLook.DOC_GREY, 0.3), 1.0)


## A marker's black bar over what nobody shall read.
static func bar(c: CanvasItem, at: Rect2, seed: float) -> void:
	FightParts.torn(c, FightParts.quad(at), Color("#050507"), 1.3, seed, 6.0)


## Top right: what the pen's lines mean.
static func legend(c: CanvasItem, x: float) -> void:
	for i in 4:
		var y := 72.0 + 28.0 * i
		var ink: Color = [FightLook.OURS, FightLook.CORP, FightLook.PAPER, FightLook.OURS][i]
		var at := Vector2(1108 + x, y)
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(-9, -7), at + Vector2(0, -10), at + Vector2(9, -7), at + Vector2(0, 6)]), FightLook.CORP if i == 2 else ink)
		FightParts.pen_arrow(c, PackedVector2Array([at + Vector2(22, 1), at + Vector2(38, -3), at + Vector2(54, -3), at + Vector2(68, 1)]), ink, 2.6, i + 1.0)
		var word: String = ["we gain", "they gain", "hits", "helps"][i]
		_say(c, FightParts.plain(), at + Vector2(84, 5), word, 14, FightLook.MUTED)
