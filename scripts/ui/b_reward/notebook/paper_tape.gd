class_name PaperTape
extends Control
## Reward r4: a strip of translucent paper tape over a card's edge: the tape's ink with torn (zigzag) ends and a faint
## crease light along it. Fills its own rect; its place, size and turn are the caller's. View only. Look: NotebookLook.

## The torn ends' tooth count per end, and the crease light's share down the strip.
const TEETH := 5
const CREASE_AT := 0.3

var look: NotebookLook = NotebookLook.shared()


func _init() -> void:
	name = "PaperTape"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var L := look
	var w: float = size.x
	var h: float = size.y
	var t: float = L.tape_teeth_px
	var pts := PackedVector2Array()
	for i in TEETH * 2 + 1:  # the right end, torn (top to foot)
		var y: float = h * float(i) / float(TEETH * 2)
		pts.append(Vector2(w - (t if i % 2 == 1 else 0.0), y))
	for i in range(TEETH * 2, -1, -1):  # the left end, torn (foot to top)
		var y2: float = h * float(i) / float(TEETH * 2)
		pts.append(Vector2(t if i % 2 == 1 else 0.0, y2))
	draw_colored_polygon(pts, L.tape_ink)
	draw_line(Vector2(t, h * CREASE_AT), Vector2(w - t, h * CREASE_AT), Color(L.card_paper, 0.35), 1.0, true)
