class_name NbPostIt
extends Control
## NB1.3: a sticky note: five colours, a sticky strip shade at the top, a curled lower corner with a
## soft shadow, and a text slot. The text is set by the caller (already through TextDb) and drawn in
## the hand face. Slot API: `NbPostIt.new(colour, size)`; `text` / `text_color`; `text_rect()` is where
## the caller can lay its own Labels. View only.

enum Colour { YELLOW, PINK, GREEN, BLUE, ORANGE }

const COLOURS: Array[Color] = [
	NbPalette.H_F6EC8B, NbPalette.H_F5A6C0, NbPalette.H_A9E88F, NbPalette.H_93D2F0, NbPalette.H_F8B57A,
]
const INK := NbPalette.H_1F1C26
const CURL_K := 0.16

var colour: Colour = Colour.YELLOW:
	set(v):
		colour = v
		queue_redraw()
var text: String = "":
	set(v):
		text = v
		queue_redraw()
var text_color: Color = INK
const NOTE_PX := 20
## The smallest the text shrinks to when a long name has to fit.
const MIN_PX := 8
var font_size: int = NOTE_PX


func _init(p_colour: Colour = Colour.YELLOW, p_size: Vector2 = Vector2(150.0, 150.0)) -> void:
	name = "NbPostIt"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = p_size
	custom_minimum_size = p_size
	colour = p_colour


## NB1b.3: the largest font size (px, from `max_px` down to `min_px`) at which `text` wraps inside `w` x `h` px with no
## word cut and no line lost (no ellipsis, no clipping). `min_px` when even that does not fit.
static func fit_px(font: Font, text: String, w: float, h: float, max_px: int, min_px: int = MIN_PX) -> int:
	for px in range(max_px, min_px - 1, -1):
		if fits(font, text, w, h, px):
			return px
	return min_px


## True when `text` at `px` wraps (on word bounds) inside `w` x `h`: the widest word is no wider than `w`, the lines are
## no taller than `h`.
static func fits(font: Font, text: String, w: float, h: float, px: int) -> bool:
	for word in text.replace("
", " ").split(" ", false):
		if font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
			return false
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, px, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y <= h


## The note's face colour.
func face_color() -> Color:
	return COLOURS[colour]


## The area text should stay inside (local px).
func text_rect() -> Rect2:
	return Rect2(size.x * 0.1, size.y * 0.16, size.x * 0.8, size.y * 0.66)


func _draw() -> void:
	var c: Color = face_color()
	var curl: float = minf(size.x, size.y) * CURL_K
	# soft shadow, offset down-right
	draw_colored_polygon(_shape(Vector2(3.0, 4.0), curl), NbPalette.N_0_0_0_0p28)
	draw_colored_polygon(_shape(Vector2.ZERO, curl), c)
	# the sticky strip: a slightly darker band along the top
	draw_rect(Rect2(0.0, 0.0, size.x, size.y * 0.1), Color(c.darkened(0.06), 0.8))
	# the curled corner: a lighter triangle folded back, with its own shadow
	var a := Vector2(size.x - curl, size.y)
	var b := Vector2(size.x, size.y - curl)
	draw_colored_polygon(PackedVector2Array([a, b, a + Vector2(curl * 0.15, -curl * 0.15)]), NbPalette.N_0_0_0_0p18)
	draw_colored_polygon(PackedVector2Array([a, b, Vector2(size.x - curl * 0.1, size.y - curl * 0.1)]), c.lightened(0.28))
	if text != "":
		var r := text_rect()
		var f := Palette.hand()
		var px: int = fit_px(f, text, r.size.x, r.size.y, font_size)
		draw_multiline_string(f, Vector2(r.position.x, r.position.y + f.get_ascent(px)), text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, px, -1, text_color,
			TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)


func _shape(by: Vector2, curl: float) -> PackedVector2Array:
	return PackedVector2Array([
		by, Vector2(size.x, 0.0) + by, Vector2(size.x, size.y - curl) + by,
		Vector2(size.x - curl, size.y) + by, Vector2(0.0, size.y) + by,
	])
