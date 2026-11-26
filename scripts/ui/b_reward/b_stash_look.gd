class_name BStashLook
extends RefCounted
## PTD1 ST2: the stash as a scene, not a notebook page. Looking down into an open cardboard box (flaps showing, the box a
## little angled) on a tiled floor, its front barely seen with big black printed "STASH" partly legible; inside, a pile of
## implants (randomly turned and stacked, seeded so the same offer piles the same way), a torn composition page leaning on
## the pile and a tilted first-aid kit. Plain drawn controls, no input; the stash screen lays its choices over them. Every
## texture is drawn here (no painted plate). View only.

## The floor tile (px), its grout and its two greys, the shade's falloff toward the corners.
const TILE := 96.0
const GROUT := 3.0
const FLOOR_A := Palette.DESK_METAL
const FLOOR_B := Palette.DESK_DARK  # the grout side
const FLOOR_GROUT := Palette.SHADOW
const FLOOR_SCUFFS := 26
const FLOOR_VIGNETTE := 0.45
const FLOOR_VIGNETTE_FROM := 0.45
## The box: the mouth (the dark inside, in the box's local px), the rim, the flaps' reach, the front panel's height, the
## tilt of the whole box (degrees) and the inside's colour.
const BOX_SIZE := Vector2(640.0, 470.0)
const MOUTH := Rect2(Vector2(110.0, 130.0), Vector2(430.0, 230.0))
const RIM := 12.0
const FLAP_BACK := 78.0
const FLAP_SIDE := 84.0
const FLAP_SKEW := 22.0
const FRONT_H := 74.0
const BOX_TILT := -2.5
const INSIDE := Palette.END_DESK
## The printed word on the front: its px, the share of its height that hangs below the panel (cut off, so it is only partly
## legible) and its ink alpha (worn print).
const PRINT_PX := 104
const PRINT_CUT := 0.46
const PRINT_ALPHA := 0.92
## The pile: how many loose implants, their box (px), how far they spread over the mouth (shares of it), the darkening per
## depth, and the seed's salt.
const PILE_COUNT := 15
const PILE_CHIP := 58.0
const PILE_SPREAD := Vector2(0.5, 0.36)
const PILE_DARKEN := 0.12
const PILE_SALT := 7919
const PILE_RARITIES: Array[String] = ["common", "common", "uncommon", "rare"]
## The torn page: the ragged edge's tooth step and depth (px), the rule step, the margin line's x, its lean (degrees).
const TEAR_STEP := 9.0
const TEAR_DEPTH := 5.0
const RULE_STEP := 22.0
const MARGIN_X := 20.0
const PAGE_LEAN := 9.0
## The medkit: its handle height and the cross's arm width (shares of the case), its tilt (degrees).
const KIT_HANDLE := 0.16
const KIT_ARM := 0.2
const KIT_TILT := -11.0
## The hover words' size (DefaceLook pencil step) and the loop's radius (shares of the option's rect).
const HOVER_STEP := 26
const HOVER_LOOP := Vector2(0.62, 0.62)


## The tiled floor of `size`: two greys in a checker, grout lines, seeded scuffs, a vignette toward the corners.
static func floor_tile(p_size: Vector2) -> Control:
	var c := Control.new()
	c.name = "StashFloor"
	c.size = p_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, FLOOR_VIGNETTE_FROM, 1.0])
	g.colors = PackedColorArray([Color(Palette.SHADOW, 0.0), Color(Palette.SHADOW, 0.0), Color(Palette.SHADOW, FLOOR_VIGNETTE)])
	var tex := GradientTexture2D.new()  # made once: a texture made per draw leaks
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	c.draw.connect(func() -> void:
		var size: Vector2 = c.size
		var cols: int = ceili(size.x / TILE)
		var rows: int = ceili(size.y / TILE)
		for iy in rows:
			for ix in cols:
				c.draw_rect(Rect2(Vector2(ix, iy) * TILE, Vector2.ONE * TILE), FLOOR_A.lightened(0.1) if (ix + iy) % 2 == 0 else FLOOR_A.darkened(0.08))
		for ix in cols + 1:
			c.draw_line(Vector2(ix * TILE, 0), Vector2(ix * TILE, size.y), FLOOR_GROUT, GROUT)
		for iy in rows + 1:
			c.draw_line(Vector2(0, iy * TILE), Vector2(size.x, iy * TILE), FLOOR_GROUT, GROUT)
		for i in FLOOR_SCUFFS:
			var h: int = absi(("scuff%d" % i).hash())
			var at := Vector2(float(h % 1000) / 1000.0 * size.x, float((h >> 10) % 1000) / 1000.0 * size.y)
			var ln: float = 14.0 + float((h >> 20) % 30)
			var ang: float = float((h >> 4) % 628) / 100.0
			c.draw_line(at, at + Vector2.from_angle(ang) * ln, Color(Palette.INK, 0.22), 1.5)
		c.draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false))
	c.resized.connect(c.queue_redraw)
	return c


## The open box (BOX_SIZE, turned BOX_TILT about its centre): the shadow on the floor, the dark inside with its inner shade,
## the four flaps folded out over the rim (the back one up, the sides out, the front down), the front panel under the mouth
## with the printed word. The pile, the page and the kit are children the screen lays in the box's local px.
static func box(word: String = "STASH") -> Control:
	var c := Control.new()
	c.name = "StashBox"
	c.size = BOX_SIZE
	c.pivot_offset = BOX_SIZE * 0.5
	c.rotation = deg_to_rad(BOX_TILT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var light: Color = Palette.KRAFT.lightened(0.1)
		var shade: Color = Palette.KRAFT.darkened(0.18)
		var fib: Color = Palette.KRAFT_FIBRE
		var m: Rect2 = MOUTH
		var rim: Rect2 = m.grow(RIM)
		# the shadow on the floor
		for k in 5:
			c.draw_rect(Rect2(rim.position + Vector2(-FLAP_SIDE + 6.0 * k, 4.0 + 5.0 * k), rim.size + Vector2(FLAP_SIDE * 2.0 + 18.0 - 12.0 * k, FRONT_H + 14.0 - 6.0 * k)),
				Color(Palette.SHADOW, 0.1))
		# the back flap (up and out), then the side flaps (out and slightly down), behind the rim
		var tl: Vector2 = rim.position
		var tr_: Vector2 = Vector2(rim.end.x, rim.position.y)
		var bl: Vector2 = Vector2(rim.position.x, rim.end.y)
		var br: Vector2 = rim.end
		var back := PackedVector2Array([tl, tr_, tr_ + Vector2(FLAP_SKEW, -FLAP_BACK), tl + Vector2(-FLAP_SKEW, -FLAP_BACK)])
		var left := PackedVector2Array([tl, bl, bl + Vector2(-FLAP_SIDE, FLAP_SKEW), tl + Vector2(-FLAP_SIDE, -FLAP_SKEW * 1.4)])
		var right := PackedVector2Array([tr_, br, br + Vector2(FLAP_SIDE, FLAP_SKEW), tr_ + Vector2(FLAP_SIDE, -FLAP_SKEW * 1.4)])
		for p in [[back, shade], [left, shade.lightened(0.05)], [right, light]]:
			var poly: PackedVector2Array = p[0]
			c.draw_colored_polygon(poly, p[1])
			c.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), fib, 2.0)
		# the rim and the dark inside with an inner shade at its edges
		c.draw_rect(rim, light)
		c.draw_rect(rim, fib, false, 3.0)
		c.draw_rect(m, INSIDE)
		for k in 6:
			c.draw_rect(m.grow(-float(k) * 6.0), Color(Palette.SHADOW, 0.1), false, 6.0)
		# the front: the flap folded down over the face, then its printed word, cut by the foot so it is only partly legible
		var fl := PackedVector2Array([bl + Vector2(0, 0), br, br + Vector2(FLAP_SKEW, FRONT_H), bl + Vector2(-FLAP_SKEW, FRONT_H)])
		c.draw_colored_polygon(fl, Palette.KRAFT)
		c.draw_polyline(PackedVector2Array([fl[0], fl[1], fl[2], fl[3], fl[0]]), fib, 2.5)
		for i in 5:
			var y: float = bl.y + 8.0 + float(i) * 13.0
			c.draw_line(Vector2(bl.x + 6, y), Vector2(br.x - 6, y), Color(fib, 0.18), 1.0))
	if word == "":
		return c  # no printed word (the mainframe's parts box)
	var front := Control.new()
	front.name = "FrontPrint"
	front.clip_contents = true
	var rim_bl: Vector2 = MOUTH.position + Vector2(0, MOUTH.size.y + RIM)
	front.position = rim_bl + Vector2(-FLAP_SKEW * 0.5, 0.0)
	front.size = Vector2(MOUTH.size.x + RIM * 2.0 + FLAP_SKEW, FRONT_H)
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.draw.connect(func() -> void:
		var font: Font = Palette.display()
		var text: String = TranslationServer.translate(word)
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PRINT_PX).x
		var base: float = front.size.y + float(PRINT_PX) * PRINT_CUT * 0.5
		front.draw_string(font, Vector2((front.size.x - w) * 0.5, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, PRINT_PX,
			Color(Palette.INK, PRINT_ALPHA)))
	c.add_child(front)
	return c


## The loose implants of the pile: `count` chips of PILE_CHIP px, hash-placed over `mouth` (box-local px), each turned a
## random way, drawn deepest first so higher ones overlap; the letters come from `letters` (the content's builds), the
## rarity tick is not drawn. `key` seeds it (the same offer piles the same way). A child of the box.
static func pile(mouth: Rect2, key: String, letters: PackedStringArray) -> Control:
	var c := Control.new()
	c.name = "ChipPile"
	c.position = mouth.position
	c.size = mouth.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spots: Array[Dictionary] = []
	for i in PILE_COUNT:
		var h: int = absi(("%s|%d|%d" % [key, i, PILE_SALT]).hash())
		var fx: float = float(h % 1000) / 1000.0 - 0.5
		var fy: float = float((h >> 10) % 1000) / 1000.0 - 0.5
		spots.append({"at": mouth.size * 0.5 + Vector2(fx * mouth.size.x * PILE_SPREAD.x * 2.0, fy * mouth.size.y * PILE_SPREAD.y * 2.0),
			"turn": float((h >> 20) % 628) / 100.0, "letter": letters[(h >> 5) % maxi(1, letters.size())] if not letters.is_empty() else "I"})
	spots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["at"] as Vector2).y < (b["at"] as Vector2).y)
	c.draw.connect(func() -> void:
		for i in spots.size():
			var s: Dictionary = spots[i]
			var k: float = 1.0 - PILE_DARKEN * float(spots.size() - 1 - i) / float(maxi(1, spots.size() - 1)) * 3.0
			c.draw_set_transform(s["at"], float(s["turn"]), Vector2.ONE)
			BShopLook.draw_die(c, Rect2(Vector2.ONE * -PILE_CHIP * 0.5, Vector2.ONE * PILE_CHIP), String(s["letter"]), false,
				Color(k, k, k, 1.0))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	return c


## A torn-out notebook page of `size`: ragged top and bottom, blue rules, a pink margin line, ink holes down the left.
static func torn_page(size: Vector2, seed: int) -> Control:
	var c := Control.new()
	c.name = "TornPage"
	c.size = size
	c.pivot_offset = size * 0.5
	c.rotation = deg_to_rad(PAGE_LEAN)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var top := PackedVector2Array()
		var bot := PackedVector2Array()
		var x: float = 0.0
		var i: int = 0
		while x <= size.x + TEAR_STEP:
			var xx: float = minf(x, size.x)
			top.append(Vector2(xx, TEAR_DEPTH * (0.5 + 0.5 * sin(float(i * 2 + seed) * 1.7))))
			bot.append(Vector2(xx, size.y - TEAR_DEPTH * (0.5 + 0.5 * sin(float(i * 3 + seed) * 2.3))))
			x += TEAR_STEP
			i += 1
		bot.reverse()
		var poly := PackedVector2Array()
		poly.append_array(top)
		poly.append_array(bot)
		c.draw_colored_polygon(PackedVector2Array(Array(poly).map(func(p: Vector2) -> Vector2: return p + Vector2(3, 4))),
			Color(Palette.SHADOW, 0.35))
		c.draw_colored_polygon(poly, Palette.PAPER)
		var y: float = TEAR_DEPTH * 2.0 + RULE_STEP
		while y < size.y - TEAR_DEPTH * 2.0:
			c.draw_line(Vector2(2, y), Vector2(size.x - 2, y), Color(Palette.NET_BG_INNER, 0.3), 1.0)
			y += RULE_STEP
		c.draw_line(Vector2(MARGIN_X, 0), Vector2(MARGIN_X, size.y), Color(Palette.CELL_PINK, 0.45), 1.5))
	return c


## A first-aid kit of `size`, tilted KIT_TILT: a pale case with a handle and a pink cross (red is the Rebel Cell's).
static func medkit(size: Vector2) -> Control:
	var c := Control.new()
	c.name = "Medkit"
	c.size = size
	c.pivot_offset = size * 0.5
	c.rotation = deg_to_rad(KIT_TILT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var hh: float = size.y * KIT_HANDLE
		var case := Rect2(Vector2(0, hh), Vector2(size.x, size.y - hh))
		c.draw_rect(Rect2(case.position + Vector2(4, 5), case.size), Color(Palette.SHADOW, 0.4))
		c.draw_rect(Rect2(Vector2(size.x * 0.3, 0), Vector2(size.x * 0.4, hh + 2.0)), Palette.INK, false, 4.0)
		c.draw_rect(case, Palette.PAPER_ALT)
		c.draw_rect(case, Palette.INK, false, 2.5)
		var mid: Vector2 = case.get_center()
		var arm: float = minf(case.size.x, case.size.y) * KIT_ARM
		var len: float = minf(case.size.x, case.size.y) * 0.62
		c.draw_rect(Rect2(mid - Vector2(arm * 0.5, len * 0.5), Vector2(arm, len)), Palette.CELL_PINK)
		c.draw_rect(Rect2(mid - Vector2(len * 0.5, arm * 0.5), Vector2(len, arm)), Palette.CELL_PINK)
		c.draw_rect(case.grow(-6.0), Color(Palette.INK, 0.15), false, 1.0))
	return c


## Hover on `host` (an option's control): a grease-pen loop round it and `words` over it in grease pen; the node comes off
## on unhover (`unhover`). `host` keeps one at a time.
static func hover(host: Control, words: PackedStringArray) -> void:
	unhover(host)
	var n := Control.new()
	n.name = "HoverPen"
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.z_index = 2
	host.add_child(n)
	var pen: PencilSet = PencilSet.under(n)
	pen.begin()
	var mid: Vector2 = host.size * 0.5
	pen.circle("loop", mid, host.size * 0.5 * HOVER_LOOP.x * 1.5, GreasePencilMark.Ink.PEN, absi(host.name.hash()) % 97 + 1)
	for i in words.size():
		pen.word("w%d" % i, words[i], Vector2(mid.x, -float(HOVER_STEP) * 0.9 + float(i) * float(HOVER_STEP) * 1.25), HOVER_STEP,
			GreasePencilMark.Ink.PEN, 1.0, PencilSet.AUTO, 0.0, -0.03)
	pen.end()


## Takes the hover pen off `host`.
static func unhover(host: Control) -> void:
	var old: Node = host.get_node_or_null("HoverPen")
	if old != null:
		host.remove_child(old)
		old.free()
