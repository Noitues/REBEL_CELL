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
## A sibling tab was pressed (TAB_RECRUIT / TAB_WEAPONS / TAB_TALENTS): BGame opens that screen.
signal tab_requested(tab: String)
## The DEFENSE door was pressed: BGame opens the HQ upgrades screen (BHqScreen).
signal defense_requested()

const TAB_RECRUIT := "recruit"
const TAB_WEAPONS := "weapons"
const TAB_TALENTS := "talents"
const TABS: Array[String] = [TAB_RECRUIT, TAB_WEAPONS, TAB_TALENTS]
## The frame at 1280 x 720 (the plates at 1920 x 1080 scaled by 2/3).
const REF := Vector2(1280, 720)
const TAPE := Rect2(12, 10, 390, 48)
const HEAD_X := 424.0
const DOOR_W := 136.0
const DOOR_H := 44.0
const DOOR_GAP := 4.0
const ESC_W := 40.0
const TAB_W := 92.0
const NOTE_H := 22.0
## The primary stickers (HIRE / BUY / TAKE) read as the plates' big plate stickers: the kit sticker scaled up.
const PRIMARY_SCALE := 1.4
## A paper price tag's smallest size (px).
const TAG_MIN := Vector2(66, 32)
## The grease-pencil answer's tilt (rad).
const NOTE_TILT := -0.02
## A refused primary's NEEDS note: its tilt (rad) and its gap under the sticker (px).
const NEEDS_TILT := -0.06
const NEEDS_GAP := 6.0

var gs: BCampaignSession = null
## The last answer in words (what was done, or why it was refused) and whether it was a refusal.
var note: String = ""
var note_refused: bool = false
## move id -> Button (the buttons whose press sends that move now; tests and the flow find a control by its move).
var buttons: Dictionary = {}
## The page (under the frame) the screen builds into.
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
	page = Control.new()
	page.name = "Page"
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	_build_tape()
	_build_head()
	_build_doors()
	_build_page(page)
	if note != "" and note_refused:
		# critic UI r1 (HQ): a refusal is a red grease-pencil note on the glass, never a console line; a done buy shows on the board itself
		var n := PencilNote.new(note, Palette.PENCIL_THREAT if note_refused else Palette.PENCIL_PLAN, NOTE_TILT)
		n.name = "Note"
		n.position = Vector2(DOOR_W + 24.0, REF.y - NOTE_H - 8.0)
		add_child(n)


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


func _build_tape() -> void:
	var c: BCampaignState = gs.c
	var tape := Panel.new()
	tape.name = "HudTape"
	tape.position = TAPE.position
	tape.size = TAPE.size
	tape.add_theme_stylebox_override("panel", BHqLook.box(BHqLook.GLASS, BHqLook.cyan(), 2.0, 2))
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tape)
	var h := HBoxContainer.new()
	h.position = Vector2(10, 6)
	h.size = TAPE.size - Vector2(20, 12)
	h.add_theme_constant_override("separation", 10)
	tape.add_child(h)
	h.add_child(BHqLook.text(tr("HQ"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(120, 34)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp: int = c.hq_hp
	var hmax: int = maxi(1, c.hq_max)
	bar.draw.connect(func() -> void:
		var n: int = mini(hmax, 20)
		var w: float = (bar.size.x - (n - 1) * 2.0) / n
		for i in n:
			var lit: bool = float(i + 1) <= float(hp) * n / hmax + 0.001
			bar.draw_rect(Rect2(i * (w + 2.0), 9, w, 16), Palette.GAIN if lit else Palette.DESK_METAL))
	h.add_child(bar)
	h.add_child(BHqLook.text("%d/%d" % [c.hq_hp, c.hq_max], Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI))
	h.add_child(BHqLook.text(tr("CR"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	var cr := BHqLook.text(str(c.credits), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.CELL_ACID)
	cr.name = "Credits"
	h.add_child(cr)
	h.add_child(BHqLook.text(tr("HEAT"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	h.add_child(BHqLook.text(str(c.heat), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.HEAT_FLAGGED))


func _build_head() -> void:
	var crumb := BHqLook.text(tr("HQ  /  WORKSHOP"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.CELL_ACID)
	crumb.position = Vector2(HEAD_X, 12)
	add_child(crumb)
	var t := BHqLook.text(_title(), Palette.display(), UiTheme.font_px(UiTheme.DISPLAY), Palette.TEXT_HI)
	t.name = "Title"
	t.position = Vector2(HEAD_X, 26)
	add_child(t)
	var sub := BHqLook.text(_subtitle(), Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID)
	sub.name = "Subtitle"
	sub.position = Vector2(HEAD_X + t.get_minimum_size().x + 18.0, 42)
	add_child(sub)
	var x: float = REF.x - 16.0 - ESC_W - 16.0 - TABS.size() * (TAB_W + 6.0)
	for id in TABS:
		var b := Button.new()
		b.name = "Tab_" + id.to_upper()
		b.text = _tab_word(id)
		b.position = Vector2(x, 16)
		b.size = Vector2(TAB_W, 32)
		b.add_theme_font_override("font", Palette.display())
		b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.LABEL))
		var on: bool = id == tab()
		b.add_theme_stylebox_override("normal", BHqLook.box(BHqLook.ACTIVE if on else BHqLook.GLASS, Palette.TEXT_LO, 1.0, 4))
		b.add_theme_stylebox_override("hover", BHqLook.box(BHqLook.ACTIVE if on else BHqLook.bg_hot(), Palette.CELL_ACID, 1.0, 4))
		b.add_theme_color_override("font_color", Palette.INK if on else Palette.TEXT_MID)
		b.add_theme_color_override("font_hover_color", Palette.INK if on else Palette.TEXT_HI)
		var tid: String = id
		b.pressed.connect(func() -> void: tab_requested.emit(tid))
		add_child(b)
		x += TAB_W + 6.0
	var esc := Button.new()
	esc.name = "Esc"
	esc.text = tr("ESC")
	esc.position = Vector2(REF.x - 16.0 - ESC_W - 8.0, 16)
	esc.size = Vector2(ESC_W + 8.0, 32)
	esc.add_theme_stylebox_override("normal", BHqLook.box(BHqLook.GLASS, BHqLook.cyan(), 2.0, 2))
	esc.add_theme_color_override("font_color", BHqLook.cyan())
	esc.pressed.connect(func() -> void: closed.emit())
	buttons["close"] = esc
	add_child(esc)


static func _tab_word(id: String) -> String:
	match id:
		TAB_RECRUIT: return TranslationServer.translate("RECRUIT")
		TAB_WEAPONS: return TranslationServer.translate("WEAPONS")
	return TranslationServer.translate("TALENTS")


## The left door column over the dimmed map page (the page's CREW / MARKET / DEFENSE kept crisp, the active one lime).
func _build_doors() -> void:
	var c: BCampaignState = gs.c
	var raid_on: bool = not c.rctx.is_empty()
	var rows: Array = [
		["crew", tr("CREW"), "%d / %d" % [c.crew.size(), gs.K.lv("crewPlaces")], BHqLook.cyan()],
		["market", tr("MARKET"), tr("%d CREDITS") % c.credits, BHqLook.cyan()],
		["defense", tr("DEFENSE"), tr("RAID PENDING") if raid_on else tr("HQ %d / %d") % [c.hq_hp, c.hq_max], Palette.HARM]]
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
		b.add_theme_stylebox_override("normal", BHqLook.box(Color(BHqLook.cyan(), 0.85) if on else BHqLook.GLASS, edge, 3.0 if on else 1.0, 2))
		b.add_theme_stylebox_override("hover", BHqLook.box(BHqLook.bg_hot(), BHqLook.ACTIVE, 2.0, 2))
		b.add_theme_color_override("font_color", Palette.INK if on else Palette.TEXT_HI)
		match id:
			"crew": b.pressed.connect(func() -> void: tab_requested.emit(TAB_RECRUIT))
			"market": b.pressed.connect(func() -> void: tab_requested.emit(TAB_WEAPONS))
			_: b.pressed.connect(func() -> void: defense_requested.emit())
		add_child(b)
		y += DOOR_H + DOOR_GAP


## A sticker button that sends `move` (meta `move`, in `buttons`), greyed with the reason when `why` is set (the reason
## goes under it in red; a refused sticker still shows what it would do).
func move_sticker(parent: Control, label: String, move: String, why: Dictionary, at: Vector2, paper: Color = Palette.CELL_ACID) -> StickerButton:
	var s := StickerButton.new(label, paper)
	s.pre_translated = true
	s.set_label(label)
	s.name = "Move_" + move.replace(":", "_").replace("@", "_")
	s.set_meta("move", move)
	s.position = at
	s.scale = Vector2.ONE * PRIMARY_SCALE
	s.disabled = not why.is_empty()
	s.taped = false
	s.lock_inside = true
	s.refit()
	s.pressed.connect(func() -> void: intent.emit(move))
	buttons[move] = s
	parent.add_child(s)
	if not why.is_empty():
		# critic UI r1 (HQ): the reason in muted words (never a red sentence); short of credits it is the grease NEEDS
		var under := at + Vector2(0, s.size.y * PRIMARY_SCALE + NEEDS_GAP)
		var w := BHqLook.text(BWords.why(why), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true)
		w.name = "Why_" + s.name
		w.position = under
		w.size = Vector2(maxf(s.size.x, 240.0), 0)
		parent.add_child(w)
		if why.has("need"):
			w.visible = false
			var nd := PencilNote.new(needs_words(int(why["need"])), Palette.PENCIL_THREAT, NEEDS_TILT)
			nd.name = "Needs_" + s.name
			nd.position = under
			parent.add_child(nd)
	return s


## The grease-pencil words of a price the cell cannot pay ("NEEDS 14 CR").
static func needs_words(need: int) -> String:
	return TranslationServer.translate("needs %d cr") % need


## A small text button that sends `move` (a row's +SLOT, MERGE), disabled with its reason as the tooltip and a red line.
func move_chip(parent: Control, label: String, move: String, why: Dictionary) -> Button:
	var b := Button.new()
	b.text = label
	b.name = "Move_" + move.replace(":", "_").replace("@", "_")
	b.set_meta("move", move)
	b.disabled = not why.is_empty()
	b.tooltip_text = BWords.why(why) if not why.is_empty() else ""
	b.add_theme_font_override("font", Palette.mono())
	b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	b.pressed.connect(func() -> void: intent.emit(move))
	buttons[move] = b
	parent.add_child(b)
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
	if d == null:
		d = gs.RK.traits.get(k)
	if d == null:
		return [k, ""]
	return [TextDb.t(d, "display_name"), TextDb.t(d, "text")]


func _done_words(move: String) -> String:
	var b: Variant = buttons.get(move)
	if b is StickerButton:
		return (b as StickerButton).text
	if b is Button:
		return (b as Button).text
	return move
