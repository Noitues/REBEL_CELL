class_name CityHeatLine
extends Control
## The one Heat line, at the top: today's Heat, the raids that stand on it, and hatched what the choice under way would add.

const HEAT := "HEAT" # TR
const RAID_AT := "RAID AT %d" # TR
const DUE := "RAID" # TR
const BRINGS := "BRINGS A RAID" # TR

var look: CityViewLookData
var heat := 0.0
## What the choice adds in all, and how much of it is drawn.
var add := 0
var drawn := 0.0
var lines: Array[int] = []
## The next raid's line; with `over` the choice reaches it.
var next := 100
var over := false
## The raid of line `next` is at hand: Heat has passed it.
var due := false


func _init(p_look: CityViewLookData) -> void:
	look = p_look
	name = "HeatLine"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The screen x of Heat `v`.
func x_of(v: float) -> float:
	return look.heat_bar.position.x + look.heat_bar.size.x * clampf(v, 0.0, 100.0) / 100.0


func _draw() -> void:
	var bar := look.heat_bar
	draw_rect(bar.grow(5.0), Color(Palette.VINYL_EXTRUDE, 0.94))
	draw_rect(bar, Palette.VINYL_INK)
	draw_rect(Rect2(bar.position, Vector2(x_of(heat) - bar.position.x, bar.size.y)), Palette.HEAT_FLAGGED)
	var from := x_of(heat)
	var to := x_of(heat + add * drawn)
	for i in range(0, int(to - from), 9):
		var x := from + i
		draw_colored_polygon(PackedVector2Array([Vector2(x, bar.end.y), Vector2(x + 5, bar.end.y), Vector2(x + 10, bar.position.y), Vector2(x + 5, bar.position.y)]), Palette.STICKER_SAFE)
	for l in lines:
		var x := x_of(l)
		var here := l == next
		draw_line(Vector2(x, bar.position.y - 7), Vector2(x, bar.end.y + 7), Palette.TEXT_HI if here else Palette.TEXT_LO, 4.0 if here else 2.0)
		if here:  # the raid's own sign, as on the raid board
			var m := Vector2(x, bar.end.y + 19)
			RaidBoardGlyphs.unit(self, "TROOPER", m, 9.0, Palette.SIGN_RED)
			var says := tr(DUE) if due else tr(BRINGS) if over and drawn >= 1.0 else tr(RAID_AT) % l
			var wide := Palette.display().get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name).x
			_text(says, m + Vector2(17.0 if x + 17.0 + wide < bar.end.x else -17.0 - wide, 7), look.text_name, Palette.SIGN_RED if due or (over and drawn >= 1.0) else Palette.TEXT_HI)
		elif l > heat:
			RaidBoardGlyphs.unit(self, "TROOPER", Vector2(x, bar.end.y + 16), 5.0, Palette.SIGN_RED.darkened(0.35))
	_text(tr(HEAT), Vector2(bar.position.x - 104, bar.end.y - 1), look.text_name, Palette.TEXT_MID)
	_text(str(roundi(heat)), Vector2(bar.position.x - 56, bar.end.y + 4), look.text_heat, Palette.HEAT_FLAGGED)
	if add > 0 and drawn > 0.0:
		draw_rect(Rect2(bar.position.x - 60, bar.end.y + 8, 40, 23), Palette.VINYL_EXTRUDE)
		_text("+%d" % add, Vector2(bar.position.x - 54, bar.end.y + 28), look.text_big, Palette.STICKER_SAFE)


func _text(words: String, at: Vector2, px: int, color: Color) -> void:
	CityViewSigns.words(self, words, at, px, color)
