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
const PAD := 18.0
const LIST_W := 230.0
const TILE_PX := 15
const SCRIM_A := 0.62
const EDGE := 3.0

var content: RaidContent = null
var rec: Dictionary = {}
var wheel: TalentWheelView = null
var choice: int = -1
var _tiles: Array[Control] = []
var _confirm: VerbSticker = null
var _bench: Callable = Callable()
## SY17: the campaign lever sheetFull as the rules read it; at 1 the sheet of a full ring offers DISCARD (`talent:OP@skip`).
var sheet_full: int = 0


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
static func open(host: Control, k: RaidContent, p_rec: Dictionary, bench_of: Callable, sheet_full: int, send: Callable) -> TalentPickPanel:
	var old: Node = host.get_node_or_null("TalentPickPanel")
	if old != null:
		return old as TalentPickPanel
	var p := TalentPickPanel.new().setup(k, p_rec, bench_of, sheet_full)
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
		(_tiles[n] as Control).add_theme_stylebox_override("panel", _tile_box(n == choice))
	_sync()


## The move CONFIRM would send ("" while the placement is not complete).
func move_text() -> String:
	if choice < 0 or not wheel.is_complete():
		return ""
	var pl: String = wheel.placement_text()
	return "talent:%d@%d%s" % [int(rec["id"]), choice, ("@" + pl) if pl != "" else ""]


## SY17: the discard move (`talent:OP@skip`) while the rules allow it (a sheet whose ring is full, sheetFull 1), else "".
func skip_move() -> String:
	return "talent:%d@skip" % int(rec["id"]) if TalentWheel.why_skip(rec, sheet_full).is_empty() else ""


func _build() -> void:
	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.color = Color(Palette.INK, SCRIM_A)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	var card := PanelContainer.new()
	card.name = "Card"
	card.custom_minimum_size = CARD
	card.size = CARD
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.PAPER
	sb.set_border_width_all(int(EDGE))
	sb.border_color = Palette.INK
	sb.set_content_margin_all(PAD)
	card.add_theme_stylebox_override("panel", sb)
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
	left.custom_minimum_size = Vector2(LIST_W, 0.0)
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)
	var head: Label = NotebookPieces.pen("%s: %s" % [tr("TALENT"), String(rec.get("cs", "")).to_upper()], 20, LIST_W)
	left.add_child(head)
	var es: Array = entries()
	for i in es.size():
		var t: Control = _tile(i, es[i])
		_tiles.append(t)
		left.add_child(t)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(sp)
	var in_order: VerbSticker = BVerb.sticker(tr("IN ORDER"), VerbSticker.Fill.WHITE, 14.0, 0.0)
	in_order.name = "InOrderSticker"
	in_order.pressed.connect(func() -> void: wheel.place_in_order())
	left.add_child(in_order)
	_confirm = BVerb.sticker(tr("CONFIRM"), VerbSticker.Fill.YELLOW, 16.0, 0.0)
	_confirm.name = "ConfirmSticker"
	_confirm.pressed.connect(func() -> void:
		var m: String = move_text()
		if m != "":
			intent.emit(m))
	left.add_child(_confirm)
	if skip_move() != "":  # SY17: a sheet for a full ring may be thrown away (the whole offer; the wheel stays as it is)
		var discard: VerbSticker = BVerb.sticker(tr("DISCARD"), VerbSticker.Fill.WHITE, 14.0, 0.0)
		discard.name = "DiscardSticker"
		discard.pressed.connect(func() -> void: intent.emit(skip_move()))
		left.add_child(discard)
	var later: VerbSticker = BVerb.sticker(tr("LATER"), VerbSticker.Fill.WHITE, 14.0, 0.0)
	later.name = "LaterSticker"
	later.pressed.connect(func() -> void: closed.emit())
	left.add_child(later)
	wheel = TalentWheelView.new()
	wheel.name = "Wheel"
	wheel.custom_minimum_size = Vector2(CARD.x - LIST_W - PAD * 3.0, CARD.y - PAD * 2.0)
	wheel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wheel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(wheel)
	wheel.setup(content, rec, TalentWheelView.Mode.PLACE)
	wheel.bench_of = _bench
	wheel.placement_changed.connect(_sync)


func _sync() -> void:
	if _confirm != null:
		_confirm.disabled = move_text() == ""


## One offer entry as a paper tile: the names of its stickers (the sheet's MAJOR, then its MINORs). Click chooses it.
func _tile(i: int, e: Dictionary) -> Control:
	var tile := PanelContainer.new()
	tile.name = "Offer_%d" % i
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	var names: PackedStringArray = PackedStringArray()
	for id in TalentWheel.stickers(e):
		names.append(_name(String(id)).to_upper())
	var lab := Label.new()
	lab.text = "\n".join(names)
	lab.add_theme_font_override("font", Palette.hand())
	lab.add_theme_font_size_override("font_size", TILE_PX)
	lab.add_theme_color_override("font_color", Palette.INK)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(lab)
	tile.add_theme_stylebox_override("panel", _tile_box(false))
	tile.gui_input.connect(func(ev: InputEvent) -> void:
		var mb := ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			select(i))
	# right-click on a tile looks up its MAJOR / signature
	ArchiveLookup.tag(tile, ArchiveLookup.TALENTS, String(e["k"]))
	return tile


func _tile_box(on: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Palette.CELL_ACID, 0.55) if on else Color(Palette.PAPER.darkened(0.04))
	sb.set_border_width_all(int(EDGE) if on else 1)
	sb.border_color = Palette.INK
	sb.set_content_margin_all(8.0)
	return sb


func _name(id: String) -> String:
	var t: BTalentData = content.talents.get(id) as BTalentData
	return TextDb.t(t, "display_name") if t != null else id


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		accept_event()
		closed.emit()
