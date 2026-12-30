class_name CityGood
extends Control
## Something the market sells, held like a photo: its sign, its word, its price.

const WORDS := {"repair": "REPAIR", "recruit": "RECRUIT"} # TR
const SIGNS := {"repair": "HQ", "recruit": "RADIO"}

var look: CityViewLookData
var good: Dictionary = {}
var lit := false
## It cannot be bought now; `poor`: for want of money.
var shut := false
var poor := false


func _init(p_look: CityViewLookData) -> void:
	look = p_look
	size = look.card_size
	pivot_offset = size * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	paint(self, look, good, lit, shut, poor)


## Draws good `g` on `ci`, as big as a card of `lk`.
static func paint(ci: CanvasItem, lk: CityViewLookData, g: Dictionary, is_lit: bool, is_shut: bool, is_poor: bool) -> void:
	var s := lk.card_size
	var all := Rect2(Vector2.ZERO, s)
	var dim := 0.45 if is_shut else 1.0
	var kind := String(g["do"])
	ci.draw_rect(Rect2(Vector2(3, 5), s), lk.card_shade)
	ci.draw_rect(all.grow(3.0), Palette.STICKER_SAFE if is_lit else Palette.STICKER_DIE_CUT.darkened(1.0 - dim))
	ci.draw_rect(all, Palette.VINYL_INK)
	var c := Vector2(s.x * 0.5, s.y * 0.36)
	if kind == "recruit":  # a head and shoulders with a plus: somebody new
		var ink := Palette.CELL_ACID.darkened(1.0 - dim)
		ci.draw_circle(c + Vector2(-6, -10), 10.0, ink, true, -1.0, true)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 22), c + Vector2(-20, 6), c + Vector2(-6, 2), c + Vector2(8, 6), c + Vector2(14, 22)]), ink)
		ci.draw_line(c + Vector2(24, -18), c + Vector2(24, -2), ink, 4.0)
		ci.draw_line(c + Vector2(16, -10), c + Vector2(32, -10), ink, 4.0)
	else:
		RaidBoardGlyphs.site(ci, SIGNS[kind], c, s.x * 0.22, Palette.CELL_PINK.darkened(1.0 - dim))
	ci.draw_string(Palette.display(), Vector2(0, s.y - 32.0), ci.tr(WORDS[kind]), HORIZONTAL_ALIGNMENT_CENTER, s.x, lk.text_name, Palette.TEXT_HI.darkened(1.0 - dim))
	ci.draw_string(Palette.display(), Vector2(0, s.y - 10.0), "$%d" % int(g["price"]), HORIZONTAL_ALIGNMENT_CENTER, s.x, lk.text_name, Palette.CELL_ACID.darkened(1.0 - dim))
	var slash := [PackedVector2Array([Vector2(s.x * 0.24, s.y - 9.0), Vector2(s.x * 0.76, s.y - 23.0)])] if is_poor else []
	PencilSet.show_on(ci, slash, GreasePencilMark.Ink.THREAT, 4)
