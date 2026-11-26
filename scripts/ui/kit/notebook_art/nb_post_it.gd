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
var font_size: int = NOTE_PX


func _init(p_colour: Colour = Colour.YELLOW, p_size: Vector2 = Vector2(150.0, 150.0)) -> void:
	name = "NbPostIt"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = p_size
	custom_minimum_size = p_size
	colour = p_colour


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
		var lines: Array = text.split("\n")
		var ly: float = r.position.y + float(font_size)
		for l in lines:
			draw_string(f, Vector2(r.position.x, ly), String(l), HORIZONTAL_ALIGNMENT_LEFT, r.size.x, font_size, text_color)
			ly += float(font_size) * 1.15


func _shape(by: Vector2, curl: float) -> PackedVector2Array:
	return PackedVector2Array([
		by, Vector2(size.x, 0.0) + by, Vector2(size.x, size.y - curl) + by,
		Vector2(size.x - curl, size.y) + by, Vector2(0.0, size.y) + by,
	])
