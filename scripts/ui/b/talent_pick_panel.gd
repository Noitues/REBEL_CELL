class_name TalentPickPanel
extends Control
## PTT2b (designer 2026-11-29): the level-up pick. Over the screen it opens on: the operative's offer (3 signatures for the core, or 3
## sticker sheets for the next ring) as tiles on the left; the wheel on the right, where the chosen entry's stickers are placed by drag
## (or click a sticker, click a segment) with the seams of the finished wheel drawn before anything is confirmed. CONFIRM sends the pick
## move (`talent:OP@I` for a signature, `talent:OP@I@PLACE` for a sheet); the rules refuse an illegal placement as ever. A view: it
## changes no state. Signals up: `intent(move)`, `closed`.

signal intent(move: String)
signal closed

const CARD := Vector2(880.0, 560.0)
const CARD_W2 := Vector2(1040.0, 650.0)
const PAD := 18.0
const LIST_W := 230.0
const LIST_W_W2 := 320.0
const DETAIL_PX := 11
const DETAIL_H := 110.0
const SCRIM_A := 0.62
const LOCK_PAD_SPACES := 3  ## every verb of the panel can grey out: blank room at the end of its word for the lock badge on the corner
const PAPER_SHADOW := 8.0
const PAPER_SHADOW_A := 0.5
const TAPE_K := 0.5  ## the kit tape png is 2x game px
const TAPE_DEG := 6.0

var content: RaidContent = null
var rec: Dictionary = {}
var wheel: TalentWheelView = null
var choice: int = -1
var _tiles: Array[Control] = []
var _confirm: VerbSticker = null
var _detail: Label = null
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


## Chooses entry `i`: its stickers lie in the tray (a signature sits on the core).
func select(i: int) -> void:
	if i < 0 or i >= entries().size():
		return
	choice = i
	wheel.begin_place(entries()[i])
	for n in _tiles.size():
		(_tiles[n] as TalentOfferTile).on = n == choice
	if _detail != null:
		_detail.text = detail_text(i)
	_sync()


## PTT2 (wheel2): what entry `i`'s stickers do, one block each (the netrun line first; the raid line first on the raid page).
func detail_text(i: int) -> String:
	if not _w2() or i < 0 or i >= entries().size():
		return ""
	var blocks: PackedStringArray = PackedStringArray()
	for id in TalentWheel.stickers(entries()[i]):
		blocks.append("%s\n%s" % [TalentW2Text.name_of(String(id)).to_upper(), TalentW2Text.text(String(id), raid_first)])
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


func _card() -> Vector2:
	return CARD_W2 if _w2() else CARD


func _list_w() -> float:
	return LIST_W_W2 if _w2() else LIST_W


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
	var card := PanelContainer.new()
	card.name = "Card"
	card.custom_minimum_size = _card()
	card.size = _card()
	var sb := StyleBoxEmpty.new()
	sb.set_content_margin_all(PAD)
	card.add_theme_stylebox_override("panel", sb)
	card.draw.connect(_draw_paper.bind(card))
	var mid := CenterContainer.new()
	mid.name = "Centre"
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mid)
	mid.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(PAD))
	card.add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(_list_w(), 0.0)
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)
	var head: Label = NotebookPieces.pen("%s: %s" % ["TALENT", String(rec.get("cs", "")).to_upper()], 20, _list_w())
	left.add_child(head)
	var es: Array = entries()
	for i in es.size():
		var t: Control = _tile(i, es[i])
		_tiles.append(t)
		left.add_child(t)
	if _w2():
		_detail = Label.new()
		_detail.name = "Detail"
		_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.custom_minimum_size = Vector2(_list_w() - 14.0, 0.0)
		_detail.add_theme_font_override("font", Palette.hand())
		_detail.add_theme_font_size_override("font_size", DETAIL_PX)
		_detail.add_theme_color_override("font_color", Palette.INK)
		_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sc := ScrollContainer.new()  # long sticker texts scroll: the buttons below stay on the card
		sc.name = "DetailScroll"
		sc.custom_minimum_size = Vector2(_list_w(), DETAIL_H)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.add_child(_detail)
		left.add_child(sc)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(sp)
	var in_order: VerbSticker = BVerb.sticker(_padded("IN ORDER"), VerbSticker.Fill.WHITE, 14.0, 0.0)
	in_order.name = "InOrderSticker"
	in_order.pressed.connect(func() -> void: wheel.place_in_order())
	left.add_child(in_order)
	_confirm = BVerb.sticker(_padded("CONFIRM"), VerbSticker.Fill.YELLOW, 16.0, 0.0)
	_confirm.name = "ConfirmSticker"
	_confirm.pressed.connect(func() -> void:
		var m: String = move_text()
		if m != "":
			intent.emit(m))
	left.add_child(_confirm)
	var last := HBoxContainer.new()  # side by side: under one another LATER fell out of the picture
	last.add_theme_constant_override("separation", 10)
	left.add_child(last)
	if skip_move() != "":  # SY17: a sheet for a full ring may be thrown away (the whole offer; the wheel stays as it is)
		var discard: VerbSticker = BVerb.sticker(_padded("DISCARD"), VerbSticker.Fill.WHITE, 14.0, 0.0)
		discard.name = "DiscardSticker"
		discard.pressed.connect(func() -> void: intent.emit(skip_move()))
		last.add_child(discard)
	var later: VerbSticker = BVerb.sticker(_padded("LATER"), VerbSticker.Fill.WHITE, 14.0, 0.0)
	later.name = "LaterSticker"
	later.pressed.connect(func() -> void: closed.emit())
	last.add_child(later)
	for b: Control in last.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wheel = TalentWheelView.new()
	wheel.name = "Wheel"
	wheel.custom_minimum_size = Vector2(_card().x - _list_w() - PAD * 3.0, _card().y - PAD * 2.0)
	wheel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wheel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(wheel)
	wheel.setup(content, rec, TalentWheelView.Mode.PLACE)
	wheel.bench_of = _bench
	wheel.fixed = sheet_full
	wheel.placement_changed.connect(_sync)


func _sync() -> void:
	if _confirm != null:
		_confirm.disabled = move_text() == ""


## One offer entry as a paper tile: the names of its stickers (the sheet's MAJOR, then its MINORs). Click chooses it.
func _tile(i: int, e: Dictionary) -> Control:
	var ids: PackedStringArray = PackedStringArray()
	var names: PackedStringArray = PackedStringArray()
	for id in TalentWheel.stickers(e):
		ids.append(String(id))
		names.append(_name(String(id)))
	var tile: TalentOfferTile = TalentOfferTile.new().setup(ids, names, _list_w())
	tile.name = "Offer_%d" % i
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.chosen.connect(func() -> void: select(i))
	# right-click on a tile looks up its MAJOR / signature
	ArchiveLookup.tag(tile, ArchiveLookup.TALENTS, String(e["k"]))
	return tile


## KVG5: the card is taped paper: a drop shadow, the paper, the kit's tape strips across the top corners (no outline, no rim).
func _draw_paper(card: Control) -> void:
	var r := Rect2(Vector2.ZERO, card.size)
	card.draw_rect(Rect2(r.position + Vector2(PAPER_SHADOW, PAPER_SHADOW), r.size), Color(Palette.SHADOW, PAPER_SHADOW_A))
	card.draw_rect(r, Palette.PAPER)
	var tp: Texture2D = TalentWheelUi.texture("tray/tape.png") if TalentWheelUi.on() else null
	if tp == null:
		return
	var ts: Vector2 = tp.get_size() * TAPE_K
	for sgn in [-1.0, 1.0]:
		var c := Vector2(r.size.x * (0.5 + 0.5 * sgn) - sgn * ts.x * 0.15, ts.y * 0.2)
		card.draw_set_transform(c, deg_to_rad(TAPE_DEG) * -sgn, Vector2(TAPE_K, TAPE_K))
		card.draw_texture(tp, -tp.get_size() * 0.5)
	card.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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


## A verb's word with room at its end, so the disabled lock badge never lies over a letter.
func _padded(word: String) -> String:
	return word + " ".repeat(LOCK_PAD_SPACES)
