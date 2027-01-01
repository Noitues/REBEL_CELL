class_name LooseSheet
extends Control
## A sheet out of their file that lies on the city by itself: no folder, no clip, and if `torn`, without its lower right corner. View only.

const TEAR := Vector2(150, 74)
const SHADOW := Vector2(7, 11)

var sheet: PaperSheet
var turn := 0.0
var middle := Vector2.ZERO
var _torn := false
var _cut := Control.new()


## Takes `p_sheet` out of the file it was made in and lays it `wide` px wide with its middle at `at`, turned `p_turn` degrees.
func _init(p_sheet: PaperSheet, at: Vector2, wide: float, p_turn: float, torn: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet = p_sheet
	middle = at
	turn = p_turn
	_torn = torn
	if sheet.get_parent() != null:
		sheet.get_parent().remove_child(sheet)
	sheet.clip = false
	sheet.tilt = 0.0
	sheet.rotation = 0.0
	sheet.add_theme_constant_override(&"margin_right", sheet.get_theme_constant(&"margin_left"))
	_cut.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_cut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cut.draw.connect(func() -> void: _cut.draw_colored_polygon(outline(), Palette.NO_TINT))
	add_child(_cut)
	_cut.add_child(sheet)
	sheet.custom_minimum_size.x = wide
	sheet.resized.connect(_fit)
	_fit()


## The sheet's edge, with the tear.
func outline() -> PackedVector2Array:
	var s := sheet.size
	if not _torn:
		return PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)])
	var out := PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0)])
	for i in 9:
		var k := i / 8.0
		var bow := Vector2(-1, -1) * 13.0 * sin(k * PI) + Vector2(0.45, 1.0) * (5.0 if i % 2 else -3.0) * (1.0 if i % 3 else 0.3)
		out.append(Vector2(s.x, s.y - TEAR.y).lerp(Vector2(s.x - TEAR.x, s.y), k) + bow * (0.0 if i in [0, 8] else 1.0))
	out.append(Vector2(0, s.y))
	return out


## `k` 0 to 1: it comes down from near the eye, turning `spins` times, and lies.
func land(k: float, spins: float, from: Vector2) -> void:
	visible = k > 0.0
	var e := 1.0 - pow(1.0 - k, 2.0)
	position = (middle + from * (1.0 - e)) - size * 0.5
	rotation_degrees = turn + 360.0 * spins * (1.0 - e)
	var flap := absf(cos((1.0 - e) * PI * 2.0 * spins)) if spins > 0.0 else 1.0
	scale = Vector2(1.0, lerpf(1.0, maxf(flap, 0.12), minf((1.0 - e) * 4.0, 1.0))) * lerpf(1.5 if spins > 0.0 else 1.25, 1.0, e)
	modulate.a = minf(k * 6.0, 1.0)


func _fit() -> void:
	size = sheet.size
	_cut.size = size
	pivot_offset = size * 0.5
	position = middle - size * 0.5
	_cut.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var at := outline()
	for i in at.size():
		at[i] += SHADOW
	draw_colored_polygon(at, Color(Palette.INK, 0.6))
