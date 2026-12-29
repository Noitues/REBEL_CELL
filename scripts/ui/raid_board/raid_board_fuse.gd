class_name RaidBoardFuse
extends Control
## The evidence as a stack of paper that burns from the left: what is burned is gone, what is left is what they will
## find. The five notches are the marks where the raid costs less; each heart past the flame is health saved.
## A state, never a forecast (A-164).

const HEIGHT := 20.0
const NUMBER_ROOM := 48.0
const HEART := 7.0
const EMBER := 6.0

var _left := 0
var _all := 1
var _marks: Array = []
var _shown := -1.0
var _t := 0.0


func _init() -> void:
	name = "Fuse"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(420, HEIGHT + HEART * 2.6)


## `left` of `all` sheets are left; `marks` are the most that may be left in each band.
func show_evidence(left: int, all: int, marks: Array) -> void:
	_left = left
	_all = maxi(1, all)
	_marks = marks
	if _shown < 0.0 or Settings.reduce_motion:
		_shown = left
	queue_redraw()


func _process(delta: float) -> void:
	if not Settings.reduce_effects:
		_t += delta
	if _shown != float(_left):
		_shown = move_toward(_shown, _left, delta * maxf(6.0, absf(_shown - _left) * 4.0))
	if not Settings.reduce_motion:
		queue_redraw()


func _draw() -> void:
	var bar := Rect2(NUMBER_ROOM, 0, size.x - NUMBER_ROOM, HEIGHT)
	var x := bar.position.x + bar.size.x * (1.0 - _shown / _all)
	draw_rect(bar.grow(4), Color(Palette.NET_BG_OUTER, 0.85))
	draw_rect(Rect2(bar.position, Vector2(x - bar.position.x, HEIGHT)), Palette.DESK_DARK)
	var step := bar.size.x / _all
	for i in _all:
		var l := bar.position.x + step * i
		if l + step <= x:
			continue
		var from := maxf(l, x)
		draw_rect(Rect2(from, 0, l + step - from - 1.0, HEIGHT), Palette.PAPER_ALT if i % 2 == 0 else Palette.PAPER)
		if step > 6.0:
			for q in 3:
				draw_line(Vector2(from + 1.5, 5 + q * 5), Vector2(l + step - 2.5, 5 + q * 5), Color(Palette.INK, 0.35), 1.0)
	for i in _marks.size():
		var mx := bar.end.x - bar.size.x * float(_marks[i]) / _all
		var saved := _left <= int(_marks[i])
		draw_line(Vector2(mx, -4), Vector2(mx, HEIGHT + 4), Palette.VINYL_EXTRUDE, 4.0)
		draw_line(Vector2(mx, -4), Vector2(mx, HEIGHT + 4), Palette.GAIN if saved else Palette.HARM, 2.0)
		_heart(Vector2(mx, HEIGHT + HEART * 1.4), HEART, Palette.GAIN if saved else Palette.HARM, saved)
	_heart(Vector2(bar.end.x - HEART, HEIGHT + HEART * 1.4), HEART, Palette.GAIN if _left <= 0 else Palette.HARM, _left <= 0)
	if _left > 0 and _shown < _all:
		for i in 7:
			var y := HEIGHT * (i + 0.5) / 7.0
			var r := EMBER * (0.7 + 0.35 * sin(_t * 8.0 + i * 1.9))
			draw_circle(Vector2(x, y), r, Color(Palette.HEAT_FLAGGED, 0.55), true, -1.0, true)
			draw_circle(Vector2(x + 1, y), r * 0.5, Palette.RESIST_GOLD, true, -1.0, true)
	var font := Palette.display()
	draw_string(font, Vector2(0, HEIGHT + 2), str(_left), HORIZONTAL_ALIGNMENT_RIGHT, NUMBER_ROOM - 10, UiTheme.font_px(UiTheme.HEADING), Palette.TEXT_HI)


## A heart; whole when `whole`, else with a crack.
func _heart(at: Vector2, r: float, color: Color, whole: bool) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(at + Vector2(pow(sin(a), 3) * 0.95, -(0.8125 * cos(a) - 0.3125 * cos(2 * a) - 0.125 * cos(3 * a) - 0.0625 * cos(4 * a))) * r)
	RaidBoardGlyphs.outline(self, pts, Palette.VINYL_EXTRUDE, 4.0)
	draw_colored_polygon(pts, color)
	if not whole:
		draw_polyline(PackedVector2Array([at + Vector2(0.05, -0.6) * r, at + Vector2(-0.25, -0.15) * r, at + Vector2(0.2, 0.15) * r, at + Vector2(-0.05, 0.75) * r]), Palette.VINYL_EXTRUDE, 2.0, true)
