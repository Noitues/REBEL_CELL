class_name BWeaponsScreen
extends BWorkshopScreen
## SC1 Weapons + roster (B-107 `hq_weapons.png`; designer: "a shop, likely paired with a roster screen"): the station
## chips (STASH = the HQ station's stock, ARMORY <site> = a claimed site's city armory; designer 2026-11-16 names), the
## station's offers as weapon / device cards (family band, stars, DMG / SHOTS / REACH, keyword line, paper price tag;
## sold, can't afford), the roster glass (a row per operative: bust, class, level, the weapons it carries, an EMPTY slot
## when one is free, +SLOT n cr, the locker's spares, MERGE chips for the merges legal now), the merge line and BUY n cr
## (BUY + MERGE when the bought copy merges at once). Moves: `arm:w:ST:I@OP[:m]`, `arm:d:ST:I`, `lmerge:OP:KEY:STAR`,
## `ws:slot:OP`; every refusal in the rules' words. Not built (no rule): dragging a weapon between slots and the locker
## (there is no equip / unequip move). SC1b (A-152): pictograms for the weapons and devices (the raid look's glyph set; the
## abbreviation where art owes one), icon + stars tiles on the roster, the rarity line on each card, and the family filter
## as a second row when a station stocks more than FILTER_OVER weapons.

const CHIP_Y := 82.0
## CO2-b6: the station tabs and the family filters are kit stickers (lettering px at 1280 x 720).
const TAB_PX := 17.0
const FILTER_PX := 13.0
const CARDS := Rect2(160, 118, 630, 520)
## WS1: the sticker card is 178 x 228 (FwWeaponCard draws it inside a 12 px margin); three to a row.
const CARD := Vector2(178, 228)
const CARD_GAP := Vector2(26, 16)
const ROSTER := Rect2(800, 70, 470, 616)
const ROW_H := 126.0
const ROW_BUST := Vector2(70, 96)
const BAR_STEPS := 6
## A sold offer stays on the board, faded to this alpha.
const SOLD_ALPHA := 0.45
## The card's foot the text keeps clear for the price tag and the need note (px).
const TAG_CLEAR := 44.0
## The SOLD slip in place of a sold offer's BUY: its tilt (rad) and its text width (px).
const SLIP_TILT := -0.03
const SLIP_W := 260.0
const BAR_CELL := Vector2(12, 8)
## The family filter row shows when the shown station stocks more weapons than this (A-152); its row costs FILTER_ROW px.
const FILTER_OVER := 6
const FILTER_ROW := 30.0
const FAMILIES: Array[String] = ["AUTO", "HEAVY", "BLAST", "BUILD", "TECH"]
const TILE := Vector2(46, 38)
const LOCK_TILE := Vector2(34, 22)
## CO2-b7: where a weapon card's price tag knot hangs (in from the right edge, up from the foot).
const TAG_KNOT_IN := 96.0
const TAG_KNOT_UP := 58.0

## View selections: the station, the picked offer (kind KIND_W / KIND_D and index; -1 = none) and the buyer.
var station: String = ""
var kind: String = BCampaignArmory.KIND_W
var index: int = -1
var buyer: int = -1
## The family filter ("" = ALL); only offered when the station stocks more than FILTER_OVER weapons.
var family_filter: String = ""


func tab() -> String:
	return TAB_WEAPONS


func _door() -> String:
	return "market"


func _title() -> String:
	return tr("WEAPONS")


func select_move(m: String) -> bool:
	if m.begins_with("arm:"):
		var a: Dictionary = BCampaignArmory.parse(m.trim_prefix("arm:"))
		if a.is_empty():
			return false
		station = String(a["st"])
		kind = String(a["kind"])
		index = int(a["i"])
		if kind == BCampaignArmory.KIND_W:
			buyer = int(a["op"])
		refresh()
		return true
	return m.begins_with("lmerge:") or m.begins_with("ws:slot:")


## The stations with an armory now (HQ first), and the one shown.
func stations() -> Array:
	return gs.armory.stations()


func shown_station() -> Dictionary:
	var ss: Array = stations()
	for S in ss:
		if String(S["id"]) == station:
			return S
	return ss[0] if not ss.is_empty() else {}


## The player word of a station's shop: STASH at HQ, ARMORY <site> elsewhere.
static func station_word(st: String) -> String:
	return TranslationServer.translate("STASH") if st == BCampaignArmory.HQ else TranslationServer.translate("ARMORY %s") % st


## The buyer: the picked operative when stationed at the shown station, else the station's first.
func buyer_op(S: Dictionary) -> BOperativeState:
	if S.is_empty():
		return null
	for o in S["ops"]:
		if (o as BOperativeState).id == buyer:
			return o
	return S["ops"][0]


func _build_page(p: Control) -> void:
	var S: Dictionary = shown_station()
	if S.is_empty():
		var shut := BHqLook.text(_closed_words(), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_MID, true)
		shut.name = "Closed"
		shut.position = CARDS.position + Vector2(0, 120)
		shut.size = Vector2(CARDS.size.x, 0)
		p.add_child(shut)
	else:
		station = String(S["id"])
		_chips(p)
		_cards(p, S)
	_roster(p, S)
	_buy(p, S)


## Why no armory is shown (the rules' words: off, closed, or nobody stationed).
func _closed_words() -> String:
	if not gs.armory.on():
		return BWords.why({"why": BCampaignArmory.WHY_ARMORY, "rule": "off"})
	if gs.c.screen != BCampaignState.SCREEN_MAP or not gs.c.adv.is_empty():
		return BWords.why({"why": BCampaignArmory.WHY_ARMORY, "rule": "closed"})
	return BWords.why({"why": BCampaignArmory.WHY_ARMORY, "rule": "no_station"})


func _chips(p: Control) -> void:
	var x: float = CARDS.position.x
	for S in stations():
		var st: String = S["id"]
		var on: bool = st == station
		var b: VerbSticker = BVerb.sticker(station_word(st), VerbSticker.Fill.YELLOW if on else VerbSticker.Fill.WHITE, TAB_PX, 0.0)  # CO2-b6
		b.name = "Station_" + st
		b.position = Vector2(x, CHIP_Y)
		b.pressed.connect(func() -> void:
			station = st
			index = -1
			refresh())
		p.add_child(b)
		x += b.get_combined_minimum_size().x + 8.0


func _cards(p: Control, S: Dictionary) -> void:
	var st: String = S["id"]
	var of: Dictionary = gs.armory.offers(st)
	var items: Array = []
	for i in (of["w"] as Array).size():
		if of["w"][i] != null:
			items.append([BCampaignArmory.KIND_W, i, String(of["w"][i]), int(of["wp"][i]), (of["sold"]["w"] as Array).has(i)])
	for i in (of["d"] as Array).size():
		if of["d"][i] != null:
			items.append([BCampaignArmory.KIND_D, i, String(of["d"][i]), int(of["dp"][i]), (of["sold"]["d"] as Array).has(i)])
	if index < 0:
		for it in items:
			if not bool(it[4]):
				kind = String(it[0])
				index = int(it[1])
				break
	var cols: int = 3
	var y0: float = CARDS.position.y
	if items.filter(func(it: Array) -> bool: return String(it[0]) == BCampaignArmory.KIND_W).size() > FILTER_OVER:
		_filters(p)
		y0 += FILTER_ROW
		items = items.filter(func(it: Array) -> bool: return _passes(it))
	for n in items.size():
		var at := Vector2(CARDS.position.x + (n % cols) * (CARD.x + CARD_GAP.x), y0 + floori(n / float(cols)) * (CARD.y + CARD_GAP.y))
		_card(p, items[n], at)


## Whether offer `it` shows under the family filter (devices only under ALL).
func _passes(it: Array) -> bool:
	if family_filter == "":
		return true
	var w: BWeaponData = gs.RK.weapons.get(String(it[2])) if String(it[0]) == BCampaignArmory.KIND_W else null
	return w != null and Array(w.type_tags).map(func(t: String) -> String: return t.to_upper()).has(family_filter)


## The second chip row: ALL / AUTO / HEAVY / BLAST / BUILD / TECH.
func _filters(p: Control) -> void:
	var x: float = CARDS.position.x
	for f in [""] + FAMILIES:
		var on: bool = String(f) == family_filter
		var b: VerbSticker = BVerb.sticker(tr("ALL") if String(f) == "" else String(f), VerbSticker.Fill.YELLOW if on else VerbSticker.Fill.WHITE, FILTER_PX, 0.0)  # CO2-b6
		b.name = "Filter_" + (String(f) if String(f) != "" else "ALL")
		b.position = Vector2(x, CHIP_Y + 32.0)
		var ff: String = String(f)
		b.pressed.connect(func() -> void:
			family_filter = ff
			index = -1
			refresh())
		p.add_child(b)
		x += b.get_combined_minimum_size().x + 6.0


func _card(p: Control, it: Array, at: Vector2) -> void:
	if FwWeaponCardModel.has_art(String(it[2])):
		_sticker_card(p, it, at)
	else:
		_plain_card(p, it, at)


## WS1 (art NF34-NF36): the offer as a die-cut sticker in the shape of its kind (FwWeaponCard). The numbers come from the weapon / device content,
## the price is the market price the armory rolled, `need` = the price when the credits do not reach it (the rules' WHY_CREDITS "need"), else 0.
func _sticker_card(p: Control, it: Array, at: Vector2) -> void:
	var k: String = it[2]
	var is_w: bool = String(it[0]) == BCampaignArmory.KIND_W
	var res: Resource = (gs.RK.weapons.get(k) as Resource) if is_w else (gs.RK.devices.get(k) as Resource)
	var price: int = int(it[3])
	var sold: bool = bool(it[4])
	var card := FwWeaponCard.new()
	card.name = "Offer_%s_%d" % [it[0], it[1]]
	card.setup(k, res, gs.RK.cfg, weapon_name(k) if is_w else device_name(k), price, price if gs.c.credits < price and not sold else 0,
		String(it[0]) == kind and int(it[1]) == index, TextDb.t(res, "text") if res != null else "")
	card.position = at - Vector2(card.card_rect().position)
	if sold:
		card.modulate = Color(Palette.NO_TINT, SOLD_ALPHA)
	var kk: String = it[0]
	var ii: int = it[1]
	card.pressed.connect(func() -> void:
		kind = kk
		index = ii
		refresh())
	p.add_child(card)


## An offer the kit has no sticker for (orbit, pod: not stocked by the market): the old panel card.
func _plain_card(p: Control, it: Array, at: Vector2) -> void:
	var k: String = it[2]
	var is_w: bool = String(it[0]) == BCampaignArmory.KIND_W
	var on: bool = String(it[0]) == kind and int(it[1]) == index
	var sold: bool = it[4]
	var w: BWeaponData = gs.RK.weapons.get(k) if is_w else null
	var family: String = (w.type_tags[0] if w != null and not w.type_tags.is_empty() else (tr("DEVICE") if not is_w else "")).to_upper()
	var band_col: Color = _family_color(family)
	var b := Button.new()
	b.name = "Offer_%s_%d" % [it[0], it[1]]
	b.position = at
	b.size = CARD
	var edge: Color = BHqLook.ACTIVE if on else BHqLook.CARD_EDGE
	b.add_theme_stylebox_override("normal", BHqLook.box(BHqLook.CARD, edge, BHqLook.RING_PX if on else BHqLook.EDGE_PX))
	b.add_theme_stylebox_override("hover", BHqLook.box(BHqLook.CARD, BHqLook.ACTIVE, BHqLook.RING_PX))
	b.add_theme_stylebox_override("pressed", BHqLook.box(BHqLook.CARD, BHqLook.ACTIVE, BHqLook.RING_PX))
	var kk: String = it[0]
	var ii: int = it[1]
	b.pressed.connect(func() -> void:
		kind = kk
		index = ii
		refresh())
	if sold:
		b.modulate = Color(Palette.NO_TINT, SOLD_ALPHA)
	p.add_child(b)
	var band := ColorRect.new()
	band.color = band_col
	band.position = Vector2(6, 6)
	band.size = Vector2(CARD.x - 12.0, 74)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(band)
	var fam := BHqLook.text(family, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK)
	fam.position = Vector2(12, 10)
	b.add_child(fam)
	var res0: Resource = (w as Resource) if w != null else gs.RK.devices.get(k)
	var rar: String = String(res0.get("rarity")) if res0 != null and res0.get("rarity") != null else ""
	var stl := BHqLook.text(BHqLook.stars(1) + ("  " + rar.to_upper() if rar != "" else ""), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK)
	stl.name = "Rarity"
	stl.position = Vector2(CARD.x - 12.0 - stl.get_minimum_size().x, 8)
	b.add_child(stl)
	var pic: Control = BHqLook.icon(gs.RK, k, not is_w, Vector2(CARD.x - 20.0, 52), Palette.PAPER)
	pic.name = "Pictogram"
	pic.position = Vector2(10, 24)
	b.add_child(pic)
	var nm := BHqLook.text((weapon_name(k) if is_w else device_name(k)).to_upper(), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
	nm.position = Vector2(10, 84)
	nm.size = Vector2(CARD.x - 20.0, 0)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.size = Vector2(CARD.x - 20.0, 0)
	b.add_child(nm)
	var y: float = 116.0
	if w != null:
		for row in [[tr("DMG"), w.damage], [tr("SHOTS"), w.shots], [tr("REACH"), w.reach]]:
			_bar(b, Vector2(10, y), String(row[0]), int(row[1]), band_col)
			y += 16.0
	var d: Resource = (w as Resource) if w != null else gs.RK.devices.get(k)
	var full: String = TextDb.t(d, "text") if d != null else ""
	var cpx: int = UiTheme.font_px(UiTheme.CAPTION)
	var room: float = CARD.y - y - TAG_CLEAR - 2.0
	var txt := BHqLook.text(FitText.whole_sentences(full, Palette.body(), cpx, CARD.x - 20.0,
		maxi(1, int(room / maxf(Palette.body().get_height(cpx), 1.0)))), Palette.body(), cpx, Palette.TEXT_MID, true)
	UiTip.note(b, full)
	txt.position = Vector2(10, y + 2.0)
	# CO2-b2: the whole text, wrapped (no "..."); it ends above the price tag
	txt.size = Vector2(CARD.x - 20.0, CARD.y - y - TAG_CLEAR)
	b.add_child(txt)
	var price: int = it[3]
	# CO2-b7: the price is a kraft tag (the kit's KraftTag) hung on the card's foot; SHORT (faded, no red) when the credits refuse it
	var tag := KraftTag.new((tr("$%d") % price).to_upper(), absi(("%s_%d" % [it[0], it[1]]).hash()),
		KraftTag.State.SOLD if sold else (KraftTag.State.SHORT if gs.c.credits < price else KraftTag.State.OK))
	tag.name = "PriceTag_%s_%d" % [it[0], it[1]]
	tag.position = at + Vector2(CARD.x - TAG_KNOT_IN, CARD.y - TAG_KNOT_UP) - tag.tie_point()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(tag)
	if not sold and gs.c.credits < price:
		var strike := PencilNote.new(needs_words(price), Palette.PENCIL_THREAT, -0.08)
		strike.position = at + Vector2(8, CARD.y - 30.0)
		# CO2-b1 (A-210): the shortfall shows on the hovered or picked card only (the price tag is the standing state)
		strike.visible = on
		strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.mouse_entered.connect(func() -> void: strike.visible = true)
		b.mouse_exited.connect(func() -> void: strike.visible = on)
		p.add_child(strike)


func _bar(parent: Control, at: Vector2, word: String, n: int, col: Color) -> void:
	var l := BHqLook.text(word, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_LO)
	l.position = at + Vector2(0, -3)
	parent.add_child(l)
	var cells := Control.new()
	cells.position = at + Vector2(56, 0)
	cells.size = Vector2(BAR_STEPS * (BAR_CELL.x + 2.0) + 24.0, BAR_CELL.y)
	cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cells.draw.connect(func() -> void:
		for i in BAR_STEPS:
			cells.draw_rect(Rect2(i * (BAR_CELL.x + 2.0), 0, BAR_CELL.x, BAR_CELL.y), col if i < n else Palette.DESK_METAL)
		cells.draw_string(Palette.mono(), Vector2(BAR_STEPS * (BAR_CELL.x + 2.0) + 6.0, BAR_CELL.y + 1.0), "-" if n < 0 else str(n),
			HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_HI))
	parent.add_child(cells)


## A weapon family's band color (the raid look's role colors; unknown families: the net cyan).
static func _family_color(f: String) -> Color:
	match f:
		"HEAVY": return Palette.ROUTE_ELITE
		"TECH": return Palette.NEON_VIOLET
		"BUILD": return Palette.RESIST_GOLD.darkened(0.25)
		"BLAST": return Palette.CELL_PINK
		"AUTO": return Palette.ROUTE_FIGHT.darkened(0.3)
		"DEVICE": return Palette.CORP_SOLACE.darkened(0.35)
	return BHqLook.cyan().darkened(0.3)


func _roster(p: Control, S: Dictionary) -> void:
	var glass := Panel.new()
	glass.name = "Roster"
	glass.position = ROSTER.position
	glass.size = ROSTER.size
	glass.add_theme_stylebox_override("panel", BHqLook.glass(BHqLook.cyan()))
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(glass)
	var head := BHqLook.text(tr("ROSTER"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BHqLook.cyan())
	head.position = Vector2(12, 8)
	glass.add_child(head)
	var by: BOperativeState = buyer_op(S)
	var here: Array = S.get("ops", [])
	var legal: Array[String] = gs.merge.moves()
	var y: float = 30.0
	for o in gs.c.crew:
		_row(glass, o, Vector2(8, y), by != null and o.id == by.id, here.has(o), legal)
		y += ROW_H


func _row(glass: Control, o: BOperativeState, at: Vector2, on: bool, here: bool, legal: Array[String]) -> void:
	var row := Button.new()
	row.name = "Row_%d" % o.id
	row.position = at
	row.size = Vector2(ROSTER.size.x - 16.0, ROW_H - 6.0)
	row.add_theme_stylebox_override("normal", BHqLook.box(BHqLook.CARD, BHqLook.ACTIVE if on else Palette.TEXT_LO, 3.0 if on else 1.0, 4))
	row.add_theme_stylebox_override("hover", BHqLook.box(BHqLook.CARD, BHqLook.ACTIVE, 2.0, 4))
	row.disabled = not here
	UiTip.note(row, "" if here else BWords.why({"why": BCampaignArmory.WHY_ARMORY, "rule": "no_op"}))
	var oid: int = o.id
	row.pressed.connect(func() -> void:
		buyer = oid
		refresh())
	glass.add_child(row)
	var face := BHqLook.bust(o.cls, o.cs, ROW_BUST)
	face.position = Vector2(6, 5)
	row.add_child(face)
	var nm := BHqLook.text(o.cs.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI if here else Palette.TEXT_LO)
	nm.position = Vector2(84, 2)
	row.add_child(nm)
	var sub := BHqLook.text(tr("%s . LV%d . at %s") % [class_word(o.cls).to_upper(), o.lv, gs.c.station_of(o.id)], Palette.mono(),
		UiTheme.font_px(UiTheme.CAPTION), BHqLook.class_color(o.cls))
	sub.position = Vector2(84, 32)
	row.add_child(sub)
	var h := HBoxContainer.new()
	h.position = Vector2(84, 48)
	h.add_theme_constant_override("separation", 4)
	row.add_child(h)
	var sst: Array = o.sst if o.sst is Array else []
	for j in o.starters.size():
		var st0: int = int(sst[j]) if j < sst.size() and sst[j] != null and int(sst[j]) != 0 else 1
		h.add_child(_slot(o.starters[j], st0, true))
	var spares: Array = []
	for e in o.keep:
		if e.get(BCampaignRaid.F_LK) != null and int(e[BCampaignRaid.F_LK]) != 0:
			if int(e.get("eq", 0)) != 0:
				h.add_child(_slot(String(e["k"]), int(e.get("st", 1)), true))
			else:
				spares.append(e)
		else:
			h.add_child(_slot(String(e["k"]), int(e.get("st", 1)), true))
	if gs.armory.equips(o):
		h.add_child(_slot("", 0, false))
	var slot_move: String = "ws:slot:%d" % o.id
	move_chip(h, tr("+SLOT"), slot_move, gs.ws_why("slot", str(o.id)), gs.ws_slot_cost())
	var lk := HBoxContainer.new()
	lk.position = Vector2(84, 90)
	lk.add_theme_constant_override("separation", 4)
	row.add_child(lk)
	lk.add_child(BHqLook.text(tr("LOCKER"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_LO))
	for e in spares:
		lk.add_child(_slot(String(e["k"]), int(e.get("st", 1)), true, LOCK_TILE))
	var pre: String = "lmerge:%d:" % o.id
	for m in legal:
		if m.begins_with(pre):
			var k: String = m.get_slice(":", 2)
			var st: int = int(m.get_slice(":", 3))
			move_chip(lk, tr("MERGE %s %s > %s") % [weapon_name(k), BHqLook.stars(st), BHqLook.stars(st + 1)], m, {})


## A weapon slot tile: the pictogram over its stars (key "" = the free slot, drawn dashed-empty).
func _slot(key: String, st: int, full: bool, size: Vector2 = TILE) -> Control:
	var box := Panel.new()
	box.custom_minimum_size = size
	box.add_theme_stylebox_override("panel", BHqLook.box(Palette.PAPER if full else Palette.CLEAR, Palette.PAPER if full else BHqLook.ACTIVE, 1.0 if full else 2.0, 3))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not full:
		box.name = "EmptySlot"
		var e := BHqLook.text(tr("EMPTY"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BHqLook.ACTIVE)
		e.position = Vector2(4, size.y * 0.5 - 8.0)
		box.add_child(e)
		return box
	box.name = "Slot_" + key
	UiTip.note(box, weapon_name(key))
	var small: bool = size.y < TILE.y
	var ic: Control = BHqLook.icon(gs.RK, key, false, Vector2(size.x, size.y * (0.9 if small else 0.62)), Palette.INK)
	ic.position = Vector2(0, 0 if small else 1)
	box.add_child(ic)
	if not small:
		var t := BHqLook.text(BHqLook.stars(st), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.RESIST_GOLD.darkened(0.25))
		t.position = Vector2(size.x * 0.5 - t.get_minimum_size().x * 0.5, size.y - t.get_minimum_size().y - 1.0)
		box.add_child(t)
	return box


## The merge line and the BUY stickers for the picked offer and buyer (the rules' refusal under a greyed sticker).
func _buy(p: Control, S: Dictionary) -> void:
	if S.is_empty() or index < 0:
		return
	var st: String = S["id"]
	var of: Dictionary = gs.armory.offers(st)
	var at := Vector2(ROSTER.position.x + 12.0, ROSTER.end.y - 130.0)
	if kind == BCampaignArmory.KIND_D:
		var mv: String = "arm:d:%s:%d" % [st, index]
		var stock: Array = []
		for k in gs.armory.stock_of(st):
			stock.append(device_name(String(k)))
		var line := BHqLook.text(tr("%s devices: %s (%d/%d)") % [station_word(st), ", ".join(stock) if not stock.is_empty() else tr("none"),
			stock.size(), gs.K.lv("siteStockMax")], Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true)
		line.position = at
		line.size = Vector2(ROSTER.size.x - 24.0, 0)
		p.add_child(line)
		var sd := move_sticker(p, tr("BUY"), mv, gs.armory.why(kind, st, index, -1), at + Vector2(220, 30), int(of["dp"][index]))
		_sold_slip(p, sd, (of["sold"]["d"] as Array).has(index))
		return
	var o: BOperativeState = buyer_op(S)
	var k: String = String(of["w"][index]) if of["w"][index] != null else ""
	var mv2: String = "arm:w:%s:%d@%d" % [st, index, o.id]
	var cap := BHqLook.text(tr("MERGE"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_LO)
	cap.position = at
	p.add_child(cap)
	var mg: Dictionary = gs.armory.why(kind, st, index, o.id, true)
	var line2 := BHqLook.text(tr("%s * + %s * > ** (%s)") % [weapon_name(k), weapon_name(k), o.cs.to_upper()] if mg.is_empty()
		else tr("no merge: into %s's slots or locker") % o.cs.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI)
	line2.position = at + Vector2(0, 16)
	p.add_child(line2)
	var x: float = at.x
	if gs.merge.on() and mg.is_empty():
		var s2 := move_sticker(p, tr("BUY + MERGE"), mv2 + ":m", mg, Vector2(x, at.y + 46.0), int(of["wp"][index]))
		x += s2.size.x + PRICE_GAP + 70.0
	var sw := move_sticker(p, tr("BUY"), mv2, gs.armory.why(kind, st, index, o.id), Vector2(x, at.y + 46.0), int(of["wp"][index]))
	_sold_slip(p, sw, (of["sold"]["w"] as Array).has(index))


## Critic UI r1 (HQ): the picked offer is sold: its BUY sticker stays in the tree (greyed, with the rules' reason, for
## the flow and the tests) but is not drawn; a paper slip with the SOLD stamp and the reason sits in its place.
func _sold_slip(p: Control, s: Button, sold: bool) -> void:
	if not sold:
		return
	s.visible = false
	var pt: Control = s.get_meta(PRICE_META, null) as Control
	if pt != null:
		pt.visible = false
	var why: Control = p.get_node_or_null(NodePath("Why_" + s.name)) as Control
	var words: String = ""
	if why != null:
		why.visible = false
		words = (why as Label).text if why is Label else ""
	var needs: Control = p.get_node_or_null(NodePath("Needs_" + s.name)) as Control
	if needs != null:
		needs.visible = false
	var slip := PanelContainer.new()
	slip.name = "SoldSlip"
	slip.add_theme_stylebox_override("panel", BHqLook.box(Palette.PAPER, Palette.INK, 1.0, 3))
	slip.position = s.position
	slip.rotation = SLIP_TILT
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip.add_child(v)
	v.add_child(BHqLook.text(tr("SOLD"), Palette.display(), UiTheme.font_px(UiTheme.HEADING), Palette.PENCIL_PLAN))
	var l := BHqLook.text(words, Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK, true)
	l.custom_minimum_size = Vector2(SLIP_W, 0)
	v.add_child(l)
	p.add_child(slip)
