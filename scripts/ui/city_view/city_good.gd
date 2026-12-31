class_name CityGood
extends Control
## Something the market sells, held like a photo: its sign, its word, its price. A good with a `piece` is one for a raid: its glyph and its own `word`.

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
	var word := String(g["word"]) if g.has("piece") else ci.tr(WORDS[kind])
	if g.has("piece"):
		var board := RaidBoardView.LOOK
		var wall: bool = g["piece"] == RaidBShop.ROADBLOCK
		var tone := (board.border if wall else board.trap_color(g["piece"])).darkened(1.0 - dim)
		ci.draw_rect(Rect2(0, c.y - s.y * 0.24, s.x, s.y * 0.48), tone)
		if wall:
			RaidBoardGlyphs.barrier(ci, c, Vector2.UP, s.x * 0.6, Palette.NOTE_YELLOW.darkened(1.0 - dim))
		else:
			RaidBoardGlyphs.piece(ci, g["piece"], c, s.x * 0.22, Palette.VINYL_INK)
	elif kind == "recruit":  # a head and shoulders with a plus: somebody new
		var ink := Palette.CELL_ACID.darkened(1.0 - dim)
		ci.draw_circle(c + Vector2(-6, -10), 10.0, ink, true, -1.0, true)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 22), c + Vector2(-20, 6), c + Vector2(-6, 2), c + Vector2(8, 6), c + Vector2(14, 22)]), ink)
		ci.draw_line(c + Vector2(24, -18), c + Vector2(24, -2), ink, 4.0)
		ci.draw_line(c + Vector2(16, -10), c + Vector2(32, -10), ink, 4.0)
	else:
		RaidBoardGlyphs.site(ci, SIGNS[kind], c, s.x * 0.22, Palette.CELL_PINK.darkened(1.0 - dim))
	var px := lk.text_name
	while px > lk.text_small and Palette.display().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > s.x - 8.0:
		px -= 1
	ci.draw_string(Palette.display(), Vector2(0, s.y - 32.0), word, HORIZONTAL_ALIGNMENT_CENTER, s.x, px, Palette.TEXT_HI.darkened(1.0 - dim))
	ci.draw_string(Palette.display(), Vector2(0, s.y - 10.0), "$%d" % int(g["price"]), HORIZONTAL_ALIGNMENT_CENTER, s.x, lk.text_name, Palette.CELL_ACID.darkened(1.0 - dim))
	var slash := [PackedVector2Array([Vector2(s.x * 0.24, s.y - 9.0), Vector2(s.x * 0.76, s.y - 23.0)])] if is_poor else []
	PencilSet.show_on(ci, slash, GreasePencilMark.Ink.THREAT, 4)
