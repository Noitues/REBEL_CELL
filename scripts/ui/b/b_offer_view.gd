class_name BOfferView
extends BView
## Street offers: the MAINFRAME shop (buy, upgrade, remove, transform, implant upgrade, patch, leave), laid out as the C2
## street stall (SC6a, designer pick 2026-11-17, `critic/alts/shop/alt_C2.png`): the MAINFRAME sign on the facade at the
## left (always BLUE: red is reserved while the free move stands), the pegboard with the offer (the program sheets with
## kraft tags and ISSUE buttons, the implant sample card, the med-patch roll), the clerk's window (this visit's free-move
## offer on a first tier 1 visit, the implant UPGRADE rows), and the counter: the deck as a two-row sticker roll (one
## sticker per kind and upgrade level with its cost pip and xN; it scrolls sideways, filter tabs narrow it). Only the
## SELECTED deck sticker opens the action strip (UPGRADE / REMOVE / TRANSFORM with the price, or the struck price and
## FREE on the free move); it acts on ONE copy of the kind.
## A move the session refuses is a dimmed control with its price and the reason (BWords) on hover, never hidden.
## Rules are unchanged: the same move ids (`buy:K`, `upgrade:ID`, ...) and control names (`Move_<w>_<x>`).
## Art seams (SC6a): the named containers `SeamSign` (facade, sign), `SeamAwning`, `SeamPegboard`, `SeamClerk` and
## `SeamCounter` are empty draw hooks in front of / behind their piece; BShopLook.stall_* draw the placeholder fills.
## Intents: the street session's move ids. Look tokens: BShopLook.

## The frame at 1280 x 686 (under BGame's top bar).
const TAPE := Rect2(12, 8, 560, 50)
const FRAME := Vector2(1280, 686)
const BOARD := Rect2(120, 66, 742, 358)
const CLERK := Rect2(874, 66, 394, 358)
const COUNTER := Rect2(0, 432, 1280, 254)
## PTE1 MF1: the SLAP STACK notebook: closed on the counter (its place in the counter's px), open over the pegboard (the cover's
## rect, the page's inset in it), and inside the page the tabs row, the sticker roll and the action strip (page px).
const BOOK_AT := Vector2(372.0, 16.0)
## How long it takes up from the counter and back down.
const BOOK_SECONDS := 0.24
const BOOK := Rect2(16, 66, 1248, 366)
const BOOK_INSET := 8.0
const ROLL := Rect2(6, 50, 1220, 226)
const STRIP := Rect2(6, 288, 1220, 52)
const CLOSE_SLOT := Vector2(104.0, 34.0)
## The armed UPGRADE's hint on the page head: its x (page px).
const HINT_X := 200.0
const LEAVE_AT := Vector2(1128, 566)
const LEAVE_SIZE := Vector2(144, 90)
const HP_BLOCKS := 10
## The sign's facade: smaller than the frame so the whole plate stands above the counter.
const FACADE_SIZE := Vector2(950, 535)
## The program sheets on the board: card size, pitch, the first sheet's x, the card's top, the tag and the ISSUE row.
## PTE1 MF2: two rows of smaller stickers (the offer fills the rows left to right, top row first), a column pitch and a row pitch.
const SHEET_SIZE := Vector2(140, 80)
const SHEET_PITCH := 176.0
const SHEET_ROW_PITCH := 162.0
const SHEET_ROWS := 2
const SHEET_X := 14.0
const SHEET_TOP := 62.0
const ISSUE_H := 32.0
## CO2-b5: the meta a verb sticker carries: the slot (px) it sits centered in.
const SLOT_META := &"slot"
## The implant column: x, width, the sample card's top and height, the patch roll's top.
const IMP_X := 556.0
const IMP_W := 172.0
const PATCH_TOP := 250.0
## PTE1 MF5: the UPGRADE sticker's column on the board beside the two rows (header, then the sticker and its red price).
const UPG_AT := Vector2(556.0, 12.0)
## The UPGRADE sticker is as big as a sticker for sale: its slot (SHEET_SIZE) and its lettering px.
const UPG_BTN_DY := 40.0
const UPG_PX := 30.0
const DIE_PX := 40.0
## PTC1 IM1: the shop sample card's implant chip (px square); its post-it stands to its right.
const IMP_CHIP_PX := 56.0
## PTE1 MF6: the implant box of parts in the clerk window: its area (clerk px), its scale over BStashLook's box, its place in
## the area, the offered chip's drop on the box's mouth, the right-hand column (name, ISSUE, red price) from x.
const BOX_AREA := Rect2(12.0, 26.0, 370.0, 138.0)
const BOX_SCALE := 0.46
## On the counter: the middle of the box of parts, the first-aid kit.
const BOX_AT := Vector2(954.0, 122.0)
const KIT_AT := Vector2(96.0, 34.0)
const KIT_SIZE := Vector2(124.0, 92.0)
const BOX_CHIP_DY := -14.0
const BOX_COL_X := 0.0
const BOX_COL_W := 146.0
## The implant's post-it, beside its name in the clerk's window.
const NOTE_AT := Vector2(152.0, 0.0)
const NOTE_W := 216.0
const HEART_PX := 46.0
## The clerk's window: the face, the free-move block, the implant rows (their top, height, bounded scroll).
const FACE_X := 12.0
## Nothing carried that could be upgraded: the implant for sale has the whole window. Its chip (px, where), its note there and how much larger.
const WIDE_CHIP := 128.0
const WIDE_AT := Vector2(6.0, 92.0)
const WIDE_NOTE_AT := Vector2(152.0, 86.0)
const WIDE_NOTE := 1.45
const WIDE_COL_W := 300.0
const FACE_Y := 26.0
const UP_RULE_Y := 170.0
const UP_TOP := 192.0
const UP_ROW_H := 32.0
const UP_TEXT_Y := 21.0  ## the bonus under the name
const UP_BTN_W := 150.0
## CO2-b5: the lettering of the implant UPGRADE stickers (px at 1280 x 720), small enough for their column.
const UP_PX := 10.0
## The deck roll: a cell's size, its sticker's size, the strip's sticker and button gap.
const CELL := Vector2(104, 72)
const STICKER_BOX := Vector2(100, 56)
const STRIP_STICKER := Vector2(88, 48)
## The sticker's offset in its cell (room for its lift and cost pip), and the strip's name column after the sticker.
const STICKER_AT := Vector2(2, 10)
const STRIP_NAME_X := 8.0
const STRIP_BTN_X := 236.0
const STRIP_BTN_H := 36.0
const ROLL_ROWS := 3
## PTE1 MF4: a deck service's red "$N" sits on the sticker's top-right corner (no loop round it): its inset from the right and its drop.
const SERVICE_PEN_DX := 5.0
const SERVICE_PEN_DY := 3.0
const FILTER_ALL := ""

var _free: bool = false
## PTU1: the UPGRADE sticker is armed; the next un-upgraded deck sticker picked takes it.
var _arming: bool = false
## PTE1 MF1: the SLAP STACK notebook is open (the deck pages over the pegboard); a rebuild keeps the armed UPGRADE (`_keep_arm`).
var _book_open: bool = false
## PNC1 (2.4): the SLAP STACK was opened by a press on its closed cover (it slides up and folds open through the notebook stage), and the stage.
var _book_anim: bool = false
var _keep_arm: bool = false
## The selected deck sticker (its group key "k|up", "" = none) and the roll's kind filter (FILTER_ALL = every kind).
var _sel: String = ""
var _filter: String = FILTER_ALL
var _groups: Array[Dictionary] = []
var _strip: Control = null
var _roll_cells: Dictionary = {}
## The clerk's window read of the offer under the cursor (ClerkRead) and the idle block it replaces (ClerkOffer).
var _read_box: Control = null
var _read_idle: Control = null


## Selects the deck sticker that move `m` (`upgrade:ID`, `remove:ID`, `transform:ID`) acts on, as a click on it does, so
## the action strip shows `m`. False when `m` is not a deck move or its card is not carried.
func select_move(m: String) -> bool:
	var w: String = m.get_slice(":", 0)
	if not ["upgrade", "remove", "transform"].has(w) or gs == null or gs.ss == null:
		return false
	var op: BOperativeState = gs.ss.runner()
	var card: TakeoverCardState = op.card(int(m.get_slice(":", 1))) if op != null else null
	if card == null:
		return false
	var key: String = _group_key(card)
	var was_open: bool = _book_open
	_book_open = true
	if _filter != FILTER_ALL or not was_open:
		_filter = FILTER_ALL
		_sel = key
		_rebuild()
	elif _sel != key:
		_select(key)
	return true


func _rebuild() -> void:
	clear(self)
	_read_box = null
	_read_idle = null
	_strip = null
	_roll_cells.clear()
	var c: BCampaignState = gs.c
	var op: BOperativeState = gs.ss.runner()
	if c.screen == BCampaignState.SCREEN_SAFE and not bool(get_meta(&"room_behind", false)):  # else the World's room looks out on it
		_facade()
	if c.screen == BCampaignState.SCREEN_SAFE:
		_shop(c.offer, op)


## The street behind the shop: the facade and its sign (MainframeFacade). The sign stays BLUE on every visit (red is
## reserved while the free move stands) and shows its settled, lit end state: no warm-up, no takeover.
func _facade() -> void:
	var s: StreetState = gs.c.street
	var key: String = "%d|%d|%d" % [s.seed, s.street_no, s.depth] if s != null else ""
	var f: MainframeFacade = BShopLook.facade(key, FACADE_SIZE, TAPE.end.y)
	f.name = "SeamSign"
	add_child(f)
	BShopLook.fit_small_facade(f)
	f.sign.settle()


func _shop(o: StreetOfferState, op: BOperativeState) -> void:
	_free = false  # PTU1 MF5: no free move (the page goldens' free_ok is rules-only, never shown)
	_groups = _make_groups(op)
	if _sel != "" and _group(_sel).is_empty():
		_sel = ""
	if _filter != FILTER_ALL and not _kinds().has(_filter):
		_filter = FILTER_ALL
	var board: Control = BShopLook.pegboard(BOARD, tr("PAYLOADS"))
	board.name = "SeamPegboard"
	add_child(board)
	_arming = _keep_arm and _book_open
	_keep_arm = false
	_sheets(board, o)
	_upgrade_sticker(board, op)
	_patch_roll(board, o)
	_clerk(o)
	_counter()
	_leave()
	if _book_open:
		_book(op)
	ShopC2Dress.dress(self)  # art r5: the C2 stall's pieces on the seams
	if _arming:
		_dim_roll()


# ---------------------------------------------------------------- the pegboard

## The program sheets: the card face (the sample), its kraft tag (the price struck on the free move, the FREE x1 stamp) and
## its ISSUE button. A refused sheet is dimmed, with the price, "need N cr" and the reason on hover.
func _sheets(board: Control, o: StreetOfferState) -> void:
	var at: int = 0
	var cols: int = maxi(1, ceili(float(o.buy.size()) / float(SHEET_ROWS)))
	for k in o.buy:
		var x: float = SHEET_X + float(at % cols) * SHEET_PITCH
		var y: float = SHEET_TOP + float(at / cols) * SHEET_ROW_PITCH
		var price: int = PriceRules.hag(gs.c, PriceRules.card_price(k, gs.K))
		var why: Dictionary = gs.ss.shop_why("buy", k)
		# CO2-b7 (A-221): a payload is the die-cut sticker (the fight hand's, the deck tray's), never a card face
		var card := BRewardSticker.new().setup(k, 0, gs.K.card(k), SHEET_SIZE)
		card.name = "Sheet_" + k
		card.position = Vector2(x, y)
		card.focus_mode = Control.FOCUS_NONE
		if not why.is_empty():
			card.modulate.a = BShopLook.DISABLED_ALPHA
			UiTip.note(card, BWords.why(why))
		board.add_child(card)
		var tag: KraftTag = _price_tag(price, _free, why, at)
		var b: Button = _issue_button("buy", k, SHEET_SIZE.x - tag.size.x - UiTheme.SP_S, why)
		_seat(b, Vector2(x, y + SHEET_SIZE.y + UiTheme.SP_S))
		_hover_read(card, "buy", k)
		_hover_read(b, "buy", k)
		board.add_child(b)
		_hang(board, tag, Vector2(x + SHEET_SIZE.x, y + SHEET_SIZE.y))
		at += 1


## PTU1 MF5: the UPGRADE sticker on the pegboard (placeholder: the kit's verb sticker, a kraft price tag). Pressing it arms the
## deck roll: the next un-upgraded sticker picked is upgraded at once (`upgrade:ID`). Refused (dimmed, with the reason on
## hover) when the deck has no un-upgraded sticker or the purse is short.
func _upgrade_sticker(board: Control, op: BOperativeState) -> void:
	board.add_child(BShopLook.header_tag(tr("UPGRADE"), Vector2(UPG_AT.x, UPG_AT.y)))
	var why: Dictionary = gs.ss.upgrade_sticker_why()
	var b: VerbSticker = BVerb.sticker(tr("UPGRADE"), VerbSticker.Fill.BLUE, UPG_PX)
	b.name = "Move_upgrade"
	b.set_meta("move", "upgrade")
	b.set_meta(SLOT_META, SHEET_SIZE)
	_refuse(b, why)
	b.pressed.connect(func() -> void: _set_arming(not _arming))
	_seat(b, Vector2(UPG_AT.x, UPG_AT.y + UPG_BTN_DY))
	board.add_child(b)
	var tag: KraftTag = _price_tag(PriceRules.hag(gs.c, PriceRules.upgrade_sticker_price(op, gs.K)), false, why, 7)
	_hang(board, tag, Vector2(UPG_AT.x + SHEET_SIZE.x, UPG_AT.y + UPG_BTN_DY + SHEET_SIZE.y))
	_hover_read(b, "upgrade", "")


## Arms (or disarms) the UPGRADE sticker: while armed the deck roll dims what it cannot take and a click on an un-upgraded
## sticker applies it (the picker is the roll; it is the same picker the other deck services use).
func _set_arming(on: bool) -> void:
	_arming = on
	if on:
		_keep_arm = true  # PTE1 MF5: the armed UPGRADE opens the SLAP STACK at once (the picker is its pages), with its hint
		_open_book(true)
		return
	_dim_roll()


## Dims the roll's stickers an armed UPGRADE cannot take (the upgraded ones); all lit when it is not armed.
func _dim_roll() -> void:
	for ck in _roll_cells:
		var cell: Control = _roll_cells[ck]
		cell.modulate.a = 1.0 if not _arming or _plain_key(String(ck)) else BShopLook.DISABLED_ALPHA


## Opens or closes the SLAP STACK notebook (closing drops the armed UPGRADE and the selection's strip).
func _open_book(on: bool) -> void:
	_book_open = on
	if not on:
		_arming = false
		_keep_arm = false
	_rebuild()


## Closes the open SLAP STACK (its CLOSE sticker): it goes back down to the counter.
func _close_book() -> void:
	var cover := find_child("SlapStack", true, false) as Control
	var way := _grow_book(cover, false) if cover != null else null
	if way == null:
		_open_book(false)
	else:
		way.finished.connect(_open_book.bind(false))


## True when roll group key `ck` ("k|up") is an un-upgraded sticker.
func _plain_key(ck: String) -> bool:
	return ck.get_slice("|", 1) == "0"


## The ISSUE button of a ware (`w` buy / buyimp / patch): the verb alone. The price hangs beside it on a kraft tag
## (`_price_tag`): a value that changes is never on a sticker (FOCUS1, the kit's KraftTag).
func _issue_button(w: String, x: String, width: float, why: Dictionary, verb: String = "") -> Button:
	var word: String = verb if verb != "" else tr("ISSUE")
	var b: VerbSticker = BVerb.sticker(word, VerbSticker.Fill.YELLOW)
	b.name = "Move_%s_%s" % [w, x] if x != "" else "Move_" + w
	b.set_meta("move", "%s:%s" % [w, x] if x != "" else w)
	b.set_meta(SLOT_META, Vector2(width, ISSUE_H))
	_refuse(b, why)
	var mv: String = String(b.get_meta("move"))
	b.pressed.connect(func() -> void: intent.emit(mv))
	return b


## The offer's price as a kraft tag (the kit's KraftTag): FREE on the free move, else the credits; SHORT (faded, no red)
## when the credits refuse it. Seeded by the offer's index, so the same offer always hangs the same way.
func _price_tag(price: int, free: bool, why: Dictionary, index: int) -> KraftTag:
	var state: KraftTag.State = KraftTag.State.SHORT if String(why.get("why", "")) == StreetSession.WHY_CREDITS else KraftTag.State.OK
	return KraftTag.new((tr("$%d") % (0 if free else price)).to_upper(), index, state)


## Hangs `tag` from `foot` (the item's foot, the tag's body ending at its x), on `host`.
func _hang(host: Control, tag: KraftTag, foot: Vector2) -> void:
	tag.name = "PriceTag_%d" % tag.tag_seed
	tag.position = Vector2(foot.x - tag.size.x, foot.y - tag.tie_point().y)
	host.add_child(tag)


## CO2-b5: `b` (a verb sticker) seated at `at` in the slot its builder named (the old plate's rect).
func _seat(b: Control, at: Vector2) -> void:
	BVerb.seat(b, at, b.get_meta(SLOT_META) as Vector2)


## The implant for sale, in the clerk's window: its name, its post-it, who would carry it, the ISSUE sticker and its red "$N" tag. It lies
## on top of the box of parts on the counter (`_counter_box`).
func _implant_box(host: Control, o: StreetOfferState) -> void:
	if o.imp_sale == "":
		return
	var id: String = o.imp_sale
	var d: BImplantData = gs.K.implants.get(id) as BImplantData
	var why: Dictionary = gs.ss.shop_why("buyimp", id)
	var shade: Color = Color(Palette.NO_TINT, BShopLook.DISABLED_ALPHA) if not why.is_empty() else Palette.NO_TINT
	var wide := gs.c.imps.is_empty()
	var col := WIDE_COL_W if wide else BOX_COL_W
	if d != null:  # what it does, beside its name
		var says := ImplantChipDress.loose_note(d, WIDE_NOTE_AT if wide else NOTE_AT, (host.size.x - WIDE_NOTE_AT.x) / WIDE_NOTE if wide else NOTE_W)
		if wide:
			says.scale = Vector2.ONE * WIDE_NOTE
			host.add_child(_chip(d, WIDE_CHIP, WIDE_AT, shade))
		host.add_child(says)
	# its name, the build line, ISSUE and the red price
	var nm := BRewardLook.text(implant_name(id), Palette.display(), UiTheme.font_px(UiTheme.HEADING if wide else UiTheme.LABEL), Palette.TEXT_HI)
	nm.name = "ImplantName"
	nm.position = Vector2(BOX_COL_X, 0.0)
	nm.size = Vector2(col, 0.0)
	nm.clip_text = true
	host.add_child(nm)
	var sub := BRewardLook.text("%s . %s" % [d.rarity if d != null else "common", d.build if d != null else ""], Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
	sub.position = Vector2(BOX_COL_X, nm.get_minimum_size().y + UiTheme.SP_XS)
	host.add_child(sub)
	var carrier: String = BCarrierLine.offered(gs)  # AV1 (SV1): who would carry it
	if carrier != "":
		var cl := BRewardLook.text(carrier, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
		cl.name = "ImplantCarrier"
		cl.position = Vector2(BOX_COL_X, sub.position.y + sub.get_minimum_size().y + UiTheme.SP_XS)
		cl.size = Vector2(col, 0.0)
		cl.clip_text = true
		host.add_child(cl)
	var tag: KraftTag = _price_tag(PriceRules.hag(gs.c, PriceRules.implant_price(id, gs.K)), false, why, o.buy.size())
	var bw: float = BOX_COL_W - tag.size.x - UiTheme.SP_S
	var b: Button = _issue_button("buyimp", id, bw, why)
	_seat(b, Vector2(BOX_COL_X, host.size.y - ISSUE_H - UiTheme.SP_M))
	host.add_child(b)
	_hang(host, tag, Vector2(BOX_COL_W, host.size.y - ISSUE_H - UiTheme.SP_M + UiTheme.SP_XS))


## The implants' box of parts standing on the counter, the one for sale on top of it (its name, its note and ISSUE are in the clerk's window).
func _counter_box(host: Control, o: StreetOfferState) -> void:
	var box: Control = BStashLook.box("")  # no printed word on the mainframe box
	box.scale = Vector2.ONE * BOX_SCALE
	box.position = BOX_AT - BStashLook.BOX_SIZE * 0.5
	var letters := PackedStringArray()
	var ids: Array = gs.K.implants.keys()
	IdSort.sort_ids(ids)
	for k in ids:
		var dk: BImplantData = gs.K.implants[k] as BImplantData
		if dk != null and dk.build != "" and not letters.has(dk.build.substr(0, 1).to_upper()):
			letters.append(dk.build.substr(0, 1).to_upper())
	box.add_child(BStashLook.pile(BStashLook.MOUTH, "%s|%d" % [o.imp_sale, gs.c.street.cur if gs.c.street != null else 0], letters))
	host.add_child(box)
	var hit := Control.new()
	hit.name = "BoxHit"
	hit.size = BStashLook.BOX_SIZE * BOX_SCALE
	hit.position = BOX_AT - hit.size * 0.5  # the box shrinks about its middle: its own position is not its corner
	hit.mouse_filter = Control.MOUSE_FILTER_PASS
	hit.mouse_entered.connect(func() -> void: BStashLook.hover(hit, PackedStringArray()))
	hit.mouse_exited.connect(func() -> void: BStashLook.unhover(hit))
	host.add_child(hit)
	if o.imp_sale == "":
		return
	var id: String = o.imp_sale
	var d: BImplantData = gs.K.implants.get(id) as BImplantData
	var shade: Color = Color(Palette.NO_TINT, BShopLook.DISABLED_ALPHA) if not gs.ss.shop_why("buyimp", id).is_empty() else Palette.NO_TINT
	host.add_child(_chip(d, IMP_CHIP_PX, BOX_AT + (Vector2(BStashLook.MOUTH.get_center().x, BStashLook.MOUTH.get_center().y) - BStashLook.BOX_SIZE * 0.5) * BOX_SCALE \
		- Vector2.ONE * IMP_CHIP_PX * 0.5 + Vector2(0.0, BOX_CHIP_DY), shade))


## The notebook's chip of implant `d` with its tape, `px` large at `at`.
func _chip(d: BImplantData, px: float, at: Vector2, shade: Color) -> Control:
	var die := Control.new()
	die.name = "ImplantChip"
	die.mouse_filter = Control.MOUSE_FILTER_IGNORE
	die.size = Vector2.ONE * px
	die.position = at
	var letter: String = d.build.substr(0, 1) if d != null and d.build != "" else "I"
	var rarity: String = d.rarity if d != null else "common"
	die.draw.connect(func() -> void: NotebookChip.paint(die, Rect2(Vector2.ZERO, die.size), letter, rarity, false, d.id if d != null else ""))
	die.modulate = shade
	ImplantChipDress.dress(die, Rect2(Vector2.ZERO, die.size), d, false)
	return die


## The med patch as a thing: the first-aid kit on the counter; the mouse on it has the clerk tell of it.
func _counter_kit(host: Control) -> void:
	var kit: Control = BStashLook.medkit(KIT_SIZE)
	kit.position = KIT_AT
	kit.mouse_filter = Control.MOUSE_FILTER_PASS
	kit.mouse_entered.connect(func() -> void: BStashLook.hover(kit, PackedStringArray()))
	kit.mouse_exited.connect(func() -> void: BStashLook.unhover(kit))
	host.add_child(kit)
	_hover_read(kit, "patch", "")


## The med-patch roll: the heart on its dispenser, +N run health, your health, what the next patches add, PATCH.
func _patch_roll(board: Control, o: StreetOfferState) -> void:
	board.add_child(BShopLook.header_tag(tr("MED PATCH"), Vector2(IMP_X, PATCH_TOP - UiTheme.SP_XL)))
	var health: Dictionary = gs.run_health()
	var heart := Control.new()
	heart.name = "PatchHeart"
	heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heart.position = Vector2(IMP_X, PATCH_TOP + UiTheme.SP_XS)
	heart.size = Vector2.ONE * HEART_PX
	heart.draw.connect(func() -> void: BShopLook.draw_heart(heart, Rect2(Vector2.ZERO, heart.size)))
	board.add_child(heart)
	var tx: float = IMP_X + HEART_PX + UiTheme.SP_S
	var head := BRewardLook.text(tr("+%d RUN HEALTH") % _patch_gives(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI)
	head.position = Vector2(tx, PATCH_TOP)
	board.add_child(head)
	var step: int = PriceRules.patch_price(o.patches + 1, gs.K) - PriceRules.patch_price(o.patches, gs.K)
	var info := BRewardLook.text(tr("you %d/%d") % [health["hp"], health["max"]] + "\n" + tr("+$%d each patch") % step, Palette.mono(),
		UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
	info.position = Vector2(tx, PATCH_TOP + UiTheme.font_px(UiTheme.LABEL) + UiTheme.SP_XS)
	board.add_child(info)
	var why: Dictionary = gs.ss.shop_why("patch", "")
	var tag: KraftTag = _price_tag(PriceRules.patch_price(o.patches, gs.K), false, why, o.buy.size() + 1)
	var b: Button = _issue_button("patch", "", IMP_W - tag.size.x - UiTheme.SP_S, why, tr("PATCH"))
	_seat(b, Vector2(IMP_X, PATCH_TOP + HEART_PX + UiTheme.SP_L))
	board.add_child(b)
	_hang(board, tag, Vector2(IMP_X + IMP_W, PATCH_TOP + HEART_PX + UiTheme.SP_L - UiTheme.SP_S))  # beside the button: below it the deck panel covers the board
	_hover_read(b, "patch", "")


## "Need 20 Credits" (the real price, designer ruling) for a credits refusal, else "".
## What a patch heals, in the integrity the runner's card and the fight count.
func _patch_gives() -> int:
	return roundi(gs.K.lv("patchHeal") * FwStreetAdapter.integrity_per_health(gs.c.street))


func _need(why: Dictionary) -> String:
	if String(why.get("why", "")) != StreetSession.WHY_CREDITS:
		return ""
	return tr("Need %d Credits") % int(why.get("price", 0))


# ---------------------------------------------------------------- the clerk's window

## Points control `c` at the clerk's read: while the cursor is on it the window shows offer (`w` buy / buyimp / patch /
## impup, `x` its id) large; when it leaves the window returns to the visit's offer.
func _hover_read(c: Control, w: String, x: String) -> void:
	c.mouse_entered.connect(func() -> void: _show_read(w, x))
	c.mouse_exited.connect(func() -> void: _show_read("", ""))


## The read of offer (`w`, `x`): {name, sub, text, price, free, need}. Empty for an unknown offer.
func _read_of(w: String, x: String) -> Dictionary:
	var K: TakeoverContent = gs.K
	match w:
		"buy":
			var d: BCardData = K.card(x)
			if d == null:
				return {}
			var text: String = BCardText.plain(TextDb.t(d, "text_base"), BCardText.glossary())
			return {"name": card_name(x), "sub": d.kind, "text": text, "price": PriceRules.hag(gs.c, PriceRules.card_price(x, K)), "free": _free,
				"need": _need(gs.ss.shop_why("buy", x))}
		"buyimp":
			var di: BImplantData = K.implants.get(x) as BImplantData
			if di == null:
				return {}
			return {"name": implant_name(x), "sub": "%s . %s" % [di.rarity, di.build], "text": TextDb.t(di, TakeoverTrig2.text_field(di, K)),
				"price": PriceRules.hag(gs.c, PriceRules.implant_price(x, K)), "free": false, "need": _need(gs.ss.shop_why("buyimp", x))}
		"impup":
			var du: BImplantData = K.implants.get(x) as BImplantData
			if du == null:
				return {}
			return {"name": implant_name(x), "sub": tr("upgrade"), "text": TextDb.t(du, "plus"),
				"price": PriceRules.hag(gs.c, PriceRules.implant_up_price(gs.c, K)), "free": false, "need": _need(gs.ss.shop_why("impup", x))}
		"upgrade":
			return {"name": tr("UPGRADE"), "sub": tr("sticker on sticker"), "text": tr("Slap it on any un-upgraded sticker of your deck; it upgrades at once."),
				"price": PriceRules.hag(gs.c, PriceRules.upgrade_sticker_price(gs.ss.runner(), K)), "free": false, "need": _need(gs.ss.upgrade_sticker_why())}
		"patch":
			return {"name": tr("MED PATCH"), "sub": tr("you %d/%d") % [gs.run_health()["hp"], gs.run_health()["max"]],
				"text": tr("+%d RUN HEALTH") % _patch_gives(), "price": PriceRules.patch_price(gs.c.offer.patches, K),
				"free": false, "need": _need(gs.ss.shop_why("patch", ""))}
	return {}


## Fills the clerk's read with offer (`w`, `x`), or (`w` empty) shows the visit's offer again.
func _show_read(w: String, x: String) -> void:
	if _read_box == null or not is_instance_valid(_read_box) or gs == null:
		return
	clear(_read_box)
	var r: Dictionary = _read_of(w, x) if w != "" else {}
	_read_box.visible = not r.is_empty()
	_read_idle.visible = r.is_empty()
	if r.is_empty():
		return
	var W: float = _read_box.size.x - UiTheme.SP_M
	var price := BRewardLook.text(BCostPen.credit_text(0 if bool(r["free"]) else int(r["price"])), Palette.display(),
		UiTheme.font_px(UiTheme.TITLE) + UiTheme.SP_S, Palette.PENCIL_THREAT)  # PTK2 CR1/CR2: red "$N", "$0" when free
	price.name = "ReadPrice"
	price.position = Vector2(W - price.get_minimum_size().x, 0)
	_read_box.add_child(price)
	var nm := BRewardLook.text(String(r["name"]), Palette.display(), UiTheme.font_px(UiTheme.TITLE) + UiTheme.SP_S, Palette.TEXT_HI)
	nm.name = "ReadName"
	nm.size = Vector2(W - price.get_minimum_size().x - UiTheme.SP_S, 0)
	nm.clip_text = true
	_read_box.add_child(nm)
	var y: float = nm.get_minimum_size().y + UiTheme.SP_XS
	var sub := BRewardLook.text(String(r["sub"]), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
	sub.position = Vector2(0, y)
	_read_box.add_child(sub)
	y += sub.get_minimum_size().y + UiTheme.SP_XS
	var body := BRewardLook.text(String(r["text"]), Palette.body(), UiTheme.font_px(UiTheme.CAPTION) + 1, Palette.TEXT_HI, true)
	body.name = "ReadText"
	body.position = Vector2(0, y)
	body.size = Vector2(W, _read_box.size.y - y)
	body.clip_text = true
	_read_box.add_child(body)
	if String(r["need"]) != "":
		var nd := BRewardLook.text(String(r["need"]), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.PENCIL_PLAN)
		nd.name = "ReadNeed"
		nd.position = Vector2(W - nd.get_minimum_size().x, price.get_minimum_size().y)
		_read_box.add_child(nd)


## The clerk's window: the face and this visit's offer (the free move on a first tier 1 visit, else PAY AT THE WINDOW), and
## the implant UPGRADE rows (once each, bounded scroll).
func _clerk(o: StreetOfferState) -> void:
	var p := Panel.new()
	p.name = "SeamClerk"
	p.position = CLERK.position
	p.size = CLERK.size
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", BHqLook.glass(BHqLook.cyan()))
	add_child(p)
	var cy: Color = BHqLook.cyan()
	var capt: int = UiTheme.font_px(UiTheme.CAPTION)
	var head := BRewardLook.text("> " + tr("MAINFRAME // CLERK"), Palette.mono(), capt, cy)
	head.position = Vector2(FACE_X, UiTheme.SP_S)
	p.add_child(head)
	var offer := Control.new()
	offer.name = "ImplantBox"  # PTE1 MF6: the idle block is the implants' box
	offer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	offer.position = BOX_AREA.position
	offer.size = BOX_AREA.size if not gs.c.imps.is_empty() else Vector2(BOX_AREA.size.x, CLERK.size.y - BOX_AREA.position.y - UiTheme.SP_S)
	p.add_child(offer)
	_implant_box(offer, o)  # PTE1 MF6: the implants' cardboard box stands where the free-move block was
	_read_box = Control.new()
	_read_box.name = "ClerkRead"
	_read_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_read_box.position = offer.position
	_read_box.size = offer.size
	_read_box.visible = false
	p.add_child(_read_box)
	_read_idle = offer
	# PTU1 MF5: the "1 FREE MOVE" header left with the rule; the window still says PAY AT THE WINDOW (the head row, right)
	var t2 := BRewardLook.text(tr("PAY AT THE WINDOW"), Palette.mono(), capt, cy)
	t2.name = "PayAtWindow"
	t2.position = Vector2(CLERK.size.x - FACE_X - t2.get_minimum_size().x, UiTheme.SP_S)
	p.add_child(t2)
	if gs.c.imps.is_empty():
		return
	var rule := ColorRect.new()
	rule.color = Color(cy, 0.5)
	rule.position = Vector2(FACE_X, UP_RULE_Y - UiTheme.SP_XS)
	rule.size = Vector2(CLERK.size.x - FACE_X * 2.0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(rule)
	var uh := BRewardLook.text(tr("UPGRADE YOUR IMPLANTS"), Palette.mono(), capt, cy)
	uh.position = Vector2(FACE_X, UP_RULE_Y + UiTheme.SP_XS)
	p.add_child(uh)
	var sc := ScrollContainer.new()
	sc.name = "ImplantScroll"
	sc.position = Vector2(FACE_X, UP_TOP)
	sc.size = Vector2(CLERK.size.x - FACE_X * 2.0, CLERK.size.y - UP_TOP - UiTheme.SP_S)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.custom_minimum_size = Vector2(sc.size.x - UiTheme.SP_M, 0)
	col.add_theme_constant_override("separation", 0)
	sc.add_child(col)
	for k in gs.c.imps:
		col.add_child(_up_row(k, col.custom_minimum_size.x))


## One carried implant's row: its die, name and upgraded bonus, and the UPGRADE button with the price.
func _up_row(k: String, w: float) -> Control:
	var d: BImplantData = gs.K.implants.get(k) as BImplantData
	var why: Dictionary = gs.ss.shop_why("impup", k)
	var row := Control.new()
	row.name = "UpRow_" + k
	row.custom_minimum_size = Vector2(w, UP_ROW_H)
	UiTip.note(row, TextDb.t(d, "plus") if d != null else k)
	var shade: Color = Color(Palette.NO_TINT, BShopLook.DISABLED_ALPHA) if not why.is_empty() else Palette.NO_TINT
	var die := Control.new()
	die.mouse_filter = Control.MOUSE_FILTER_IGNORE
	die.size = Vector2.ONE * (UP_ROW_H - UiTheme.SP_XS)
	var letter: String = implant_name(k).substr(0, 1).to_upper()
	die.draw.connect(func() -> void: BShopLook.draw_die(die, Rect2(Vector2.ZERO, die.size), letter, false, shade))
	row.add_child(die)
	ImplantChipDress.dress(die, Rect2(Vector2.ZERO, die.size), d, false)  # PRT1 item 3: the masking-tape tags under the letter
	var tx: float = die.size.x + UiTheme.SP_S
	var nm := BRewardLook.text(implant_name(k), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI)
	nm.position = Vector2(tx, 0)
	row.add_child(nm)
	var carrier: String = BCarrierLine.owned(gs, k)  # AV1 (SV1): the carrier under the bonus
	var bonus := BRewardLook.text((TextDb.t(d, "plus") if d != null else "") + ("\n" + carrier if carrier != "" else ""), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_HI)
	# CO2-b2: the bonus wraps whole in the room left of the button (it ran under the price tag); the row grows to fit
	var bw: float = w - tx - UP_BTN_W - UiTheme.SP_S
	var bpx: int = UiTheme.font_px(UiTheme.CAPTION)
	var bh: float = Palette.body().get_multiline_string_size(bonus.text, HORIZONTAL_ALIGNMENT_LEFT, bw, bpx).y
	bonus.autowrap_mode = TextServer.AUTOWRAP_WORD
	bonus.position = Vector2(tx, UP_TEXT_Y)
	bonus.size = Vector2(bw, bh)
	row.custom_minimum_size.y = maxf(UP_ROW_H, UP_TEXT_Y + bh + UiTheme.SP_XS)
	row.add_child(bonus)
	# CO2-b7: the verb is the sticker, its price a kraft tag beside it (a value that changes never sits on a sticker)
	var tag := KraftTag.new((tr("$%d") % PriceRules.hag(gs.c, PriceRules.implant_up_price(gs.c, gs.K))).to_upper(), absi(k.hash()),
		KraftTag.State.SHORT if String(why.get("why", "")) == StreetSession.WHY_CREDITS else KraftTag.State.OK)
	var b: VerbSticker = BVerb.sticker(tr("UPGRADE"), VerbSticker.Fill.YELLOW, UP_PX)
	b.name = "Move_impup_" + k
	b.set_meta("move", "impup:" + k)
	BVerb.seat(b, Vector2(w - UP_BTN_W, 0), Vector2(UP_BTN_W - tag.size.x - UiTheme.SP_M, UP_ROW_H - UiTheme.SP_XS))
	_refuse(b, why)
	b.pressed.connect(func() -> void: intent.emit("impup:" + k))
	row.add_child(b)
	tag.name = "PriceTag_impup_" + k
	tag.position = Vector2(w - tag.size.x, -tag.tie_point().y)  # the knot at the row top, the body hangs inside the row
	row.add_child(tag)
	_hover_read(row, "impup", k)
	_hover_read(b, "impup", k)
	return row


# ---------------------------------------------------------------- the counter: the deck roll and the action strip

## The deck's groups: one per (kind, upgrade level), in order of first appearance; `ids` are its copies' card ids.
func _make_groups(op: BOperativeState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at: Dictionary = {}
	if op == null:
		return out
	for card in op.deck:
		var key: String = _group_key(card)
		if not at.has(key):
			at[key] = out.size()
			out.append({"key": key, "k": card.k, "up": card.up, "ids": []})
		(out[int(at[key])]["ids"] as Array).append(card.id)
	return out


func _group_key(card: TakeoverCardState) -> String:
	return "%s|%d" % [card.k, card.up]


func _group(key: String) -> Dictionary:
	for g in _groups:
		if String(g["key"]) == key:
			return g
	return {}


## The card types present in the deck (sorted), for the filter tabs.
func _kinds() -> Array[String]:
	var out: Array[String] = []
	for g in _groups:
		var kind: String = gs.K.card(String(g["k"])).kind
		if not out.has(kind):
			out.append(kind)
	IdSort.sort_ids(out)
	return out


func _count_of(kind: String) -> int:
	var n: int = 0
	for g in _groups:
		if kind == FILTER_ALL or gs.K.card(String(g["k"])).kind == kind:
			n += (g["ids"] as Array).size()
	return n


## The counter: the closed SLAP STACK notebook on it (PTE1 MF1; gone from the counter while it is open over the pegboard).
func _counter() -> void:
	var ctr: Control = BShopLook.counter(COUNTER)
	ctr.name = "SeamCounter"
	add_child(ctr)
	_counter_kit(ctr)
	_counter_box(ctr, gs.c.offer)
	if _book_open:
		return
	var nb := ShopC2OpenBook.new(_groups, func(k: String) -> BCardData: return gs.K.card(k))
	nb.name = "SlapStackNotebook"
	nb.position = BOOK_AT
	nb.pressed.connect(func() -> void:
		_book_anim = true
		_open_book(true))
	ctr.add_child(nb)


## The open SLAP STACK (PTE1 MF1): a notebook cover over the pegboard with the deck's pages inside: its head (tape, the filter tabs,
## CLOSE), the sticker roll and the action strip. It holds the mouse over the pegboard it covers.
func _book(op: BOperativeState) -> void:
	var look: NotebookLook = NotebookLook.shared()
	var cover := Panel.new()
	cover.name = "SlapStack"
	cover.position = BOOK.position
	cover.size = BOOK.size
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	cover.add_theme_stylebox_override("panel", BRewardLook.box(look.closed_cover, look.pen, 2.0, 6))
	add_child(cover)
	var page := Panel.new()
	page.name = "BookPage"
	page.position = Vector2.ONE * BOOK_INSET
	page.size = BOOK.size - Vector2.ONE * BOOK_INSET * 2.0
	page.add_theme_stylebox_override("panel", BRewardLook.box(look.paper, Palette.KRAFT_FIBRE, 1.0, 3))
	cover.add_child(page)
	page.add_child(BShopLook.header_tag(tr("SLAP STACK"), Vector2(UiTheme.SP_M, UiTheme.SP_XS)))
	if _arming:  # the armed UPGRADE says what the next press does
		var hint := BRewardLook.text(tr("Pick a sticker to slap the UPGRADE on"), Palette.hand(), UiTheme.font_px(UiTheme.LABEL), Palette.INK)
		hint.name = "ArmedHint"
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.position = Vector2(HINT_X, UiTheme.SP_S)
		page.add_child(hint)
	var close: VerbSticker = BVerb.sticker(tr("CLOSE"), VerbSticker.Fill.BLUE)
	close.name = "BookClose"
	BVerb.seat(close, Vector2(ROLL.end.x - CLOSE_SLOT.x, UiTheme.SP_XS), CLOSE_SLOT)
	close.pressed.connect(_close_book)
	page.add_child(close)
	var capt: int = UiTheme.font_px(UiTheme.CAPTION)
	var tx: float = ROLL.end.x - CLOSE_SLOT.x - UiTheme.SP_S
	var tabs: Array[String] = [FILTER_ALL]
	tabs.append_array(_kinds())
	tabs.reverse()
	for kind in tabs:
		var word: String = tr("ALL") if kind == FILTER_ALL else kind
		var tb := Button.new()
		tb.name = "Tab_" + ("ALL" if kind == FILTER_ALL else kind)
		tb.toggle_mode = true
		tb.button_pressed = _filter == kind
		tb.text = "%s %d" % [word, _count_of(kind)]
		BShopLook.tab_button(tb, capt, _filter == kind)
		tb.size = tb.get_combined_minimum_size()
		tx -= tb.size.x + UiTheme.SP_XS
		tb.position = Vector2(tx, UiTheme.SP_XS)
		var fk: String = kind
		tb.pressed.connect(func() -> void: _set_filter(fk))
		page.add_child(tb)
	_roll(page, op)
	_strip = Control.new()
	_strip.name = "ActionStrip"
	_strip.position = STRIP.position
	_strip.size = STRIP.size
	page.add_child(_strip)
	_fill_strip()
	if _book_anim:
		_book_anim = false
		_grow_book(cover, true)


## The SLAP STACK comes up from the counter to its place over the pegboard, or (not `up`) goes back down.
func _grow_book(cover: Control, up: bool) -> Tween:
	if not Motion.animating():
		return null
	var low := COUNTER.position + BOOK_AT
	var small := Vector2.ONE * (ShopC2OpenBook.SMALL * NotebookLook.shared().book_rect.size.x / BOOK.size.x)
	if up:
		cover.position = low
		cover.scale = small
	var way := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if up else Tween.EASE_IN)
	way.tween_property(cover, ^"position", BOOK.position if up else low, BOOK_SECONDS)
	way.tween_property(cover, ^"scale", Vector2.ONE if up else small, BOOK_SECONDS)
	return way


## The sticker roll: a horizontal scroll of a two-row grid on the backing paper, one sticker per kind and upgrade level.
func _roll(ctr: Control, op: BOperativeState) -> void:
	var back := Panel.new()
	back.name = "DeckRoll"
	back.position = ROLL.position
	back.size = ROLL.size
	back.add_theme_stylebox_override("panel", BRewardLook.box(Palette.NOTE_PAPER, Palette.KRAFT_FIBRE, 2.0, 4))
	ctr.add_child(back)
	if op == null:
		return
	var sc := ScrollContainer.new()
	sc.name = "DeckScroll"
	sc.position = Vector2(UiTheme.SP_XS, UiTheme.SP_XS)
	sc.size = ROLL.size - Vector2(UiTheme.SP_S, UiTheme.SP_S)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	back.add_child(sc)
	var shown: Array[Dictionary] = []
	for g in _groups:
		if _filter == FILTER_ALL or gs.K.card(String(g["k"])).kind == _filter:
			shown.append(g)
	var grid := GridContainer.new()
	grid.name = "DeckList"
	grid.columns = maxi(1, ceili(float(shown.size()) / float(ROLL_ROWS)))
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	sc.add_child(grid)
	_roll_cells.clear()
	for g in shown:
		var cell: Control = _cell(g, op)
		_roll_cells[String(g["key"])] = cell
		grid.add_child(cell)


## One roll cell: the sticker (cost pip), xN when more than one copy, and "no target" when TRANSFORM has nowhere to go.
func _cell(g: Dictionary, op: BOperativeState) -> Control:
	var key: String = String(g["key"])
	var ids: Array = g["ids"]
	var cell := Control.new()
	cell.name = "Cell_" + key.replace("|", "_")
	cell.custom_minimum_size = CELL
	var hl := Panel.new()
	hl.name = "Pick"
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hl.size = CELL
	hl.add_theme_stylebox_override("panel", BRewardLook.box(Color(Palette.PENCIL_PLAN, 0.3), Palette.PENCIL_PLAN, 2.0, 4))
	hl.visible = key == _sel
	cell.add_child(hl)
	var st := BRewardSticker.new().setup(String(g["k"]), int(g["up"]), gs.K.card(String(g["k"])), STICKER_BOX)
	st.name = "Sticker"
	st.position = STICKER_AT
	st.set_selected(key == _sel)
	UiTip.note(st, "%s%s" % [card_name(String(g["k"])), "+".repeat(int(g["up"]))])
	st.pressed.connect(func() -> void: _pick(key, int(ids[0])))
	cell.add_child(st)
	if ids.size() > 1:
		var n := BRewardLook.text("x%d" % ids.size(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), NotebookLook.shared().pen)
		n.name = "Count"
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.position = Vector2(CELL.x - n.get_minimum_size().x - UiTheme.SP_XS, 0)
		cell.add_child(n)
	var why_t: Dictionary = gs.ss.shop_why("transform", str(ids[0]))
	if String(why_t.get("why", "")) in [StreetSession.WHY_NO_TRANSFORM, StreetSession.WHY_UNIQUE]:
		var nt := BRewardLook.text(tr("no target"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_LO)
		nt.name = "NoTarget"
		nt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nt.position = Vector2((CELL.x - nt.get_minimum_size().x) * 0.5, CELL.y - nt.get_minimum_size().y)
		cell.add_child(nt)
	return cell


## A deck sticker pressed: the armed UPGRADE sticker goes on an un-upgraded one at once; else it is selected as before.
func _pick(key: String, card_id: int) -> void:
	if _arming:
		if _plain_key(key):
			intent.emit("upgrade:%d" % card_id)
		return
	_select(key)


func _set_filter(kind: String) -> void:
	_filter = kind
	_rebuild()


## Selects the sticker of group `key` (a second press on the selected one closes the strip) and opens its action strip.
func _select(key: String) -> void:
	_sel = "" if _sel == key else key
	if _strip == null or not is_instance_valid(_strip):
		return
	for ck in _roll_cells:
		var cell: Control = _roll_cells[ck]
		(cell.get_node("Pick") as Control).visible = ck == _sel
		(cell.get_node("Sticker") as BRewardSticker).set_selected(ck == _sel)
	_fill_strip()
	ShopC2Dress.dress_selection(self)  # art r5


## The action strip of the selected sticker: its picture, name and count, and UPGRADE / REMOVE / TRANSFORM on ONE copy
## (the group's first card); hidden when nothing is selected.
func _fill_strip() -> void:
	clear(_strip)
	var g: Dictionary = _group(_sel)
	_strip.visible = true
	if g.is_empty():
		return  # CO2-b1 (A-210): nothing selected, nothing said (the price on each action says what it costs)
	var op: BOperativeState = gs.ss.runner()
	var ids: Array = g["ids"]
	var card: TakeoverCardState = op.card(int(ids[0]))
	var bg := Panel.new()
	bg.name = "StripBack"
	bg.size = _strip.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_theme_stylebox_override("panel", BRewardLook.box(Palette.NOTE_YELLOW, Palette.PENCIL_PLAN, 2.0, 6))
	_strip.add_child(bg)
	var st := BRewardSticker.new().setup(String(g["k"]), int(g["up"]), gs.K.card(String(g["k"])), STRIP_STICKER)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st.position = Vector2(UiTheme.SP_XS, (_strip.size.y - STRIP_STICKER.y) * 0.5)
	_strip.add_child(st)
	var nm := BRewardLook.text("%s%s" % [card_name(String(g["k"])), "+".repeat(int(g["up"]))], Palette.display(), UiTheme.font_px(UiTheme.TITLE),
		Palette.INK)
	nm.name = "StripName"
	nm.position = Vector2(STRIP_STICKER.x + STRIP_NAME_X, 0)
	_strip.add_child(nm)
	var sub := BRewardLook.text(tr("x%d . acts on one copy") % ids.size(), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK)
	sub.position = Vector2(nm.position.x, nm.position.y + nm.get_minimum_size().y)
	_strip.add_child(sub)
	var x: float = STRIP_BTN_X
	var bw: float = (_strip.size.x - x - UiTheme.SP_S * 2.0) / 2.0  # PTU1 MF5: the UPGRADE sticker is the one way to upgrade here
	var id: String = str(card.id)
	var rows: Array = [
		["remove", tr("REMOVE"), PriceRules.hag(gs.c, PriceRules.remove_price(op, gs.K)), true, BRewardLook.PINK],
		["transform", tr("TRANSFORM"), PriceRules.hag(gs.c, PriceRules.transform_price(op, gs.K)), false, Palette.NEON_VIOLET]]
	for r in rows:
		var b: Button = _service(String(r[0]), id, String(r[1]), int(r[2]), bool(r[3]), r[4] as Color, bw)
		_seat(b, Vector2(x, (_strip.size.y - STRIP_BTN_H) * 0.5))
		_strip.add_child(b)
		x += bw + UiTheme.SP_S


## One deck service button: the verb, the price (struck, with FREE, on the free move) and, when the purse is short, "need N".
## Refused = dimmed with the reason on hover.
func _service(w: String, id: String, word: String, price: int, can_free: bool, _ink: Color, width: float) -> Button:
	var why: Dictionary = gs.ss.shop_why(w, id)
	var free: bool = _free and can_free
	var fill: int = VerbSticker.Fill.BLUE if w == "upgrade" else (VerbSticker.Fill.PINK if w == "remove" else VerbSticker.Fill.YELLOW)
	var b: VerbSticker = BVerb.sticker(word, fill)  # PTR1 RW13: the verb alone; the price is circled grease pen on its corner
	BCostPen.attach(b, BCostPen.credit_text(0 if free else price), Vector2(b.size.x - SERVICE_PEN_DX, SERVICE_PEN_DY), 0.0, GreasePencilMark.Ink.CREDIT)
	b.name = "Move_%s_%s" % [w, id]
	b.set_meta("move", "%s:%s" % [w, id])
	b.set_meta(SLOT_META, Vector2(width, STRIP_BTN_H))
	_refuse(b, why)
	b.pressed.connect(func() -> void: intent.emit("%s:%s" % [w, id]))
	return b


## The LEAVE sticker, bottom right of the counter.
func _leave() -> void:
	var b: HoloSticker = BShopLook.leave_sticker()
	b.name = "Move_leave"
	b.set_meta("move", "leave")
	b.size = b.get_combined_minimum_size()
	b.position = Vector2(LEAVE_AT.x + (LEAVE_SIZE.x - b.size.x) * 0.5, LEAVE_AT.y + (LEAVE_SIZE.y - b.size.y) * 0.5)
	b.pressed.connect(func() -> void: intent.emit("leave"))
	add_child(b)


# ---------------------------------------------------------------- helpers

## A refused move: the control is disabled and dimmed, the reason (BWords) is its hover text.
func _refuse(b: Control, why: Dictionary) -> void:
	if why.is_empty():
		return
	if b is BaseButton:
		(b as BaseButton).disabled = true
	UiTip.note(b, BWords.why(why))
