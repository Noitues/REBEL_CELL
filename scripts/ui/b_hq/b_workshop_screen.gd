class_name BWorkshopScreen
extends Control
## SC1 (B-107 plates, NOTES section 2; designer 2026-11-16 "separate high-quality screens, not one tabbed overlay"): the
## shared frame of the three HQ workshop screens (Recruit, Weapons + roster, Talents + dossier), an overlay on the city
## map: the map dimmed and blurred behind it, the door column (CREW / MARKET / DEFENSE, the active door ringed), the HUD
## tape (HQ integrity, credits, Heat), HQ / WORKSHOP with the screen's title, its sibling tabs, ESC. A screen extends
## this and builds its page in `_build_page`. Signal Up, Call Down: the screens emit move ids (`intent`), BGame applies
## them and calls `show_result`; a refusal comes back in words (BWords). View selections (the picked card, operative,
## station, dossier tab) are the only state kept here.

## A move for the session (BCampaignSession.move).
signal intent(move: String)
## ESC: back to the map.
signal closed()
## A sibling tab was pressed (TAB_WEAPONS / TAB_DOSSIER): BGame opens that screen.
signal tab_requested(tab: String)
## The DEFENSE door was pressed: BGame opens the HQ upgrades screen (BHqScreen).
signal defense_requested()

const TAB_WEAPONS := "weapons"
const TAB_TALENTS := "talents"
## PTH1 HQ8: the DOSSIER (the HQ's TALENTS door): a screen of its own, not one of the sibling tabs.
const TAB_DOSSIER := "dossier"
## M11HQ: the sibling tabs are WEAPONS and the DOSSIER (the talents tab, its wall of talents and the recruit tab are gone).
const TABS: Array[String] = [TAB_WEAPONS, TAB_DOSSIER]
## The strings.csv key of each tab's word (a label key, not a content id).
const TAB_KEY := {TAB_WEAPONS: "WEAPONS", TAB_DOSSIER: "ARCHIVE"}
## The frame at 1280 x 720 (the plates at 1920 x 1080 scaled by 2/3).
const REF := Vector2(1280, 720)
const HEAD_X := 424.0
const DOOR_W := 136.0
const DOOR_H := 44.0
const DOOR_GAP := 4.0
const ESC_W := 40.0
const TAB_W := 92.0
const NOTE_H := 22.0
## The primary stickers (HIRE / BUY / TAKE) read as the plates big plate stickers: their lettering (px at 1280 x 720);
## CO2-b6: kit stickers, and the small one (+SLOT, MERGE).
const PRIMARY_PX := 26.0
const CHIP_PX := 14.0
## A paper price tag's smallest size (px).
const TAG_MIN := Vector2(66, 32)
## The grease-pencil answer's tilt (rad).
const NOTE_TILT := -0.02
## A refused primary's NEEDS note: its tilt (rad) and its gap under the sticker (px).
const NEEDS_TILT := -0.06
const NEEDS_GAP := 6.0
## CO2-b7: the meta a priced sticker carries (its KraftTag) and the gap between the sticker and the tag knot.
const PRICE_META := &"price_tag"
const PRICE_GAP := 8.0

var gs: BCampaignSession = null
## The last answer in words (what was done, or why it was refused) and whether it was a refusal.
var note: String = ""
var note_refused: bool = false
## move id -> Button (the buttons whose press sends that move now; tests and the flow find a control by its move).
var buttons: Dictionary = {}
## The page (under the frame) the screen builds into.
## HUD1: the REF frame every page element sits in (scaled to fit under the HUD bar).
var _frame: Control = null
var page: Control = null


## Call Down: the session this screen shows (read only).
func setup(session: BCampaignSession) -> void:
	gs = session
	note = ""
	note_refused = false
	refresh()


## Call Down: the flow applied `move`; `r` is the session's answer. The note says it in words, then the screen redraws.
func show_result(move: String, r: Dictionary) -> void:
	note_refused = not bool(r.get("ok", false))
	note = BWords.why(r) if note_refused else TranslationServer.translate("Done: %s.") % _done_words(move)
	refresh()


## The screen's tab id (TABS).
func tab() -> String:
	return ""


## Selects what move `m` needs (the card, the operative, the station) as a click on them would, so the screen's primary
## sticker sends `m`; false when `m` is not this screen's move. Tests and the mouse flow use it like a click.
func select_move(_m: String) -> bool:
	return false


func _ready() -> void:
	theme = UiTheme.build(1.0)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if gs != null:
		refresh()


## HUD1: scales the REF frame to the room this screen has (never up), centred.
func _fit_frame() -> void:
	if _frame == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var k: float = minf(1.0, minf(size.x / REF.x, size.y / REF.y))
	_frame.scale = Vector2.ONE * k
	_frame.position = (size - REF * k) * 0.5


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_frame()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		closed.emit()
		accept_event()


## Rebuilds the frame and the page from the session.
func refresh() -> void:
	BView.clear(self)
	buttons.clear()
	if gs == null:
		return
	var scrim := GlassScrim.full_screen()
	scrim.dim_alpha = BHqLook.BACKDROP_DIM
	scrim.sync()
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP  # the map behind takes no clicks
	add_child(scrim)
	# HUD1: the 1280 x 720 frame is scaled to fit under the HUD bar (the host gives this screen the room below it)
	_frame = Control.new()
	_frame.name = "Frame"
	_frame.size = REF
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_fit_frame()
	page = Control.new()
	page.name = "Page"
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(page)
	_build_head()
	_build_doors()
	_build_page(page)
	if note != "" and note_refused:
		# critic UI r1 (HQ): a refusal is a red grease-pencil note on the glass, never a console line; a done buy shows on the board itself
		var n := PencilNote.new(note, Palette.PENCIL_THREAT if note_refused else Palette.PENCIL_PLAN, NOTE_TILT)
		n.name = "Note"
		n.position = Vector2(DOOR_W + 24.0, REF.y - NOTE_H - 8.0)
		_frame.add_child(n)


## Each screen builds its page here (positions in the 1280 x 720 frame).
func _build_page(_p: Control) -> void:
	pass


## The screen's title and its subtitle.
func _title() -> String:
	return ""


func _subtitle() -> String:
	return ""


## The door the screen sits behind ("crew" or "market").
func _door() -> String:
	return "crew"


func _build_head() -> void:
	var crumb := BHqLook.text(tr("HQ  /  WORKSHOP"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.CELL_ACID)
	crumb.position = Vector2(HEAD_X, 12)
	_frame.add_child(crumb)
	var t := BHqLook.text(_title(), Palette.display(), UiTheme.font_px(UiTheme.DISPLAY), Palette.TEXT_HI)
	t.name = "Title"
	t.position = Vector2(HEAD_X, 26)
	_frame.add_child(t)
	if _subtitle() != "":  # CO2-b1 (A-210): the workshop pages carry no subtitle line
		var sub := BHqLook.text(_subtitle(), Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID)
		sub.name = "Subtitle"
		sub.position = Vector2(HEAD_X + t.get_minimum_size().x + 18.0, 42)
		_frame.add_child(sub)
	var x: float = REF.x - 16.0 - ESC_W - 16.0 - TABS.size() * (TAB_W + 6.0)
	for id in TABS:
		var on: bool = id == tab()
		var b: VerbSticker = BVerb.sticker(_tab_word(id), VerbSticker.Fill.YELLOW if on else VerbSticker.Fill.WHITE)  # CO2-b5
		b.name = "Tab_" + id.to_upper()
		BVerb.seat(b, Vector2(x, 16), Vector2(TAB_W, 32))
		var tid: String = id
		b.pressed.connect(func() -> void: tab_requested.emit(tid))
		_frame.add_child(b)
		x += TAB_W + 6.0
	var esc := Button.new()
	esc.name = "Esc"
	esc.text = tr("ESC")
	esc.position = Vector2(REF.x - 16.0 - ESC_W - 8.0, 16)
	esc.size = Vector2(ESC_W + 8.0, 32)
	GlassPanel.style_chip(esc, BHqLook.cyan(), BHqLook.cyan())
	esc.pressed.connect(func() -> void: closed.emit())
	buttons["close"] = esc
	_frame.add_child(esc)


static func _tab_word(id: String) -> String:
	return TranslationServer.translate(String(TAB_KEY.get(id, TAB_KEY[TAB_DOSSIER])))


## The left door column over the dimmed map page (the page's CREW / MARKET / DEFENSE kept crisp, the active one lime).
func _build_doors() -> void:
	var c: BCampaignState = gs.c
	var raid_on: bool = not c.rctx.is_empty()
	var rows: Array = [
		["crew", tr("CREW"), "%d / %d" % [c.crew.size(), gs.roster_cap()], BHqLook.cyan()],
		["market", tr("MARKET"), tr("%d CREDITS") % c.credits, BHqLook.cyan()],
		["defense", tr("DEFENSE"), tr("RAID PENDING") if raid_on else tr("HQ %d / %d") % [c.hq_hp, c.hq_max], BHqLook.cyan()]]
	var y: float = REF.y - NOTE_H - 10.0 - rows.size() * (DOOR_H + DOOR_GAP)
	for row in rows:
		var id: String = row[0]
		var b := Button.new()
		b.name = "Door_" + id.to_upper()
		b.text = "%s\n%s" % [row[1], row[2]]
		b.position = Vector2(10, y)
		b.size = Vector2(DOOR_W, DOOR_H)
		b.add_theme_font_override("font", Palette.mono())
		b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
		var on: bool = id == _door()
		var edge: Color = BHqLook.ACTIVE if on else Color(row[3])
		GlassPanel.style_chip(b, edge, Palette.TEXT_HI, on)
		b.add_theme_font_override("font", Palette.mono())
		match id:
			"crew": b.pressed.connect(func() -> void: defense_requested.emit())  # M11HQ: the crew lives on the HQ screen
			"market": b.pressed.connect(func() -> void: tab_requested.emit(TAB_WEAPONS))
			_: b.pressed.connect(func() -> void: defense_requested.emit())
		_frame.add_child(b)
		y += DOOR_H + DOOR_GAP


## A sticker button that sends `move` (meta `move`, in `buttons`), greyed with the reason when `why` is set (the reason
## goes under it in red; a refused sticker still shows what it would do).
func move_sticker(parent: Control, label: String, move: String, why: Dictionary, at: Vector2, price: int = -1) -> VerbSticker:
	var s: VerbSticker = BVerb.sticker(label, VerbSticker.Fill.YELLOW, PRIMARY_PX)  # CO2-b6: a kit sticker, no plain rect
	s.name = "Move_" + move.replace(":", "_").replace("@", "_")
	s.set_meta("move", move)
	s.position = at
	s.disabled = not why.is_empty()
	s.pressed.connect(func() -> void: intent.emit(move))
	buttons[move] = s
	parent.add_child(s)
	if price >= 0:
		s.set_meta(PRICE_META, price_tag(parent, price, why, move, at + Vector2(s.size.x + PRICE_GAP, 0.0)))
	if not why.is_empty():
		# critic UI r1 (HQ): the reason in muted words (never a red sentence); short of credits it is the grease NEEDS
		var under := at + Vector2(0, s.size.y + NEEDS_GAP)
		var w := BHqLook.text(BWords.why(why), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true)
		w.name = "Why_" + s.name
		w.position = under
		w.size = Vector2(maxf(s.size.x, 240.0), 0)
		parent.add_child(w)
		if why.has("need"):
			w.visible = false
			var nd := PencilNote.new(needs_words(int(why["need"])), Palette.PENCIL_PLAN, NEEDS_TILT)
			nd.name = "Needs_" + s.name
			nd.position = under
			nd.visible = false  # CO2-b1: the shortfall shows on hover only
			nd.mouse_filter = Control.MOUSE_FILTER_IGNORE
			s.mouse_entered.connect(func() -> void: nd.visible = true)
			s.mouse_exited.connect(func() -> void: nd.visible = false)
			parent.add_child(nd)
	return s


## CO2-b7: a price as a kraft tag (the kit's KraftTag, seeded by its move) hung with its knot at `knot`; SHORT (faded, no
## red) when the credits refuse it. A value that changes never sits on a sticker.
func price_tag(parent: Control, price: int, why: Dictionary, move: String, knot: Vector2) -> KraftTag:
	var tag := KraftTag.new((TranslationServer.translate("$%d") % price).to_upper(), absi(move.hash()),
		KraftTag.State.SHORT if why.has("need") else KraftTag.State.OK)
	tag.name = "PriceTag_" + move.replace(":", "_").replace("@", "_")
	tag.position = knot - tag.tie_point()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tag)
	return tag


## The grease-pencil words of a price the cell cannot pay ("Need 14 Credits": the real price).
static func needs_words(need: int) -> String:
	return TranslationServer.translate("Need %d Credits") % need


## A small text button that sends `move` (a row's +SLOT, MERGE), disabled with its reason as the tooltip and a red line.
func move_chip(parent: Control, label: String, move: String, why: Dictionary, price: int = -1) -> Button:
	var b: VerbSticker = BVerb.sticker(label, VerbSticker.Fill.WHITE, CHIP_PX, 0.0)  # CO2-b6: a small kit sticker
	b.name = "Move_" + move.replace(":", "_").replace("@", "_")
	b.set_meta("move", move)
	b.disabled = not why.is_empty()
	UiTip.note(b, BWords.why(why) if not why.is_empty() else "")
	b.pressed.connect(func() -> void: intent.emit(move))
	buttons[move] = b
	parent.add_child(b)
	if price >= 0:
		# in a row (a container) the tag joins it beside the sticker, knot on the sticker's top edge
		var tag := KraftTag.new((TranslationServer.translate("$%d") % price).to_upper(), absi(move.hash()),
			KraftTag.State.SHORT if why.has("need") else KraftTag.State.OK)
		tag.name = "PriceTag_" + move.replace(":", "_")
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(tag)
		b.set_meta(PRICE_META, tag)
	return b


## The content name of a weapon / device / talent / trait / class key.
func weapon_name(k: String) -> String:
	var w: Resource = gs.RK.weapons.get(k)
	return TextDb.t(w, "display_name") if w != null else k


func device_name(k: String) -> String:
	var d: Resource = gs.RK.devices.get(k)
	return TextDb.t(d, "display_name") if d != null else k


func class_word(k: String) -> String:
	var d: Resource = gs.K.classes.get(k)
	return TextDb.t(d, "display_name") if d != null else k


## A talent's (or a trait's) [name, one-line effect].
func talent_words(k: String) -> Array:
	var d: Resource = gs.RK.talents.get(k)
	if d != null:
		return [TextDb.t(d, "display_name"), TalentW2Text.words(k, d)]
	d = gs.RK.traits.get(k)
	if d == null:
		return [k, ""]
	return [TextDb.t(d, "display_name"), TextDb.t(d, "text")]


func _done_words(move: String) -> String:
	var b: Variant = buttons.get(move)
	if b is Button:
		return (b as Button).text
	return move
