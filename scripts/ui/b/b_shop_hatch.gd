class_name BShopHatch
extends Control
## The shop's hatch: what it sells of implants lies there as things. The one for sale hangs from its rail, those carried lie on its sill, each with its price
## tag (those carried cost the same, so one tag hangs beside the button); one paper tells of the thing that is chosen, or for so long of the one the mouse is on (`tell`), and beside it stands the one button that does it.
## It decides nothing: `picked` says what was pressed, `done` what is wanted. What there is and why something cannot be had comes in with `show_stock`.

signal picked(thing: String)
signal done(move: String)

## Where things are, px of the hatch (394 x 358).
const RAIL_Y := 20.0
const SALE := Rect2(22.0, 42.0, 104.0, 104.0)
const SILL_Y := 330.0
const MINE := Rect2(16.0, 0.0, 362.0, 46.0)
const YOURS_AT := Vector2(14.0, 0.0)
const YOURS_UP := 34.0
const GAP := 6.0
const NOTE_AT := Vector2(160.0, 26.0)
const NOTE_W := 228.0
const NOTE_PAD := 11.0
const NOTE_LEAST := 104.0
const NOTE_MOST := 174.0
## The row under the paper: how far under it, the sticker's slot, the tag beside it.
const VERB_DOWN := 8.0
const VERB_SLOT := Rect2(166.0, 0.0, 128.0, 40.0)
const NOTE_STEPS := 5
const VERB_PX := 19.0
const ROW_MOST := 7
const TAG_X := 308.0
const TAG_UP := 14.0
const REFUSED := 0.45
const LIFT := 1.12
const TILT := 0.05
const SALE_TAG := Vector2(-52.0, -8.0)
const DARK := 0.45

var _things: Dictionary = {}
var _stock: Array[Dictionary] = []
var _chosen := ""
var _note: Control = null
var _verbs: Dictionary = {}
var _tags: Dictionary = {}


func _init() -> void:
	name = "SeamClerk"
	mouse_filter = Control.MOUSE_FILTER_PASS


func _draw() -> void:
	# what is outside is dark; the rail the one for sale hangs from; the sill
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.INK, DARK))
	draw_rect(Rect2(10.0, RAIL_Y, 132.0, 5.0), Palette.TEXT_MID)
	draw_rect(Rect2(0.0, SILL_Y, size.x, size.y - SILL_Y), Palette.INK.lightened(0.16))
	draw_rect(Rect2(0.0, SILL_Y, size.x, 3.0), Palette.INK.lightened(0.42))


## Lays out `stock`: per thing {id, move, verb, chip (func(px, at) -> Control), tag (KraftTag), why (words), title, text, foot, sale}.
func show_stock(stock: Array[Dictionary], chosen: String) -> void:
	_stock = stock
	var mine := stock.filter(func(s: Dictionary) -> bool: return not s["sale"])
	var rows := ceili(mine.size() / float(ROW_MOST))
	var at := 0
	for s in stock:
		if s["sale"]:
			_lay(s, SALE)
			continue
		var step := MINE.size.y + GAP
		_lay(s, Rect2(MINE.position.x + (at % ROW_MOST) * step, SILL_Y - (rows - at / ROW_MOST) * step + GAP, MINE.size.y, MINE.size.y))
		at += 1
	if not mine.is_empty():
		var yours := BShopLook.header_tag("YOURS", Vector2(YOURS_AT.x, SILL_Y - rows * (MINE.size.y + GAP) - YOURS_UP))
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
	b.add_child((s["chip"] as Callable).call(r.size.x, Vector2.ZERO))
	b.modulate.a = REFUSED if s["gone"] else 1.0
	add_child(b)
	var tag := s["tag"] as KraftTag
	tag.position = r.end + SALE_TAG + Vector2(0.0, float(s["taped"])) if s["sale"] else Vector2(TAG_X, 0.0)
	tag.visible = s["sale"]
	add_child(tag)
	_tags[s["id"]] = tag
	b.pressed.connect(func() -> void:
		choose(s["id"])
		picked.emit(s["id"]))
	b.mouse_entered.connect(func() -> void: tell(s))
	b.mouse_exited.connect(func() -> void: tell({}))
	_things[s["id"]] = b
	var v := BVerb.sticker(s["verb"], VerbSticker.Fill.YELLOW, VERB_PX)
	v.name = "Move_" + String(s["move"]).replace(":", "_")
	v.set_meta("move", s["move"])
	v.lock_outside = true
	v.disabled = s["why"] != ""
	v.pressed.connect(func() -> void: done.emit(s["move"]))
	BVerb.seat(v, VERB_SLOT.position, VERB_SLOT.size)
	v.visible = false
	add_child(v)
	_verbs[s["id"]] = v


## Takes thing `id` as the chosen one.
func choose(id: String) -> void:
	_chosen = id
	for k: String in _things:
		var b := _things[k] as Control
		b.scale = Vector2.ONE * (LIFT if k == id else 1.0)
		b.rotation = -TILT if k == id else 0.0
	tell({})


## The paper tells of `s` ({title, text, foot, why}); {}: of the chosen thing again.
func tell(s: Dictionary) -> void:
	if _note != null:
		_note.queue_free()
		_note = null
	var own: bool = s.is_empty() or s.get("id", "") == _chosen
	for t in _stock:  # the sticker stands under the paper only while the paper tells of what it does
		var on: bool = own and t["id"] == _chosen
		(_verbs[t["id"]] as Control).visible = on
		(_tags[t["id"]] as Control).visible = on or t["sale"]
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
	var under := p.position.y + p.size.y + VERB_DOWN
	if _verbs.has(_chosen):
		BVerb.seat(_verbs[_chosen], Vector2(VERB_SLOT.position.x, under), VERB_SLOT.size)
		var tag := _tags[_chosen] as KraftTag
		if tag.position.x == TAG_X:
			tag.position.y = under - TAG_UP
	_note = p
	add_child(p)


## Writes `s` on paper `p`, `less` px smaller than at best; how tall the paper is then.
func _write(p: Panel, s: Dictionary, less: int) -> float:
	for old in p.get_children():
		old.free()
	var y := NOTE_PAD
	var title: String = s["title"]
	var says: String = s["text"]
	if says.to_upper().begins_with(title + ": "):  # the paper is headed with the name already
		says = says.substr(title.length() + 2)
		says = says.substr(0, 1).to_upper() + says.substr(1)
	for row: Array in [[title, UiTheme.LABEL + 2, Palette.INK], [says, UiTheme.CAPTION + 1, Palette.INK], [s.get("foot", ""), UiTheme.CAPTION, Palette.PAPER_INK_SOFT],
			[s.get("why", ""), UiTheme.CAPTION, Palette.PENCIL_THREAT]]:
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
