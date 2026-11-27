class_name BNetrunRewardView
extends BView
## PRS1 (HQ9, designer 2026-11-24): the netrun-complete reward page, in the notebook style (PNA1 pieces, PTD1 post-its). A claimed
## netrun ends here: the open book shows what the cell can take (BCampaignSession.roll_netrun_reward: a recruit, a new implant, an
## implant upgrade, a raid weapon, a raid / game-wide upgrade; never single stickers), each a taped piece with its price and a TAKE
## sticker (greyed when the cell cannot pay), and SKIP closes the page. Intents: `nr:take:N`, `nr:skip`. View only.

const BOOK_W := 1080.0
const BOOK_H := 560.0
const PAGE_PAD := Vector2(26.0, 20.0)
const ROW_H := 138.0
const ROW_TOP := 74.0
const PHOTO_W := 96.0
const CHIP_DIE := 58.0
const NOTE_SIZE := Vector2(200.0, 92.0)
const TEXT_X := 236.0
const PEN_PX := 16
const HEAD_PX := 30
const TAKE_PX := 18.0
const SKIP_PX := 16.0

var look: BOpsLook = BOpsLook.shared()
var _stage: Control = null


func _ready() -> void:
	resized.connect(_place)


func _place() -> void:
	if _stage != null:
		_stage.position = ((size - Vector2(BOOK_W, BOOK_H)) * 0.5).round()


func _rebuild() -> void:
	clear(self)
	_stage = null
	if gs == null:
		return
	if look.backdrop_texture != null:
		var bg := TextureRect.new()
		bg.name = "Backdrop"
		bg.texture = look.backdrop_texture
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = look.backdrop_dim
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size = Vector2(BOOK_W, BOOK_H)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	var book: NotebookBook = NotebookPieces.book(Vector2.ZERO, BOOK_H)
	_stage.add_child(book)
	_left(book.left_page)
	var offers: Array = gs.c.nr
	for i in offers.size():
		_row(book.right_page, i, offers[i])
	_place()


## The left page: the heading, what the cell holds, and SKIP.
func _left(pg: Control) -> void:
	var c: BCampaignState = gs.c
	var head: Label = NotebookPieces.pen(tr("NETRUN COMPLETE"), HEAD_PX)
	head.name = "Header"
	head.position = PAGE_PAD
	var sw: ColorRect = NotebookPieces.highlight(Vector2(head.size.x + 24.0, head.size.y * 0.8), 0, -1.2)
	sw.position = head.position + Vector2(-8.0, head.size.y * 0.15)
	pg.add_child(sw)
	pg.add_child(head)
	var y: float = PAGE_PAD.y + head.size.y + 22.0
	for ln in [tr("The site is ours. Take one thing from the haul, or leave it."), "%s %d" % [tr("CREDITS"), c.credits],
			"%s %d / %d" % [tr("CREW"), c.crew.size(), gs.roster_cap()]]:
		var l: Label = NotebookPieces.pen(String(ln), PEN_PX + 2, pg.size.x - PAGE_PAD.x * 2.0)
		l.position = Vector2(PAGE_PAD.x, y)
		pg.add_child(l)
		y += l.size.y + 10.0
	if c.crew.size() >= gs.roster_cap():
		# PRS2: the roster is full: a new operative needs a place, so the page offers to sell one (the offer itself stays)
		var full: Label = NotebookPieces.pen(tr("ROSTER FULL. Sell an operative to make room, or skip."), PEN_PX, pg.size.x - PAGE_PAD.x * 2.0)
		full.name = "RosterFull"
		full.position = Vector2(PAGE_PAD.x, y)
		pg.add_child(full)
		y += full.size.y + 8.0
		var col_w: float = (pg.size.x - PAGE_PAD.x * 2.0) * 0.5
		for n in c.crew.size():
			var o: BOperativeState = c.crew[n]
			var sell: VerbSticker = BVerb.sticker("%s +%d" % [tr("SELL %s") % o.cs.to_upper(), gs.sell_price(o)], VerbSticker.Fill.WHITE, SKIP_PX - 2.0)
			sell.name = "Move_sell_%d" % o.id
			sell.set_meta("move", "sell:%d" % o.id)
			var sm: String = "sell:%d" % o.id
			var who: String = o.cs.to_upper()
			var price: int = gs.sell_price(o)
			sell.pressed.connect(func() -> void: _ask_sell(who, price, sm))
			BVerb.seat(sell, Vector2(PAGE_PAD.x + col_w * (n % 2) + 4.0, y + 44.0 * (n / 2)), Vector2(col_w - 12.0, 40.0))
			pg.add_child(sell)
	var skip: VerbSticker = BVerb.sticker(tr("SKIP"), VerbSticker.Fill.WHITE, SKIP_PX)
	skip.name = "Move_nr_skip"
	skip.set_meta("move", "nr:skip")
	skip.pressed.connect(func() -> void: intent.emit("nr:skip"))
	BVerb.seat(skip, Vector2(PAGE_PAD.x, pg.size.y - 90.0), Vector2(150.0, 54.0))
	pg.add_child(skip)


## PRS3: a SELL press asks first; only SELL on the post-it sends the move.
func _ask_sell(who: String, price: int, move: String) -> void:
	if has_node("SellConfirm"):
		return
	BSellConfirm.open(self, who, price).accepted.connect(func() -> void: intent.emit(move))


## One offer on the right page: its taped piece, its words, its price and TAKE.
func _row(pg: Control, i: int, e: Dictionary) -> void:
	var row := Control.new()
	row.name = "Offer_%d" % i
	row.position = Vector2(PAGE_PAD.x, ROW_TOP + ROW_H * i)
	row.size = Vector2(pg.size.x - PAGE_PAD.x * 2.0, ROW_H - 8.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pg.add_child(row)
	var kind: String = String(e["kind"])
	var id: String = String(e["id"])
	var title: String = ""
	var sub: String = ""
	match kind:
		"op":
			var o: BOperativeState = e["roll"]
			var ph: Control = NotebookPieces.photo(o.cls, o.cs, o.cs.to_upper(), PHOTO_W, i, -2.0 + i * 2.0)
			ph.position = Vector2(8.0, 0.0)
			row.add_child(ph)
			title = tr("NEW OPERATIVE")
			sub = TextDb.t(gs.K.classes[o.cls], "display_name").to_upper()
		"imp", "impup":
			var d: BImplantData = gs.K.implants[id]
			var chip: Control = NotebookPieces.implant(d, CHIP_DIE, i)
			chip.position = Vector2(8.0, 12.0)
			row.add_child(chip)
			title = tr("NEW IMPLANT") if kind == "imp" else tr("IMPLANT UPGRADE")
			sub = TextDb.t(d, "display_name").to_upper()
		"wpn":
			var w: BWeaponData = gs.RK.weapons[id]
			var note: Control = NotebookPieces.post_it(TextDb.t(w, "display_name").to_upper(), NOTE_SIZE, i + 1, -2.0 + i, PEN_PX)
			note.position = Vector2(8.0, 10.0)
			row.add_child(note)
			title = tr("RAID WEAPON")
			sub = TextDb.t(w, "display_name").to_upper()
		_:
			var note2: Control = NotebookPieces.post_it(_upgrade_word(id), NOTE_SIZE, i + 1, 1.5 - i, PEN_PX)
			note2.position = Vector2(8.0, 10.0)
			row.add_child(note2)
			title = tr("UPGRADE")
			sub = _upgrade_word(id)
	var tx: float = TEXT_X if kind != "imp" and kind != "impup" else TEXT_X + 6.0
	var t1: Label = NotebookPieces.pen(title, PEN_PX + 4, row.size.x - tx - 130.0)
	t1.position = Vector2(tx, 14.0)
	row.add_child(t1)
	var t2: Label = NotebookPieces.pen(sub, PEN_PX, row.size.x - tx - 130.0)
	t2.position = Vector2(tx, 14.0 + t1.size.y + 2.0)
	row.add_child(t2)
	var price: int = int(e["price"])
	var pr: Label = NotebookPieces.pen("%d %s" % [price, tr("CR")], PEN_PX + 2)
	pr.name = "Price"
	pr.position = Vector2(tx, 14.0 + t1.size.y + t2.size.y + 10.0)
	row.add_child(pr)
	var take: VerbSticker = BVerb.sticker(tr("TAKE"), VerbSticker.Fill.YELLOW, TAKE_PX)
	take.name = "Move_nr_take_%d" % i
	take.set_meta("move", "nr:take:%d" % i)
	take.disabled = gs.c.credits < price or (kind == "op" and gs.c.crew.size() >= gs.roster_cap())
	if take.disabled:
		UiTip.note(take, tr("Roster full: sell an operative.") if kind == "op" and gs.c.crew.size() >= gs.roster_cap() else tr("Not enough credits."))
	var mv: String = "nr:take:%d" % i
	take.pressed.connect(func() -> void: intent.emit(mv))
	BVerb.seat(take, Vector2(row.size.x - 80.0, row.size.y * 0.5 - 4.0), Vector2(124.0, 50.0))
	row.add_child(take)


## The words of a workshop upgrade id (`slot:OPID`, inv, depot, vault, repair).
func _upgrade_word(id: String) -> String:
	if id.begins_with("slot:"):
		var o: BOperativeState = gs.c.op(int(id.substr(5)))
		return "%s: %s" % [tr("EXTRA WEAPON SLOT"), o.cs.to_upper() if o != null else "?"]
	match id:
		"inv":
			return tr("MORE WEAPON STORAGE")
		"depot":
			return tr("RAID SHOP DEPOT SLOT")
		"vault":
			return tr("VAULT")
		"repair":
			return tr("REPAIR THE HQ")
	return id.to_upper()
