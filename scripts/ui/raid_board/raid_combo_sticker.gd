class_name RaidComboSticker
extends Control
## A named combo as a sticker: its two pieces side by side, each on its own colour, over its name on yellow.

const SIZE := Vector2(196, 122)
const EDGE := 5.0
const RADIUS := 10
const NAME_HIGH := 36.0
const SLANT := 16.0
const PIECE := 22.0
const PLUS := 11.0

var id: String
var _look: RaidBoardLookData
var _entry: Dictionary


## How it falls on the page and springs back.
const FALL_TRANS := Tween.TRANS_QUAD
const FALL_EASE := Tween.EASE_IN
const REST_TRANS := Tween.TRANS_BACK
const REST_EASE := Tween.EASE_OUT
## Longer than its motion: a skip steps this far.
const SKIP := 10.0

var _tween: Tween


func _init(look: RaidBoardLookData, book: RaidBoardBook, p_id: String) -> void:
	MotionSkip.register_passive(self)
	_look = look
	id = p_id
	_entry = book.of("combos", id)
	name = "Combo_" + id
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_PASS


## It comes down on the page.
func slap(after: float) -> void:
	scale = Vector2.ONE * 1.7
	modulate.a = 0.0
	var tw := create_tween()
	_tween = tw
	tw.tween_interval(after)
	tw.tween_property(self, "modulate:a", 1.0, 0.04)
	tw.parallel().tween_property(self, "scale", Vector2(1.08, 0.94), 0.13).set_trans(FALL_TRANS).set_ease(FALL_EASE)
	tw.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(REST_TRANS).set_ease(REST_EASE)


## MotionSkip: true while it falls.
func motion_running() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


## MotionSkip: it is there at once.
func complete_motion() -> void:
	if motion_running():
		_tween.custom_step(SKIP)
	_tween = null


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, SIZE)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(RADIUS)
	sb.bg_color = Palette.STICKER_DIE_CUT
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(1, 4)
	draw_style_box(sb, box)
	var art := Rect2(EDGE, EDGE, SIZE.x - EDGE * 2.0, SIZE.y - EDGE * 2.0 - NAME_HIGH)
	var mid := art.get_center()
	var pieces: Array = _entry["pieces"]
	draw_colored_polygon(PackedVector2Array([art.position, Vector2(mid.x + SLANT, art.position.y), Vector2(mid.x - SLANT, art.end.y), Vector2(art.position.x, art.end.y)]), _tone(pieces[0]))
	draw_colored_polygon(PackedVector2Array([Vector2(mid.x + SLANT, art.position.y), Vector2(art.end.x, art.position.y), art.end, Vector2(mid.x - SLANT, art.end.y)]), _tone(pieces[1]))
	draw_line(Vector2(mid.x + SLANT, art.position.y), Vector2(mid.x - SLANT, art.end.y), Palette.STICKER_DIE_CUT, 4.0, true)
	_piece(pieces[0], Vector2(art.position.x + art.size.x * 0.25, mid.y))
	_piece(pieces[1], Vector2(art.position.x + art.size.x * 0.75, mid.y))
	draw_circle(mid, PLUS + 3.0, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(mid, PLUS, Palette.VINYL_INK, true, -1.0, true)
	for d: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		draw_line(mid - d * PLUS * 0.55, mid + d * PLUS * 0.55, Palette.STICKER_DIE_CUT, 3.0)
	var band := Rect2(EDGE, art.end.y, art.size.x, NAME_HIGH)
	draw_rect(band, Palette.STICKER_FILL_YELLOW[0])
	draw_rect(Rect2(band.position, Vector2(band.size.x, 3)), Palette.VINYL_INK)
	var font := Palette.display()
	var px := UiTheme.font_px(UiTheme.TITLE)
	var word := tr(String(_entry["name"]))
	while px > UiTheme.CAPTION and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > band.size.x - 12.0:
		px -= 1
	draw_string(font, Vector2(band.position.x + 6.0, band.get_center().y + 1.5 + px * 0.38), word, HORIZONTAL_ALIGNMENT_CENTER, band.size.x - 12.0, px, Palette.VINYL_INK)
	draw_colored_polygon(PackedVector2Array([art.position + Vector2(0, 34), art.position + Vector2(34, 0), art.position + Vector2(52, 0), art.position + Vector2(0, 52)]), Color(Palette.STICKER_DIE_CUT, 0.3))


func _tone(piece: String) -> Color:
	match piece:
		"JAM", "FOAM", "ORDERS", "FIRE", "DARK":
			return _look.trap_color(piece)
		"BOX":
			return _look.box_color.lightened(0.15)
		"WALL", "STALL", "ANY":
			return Palette.VINYL_INK.lightened(0.16)
	return _look.enemy


func _piece(piece: String, at: Vector2) -> void:
	match piece:
		"JAM", "FOAM", "ORDERS", "FIRE", "DARK":
			RaidBoardGlyphs.trap_glyph(self, piece, at, PIECE, Palette.VINYL_INK)
		"BOX":
			RaidBoardGlyphs.solid(self, "LIFT", at, PIECE * 1.25, Palette.VINYL_INK)
		"WALL":
			RaidBoardGlyphs.barrier(self, at, Vector2.UP, PIECE * 2.6, Palette.NOTE_YELLOW)
		"STALL":
			RaidBoardGlyphs.site(self, "MARKET", at, PIECE, Palette.NOTE_YELLOW)
		"ANY":
			for i in 3:
				RaidBoardGlyphs.trap_sticker(self, ["DARK", "FIRE", "FOAM"][i], at + Vector2((i - 1) * 21.0, (i % 2) * 7.0 - 4.0), PIECE * 0.62, _look.trap_color(["DARK", "FIRE", "FOAM"][i]))
		"STUCK":
			for i in 3:
				var p := at + Vector2((i - 1) * 21.0, 0)
				draw_colored_polygon(RaidBoardGlyphs.unit_shape("TROOPER", p, PIECE * 0.42), Palette.STICKER_DIE_CUT)
				draw_arc(p, PIECE * 0.74, 0, TAU, 20, _look.foam, 3.0, true)
		_:
			RaidBoardGlyphs.unit(self, piece, at, PIECE * 0.85, _look.enemy)
