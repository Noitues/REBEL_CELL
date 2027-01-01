class_name CityHeatLine
extends Control
## The one Heat line, at the top: today's Heat, the raids that stand on it, and hatched what the choice under way would add.

const HEAT := "HEAT"
const RAID_AT := "RAID AT %d"
const DUE := "RAID"
const BRINGS := "BRINGS A RAID"

const TORN := TornTape.TORN

var look: CityViewLookData
var heat := 0.0
## What the choice adds in all, and how much of it is drawn.
var add := 0
## What kind of place it is for, drawn before it ("": no place).
var of := ""
## How far its one beat is (0 to 1; 1: it rests).
var beat := 1.0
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
	TornTape.draw(self, Rect2(bar.position.x - look.heat_tape.x, bar.position.y - look.heat_tape.y, bar.size.x + look.heat_tape.x + look.heat_tape.z, bar.size.y + look.heat_tape.y * 2.0),
			look.heat_paper, look.heat_rib)
	_marker(bar.position.x, x_of(heat), Palette.HEAT_FLAGGED)
	var from := x_of(heat)
	var to := x_of(heat + add * drawn)
	var step := look.heat_stroke
	for i in ceili((to - from) / step):  # what the choice adds: open strokes, not filled in yet
		var x := minf(from + i * step + step * 0.3, to)
		draw_line(Vector2(x, bar.end.y - 2.0), Vector2(minf(x + step * 0.8, to + 2.0), bar.position.y + 2.0), Palette.HEAT_FLAGGED, 3.0, true)
	var pen := NotebookLook.shared().pen
	draw_polyline(_wobble(bar.position.x, bar.end.x, bar.end.y + 1.0), pen, 1.6, true)
	for l in lines:
		var x := x_of(l)
		var here := l == next
		draw_line(Vector2(x + 1.0, bar.position.y - (4.0 if here else 0.0)), Vector2(x - 1.0, bar.end.y + 2.0), pen, 3.0 if here else 1.8, true)
		if here:  # the raid's own sign, as on the raid board
			var m := Vector2(x, bar.end.y + 17)
			_raid(m, look.heat_raid)
			var warns := due or (over and drawn >= 1.0)
			var says := DUE if due else BRINGS if over and drawn >= 1.0 else RAID_AT % l
			var wide := Palette.display().get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name).x
			var at := m + Vector2(20.0 if x + 20.0 + wide < bar.end.x else -20.0 - wide, 8)
			if warns:  # red letters cut out in white, like the sign
				draw_string_outline(Palette.display(), at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name, 8, Palette.STICKER_DIE_CUT)
				draw_string(Palette.display(), at, says, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name, Palette.SIGN_RED)
			else:  # in our hand on the tape itself, where the marker has not come yet
				var long := Palette.pencil().get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name).x
				draw_string(Palette.pencil(), Vector2(x + 7.0 if x + 7.0 + long < bar.end.x else x - 7.0 - long, bar.end.y - 5.0), says, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name, pen)
		elif l > heat:
			_raid(Vector2(x, bar.end.y + 13), look.heat_raid * 0.6)
	var hand := Palette.pencil()
	var foot := bar.get_center().y
	draw_string(hand, Vector2(bar.position.x - 108.0, foot + 7.0), HEAT, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_name + 1, pen)
	var says := str(roundi(heat))
	var w := hand.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_heat).x
	draw_string(hand, Vector2(bar.position.x - 10.0 - w, foot + look.text_heat * 0.36), says, HORIZONTAL_ALIGNMENT_LEFT, -1, look.text_heat, Palette.HEAT_B)
	if add > 0 and drawn > 0.0:
		_adds(Vector2(bar.position.x - 50, bar.end.y + 28))


## What the choice adds, `at` its foot: the sign of the picked place, as it lies on the map, and the number.
func _adds(at: Vector2) -> void:
	var k := 1.0 + look.heat_beat.y * sin(beat * PI)
	if of == "":
		_text("+%d" % add, at, look.text_big, Palette.HEAT_FLAGGED)
		return
	var r := look.heat_coin
	draw_set_transform(at + Vector2(0, -look.text_big * 0.36), 0.0, Vector2.ONE * k)
	draw_circle(Vector2(0, 2), r + 3.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
	draw_circle(Vector2.ZERO, r + 2.0, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(Vector2.ZERO, r, Palette.STICKER_SAFE, true, -1.0, true)
	RaidBoardGlyphs.site(self, of, Vector2.ZERO, r * 0.62, Palette.VINYL_INK)
	_text("+%d" % add, Vector2(r + 6.0, look.text_big * 0.36), look.text_big, Palette.HEAT_FLAGGED)
	draw_set_transform(Vector2.ZERO)


## Filled in by hand: four strokes of the marker, darker where they overlap, none ending where the other does.
func _marker(from: float, to: float, ink: Color) -> void:
	if to - from < 1.0:
		return
	var bar := look.heat_bar
	var rows := 4
	var wide := bar.size.y / rows
	for i in rows:
		var y := bar.position.y + wide * (i + 0.5)
		var short := minf(TORN[(i * 2 + 1) % TORN.size()], (to - from) * 0.3)
		draw_line(Vector2(from, y - 0.6), Vector2(to - short, y + 0.6), Color(ink, 0.8), wide + 3.0, true)


func _wobble(from: float, to: float, y: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var steps := 24
	for i in steps + 1:
		out.append(Vector2(lerpf(from, to, float(i) / steps), y + (TORN[i % TORN.size()] - 2.5) * 0.22))
	return out


## A raid's mark: the raid board's own shape as a small red sticker.
func _raid(at: Vector2, r: float) -> void:
	var ring := RaidBoardGlyphs.unit_shape("TROOPER", at, r)
	var under := RaidBoardGlyphs.unit_shape("TROOPER", at + Vector2(1.0, 2.5), r)
	RaidBoardGlyphs.outline(self, under, Palette.SHADOW, r * 0.9)
	RaidBoardGlyphs.outline(self, ring, Palette.STICKER_DIE_CUT, r * 0.75)
	draw_colored_polygon(ring, Palette.SIGN_RED)


func _text(words: String, at: Vector2, px: int, color: Color) -> void:
	CityViewSigns.words(self, words, at, px, color)
