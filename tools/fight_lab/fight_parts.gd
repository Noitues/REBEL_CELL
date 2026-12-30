class_name FightParts
extends RefCounted
## The strokes the fight is drawn with, as on its plates: stencil numbers, grease pen, torn paper, stickers, needles, cards, SEND IT.
## No state, no time and no rule in here: each function draws what it is told on the canvas it is given.

const CAP := 0.86 ## Anton: height of a capital in ems
const CARDS := "res://tools/fight_lab/look/card_%s.png" ## cut out of plate fight_wedges_cards_close.jpg
## Where the stencil's bridges cross a letter, in its own box: x, y, width, height.
const BRIDGES := {
	"0": [Rect2(0.43, 0.0, 0.14, 0.2), Rect2(0.43, 0.8, 0.14, 0.2)], "2": [Rect2(0.43, 0.0, 0.14, 0.2)], "3": [Rect2(0.43, 0.0, 0.14, 0.2), Rect2(0.43, 0.8, 0.14, 0.2)],
	"4": [Rect2(0.56, 0.62, 0.12, 0.2)], "5": [Rect2(0.43, 0.8, 0.14, 0.2)], "6": [Rect2(0.43, 0.0, 0.14, 0.2), Rect2(0.43, 0.8, 0.14, 0.2)],
	"8": [Rect2(0.43, 0.0, 0.14, 0.24), Rect2(0.43, 0.76, 0.14, 0.24)], "9": [Rect2(0.43, 0.0, 0.14, 0.2), Rect2(0.43, 0.8, 0.14, 0.2)],
	"S": [Rect2(0.43, 0.0, 0.13, 0.22), Rect2(0.43, 0.78, 0.13, 0.22)], "E": [Rect2(0.43, 0.0, 0.07, 1.0)], "N": [Rect2(0.345, 0.0, 0.05, 0.4), Rect2(0.6, 0.6, 0.05, 0.4)],
	"D": [Rect2(0.43, 0.0, 0.11, 0.22), Rect2(0.43, 0.78, 0.11, 0.22)], "T": [Rect2(0.0, 0.165, 1.0, 0.05)], "O": [Rect2(0.43, 0.0, 0.14, 0.2), Rect2(0.43, 0.8, 0.14, 0.2)],
	"U": [Rect2(0.43, 0.8, 0.14, 0.2)], "R": [Rect2(0.42, 0.0, 0.1, 0.6)],
}

static var _faces: Dictionary = {}
static var _pictures: Dictionary = {} ## a canvas does not hold what it draws


static func bold() -> Font:
	return load(Palette.FONT_DISPLAY)


static func pen_font() -> Font:
	return _face(Palette.FONT_PENCIL)


## The body face as a copy without the distance field: the software renderer of the cloud machines draws that one as blocks.
static func plain() -> Font:
	return _face(Palette.FONT_BODY_MEDIUM)


static func marker() -> Font:
	return _face(Palette.FONT_HAND)


static func mono() -> Font:
	return _face(Palette.FONT_MONO)


static func _face(path: String) -> Font:
	if not _faces.has(path):
		var f := FontFile.new()
		f.data = FileAccess.get_file_as_bytes(path)
		_faces[path] = f
	return _faces[path]


## A steady number 0..1 for the `n`th of something.
static func jot(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


## A text in the middle of `at`.
static func text(c: CanvasItem, at: Vector2, s: String, size: int, ink: Color, rim: Color = Color.TRANSPARENT, font: Font = null, rim_px: int = -1) -> void:
	var f := font if font != null else bold()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at + Vector2(-w * 0.5, (f.get_ascent(size) - f.get_descent(size)) * 0.5)
	if rim.a > 0.0:
		c.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * 0.24) if rim_px < 0 else rim_px, rim)
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)


## Letters sprayed through a stencil: `under` shows in the bridges and is the rim (none if `rimmed` is false).
static func stencil(c: CanvasItem, at: Vector2, s: String, size: int, ink: Color, under: Color, rimmed := true) -> void:
	var f := bold()
	var wide := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var cap := size * CAP
	var p := at + Vector2(-wide * 0.5, cap * 0.5)
	if rimmed:
		c.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(6, int(size * 0.24)), under)
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
	for i in s.length():
		var x := f.get_string_size(s.left(i), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var w := f.get_string_size(s.left(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x - x
		for b: Rect2 in BRIDGES.get(s[i], []):
			c.draw_rect(Rect2(p.x + x + b.position.x * w, p.y - cap + b.position.y * cap, b.size.x * w, b.size.y * cap).grow_individual(0, 1, 0, 1), under)


## A line of the grease pen on its dark ground: it wavers and has crumbs. `seed` keeps it still from frame to frame.
static func pen(c: CanvasItem, pts: PackedVector2Array, ink: Color, width: float, seed := 1.0, ground := true) -> void:
	var line := PackedVector2Array()
	for i in range(pts.size() - 1):
		var n := maxi(1, int(pts[i].distance_to(pts[i + 1]) / 9.0))
		for k in n:
			line.append(pts[i].lerp(pts[i + 1], float(k) / n))
	line.append(pts[-1])
	for i in line.size():
		line[i] += Vector2(jot(seed + i * 1.3) - 0.5, jot(seed * 2.0 + i * 1.7) - 0.5) * width * 0.34
	if line.size() < 2:
		return
	if ground:
		c.draw_polyline(line, Color(0, 0, 0, 0.6 * ink.a), width * 2.1)
	c.draw_polyline(line, ink, width, true)
	c.draw_circle(line[0], width * 0.5, ink)
	c.draw_circle(line[-1], width * 0.5, ink)
	for i in range(0, line.size() - 1, 2): # the paper's tooth
		c.draw_circle(line[i] + Vector2(jot(seed + i * 2.1) - 0.5, jot(seed + i * 3.3) - 0.5) * width * 0.9, width * 0.11, Color(0, 0, 0, 0.55 * ink.a))
		c.draw_circle(line[i] + Vector2(jot(seed + i * 4.1) - 0.5, jot(seed + i * 5.3) - 0.5) * width * 1.5, width * 0.13, ink)


static func pen_word(c: CanvasItem, at: Vector2, s: String, size: int, ink: Color, tilt := 0.0) -> void:
	c.draw_set_transform(at, tilt)
	text(c, Vector2.ZERO, s, size, ink, Color(0, 0, 0, 0.85 * ink.a), pen_font(), int(size * 0.34))
	c.draw_set_transform(Vector2.ZERO)


## An arrow of the pen along `pts`.
static func pen_arrow(c: CanvasItem, pts: PackedVector2Array, ink: Color, width: float, seed := 1.0) -> void:
	pen(c, pts, ink, width, seed)
	var tip := pts[-1]
	var back := (pts[maxi(0, pts.size() - 4)] - tip).normalized()
	for side: float in [-0.62, 0.62]:
		pen(c, PackedVector2Array([tip, tip + back.rotated(side) * width * 3.4]), ink, width, seed + side, false)


static func sector(mid: Vector2, a: float, r0: float, r1: float, half: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in range(9):
		pts.append(mid + Vector2.from_angle(a + deg_to_rad(lerpf(-half, half, k / 8.0))) * r1)
	for k in range(9):
		pts.append(mid + Vector2.from_angle(a + deg_to_rad(lerpf(half, -half, k / 8.0))) * r0)
	return pts


## A sheet with torn edges round the corners `quad`.
static func torn(c: CanvasItem, quad: PackedVector2Array, fill: Color, rough: float, seed := 1.0, step := 7.0) -> void:
	var pts := PackedVector2Array()
	for i in quad.size():
		var a := quad[i]
		var b := quad[(i + 1) % quad.size()]
		var n := maxi(1, int(a.distance_to(b) / step))
		var out := (b - a).normalized().orthogonal()
		for k in n:
			pts.append(a.lerp(b, float(k) / n) + (out * (jot(seed + i * 31.0 + k) - 0.5) * 2.0 * rough if k > 0 else Vector2.ZERO))
	c.draw_colored_polygon(pts, fill)


static func quad(at: Rect2) -> PackedVector2Array:
	return PackedVector2Array([at.position, Vector2(at.end.x, at.position.y), at.end, Vector2(at.position.x, at.end.y)])


## The signs on chips and papers, drawn into a box of 2 `r`: shield, sound off, biohazard, heart, bar.
static func mark(c: CanvasItem, what: String, at: Vector2, r: float, ink: Color) -> void:
	match what:
		"shield":
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-0.82, -0.95) * r, at + Vector2(0.82, -0.95) * r, at + Vector2(0.82, 0.1) * r, at + Vector2(0.45, 0.72) * r,
				at + Vector2(0, 1.0) * r, at + Vector2(-0.45, 0.72) * r, at + Vector2(-0.82, 0.1) * r]), ink)
		"mute":
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-1.0, -0.38) * r, at + Vector2(-0.6, -0.38) * r, at + Vector2(-0.05, -0.85) * r, at + Vector2(-0.05, 0.85) * r,
				at + Vector2(-0.6, 0.38) * r, at + Vector2(-1.0, 0.38) * r]), ink)
			c.draw_line(at + Vector2(0.28, -0.38) * r, at + Vector2(1.0, 0.38) * r, ink, r * 0.26)
			c.draw_line(at + Vector2(1.0, -0.38) * r, at + Vector2(0.28, 0.38) * r, ink, r * 0.26)
		"hazard":
			for i in 3:
				var out := Vector2.from_angle(-PI * 0.5 + TAU / 3.0 * i)
				c.draw_arc(at + out * r * 0.52, r * 0.42, out.angle() + 0.55, out.angle() + TAU - 0.55, 18, ink, r * 0.24)
			c.draw_arc(at, r * 0.36, 0, TAU, 18, ink, r * 0.12)
		"heart":
			var pts := PackedVector2Array()
			for i in 28:
				var t := TAU * i / 28.0
				pts.append(at + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * r / 16.0)
			c.draw_colored_polygon(pts, ink)
		_:
			c.draw_circle(at, r * 0.8, ink)
			c.draw_circle(at, r * 0.4, Color(0, 0, 0, 0.8))


## A small label on a wedge, in the hand of its owner: ours a sticker, theirs a print. `kind` is block or the status' name.
static func chip(c: CanvasItem, at: Vector2, kind: String, n: int, us: bool, tilt := 0.0, size := 1.0) -> void:
	var good := kind == "BLOCK" or kind == "THORNS"
	var box := Rect2(-43, -23, 86, 46)
	c.draw_set_transform(at, tilt, Vector2.ONE * size)
	var fill := FightLook.PLATE
	var edge := FightLook.CORP
	var ink := FightLook.WHITE
	var what := "shield" if kind == "BLOCK" else ("mute" if kind == "JAM" else ("hazard" if kind in ["VIRUS", "TOXIN", "CORRODE"] else "dot"))
	var sign := FightLook.CORP
	if not good:
		fill = FightLook.HARM_DARK if kind != "VIRUS" else (FightLook.INK if us else FightLook.VIRUS)
		edge = FightLook.HARM if us or kind != "VIRUS" else FightLook.VIRUS
		ink = Color("#FF8FA0") if kind != "VIRUS" else (FightLook.WHITE if us else FightLook.INK)
		sign = FightLook.CORP if kind == "JAM" else (Color("#FF8FA0") if kind != "VIRUS" else (FightLook.VIRUS if us else FightLook.INK))
	elif us:
		fill = FightLook.WHITE
		ink = FightLook.INK
	if us:
		c.draw_rect(box.grow(7.0), Color(0, 0, 0, 0.35))
		c.draw_rect(box.grow(4.0), FightLook.PAPER)
	c.draw_rect(box, fill)
	c.draw_rect(box.grow(-1.5), edge, false, 3.0)
	mark(c, what, Vector2(-19, 0), 15.0, sign)
	if us:
		stencil(c, Vector2(21, 0), str(n), 36, ink, fill, false)
	else:
		text(c, Vector2(21, -1), str(n), 38, ink, ink, mono(), 2)
	c.draw_set_transform(Vector2.ZERO)


## A sticker on the rim.
static func tag(c: CanvasItem, at: Vector2, card_name: String, tilt: float, us: bool) -> void:
	var s: String = FightLook.TAG_WORDS.get(card_name, card_name.left(3))
	c.draw_set_transform(at, tilt)
	if us:
		var w := bold().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x * 0.5 + 6.0
		c.draw_rect(Rect2(-w - 1, -10, w * 2.0 + 5, 25), Color(0, 0, 0, 0.5))
		torn(c, quad(Rect2(-w - 2, -12, w * 2.0 + 4, 24)), FightLook.PAPER, 0.8, 3.0)
		c.draw_rect(Rect2(-w, -10, w * 2.0, 20), FightLook.TAGS.get(card_name, FightLook.OURS))
		text(c, Vector2(0, -1), s, 15, FightLook.INK)
	else:
		c.draw_rect(Rect2(-17, -9, 34, 18), FightLook.PLATE)
		c.draw_rect(Rect2(-17, -9, 34, 18), FightLook.CORP, false, 1.0)
		text(c, Vector2.ZERO, s, 13, FightLook.CORP, Color.TRANSPARENT, mono())
	c.draw_set_transform(Vector2.ZERO)


## Cream tape with a word of ours on it.
static func tape(c: CanvasItem, at: Vector2, s: String, tilt: float, size: int, alpha: float) -> void:
	var w := bold().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5 + size * 0.5
	var h := size * 0.62
	c.draw_set_transform(at, tilt)
	torn(c, quad(Rect2(-w + 4, -h + 5, w * 2.0, h * 2.0)), Color(0, 0, 0, 0.45 * alpha), 2.0, 5.0)
	torn(c, quad(Rect2(-w, -h, w * 2.0, h * 2.0)), Color(FightLook.TAPE, alpha), 2.6, 5.0)
	stencil(c, Vector2.ZERO, s, size, Color(FightLook.INK, alpha), Color(FightLook.TAPE, alpha), false)
	c.draw_set_transform(Vector2.ZERO)


## Their stamp: a wedge of ours is lost.
static func stamp(c: CanvasItem, at: Vector2, k: float) -> void:
	var ink := Color(FightLook.HARM, k)
	c.draw_set_transform(at, 0.35, Vector2.ONE * lerpf(1.5, 1.0, k))
	c.draw_arc(Vector2.ZERO, 54.0, 0, TAU, 40, ink, 7.0)
	mark(c, "hazard", Vector2.ZERO, 38.0, ink)
	text(c, Vector2(0, 72), "LOST", 34, ink)
	c.draw_set_transform(Vector2.ZERO)


## A needle outside the ring, on the screen: paper, with its pin. `threat` 0..1: theirs lies under it.
static func needle(c: CanvasItem, tip: Vector2, inward: Vector2, threat: float, push: float) -> void:
	var o := inward.orthogonal()
	tip += inward * 8.0 * push
	var ink := FightLook.PAPER.lerp(FightLook.HARM, threat)
	c.draw_colored_polygon(PackedVector2Array([tip + inward * 3.0, tip - inward * 27.0 + o * 26.0, tip - inward * 27.0 - o * 26.0]), Color(0, 0, 0, 0.8))
	c.draw_colored_polygon(PackedVector2Array([tip, tip - inward * 24.0 + o * 21.0, tip - inward * 24.0 - o * 21.0]), ink)
	c.draw_circle(tip - inward * 15.0, 3.2, FightLook.INK)


## A card: its picture where the plates have one; the known stickers drawn; else the plates' own plain card with its name.
static func card(c: CanvasItem, at: Vector2, tilt: float, size: float, title: String, _lines: Array, cost: int, shade: float) -> void:
	c.draw_set_transform(at, tilt, Vector2.ONE * size)
	var path := CARDS % title.to_lower()
	var tint := Color(1, 1, 1).lerp(Color(0.35, 0.36, 0.38), shade)
	if ResourceLoader.exists(path):
		if not _pictures.has(path):
			_pictures[path] = load(path)
		c.draw_texture_rect(_pictures[path], Rect2(-70, -70, 140, 139), false, tint)
	elif title == "SPIKE":
		_corner(c, cost if cost > 0 else 1, true, tint)
		_burst(c, Vector2(0, -4), 58.0, 41.0, FightLook.PAPER * tint)
		_burst(c, Vector2(0, -4), 52.0, 36.0, FightLook.INK * tint)
		_burst(c, Vector2(0, -4), 47.0, 32.0, Color("#F5B62A") * tint)
		_dots(c, Vector2(0, -4), 30.0, Color("#D08A12") * tint)
		stencil(c, Vector2(-9, -5), "2", 36, FightLook.WHITE * tint, FightLook.INK * tint)
		c.draw_line(Vector2(8, 10), Vector2(27, -11), FightLook.INK * tint, 11.0)
		c.draw_line(Vector2(9, 9), Vector2(26, -10), FightLook.THEIRS[0] * tint, 6.0)
		c.draw_line(Vector2(8, 2), Vector2(17, 11), FightLook.INK * tint, 4.0)
		_title(c, title, Color("#D4F23A") * tint)
	elif title == "OVERCLOCK":
		_corner(c, cost if cost > 0 else 2, false, tint)
		for ring: Array in [[17.0, FightLook.PAPER], [13.0, FightLook.INK], [9.0, Color("#F08A24")]]:
			var pts := PackedVector2Array()
			for i in 41:
				pts.append(Vector2(0, -6) + Vector2.from_angle(TAU * i / 40.0) * Vector2(50, 34))
			c.draw_polyline(pts, (ring[1] as Color) * tint, ring[0])
		stencil(c, Vector2(0, -7), "×2", 40, FightLook.WHITE * tint, FightLook.INK * tint)
		_title(c, title, Color("#F08A24") * tint)
	else:
		c.draw_rect(Rect2(-49, -52, 98, 98), FightLook.OURS * tint)
		c.draw_rect(Rect2(-46, -49, 92, 92), FightLook.PLATE.lightened(0.05))
		text(c, Vector2(0, -2), title, 21 if title.length() < 8 else 17, FightLook.PAPER * tint)
		c.draw_circle(Vector2(34, -37), 12.0, FightLook.OURS * tint)
		text(c, Vector2(34, -38), str(maxi(cost, 1)), 16, FightLook.INK)
	c.draw_set_transform(Vector2.ZERO)


static func _burst(c: CanvasItem, at: Vector2, r1: float, r0: float, ink: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(at + Vector2.from_angle(-PI * 0.5 + TAU * i / 20.0) * (r1 if i % 2 == 0 else r0))
	c.draw_colored_polygon(pts, ink)


static func _dots(c: CanvasItem, at: Vector2, r: float, ink: Color) -> void:
	for y in range(-7, 8):
		for x in range(-7, 8):
			var p := Vector2(x * 5.0 + (2.5 if y % 2 != 0 else 0.0), y * 4.4)
			if p.length() < r:
				c.draw_circle(at + p, 1.1, ink)


static func _corner(c: CanvasItem, cost: int, now: bool, tint: Color) -> void:
	text(c, Vector2(-50, -53), str(cost), 28, Color("#3E63E0") * tint, FightLook.PAPER * tint)
	for i in (2 if now else 1):
		var at := Vector2(48, -58 + 11 * i)
		var v := PackedVector2Array([at + Vector2(-10, -4), at + Vector2(0, 5), at + Vector2(10, -4)]) if now else PackedVector2Array([at + Vector2(-5, -9), at + Vector2(5, 1), at + Vector2(-5, 11)])
		c.draw_polyline(v, FightLook.PAPER * tint, 11.0)
		c.draw_polyline(v, (Color("#C6F03A") if now else Color("#4B9BF0")) * tint, 6.0)


static func _title(c: CanvasItem, s: String, ink: Color) -> void:
	var size := 27 if s.length() < 7 else 20
	text(c, Vector2(0, 45), s, size, ink, FightLook.PAPER, null, 17)
	text(c, Vector2(0, 45), s, size, ink, FightLook.INK, null, 10)


## SEND IT, pushed in by `k`.
static func send(c: CanvasItem, at: Vector2, k: float, live: float) -> void:
	var s := Vector2.ONE * (1.0 - 0.08 * k)
	var tint := Color(1, 1, 1).lerp(Color(0.5, 0.48, 0.46), 1.0 - live)
	c.draw_set_transform(at, 0.0, s)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-114, -28), Vector2(116, -43), Vector2(125, 41), Vector2(-113, 57)]), Color(0, 0, 0, 0.5))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-118, -33), Vector2(109, -48), Vector2(118, 32), Vector2(-118, 48)]), FightLook.PAPER * tint)
	torn(c, PackedVector2Array([Vector2(-111, -27), Vector2(102, -41), Vector2(110, 26), Vector2(-111, 41)]), FightLook.OURS * tint, 1.7, 9.0, 4.0)
	c.draw_set_transform(at, -0.066, s)
	stencil(c, Vector2(-1, -2), "SEND IT", 54, FightLook.INK, FightLook.OURS * tint, false)
	c.draw_set_transform(Vector2.ZERO)
