extends BView
## Street offers: the MAINFRAME shop (buy, upgrade, remove, transform, implant upgrade, patch, leave), laid out as the plate
## `round33_shop/shop_v3_layout` (SC4b): the offers are card faces on a pegboard with kraft price tags, the implants in the
## IMPLANTS bay, the deck services in a bounded scrolling DECK panel, the clerk's terminal with the wallet and the patch,
## the run HUD tape on top and the LEAVE sticker. The room rewards, the TERMINAL and the lost room are BRewardScreen (SC3).
## A move the session refuses is a disabled tile with its reason (BWords) on hover, never a line of red text per row.
## Critic shop finish (art): the Campaign A MAINFRAME kit on this layout (BShopLook): the F1b facade with the sign v4 behind
## it (its warm-up and takeover once per visit), the baked pegboards and tapes, implants as firmware dies in foam, the
## concept's plates and kraft tags, REMOVE as the recycle bin, the clerk's face and pencil note, the holo LEAVE sticker.
## Intents: the street session's move ids (`buy:K`, `upgrade:ID`, `leave`, ...). Look tokens: BShopLook.

## The frame at 1280 x 720 (the plate scaled by 2/3), under BGame's top bar.
const TAPE := Rect2(12, 8, 560, 50)
const SIGN := Rect2(12, 70, 64, 614)
const BOARD := Rect2(92, 70, 830, 300)
const DECK_PANEL := Rect2(92, 384, 830, 300)
const CLERK := Rect2(938, 70, 330, 420)
const LEAVE_AT := Vector2(938, 606)
const LEAVE_SIZE := Vector2(330, 64)
const FRAME := Vector2(1280, 720)
## Critic shop finish: the clerk's pencil note under the patch (the room SC4b left empty).
const NOTE_AT := Vector2(96, 360)
const CARD_SIZE := Vector2(150, 205)
const CARD_GAP := 22.0
const CARD_TOP := 54.0
const BAY := Rect2(556, 56, 256, 228)
const HP_BLOCKS := 10
## The deck list's box: it scrolls inside the DECK panel (the rows are fixed height; a 150-card deck stays bounded).
const DECK_W := 798
const DECK_H := 232
const ROW_H := 34.0
const IMP_TILE_H := 52.0
const SERVICE_W := 116.0

var _free: bool = false
## The visit the facade's sign last played for (its warm-up and takeover play once per visit; a rebuild shows it settled).
static var _signed_visit: String = ""


func _rebuild() -> void:
	clear(self)
	var c: BCampaignState = gs.c
	var op: BOperativeState = gs.ss.runner()
	if c.screen == BCampaignState.SCREEN_SAFE:
		_facade()
	_build_tape(op)
	if c.screen == BCampaignState.SCREEN_SAFE:
		_shop(c.offer, op)


## The street behind the shop: the facade and its sign (MainframeFacade); the sign plays once per visit.
func _facade() -> void:
	var s: StreetState = gs.c.street
	var key: String = "%d|%d|%d" % [s.seed, s.street_no, s.depth] if s != null else ""
	var f: MainframeFacade = BShopLook.facade(key, FRAME, TAPE.end.y)
	add_child(f)
	if key == _signed_visit:
		f.sign.settle()
	_signed_visit = key


## The run HUD tape: operative, run health, credits, Heat (the reward pages' tape).
func _build_tape(op: BOperativeState) -> void:
	var c: BCampaignState = gs.c
	var s: StreetState = c.street
	var tape := Panel.new()
	tape.name = "HudTape"
	tape.position = TAPE.position
	tape.size = TAPE.size
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tape.add_theme_stylebox_override("panel", BRewardLook.box(BHqLook.GLASS, BHqLook.cyan(), 2.0, 2))
	add_child(tape)
	var bust_size := Vector2(TAPE.size.y - 8.0, TAPE.size.y - 8.0)
	if op != null:
		var b: Control = BHqLook.bust(op.cls, op.cs, bust_size)
		b.position = Vector2(4, 4)
		tape.add_child(b)
	var x: float = bust_size.x + UiTheme.SP_S + 4.0
	var tpx: int = UiTheme.font_px(UiTheme.TITLE)
	var nm := BRewardLook.text(op.cs if op != null else "?", Palette.display(), tpx, Palette.TEXT_HI)
	nm.position = Vector2(x, 10)
	tape.add_child(nm)
	x += maxf(70.0, nm.get_minimum_size().x + UiTheme.SP_S)
	var bar := Control.new()
	bar.name = "Health"
	bar.position = Vector2(x, 16)
	bar.size = Vector2(120, 18)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp: int = s.hp
	var mx: int = s.max_hp
	bar.draw.connect(func() -> void: BRewardLook.draw_health(bar, Rect2(Vector2.ZERO, bar.size), hp, 0, mx, HP_BLOCKS))
	tape.add_child(bar)
	x += bar.size.x + UiTheme.SP_S
	var hl := BRewardLook.text("%d/%d" % [s.hp, s.max_hp], Palette.display(), tpx, Palette.TEXT_HI)
	hl.position = Vector2(x, 10)
	tape.add_child(hl)
	x += hl.get_minimum_size().x + UiTheme.SP_M
	var cr := BRewardLook.text(tr("%d cr") % c.purse(), Palette.display(), tpx, BRewardLook.LIME)
	cr.name = "Credits"
	cr.position = Vector2(x, 10)
	tape.add_child(cr)
	x += cr.get_minimum_size().x + UiTheme.SP_M
	var ht := BRewardLook.text(tr("HEAT %d") % c.heat, Palette.display(), tpx, Palette.HEAT_FLAGGED)
	ht.name = "Heat"
	ht.position = Vector2(x, 10)
	tape.add_child(ht)


func _shop(o: StreetOfferState, op: BOperativeState) -> void:
	_free = o.free_ok and not o.free_used
	var board: Control = BShopLook.pegboard(BOARD, tr("CARDS"))
	add_child(board)
	_offer_cards(board, o)
	_implant_bay(board, o)
	_deck_panel(op)
	_clerk(o)
	_leave()


# ---------------------------------------------------------------- the pegboard

func _offer_cards(board: Control, o: StreetOfferState) -> void:
	var x: float = UiTheme.SP_L
	for k in o.buy:
		var price: int = PriceRules.card_price(k, gs.K)
		var why: Dictionary = gs.ss.shop_why("buy", k)
		var card := BRewardCard.new().setup(k, 0, gs.K.card(k), CARD_SIZE)
		card.name = "Move_buy_" + k
		card.position = Vector2(x, CARD_TOP)
		card.set_meta("move", "buy:" + k)
		card.pressed.connect(func() -> void: intent.emit("buy:" + k))
		_refuse(card, why)
		board.add_child(card)
		var tag: Control = BShopLook.kraft_tag(_price_word(price, true), not why.is_empty())
		tag.position = Vector2(x + CARD_SIZE.x - tag.size.x - UiTheme.SP_S, CARD_TOP + CARD_SIZE.y + UiTheme.SP_XS)
		board.add_child(tag)
		x += CARD_SIZE.x + CARD_GAP


## The IMPLANTS bay: the implant for sale and an UPGRADE tile per carried implant (bounded, scrolls).
func _implant_bay(board: Control, o: StreetOfferState) -> void:
	var bay: Control = BShopLook.bay(BAY, tr("IMPLANTS"))
	board.add_child(bay)
	var sc := ScrollContainer.new()
	sc.name = "ChipScroll"
	sc.position = Vector2(UiTheme.SP_S, UiTheme.SP_XL)
	sc.size = BAY.size - Vector2(UiTheme.SP_M, UiTheme.SP_XL + UiTheme.SP_S)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bay.add_child(sc)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.custom_minimum_size = Vector2(sc.size.x - UiTheme.SP_M, 0)
	col.add_theme_constant_override("separation", UiTheme.SP_S)
	sc.add_child(col)
	if o.imp_sale != "":
		col.add_child(_chip_tile(implant_name(o.imp_sale), "buyimp", o.imp_sale, PriceRules.implant_price(o.imp_sale, gs.K), "", false))
	for k in gs.c.imps:
		col.add_child(_chip_tile(implant_name(k), "impup", k, PriceRules.implant_up_price(gs.c, gs.K), tr("UPGRADE"), false))


## One implant tile (a button): the chip, its name (and the service word), the kraft price tag.
func _chip_tile(nm: String, w: String, x: String, price: int, word: String, can_free: bool) -> Control:
	var b := Button.new()
	b.name = "Move_%s_%s" % [w, x]
	b.set_meta("move", "%s:%s" % [w, x])
	b.custom_minimum_size = Vector2(BAY.size.x - UiTheme.SP_L - UiTheme.SP_M, IMP_TILE_H)
	b.clip_contents = true
	BShopLook.bare_button(b, UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_HI, Palette.display())
	var tile_w: float = BAY.size.x - UiTheme.SP_L - UiTheme.SP_M
	var chip := Control.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.position = Vector2(UiTheme.SP_XS, UiTheme.SP_XS)
	chip.size = Vector2.ONE * (IMP_TILE_H - UiTheme.SP_XS * 2.0)
	var letter: String = nm.substr(0, 1).to_upper()
	var why: Dictionary = gs.ss.shop_why(w, x)
	var shade: Color = Color(Palette.NO_TINT, BShopLook.DISABLED_ALPHA) if not why.is_empty() else Palette.NO_TINT
	chip.draw.connect(func() -> void: BShopLook.draw_die(chip, Rect2(Vector2.ZERO, chip.size), letter, b.is_hovered(), shade))
	b.mouse_entered.connect(chip.queue_redraw)
	b.mouse_exited.connect(chip.queue_redraw)
	b.add_child(chip)
	var tag: Control = BShopLook.kraft_tag(_price_word(price, can_free), not why.is_empty())
	tag.position = Vector2(tile_w - tag.size.x - UiTheme.SP_S, (IMP_TILE_H - tag.size.y) * 0.5)
	b.add_child(tag)
	var label := BRewardLook.text(("%s %s" % [word, nm]).strip_edges(), Palette.display(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_HI, true)
	label.name = "Name"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(IMP_TILE_H + UiTheme.SP_XS, UiTheme.SP_XS)
	label.size = Vector2(tag.position.x - label.position.x - UiTheme.SP_XS, IMP_TILE_H - UiTheme.SP_XS * 2.0)
	label.clip_text = true
	b.add_child(label)
	_refuse(b, why)
	b.pressed.connect(func() -> void: intent.emit("%s:%s" % [w, x]))
	return b


# ---------------------------------------------------------------- the deck services

func _deck_panel(op: BOperativeState) -> void:
	var panel: Control = BShopLook.pegboard(DECK_PANEL, tr("DECK"))
	panel.name = "DeckPanel"
	add_child(panel)
	if op == null:
		return
	# SH1: a late deck (100+ cards) is a bounded scrolling list of fixed rows; wrapping rows (height-for-width) in an
	# unbounded column sent Control._update_minimum_size into native recursion.
	var sc := ScrollContainer.new()
	sc.name = "DeckScroll"
	sc.position = Vector2(UiTheme.SP_M, 52.0)
	sc.custom_minimum_size = Vector2(DECK_W, DECK_H)
	sc.size = Vector2(DECK_W, DECK_H)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(sc)
	var dl := VBoxContainer.new()
	dl.name = "DeckList"
	dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dl.add_theme_constant_override("separation", UiTheme.SP_XS)
	sc.add_child(dl)
	var up_word: String = tr("UPGRADE")
	var rm_word: String = tr("REMOVE")
	var tf_word: String = tr("TRANSFORM")
	var rm_price: int = PriceRules.remove_price(op, gs.K)
	var tf_price: int = PriceRules.transform_price(op, gs.K)
	var px: int = UiTheme.font_px(UiTheme.BASE_SIZE)
	for card in op.deck:
		var dr := HBoxContainer.new()
		dr.custom_minimum_size = Vector2(0, ROW_H)
		dr.add_theme_constant_override("separation", UiTheme.SP_S)
		dl.add_child(dr)
		var nm := make_label("%s%s" % [card_name(card.k), "+".repeat(card.up)], px, INK)
		nm.custom_minimum_size = Vector2(DECK_W - SERVICE_W * 3.0 - UiTheme.SP_S * 5.0, 0)
		nm.clip_text = true
		nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dr.add_child(nm)
		var id: String = str(card.id)
		dr.add_child(_service("upgrade", id, up_word, PriceRules.upgrade_price(card, op, gs.K), true))
		dr.add_child(_service("remove", id, rm_word, rm_price, true))
		dr.add_child(_service("transform", id, tf_word, tf_price, false))


## One deck service button ("UPGRADE 12 cr"): disabled, with the reason on hover, when the session refuses it.
func _service(w: String, id: String, word: String, price: int, can_free: bool) -> Button:
	var b := Button.new()
	b.name = "Move_%s_%s" % [w, id]
	b.set_meta("move", "%s:%s" % [w, id])
	b.custom_minimum_size = Vector2(SERVICE_W, ROW_H)
	b.text = "%s  %s" % [word, _price_word(price, can_free)]
	BShopLook.plate_button(b, UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_HI, Palette.display(), ROW_H)
	if w == "remove":
		BShopLook.bin_button(b)
	_refuse(b, gs.ss.shop_why(w, id))
	b.pressed.connect(func() -> void: intent.emit("%s:%s" % [w, id]))
	return b


# ---------------------------------------------------------------- the clerk and LEAVE

## The clerk's terminal: the face, the wallet (the plate's numbers), the patch.
func _clerk(o: StreetOfferState) -> void:
	var p := Panel.new()
	p.name = "Clerk"
	p.position = CLERK.position
	p.size = CLERK.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", BRewardLook.box(BHqLook.GLASS, BHqLook.cyan(), 2.0, 2))
	add_child(p)
	var cy: Color = BHqLook.cyan()
	var capt: int = UiTheme.font_px(UiTheme.CAPTION)
	var head := BRewardLook.text("> " + tr("MAINFRAME // CLERK"), Palette.mono(), UiTheme.font_px(UiTheme.BODY), cy)
	head.position = Vector2(UiTheme.SP_M, UiTheme.SP_S)
	p.add_child(head)
	var face: Control = BShopLook.smiley()
	face.position = Vector2(UiTheme.SP_M, 54)
	p.add_child(face)
	var talk := BRewardLook.text(tr("NO REFUNDS.\nNO NAMES.\nCYCLES ONLY."), Palette.mono(), UiTheme.font_px(UiTheme.BODY), cy)
	talk.position = Vector2(UiTheme.SP_M * 2.0 + face.size.x + UiTheme.SP_M, 52)
	p.add_child(talk)
	var rule := ColorRect.new()
	rule.color = Color(cy, 0.5)
	rule.position = Vector2(UiTheme.SP_M, 170)
	rule.size = Vector2(CLERK.size.x - UiTheme.SP_M * 2.0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(rule)
	var wl := BRewardLook.text(tr("WALLET"), Palette.mono(), UiTheme.font_px(UiTheme.LABEL), cy)
	wl.position = Vector2(UiTheme.SP_M, 190)
	p.add_child(wl)
	var wn := BRewardLook.text(str(gs.c.purse()), Palette.display(), UiTheme.font_px(UiTheme.DISPLAY), BRewardLook.LIME)
	wn.name = "Wallet"
	wn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wn.position = Vector2(CLERK.size.x * 0.4, 176)
	wn.size = Vector2(CLERK.size.x * 0.6 - UiTheme.SP_M, UiTheme.font_px(UiTheme.DISPLAY) + UiTheme.SP_S)
	p.add_child(wn)
	var hint := BRewardLook.text(tr("one free move on a first visit") if _free else tr("pay at the window"), Palette.mono(), capt,
		Palette.TEXT_MID)
	hint.position = Vector2(UiTheme.SP_M, 240)
	p.add_child(hint)
	var patch := Button.new()
	patch.name = "Move_patch"
	patch.set_meta("move", "patch")
	patch.position = Vector2(UiTheme.SP_M, 290)
	patch.custom_minimum_size = Vector2(CLERK.size.x - UiTheme.SP_M * 2.0, 56)
	patch.size = patch.custom_minimum_size
	patch.text = "%s  %s" % [tr("PATCH +%d run health") % gs.K.lv("patchHeal"), _price_word(PriceRules.patch_price(o.patches, gs.K), false)]
	BShopLook.plate_button(patch, UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI, Palette.display(), patch.size.y)
	_refuse(patch, gs.ss.shop_why("patch", ""))
	patch.pressed.connect(func() -> void: intent.emit("patch"))
	p.add_child(patch)
	var note: PencilNote = BShopLook.clerk_note()
	note.position = NOTE_AT
	p.add_child(note)


## The LEAVE sticker (the plate's LEAVE THE MAINFRAME).
func _leave() -> void:
	var b: HoloSticker = BShopLook.leave_sticker()
	b.name = "Move_leave"
	b.set_meta("move", "leave")
	b.size = b.get_combined_minimum_size()
	var arrow: Button = BShopLook.leave_arrow()
	var w: float = b.size.x + UiTheme.SP_S + arrow.size.x
	b.position = Vector2(LEAVE_AT.x + (LEAVE_SIZE.x - w) * 0.5, LEAVE_AT.y + (LEAVE_SIZE.y - b.size.y) * 0.5)
	b.pressed.connect(func() -> void: intent.emit("leave"))
	add_child(b)
	arrow.position = Vector2(b.position.x + b.size.x + UiTheme.SP_S, LEAVE_AT.y + (LEAVE_SIZE.y - arrow.size.y) * 0.5)
	arrow.pressed.connect(func() -> void: intent.emit("leave"))
	add_child(arrow)


# ---------------------------------------------------------------- helpers

## "FREE" for the one free move of a first visit (when `can_free`), else the price.
func _price_word(price: int, can_free: bool) -> String:
	return tr("FREE") if _free and can_free else tr("%d cr") % price


## A refused move: the control is disabled and dimmed, the reason (BWords) is its hover text.
func _refuse(b: Control, why: Dictionary) -> void:
	if why.is_empty():
		return
	if b is BaseButton:
		(b as BaseButton).disabled = true
	b.modulate.a = BShopLook.DISABLED_ALPHA if b is BRewardCard else 1.0
	b.tooltip_text = BWords.why(why)
