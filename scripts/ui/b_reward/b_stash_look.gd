class_name BStashLook
extends RefCounted
## PTR1 ST1: the stash as paper props. A cardboard box seen from above (kraft rim, four folded-back flaps, a dark inside),
## a torn notebook page, a medkit, and the loose chips piled under the offered one. Plain drawn controls, no input; the
## stash screen lays its choices over them. View only.

## The box: the rim's width, the flaps' depth (px) and their tilt (px the flap's far edge is pushed out of true), the
## inside's darkening.
const RIM := 16.0
const FLAP := 22.0
const FLAP_SKEW := 10.0
const INSIDE_DARKEN := 0.04
## The torn page: the ragged edge's tooth step and depth (px), the rule step, the margin line's x.
const TEAR_STEP := 9.0
const TEAR_DEPTH := 5.0
const RULE_STEP := 22.0
const MARGIN_X := 20.0
## The medkit: its handle height and the cross's arm width (shares of the case).
const KIT_HANDLE := 0.16
const KIT_ARM := 0.2
## The pile: how far each loose chip is moved and turned from the one above it (px, degrees).
const PILE_STEP := Vector2(7.0, 6.0)
const PILE_TURN := 9.0


## The cardboard box of `size`: the outer kraft, four flaps folded out over the rim, the dark inside.
static func box(size: Vector2) -> Control:
	var c := Control.new()
	c.name = "StashBox"
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var outer := Rect2(Vector2.ZERO, size)
		c.draw_rect(Rect2(outer.position + Vector2(5, 7), outer.size), Color(Palette.SHADOW, 0.35))
		c.draw_rect(outer, Palette.KRAFT)
		var inner: Rect2 = outer.grow(-RIM)
		c.draw_rect(inner, Palette.KRAFT.darkened(INSIDE_DARKEN))
		c.draw_rect(inner, Color(Palette.INK, 0.5), false, 2.0)
		# flaps: a lighter trapezoid on each edge folded out over the rim
		var light: Color = Palette.KRAFT.lightened(0.12)
		var fib: Color = Palette.KRAFT_FIBRE
		var a: Vector2 = outer.position
		var b := Vector2(outer.end.x, outer.position.y)
		var d := Vector2(outer.position.x, outer.end.y)
		var e: Vector2 = outer.end
		for poly in [
			PackedVector2Array([a, b, b + Vector2(-FLAP, FLAP + FLAP_SKEW), a + Vector2(FLAP, FLAP)]),
			PackedVector2Array([d, e, e + Vector2(-FLAP, -FLAP), d + Vector2(FLAP, -FLAP - FLAP_SKEW)]),
			PackedVector2Array([a, d, d + Vector2(FLAP, -FLAP), a + Vector2(FLAP, FLAP)]),
			PackedVector2Array([b, e, e + Vector2(-FLAP, -FLAP), b + Vector2(-FLAP, FLAP)])]:
			c.draw_colored_polygon(poly, light)
			c.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), fib, 2.0)
		c.draw_rect(outer, fib, false, 3.0))
	return c


## A torn-out notebook page of `size`: ragged top and bottom, blue rules, a pink margin line, ink holes down the left.
static func torn_page(size: Vector2, seed: int) -> Control:
	var c := Control.new()
	c.name = "TornPage"
	c.size = size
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
			Color(Palette.SHADOW, 0.3))
		c.draw_colored_polygon(poly, Palette.PAPER)
		var y: float = TEAR_DEPTH * 2.0 + RULE_STEP
		while y < size.y - TEAR_DEPTH * 2.0:
			c.draw_line(Vector2(2, y), Vector2(size.x - 2, y), Color(Palette.NET_BG_INNER, 0.3), 1.0)
			y += RULE_STEP
		c.draw_line(Vector2(MARGIN_X, 0), Vector2(MARGIN_X, size.y), Color(Palette.CELL_PINK, 0.45), 1.5))
	return c


## A medkit of `size`: a pale case with a handle and a pink cross (red is the Rebel Cell's).
static func medkit(size: Vector2) -> Control:
	var c := Control.new()
	c.name = "Medkit"
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var hh: float = size.y * KIT_HANDLE
		var case := Rect2(Vector2(0, hh), Vector2(size.x, size.y - hh))
		c.draw_rect(Rect2(case.position + Vector2(4, 5), case.size), Color(Palette.SHADOW, 0.35))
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


## The loose chips under the offered one: `count` firmware dice of `chip` px, each moved and turned a little more than the
## one above, centred in `size`. The offered chip is the screen's own control on top of them.
static func pile(size: Vector2, chip: float, count: int) -> Control:
	var c := Control.new()
	c.name = "ChipPile"
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var home: Vector2 = size * 0.5
		for i in range(count, 0, -1):
			var turn: float = deg_to_rad(PILE_TURN * float(i) * (1.0 if i % 2 == 0 else -1.0))
			c.draw_set_transform(home + PILE_STEP * float(i), turn, Vector2.ONE)
			BShopLook.draw_die(c, Rect2(Vector2.ONE * -chip * 0.5, Vector2.ONE * chip), "", false, Color(Palette.INK, 0.18))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	return c
