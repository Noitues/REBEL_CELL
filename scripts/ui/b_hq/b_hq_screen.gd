class_name BHqScreen
extends Control
## Campaign B HQ workshop + recruit (slice S8b; PORT_SPEC 4.3 "HQ", ART_CANDIDATES 3.6), placeholders for art.
## Shows HQ integrity (as damage to the place), credits and Heat, the workshop (repair, inventory, depot, Vault, device
## stars, weapon slots, a weapon order), the map services (lie low, safety net, card removal / upgrade), the crew
## (class, level, station, traits, talents, weapons, talent offers) and the recruit offers. Every control emits a move
## upward (`intent`); the flow applies it to the session and calls `show_result` (Signal Up, Call Down: this view never
## changes the session). A buy the rules refuse is red with its reason (BHqWhy), before and after it is pressed.
## Contract: docs/handoff/STATE_screens_s8b.md.

## A move for the session (BCampaignSession.move), e.g. "ws:repair", "recruit:CLASS", "talent:1@0".
signal intent(move: String)
## The player leaves the HQ (the flow goes back to the map / the screen it came from).
signal closed()

const COL_W := 360
const REFUSED := Palette.CORP_REBEL_CELL
const ITEM_KEYS: Array[String] = ["repair", "inv", "depot", "vault"]

var gs: BCampaignSession = null
## The last answer in words (what was done, or why it was refused).
var note: String = ""
var note_refused: bool = false
## move id -> Button, rebuilt by `refresh` (tests and the flow find a control by its move).
var buttons: Dictionary = {}
var integrity_art: BHqIntegrityArt = null
var order_pick: OptionButton = null
var order_star: SpinBox = null
var deck_picks: Dictionary = {}
var _body: HBoxContainer = null
var _head: Label = null
var _note: Label = null


## Call Down: the session this screen shows (read only).
func setup(session: BCampaignSession) -> void:
	gs = session
	note = ""
	note_refused = false
	refresh()


## Call Down: the flow applied `move`; `r` is the session's answer. The note says it in words, then the screen redraws.
func show_result(move: String, r: Dictionary) -> void:
	note_refused = not bool(r.get("ok", false))
	note = BHqWhy.text(r) if note_refused else BHqWhy.tr_fmt(TextDb.mark("Done: %s."), [_move_words(move)])
	refresh()


func _ready() -> void:
	theme = UiTheme.build(1.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if gs != null:
		refresh()


## Rebuilds every control from the session.
func refresh() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	buttons.clear()
	deck_picks.clear()
	if gs == null:
		return
	var bg := ColorRect.new()
	bg.color = Palette.NIGHT_SKY
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, UiTheme.SAFE_MARGIN)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiTheme.SP_S)
	m.add_child(v)
	_build_head(v)
	_note = Label.new()
	_note.text = note
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD
	_note.add_theme_color_override("font_color", REFUSED if note_refused else Palette.CELL_ACID)
	v.add_child(_note)
	_body = HBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", UiTheme.GUTTER)
	v.add_child(_body)
	_build_workshop(_column(tr("WORKSHOP")))
	_build_crew(_column(tr("CREW")))
	_build_recruit(_column(tr("RECRUIT")))


func _build_head(v: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UiTheme.GUTTER)
	v.add_child(h)
	integrity_art = BHqIntegrityArt.new()
	integrity_art.custom_minimum_size = Vector2(160, 72)
	integrity_art.set_integrity(c.hq_hp, c.hq_max)
	h.add_child(integrity_art)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var title := Label.new()
	title.text = tr("HQ WORKSHOP")
	title.add_theme_font_size_override("font_size", UiTheme.HEADING)
	t.add_child(title)
	_head = Label.new()
	_head.text = BHqWhy.tr_fmt(TextDb.mark("HQ integrity %d / %d    Credits %d    Heat %d"), [c.hq_hp, c.hq_max, c.credits, c.heat])
	t.add_child(_head)
	if not BCampaignSession.WS_SCREENS.has(c.screen):
		var shut := Label.new()
		shut.text = tr("The workshop opens between raids, back in the city.")
		shut.add_theme_color_override("font_color", REFUSED)
		t.add_child(shut)
	var back := Button.new()
	back.text = tr("BACK")
	back.pressed.connect(func() -> void: closed.emit())
	buttons["close"] = back
	h.add_child(back)


func _column(caption: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.x = COL_W
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", UiTheme.SP_XS)
	sc.add_child(col)
	var cap := Label.new()
	cap.text = caption
	cap.add_theme_font_size_override("font_size", UiTheme.TITLE)
	cap.add_theme_color_override("font_color", PaletteSkins.chrome(Palette.NET_CYAN))
	col.add_child(cap)
	return col


## One buy: a button that emits `move`, its price, and the rules' reason in red when the buy is refused now.
func _item(col: Control, label: String, cost: int, move: String, why: Dictionary) -> Button:
	var b := Button.new()
	b.text = label if cost < 0 else BHqWhy.tr_fmt(TextDb.mark("%s  (%d cr)"), [label, cost])
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.pressed.connect(func() -> void: intent.emit(move))
	buttons[move] = b
	col.add_child(b)
	if not why.is_empty():
		b.add_theme_color_override("font_color", REFUSED)
		var w := Label.new()
		w.text = BHqWhy.text(why)
		w.autowrap_mode = TextServer.AUTOWRAP_WORD
		w.add_theme_color_override("font_color", REFUSED)
		w.add_theme_font_size_override("font_size", UiTheme.CAPTION)
		col.add_child(w)
	return b


func _line(col: Control, text: String, size: int = UiTheme.BODY, color: Color = PaletteSkins.chrome(Palette.TERMINAL_TEXT)) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	col.add_child(l)
	return l


func _build_workshop(col: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	var u: Dictionary = gs.c.up
	_item(col, tr("REPAIR HQ"), K.lv("repairCost"), "ws:repair", gs.ws_why("repair", ""))
	_item(col, BHqWhy.tr_fmt(TextDb.mark("INVENTORY +1  (now %d)"), [int(u["inv"])]), K.lv("buyInv"), "ws:inv", gs.ws_why("inv", ""))
	_item(col, BHqWhy.tr_fmt(TextDb.mark("DEPOT +1  (now %d)"), [int(u["depot"])]), K.lv("buyDepot"), "ws:depot", gs.ws_why("depot", ""))
	_item(col, tr("BUILD THE VAULT") if int(u["vault"]) == 0 else tr("VAULT BUILT"), K.lv("buyVault"), "ws:vault", gs.ws_why("vault", ""))
	_line(col, tr("Device stars"), UiTheme.LABEL, PaletteSkins.chrome(Palette.NET_CYAN))
	for k in gs.cr.workshop_devices:
		var d: BDeviceData = gs.RK.devices.get(k)
		var nm: String = TextDb.t(d, "display_name") if d != null else k
		_item(col, BHqWhy.tr_fmt(TextDb.mark("%s to 2 stars"), [nm]), K.lv("buyDevStar"), "ws:dev:" + k, gs.ws_why("dev", k))
	_line(col, tr("Weapon order (delivered at the next raid)"), UiTheme.LABEL, PaletteSkins.chrome(Palette.NET_CYAN))
	var od: Variant = u.get("order")
	if od is Dictionary and not (od as Dictionary).is_empty():
		_line(col, BHqWhy.tr_fmt(TextDb.mark("Waiting: %s, %d stars"), [_weapon_name(String(od["k"])), int(od["st"])]))
	order_pick = OptionButton.new()
	order_pick.clip_text = true
	for k in _orderable():
		order_pick.add_item(_weapon_name(k))
		order_pick.set_item_metadata(order_pick.item_count - 1, k)
	col.add_child(order_pick)
	order_star = SpinBox.new()
	order_star.min_value = 1
	order_star.max_value = maxi(1, K.lv("orderStarMax"))
	order_star.prefix = tr("stars")
	col.add_child(order_star)
	var ob := Button.new()
	ob.text = tr("ORDER")
	ob.pressed.connect(func() -> void: intent.emit(order_move()))
	buttons["ws:order"] = ob
	col.add_child(ob)
	var ow: Dictionary = gs.ws_why("order", order_move().trim_prefix("ws:order:"))
	if not ow.is_empty():
		ob.add_theme_color_override("font_color", REFUSED)
		_line(col, BHqWhy.text(ow), UiTheme.CAPTION, REFUSED)
	_line(col, tr("City services"), UiTheme.LABEL, PaletteSkins.chrome(Palette.NET_CYAN))
	_item(col, tr("LIE LOW (Heat down)"), K.lv("shopHeat"), "shop:heat", gs.shop_why("heat", ""))
	_item(col, tr("RESTORE THE SAFETY NET"), K.lv("shopNet"), "shop:net", gs.shop_why("net", ""))


## The order move of the picked weapon and star ("ws:order:KEY:STAR").
func order_move() -> String:
	if order_pick == null or order_pick.item_count == 0 or order_pick.selected < 0:
		return "ws:order:"
	return "ws:order:%s:%d" % [String(order_pick.get_item_metadata(order_pick.selected)), int(order_star.value)]


func _orderable() -> Array:
	var ks: Array = []
	for k in gs.RK.weapons:
		if gs.orderable(String(k)):
			ks.append(String(k))
	IdSort.sort_ids(ks)
	return ks


func _weapon_name(k: String) -> String:
	var w: BWeaponData = gs.RK.weapons.get(k)
	return TextDb.t(w, "display_name") if w != null else k


func _class_name(k: String) -> String:
	var d: Resource = gs.K.classes.get(k)
	return TextDb.t(d, "display_name") if d != null else k


func _talent_name(k: String) -> String:
	var d: Resource = gs.RK.talents.get(k)
	if d == null:
		d = gs.RK.traits.get(k)
	return TextDb.t(d, "display_name") if d != null else k


func _names(ks: PackedStringArray, f: Callable) -> String:
	var out: PackedStringArray = PackedStringArray()
	for k in ks:
		out.append(String(f.call(k)))
	return ", ".join(out) if not out.is_empty() else tr("none")


func _build_crew(col: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	if c.crew.is_empty():
		_line(col, tr("No operatives yet."))
	for o in c.crew:
		_line(col, BHqWhy.tr_fmt(TextDb.mark("%s  %s  lv %d  (%d xp)"), [o.cs, _class_name(o.cls), o.lv, o.xp]), UiTheme.LABEL, Palette.CELL_PINK)
		_line(col, BHqWhy.tr_fmt(TextDb.mark("Station: %s"), [c.station_of(o.id)]))
		_line(col, BHqWhy.tr_fmt(TextDb.mark("Traits: %s"), [_names(o.traits, _talent_name)]))
		_line(col, BHqWhy.tr_fmt(TextDb.mark("Talents: %s"), [_names(o.tal, _talent_name)]))
		var ws: PackedStringArray = PackedStringArray()
		for k in o.starters:
			ws.append(_weapon_name(k))
		for kp in o.keep:
			ws.append(BHqWhy.tr_fmt(TextDb.mark("%s %d stars (kept)"), [_weapon_name(String(kp["k"])), int(kp.get("st", 1))]))
		_line(col, BHqWhy.tr_fmt(TextDb.mark("Weapons: %s"), [", ".join(ws) if not ws.is_empty() else tr("none")]))
		var slots: int = int((c.up["slots"] as Dictionary).get(o.id, 0))
		_item(col, BHqWhy.tr_fmt(TextDb.mark("WEAPON SLOT +1  (bought %d)"), [slots]), gs.ws_slot_cost(), "ws:slot:%d" % o.id, gs.ws_why("slot", str(o.id)))
		_build_talents(col, o)
		_build_deck(col, o)


func _build_talents(col: VBoxContainer, o: BOperativeState) -> void:
	if o.offers.is_empty():
		return
	var first: Array = o.offers[0]
	if gs.c.screen != BCampaignState.SCREEN_AFTER:
		_line(col, BHqWhy.tr_fmt(TextDb.mark("%d talent offers wait for the next raid's aftermath."), [o.offers.size()]), UiTheme.CAPTION)
		return
	_line(col, tr("Pick a talent:"), UiTheme.BODY, Palette.CELL_ACID)
	for i in first.size():
		var x: Dictionary = first[i]
		_item(col, _talent_name(String(x["k"])), -1, "talent:%d@%d" % [o.id, i], {})


func _build_deck(col: VBoxContainer, o: BOperativeState) -> void:
	var pick := OptionButton.new()
	pick.clip_text = true
	for cd in o.deck:
		var d: Resource = gs.K.cards.get(cd.k)
		var nm: String = TextDb.t(d, "display_name") if d != null else cd.k
		pick.add_item(nm + "+".repeat(cd.up))
		pick.set_item_metadata(pick.item_count - 1, cd.id)
	col.add_child(pick)
	deck_picks[o.id] = pick
	var h := HBoxContainer.new()
	col.add_child(h)
	for w in ["remove", "upgrade"]:
		var b := Button.new()
		b.text = tr("REMOVE CARD") if w == "remove" else tr("UPGRADE CARD")
		var oid: int = o.id
		var ww: String = w
		b.pressed.connect(func() -> void: intent.emit(card_move(oid, ww)))
		buttons["shop:%s@%d" % [w, o.id]] = b
		h.add_child(b)
	var cid: String = card_move(o.id, "remove").trim_prefix("shop:remove:")
	for w in ["remove", "upgrade"]:
		var why: Dictionary = gs.shop_why(w, cid)
		if not why.is_empty():
			_line(col, BHqWhy.text(why), UiTheme.CAPTION, REFUSED)
		elif cid.is_valid_int():
			var f: Dictionary = gs.c.find_card(int(cid))
			var p: int = PriceRules.remove_price(o, gs.K) if w == "remove" else PriceRules.upgrade_price(f["c"], o, gs.K)
			_line(col, BHqWhy.tr_fmt(TextDb.mark("%s costs %d cr"), [tr("Removal") if w == "remove" else tr("Upgrade"), p]), UiTheme.CAPTION)


## The removal / upgrade move of the card picked in operative `op_id`'s deck ("shop:remove:CARDID").
func card_move(op_id: int, w: String) -> String:
	var pick: OptionButton = deck_picks.get(op_id)
	if pick == null or pick.selected < 0:
		return "shop:%s:" % w
	return "shop:%s:%d" % [w, int(pick.get_item_metadata(pick.selected))]


func _build_recruit(col: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	if not c.rcand_on or c.rcand.is_empty():
		_line(col, tr("No recruits on offer: every class is in the cell."))
	else:
		if c.screen != BCampaignState.SCREEN_MAP:
			_line(col, tr("Recruits join from the city map."), UiTheme.CAPTION, REFUSED)
		for o in c.rcand:
			_line(col, BHqWhy.tr_fmt(TextDb.mark("%s  %s"), [o.cs, _class_name(o.cls)]), UiTheme.LABEL, Palette.CELL_PINK)
			_line(col, BHqWhy.tr_fmt(TextDb.mark("Traits: %s"), [_names(o.traits, _talent_name)]), UiTheme.CAPTION)
			var lack: Dictionary = {} if c.credits >= gs.recruit_cost() else {"ok": false, "why": BCampaignSession.WHY_CREDITS, "need": gs.recruit_cost(), "have": c.credits}
			_item(col, tr("RECRUIT"), gs.recruit_cost(), "recruit:" + o.cls, lack)
	_line(col, tr("Weapon merges"), UiTheme.LABEL, PaletteSkins.chrome(Palette.NET_CYAN))
	_line(col, tr("Weapons are merged while planning a raid; the HQ shows what each operative carries."), UiTheme.CAPTION)


func _move_words(move: String) -> String:
	var b: Button = buttons.get(move)
	return b.text if b != null else move
