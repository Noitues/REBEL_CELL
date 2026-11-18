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
## platter (one wedge per integrity point, art's HqPlatter in "PlatterSlot") with the REPAIR slab; INVENTORY, DEPOT and
## VAULT are independent buys (no build order, each checked against the credits now, price form "Need N Credits"); the
## WORKSHOP partition holds the device tiles; CREW lists the crew files (the picked file shows its actions), RECRUIT,
## STASH and TALENTS are the doors to their screens. The standard run HUD (BHqTape) stays on top.
## Contract: docs/handoff/STATE_screens_s8b.md.

## A move for the session (BCampaignSession.move), e.g. "ws:repair", "recruit:CLASS", "talent:1@0".
signal intent(move: String)
## The player leaves the HQ (the flow goes back to the map / the screen it came from).
signal closed()
## A door to a sibling screen was pressed (BWorkshopScreen.TAB_RECRUIT / TAB_WEAPONS / TAB_TALENTS): BGame opens it.
signal tab_requested(tab: String)

const COL_W := 330
const COL_ROOT_W := 430
## The platter's size, the tile and slot sizes, the REPAIR slab's height, the volume slot squares (px).
const PLATTER_SIZE := Vector2(150, 150)
const TILE_SIZE := Vector2(172, 70)
const TILE_ICON := 44.0
const TILE_ICON_AT := Vector2(8, 13)
const TILE_TEXT_PAD := 60
const SLAB_H := 50.0
const SLOT_SQ := Vector2(18, 18)
const SLOT_GAP := 4
const SLOT_MAX_DRAWN := 8
const BUY_W := 150.0
const BUY_H := 32.0
const DOOR_H := 46.0
const FILE_H := 40.0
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
var order_pick: OptionButton = null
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
	_build_crew(_column(tr("CREW"), Palette.GAIN))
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


## The /root column: the platter with the REPAIR slab, then the three independent partition buys.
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
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UiTheme.GUTTER)
	pv.add_child(top)
	platter_slot = Control.new()
	platter_slot.name = "PlatterSlot"
	platter_slot.custom_minimum_size = PLATTER_SIZE
	top.add_child(platter_slot)
	_mount_platter(c.hq_hp, c.hq_max)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", UiTheme.SP_XS)
	top.add_child(side)
	var readout := BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("HQ INTEGRITY %d / %d"), [c.hq_hp, c.hq_max]), Palette.display(),
		UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
	readout.name = "IntegrityReadout"
	side.add_child(readout)
	if c.hq_hp < c.hq_max:
		side.add_child(BHqLook.text(tr("corrupted in the last raid"), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true))
	var slab: Button = _item(side, tr("REPAIR"), K.lv("repairCost"), "ws:repair", gs.ws_why("repair", ""), Palette.CELL_PINK)
	slab.custom_minimum_size.y = SLAB_H
	side.add_child(BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("PATCH +%d"), [K.lv("repairAmt")]), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION),
		Palette.CELL_ACID))
	pv.add_child(_sticker_caption(tr("any partition, any time"), Palette.GAIN))
	_partition(pv, tr("INVENTORY"), int(u["inv"]), K.lv("buyInvMax"), K.lv("buyInv"), "ws:inv", gs.ws_why("inv", ""))
	_partition(pv, tr("DEPOT"), int(u["depot"]), K.lv("depotMax"), K.lv("buyDepot"), "ws:depot", gs.ws_why("depot", ""))
	_partition(pv, tr("VAULT"), int(u["vault"]), K.lv("vaultMax"), K.lv("buyVault"), "ws:vault", gs.ws_why("vault", ""))


## One partition: its name, the volume slots (built / not built) and now / max, and its own BUY (price, lock reason).
func _partition(col: Control, word: String, now: int, most: int, cost: int, move: String, why: Dictionary) -> void:
	var box := PanelContainer.new()
	box.name = "Partition_" + word
	var sb: StyleBoxFlat = BHqLook.box(BHqLook.CARD, Color(BHqLook.cyan(), ROW_EDGE_ALPHA), 1.0, 2)
	sb.set_content_margin_all(ROW_PAD)
	box.add_theme_stylebox_override("panel", sb)
	col.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiTheme.SP_XS)
	box.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UiTheme.GUTTER)
	v.add_child(h)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	info.add_child(BHqLook.text(word, Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", SLOT_GAP)
	info.add_child(row)
	for i in mini(most, SLOT_MAX_DRAWN):
		row.add_child(_slot_square(i < now))
	row.add_child(BHqLook.text("%d / %d" % [now, most], Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	var built: bool = now >= most
	# the buy and its reason stack at the right, so the partition is no taller than its name and slots (HQ2: fits 720)
	var buy := VBoxContainer.new()
	buy.custom_minimum_size.x = BUY_W
	buy.add_theme_constant_override("separation", 0)
	h.add_child(buy)
	var b: Button = _item(buy, tr("BUILT") if built else tr("BUY"), -1 if built else cost, move, {} if built else why, Palette.GAIN, false)
	b.custom_minimum_size = Vector2(BUY_W, BUY_H)
	if not why.is_empty() and not built:
		_why(buy, why)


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
		var need := PencilNote.new(BWorkshopScreen.needs_words(int(why["need"])), Palette.HEAT_FLAGGED, NEEDS_TILT)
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
	var K: TakeoverContent = gs.K
	var u: Dictionary = gs.c.up
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiTheme.SP_XS)
	grid.add_theme_constant_override("v_separation", UiTheme.SP_XS)
	col.add_child(grid)
	for k in gs.cr.workshop_devices:
		_device_tile(grid, String(k))
	_section(col, tr("Weapon order (delivered at the next raid)"), Palette.HEAT_FLAGGED)
	var od: Variant = u.get("order")
	if od is Dictionary and not (od as Dictionary).is_empty():
		_line(col, BHqWhy.tr_fmt(TextDb.mark("Waiting: %s, %d stars"), [_weapon_name(String(od["k"])), int(od["st"])]))
	order_pick = OptionButton.new()
	order_pick.clip_text = true
	_row_look(order_pick, Palette.HEAT_FLAGGED)
	_popup_look(order_pick)
	for k in _orderable():
		order_pick.add_item(_weapon_name(k))
		order_pick.set_item_metadata(order_pick.item_count - 1, k)
	col.add_child(order_pick)
	order_star = SpinBox.new()
	order_star.min_value = 1
	order_star.max_value = maxi(1, K.lv("orderStarMax"))
	order_star.prefix = tr("stars")
	_row_look(order_star.get_line_edit(), Palette.HEAT_FLAGGED)
	col.add_child(order_star)
	var ob := Button.new()
	ob.text = tr("ORDER")
	_row_look(ob, Palette.HEAT_FLAGGED)
	ob.pressed.connect(func() -> void: intent.emit(order_move()))
	buttons["ws:order"] = ob
	col.add_child(ob)
	var ow: Dictionary = gs.ws_why("order", order_move().trim_prefix("ws:order:"))
	if not ow.is_empty():
		ob.add_theme_color_override("font_color", REFUSED)
		_why(col, ow)


## One device file of the WORKSHOP partition: its pictogram, name, stars and price, its lock reason under it.
func _device_tile(grid: GridContainer, k: String) -> void:
	var d: BDeviceData = gs.RK.devices.get(k)
	var nm: String = TextDb.t(d, "display_name") if d != null else k
	var why: Dictionary = gs.ws_why("dev", k)
	var cost: int = gs.K.lv("buyDevStar")
	var done: bool = (gs.c.up["dev"] as Dictionary).has(k)
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", UiTheme.SP_XS)
	grid.add_child(cell)
	var b := Button.new()
	b.name = "Device_" + k
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	var state: String = BHqLook.stars(2) if done else BHqWhy.tr_fmt(TextDb.mark("%d cr   * > **"), [cost])
	b.text = "%s\n%s" % [nm, state]
	_row_look(b, BHqLook.cyan())
	b.custom_minimum_size = TILE_SIZE
	for key in ["normal", "focus", "disabled", "read_only", "hover", "pressed", "hover_pressed"]:
		var sbx: StyleBoxFlat = (b.get_theme_stylebox(key) as StyleBoxFlat).duplicate()
		sbx.content_margin_left = TILE_TEXT_PAD
		b.add_theme_stylebox_override(key, sbx)
	var ic: Control = BHqLook.icon(gs.RK, k, true, Vector2(TILE_ICON, TILE_ICON), Palette.PAPER)
	ic.position = TILE_ICON_AT
	b.add_child(ic)
	var move: String = "ws:dev:" + k
	b.pressed.connect(func() -> void: intent.emit(move))
	buttons[move] = b
	cell.add_child(b)
	if not why.is_empty():
		b.add_theme_color_override("font_color", REFUSED)
		if not done:
			_why(cell, why)


## The pick list's popup on the glass (critic UI r1: no stock popup).
func _popup_look(ob: OptionButton) -> void:
	var pm: PopupMenu = ob.get_popup()
	pm.add_theme_stylebox_override("panel", BHqLook.box(BHqLook.GLASS, BHqLook.cyan(), 1.0, 2))
	pm.add_theme_stylebox_override("hover", BHqLook.box(BHqLook.bg_hot(), BHqLook.ACTIVE, 1.0, 2))
	pm.add_theme_font_override("font", Palette.mono())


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
	var K: TakeoverContent = gs.K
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
		_row_look(f, BHqLook.ACTIVE if o == sel else BHqLook.class_color(o.cls))
		f.custom_minimum_size.y = FILE_H
		f.add_theme_color_override("font_color", BHqLook.class_color(o.cls))
		var oid0: int = o.id
		f.pressed.connect(func() -> void:
			picked_op = oid0
			refresh())
		col.add_child(f)
		if o == sel:
			_crew_file(col, o)
	var rec := Button.new()
	rec.name = "Door_RECRUIT"
	rec.text = tr("RECRUIT")
	_row_look(rec, Palette.GAIN)
	rec.pressed.connect(func() -> void: tab_requested.emit(BWorkshopScreen.TAB_RECRUIT))
	col.add_child(rec)
	_section(col, tr("City services"), Palette.HEAT_FLAGGED)
	_item(col, BHqWhy.tr_fmt(TextDb.mark("DEFLECT HEAT (Heat -%d)"), [K.lv("shopHeatDown")]), K.lv("shopHeat"), "shop:heat", gs.shop_why("heat", ""), Palette.HEAT_FLAGGED)
	_item(col, tr("RESTORE THE SAFETY NET"), K.lv("shopNet"), "shop:net", gs.shop_why("net", ""), Palette.HEAT_FLAGGED)
	_item(col, BHqWhy.tr_fmt(TextDb.mark("REPAIR HQ +%d"), [K.lv("shopHq")]), K.lv("shopHqCost"), "shop:hq", gs.shop_why("hq", ""), Palette.HEAT_FLAGGED)
	var doors := HBoxContainer.new()
	doors.add_theme_constant_override("separation", UiTheme.SP_XS)
	col.add_child(doors)
	for d in [[tr("STASH"), BWorkshopScreen.TAB_WEAPONS], [tr("TALENTS"), BWorkshopScreen.TAB_TALENTS]]:
		var db := Button.new()
		db.name = "Door_" + String(d[0]).to_upper()
		db.text = String(d[0])
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_row_look(db, BHqLook.cyan())
		db.custom_minimum_size.y = DOOR_H
		var tab: String = d[1]
		db.pressed.connect(func() -> void: tab_requested.emit(tab))
		doors.add_child(db)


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
	_item(col, BHqWhy.tr_fmt(TextDb.mark("WEAPON SLOT +1  (bought %d)"), [slots]), gs.ws_slot_cost(), "ws:slot:%d" % o.id, gs.ws_why("slot", str(o.id)), Palette.GAIN)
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
	return b.text if b != null else move
