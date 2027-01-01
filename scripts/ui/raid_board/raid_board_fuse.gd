class_name RaidBoardFuse
extends Control
## The evidence as a stack of paper that burns from the left: what is burned is gone, what is left is what they will
## find. The five notches are the marks where the raid costs less; each heart past the flame is health saved.
## A state, never a forecast (A-164).

const HEIGHT := 20.0
## What it is, under the number.
const NAME := "EVIDENCE"
const NUMBER_ROOM := 66.0
const HEART := 7.0
## The next one to save is so many times as large, and hangs so low (in the size of the others).
const NEXT := 2.1
const NEXT_AT := 2.5
const EMBER := 6.0
## The flame at the end of the stack: so many tongues, so wide all in all and so high over the foot of the bar (px), so many times that while it burns double.
const TONGUES := 5
const FLAME := Vector2(30, 44)
const FLAME_FAST := 1.35
## Behind it the ash of the sheets that are gone: a heap a sheet, so high (px, least and most), and so much of the last of them glows still.
const ASH := Vector2(3, 11)
const GLOWS := 5
const BEAD := 4.0
## A burned page drops off the bar: how far (px), how large, for how long.
const PAGE := Vector2(20, 27)
const PAGE_FALL := 74.0
const PAGE_SECONDS := 0.95
## Seconds between two pages when the rest burns in one go.
const PAGE_EVERY := 0.16
## The flare as the stack is lit: how long (seconds), how high (px), how far along the bar (a share of it) its light goes, in so many steps.
const FLARE_SECONDS := 0.45
const FLARE_HIGH := 46.0
const FLARE_REACH := 0.16
const FLARE_BANDS := 3
## Where its one spark flies (px), and how much of that it falls again.
const SPARK_TO := Vector2(-46, -16)
const SPARK_FALL := 60.0

var _fire := Control.new()  # what burns, over the stack: it moves in every picture
## The site they came for has fallen: what is not saved is broken. Until then every heart is whole.
var lost := false:
	set(on):
		lost = on
		queue_redraw()
var _left := 0
var _all := 1
var _marks: Array = []
var _shown := -1.0
var _t := 0.0
var _pace := 0.0  # sheets a second, 0 = by how many are due
var _due := 0.0
var _fast := false  # it burns double
var _doubled := 0  # for so many steps
var _alight := 0  # so many more sheets would burn now
var _lit := false  # it burns, though no sheet is gone yet
var _flare := INF  # seconds since the match was at it
var _filled := 1.0  # how much of the stack has been laid, from its left
var _pages: Array[Vector2] = []  # burning pages: where each left the bar (x), its age (y)


func _init() -> void:
	name = "Fuse"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(420, HEIGHT + HEART * 2.6)
	_fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fire.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fire.draw.connect(_burn)
	add_child(_fire)


## `left` of `all` sheets are left; `marks` are the most that may be left in each band. What burned since goes in `seconds` (0 = at its own pace).
func show_evidence(left: int, all: int, marks: Array, seconds: float = 0.0) -> void:
	_pace = absf(_shown - left) / seconds if seconds > 0.0 else 0.0
	if _shown >= 0.0 and left < _left and not Settings.reduce_motion:
		for i in mini(3, _left - left):
			_pages.append(Vector2(1.0 - (left + i + 0.5) / maxf(1.0, all), -0.12 * i))
	_left = left
	_all = maxi(1, all)
	_marks = marks
	if _shown < 0.0 or Settings.reduce_motion:
		_shown = left
	queue_redraw()


## The end of the stack catches fire, with a flare when `flare`; it burns from then on.
func light(flare: bool) -> void:
	_lit = true
	_flare = 0.0 if flare and not Settings.reduce_motion else INF
	queue_redraw()


## The stack is laid, `share` (0 to 1) of it from its left; the number stands there once all of it is.
func fill(share: float) -> void:
	_filled = share
	queue_redraw()


## Where on it (px, from its corner) the sheet lies that is `share` of the way along.
func place_of(share: float) -> Vector2:
	return Vector2(lerpf(NUMBER_ROOM, size.x, share), HEIGHT * 0.5)


## Nothing burns yet.
func put_out() -> void:
	_lit = false
	_flare = INF
	queue_redraw()


## Burns with a bigger flame while each step burns double.
func set_fast(on: bool) -> void:
	_fast = on
	queue_redraw()


## So many steps it still burns double: a bead for each hangs under the flame.
func set_doubled(steps: int) -> void:
	_doubled = steps
	queue_redraw()


## `n` sheets come off the bar at the flame.
func drop(n: int) -> void:
	for i in n if not Settings.reduce_motion else 0:
		_pages.append(Vector2(1.0 - _shown / _all, -0.12 * i))


## The last `n` sheets that are gone lie on the stack still: somebody comes for them, they do not burn.
func keep(n: int) -> void:
	_left += n
	_pages.resize(maxi(0, _pages.size() - n))
	queue_redraw()


## Those are taken away now.
func give(n: int) -> void:
	_left -= n
	queue_redraw()


## Sets the next `n` sheets alight: what the choice the player points at would burn.
func set_alight(n: int) -> void:
	_alight = n
	queue_redraw()


func _process(delta: float) -> void:
	if not Settings.reduce_effects:
		_t += delta
	_flare += delta
	if _shown != float(_left):
		queue_redraw()
		_shown = move_toward(_shown, _left, delta * (_pace if _pace > 0.0 else maxf(6.0, absf(_shown - _left) * 4.0)))
		_due -= delta
		if _pace > 0.0 and _due <= 0.0:
			_due = PAGE_EVERY
			_pages.append(Vector2(1.0 - _shown / _all, 0.0))
	for i in _pages.size():
		_pages[i].y += delta
	_pages = _pages.filter(func(p: Vector2) -> bool: return p.y < PAGE_SECONDS)
	if not Settings.reduce_motion:
		_fire.queue_redraw()


func _draw() -> void:
	_fire.queue_redraw()
	var bar := Rect2(NUMBER_ROOM, 0, size.x - NUMBER_ROOM, HEIGHT)
	var x := bar.position.x + bar.size.x * (1.0 - _shown / _all)
	draw_rect(bar.grow(4), Color(Palette.NET_BG_OUTER, 0.85))
	draw_rect(Rect2(bar.position, Vector2(x - bar.position.x, HEIGHT)), Palette.DESK_DARK)
	var step := bar.size.x / _all
	_ash(bar, x, step)
	for i in _all:
		var l := bar.position.x + step * i
		if l + step <= x or i >= _all * _filled:
			continue
		var from := maxf(l, x)
		draw_rect(Rect2(from, 0, l + step - from - 1.0, HEIGHT), Palette.PAPER_ALT if i % 2 == 0 else Palette.PAPER)
		if i < _all - _left + _alight:
			draw_rect(Rect2(from, 0, l + step - from - 1.0, HEIGHT), Palette.HEAT_FLAGGED if i % 2 == 0 else Palette.RESIST_GOLD)
		if step > 6.0:
			for q in 3:
				draw_line(Vector2(from + 1.5, 5 + q * 5), Vector2(l + step - 2.5, 5 + q * 5), Color(Palette.INK, 0.35), 1.0)
	var next := RaidBoardMarks.HEARTS  # the heart that is saved next is the large one
	for i in range(_marks.size() - 1, -1, -1):
		if _left > int(_marks[i]) and (next == RaidBoardMarks.HEARTS or int(_marks[i]) > int(_marks[next])):
			next = i
	for i in _marks.size():
		var mx := bar.end.x - bar.size.x * float(_marks[i]) / _all
		if (mx - bar.position.x) / bar.size.x > _filled:
			continue
		var saved := _left <= int(_marks[i])
		draw_line(Vector2(mx, -4), Vector2(mx, HEIGHT + 4), Palette.VINYL_EXTRUDE, 4.0)
		draw_line(Vector2(mx, -4), Vector2(mx, HEIGHT + 4), Palette.GAIN if saved else Palette.HARM, 2.0)
		RaidBoardGlyphs.heart(self, Vector2(mx, HEIGHT + HEART * (NEXT_AT if i == next else 1.4)), HEART * (NEXT if i == next else 1.0), Palette.GAIN if saved else Palette.HARM, saved or not lost)
	if _filled < 1.0:
		return
	var last := next == RaidBoardMarks.HEARTS and _left > 0
	RaidBoardGlyphs.heart(self, Vector2(bar.end.x - HEART, HEIGHT + HEART * (NEXT_AT if last else 1.4)), HEART * (NEXT if last else 1.0), Palette.GAIN if _left <= 0 else Palette.HARM, _left <= 0 or not lost)


func _burn() -> void:
	if _filled < 1.0:
		return
	var bar := Rect2(NUMBER_ROOM, 0, size.x - NUMBER_ROOM, HEIGHT)
	var x := bar.position.x + bar.size.x * (1.0 - _shown / _all)
	if _shown > 0.0 and (_shown < _all or _lit):
		var up := maxf(0.0, 1.0 - _flare / FLARE_SECONDS)
		if up > 0.0:
			_flare_up(bar, x, up)
		_flame(x, (FLAME_FAST if _fast else 1.0) * (1.0 + up * 0.4))
	for i in _doubled:
		var at := Vector2(x + (i - (_doubled - 1) * 0.5) * BEAD * 2.7, HEIGHT + BEAD * 2.6)
		_fire.draw_circle(at, BEAD + 2.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
		_fire.draw_circle(at, BEAD, Palette.HEAT_FLAGGED, true, -1.0, true)
	for p in _pages:
		if p.y > 0.0:
			_page(bar.position.x + bar.size.x * p.x, p.y / PAGE_SECONDS)
	var font := Palette.display()
	_fire.draw_string(font, Vector2(-NUMBER_ROOM, HEIGHT + 2.0 + UiTheme.font_px(UiTheme.LABEL)), NAME, HORIZONTAL_ALIGNMENT_RIGHT, NUMBER_ROOM * 2.0 - 10, UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI)
	_fire.draw_string(font, Vector2(0, HEIGHT + 2), str(ceili(_shown) if _pace > 0.0 else _left), HORIZONTAL_ALIGNMENT_RIGHT, NUMBER_ROOM - 10, UiTheme.font_px(UiTheme.HEADING), Palette.TEXT_HI)


## What the sheets left that are gone, up to the flame at `x`: torn heaps of ash, `step` px a sheet, the last ones still glowing at their edge.
func _ash(bar: Rect2, x: float, step: float) -> void:
	var n := ceili((x - bar.position.x) / step)
	for i in n:
		var l := bar.position.x + step * i
		var wide := minf(step, x - l)
		var high := lerpf(ASH.x, ASH.y, RaidBoardEffects.luck(i * 7 + 3))
		var next := lerpf(ASH.x, ASH.y, RaidBoardEffects.luck(i * 7 + 10))
		if wide < 0.5:
			continue
		draw_colored_polygon(PackedVector2Array([Vector2(l, HEIGHT), Vector2(l, HEIGHT - high), Vector2(l + wide * 0.5, HEIGHT - maxf(high, next) * 0.8), Vector2(l + wide, HEIGHT - next), Vector2(l + wide, HEIGHT)]), Palette.DISABLED if i % 3 > 0 else Palette.TEXT_LO)
		if i >= n - GLOWS and _shown > 0.0:
			draw_line(Vector2(l, HEIGHT - high), Vector2(l + wide, HEIGHT - next), Palette.HEAT_FLAGGED, 1.5, true)


## The flame that eats the stack at `x`, `big` times as large: tongues from the foot of the bar, the middle one the highest, gold inside.
func _flame(x: float, big: float) -> void:
	_fire.draw_rect(Rect2(x - 1.0, 0, 4.0, HEIGHT), Palette.VINYL_INK)  # the scorched edge of the paper
	for tone: Array in [[1.0, Palette.HEAT_FLAGGED], [0.55, Palette.RESIST_GOLD]]:
		var s: float = tone[0]
		for i in TONGUES:
			var by := (i / float(TONGUES - 1) - 0.5)
			var mid := x + by * FLAME.x * big * 0.8
			var wide := FLAME.x / TONGUES * 1.1 * big * s
			var high := FLAME.y * big * s * (1.0 - absf(by) * 1.1) * (0.88 + 0.12 * sin(_t * 9.0 + i * 2.3))
			var lean := sin(_t * 6.0 + i) * 2.0
			_fire.draw_colored_polygon(PackedVector2Array([Vector2(mid - wide, HEIGHT), Vector2(mid - wide * 0.8, HEIGHT - high * 0.45), Vector2(mid + lean, HEIGHT - high), Vector2(mid + wide * 0.75, HEIGHT - high * 0.4), Vector2(mid + wide, HEIGHT)]), tone[1])


## The match at the end of the stack: its light on the first sheets, tongues above it and one spark that flies off; `up` 1 to 0.
func _flare_up(bar: Rect2, x: float, up: float) -> void:
	for i in FLARE_BANDS:  # hard steps of light, no blur
		_fire.draw_rect(Rect2(x, 0, bar.size.x * FLARE_REACH * (i + 1) / FLARE_BANDS * up, HEIGHT), Color(Palette.RESIST_GOLD, 0.2))
	for i in 5:
		var h := FLARE_HIGH * up * (0.55 + 0.45 * absf(sin(_t * 11.0 + i * 2.3))) * (1.0 - absf(i - 2) * 0.22)
		var fx := x + (i - 2) * EMBER
		for tone: Array in [[1.0, Palette.HEAT_FLAGGED], [0.55, Palette.RESIST_GOLD]]:
			var s: float = tone[0]
			_fire.draw_colored_polygon(PackedVector2Array([Vector2(fx - EMBER * s, HEIGHT * 0.6), Vector2(fx + EMBER * 0.3, HEIGHT * 0.6 - h * s), Vector2(fx + EMBER * s, HEIGHT * 0.6)]), tone[1])
	var gone := 1.0 - up
	var at := Vector2(x, 0) + SPARK_TO * gone + Vector2(0, SPARK_FALL * gone * gone)
	_fire.draw_line(at, at - (SPARK_TO + Vector2(0, SPARK_FALL * 2.0 * gone)).normalized() * 9.0, Palette.HEAT_FLAGGED, 4.0, true)
	_fire.draw_circle(at, 2.5, Palette.TEXT_HI, true, -1.0, true)


## A page that came off the bar at `x`, `age` (0 to 1) of its fall: it turns as it drops and the flame eats it upward.
func _page(x: float, age: float) -> void:
	_fire.draw_set_transform(Vector2(x + sin(age * 7.0) * 9.0, HEIGHT + PAGE.y * 0.4 + PAGE_FALL * age), sin(age * 6.0) * 0.5, Vector2.ONE * (1.0 + 0.5 * sin(age * PI)))
	var left := PAGE.y * (1.0 - age)
	var top := -PAGE.y * 0.5
	_fire.draw_rect(Rect2(-PAGE.x * 0.5, top, PAGE.x, left), Palette.PAPER)
	for q in 4:
		var y := top + 5.0 + q * 5.0
		if y < top + left - 3.0:
			_fire.draw_line(Vector2(-PAGE.x * 0.35, y), Vector2(PAGE.x * (0.35 if q % 2 == 0 else 0.15), y), Color(Palette.INK, 0.5), 1.5)
	_fire.draw_rect(Rect2(-PAGE.x * 0.5, top + left - 3.0, PAGE.x, 3.0), Palette.INK)
	for i in 5:
		var h := 9.0 + 6.0 * sin(_t * 13.0 + i * 2.1)
		var fx := (i - 2) * PAGE.x * 0.22
		for tone: Array in [[1.0, Palette.HEAT_FLAGGED], [0.55, Palette.RESIST_GOLD]]:
			var s: float = tone[0]
			_fire.draw_colored_polygon(PackedVector2Array([Vector2(fx - 4.0 * s, top + left + 2.0), Vector2(fx, top + left + 2.0 - h * s), Vector2(fx + 4.0 * s, top + left + 2.0)]), Color(tone[1], 1.0 - age * age))
	_fire.draw_set_transform(Vector2.ZERO)
