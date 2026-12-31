class_name RaidBoardCard
extends Button
## A piece in hand as a small vinyl card: its glyph, its name, how many are left. Pressing it takes it in hand. The last one gone it peels off, and what
## its glue has kept of it stays.

## The sign on a card while nothing has been placed: so far in from its corner (px), and its size.
const MARK_IN := 6.0
const MARK_K := 1.0
const SIZE := Vector2(86, 92)
const RADIUS := 9
const BORDER := 3
const GLYPH := 16.0
const BAND := Vector2(10, 42)
const NAME_Y := 77.0
const PIP := Vector2(3.5, 10)
## Its glyph and its number stand so far along it (shares of its width).
const GLYPH_AT := 0.34
const COUNT_AT := 0.74
## Peeling off takes so many seconds; it goes so far (px) and turns so much (radians). The glue that stays: so much of its light, so large each rest of paper, and where they are.
const PEELS := 0.4
const PEELS_TO := Vector2(34, -46)
const PEELS_TURN := 0.5
const GLUE := 0.2
const REST := 8.0
## They are so much fainter than the picture that was there.
const REST_GLUE := 0.3
const RESTS: Array[Vector2] = [Vector2(0.24, 0.13), Vector2(0.8, 0.86), Vector2(0.2, 0.82)]
## New pieces land one after another, so many seconds apart, each with a hop so high (px) and so long (seconds).
const PIP_APART := 0.06
const PIP_HOP := 6.0
const PIP_SECONDS := 0.15

## The trap kind, "WALL" for a roadblock, or an extra piece (RaidBoardHands).
var kind: String
var _word: String
var _tone: Color
var _count := 0
var _landing := 0  # so many of the last ones are on their way in
var _off := INF  # seconds since it began to peel off
var _was := 0  # how many it said then
var _since := 0.0  # seconds since the first of them came
## Nothing has been placed yet: it carries the sign of a choice.
var awaited := false:
	set(on):
		if on != awaited:
			awaited = on
			queue_redraw()
## Grey although it can be pressed: the hand wakes card by card.
var asleep := false:
	set(on):
		asleep = on
		queue_redraw()
var _gift := 0.0  # seconds it still shows its colour, for what has come to it while the hand rests


## How askew a card lies (degrees).
const TILT := 1.6


## What a piece of `kind` does in a raid of the campaign `session`, before there is one.
static func says(session: BCampaignSession, kind: String) -> String:
	if kind == RaidBShop.ROADBLOCK:
		return RaidBoardView.WALL_SAYS
	return RaidBTrapWords.at_home(load(RaidBData.CONFIG_PATH) as RaidBData, session.c.raid_b.upgrades if session.c.raid_b != null else PackedStringArray(), kind)


func _init(p_kind: String, p_name: String, p_tone: Color) -> void:
	kind = p_kind
	_tone = p_tone
	name = "Card_" + p_kind
	_word = p_name  # drawn, not the button's text: it would widen the card
	accessibility_name = String(p_name)
	flat = true
	set_process(false)
	toggle_mode = true
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_ALL
	for key in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		add_theme_color_override(key, Palette.AUTO)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## `n` of these are left in hand; `jump`: at once, else those that are new land one after another.
func set_count(n: int, jump: bool = true) -> void:
	_landing = 0 if jump or Settings.reduce_motion else maxi(0, n - _count)
	_since = 0.0
	if n < 1 and _count > 0 and not jump and not Settings.reduce_motion:
		_off = 0.0
		_was = _count
	elif n > 0 or jump:
		_off = INF
	_count = n
	disabled = n < 1
	set_process(_landing > 0 or _off < PEELS)
	queue_redraw()


## Those that are on their way in come so many `seconds` later: something brings them.
func come_late(seconds: float) -> void:
	if _landing > 0:
		_since = -seconds


## A piece comes in `after` seconds while the hand rests: the card shows its colour for `shows` seconds then.
func gift(after: float, shows: float) -> void:
	if _landing > 0:
		come_late(after)
		_gift = after + shows
		set_process(true)


func _process(delta: float) -> void:
	_since += delta
	_off += delta
	_gift = maxf(0.0, _gift - delta)
	if _since >= PIP_APART * (_landing - 1) + PIP_SECONDS:
		_landing = 0
		set_process(_gift > 0.0 or _off < PEELS)
	queue_redraw()


## How far (0 to 1) piece `i` has come in: less than 0, not yet.
func landed(i: int) -> float:
	var k := i - (_count - _landing)
	return 1.0 if k < 0 else minf(1.0, (_since - PIP_APART * k) / PIP_SECONDS)


func _draw() -> void:
	var turn := deg_to_rad(TILT) * (1.0 if kind.length() % 2 == 0 else -0.7)  # stuck on by hand
	draw_set_transform(size * 0.5 - (size * 0.5).rotated(turn), turn)
	if _count < 1:
		_glue()
		if _off >= PEELS:
			return
		var gone := _off / PEELS
		draw_set_transform(PEELS_TO * gone * gone, turn + PEELS_TURN * gone * gone, Vector2.ONE * (1.0 - 0.3 * gone))
		_sticker(_was, false, 0.0)
		return
	var lift := -6.0 if button_pressed else (-3.0 if is_hovered() or has_focus() else 0.0)
	if _gift > 0.0 and _landing > 0:
		lift -= sin(clampf(landed(_count - _landing), 0.0, 1.0) * PI) * PIP_HOP
	var off := (disabled or asleep) and not (_gift > 0.0 and (_landing == 0 or landed(_count - _landing) > 0.0))
	_sticker(_count, off, lift)
	if awaited and not off:
		ChoiceMark.draw(self, Vector2(size.x - MARK_IN, MARK_IN + lift), MARK_K)


## What is left on the desk where the card was: the rests of its glue and the shade of its glyph.
func _glue() -> void:
	var tone := Color(Palette.STICKER_DIE_CUT, GLUE)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(RADIUS)
	sb.bg_color = Color(Palette.STICKER_DIE_CUT, GLUE * 0.35)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	for i in RESTS.size():  # paper that has stuck
		var at: Vector2 = RESTS[i] * size
		var torn := PackedVector2Array()
		for j in 9:
			torn.append(at + Vector2.RIGHT.rotated(TAU * j / 9.0) * Vector2(REST * 1.5, REST * 0.7) * (0.55 + 0.6 * RaidBoardEffects.luck(i * 9 + j + kind.length())))
		draw_colored_polygon(torn, Color(tone, GLUE * REST_GLUE))
	var mid := size * Vector2(0.5, 0.46)
	if kind == "WALL":
		var bar := Rect2(mid - Vector2(GLYPH * 1.3, GLYPH * 0.5), Vector2(GLYPH * 2.6, GLYPH))
		draw_rect(bar, tone, false, 2.0)
		for i in 4:
			var x := bar.position.x + bar.size.x * (i + 0.15) / 4.0
			draw_line(Vector2(x + GLYPH * 0.4, bar.position.y), Vector2(x, bar.end.y), tone, 5.0)
	else:
		RaidBoardGlyphs.piece(self, kind, mid, GLYPH, tone)


## The card as it lies there, saying `n`, `off` its colours, `lift` px off its place.
func _sticker(n: int, off: bool, lift: float) -> void:
	var box := Rect2(Vector2(0, lift), size)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(RADIUS)
	sb.bg_color = Palette.VINYL_INK
	sb.set_border_width_all(BORDER)
	sb.border_color = Palette.STICKER_DIE_CUT if not off else Palette.DISABLED
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
	draw_style_box(sb, box)
	var tone := _tone if not off else Palette.DISABLED
	draw_rect(Rect2(box.position + Vector2(BORDER, BAND.x), Vector2(size.x - BORDER * 2, BAND.y)), Color(tone, 0.95 if button_pressed else 0.88))
	var c := box.position + Vector2(size.x * GLYPH_AT, BAND.x + BAND.y * 0.5)
	if kind == "WALL":
		RaidBoardGlyphs.barrier(self, c, Vector2.UP, GLYPH * 2.6, Palette.NOTE_YELLOW if not off else Palette.DISABLED)
	else:
		RaidBoardGlyphs.piece(self, kind, c, GLYPH, Palette.VINYL_INK)
	var font := Palette.display()
	var px := UiTheme.font_px(UiTheme.LABEL)
	var room := size.x - BORDER * 4.0
	while px > UiTheme.CAPTION and font.get_string_size(String(_word), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	draw_string(font, box.position + Vector2(BORDER * 2, NAME_Y), String(_word), HORIZONTAL_ALIGNMENT_CENTER, room, px, Palette.TEXT_HI if not off else Palette.TEXT_LO)
	var here := 0  # those that have come in, the last one with its hop
	var hop := 0.0
	for i in n:
		var share := landed(i)
		if share >= 0.0:
			here += 1
			hop = sin(share * PI) * PIP_HOP
	var big := UiTheme.font_px(UiTheme.HEADING)
	var wide := font.get_string_size(str(here), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	draw_string(font, box.position + Vector2(size.x * COUNT_AT - wide * 0.5, BAND.x + BAND.y * 0.5 + font.get_ascent(big) * 0.4 - hop), str(here), HORIZONTAL_ALIGNMENT_LEFT, -1, big, Palette.VINYL_INK)
