class_name BShopHatch
extends Control
## The shop's hatch: what it sells of implants lies there as things. The one for sale hangs from its rail with the price tag that is its button, those carried
## lie on its sill; one paper tells of the thing that is chosen, or for so long of the one the mouse is on (`tell`).
## It decides nothing: `picked` says which thing was pressed. What there is comes in with `show_stock`.

signal picked(thing: String)

## Where things are, px of the hatch (394 x 358).
const RAIL_Y := 20.0
const SALE := Rect2(22.0, 42.0, 104.0, 104.0)
const SILL_Y := 330.0
const MINE := Rect2(16.0, 0.0, 362.0, 46.0)
const YOURS_AT := Vector2(14.0, 0.0)
const YOURS_UP := 34.0
const GAP := 6.0
const NOTE_AT := Vector2(180.0, 26.0)
const NOTE_W := 210.0
const NOTE_PAD := 11.0
const NOTE_LEAST := 104.0
const NOTE_MOST := 216.0
const NOTE_STEPS := 5
const LIFT := 1.12
const TILT := 0.05
## The tag's knot under the one for sale: from its foot on the left.
const SALE_TAG := Vector2(6.0, -4.0)
## Its frame where no room stands behind it: the lintel, the posts, the shutter rolled half up.
const LINTEL := 14.0
const POST := 9.0
const SLATS := 9
const SHUT := 0.52
const DARK := 0.45

var _things: Dictionary = {}
var _stock: Array[Dictionary] = []
var _chosen := ""
var _note: Control = null
## Nothing behind the page gives the hatch its frame: it draws its own.
var framed := false


func _init() -> void:
	name = "SeamClerk"
	mouse_filter = Control.MOUSE_FILTER_PASS


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.INK, DARK))
	if framed:
		var steel := Palette.INK.lightened(0.16)
		var high := size.y * SHUT / SLATS
		for i in SLATS:
			draw_rect(Rect2(0.0, i * high, size.x, high - 1.5), Palette.INK.lightened(0.10 if i % 2 == 0 else 0.06))
		draw_rect(Rect2(0.0, SLATS * high, size.x, 4.0), Palette.STICKER_PINK.darkened(0.45))
		draw_rect(Rect2(-POST, -LINTEL, size.x + POST * 2.0, LINTEL + 6.0), steel)
		for x: float in [-POST, size.x - 2.0]:
			draw_rect(Rect2(x, 0.0, POST + 2.0, size.y), steel)
			draw_rect(Rect2(x, 0.0, 1.5, size.y), Palette.INK.lightened(0.42))
	draw_rect(Rect2(10.0, RAIL_Y, 132.0, 5.0), Palette.TEXT_MID)
	draw_rect(Rect2(0.0, SILL_Y, size.x, size.y - SILL_Y), Palette.INK.lightened(0.16))
	draw_rect(Rect2(0.0, SILL_Y, size.x, 3.0), Palette.INK.lightened(0.42))


## Lays out `stock`: per thing {id, chip (func(px, at) -> Control), button (BTakeTag, null for what is carried), title, text, foot, sale, taped}.
func show_stock(stock: Array[Dictionary], chosen: String) -> void:
	_stock = stock
	var mine := stock.filter(func(s: Dictionary) -> bool: return not s["sale"])
	var step := minf(MINE.size.y + GAP, MINE.size.x / maxf(mine.size(), 1.0))  # one row, however many
	var at := 0
	for s in stock:
		if s["sale"]:
			_lay(s, SALE)
			continue
		_lay(s, Rect2(MINE.position.x + at * step, SILL_Y - step + GAP, step - GAP, step - GAP))
		at += 1
	if not mine.is_empty():
		var yours := BShopLook.header_tag("YOURS", Vector2(YOURS_AT.x, SILL_Y - step - YOURS_UP))
		yours.name = "YoursTag"
		add_child(yours)
	choose(chosen if _things.has(chosen) else stock[0]["id"] if not stock.is_empty() else "")


func _lay(s: Dictionary, r: Rect2) -> void:
	var b := Button.new()
	b.name = "Thing_%s" % String(s["id"]).replace(":", "_")
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for key in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	b.position = r.position
	b.size = r.size
	b.pivot_offset = r.size * 0.5
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var chip := (s["chip"] as Callable).call(r.size.x, Vector2.ZERO) as Control
	if s.get("dark", false):
		chip.modulate = BOfferView.dimmed(BOfferView.TOO_DEAR)
	b.add_child(chip)
	add_child(b)
	var tag := s["button"] as BTakeTag
	if tag != null:
		tag.hang_at(Vector2(r.position.x, r.end.y) + SALE_TAG + Vector2(0.0, float(s["taped"])))
		add_child(tag)
	b.pressed.connect(func() -> void:
		choose(s["id"])
		picked.emit(s["id"]))
	b.mouse_entered.connect(func() -> void: tell(s))
	b.mouse_exited.connect(func() -> void: tell({}))
	_things[s["id"]] = b


## Takes thing `id` as the chosen one.
func choose(id: String) -> void:
	_chosen = id
	for k: String in _things:
		var b := _things[k] as Control
		b.scale = Vector2.ONE * (LIFT if k == id else 1.0)
		b.rotation = -TILT if k == id else 0.0
	tell({})


## The paper tells of `s` ({title, text, foot}); {}: of the chosen thing again.
func tell(s: Dictionary) -> void:
	if _note != null:
		_note.queue_free()
		_note = null
	if s.is_empty():
		for t in _stock:
			if t["id"] == _chosen:
				s = t
	if s.is_empty():
		return
	var p := Panel.new()
	p.name = "ClerkNote"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.NOTE_YELLOW
	sb.shadow_color = Color(Palette.INK, 0.5)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(2.0, 4.0)
	p.add_theme_stylebox_override(&"panel", sb)
	for less in NOTE_STEPS:  # a long text is written smaller
		if _write(p, s, less) <= NOTE_MOST:
			break
	p.position = NOTE_AT
	p.rotation = 0.012
	_note = p
	add_child(p)


## Writes `s` on paper `p`, `less` px smaller than at best; how tall the paper is then.
func _write(p: Panel, s: Dictionary, less: int) -> float:
	for old in p.get_children():
		old.free()
	var y := NOTE_PAD
	var title: String = s["title"]
	var says: String = s["text"]
	for row: Array in [[title, UiTheme.LABEL + 2, Palette.INK], [says, UiTheme.CAPTION + 1, Palette.INK], [s.get("foot", ""), UiTheme.CAPTION, Palette.PAPER_INK_SOFT]]:
		if String(row[0]) == "":
			continue
		var px := UiTheme.font_px(row[1]) - less
		var l := BNotebookLook.label(row[0], Palette.hand(), px, row[2], true)
		var w := NOTE_W - NOTE_PAD * 2.0
		var tall := Palette.hand().get_multiline_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, w, px, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y
		tall += l.get_theme_constant(&"line_spacing") * roundf(tall / Palette.hand().get_height(px))
		l.position = Vector2(NOTE_PAD, y)
		l.custom_minimum_size = Vector2(w, tall)
		l.size = l.custom_minimum_size
		p.add_child(l)
		y += tall + 3.0
	p.size = Vector2(NOTE_W, maxf(NOTE_LEAST, y + NOTE_PAD - 3.0))
	return p.size.y
