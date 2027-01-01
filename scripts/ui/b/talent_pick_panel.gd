class_name TalentPickPanel
extends Control
## PTT2b (designer 2026-11-29): the level-up pick, an open notebook over the screen it opens on. Left: the operative's offer (3 signatures for the
## core, or 3 sticker sheets), the chosen one with our pen round it, and under it all the words of the talent under the pointer. Right: the wheel, where
## the chosen entry's stickers are placed by drag (or click a sticker, click a segment). On a wheel2 wheel a chosen entry lies in its free places at
## once, each new place with our pen round it: what changes is seen before CONFIRM, and can be moved. CONFIRM sends the pick
## move (`talent:OP@I` for a signature, `talent:OP@I@PLACE` for a sheet); the rules refuse an illegal placement as ever. A view: it
## changes no state. Signals up: `intent(move)`, `closed`.

signal intent(move: String)
signal closed

const SCRIM_A := 0.62
const PAD := Vector2(26.0, 18.0)
const HEAD_PX := 20
## The sets: where they begin, the room between two, how far the pen goes round the chosen one.
const SETS_Y := 62.0
const SETS_GAP := 20.0
## How large the stickers of a set may be (local px per kit png px): as large as three stand beside each other.
const STICKER_K := 0.5
const ROUND := Vector2(12.0, 9.0)
## The words of the pointed talent: the room over them, the size of its name and of the words, which shrink rather than be cut.
const WORDS_GAP := 20.0
const NAME_PX := 22
const WORDS_PX := 20
const WORDS_LEAST := 13
## The foot of the pages with the stickers, their places as on every page of the notebook.
const FOOT := 64.0
const LATER_AT := Vector2(40.0, 52.0)
const DISCARD_AT := Vector2(160.0, 52.0)
const SMALL := Vector2(100.0, 32.0)
const CONFIRM_ROOM := Vector2(170.0, 46.0)
const CONFIRM_PX := 24.0
const SMALL_PX := 15.0
const WHEEL_Y := 44.0
const NEW_PX := 3.0
const HOW := "Drag them onto the wheel"
const FULL := "No room: drag each over an old one"
const MOVE := "Drag one to move it"

var content: RaidContent = null
var rec: Dictionary = {}
var wheel: TalentWheelView = null
var choice: int = -1
var _tiles: Array[Control] = []
var _confirm: VerbSticker = null
var _book: NotebookBook = null
var _in_order: VerbSticker = null
var _how: Label = null
## The pen round the chosen set; the name and the words of the talent under the pointer (`told`), and where they begin.
var _round: Control = null
var _name_line: Label = null
var _words: Label = null
var told := ""
var _words_y := 0.0
var _news: Control = null
var _bench: Callable = Callable()
## SY17: the campaign lever sheetFull as the rules read it; at 1 the sheet of a full ring offers DISCARD (`talent:OP@skip`).
var sheet_full: int = 0
## PTT2: the raid operative's page reads the raid line of a wheel2 sticker first (the netrun line first elsewhere).
var raid_first: bool = false


func _init() -> void:
	name = "TalentPickPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


## Call Down: the content, the operative's raid record (id, cs, cls, wheel, offers, tal) and the BENCH test of a talent id.
func setup(k: RaidContent, p_rec: Dictionary, bench_of: Callable = Callable(), p_sheet_full: int = 0) -> TalentPickPanel:
	content = k
	rec = p_rec
	_bench = bench_of
	sheet_full = p_sheet_full
	_build()
	if not (rec["offers"] as Array).is_empty() and not ((rec["offers"] as Array)[0] as Array).is_empty():
		select(0)
	return self


## Opens the pick over `host` (one at a time): `send` is called with the pick move, then the panel closes. Returns the panel.
static func open(host: Control, k: RaidContent, p_rec: Dictionary, bench_of: Callable, sheet_full: int, send: Callable, p_raid_first: bool = false) -> TalentPickPanel:
	var old: Node = host.get_node_or_null("TalentPickPanel")
	if old != null:
		return old as TalentPickPanel
	var p := TalentPickPanel.new()
	p.raid_first = p_raid_first
	p.setup(k, p_rec, bench_of, sheet_full)
	host.add_child(p)
	p.intent.connect(func(m: String) -> void:
		p.queue_free()
		send.call(m))
	p.closed.connect(p.queue_free)
	return p


## The waiting offer's entries (the first offer of the record).
func entries() -> Array:
	var o: Array = rec.get("offers", [])
	return o[0] if not o.is_empty() else []


## Chooses entry `i`: its stickers lie in the free places of a wheel2 wheel, else in the tray (a signature sits on the core).
func select(i: int) -> void:
	if i < 0 or i >= entries().size():
		return
	choice = i
	wheel.begin_place(entries()[i])
	if _w2():
		wheel.place_in_order()
	for n in _tiles.size():
		(_tiles[n] as TalentOfferTile).on = n == choice
	_go_round(_tiles[i] as TalentOfferTile)
	tell(String(entries()[i]["k"]))
	_sync()


## The pen round the chosen set.
func _go_round(tile: TalentOfferTile) -> void:
	if _round != null:
		_round.free()
	var r := tile.laid()
	_round = NotebookPieces.circle(Rect2(tile.position + r.position, r.size).grow_individual(ROUND.x, ROUND.y, ROUND.x, ROUND.y), NotebookPieces.PEN, choice + 1)
	_book.left_page.add_child(_round)


## All the words of talent `id` under the sets; "": those of the chosen set's first.
func tell(id: String) -> void:
	told = id if id != "" or choice < 0 else String(entries()[choice]["k"])
	_name_line.text = _name(told).to_upper()
	_words.text = words_of(told)
	var px := WORDS_PX
	var room := _words_room()
	while px > WORDS_LEAST and words_high(_words.text, px) > room.y:
		px -= 1
	_words.add_theme_font_size_override("font_size", px)
	_words.size = room


func _words_room() -> Vector2:
	return Vector2(_book.left_page.size.x - PAD.x * 2.0, _book.left_page.size.y - FOOT - _words_y - NAME_PX * 1.4)


## How high `text` is at `px` in the room there is.
func words_high(text: String, px: int) -> float:
	return Palette.hand().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, _words_room().x, px).y


## What talent `id` does: on a netrun and in a raid, the raid first on the raid page.
func words_of(id: String) -> String:
	if _w2():
		return TalentW2Text.text(id, raid_first)
	return ContentText.t(content.talents.get(id), "text") if content.talents.has(id) else ""


## PTT2 (wheel2): what entry `i`'s stickers do, one block each (the netrun line first; the raid line first on the raid page).
func detail_text(i: int) -> String:
	if not _w2() or i < 0 or i >= entries().size():
		return ""
	var blocks: PackedStringArray = PackedStringArray()
	for id in TalentWheel.stickers(entries()[i]):
		blocks.append("%s\n%s" % [_name(String(id)).to_upper(), words_of(String(id))])
	return "\n\n".join(blocks)


## The move CONFIRM would send ("" while the placement is not complete).
func move_text() -> String:
	if choice < 0 or not wheel.is_complete():
		return ""
	var pl: String = wheel.placement_text()
	return "talent:%d@%d%s" % [int(rec["id"]), choice, ("@" + pl) if pl != "" else ""]


## SY17: the discard move (`talent:OP@skip`) while the rules allow it (a sheet whose ring is full, sheetFull 1), else "".
func skip_move() -> String:
	var wy: Dictionary = TalentWheel2.why_skip(rec, sheet_full) if _w2() else TalentWheel.why_skip(rec, sheet_full)
	return "talent:%d@skip" % int(rec["id"]) if wy.is_empty() else ""


## PTT2: the operative's wheel is a wheel2 wheel.
func _w2() -> bool:
	return TalentWheel2.is_w2(rec.get("wheel"))


func _build() -> void:
	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.color = Color(Palette.INK, SCRIM_A)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	_book = NotebookBook.new(0.0, true)
	add_child(_book)
	_seat()
	_offer_page(_book.left_page)
	_wheel_page(_book.right_page)


## The book lies where the ROSTER's does, in the middle.
func _seat() -> void:
	if _book != null:
		_book.position = ((size - _book.size) * 0.5).round()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_seat()


func _head(page: Control, words: String) -> Label:
	var l := NotebookPieces.pen(words, HEAD_PX)
	l.position = PAD
	var line := NotebookPieces.highlight(Vector2(l.size.x + 16.0, l.size.y * 0.7), 0, -1.0)
	line.position = PAD + Vector2(-6.0, l.size.y * 0.2)
	page.add_child(line)
	page.add_child(l)
	return l


func _offer_page(page: Control) -> void:
	_head(page, "LEVEL UP: %s" % String(rec.get("cs", "")).to_upper())
	var y := SETS_Y
	var es: Array = entries()
	var k := STICKER_K
	for e: Dictionary in es:  # all sets in one size
		k = minf(k, TalentOfferTile.fitting(PackedStringArray(TalentWheel.stickers(e)), page.size.x - PAD.x * 2.0, STICKER_K))
	for i in es.size():
		var t: TalentOfferTile = _tile(i, es[i], page.size.x - PAD.x * 2.0, k)
		t.position = Vector2(PAD.x, y)
		t.size = t.custom_minimum_size
		_tiles.append(t)
		page.add_child(t)
		y += t.size.y + SETS_GAP
	_words_y = y + WORDS_GAP
	_name_line = NotebookPieces.pen("", NAME_PX, page.size.x - PAD.x * 2.0)
	_name_line.name = "TalentName"
	_name_line.position = Vector2(PAD.x, _words_y)
	page.add_child(_name_line)
	_words = NotebookPieces.pen("", WORDS_PX, page.size.x - PAD.x * 2.0)
	_words.name = "TalentWords"
	_words.position = Vector2(PAD.x, _words_y + NAME_PX * 1.4)
	_words.mouse_filter = MOUSE_FILTER_IGNORE
	page.add_child(_words)
	var later := _small("LATER", "LaterSticker", LATER_AT)
	later.pressed.connect(func() -> void: closed.emit())
	if skip_move() != "":  # SY17: a sheet for a full ring may be thrown away (the whole offer; the wheel stays as it is)
		var discard := _small("DISCARD", "DiscardSticker", DISCARD_AT)
		discard.pressed.connect(func() -> void: intent.emit(skip_move()))


## A white sticker at the foot of the book, `at` from its left lower corner.
func _small(word: String, called: String, at: Vector2) -> VerbSticker:
	var b: VerbSticker = BVerb.sticker(word, VerbSticker.Fill.WHITE, SMALL_PX, 0.0)
	b.name = called
	BVerb.seat(b, Vector2(at.x, _book.size.y - at.y), SMALL)
	_book.add_child(b)
	return b


func _wheel_page(page: Control) -> void:
	_how = NotebookPieces.pen(HOW, HEAD_PX)
	_how.name = "How"
	_how.position = PAD
	page.add_child(_how)
	wheel = TalentWheelView.new()
	wheel.name = "Wheel"
	wheel.position = Vector2(0.0, WHEEL_Y)
	wheel.size = Vector2(page.size.x, page.size.y - WHEEL_Y - FOOT)
	page.add_child(wheel)
	wheel.setup(content, rec, TalentWheelView.Mode.PLACE)
	wheel.bench_of = _bench
	wheel.fixed = sheet_full
	wheel.placement_changed.connect(_sync)
	wheel.pointed.connect(tell)
	_news = Control.new()
	_news.name = "New"
	_news.mouse_filter = MOUSE_FILTER_IGNORE
	_news.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_news.draw.connect(_draw_new)
	wheel.add_child(_news)
	_in_order = _small("IN ORDER", "InOrderSticker", Vector2(_book.right_page_rect().position.x + PAD.x, LATER_AT.y))
	_in_order.pressed.connect(func() -> void: wheel.place_in_order())
	_confirm = BVerb.sticker("CONFIRM", VerbSticker.Fill.YELLOW, CONFIRM_PX, 0.0)
	_confirm.name = "ConfirmSticker"
	BVerb.seat(_confirm, _book.right_page_rect().end - CONFIRM_ROOM - Vector2(PAD.x, 10.0), CONFIRM_ROOM)
	_confirm.pressed.connect(func() -> void:
		var m: String = move_text()
		if m != "":
			intent.emit(m))
	_book.add_child(_confirm)


## Our pen round each place the chosen set fills.
func _draw_new() -> void:
	for c in wheel.placed:
		if c == TalentWheelGeom.NONE or c == wheel.held:
			continue
		var line := wheel.place_shape(c)
		if line.size() > 2:
			line.append(line[0])
			_news.draw_polyline(line, NotebookPieces.PEN, NEW_PX, true)


## No free places for the set: each of its stickers takes the place of another.
func _full() -> bool:
	return _w2() and TalentWheel2.placement(rec["wheel"], "").is_empty()


func _sync() -> void:
	if _confirm == null:
		return
	var whole := move_text() != ""
	_confirm.disabled = not whole
	_in_order.visible = not whole and not _full()
	_how.text = (HOW if not _full() else FULL) if not whole else "" if wheel.placement_text() == "" else MOVE
	_news.queue_redraw()


## One offer entry as a paper tile: the names of its stickers (the sheet's MAJOR, then its MINORs). Click chooses it.
func _tile(i: int, e: Dictionary, wide: float, k: float) -> TalentOfferTile:
	var ids: PackedStringArray = PackedStringArray()
	var names: PackedStringArray = PackedStringArray()
	for id in TalentWheel.stickers(e):
		ids.append(String(id))
		names.append(_name(String(id)))
	var tile: TalentOfferTile = TalentOfferTile.new().setup(ids, names, wide, k)
	tile.name = "Offer_%d" % i
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.chosen.connect(func() -> void: select(i))
	tile.pointed.connect(tell)
	# right-click on a tile looks up its MAJOR / signature
	ArchiveLookup.tag(tile, ArchiveLookup.TALENTS, String(e["k"]))
	return tile


func _name(id: String) -> String:
	if _w2():
		return TalentW2Text.name_of(id)
	var t: BTalentData = content.talents.get(id) as BTalentData
	return ContentText.t(t, "display_name") if t != null else id


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		accept_event()
		closed.emit()

