class_name BEventPage
extends Control
## EV1 (C8): a data event (offer.ev_new) as one torn page of the stash scene. Each option is one icon row (the kit's BIconRow: a pictogram on a
## tag-coloured sticker, ONE short line "label . price -> effects", the whole effect on hover) built from EventRules.preview; an option that
## cannot be taken now is dimmed with its reason (EventRules.why decides); a `choose` option opens a strip of the legal cards (EventRules.legal_ids);
## an UNKNOWN event shows only the price. A press emits the move (`ev:OPTION[:CARDID]`); `ev:leave` is the last row. View only: it reads the
## session and changes nothing (Signal Up).

## The page is asking for this move (ev:OPTION, ev:OPTION:CARDID or ev:leave).
signal chosen(move: String)

const PAGE := Vector2(620.0, 500.0)
const ROW_H := 44.0
const ROW_GAP := 6.0
const PAD := 22.0
const HEAD_H := 54.0
const CARD_SIZE := Vector2(96, 70)
const DIM_ALPHA := 0.45
## The tag (TalentPictograms) whose pictogram and colour stand for a verb on its icon row.
const VERB_TAG: Dictionary = {
	"CREDITS": "ECON", "LOSE_CARD": "SHRED", "HEAT_UP": "DAMAGE", "HEAL": "MEND", "IMPLANT": "KIT", "UPGRADE_CARD": "SUPPORT",
	"UPGRADE_RANDOM": "SUPPORT", "HEAT_DOWN": "SLOW", "CARD_OFFER": "SNIPE", "NONE": "BLOCK",
}

var ss: StreetSession = null
var ev: BEventData = null
## The `choose` option whose card strip is open ("" = none).
var choosing: String = ""
## option id -> its row control, and card id -> its sticker (for tests and art).
var rows: Dictionary = {}
var cards: Dictionary = {}
var _legal: PackedStringArray = PackedStringArray()


## Call Down: the page of the session's data event.
func setup(p_ss: StreetSession) -> BEventPage:
	ss = p_ss
	ev = ss.K.events.get(ss.c.offer.ev, null)
	name = "EventPage"
	size = PAGE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	return self


## Opens (or closes) the card strip of `choose` option `oid`.
func open_choice(oid: String) -> void:
	choosing = "" if choosing == oid else oid
	_build()


## The page's own words for the cost of an option.
static func price_text(cost: Dictionary) -> String:
	match String(cost.get("verb", "NONE")):
		"CREDITS": return TranslationServer.translate("$%d") % int(cost.get("n", 0))
		"LOSE_CARD": return TranslationServer.translate("lose a card")
	return TranslationServer.translate("$0")


## One effect {verb, n} in a few words; `health` is what one point of the street's health is in the integrity the player sees.
static func effect_text(f: Dictionary, health: float = 1.0) -> String:
	var n: int = int(f.get("n", 0))
	match String(f.get("verb", "")):
		"CREDITS": return TranslationServer.translate("+$%d") % n
		"HEAT_UP": return TranslationServer.translate("Heat +%d") % n
		"HEAT_DOWN": return TranslationServer.translate("Heat -%d") % n
		"HEAL": return TranslationServer.translate("heal %d") % roundi(n * health)
		"IMPLANT": return TranslationServer.translate("an implant")
		"UPGRADE_CARD": return TranslationServer.translate("upgrade a card")
		"UPGRADE_RANDOM": return TranslationServer.translate("upgrade a random card")
		"CARD_OFFER": return TranslationServer.translate("pick a card")
	return ""


## The effects of a preview as short words: loss then gain (a RANDOM option: "one of a / b").
static func effects_text(pv: Dictionary, health: float = 1.0) -> String:
	var out := PackedStringArray()
	for l in pv.get("loss", []):
		out.append(effect_text(l, health))
	if pv.has("outcomes"):
		var alts := PackedStringArray()
		for q in pv["outcomes"]:
			var g := PackedStringArray()
			for f in (q as Dictionary)["gain"]:
				g.append(effect_text(f, health))
			alts.append(" ".join(g))
		out.append(TranslationServer.translate("one of %s") % " / ".join(alts))
	else:
		for g in pv.get("gain", []):
			out.append(effect_text(g, health))
	return ", ".join(out)


## The short line of an option: label . price -> effects (an UNKNOWN event: label . price only).
func line_of(opt: Dictionary) -> String:
	var pv: Dictionary = EventRules.preview(ss, opt)
	var s: String = "%s . %s" % [String(opt["label"]), price_text(pv["cost"])]
	if ev.event_kind == "UNKNOWN" or String(opt["id"]) == EventRules.LEAVE:
		return s if String(opt["id"]) != EventRules.LEAVE else String(opt["label"])
	var fx: String = effects_text(pv, FwStreetAdapter.integrity_per_health(ss.c.street))
	return s if fx == "" else "%s -> %s" % [s, fx]


## The words of why option `opt` cannot be taken now ("" = it can).
func why_words(opt: Dictionary) -> String:
	var oid: String = String(opt["id"])
	if _is_legal(opt):
		return ""
	var cost: Dictionary = opt["cost"]
	if String(cost.get("verb", "")) == "CREDITS" and ss.c.purse() < EventRules.n_of(cost, ss.K):
		return BWords.why({"why": "not_enough_credits", "need": EventRules.n_of(cost, ss.K), "have": ss.c.purse()})
	return tr("Not available right now.")


func _is_legal(opt: Dictionary) -> bool:
	var oid: String = String(opt["id"])
	if oid == EventRules.LEAVE:
		return true
	for m in _legal:
		if m == "ev:" + oid or m.begins_with("ev:%s:" % oid):
			return true
	return false


func _build() -> void:
	for ch in get_children():
		ch.queue_free()
		remove_child(ch)
	rows.clear()
	cards.clear()
	if ev == null:
		return
	_legal = EventRules.legal_ids(ss)
	var sheet: Control = BStashLook.torn_page(PAGE, 5)
	sheet.name = "Sheet"
	sheet.rotation = 0.0
	add_child(sheet)
	var head := Label.new()
	head.name = "Head"
	head.text = TextDb.t(ev, "label").to_upper()
	head.add_theme_font_override("font", Palette.display())
	head.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.HEADING))
	head.add_theme_color_override("font_color", Palette.INK)
	head.position = Vector2(PAD, PAD * 0.6)
	head.size = Vector2(PAGE.x - PAD * 2.0, HEAD_H)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	var y: float = HEAD_H + PAD * 0.6
	for o in ev.options:
		var opt: Dictionary = o
		y = _row(opt, y)
		if choosing == String(opt["id"]):
			y = _strip(opt, y)


func _row(opt: Dictionary, y: float) -> float:
	var oid: String = String(opt["id"])
	var why: String = why_words(opt)
	var pv: Dictionary = EventRules.preview(ss, opt)
	var b := Button.new()
	b.name = "Opt_" + oid
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(PAD, y)
	b.size = Vector2(PAGE.x - PAD * 2.0, ROW_H)
	var tag: String = _tag_of(opt, pv)
	var line: String = line_of(opt)
	var tip: String = line if why == "" else "%s\n%s" % [line, why]
	var row: BIconRow = BIconRow.new().setup(TalentPictograms.key_of(tag), TalentStickerKit.tag_fill(tag), line, tip, Palette.INK,
		UiTheme.font_px(UiTheme.BODY))
	row.position = Vector2(UiTheme.SP_S, (ROW_H - BIconRow.ICON_PX) * 0.5 - 4.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	if why != "":
		var r := Label.new()
		r.name = "Why"
		r.text = why
		r.add_theme_font_override("font", Palette.mono())
		r.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		r.add_theme_color_override("font_color", Palette.INK)
		r.position = Vector2(UiTheme.SP_S + BIconRow.ICON_PX + BIconRow.SEP, ROW_H - 16.0)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(r)
		b.modulate.a = DIM_ALPHA
	b.tooltip_text = tip
	b.set_meta("move", "ev:" + oid)
	b.set_meta("why", why)
	b.pressed.connect(func() -> void: _on_row(opt))
	add_child(b)
	rows[oid] = b
	return y + ROW_H + ROW_GAP


func _tag_of(opt: Dictionary, pv: Dictionary) -> String:
	var g: Array = pv.get("gain", [])
	if not g.is_empty():
		return String(VERB_TAG.get(String((g[0] as Dictionary)["verb"]), "ECON"))
	if pv.has("outcomes"):
		return "ECON"
	return String(VERB_TAG.get(String((pv["cost"] as Dictionary).get("verb", "NONE")), "BLOCK"))


func _on_row(opt: Dictionary) -> void:
	if why_words(opt) != "":
		return
	var oid: String = String(opt["id"])
	if String(opt.get("choose", "")) == EventRules.CHOOSE_CARD:
		open_choice(oid)
		return
	chosen.emit("ev:" + oid)


## The strip of legal cards of `choose` option `opt` under its row; returns the y under it.
func _strip(opt: Dictionary, y: float) -> float:
	var oid: String = String(opt["id"])
	var x: float = PAD + UiTheme.SP_M
	var yy: float = y
	for m in _legal:
		if not m.begins_with("ev:%s:" % oid):
			continue
		var cid: int = int(m.get_slice(":", 2))
		var cs: TakeoverCardState = null
		for s: TakeoverCardState in EventRules.choices(ss, opt):
			if s.id == cid:
				cs = s
		if cs == null:
			continue
		if x + CARD_SIZE.x > PAGE.x - PAD:
			x = PAD + UiTheme.SP_M
			yy += CARD_SIZE.y + ROW_GAP
		var st := BRewardSticker.new().setup(cs.k, cs.up, null if ss.c.fw_goods else ss.K.card(cs.k), CARD_SIZE)
		st.name = "Card_%d" % cid
		st.position = Vector2(x, yy)
		var mv: String = m
		st.pressed.connect(func() -> void: chosen.emit(mv))
		add_child(st)
		cards[cid] = st
		x += CARD_SIZE.x + ROW_GAP
	return yy + CARD_SIZE.y + ROW_GAP
