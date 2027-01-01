class_name BOfferView
extends BView
## Street offers: the MAINFRAME shop, a street stall (C2, designer pick 2026-11-17). What it sells hangs and lies there as things, each with a price tag that is
## its button (`BTakeTag`): the stickers for the fight's deck over the whole pegboard, the implant in the hatch (`BShopHatch`, with those carried on its sill
## and one paper that tells of the chosen thing), and on the counter the first-aid kit (PATCH), the box of parts and the deck's sticker book, which opens
## over the board to be looked at.
## The rules are the street session's: move ids `buy:K`, `buyimp:K`, `patch`, `leave`; control names `Move_<w>_<x>`.
## The named containers `SeamSign`, `SeamPegboard`, `SeamClerk` (the hatch) and `SeamCounter` are where `ShopC2Dress` puts the art.
## Intents: the street session's move ids. Look tokens: BShopLook.

## The frame at 1280 x 686 (under BGame's top bar).
const TAPE := Rect2(12, 8, 560, 50)
const BOARD := Rect2(120, 66, 742, 358)
const CLERK := Rect2(874, 66, 394, 358)
const COUNTER := Rect2(0, 432, 1280, 254)
## The deck's sticker book: where it lies on the counter (px of it), and open over the pegboard (its cover, the page inside, the stickers on the page).
const BOOK_AT := Vector2(372.0, 16.0)
## How long it takes up from the counter and back down.
const BOOK_SECONDS := 0.24
const BOOK := Rect2(16, 66, 1248, 366)
const BOOK_INSET := 8.0
const ROLL := Rect2(6, 46, 1220, 298)
const CLOSE_SLOT := Vector2(104.0, 34.0)
const LEAVE_AT := Vector2(1128, 566)
const LEAVE_SIZE := Vector2(144, 90)
## The sign's facade: smaller than the frame so the whole plate stands above the counter.
const FACADE_SIZE := Vector2(950, 535)
## The stickers for sale, side by side over the board: how large, how far apart, where the first one hangs; its tag hangs from its foot.
const SHEET_SIZE := Vector2(212, 212)
const SHEET_PITCH := 242.0
const SHEET_X := 23.0
const TOO_DEAR := 0.4  ## so bright is what cannot be bought: one sees at once what can
const TOO_DEAR_TAG := 0.62  ## and its tag, whose price is still read
const SPRAY_LIT := 1.75  ## a rarity's spray is mixed for white paper: on the dark board so much lighter
const SHEET_TOP := 50.0
const SHEET_COLUMNS := 3
const TAG_FOOT := Vector2(0.24, 0.93)
## The implant box of parts on the counter: its scale over BStashLook's box.
const BOX_SCALE := 0.46
## On the counter: the middle of the box of parts, the first-aid kit.
const BOX_AT := Vector2(954.0, 122.0)
const KIT_AT := Vector2(40.0, 34.0)
const KIT_SIZE := Vector2(124.0, 92.0)
const PATCH_HEART := Rect2(190.0, 34.0, 30.0, 30.0)
const PATCH_TAG := Vector2(204.0, 70.0)
## The open book: a cell's size, its sticker's size and place in it, how many rows.
const CELL := Vector2(148, 144)
const STICKER_BOX := Vector2(116, 116)
const STICKER_AT := Vector2(14, 0)
const ROLL_ROWS := 2
## The tag on a sticker in the book that can be removed.
const REMOVE_SCALE := 0.66
const REMOVE_AT := Vector2(34, 101)

## The deck's sticker book is open; it was opened by a press on it (then it comes up from the counter).
var _book_open: bool = false
var _book_anim: bool = false
var _groups: Array[Dictionary] = []
var _hatch: BShopHatch = null
var _in_hatch := ""


func _rebuild() -> void:
	clear(self)
	_hatch = null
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
	_groups = _make_groups(op)
	var board: Control = BShopLook.pegboard(BOARD, "STICKERS")
	board.name = "SeamPegboard"
	add_child(board)
	_sheets(board, o)
	_clerk(o)
	_counter()
	_leave()
	if _book_open:
		_book()
	ShopC2Dress.dress(self)  # art r5: the C2 stall's pieces on the seams


# ---------------------------------------------------------------- the pegboard

## The stickers for sale, each hung from a peg with its tag under it. A press on the sticker takes it as one on its tag does.
func _sheets(board: Control, o: StreetOfferState) -> void:
	for i in o.buy.size():
		var k := o.buy[i]
		var why: Dictionary = gs.ss.shop_why("buy", k)
		var card := BRewardSticker.new().setup(k, 0, _face(k), SHEET_SIZE, gs.ss.four_wedge())
		card.name = "Sheet_" + k
		card.position = Vector2(SHEET_X + i * SHEET_PITCH, SHEET_TOP)
		if card.halo_layer != null:
			card.halo_layer.self_modulate = dimmed(SPRAY_LIT)
		board.add_child(card)
		var tag := _take_tag("buy", k, "TAKE", gs.ss.sticker_price(k), why, i)
		if not why.is_empty():
			card.modulate = dimmed(TOO_DEAR)
		tag.hang_at(card.position + SHEET_SIZE * TAG_FOOT)
		board.add_child(tag)
		if why.is_empty():
			card.pressed.connect(tag.pressed.emit)
		_hover_read(card, "buy", k)
		_hover_read(tag, "buy", k)


## The card data `BRewardSticker` draws sticker `k` from; a four-wedge one brings its own.
func _face(k: String) -> BCardData:
	return null if gs.c.fw_goods else gs.K.card(k)


## A ware out of reach stands in the dark: seen through, the layers of a sticker would show.
static func dimmed(k: float) -> Color:
	var c: Color = Palette.NO_TINT * k
	c.a = 1.0
	return c


## The price tag of ware `x` (move `w` or `w:x`) that is its button.
func _take_tag(w: String, x: String, word: String, price: int, why: Dictionary, index: int) -> BTakeTag:
	var t := BTakeTag.new(word, price, why, index)
	var move := w if x == "" else w + ":" + x
	t.name = "Move_" + move.replace(":", "_")
	t.set_meta("move", move)
	if not why.is_empty():
		t.modulate = dimmed(TOO_DEAR_TAG)
	t.pressed.connect(func() -> void: intent.emit(move))
	return t


## Opens or closes the sticker book.
func _open_book(on: bool) -> void:
	_book_open = on
	_rebuild()


## The open book goes back down to the counter (its CLOSE sticker).
func _close_book() -> void:
	var cover := find_child("SlapStack", true, false) as Control
	var way := _grow_book(cover, false) if cover != null else null
	if way == null:
		_open_book(false)
	else:
		way.finished.connect(_open_book.bind(false))


## The implants' box of parts standing on the counter (the one for sale has been taken out of it and hangs in the hatch).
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


## The notebook's chip of implant `d` with its tape, `px` large at `at`.
func _chip(d: BImplantData, px: float, at: Vector2, shade: Color, taped: bool = true) -> Control:
	var die := Control.new()
	die.name = "ImplantChip"
	die.mouse_filter = Control.MOUSE_FILTER_IGNORE
	die.size = Vector2.ONE * px
	die.position = at
	var letter: String = d.build.substr(0, 1) if d != null and d.build != "" else "I"
	var rarity: String = d.rarity if d != null else "common"
	die.draw.connect(func() -> void: NotebookChip.paint(die, Rect2(Vector2.ZERO, die.size), letter, rarity, false, d.id if d != null else ""))
	die.modulate = shade
	if taped:
		ImplantChipDress.dress(die, Rect2(Vector2.ZERO, die.size), d, false)
	return die


## The med patch as a thing: the first-aid kit on the counter with its price tag, what it gives, and its sticker.
func _counter_kit(host: Control) -> void:
	var o: StreetOfferState = gs.c.offer
	var kit: Control = BStashLook.medkit(KIT_SIZE)
	kit.position = KIT_AT
	kit.mouse_filter = Control.MOUSE_FILTER_PASS
	kit.mouse_entered.connect(func() -> void: BStashLook.hover(kit, PackedStringArray()))
	kit.mouse_exited.connect(func() -> void: BStashLook.unhover(kit))
	host.add_child(kit)
	_hover_read(kit, "patch", "")
	var heart := Control.new()
	heart.name = "PatchHeart"
	heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heart.position = PATCH_HEART.position
	heart.size = PATCH_HEART.size
	heart.draw.connect(func() -> void: BShopLook.draw_heart(heart, Rect2(Vector2.ZERO, heart.size)))
	host.add_child(heart)
	var gives := BRewardLook.text("+%d" % _patch_gives(), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
	gives.name = "PatchGives"
	gives.position = PATCH_HEART.position + Vector2(PATCH_HEART.size.x + UiTheme.SP_XS, -4.0)
	host.add_child(gives)
	var tag := _take_tag("patch", "", "PATCH", PriceRules.patch_price(o.patches, gs.K), gs.ss.shop_why("patch", ""), o.buy.size() + 1)
	tag.hang_at(PATCH_TAG)
	host.add_child(tag)
	_hover_read(tag, "patch", "")


## What a patch heals, in the integrity the runner's card and the fight count.
func _patch_gives() -> int:
	return gs.ss.heal_gives(gs.K.lv("patchHeal"))


# ---------------------------------------------------------------- the clerk's window

## While the mouse is on `c`, the paper in the hatch tells of offer `w` (buy / patch) of `x`; after that of what is chosen there again.
func _hover_read(c: Control, w: String, x: String) -> void:
	c.mouse_entered.connect(func() -> void: _hatch.tell(_read_of(w, x)))
	c.mouse_exited.connect(func() -> void: _hatch.tell({}))


## What the paper says of offer (`w`, `x`): {title, text, foot}.
func _read_of(w: String, x: String) -> Dictionary:
	match w:
		"buy":
			if gs.c.fw_goods:
				var f: FwCardData = gs.ss.four_wedge().cards[x]
				return {"title": f.display_name.to_upper(), "text": FwCardWords.of(f), "foot": ""}
			return {"title": card_name(x).to_upper(), "text": BCardText.plain(gs.K.card(x).text_base, BCardText.glossary()), "foot": ""}
		"patch":
			var now := gs.run_health()
			return {"title": "MED PATCH", "text": "+%d RUN HEALTH" % _patch_gives(), "foot": "you %d/%d" % [now["hp"], now["max"]]}
	var d: BImplantData = gs.K.implants[x]
	return {"title": implant_name(x).to_upper(), "text": ImplantChipDress.description(d),
		"foot": BCarrierLine.offered(gs) if w == "buyimp" else BCarrierLine.owned(gs, x)}


## The hatch with what it sells of implants, and the one paper that tells of what is chosen on this page.
func _clerk(o: StreetOfferState) -> void:
	_hatch = BShopHatch.new()
	_hatch.position = CLERK.position
	_hatch.size = CLERK.size
	_hatch.framed = not bool(get_meta(&"room_behind", false))
	add_child(_hatch)
	_hatch.picked.connect(func(id: String) -> void: _in_hatch = id)
	var stock: Array[Dictionary] = []
	if o.imp_sale != "":
		var s := _ware("buyimp", o.imp_sale)
		s["dark"] = not gs.ss.shop_why("buyimp", o.imp_sale).is_empty()
		s["button"] = _take_tag("buyimp", o.imp_sale, "TAKE", PriceRules.hag(gs.c, PriceRules.implant_price(o.imp_sale, gs.K)), gs.ss.shop_why("buyimp", o.imp_sale), o.buy.size())
		stock.append(s)
	for k in gs.c.imps:
		stock.append(_ware("own", k))
	_hatch.show_stock(stock, _in_hatch)


## An implant as the hatch takes it: the one for sale (`w` buyimp) or one that is carried.
func _ware(w: String, id: String) -> Dictionary:
	var d: BImplantData = gs.K.implants.get(id) as BImplantData
	var sale := w == "buyimp"
	var s := _read_of(w, id)
	s.merge({"id": w + ":" + id, "sale": sale, "button": null, "taped": ImplantChipDress.tape_room(d) if sale else 0.0,
		"chip": func(px: float, at: Vector2) -> Control: return _chip(d, px, at, Palette.NO_TINT, sale)})
	return s


# ---------------------------------------------------------------- the counter and the deck's sticker book

## The deck the runner fights with, one entry for each kind of sticker as they first come: {k, up, n}.
func _make_groups(op: BOperativeState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at: Dictionary = {}
	for x in FwStreetAdapter.shown_deck(gs.c, op):
		var k := String(x["k"])
		if not at.has(k):
			at[k] = out.size()
			out.append({"k": k, "up": 0, "n": 0})
		out[at[k]]["n"] += 1
	return out


## The counter with what stands on it; the sticker book is gone from it while it is open over the pegboard.
func _counter() -> void:
	var ctr: Control = BShopLook.counter(COUNTER)
	ctr.name = "SeamCounter"
	add_child(ctr)
	_counter_kit(ctr)
	_counter_box(ctr, gs.c.offer)
	if _book_open:
		return
	var nb := ShopC2OpenBook.new(_groups, _face, gs.ss.four_wedge())
	nb.name = "SlapStackNotebook"
	nb.position = BOOK_AT
	nb.pressed.connect(func() -> void:
		_book_anim = true
		_open_book(true))
	ctr.add_child(nb)


## The open book over the pegboard, with every kind of sticker in the deck. It holds the mouse over the board it covers.
func _book() -> void:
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
	page.add_child(BShopLook.header_tag("SLAP STACK", Vector2(UiTheme.SP_M, UiTheme.SP_XS)))
	var close: VerbSticker = BVerb.sticker("CLOSE", VerbSticker.Fill.BLUE)
	close.name = "BookClose"
	BVerb.seat(close, Vector2(ROLL.end.x - CLOSE_SLOT.x, UiTheme.SP_XS), CLOSE_SLOT)
	close.pressed.connect(_close_book)
	page.add_child(close)
	_roll(page)
	if _book_anim:
		_book_anim = false
		_grow_book(cover, true)


## The book comes up from the counter to its place over the pegboard, or (not `up`) goes back down.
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


## The stickers on the page: two rows on their backing paper, sideways to scroll when there are more.
func _roll(page: Control) -> void:
	var back := Panel.new()
	back.name = "DeckRoll"
	back.position = ROLL.position
	back.size = ROLL.size
	page.add_child(back)
	var sc := ScrollContainer.new()
	sc.name = "DeckScroll"
	sc.position = Vector2(UiTheme.SP_XS, UiTheme.SP_XS)
	sc.size = ROLL.size - Vector2(UiTheme.SP_S, UiTheme.SP_XS)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	back.add_child(sc)
	var grid := GridContainer.new()
	grid.name = "DeckList"
	grid.columns = maxi(1, ceili(_groups.size() / float(ROLL_ROWS)))
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	sc.add_child(grid)
	for g in _groups:
		grid.add_child(_cell(g))


## One kind of sticker in the book, with xN when there are more of it.
func _cell(g: Dictionary) -> Control:
	var cell := Control.new()
	cell.name = "Cell_" + String(g["k"])
	cell.custom_minimum_size = CELL
	var st := BRewardSticker.new().setup(g["k"], 0, _face(g["k"]), STICKER_BOX, gs.ss.four_wedge())
	st.name = "Sticker"
	st.position = STICKER_AT
	cell.add_child(st)
	if int(g["n"]) > 1:
		var n := BRewardLook.text("x%d" % g["n"], Palette.display(), UiTheme.font_px(UiTheme.TITLE), NotebookLook.shared().pen)
		n.name = "Count"
		n.position = Vector2(STICKER_AT.x + (STICKER_BOX.x - n.get_minimum_size().x) * 0.5, -UiTheme.SP_XS)
		cell.add_child(n)
	var op := gs.ss.runner()
	var at := op.fw_cards.find(g["k"]) if gs.c.fw_goods else -1
	if at >= 0:  # won or bought: it can go again, one at a time
		var x := str(at)
		var tag := _take_tag("remove", x, "REMOVE", PriceRules.hag(gs.c, PriceRules.remove_price(op, gs.K)), gs.ss.shop_why("remove", x), at)
		tag.scale = Vector2.ONE * REMOVE_SCALE
		tag.hang_at(REMOVE_AT)
		cell.add_child(tag)
	return cell


## The LEAVE sticker, bottom right of the counter.
func _leave() -> void:
	var b: HoloSticker = BShopLook.leave_sticker()
	b.name = "Move_leave"
	b.set_meta("move", "leave")
	b.size = b.get_combined_minimum_size()
	b.position = Vector2(LEAVE_AT.x + (LEAVE_SIZE.x - b.size.x) * 0.5, LEAVE_AT.y + (LEAVE_SIZE.y - b.size.y) * 0.5)
	b.pressed.connect(func() -> void: intent.emit("leave"))
	add_child(b)
