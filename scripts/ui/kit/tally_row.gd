class_name TallyRow
extends Control
## A count in the notebook kept with strokes of the pen: a word, then one stroke each, every fifth across the four before it. Many are a number; none yet: the word waits in grey. View only.

const STEP := 11.0
const GAP := 14.0
const LINE := 3.0
## More strokes than this do not fit: the number says it.
const MOST := 20

var count: int
var _from: float


## `from`: where the strokes start, the same for all rows of a page.
func _init(word: String, p_count: int, p_size: Vector2, from: float, px: int) -> void:
	count = p_count
	_from = from
	size = p_size
	mouse_filter = MOUSE_FILTER_IGNORE
	var l := NotebookPieces.pen(word if count <= MOST else "%s  %d" % [word, count], px, 0.0, NotebookLook.shared().grey_pen if count == 0 else Palette.NO_TINT)
	l.position.y = (size.y - l.size.y) * 0.5
	add_child(l)


func _draw() -> void:
	if count > MOST:
		return
	var ink := NotebookPieces.PEN
	for i in count:
		@warning_ignore("integer_division")
		var x := _from + (i / 5) * (STEP * 4.0 + GAP) + (i % 5) * STEP
		var lean := float((i * 7) % 5 - 2)  # no two strokes alike
		if i % 5 == 4:
			draw_line(Vector2(x - STEP * 4.6, size.y * 0.72 + lean), Vector2(x - STEP * 0.3, size.y * 0.24 - lean), ink, LINE, true)
		else:
			draw_line(Vector2(x + lean * 0.5, size.y * 0.12 + lean), Vector2(x - lean * 0.6, size.y * 0.86 + lean * 0.5), ink, LINE, true)
