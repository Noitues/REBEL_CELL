class_name HqStrip
extends Control
## A piece of paper tape on the desk of HQ with a number in our hand, as the Heat line at the top edge. `say` slaps a new one on when the words change,
## a little more askew; the old one goes to bits (StickerFx).

const LOOK: HqTableLook = preload("res://content/config/hq_table_look.tres")
const PAD := 14.0

var words := ""
## The colour of the last word, the number; a light one stands on a dark rim.
var ink := Palette.CLEAR
var rimmed := false
var fx: StickerFx


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


## Shows `now`; true when that is something new.
func say(now: String) -> bool:
	if now == words:
		return false
	var old := words
	words = now
	size = Vector2(ceilf(Palette.pencil().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.strip_px).x) + PAD * 2.0, LOOK.strip_high)
	pivot_offset = size * 0.5
	queue_redraw()
	if fx != null:
		fx.invalidate()
	if old != "" and now != "" and is_visible_in_tree():
		_slap(old)
	return true


func _slap(old: String) -> void:
	var gone := HqStrip.new()
	gone.ink = ink
	gone.rimmed = rimmed
	gone.say(old)
	gone.position = position
	gone.rotation_degrees = rotation_degrees
	gone.scale = scale
	add_sibling(gone)
	gone._wear()
	gone.fx.dissolved.connect(gone.queue_free)
	if not gone.fx.execute():
		gone.queue_free()
	rotation_degrees = -signf(rotation_degrees) * LOOK.strip_askew
	if fx == null:
		_wear()
	fx.slam()


func _wear() -> void:
	fx = StickerFx.wear(self, _put)


func _draw() -> void:
	_put(self, Vector2.ZERO)


func _put(on: CanvasItem, at: Vector2) -> void:
	TornTape.draw(on, Rect2(at, size), LOOK.strip_tape, LOOK.strip_edge, words.length())
	var font := Palette.pencil()
	var foot := at + Vector2(PAD, (size.y + font.get_ascent(LOOK.strip_px) - font.get_descent(LOOK.strip_px)) * 0.5)
	var cut := words.rfind(" ") + 1 if ink.a > 0.0 else words.length()
	on.draw_string(font, foot, words.left(cut), HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.strip_px, LOOK.strip_ink)
	foot.x += font.get_string_size(words.left(cut), HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.strip_px).x
	if rimmed:
		on.draw_string_outline(font, foot, words.substr(cut), HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.strip_px, 7, Palette.VINYL_EXTRUDE)
	on.draw_string(font, foot, words.substr(cut), HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.strip_px, ink if ink.a > 0.0 else LOOK.strip_ink)
