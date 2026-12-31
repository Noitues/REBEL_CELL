class_name RaidBoardWords
extends Label
## A few marker words at a place of the map, on one line: what just changed there, or why not. They go by themselves.

## What they stand clear of: a sign with its ring (px at 1080), and the edge of the screen.
const SPOT := 34.0
const EDGE := 12.0

var look: RaidBoardLookData = RaidBoardView.LOOK
var _left := 0.0


func _init() -> void:
	name = "Words"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_override(&"font", Palette.pencil())
	add_theme_color_override(&"font_outline_color", Palette.VINYL_EXTRUDE)
	add_theme_color_override(&"font_shadow_color", Color.TRANSPARENT)
	hide()


## Writes `words` beside `at` (px of the parent).
func write(at: Vector2, words: String, ink: Color) -> void:
	if words == "":
		wipe()
		return
	var room := (get_parent() as Control).size
	var k := room.y / 1080.0
	text = words
	add_theme_font_size_override(&"font_size", roundi(look.words_px * k))
	add_theme_constant_override(&"outline_size", roundi(look.words_px * k * 0.35))
	add_theme_color_override(&"font_color", ink)
	modulate.a = 1.0
	reset_size()
	var by := SPOT * k
	var x := at.x + by if at.x + by + size.x < room.x - EDGE * k else at.x - by - size.x
	position = Vector2(x, at.y - size.y * 0.5).clamp(Vector2.ONE * EDGE * k, (room - size - Vector2.ONE * EDGE * k).max(Vector2.ONE * EDGE * k))
	_left = look.words_seconds + look.words_letter_seconds * words.length()
	show()


func wipe() -> void:
	_left = 0.0
	hide()


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	modulate.a = clampf(_left / look.words_fade_seconds, 0.0, 1.0)
	if _left <= 0.0:
		hide()
