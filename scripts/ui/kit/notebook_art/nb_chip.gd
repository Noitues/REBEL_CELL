class_name NbChip
extends Control
## NB1.4: implant chip art (ref 4): a square chip with pins on every side, drawn in code in four
## colourways (green board, blue board, magenta board, gold package), an inked outline like the book's
## doodles, a glassy die window and an index notch. Readable down to ~96 px: pin count follows the size.
## Slot API (the chip art swap of the implant pages): `NbChip.new(colourway, size)`; `colourway`
## (Colourway enum), `window_style` (Die enum), `pin_count()` per side. The caller sizes it
## (square) and rotates / tapes it. View only.

enum Colourway { GREEN, BLUE, MAGENTA, GOLD }
enum Die { GLASS, CORE, PLATE, DEVICE }

const BOARDS: Array[Color] = [NbPalette.H_2E7D5B, NbPalette.H_2A86B8, NbPalette.H_B8349A, NbPalette.H_8E6A2E]
const BOARD_DARK: Array[Color] = [NbPalette.H_16402F, NbPalette.H_154663, NbPalette.H_5E1A50, NbPalette.H_4A3715]
const TRACE: Array[Color] = [NbPalette.H_9CF0C0, NbPalette.H_9CE8FF, NbPalette.H_FFB0F0, NbPalette.H_FFE58A]
const PIN_METAL := NbPalette.H_D9B35A
const PIN_DARK := NbPalette.H_7A5F24
const INK := NbPalette.H_14101C
const PACKAGE := NbPalette.H_2A2830
## Share of the size: the body inset (pins live in it), the die window.
const BODY_INSET_K := 0.1
const WINDOW_K := 0.46

var colourway: Colourway = Colourway.GREEN:
	set(v):
		colourway = v
		queue_redraw()
var window_style: Die = Die.GLASS:
	set(v):
		window_style = v
		queue_redraw()
var chip_seed: int = 1:
	set(v):
		chip_seed = v
		queue_redraw()


func _init(p_colourway: Colourway = Colourway.GREEN, p_size: Vector2 = Vector2(120.0, 120.0)) -> void:
	name = "NbChip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = p_size
	custom_minimum_size = p_size
	colourway = p_colourway


## Pins per side for the current size (fewer pins when small so each stays readable).
func pin_count() -> int:
	return clampi(int(minf(size.x, size.y) / 20.0), 4, 12)


## The package rectangle (pins stick out of it), local px.
func body_rect() -> Rect2:
	var m: float = minf(size.x, size.y) * BODY_INSET_K
	return Rect2(m, m, size.x - m * 2.0, size.y - m * 2.0)


## The die window (local px).
func window_rect() -> Rect2:
	var b := body_rect()
	var w: float = minf(b.size.x, b.size.y) * WINDOW_K * 1.6
	return Rect2(b.get_center() - Vector2(w, w) * 0.5, Vector2(w, w))


func _draw() -> void:
	var u: float = minf(size.x, size.y) / 120.0
	var b := body_rect()
	var n: int = pin_count()
	var pin_len: float = minf(size.x, size.y) * BODY_INSET_K * 1.15
	var pin_w: float = maxf(3.0, minf(b.size.x, b.size.y) / float(n) * 0.5)
	# the soft drop shadow
	draw_rect(Rect2(b.position + Vector2(3.0, 5.0) * u, b.size), NbPalette.N_0_0_0_0p35)
	# pins first, so the body sits over their roots
	for i in n:
		var t: float = (float(i) + 0.5) / float(n)
		var x: float = b.position.x + b.size.x * t - pin_w * 0.5
		var y: float = b.position.y + b.size.y * t - pin_w * 0.5
		_pin(Rect2(x, b.position.y - pin_len, pin_w, pin_len + 2.0 * u), u)
		_pin(Rect2(x, b.end.y - 2.0 * u, pin_w, pin_len + 2.0 * u), u)
		_pin(Rect2(b.position.x - pin_len, y, pin_len + 2.0 * u, pin_w), u)
		_pin(Rect2(b.end.x - 2.0 * u, y, pin_len + 2.0 * u, pin_w), u)
	var board: Color = BOARDS[colourway]
	var dark: Color = BOARD_DARK[colourway]
	var pkg: Color = PACKAGE if colourway != Colourway.GOLD else BOARD_DARK[colourway]
	# the board plate, its etched traces, then the package
	draw_rect(b, board)
	_draw_traces(b, TRACE[colourway], u)
	var inner := b.grow(-b.size.x * 0.14)
	draw_rect(inner, pkg)
	draw_rect(inner, NbPalette.N_1_1_1_0p12, false, maxf(1.0, 1.5 * u))
	draw_rect(b, INK, false, maxf(2.0, 3.0 * u))
	draw_rect(inner, dark, false, maxf(1.0, 2.0 * u))
	# the index notch
	draw_circle(inner.position + Vector2(inner.size.x * 0.1, inner.size.x * 0.1), maxf(2.0, 4.0 * u), NbPalette.N_1_1_1_0p55)
	_draw_window(u)


func _pin(r: Rect2, u: float) -> void:
	draw_rect(r, PIN_METAL)
	draw_rect(r, INK, false, maxf(1.0, 1.2 * u))
	# a sheen on each pin
	var horizontal: bool = r.size.x > r.size.y
	if horizontal:
		draw_line(r.position + Vector2(1.0, r.size.y * 0.3), r.position + Vector2(r.size.x - 1.0, r.size.y * 0.3), NbPalette.N_1_1_1_0p4, 1.0)
	else:
		draw_line(r.position + Vector2(r.size.x * 0.3, 1.0), r.position + Vector2(r.size.x * 0.3, r.size.y - 1.0), NbPalette.N_1_1_1_0p4, 1.0)


func _draw_traces(b: Rect2, c: Color, u: float) -> void:
	# short etched runs from the corners toward the package
	for i in 6:
		var corner: int = i % 4
		var o := Vector2(b.position.x if corner % 2 == 0 else b.end.x, b.position.y if corner < 2 else b.end.y)
		var sx: float = 1.0 if corner % 2 == 0 else -1.0
		var sy: float = 1.0 if corner < 2 else -1.0
		var l: float = b.size.x * NbHash.range_f(chip_seed, i, 0.1, 0.22)
		var off: float = b.size.x * NbHash.range_f(chip_seed, 10 + i, 0.04, 0.12)
		var pts := PackedVector2Array([o + Vector2(sx * off, sy * 2.0), o + Vector2(sx * off, sy * l), o + Vector2(sx * (off + l * 0.5), sy * (l + l * 0.5))])
		draw_polyline(pts, Color(c, 0.75), maxf(1.0, 1.6 * u))
		draw_circle(pts[2], maxf(1.5, 2.2 * u), Color(c, 0.9))


func _draw_window(u: float) -> void:
	var w := window_rect()
	var c: Color = TRACE[colourway]
	match window_style:
		Die.CORE:  # a smaller dark die with a ring of tiny pads
			draw_rect(w, NbPalette.N_0p06_0p05_0p09_1p0)
			draw_rect(w.grow(-w.size.x * 0.28), BOARDS[colourway].darkened(0.2))
			draw_rect(w.grow(-w.size.x * 0.28), c, false, maxf(1.0, 1.5 * u))
			for i in 8:
				var t: float = (float(i) + 0.5) / 8.0
				draw_circle(Vector2(w.position.x + w.size.x * t, w.position.y + 2.5 * u), maxf(1.0, 1.4 * u), c)
				draw_circle(Vector2(w.position.x + w.size.x * t, w.end.y - 2.5 * u), maxf(1.0, 1.4 * u), c)
		Die.PLATE:  # a brushed plate
			draw_rect(w, NbPalette.H_B9B4A6)
			for i in 7:
				var y: float = w.position.y + w.size.y * (float(i) + 0.5) / 7.0
				draw_line(Vector2(w.position.x, y), Vector2(w.end.x, y), NbPalette.rgba(1, 1, 1, 0.22 if i % 2 == 0 else 0.07), 1.0)
		Die.DEVICE:  # a lens ring with a hot centre
			draw_rect(w, NbPalette.N_0p06_0p05_0p09_1p0)
			draw_circle(w.get_center(), w.size.x * 0.34, NbPalette.N_0p12_0p1_0p18_1p0)
			draw_circle(w.get_center(), w.size.x * 0.22, c)
			draw_circle(w.get_center() - Vector2(w.size.x * 0.06, w.size.x * 0.06), w.size.x * 0.07, NbPalette.N_1_1_1_0p8)
		_:  # glass: a dark pane with a diagonal gloss
			draw_rect(w, NbPalette.N_0p08_0p1_0p14_1p0)
			draw_colored_polygon(PackedVector2Array([w.position, w.position + Vector2(w.size.x * 0.7, 0.0), w.position + Vector2(0.0, w.size.y * 0.7)]), NbPalette.N_1_1_1_0p2)
			draw_line(w.position + Vector2(w.size.x * 0.1, w.size.y * 0.95), w.position + Vector2(w.size.x * 0.95, w.size.y * 0.1), NbPalette.N_1_1_1_0p1, maxf(2.0, w.size.x * 0.08))
	draw_rect(w, INK, false, maxf(1.5, 2.0 * u))
