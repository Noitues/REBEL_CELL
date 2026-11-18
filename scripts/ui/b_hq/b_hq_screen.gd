class_name BHqScreen
extends Control
## Campaign B HQ workshop (slice S8b; PORT_SPEC 4.3 "HQ", ART_CANDIDATES 3.6), placeholders for art. SC1: the DEFENSE
## door's HQ upgrades; recruit, weapons and talents have their own screens (BRecruitScreen, BWeaponsScreen,
## BTalentsScreen), so the recruit column left this screen.
## Shows HQ integrity (as damage to the place), credits and Heat, the workshop (repair, inventory, depot, Vault, device
## stars, weapon slots, a weapon order), the city services (deflect heat, safety net, repair HQ x3, restation; the map sells nothing; deck removal / upgrade are the shop's), the crew
## (class, level, station, traits, talents, weapons, talent offers) and the recruit offers. Every control emits a move
## upward (`intent`); the flow applies it to the session and calls `show_result` (Signal Up, Call Down: this view never
## changes the session). A buy the rules refuse is greyed with its reason (BHqWhy), before and after it is pressed. No red on this screen.
## SC6b (designer pick 2026-11-17): the screen is the DISK MAP (ALTS alt_A2): the HQ is our server's disk. /root is the
## platter (one wedge per integrity point, art's HqPlatter in "PlatterSlot"), the hero, with the small REPAIR x1 card on
## its rim at the next sector; INVENTORY, DEPOT and VAULT are independent buys (no build order, each checked against the
## credits now, price form "Need N Credits") and the city services sit under them, all as tiles (HQ3); the WORKSHOP
## partition holds the device tiles and the weapon order; CREW lists the crew files (the picked file shows its actions)
## under the RECRUIT / STASH / TALENTS door tiles. The standard run HUD (BHqTape) stays on top.
## Contract: docs/handoff/STATE_screens_s8b.md.

## A move for the session (BCampaignSession.move), e.g. "ws:repair", "recruit:CLASS", "talent:1@0".
signal intent(move: String)
## The player leaves the HQ (the flow goes back to the map / the screen it came from).
signal closed()
## A door to a sibling screen was pressed (BWorkshopScreen.TAB_RECRUIT / TAB_WEAPONS / TAB_TALENTS): BGame opens it.
signal tab_requested(tab: String)

const COL_W := 330
const COL_ROOT_W := 500
## HQ3 (blind judge hq_ig1): the platter is the hero (large, centered in a stage), the REPAIR x1 card sits on its rim at
## the next sector, every buy is a tile (icon, name, price, state).
const PLATTER_SIZE := Vector2(300, 300)
const STAGE_SIZE := Vector2(460, 330)
const REPAIR_SIZE := Vector2(152, 64)
## The compass angle (deg) the REPAIR card parks at when no sector is marked (full integrity).
const REPAIR_IDLE_DEG := 135.0
const LEAD_PX := 2.0
const LEAD_DOT := 4.0
const TILE_SIZE := Vector2(150, 54)
const PART_TILE := Vector2(148, 68)
const SVC_TILE := Vector2(0, 62)
const DOOR_TILE := Vector2(96, 52)
const TILE_ICON := 34.0
const TILE_ICON_PX := 30.0
const TILE_PAD := 8
const CHIP_SQ := 32.0
const CHIP_ICON := 24.0
const SLOT_SQ := Vector2(12, 12)
const SLOT_GAP := 3
const SLOT_MAX_DRAWN := 8
const STAR_PX := 11.0
const FILE_H := 40.0
## HQ3: one label system, a Palette token per meaning: structure (every section sticker, icons, tile edges) is the HQ
## cyan (BHqLook.cyan), the one loud action (REPAIR) is PRIMARY, the picked thing is PICKED. Class hues on the crew
## files are the class's own meaning.
const PRIMARY := Palette.CELL_PINK
const PICKED := Palette.CELL_ACID
## A refused buy's lettering (the row stays pressable: the rules answer in words). Critic UI r1: greyed, not red.
const REFUSED := Palette.TEXT_LO
## Critic UI r1 (HQ, toward round42 `hq_actions.png`): the integrity art at 2x, the section sticker tilt (rad), the
## closed stamp's tilt (deg) and the closed panels' alpha, the panel pad, the row height, ESC, the scroll rail width.
const SECTION_TILT := -0.03
const CLOSED_TILT := -6.0
const CLOSED_ALPHA := 0.35
const PANEL_PAD := 12
const ROW_H := 34.0
const ROW_PAD := 10
const ESC_SIZE := Vector2(64, 40)
const SCROLL_W := 6
const RAIL_ALPHA := 0.15
const ROW_EDGE_ALPHA := 0.45
const NEEDS_TILT := -0.05
## The restation prices, in the order the buttons show them.
const STATION_PAYS: Array[String] = ["free", "heat", "cr"]
const ITEM_KEYS: Array[String] = ["repair", "inv", "depot", "vault"]

var gs: BCampaignSession = null
## The last answer in words (what was done, or why it was refused).
var note: String = ""
var note_refused: bool = false
## move id -> Button, rebuilt by `refresh` (tests and the flow find a control by its move).
var buttons: Dictionary = {}
var platter_slot: Control = null
## The crew file open on the CREW partition (operative id; -1 = the first).
var picked_op: int = -1
## HQ3: the weapon order's picks (the weapon key chip and the star stepper's value); "" = the first orderable weapon.
var order_key: String = ""
var order_st: int = 1
var order_star: SpinBox = null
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
	BView.clear(self)
	buttons.clear()
	if gs == null:
		return
	# critic UI r1: the map stays behind, dimmed and blurred, as under the other HQ screens
	var scrim := GlassScrim.full_screen()
	scrim.dim_alpha = BHqLook.BACKDROP_DIM
	scrim.sync()
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, UiTheme.SAFE_MARGIN)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiTheme.SP_S)
	m.add_child(v)
	_build_head(v)
	_note = BHqLook.text(note, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.HEAT_FLAGGED if note_refused else Palette.CELL_ACID, true)
	_note.name = "Note"
	v.add_child(_note)
	_body = HBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", UiTheme.GUTTER)
	v.add_child(_body)
	_build_root(_body)
	_build_workshop(_column(tr("WORKSHOP"), BHqLook.cyan()))
	_build_crew(_column(tr("CREW"), BHqLook.cyan()))
	if not BCampaignSession.WS_SCREENS.has(gs.c.screen):
		# critic UI r1: closed between raids: the panels fade under a CLOSED stamp (the rows still answer in words)
		_body.modulate.a = CLOSED_ALPHA
		var cc := CenterContainer.new()
		cc.set_anchors_preset(Control.PRESET_FULL_RECT)
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cc)
		var st := RubberStamp.new(tr("CLOSED  //  BETWEEN RAIDS"), Palette.CELL_PINK, UiTheme.DISPLAY, CLOSED_TILT)
		st.name = "ClosedStamp"
		cc.add_child(st)


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_ESCAPE: closed.emit()
		KEY_S: tab_requested.emit(BWorkshopScreen.TAB_WEAPONS)
		KEY_T: tab_requested.emit(BWorkshopScreen.TAB_TALENTS)
		_: return
	accept_event()


## The header: the standard run HUD tape, the title, ESC.
func _build_head(v: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UiTheme.GUTTER)
	v.add_child(h)
	h.add_child(BHqTape.make(c))
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	t.add_child(BHqLook.text(tr("HQ  /  DEFENSE"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.CELL_ACID))
	var title := BHqLook.text(tr("HQ WORKSHOP"), Palette.display(), UiTheme.font_px(UiTheme.DISPLAY), Palette.TEXT_HI)
	title.name = "Title"
	t.add_child(title)
	if not BCampaignSession.WS_SCREENS.has(c.screen):
		t.add_child(BHqLook.text(tr("The workshop opens between raids, back in the city."), Palette.body(), UiTheme.font_px(UiTheme.BODY),
			Palette.TEXT_MID, true))
	var back := Button.new()
	back.name = "Esc"
	back.text = tr("ESC")
	back.custom_minimum_size = ESC_SIZE
	back.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	back.add_theme_stylebox_override("normal", BHqLook.box(BHqLook.GLASS, BHqLook.cyan(), 2.0, 2))
	back.add_theme_stylebox_override("hover", BHqLook.box(BHqLook.bg_hot(), BHqLook.ACTIVE, 2.0, 2))
	back.add_theme_color_override("font_color", BHqLook.cyan())
	back.add_theme_font_override("font", Palette.mono())
	back.pressed.connect(func() -> void: closed.emit())
	buttons["close"] = back
	h.add_child(back)


## The /root column (HQ3): the platter is the hero (large, centered, the first read) with the REPAIR x1 card on its rim at
## the next sector, then the three independent partition buys and the city services as tiles.
func _build_root(body: HBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var K: TakeoverContent = gs.K
	var u: Dictionary = c.up
	var panel := PanelContainer.new()
	panel.name = "Panel_ROOT"
	panel.custom_minimum_size.x = COL_ROOT_W
	var pb: StyleBoxFlat = BHqLook.box(BHqLook.GLASS, BHqLook.cyan(), BHqLook.EDGE_PX, 2)
	pb.set_content_margin_all(PANEL_PAD)
	panel.add_theme_stylebox_override("panel", pb)
	body.add_child(panel)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(sc)
	var pv := VBoxContainer.new()
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_theme_constant_override("separation", UiTheme.SP_S)
	sc.add_child(pv)
	pv.add_child(_sticker_caption(tr("/root"), BHqLook.cyan()))
	var stage := Control.new()
	stage.name = "PlatterStage"
	stage.custom_minimum_size = STAGE_SIZE
	stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pv.add_child(stage)
	platter_slot = Control.new()
	platter_slot.name = "PlatterSlot"
	platter_slot.custom_minimum_size = PLATTER_SIZE
	platter_slot.size = PLATTER_SIZE
	platter_slot.position = (STAGE_SIZE - PLATTER_SIZE) * 0.5
	stage.add_child(platter_slot)
	_mount_platter(c.hq_hp, c.hq_max)
	_repair_card(stage)
	var readout := BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("HQ INTEGRITY %d / %d"), [c.hq_hp, c.hq_max]), Palette.display(),
		UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
	readout.name = "IntegrityReadout"
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(readout)
	if c.hq_hp < c.hq_max:
		var lost := BHqLook.text(tr("corrupted in the last raid"), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true)
		lost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(lost)
	var parts := HBoxContainer.new()
	parts.add_theme_constant_override("separation", UiTheme.SP_XS)
	pv.add_child(parts)
	_partition(parts, tr("INVENTORY"), StatIcon.ARMORY, int(u["inv"]), K.lv("buyInvMax"), K.lv("buyInv"), "ws:inv", gs.ws_why("inv", ""))
	_partition(parts, tr("DEPOT"), StatIcon.RACK, int(u["depot"]), K.lv("depotMax"), K.lv("buyDepot"), "ws:depot", gs.ws_why("depot", ""))
	_partition(parts, tr("VAULT"), StatIcon.LOCK, int(u["vault"]), K.lv("vaultMax"), K.lv("buyVault"), "ws:vault", gs.ws_why("vault", ""))


## The city services as tiles (the map sells nothing; these live on the HQ): DEFLECT HEAT, RESTORE THE SAFETY NET, REPAIR x3.
func _build_services(col: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	col.add_child(_sticker_caption(tr("City services"), BHqLook.cyan()))
	_service(col, BHqWhy.tr_fmt(TextDb.mark("DEFLECT HEAT (Heat -%d)"), [K.lv("shopHeatDown")]), StatIcon.COOLING, K.lv("shopHeat"), "shop:heat", gs.shop_why("heat", ""))
	_service(col, tr("RESTORE THE SAFETY NET"), StatIcon.ICE, K.lv("shopNet"), "shop:net", gs.shop_why("net", ""))
	_service(col, BHqWhy.tr_fmt(TextDb.mark("REPAIR HQ +%d"), [K.lv("shopHq")]), StatIcon.HOME, K.lv("shopHqCost"), "shop:hq", gs.shop_why("hq", ""))


## The REPAIR x1 card (the one loud action): a small card on the platter's rim beside the ringed next-repair sector, with a
## lime leader line to it; parked low right when nothing is marked.
func _repair_card(stage: Control) -> void:
	var K: TakeoverContent = gs.K
	var pl := platter_slot.get_child(0) as HqPlatter
	var n: int = maxi(1, pl.wedge_count())
	var idx: int = pl.next_index()
	var deg: float = REPAIR_IDLE_DEG
	if idx >= 0:
		deg = pl.look.start_deg + (float(idx) + 0.5) * 360.0 / float(n)
	var dir := Vector2(sin(deg_to_rad(deg)), -cos(deg_to_rad(deg)))
	var centre: Vector2 = STAGE_SIZE * 0.5
	var rim: Vector2 = centre + dir * PLATTER_SIZE.x * 0.5
	var half: Vector2 = REPAIR_SIZE * 0.5
	var at: Vector2 = rim + Vector2(dir.x * half.x, dir.y * half.y) - half
	at = at.clamp(Vector2.ZERO, STAGE_SIZE - REPAIR_SIZE)
	var why: Dictionary = gs.ws_why("repair", "")
	var card: Button = _tile(stage, "ws:repair", tr("REPAIR"), _stat_icon(StatIcon.HP, TILE_ICON_PX, PRIMARY), PRIMARY, REPAIR_SIZE)
	card.name = "RepairCard"
	card.position = at
	var box: VBoxContainer = card.get_meta("box")
	box.add_child(BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("PATCH +%d"), [K.lv("repairAmt")]), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), PICKED))
	box.add_child(_price_line(K.lv("repairCost"), why))
	_grey_if(card, why)
	if idx >= 0:
		var lead := Control.new()
		lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lead.set_anchors_preset(Control.PRESET_FULL_RECT)
		stage.add_child(lead)
		stage.move_child(lead, card.get_index())
		var to: Vector2 = at + half
		lead.draw.connect(func() -> void:
			lead.draw_line(rim, to, PICKED, LEAD_PX)
			lead.draw_circle(rim, LEAD_DOT, PICKED))
	if not why.is_empty() and not why.has("need"):
		var rs := BHqLook.text(BHqWhy.text(why), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), REFUSED, true)
		rs.name = "RepairWhy"
		rs.custom_minimum_size.x = REPAIR_SIZE.x
		rs.size = Vector2(REPAIR_SIZE.x, 0)
		rs.position = at + Vector2(0, REPAIR_SIZE.y + 2.0)
		if rs.position.y + 2.0 * UiTheme.font_px(UiTheme.CAPTION) > STAGE_SIZE.y:
			rs.position = Vector2(at.x, at.y - 2.0 * UiTheme.font_px(UiTheme.CAPTION) - 4.0)
		stage.add_child(rs)


## One partition tile: icon, name, volume slots (built / not built) with now / max, its own price or lock state.
func _partition(row: Control, word: String, kind: StringName, now: int, most: int, cost: int, move: String, why: Dictionary) -> void:
	var built: bool = now >= most
	var b: Button = _tile(row, move, word, _stat_icon(kind, TILE_ICON_PX, BHqLook.cyan()), BHqLook.cyan(), PART_TILE)
	b.name = "Partition_" + word
	var box: VBoxContainer = b.get_meta("box")
	var pips := HBoxContainer.new()
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.add_theme_constant_override("separation", SLOT_GAP)
	for i in mini(most, SLOT_MAX_DRAWN):
		pips.add_child(_slot_square(i < now))
	pips.add_child(BHqLook.text("%d / %d" % [now, most], Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	box.add_child(pips)
	if built:
		box.add_child(BHqLook.text(tr("BUILT"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	else:
		box.add_child(_price_line(cost, why))
	_grey_if(b, why if not built else {})


## One city service tile (the map sells nothing; these live on the HQ).
func _service(grid: Control, word: String, kind: StringName, cost: int, move: String, why: Dictionary) -> void:
	var b: Button = _tile(grid, move, word, _stat_icon(kind, TILE_ICON_PX, BHqLook.cyan()), BHqLook.cyan(), SVC_TILE)
	var box: VBoxContainer = b.get_meta("box")
	box.add_child(_price_line(cost, why))
	_grey_if(b, why)
	# the rules' one-line reason (not a credit shortfall: the price line says that) is the tile's third line, full in the tooltip
	if not why.is_empty() and not why.has("need"):
		b.tooltip_text = BHqWhy.text(why)
		box.add_child(_reason_line(BHqWhy.text(why)))


## The price line of a buy: "N Credits", or the locked form "Need N Credits" (the price, never the shortfall) when the
## credits are short.
func _price_line(cost: int, why: Dictionary) -> Label:
	var short: bool = why.has("need")
	var t: String = BWorkshopScreen.needs_words(int(why["need"])) if short else BHqWhy.tr_fmt(TextDb.mark("%d Credits"), [cost])
	var l := BHqLook.text(t, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), REFUSED if not why.is_empty() else PICKED)
	l.name = "Price"
	return l


## A tile's refused look: the lettering greys (the tile stays pressable; the rules answer in words).
func _grey_if(b: Button, why: Dictionary) -> void:
	if not why.is_empty():
		b.add_theme_color_override("font_color", REFUSED)


## The reason of a refused (non-credit) tile as one muted line (clipped; the tooltip has it whole).
func _reason_line(words: String) -> Label:
	var l := BHqLook.text(words, Palette.body(), UiTheme.font_px(UiTheme.CAPTION), REFUSED)
	l.name = "Why"
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


## A tile: a flat button (move `move`, accent edge) with an icon at the left and a text box (`box`, meta) of lines.
## The first line is the name. Returns the button; callers add their lines to `box`.
func _tile(parent: Control, move: String, title: String, icon: Control, accent: Color, size: Vector2) -> Button:
	var b := Button.new()
	b.text = ""
	b.clip_contents = true
	_row_look(b, accent)
	b.custom_minimum_size = size
	b.tooltip_text = title
	b.set_meta("words", title)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, TILE_PAD)
	b.add_child(m)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", UiTheme.SP_XS)
	m.add_child(h)
	if icon != null:
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(icon)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	h.add_child(box)
	var t := BHqLook.text(title, Palette.display(), UiTheme.font_px(UiTheme.BODY), accent if accent == PRIMARY else Palette.TEXT_HI)
	t.name = "Title"
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(t)
	b.set_meta("box", box)
	if move != "":
		b.pressed.connect(func() -> void: intent.emit(move))
		buttons[move] = b
	parent.add_child(b)
	return b


## A kit stat icon (StatIcon) as a control, `px` square.
func _stat_icon(kind: StringName, px: float, col: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: StatIcon.draw(c, c.size * 0.5, px * 0.42, kind, col))
	return c


## Fills the PlatterSlot with art's HqPlatter (once, sized to the slot) and shows the integrity on it; the next wedge is
## marked when the HQ is damaged (REPAIR fixes it).
func _mount_platter(p_integrity: int, p_max: int) -> void:
	if platter_slot.get_child_count() == 0:
		var pl := HqPlatter.new()
		pl.name = "Platter"
		pl.set_anchors_preset(Control.PRESET_FULL_RECT)
		pl.custom_minimum_size = Vector2.ZERO
		platter_slot.add_child(pl)
	(platter_slot.get_child(0) as HqPlatter).show_integrity(p_integrity, p_max, p_integrity < p_max)


## A volume slot square: filled (built) or an empty outline (not built).
func _slot_square(filled: bool) -> Control:
	var sq := Control.new()
	sq.custom_minimum_size = SLOT_SQ
	sq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sq.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, sq.size)
		if filled:
			sq.draw_rect(r, BHqLook.cyan())
		else:
			sq.draw_rect(r, BHqLook.cyan(), false, 1.0))
	return sq


## A terminal panel (glass, an accent frame, the caption as a sticker) holding a scrolling column (critic UI r1: the
## scrollbar is a thin accent rail, not the stock bar).
func _column(caption: String, accent: Color) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = "Panel_" + caption
	panel.custom_minimum_size.x = COL_W
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pb: StyleBoxFlat = BHqLook.box(BHqLook.GLASS, accent, BHqLook.EDGE_PX, 2)
	pb.set_content_margin_all(PANEL_PAD)
	panel.add_theme_stylebox_override("panel", pb)
	_body.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", UiTheme.SP_S)
	panel.add_child(pv)
	pv.add_child(_sticker_caption(caption, accent))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bar: VScrollBar = sc.get_v_scroll_bar()
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(accent, RAIL_ALPHA)
	rail.content_margin_left = SCROLL_W
	bar.add_theme_stylebox_override("scroll", rail)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var g := StyleBoxFlat.new()
		g.bg_color = accent
		bar.add_theme_stylebox_override(k, g)
	pv.add_child(sc)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", UiTheme.SP_XS)
	sc.add_child(col)
	return col


## A panel / section caption as a die-cut sticker (accent paper, ink display lettering).
func _sticker_caption(word: String, accent: Color) -> Control:
	var holder := Control.new()
	var tag := PanelContainer.new()
	var sb: StyleBoxFlat = BHqLook.box(accent, Palette.INK, 1.0, 3)
	sb.content_margin_left = ROW_PAD
	sb.content_margin_right = ROW_PAD
	tag.add_theme_stylebox_override("panel", sb)
	tag.rotation = SECTION_TILT
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(BHqLook.text(word.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.INK))
	holder.add_child(tag)
	holder.custom_minimum_size = tag.get_combined_minimum_size() + Vector2(0, 4)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return holder


## The flat row look of a buy / pick control (critic UI r1: themed, never the stock widget).
func _row_look(c: Control, accent: Color) -> void:
	var n: StyleBoxFlat = BHqLook.box(BHqLook.CARD, Color(accent, ROW_EDGE_ALPHA), 1.0, 2)
	n.content_margin_left = ROW_PAD
	n.content_margin_right = ROW_PAD
	var hv: StyleBoxFlat = BHqLook.box(BHqLook.bg_hot(), BHqLook.ACTIVE, 2.0, 2)
	hv.content_margin_left = ROW_PAD
	hv.content_margin_right = ROW_PAD
	for k in ["normal", "focus", "disabled", "read_only"]:
		c.add_theme_stylebox_override(k, n)
	for k in ["hover", "pressed", "hover_pressed"]:
		c.add_theme_stylebox_override(k, hv)
	c.add_theme_font_override("font", Palette.display())
	c.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.LABEL))
	c.custom_minimum_size.y = ROW_H


## One buy: a row that emits `move`, its price, and the rules' reason when the buy is refused now (critic UI r1: the row
## greys; short of credits the reason is the grease NEEDS, else a muted caption, never a red sentence).
func _item(col: Control, label: String, cost: int, move: String, why: Dictionary, accent: Color = BHqLook.cyan(), show_why: bool = true) -> Button:
	var b := Button.new()
	b.text = label if cost < 0 else BHqWhy.tr_fmt(TextDb.mark("%s  (%d cr)"), [label, cost])
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	_row_look(b, accent)
	b.pressed.connect(func() -> void: intent.emit(move))
	buttons[move] = b
	col.add_child(b)
	if not why.is_empty():
		b.add_theme_color_override("font_color", REFUSED)
		if show_why:
			_why(col, why)
	return b


## The reason under a refused row: the grease NEEDS when it is credits, else the rules' words, muted.
func _why(col: Control, why: Dictionary) -> void:
	if why.has("need"):
		var need := BHqLook.text(BWorkshopScreen.needs_words(int(why["need"])), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), REFUSED)
		need.name = "Needs"
		col.add_child(need)
		return
	col.add_child(BHqLook.text(BHqWhy.text(why), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_LO, true))


func _line(col: Control, text: String, size: int = UiTheme.BODY, color: Color = PaletteSkins.chrome(Palette.TERMINAL_TEXT)) -> Label:
	var l := BHqLook.text(text, Palette.mono(), UiTheme.font_px(size), color, true)
	col.add_child(l)
	return l


## A section inside a panel: its sticker caption in the section's accent.
func _section(col: Control, word: String, accent: Color) -> void:
	col.add_child(_sticker_caption(word, accent))


func _build_workshop(col: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiTheme.SP_XS)
	grid.add_theme_constant_override("v_separation", UiTheme.SP_XS)
	col.add_child(grid)
	for k in gs.cr.workshop_devices:
		_device_tile(grid, String(k))
	_build_order(col)


## One device tile of the WORKSHOP partition: its pictogram, name, the star glyphs (1 > 2), price or lock, the reason.
func _device_tile(grid: GridContainer, k: String) -> void:
	var d: BDeviceData = gs.RK.devices.get(k)
	var nm: String = TextDb.t(d, "display_name") if d != null else k
	var why: Dictionary = gs.ws_why("dev", k)
	var cost: int = gs.K.lv("buyDevStar")
	var done: bool = (gs.c.up["dev"] as Dictionary).has(k)
	var ic: Control = BHqLook.icon(gs.RK, k, true, Vector2(TILE_ICON, TILE_ICON), Palette.PAPER)
	var b: Button = _tile(grid, "ws:dev:" + k, nm, ic, BHqLook.cyan(), TILE_SIZE)
	b.name = "Device_" + k
	var box: VBoxContainer = b.get_meta("box")
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiTheme.SP_XS)
	box.add_child(row)
	row.add_child(BHqLook.star_path(0, 2, STAR_PX) if done else BHqLook.star_path(1, 2, STAR_PX))
	if not done:
		box.add_child(_price_line(cost, why))
	_grey_if(b, why)
	if not why.is_empty() and not done and not why.has("need"):
		b.tooltip_text = BHqWhy.text(why)


## The weapon order (delivered at the next raid): weapon chips, a star stepper, the ORDER tile with its price.
func _build_order(col: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	var u: Dictionary = gs.c.up
	col.add_child(_sticker_caption(tr("Weapon order"), BHqLook.cyan()))
	col.add_child(BHqLook.text(tr("delivered at the next raid"), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true))
	var od: Variant = u.get("order")
	if od is Dictionary and not (od as Dictionary).is_empty():
		_line(col, BHqWhy.tr_fmt(TextDb.mark("Waiting: %s, %d stars"), [_weapon_name(String(od["k"])), int(od["st"])]))
	var keys: Array = _orderable()
	if order_key == "" or not keys.has(order_key):
		order_key = String(keys[0]) if not keys.is_empty() else ""
	var chips := HFlowContainer.new()
	chips.name = "OrderChips"
	chips.add_theme_constant_override("h_separation", UiTheme.SP_XS)
	chips.add_theme_constant_override("v_separation", UiTheme.SP_XS)
	col.add_child(chips)
	for k in keys:
		chips.add_child(_weapon_chip(String(k)))
	order_star = SpinBox.new()
	order_star.min_value = 1
	order_star.max_value = maxi(1, K.lv("orderStarMax"))
	order_st = clampi(order_st, 1, int(order_star.max_value))
	order_star.value = order_st
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.SP_S)
	col.add_child(row)
	var stepper := ValueStepper.new(order_star, "OrderStar")
	row.add_child(stepper)
	order_star.value_changed.connect(func(v: float) -> void:
		order_st = int(v)
		refresh())
	var mv: String = order_move()
	var ow: Dictionary = gs.ws_why("order", mv.trim_prefix("ws:order:"))
	var ob: Button = _tile(row, "", tr("ORDER"), BHqLook.star_path(0, 1, STAR_PX * 1.4), BHqLook.cyan(), TILE_SIZE)
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.custom_minimum_size.y = SVC_TILE.y + TILE_PAD
	ob.name = "OrderTile"
	ob.pressed.connect(func() -> void: intent.emit(mv))
	buttons["ws:order"] = ob
	var obox: VBoxContainer = ob.get_meta("box")
	if order_key != "":
		obox.add_child(BHqLook.text(_weapon_name(order_key), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	obox.add_child(_price_line(gs.ws_order_cost(order_st), ow))
	_grey_if(ob, ow)
	if not ow.is_empty() and not ow.has("need"):
		ob.tooltip_text = BHqWhy.text(ow)
		obox.add_child(_reason_line(BHqWhy.text(ow)))


## One weapon chip of the order picker: the weapon's pictogram, ringed when picked (the name is its tooltip).
func _weapon_chip(k: String) -> Button:
	var b := Button.new()
	b.name = "OrderWeapon_" + k
	b.custom_minimum_size = Vector2(CHIP_SQ, CHIP_SQ)
	b.tooltip_text = _weapon_name(k)
	var on: bool = k == order_key
	b.add_theme_stylebox_override("normal", BHqLook.box(BHqLook.CARD, PICKED if on else Color(BHqLook.cyan(), ROW_EDGE_ALPHA), 2.0 if on else 1.0, 2))
	b.add_theme_stylebox_override("focus", BHqLook.box(BHqLook.CARD, PICKED, 2.0, 2))
	for key in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(key, BHqLook.box(BHqLook.bg_hot(), PICKED, 2.0, 2))
	var ic: Control = BHqLook.icon(gs.RK, k, false, Vector2(CHIP_ICON, CHIP_ICON), Palette.PAPER)
	ic.position = Vector2(CHIP_SQ - CHIP_ICON, CHIP_SQ - CHIP_ICON) * 0.5
	b.add_child(ic)
	b.pressed.connect(func() -> void:
		order_key = k
		refresh())
	return b


## The order move of the picked weapon and star ("ws:order:KEY:STAR").
func order_move() -> String:
	if order_key == "":
		return "ws:order:"
	return "ws:order:%s:%d" % [order_key, order_st]


## The weapon keys the workshop can order now (sorted by id).
func orderable_keys() -> Array:
	return _orderable()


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
	# HQ3: RECRUIT / STASH / TALENTS are one row of door tiles at the head of the crew file (they were two near-empty columns)
	var doors := HBoxContainer.new()
	doors.add_theme_constant_override("separation", UiTheme.SP_XS)
	col.add_child(doors)
	for d in [[tr("RECRUIT"), BWorkshopScreen.TAB_RECRUIT, StatIcon.CREW], [tr("STASH"), BWorkshopScreen.TAB_WEAPONS, StatIcon.ARMORY],
			[tr("TALENTS"), BWorkshopScreen.TAB_TALENTS, StatIcon.RANK]]:
		var tab: String = d[1]
		var db: Button = _tile(doors, "", String(d[0]), null, BHqLook.cyan(), DOOR_TILE)
		db.name = "Door_" + String(d[0]).to_upper()
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.pressed.connect(func() -> void: tab_requested.emit(tab))
		var box: VBoxContainer = db.get_meta("box")
		box.add_child(_stat_icon(d[2], TILE_ICON_PX * 0.6, BHqLook.cyan()))
		box.move_child(box.get_child(box.get_child_count() - 1), 0)
	_build_services(col)
	col.add_child(_sticker_caption(tr("Crew files"), BHqLook.cyan()))
	if c.crew.is_empty():
		_line(col, tr("No operatives yet."))
	var sel: BOperativeState = null
	for o in c.crew:
		if o.id == picked_op:
			sel = o
	if sel == null and not c.crew.is_empty():
		sel = c.crew[0]
	for o in c.crew:
		var f := Button.new()
		f.name = "Crew_%d" % o.id
		f.alignment = HORIZONTAL_ALIGNMENT_LEFT
		f.clip_text = true
		f.text = BHqWhy.tr_fmt(TextDb.mark("%s  %s  lv %d  (%d xp)"), [o.cs, _class_name(o.cls), o.lv, o.xp]).to_upper()
		_row_look(f, PICKED if o == sel else BHqLook.class_color(o.cls))
		f.custom_minimum_size.y = FILE_H
		f.add_theme_color_override("font_color", BHqLook.class_color(o.cls))
		var oid0: int = o.id
		f.pressed.connect(func() -> void:
			picked_op = oid0
			refresh())
		col.add_child(f)
		if o == sel:
			_crew_file(col, o)


## The open crew file: station, traits, talents, weapons, the slot buy, the talent offers and the deck CUT / UPGRADE.
func _crew_file(col: VBoxContainer, o: BOperativeState) -> void:
	var c: BCampaignState = gs.c
	_line(col, BHqWhy.tr_fmt(TextDb.mark("Station: %s"), [c.station_of(o.id)]))
	_line(col, BHqWhy.tr_fmt(TextDb.mark("Traits: %s"), [_names(o.traits, _talent_name)]))
	_line(col, BHqWhy.tr_fmt(TextDb.mark("Talents: %s"), [_names(o.tal, _talent_name)]))
	var ws: PackedStringArray = PackedStringArray()
	for k in o.starters:
		ws.append(_weapon_name(k))
	for kp in o.keep:
		ws.append(BHqWhy.tr_fmt(TextDb.mark("%s %s (kept)"), [_weapon_name(String(kp["k"])), BHqLook.stars(int(kp.get("st", 1)))]))
	_line(col, BHqWhy.tr_fmt(TextDb.mark("Weapons: %s"), [", ".join(ws) if not ws.is_empty() else tr("none")]))
	var slots: int = int((c.up["slots"] as Dictionary).get(o.id, 0))
	_item(col, BHqWhy.tr_fmt(TextDb.mark("WEAPON SLOT +1  (bought %d)"), [slots]), gs.ws_slot_cost(), "ws:slot:%d" % o.id, gs.ws_why("slot", str(o.id)), BHqLook.cyan())
	_build_restation(col, o)
	_build_talents(col, o)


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


## The picked operative's legal restation moves (`station:OP@DEST:free|heat|cr`), one button each so the Heat price has a
## control too (they sat on the map's safehouse panel; the map only navigates now).
func _build_restation(col: VBoxContainer, o: BOperativeState) -> void:
	if not gs.stationing():
		return
	var dests: Array = [BCampaignState.HQ]
	dests.append_array(gs.claimed_ids())
	var any: bool = false
	for d in dests:
		for pi in STATION_PAYS.size():
			var pay: String = STATION_PAYS[pi]
			if not gs.station_why(o, String(d), pay).is_empty():
				continue
			var price: String = tr("free")
			if pi == 1:
				price = BHqWhy.tr_fmt(TextDb.mark("Heat +%d"), [gs.K.lv("restationHeat")])
			elif pi == 2:
				price = BHqWhy.tr_fmt(TextDb.mark("%d credits"), [gs.restation_credits()])
			if not any:
				any = true
				_line(col, BHqWhy.tr_fmt(TextDb.mark("RESTATION %s"), [o.cs]), UiTheme.CAPTION, Palette.CELL_ACID)
			var b := Button.new()
			b.text = BHqWhy.tr_fmt(TextDb.mark("TO %s (%s)"), [String(d), price])
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
			_row_look(b, BHqLook.cyan())
			var mv: String = "station:%d@%s:%s" % [o.id, String(d), pay]
			b.pressed.connect(func() -> void: intent.emit(mv))
			buttons[mv] = b
			col.add_child(b)


func _move_words(move: String) -> String:
	var b: Button = buttons.get(move)
	if b == null:
		return move
	return String(b.get_meta("words")) if b.has_meta("words") else b.text
