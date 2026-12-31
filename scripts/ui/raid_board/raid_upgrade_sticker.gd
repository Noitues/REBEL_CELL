class_name RaidUpgradeSticker
extends Button
## An upgrade as a sticker: its sign on the colour of the piece it changes, a dot for every rank. Big it is a card with its name and
## its rule, small it is what you carry.

const BIG := Vector2(212, 292)
const SMALL := Vector2(54, 54)
const EDGE := 5.0
const RADIUS := 12
const ART_HIGH := 132.0
const SIGN_BIG := 46.0
const SIGN_SMALL := 0.33  # share of its side
const NAME_AT := 160.0
const WORDS_AT := 184.0
const PAD := 14.0
const WORDS_PX := 14
const DOT := Vector2(4.5, 13)
const LIFT := 8.0
const CLASS_R := 17.0

var id: String
var rank: int
var big: bool
## The rank before, whose dots are filled already.
var had := 0
var struck := false:
	set(v):
		struck = v
		queue_redraw()
var _look: RaidBoardLookData
var _entry: Dictionary
var _words: String


func _init(look: RaidBoardLookData, book: RaidBoardBook, p_id: String, p_rank: int, p_big: bool = false) -> void:
	_look = look
	id = p_id
	rank = p_rank
	big = p_big
	_entry = book.of("upgrades", id)
	_words = book.card_words(id, rank) if big else ""
	_words = _words.left(1).to_upper() + _words.substr(1)
	name = "Upgrade_" + id
	accessibility_name = String(_entry.get("name", id))
	flat = true
	custom_minimum_size = BIG if big else SMALL
	for key in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up, toggled]:
		s.connect(func(_on: bool = false) -> void: queue_redraw())



## Says `words` in place of its rule.
func say(words: String) -> void:
	_words = words
	queue_redraw()


func _draw() -> void:
	var up := button_pressed or not disabled and (is_hovered() or has_focus())
	var box := Rect2(Vector2(0, -LIFT if up and big else 0.0), size)
	var tone := _look.upgrade_color(StringName(id))
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(RADIUS)
	sb.bg_color = Palette.VINYL_INK
	sb.border_color = Palette.STICKER_DIE_CUT
	sb.set_border_width_all(int(EDGE if big else EDGE * 0.7))
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 14 if up and big else 6
	sb.shadow_offset = Vector2(0, 10 if up and big else 3)
	if not big:
		sb.bg_color = tone
	draw_style_box(sb, box)
	if not big:
		RaidBoardGlyphs.solid(self, id, box.get_center() - Vector2(0, size.y * 0.09), size.x * SIGN_SMALL, Palette.VINYL_INK)
		_dots(Vector2(box.get_center().x, box.end.y - size.y * 0.17), size.x * 0.0115, Palette.VINYL_INK, Palette.VINYL_INK)
		var a := box.position + Vector2(-5, box.size.y + 4)
		var b := box.position + Vector2(box.size.x + 5, -4)
		PencilSet.show_on(self, [PackedVector2Array([a, (a + b) * 0.5, b])] if struck else [], GreasePencilMark.Ink.THREAT)
		return
	var art := Rect2(box.position + Vector2(EDGE, EDGE), Vector2(size.x - EDGE * 2.0, ART_HIGH - EDGE))
	draw_rect(art, tone)
	# halftone toward the lower edge, and the vinyl's shine
	for y in 7:
		for x in 17:
			var p := art.position + Vector2((x + (0.5 if y % 2 == 0 else 0.0)) * art.size.x / 17.0, art.size.y - (y + 0.6) * 9.0)
			if p.x < art.end.x - 3.0:
				draw_circle(p, 3.6 * (1.0 - y / 7.0), Color(tone.darkened(0.3), 0.75), true, -1.0, true)
	var c := art.get_center()
	RaidBoardGlyphs.solid(self, id, c + Vector2(4, 6), SIGN_BIG, Color(Palette.VINYL_EXTRUDE, 0.35))
	RaidBoardGlyphs.solid(self, id, c, SIGN_BIG, Palette.VINYL_INK)
	draw_colored_polygon(PackedVector2Array([art.position + Vector2(0, 58), art.position + Vector2(58, 0), art.position + Vector2(84, 0), art.position + Vector2(0, 84)]), Color(Palette.STICKER_DIE_CUT, 0.3))
	if String(_entry.get("cls", "")) != "":
		var at := Vector2(art.end.x - CLASS_R - 5.0, art.end.y)
		draw_circle(at, CLASS_R + 3.0, Palette.STICKER_DIE_CUT, true, -1.0, true)
		draw_circle(at, CLASS_R, Palette.VINYL_INK, true, -1.0, true)
		RaidBoardGlyphs.solid(self, String(_entry["cls"]), at, CLASS_R * 0.72, Palette.class_accent(_look.beacon_hue.get(StringName(_entry["cls"]), &"")))
	var font := Palette.display()
	var room := size.x - PAD * 2.0
	var px := UiTheme.font_px(UiTheme.TITLE)
	var word := String(_entry.get("name", id))
	while px > UiTheme.CAPTION and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	draw_string(font, box.position + Vector2(PAD, NAME_AT), word, HORIZONTAL_ALIGNMENT_LEFT, room, px, Palette.TEXT_HI)
	draw_multiline_string(Palette.body_medium(), box.position + Vector2(PAD, WORDS_AT), String(_words), HORIZONTAL_ALIGNMENT_LEFT, room, UiTheme.font_px(WORDS_PX), -1, Palette.TEXT_MID)
	_dots(box.position + Vector2(size.x * 0.5, ART_HIGH), 1.0, tone, Palette.STICKER_DIE_CUT)


## A dot for every rank: filled up to this one; the new one has a white ring.
func _dots(mid: Vector2, grow: float, tone: Color, fresh: Color) -> void:
	for i in 3:
		var p := mid + Vector2((i - 1) * DOT.y * grow, 0)
		if big:
			draw_circle(p, DOT.x + 2.5, Palette.VINYL_INK, true, -1.0, true)
		if i < rank:
			draw_circle(p, DOT.x * grow, fresh if i >= had else tone, true, -1.0, true)
		elif big or i < 3:
			draw_arc(p, DOT.x * grow * 0.8, 0, TAU, 14, Color(tone, 0.6), 1.3 if big else 1.0, true)
