class_name CityViewHud
extends Control
## Lab: what keeps its place on the screen: the Heat line with the raid lines on it, the hand of photos, the verb.

const BAR := Rect2(340, 22, 560, 20)
## Kept free for the panels' three stickers (pause, HQ, crew), in every mode.
const PANELS := Rect2(926, 0, 152, 52)
const LINES: Array[int] = [25, 50, 75, 100]
const HAND := Vector2(40, 584)
const HAND_STEP := 112.0

var state: Dictionary = {}
var _kids: Array[Node] = []


func _init() -> void:
	name = "Hud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_state(p_state: Dictionary) -> void:
	state = p_state
	for n in _kids:
		n.queue_free()
	_kids.clear()
	var i := 0
	for p: Dictionary in state["crew"]:
		var there := int(p.get("site", 0)) != 0
		if there and state.get("locked_as", "hand") == "gone":
			continue
		var c := CityPhoto.new(p, 1.0 if (state["crew"] as Array).size() < 5 else 0.9, [-2.5, 1.5, -1.0, 2.0][i % 4])
		c.away = there
		c.place = String(p.get("place", ""))
		c.empty = there and state.get("locked_as", "hand") == "slot" or p.get("held", false)
		if c.empty:
			c.rotation = 0.0
			if p.get("held", false):
				c.place = ""
		c.lost = p.get("lost", false)
		c.lit = p.get("chosen", false)
		c.position = HAND + Vector2(i * HAND_STEP, 14.0 if there and not c.empty else (-22.0 if c.lit else 0.0))
		_add(c)
		i += 1
	if state.get("verb", "") != "":
		var go := RaidSticker.new(state["verb"], UiTheme.DISPLAY)
		_add(go)
		go.position = Vector2(1255 - go.size.x, 640)
	for card: Array in state.get("market", []):
		var t := _Card.new(card)
		t.position = HAND + Vector2(i * HAND_STEP, -22.0 if card[3] else 0.0)
		_add(t)
		i += 1
	queue_redraw()


## Lab: something to buy, held like a photo. card = [word, glyph, price, lifted].
class _Card extends Control:
	var card: Array

	func _init(p_card: Array) -> void:
		card = p_card
		size = CityPhoto.SIZE

	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(Vector2(3, 5), size), Color(0, 0, 0, 0.6))
		draw_rect(all.grow(3.0), Palette.PENCIL_PLAN if card[3] else Palette.STICKER_DIE_CUT)
		draw_rect(all, Palette.TERMINAL_BG)
		RaidBoardGlyphs.site(self, card[1], Vector2(size.x * 0.5, 44), 22.0, Palette.CELL_PINK if card[1] == "HQ" else Palette.CELL_ACID)
		draw_string(Palette.display(), Vector2(0, 92), card[0], HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Palette.TEXT_HI)
		draw_string(Palette.display(), Vector2(0, 114), "$%d" % card[2], HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Palette.CELL_ACID)


func _add(n: Control) -> void:
	add_child(n)
	_kids.append(n)


func _draw() -> void:
	if state.is_empty():
		return
	var heat := int(state["heat"])
	var add := int(state.get("add", 0))
	var font := Palette.display()
	var next := 100
	for l in LINES:
		if l > heat:
			next = mini(next, l)
	var at := func(v: float) -> float: return BAR.position.x + BAR.size.x * minf(v, 100.0) / 100.0
	draw_rect(BAR.grow(5.0), Color(Palette.VINYL_EXTRUDE, 0.94))
	draw_rect(BAR, Color("#2b1b1a"))
	draw_rect(Rect2(BAR.position, Vector2(at.call(heat) - BAR.position.x, BAR.size.y)), Palette.HEAT_FLAGGED)
	var over := heat + add >= next and add > 0
	for i in range(0, int(at.call(heat + add) - at.call(heat)), 9):  # what this run adds: hatched
		var x: float = at.call(heat) + i
		draw_colored_polygon(PackedVector2Array([Vector2(x, BAR.end.y), Vector2(x + 5, BAR.end.y), Vector2(x + 10, BAR.position.y), Vector2(x + 5, BAR.position.y)]), Palette.PENCIL_PLAN)
	for l in LINES:
		var x: float = at.call(l)
		var here := l == next
		draw_line(Vector2(x, BAR.position.y - 7), Vector2(x, BAR.end.y + 7), Palette.TEXT_HI if here else Palette.TEXT_LO, 4.0 if here else 2.0)
		if not here and l > heat:
			RaidBoardGlyphs.unit(self, "TROOPER", Vector2(x, BAR.end.y + 16), 5.0, Palette.PENCIL_THREAT.darkened(0.35))
		if here:  # the raid's own sign, as on the raid board
			var m := Vector2(x, BAR.end.y + 19)
			RaidBoardGlyphs.unit(self, "TROOPER", m, 9.0, Palette.PENCIL_THREAT)
			_text(font, "RAID AT %d" % l, m + Vector2(17 if l < 100 else -106, 7), 18, Palette.TEXT_HI if not over else Palette.PENCIL_THREAT)
	draw_rect(Rect2(HAND.x - 10, 520, 180.0 if state.has("market") else 132.0, 36), Color(Palette.VINYL_EXTRUDE, 0.8))
	for k in 2:  # what is in the hand: people, or what money buys
		var on := (k == 1) == state.has("market")
		_text(font, ["SEND", "MARKET"][k], Vector2(HAND.x + k * 62.0, 700.0 + 14.0 - 170.0), 18, Palette.TEXT_HI if on else Palette.TEXT_LO)
		if on:
			draw_line(Vector2(HAND.x + k * 62.0, 550), Vector2(HAND.x + k * 62.0 + [38.0, 54.0][k], 550), Palette.CELL_PINK, 3.0)
	if state.has("market"):
		_text(font, "$%d" % int(state.get("money", 200)), Vector2(HAND.x + 150.0, 544), 18, Palette.CELL_ACID)
	for k in 3:  # stand-ins: their design is the panels group's
		var r := Rect2(PANELS.position.x + 4 + k * 50.0, -4, 44, 48)
		draw_rect(r, Color(Palette.VINYL_EXTRUDE, 0.9))
		draw_rect(r, Palette.TEXT_LO, false, 2.0)
		_text(font, ["ESC", "H", "C"][k], Vector2(r.position.x + [10.0, 17.0, 17.0][k], 32), 17, Palette.TEXT_MID)
	_text(font, "HEAT", Vector2(BAR.position.x - 104, BAR.end.y - 1), 20, Palette.TEXT_MID)
	_text(font, str(heat), Vector2(BAR.position.x - 56, BAR.end.y + 4), 32, Palette.HEAT_FLAGGED)
	if add > 0:
		_text(font, "+%d" % add, Vector2(BAR.position.x - 54, BAR.end.y + 28), 21, Palette.PENCIL_PLAN)


func _text(font: Font, words: String, at: Vector2, px: int, color: Color) -> void:
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Palette.VINYL_EXTRUDE)
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
