class_name HqStrip
extends Control
## A label-maker strip on the desk of HQ: white letters pressed into black tape. `say` slaps a new one on when the words change,
## a little more askew; the old one goes to bits (StickerFx).

const LOOK: HqTableLook = preload("res://content/config/hq_table_look.tres")
const PAD := 12.0
const EDGE := 3.0

var words := ""
var fx: StickerFx


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


## Shows `now`; true when that is something new.
func say(now: String) -> bool:
	if now == words:
		return false
	var old := words
	words = now
	size = Vector2(ceilf(Palette.display().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.strip_px).x) + PAD * 2.0, LOOK.strip_high)
	pivot_offset = size * 0.5
	queue_redraw()
	if fx != null:
		fx.invalidate()
	if old != "" and now != "" and is_visible_in_tree():
		_slap(old)
	return true


func _slap(old: String) -> void:
	var gone := HqStrip.new()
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
	on.draw_rect(Rect2(at + Vector2(2, 4), size), Color(Palette.SHADOW, 0.5))
	on.draw_rect(Rect2(at, size), LOOK.strip_tape)
	on.draw_rect(Rect2(at, size).grow(-EDGE), LOOK.strip_edge, false, 1.5)
	var font := Palette.display()
	var base := (size.y + font.get_ascent(LOOK.strip_px) - font.get_descent(LOOK.strip_px)) * 0.5
	on.draw_string(font, at + Vector2(PAD, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.strip_px, LOOK.strip_ink)
