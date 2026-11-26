class_name NbCircuitNode
extends Control
## NB1.4: a chip-shaped talent node (ref 6): a rounded chip body in a flat colour with an inked outline,
## pins on its sides that traces plug into, and the node's label in the middle. The label text comes from
## the caller (through TextDb). Tone: CYAN (core nodes), PINK (branch nodes), GREY (locked / unknown).
## Slot API: `NbCircuitNode.new(text, tone, size)`; `pin_points(edge, n)` gives the local points a
## `NbTrace` route should start or end at; `text_rect()` is the label area. View only.

enum Tone { CYAN, PINK, GREY }
enum Edge { LEFT, RIGHT, TOP, BOTTOM }

const FILLS: Array[Color] = [NbPalette.H_5CE1FF, NbPalette.H_FF6BC4, NbPalette.H_B9BAC4]
const PIN_COLOR := NbPalette.H_2B2733
const INK := NbPalette.H_14101C
const PIN_LEN := 9.0
const PIN_W := 4.0

var text: String = "":
	set(v):
		text = v
		queue_redraw()
var tone: Tone = Tone.CYAN:
	set(v):
		tone = v
		queue_redraw()
var pins_per_side: int = 3:
	set(v):
		pins_per_side = maxi(v, 0)
		queue_redraw()
const LABEL_PX := 16
var font_size: int = LABEL_PX


func _init(p_text: String = "", p_tone: Tone = Tone.CYAN, p_size: Vector2 = Vector2(150.0, 44.0)) -> void:
	name = "NbCircuitNode"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = p_size
	custom_minimum_size = p_size
	text = p_text
	tone = p_tone


## The chip body (inside the pins), local px.
func body_rect() -> Rect2:
	return Rect2(Vector2(PIN_LEN, PIN_LEN), size - Vector2(PIN_LEN, PIN_LEN) * 2.0)


## The label area (local px).
func text_rect() -> Rect2:
	return body_rect().grow(-4.0)


## `n` pin tips (local px) along a side, evenly spread: where a trace attaches.
func pin_points(side: Edge, n: int) -> PackedVector2Array:
	var b := body_rect()
	var out := PackedVector2Array()
	for i in n:
		var t: float = (float(i) + 0.5) / float(maxi(n, 1))
		match side:
			Edge.LEFT:
				out.append(Vector2(0.0, b.position.y + b.size.y * t))
			Edge.RIGHT:
				out.append(Vector2(size.x, b.position.y + b.size.y * t))
			Edge.TOP:
				out.append(Vector2(b.position.x + b.size.x * t, 0.0))
			_:
				out.append(Vector2(b.position.x + b.size.x * t, size.y))
	return out


func _draw() -> void:
	var b := body_rect()
	for edge in [Edge.LEFT, Edge.RIGHT, Edge.TOP, Edge.BOTTOM]:
		for p in pin_points(edge, pins_per_side):
			var tip: Vector2 = p
			var root: Vector2 = tip
			match edge:
				Edge.LEFT:
					root = Vector2(b.position.x + 1.0, p.y)
				Edge.RIGHT:
					root = Vector2(b.end.x - 1.0, p.y)
				Edge.TOP:
					root = Vector2(p.x, b.position.y + 1.0)
				_:
					root = Vector2(p.x, b.end.y - 1.0)
			draw_line(tip, root, INK, PIN_W + 2.0)
			draw_line(tip, root, PIN_COLOR, PIN_W)
			draw_circle(tip, PIN_W * 0.7, NbPalette.H_D9B35A)
	draw_rect(Rect2(b.position + Vector2(2.0, 3.0), b.size), NbPalette.N_0_0_0_0p3)
	draw_rect(b, FILLS[tone])
	draw_rect(b, INK, false, 2.5)
	# the index dot and a sheen line
	draw_circle(b.position + Vector2(6.0, 6.0), 2.0, Color(INK, 0.7))
	draw_line(b.position + Vector2(10.0, 3.0), b.position + Vector2(b.size.x * 0.6, 3.0), NbPalette.N_1_1_1_0p45, 1.5)
	if text != "":
		var f := Palette.mono()
		var tr := text_rect()
		var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(f, Vector2(tr.position.x + maxf(0.0, (tr.size.x - w) * 0.5), tr.position.y + tr.size.y * 0.5 + font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, tr.size.x, font_size, INK)
