class_name BHqScreen
extends Control
## Campaign B HQ workshop (slice S8b; PORT_SPEC 4.3 "HQ", ART_CANDIDATES 3.6). SC1: the DEFENSE door's HQ upgrades;
## recruit, weapons and talents have their own screens (BRecruitScreen, BWeaponsScreen, BTalentsScreen).
## Shows HQ integrity (as damage to the place), the workshop (repair, inventory, depot, Vault, device stars, a weapon
## order), the city services (deflect heat, safety net, repair HQ x3, restation; the map sells nothing; deck removal /
## upgrade are the shop's) and the crew (class, level, station, traits, weapons, the slot buy, talent offers). Every
## control emits a move upward (`intent`); the flow applies it to the session and calls `show_result` (Signal Up, Call
## Down: this view never changes the session). A buy the rules refuse is greyed with its reason (BHqWhy), before and
## after it is pressed. No red on this screen.
## Art port A8 (critic alts/hq_cyber alt_A8, "HQ // OUR SERVER"): three columns of slate panels under BGame's HUD bar
## (HQ round 5: one hero; the cell's side is painted slate with a drop shadow and a bevel, never glass, which is the
## corp's). /ROOT is the hero (pink): the platter (art's HqPlatter in "PlatterSlot") with the NEXT sector ringed in grease
## and the lit pink REPAIR card, the screen's one solid buy (REPAIR HQ +N under it, the secondary repair); taped CORRUPTED
## strips over the damaged arc; BUILD's three partitions as rack bays under it. WORKSHOP holds the device stickers (their
## own tints, MAX on a starred device), WEAPON ORDER a page of weapon stickers (the picked operative's class first, paged by the arrows in its head),
## the star stepper and ORDER. CITY SERVICES are rows with a price pill (outlined BUY, locked, READY); NEXT RAID its own
## card (only what the session holds: the target, the Heat mark it starts at, the waiting order); CREW the operatives
## as polaroids (the round 39 portrait finish; the crew file as the polaroid's tooltip), the picked one lifted under
## orange tape, their loadout chips, the picked file's weapon-slot row, and the RECRUIT / STASH / TALENTS doors. The
## HUD bar's MENU [ESC] is the way out (ESC closes; no second ESC here). Contract: docs/handoff/STATE_screens_s8b.md.

## A move for the session (BCampaignSession.move), e.g. "ws:repair", "recruit:CLASS", "talent:1@0".
signal intent(move: String)
## The player leaves the HQ (the flow goes back to the map / the screen it came from).
signal closed()
## A door to a sibling screen was pressed (BWorkshopScreen.TAB_RECRUIT / TAB_WEAPONS / TAB_TALENTS): BGame opens it.
signal tab_requested(tab: String)

## The columns (px at 1280 x 720): /root + BUILD, WORKSHOP + WEAPON ORDER (the rest), CITY SERVICES + CREW.
const COL_ROOT_W := 496
const COL_CREW_W := 290
## /root: the platter, its stage, the REPAIR card beside it (REPAIR HQ +N under the card, the secondary repair).
const PLATTER_SIZE := Vector2(306, 306)
const STAGE_SIZE := Vector2(320, 320)
const REPAIR_SIZE := Vector2(132, 214)
## The REPAIR card's light: the gradient's top lift and foot dark, the inner glow's width (px) and alpha, the rim's
## lift, the scanlines' pitch (px) and alpha.
const CARD_TOP_LIFT := 0.22
const CARD_FOOT_DARK := 0.28
const CARD_GLOW_PX := 7
const CARD_GLOW_A := 0.32
const CARD_RIM_LIFT := 0.6
const CARD_SCAN_PITCH := 3.0
const CARD_SCAN_A := 0.07
## The screen's title tab (top-left of the /ROOT frame) and the answer toast (bottom centre, over the panels).
const TITLE_TAB_CUT := 8
const TOAST_MARGIN := 12
## The masking-tape CORRUPTED strips over the damaged arc: the most strips, a strip's size, where it sits along the
## radius (share of the platter's radius), its tilt off the radius, the tape's alpha.
const CORRUPT_TAPES := 3
const CORRUPT_TAPE := Vector2(104, 20)
const CORRUPT_TAPE_AT := 0.6
const CORRUPT_TAPE_TILT := 14.0
const TAPE_ALPHA := 0.9
## The grease ring round the NEXT sector: its radius (share of the platter), where it sits along the wedge (share of the
## radius), the pencil width and the wobble.
const NEXT_RING_R := 0.16
const NEXT_RING_AT := 0.72
const NEXT_RING_PX := 3.0
const NEXT_RING_WOBBLE := 0.08
const NEXT_RING_STEPS := 36
## The REPAIR card's cut corner and the panels' (top-left, bottom-right); the hero's edge width, a panel's edge, the
## hero's glow size, the plate's chamfer.
const CUT := 14
const PANEL_CUT := 10
const EDGE_HERO := 3
const EDGE_A := 2
const EDGE_B := 1
const GLOW_HERO := 16
const GLOW_A := 6
const GLOW_ALPHA := 0.35
## The hero's outer glow rings.
const GLOW_STEPS := 6
const PLATE_CUT := 10
## HQ round 5 (A8's material): the panels' slate (desk dark toward the server navy), their edge, the bevel's light and
## dark alphas, the drop shadow (offset, size, alpha); a row slab's lift (and on hover); a recess's fill alpha.
const SLATE := Color(Palette.HQ_SLATE, 0.96)
const SLATE_EDGE := Palette.DESK_METAL
const BEVEL_LIGHT_A := 0.1
const BEVEL_DARK_A := 0.6
const PANEL_DROP := Vector2(0, 6)
const PANEL_SHADOW := 12
const PANEL_SHADOW_A := 0.65
const SLAB_LIFT := 0.06
const SLAB_HOT := 0.06
const WELL_A := 0.55
## A header sticker: the die-cut edge (px), its corner, its tilt (deg); a tape header's tilt and alpha.
const PLATE_DIE := 3
const PLATE_CORNER := 4
const PLATE_TILT := -2.0
const TAPE_TILT := -1.5
## NEXT RAID's key column (px).
const PLAN_KEY_W := 52
const PANEL_PAD := 10
## Stickers (device, weapon, door): the die-cut edge, the corner, the tile sizes.
const DIE_PX := 3
const STICKER_CORNER := 7
const DEVICE_TILE := Vector2(84, 116)
const DEVICE_STICKER := Vector2(78, 58)
## round 6: a weapon tile is as tall as its head, sticker and name (no dead band under the name).
const WEAPON_TILE := Vector2(78, 92)
const WEAPON_STICKER := Vector2(68, 58)
## Room above a sticker for the chip that stands on its edge (PICKED).
const TILE_HEAD := 10.0
## WEAPON ORDER shows a page of stickers (columns x rows), paged by the arrows in its head (round 5: two rows, not a
## spreadsheet).
const ORDER_COLS := 5
const ORDER_ROWS := 2
const PAGE_ARROW := Vector2(26, 22)
## A sticker's name never cuts and never wraps (round 5): it steps down in size onto one line, not under this share.
const NAME_MIN_SCALE := 0.62
const STICKER_ICON := 30.0
## The fewest device stickers a WORKSHOP row holds (the flow takes more when the frame is wider).
const DEVICE_COLS_MIN := 4
## hq_ig5: the disk grows into the /root panel's room up to this scale of STAGE_SIZE.
const DISK_GROW_MAX := 1.3
## hq_ig5 sticker finish (alt_A8): the drop shadow's offset (px) and alpha, the bevel's width (px) and its light / dark
## shares, the rim light's alpha, the sheen band's width (share of the face) and alpha, the gloss alpha, the foil's
## stripe pitch (px) and alpha.
const STICKER_DROP := Vector2(0, 3)
const STICKER_DROP_A := 0.45
const BEVEL_PX := 3.0
const BEVEL_LIGHT := 0.22
const BEVEL_DARK := 0.3
const RIM_A := 0.85
const SHEEN_W := 0.22
const SHEEN_A := 0.17
const GLOSS_A := 0.07
const FOIL_PITCH := 7.0
const FOIL_A := 0.35
## The server room's rack fill: the panel navy lifted by this share (hq_ig5: the racks read in the gutters).
const RACK_LIFT := 0.08
## The vignette's edge darkness as a multiple of the backdrop dim (was 2).
const VIGNETTE_EDGE := 1.4
## A scroll's rail (px) and its alpha.
const SCROLL_W := 4
const RAIL_ALPHA := 0.15
## Partitions: a rack bay's size and gap, the most bays drawn.
const BAY := Vector2(32, 38)
## BUILD's frame height (A8's: the rack bays read as hardware).
const BUILD_H := 150
const BAY_GAP := 4
const BAY_MAX_DRAWN := 6
## Pills: height, corner; the service row's height and ring icon.
const PILL_H := 26.0
const PILL_CORNER := 13
const SVC_ROW_H := 48.0
## The crew's weapon-slot row (one line: the slot, whose, the price).
const SLOT_ROW_H := 36.0
const SVC_RING := 34.0
const STAR_PX := 11.0
const STAR_INNER := 0.45
const STAR_GAP := 3.0
## Crew polaroids: the card, the photo window inside it, the lift and tilt of the picked one, the tape.
const POLAROID := Vector2(116, 162)
const POLAROID_PHOTO := Vector2(100, 96)
const POLAROID_PAD := 8.0
## HQ round 6: the callsign row and the class . trait line inside the print, under the photo (px).
const POLAROID_NAME_H := 26.0
const POLAROID_ROLE_H := 16.0
const PICKED_LIFT := 1.04
const PICKED_TILT := -2.5
const REST_TILT := 2.0
const TAPE_SIZE := Vector2(86, 20)
const BADGE_R := 13.0
const PORTRAIT_RIM := 0.9
const PORTRAIT_HAZE := 0.35
const LOADOUT_CHIP := Vector2(40, 24)
## The doors (RECRUIT / STASH / TALENTS): A8's chunky stickers, the word under each.
const DOOR_TILE := Vector2(84, 72)
const DOOR_STICKER := Vector2(76, 46)
const DOOR_ICON := 26.0
## The restation prices, in the order the buttons show them.
const STATION_PAYS: Array[String] = ["free", "heat", "cr"]
## The look tokens: the hero's pink, the one primary buy's lime, the picked orange, a refused buy's grey, the plates.
const PRIMARY := Palette.CELL_PINK
const SERVER_ROOM := preload("res://shaders/b_hq/hq_server_room.gdshader")
const PICKED := Palette.CELL_ACID
const SELECTED := Palette.ROUTE_ELITE
const REFUSED := Palette.TEXT_LO
## HQ round 6: the header stickers in A8's cream (only the REPAIR hero carries saturated colour).
const PLATE_YELLOW := Palette.PAPER
const MAX_FOIL := Palette.END_NOTE_YELLOW
const ROW_EDGE_ALPHA := 0.45
## An affordable secondary buy's outline alpha (neutral: the REPAIR card's pill is the one filled lime).
const SECONDARY_EDGE_ALPHA := 0.7
## Critic UI r1: the closed stamp's tilt (deg) and the closed panels' alpha.
const CLOSED_TILT := -6.0
const CLOSED_ALPHA := 0.35

var gs: BCampaignSession = null
## The last answer in words (what was done, or why it was refused).
var note: String = ""
var note_refused: bool = false
## move id -> Button, rebuilt by `refresh` (tests and the flow find a control by its move).
var buttons: Dictionary = {}
var platter_slot: Control = null
## The crew file open on the CREW frame (operative id; -1 = the first).
var picked_op: int = -1
## The weapon order's picks (the weapon sticker and the star stepper's value); "" = the waiting order's weapon, else the
## first orderable weapon.
var order_key: String = ""
var order_st: int = 1
var order_star: SpinBox = null
## The WEAPON ORDER page shown (-1: the page of the picked weapon, set on the first draw).
var order_page: int = -1
var _body: HBoxContainer = null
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
	# critic UI r1: the map stays behind, dimmed and blurred; A8: the server room's dark over it, a vignette at the edges
	var scrim := GlassScrim.full_screen()
	scrim.dim_alpha = BHqLook.BACKDROP_DIM
	scrim.sync()
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	add_child(_server_room())
	add_child(_vignette())
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, UiTheme.SAFE_MARGIN)
	add_child(m)
	# critic hq_ig4: no title row under the HUD bar (the title is a tab on /ROOT); the panels start at the top
	_body = HBoxContainer.new()
	_body.add_theme_constant_override("separation", UiTheme.GUTTER)
	m.add_child(_body)
	var c1 := _column(COL_ROOT_W, false)
	_build_root(c1)
	_build_partitions(c1)
	var c2 := _column(0, true)
	_build_workshop(c2)
	_build_order(c2)
	var c3 := _column(COL_CREW_W, false)
	_build_services(c3)
	_build_next_raid(c3)
	_build_crew(c3)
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
	_build_toast()


## Leaves the HQ (ESC; the HUD bar's MENU [ESC] is the drawn control).
func back() -> void:
	closed.emit()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_ESCAPE: back()
		KEY_S: tab_requested.emit(BWorkshopScreen.TAB_WEAPONS)
		KEY_T: tab_requested.emit(BWorkshopScreen.TAB_TALENTS)
		_: return
	accept_event()


# ------------------------------------------------------------------ the look kit (frames, plates, stickers, pills)

## The server room's edges: a radial dark over the scrim (the centre clear).
func _vignette() -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(Palette.INK, 0.0))
	g.set_color(1, Color(Palette.INK, BHqLook.BACKDROP_DIM * VIGNETTE_EDGE))
	g.set_offset(0, 0.45)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 1.0)
	var r := TextureRect.new()
	r.name = "Vignette"
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A vertical scroll that takes the frame's spare height, with a thin cyan rail (never the stock bar).
func _scroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bar: VScrollBar = sc.get_v_scroll_bar()
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(Palette.TEXT_LO, RAIL_ALPHA)
	rail.content_margin_left = SCROLL_W
	bar.add_theme_stylebox_override("scroll", rail)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var g := StyleBoxFlat.new()
		g.bg_color = Palette.TEXT_LO
		bar.add_theme_stylebox_override(k, g)
	return sc


## One column of the body: frames stacked (`w` px wide, or the rest of the row when `fill`).
func _column(w: int, fill: bool) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiTheme.SP_S)
	if fill:
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		col.custom_minimum_size.x = w
	_body.add_child(col)
	return col


## A slate panel (HQ round 5, A8's material: the cell's side is painted, never glass): its drop shadow, the cut corners,
## a bevel (light along the head, dark along the foot) and a dark edge; the hero (/ROOT) alone takes the accent's edge and
## glow. Its plate (`word` on `plate`: a die-cut sticker, masking tape, or the hero's pink tab) and the caption `sub` head
## it. `rank` "hero" / "a" / "b" (only the hero is lit). Returns its content box.
func _frame(col: VBoxContainer, nm: String, word: String, plate: Color, sub: String, accent: Color, rank: String,
		expand: bool = false) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = "Panel_" + nm
	if expand:
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var hero: bool = rank == "hero"
	var sb := StyleBoxFlat.new()
	sb.bg_color = SLATE
	sb.border_color = accent if hero else SLATE_EDGE
	sb.set_border_width_all(EDGE_HERO if hero else EDGE_B)
	sb.corner_radius_top_left = PANEL_CUT
	sb.corner_radius_bottom_right = PANEL_CUT
	sb.corner_detail = 1
	sb.shadow_color = Color(Palette.INK, PANEL_SHADOW_A)
	sb.shadow_size = PANEL_SHADOW
	sb.shadow_offset = PANEL_DROP
	sb.set_content_margin_all(PANEL_PAD)
	panel.add_theme_stylebox_override("panel", sb)
	panel.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, panel.size)
		if hero:
			for i in GLOW_STEPS:
				var t: float = float(i + 1) / float(GLOW_STEPS)
				var ring: PackedVector2Array = _cut_outline(r.grow(GLOW_HERO * t), PANEL_CUT + GLOW_HERO * t * 0.4)
				ring.append(ring[0])
				panel.draw_polyline(ring, Color(accent, GLOW_ALPHA * (1.0 - t) * (1.0 - t)), GLOW_HERO / float(GLOW_STEPS) + 1.0, true)
		_bevel(panel, r.grow(-float(sb.border_width_top)), PANEL_CUT))
	col.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", UiTheme.SP_XS)
	panel.add_child(pv)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UiTheme.SP_S)
	pv.add_child(head)
	head.add_child(_plate(word, plate))
	if sub != "":
		var s := BHqLook.text(sub, Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(s)
	return pv


## The cut-corner outline of `r` (the top-left and bottom-right corners cut by `k`), clockwise from the top edge.
func _cut_outline(r: Rect2, k: float) -> PackedVector2Array:
	return PackedVector2Array([r.position + Vector2(k, 0.0), Vector2(r.end.x, r.position.y), r.end - Vector2(0.0, k),
		r.end - Vector2(k, 0.0), Vector2(r.position.x, r.end.y), r.position + Vector2(0.0, k)])


## A bevel inside `r` on `c`: a light line along the head, a dark one along the foot (`k`: the cut corners to skip).
func _bevel(c: CanvasItem, r: Rect2, k: float = 0.0) -> void:
	c.draw_line(r.position + Vector2(k, 0.5), Vector2(r.end.x - 1.0, r.position.y + 0.5), Color(Palette.TEXT_HI, BEVEL_LIGHT_A), 1.0)
	c.draw_line(Vector2(r.position.x + 1.0, r.end.y - 1.0), Vector2(r.end.x - k, r.end.y - 1.0), Color(Palette.INK, BEVEL_DARK_A), 2.0)


## A row slab (a service, the slot buy, a crew-file row): a raised slate face with a dark foot and a small drop; `hot`
## lifts it (hover). The head's light line is drawn by `_bevel_on`.
func _slab(hot: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = SLATE.lightened(SLAB_LIFT + (SLAB_HOT if hot else 0.0))
	sb.border_color = Color(Palette.INK, BEVEL_DARK_A)
	sb.border_width_bottom = 2
	sb.border_width_right = 1
	sb.set_corner_radius_all(3)
	sb.shadow_color = Color(Palette.INK, PANEL_SHADOW_A * 0.5)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, 2)
	return sb


## Gives a slab-styled control the bevel's light line along its head.
func _bevel_on(c: Control) -> void:
	c.draw.connect(func() -> void:
		c.draw_line(Vector2(3.0, 0.5), Vector2(c.size.x - 3.0, 0.5), Color(Palette.TEXT_HI, BEVEL_LIGHT_A * 1.5), 1.0))


## A recess (rack bays): a dark sunk fill, a faint light lip along its foot.
func _well() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Palette.INK, WELL_A)
	sb.border_color = Color(Palette.TEXT_HI, BEVEL_LIGHT_A)
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(UiTheme.SP_XS)
	return sb


## A frame's plate. Yellow: a die-cut header sticker (white edge, ink keyline, the word in ink), tilted a little, with a
## drop. Manila: a strip of masking tape. The hero's pink: a flat tab chamfered at its right foot. A tilted plate sits in
## a plain holder (a container would undo the tilt).
func _plate(word: String, fill: Color) -> Control:
	var lbl := BHqLook.text(word.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.LABEL), Palette.INK)
	if fill == PRIMARY:
		var tab := PanelContainer.new()
		tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.corner_radius_bottom_right = PLATE_CUT
		sb.corner_radius_top_left = PLATE_CUT / 2
		sb.corner_detail = 1
		sb.content_margin_left = UiTheme.SP_S
		sb.content_margin_right = UiTheme.SP_M
		tab.add_theme_stylebox_override("panel", sb)
		tab.add_child(lbl)
		return tab
	var outer := PanelContainer.new()
	outer.name = "Plate"
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tilt: float = TAPE_TILT
	if fill == PLATE_YELLOW:
		tilt = PLATE_TILT
		var die := StyleBoxFlat.new()
		die.bg_color = Palette.STICKER_DIE_CUT
		die.set_corner_radius_all(PLATE_CORNER + PLATE_DIE)
		die.set_content_margin_all(PLATE_DIE)
		die.shadow_color = Color(Palette.INK, STICKER_DROP_A)
		die.shadow_size = 3
		die.shadow_offset = STICKER_DROP
		outer.add_theme_stylebox_override("panel", die)
		var tag := PanelContainer.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.border_color = Palette.INK
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(PLATE_CORNER)
		sb.content_margin_left = UiTheme.SP_S
		sb.content_margin_right = UiTheme.SP_S
		tag.add_theme_stylebox_override("panel", sb)
		tag.add_child(lbl)
		outer.add_child(tag)
	else:
		var tape := StyleBoxFlat.new()
		tape.bg_color = Color(fill, TAPE_ALPHA)
		tape.content_margin_left = UiTheme.SP_M
		tape.content_margin_right = UiTheme.SP_M
		tape.shadow_color = Color(Palette.INK, STICKER_DROP_A * 0.6)
		tape.shadow_size = 2
		tape.shadow_offset = STICKER_DROP * 0.5
		outer.add_theme_stylebox_override("panel", tape)
		outer.add_child(lbl)
	var holder := Control.new()
	holder.name = "PlateHolder"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(outer)
	var fit := func() -> void:
		var ms: Vector2 = outer.get_combined_minimum_size()
		holder.custom_minimum_size = ms + Vector2(0.0, PLATE_DIE)
		outer.size = ms
		outer.pivot_offset = ms * 0.5
	outer.minimum_size_changed.connect(fit)
	fit.call()
	outer.rotation_degrees = tilt
	return holder


## A flat button that draws nothing of its own (its children are the look); `move` emits on press.
func _bare(move: String, words: String, size: Vector2) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = size
	b.tooltip_text = words
	b.set_meta("words", words)
	b.focus_mode = Control.FOCUS_ALL
	var none := StyleBoxEmpty.new()
	for k in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(k, none)
	var f := StyleBoxFlat.new()
	f.draw_center = false
	f.border_color = PICKED
	f.set_border_width_all(2)
	f.set_corner_radius_all(STICKER_CORNER)
	b.add_theme_stylebox_override("focus", f)
	if move != "":
		b.pressed.connect(func() -> void: intent.emit(move))
		buttons[move] = b
	return b


## A die-cut sticker (white edge, keyline, the bevelled field in `tint`) with a pictogram, `size`; `foil` swaps the edge
## for the gold MAX foil, `picked` adds the lime keyline and glow.
func _sticker(size: Vector2, tint: Color, icon: Control, foil: bool = false, picked: bool = false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = size
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, c.size)
		# hq_ig5 (alt_A8's recipe): a drop shadow lifts it off the glass
		var sh := StyleBoxFlat.new()
		sh.bg_color = Color(Palette.INK, STICKER_DROP_A)
		sh.set_corner_radius_all(STICKER_CORNER)
		c.draw_style_box(sh, Rect2(r.position + STICKER_DROP, r.size))
		var e := StyleBoxFlat.new()
		e.bg_color = MAX_FOIL if foil else Palette.STICKER_DIE_CUT
		e.set_corner_radius_all(STICKER_CORNER)
		if picked:
			e.shadow_color = Color(PICKED, GLOW_ALPHA * 1.5)
			e.shadow_size = GLOW_A
		c.draw_style_box(e, r)
		if foil:
			# the MAX foil's diagonal stripes (the keyline and face cover the inside)
			var edge := PackedVector2Array([Vector2.ZERO, Vector2(r.size.x, 0.0), r.size, Vector2(0.0, r.size.y)])
			var fx: float = -r.size.y
			while fx < r.size.x:
				var stripe := PackedVector2Array([Vector2(fx, r.size.y), Vector2(fx + r.size.y, 0.0), Vector2(fx + r.size.y + 1.5, 0.0),
					Vector2(fx + 1.5, r.size.y)])
				for poly in Geometry2D.intersect_polygons(stripe, edge):
					c.draw_colored_polygon(poly, Color(Palette.PAPER, FOIL_A))
				fx += FOIL_PITCH
		var k := StyleBoxFlat.new()
		k.bg_color = Palette.INK
		k.set_corner_radius_all(STICKER_CORNER - 1)
		c.draw_style_box(k, r.grow(-DIE_PX))
		# the bevel: the field's rim dark at the foot, light at the head and left, the face inset inside it
		var fr: Rect2 = r.grow(-DIE_PX - 1.0)
		var bv := StyleBoxFlat.new()
		bv.bg_color = tint.darkened(BEVEL_DARK)
		bv.border_color = tint.lightened(BEVEL_LIGHT)
		bv.border_width_top = int(BEVEL_PX)
		bv.border_width_left = int(BEVEL_PX) - 1
		bv.set_corner_radius_all(STICKER_CORNER - 2)
		c.draw_style_box(bv, fr)
		var face := Rect2(fr.position + Vector2(BEVEL_PX - 1.0, BEVEL_PX), fr.size - Vector2(BEVEL_PX * 2.0 - 1.0, BEVEL_PX * 2.0))
		var fld := StyleBoxFlat.new()
		fld.bg_color = tint
		fld.set_corner_radius_all(maxi(1, STICKER_CORNER - 3))
		c.draw_style_box(fld, face)
		# the face's foot in shade, its head a touch lighter (gloss)
		c.draw_rect(Rect2(face.position + Vector2(0.0, face.size.y * 0.62), Vector2(face.size.x, face.size.y * 0.38)), Color(Palette.INK, 0.18))
		c.draw_rect(Rect2(face.position + Vector2(1.0, 1.0), Vector2(face.size.x - 2.0, face.size.y * 0.4)), Color(Palette.PAPER, GLOSS_A))
		# the sheen band: one diagonal light stripe across the face, clipped to it
		var sw: float = face.size.x * SHEEN_W
		var x0: float = face.position.x + face.size.x * 0.55
		var lean: float = face.size.y * 0.6
		var band := PackedVector2Array([Vector2(x0, face.position.y), Vector2(x0 + sw, face.position.y),
			Vector2(x0 + sw - lean, face.end.y), Vector2(x0 - lean, face.end.y)])
		var box := PackedVector2Array([face.position, Vector2(face.end.x, face.position.y), face.end, Vector2(face.position.x, face.end.y)])
		for poly in Geometry2D.intersect_polygons(band, box):
			c.draw_colored_polygon(poly, Color(Palette.PAPER, SHEEN_A))
		# the rim light along the face's head
		c.draw_line(face.position + Vector2(STICKER_CORNER - 3.0, 0.5), Vector2(face.end.x - STICKER_CORNER + 3.0, face.position.y + 0.5),
			Color(tint.lightened(0.6), RIM_A), 1.0, true)
		if picked:
			var p := StyleBoxFlat.new()
			p.draw_center = false
			p.border_color = PICKED
			p.set_border_width_all(2)
			p.set_corner_radius_all(STICKER_CORNER)
			c.draw_style_box(p, r.grow(1.0)))
	if icon != null:
		icon.position = (size - icon.custom_minimum_size) * 0.5
		c.add_child(icon)
	return c


## A small chip (MAX, PICKED, SELECTED, AT HQ) in ink on `fill`.
func _chip(word: String, fill: Color, px: int = UiTheme.CAPTION) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = Palette.INK
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(BHqLook.text(word, Palette.display(), UiTheme.font_px(px), Palette.INK))
	return p


## The price pill of a buy: `hot` (the screen's primary: lime fill, ink keyline, "BUY N cr"), secondary (lime outline,
## "BUY N cr"), locked (credits short: a lock and "Need N Credits", the price never the shortfall), or the rules' other
## answer (`done_word`, e.g. READY, or a muted reason). The label is named "Price".
func _pill(cost: int, why: Dictionary, hot: bool, done_word: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Pill"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.custom_minimum_size.y = PILL_H
	var short: bool = why.has("need")
	var other: bool = not why.is_empty() and not short
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(PILL_CORNER)
	sb.content_margin_left = UiTheme.SP_S
	sb.content_margin_right = UiTheme.SP_S
	sb.set_border_width_all(2)
	var ink: Color = PICKED
	if hot and why.is_empty():
		sb.bg_color = PICKED
		sb.border_color = Palette.INK
		sb.shadow_color = Color(PICKED, GLOW_ALPHA)
		sb.shadow_size = GLOW_A
		ink = Palette.INK
	elif why.is_empty():
		# critic hq_ig3 / round 5 (one hero): an affordable secondary buy is a neutral outline with light lettering
		sb.bg_color = Color(Palette.INK, 0.45)
		sb.border_color = Color(Palette.TEXT_MID, SECONDARY_EDGE_ALPHA)
		sb.set_border_width_all(1)
		ink = Palette.TEXT_HI
	elif other and done_word != "":
		sb.bg_color = Color(Palette.TEXT_HI, BEVEL_LIGHT_A * 0.6)
		sb.border_color = Color(Palette.TEXT_MID, SECONDARY_EDGE_ALPHA)
		sb.set_border_width_all(1)
		ink = Palette.TEXT_HI
	else:
		sb.bg_color = Color(Palette.INK, 0.4)
		sb.border_color = Color(Palette.TEXT_MID, ROW_EDGE_ALPHA)
		ink = Palette.TEXT_HI if short else REFUSED
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", UiTheme.SP_XS)
	p.add_child(h)
	if short:
		h.add_child(_stat_icon(StatIcon.LOCK, UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
	elif other and done_word != "":
		h.add_child(_stat_icon(StatIcon.CHECK, UiTheme.font_px(UiTheme.CAPTION), ink))
	var t: String = BHqWhy.tr_fmt(TextDb.mark("BUY %d cr"), [cost])
	if short:
		t = BWorkshopScreen.needs_words(int(why["need"]))
	elif other:
		t = done_word if done_word != "" else BHqWhy.text(why)
	var l := BHqLook.text(t, Palette.display(), UiTheme.font_px(UiTheme.LABEL if hot else UiTheme.BODY), ink)
	l.name = "Price"
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	return p


## A refused control's look: the lettering greys (it stays pressable: the rules answer in words).
func _grey_if(b: Button, why: Dictionary) -> void:
	if not why.is_empty():
		b.add_theme_color_override("font_color", REFUSED)


## A kit stat icon (StatIcon) as a control, `px` square.
func _stat_icon(kind: StringName, px: float, col: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: StatIcon.draw(c, c.size * 0.5, px * 0.42, kind, col))
	return c


## `total` drawn stars, the first `lit` lit (lime), the rest dim.
func _stars(lit: int, total: int, px: float = STAR_PX) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(total * (px + STAR_GAP), px)
	c.draw.connect(func() -> void:
		for i in total:
			var at := Vector2(i * (px + STAR_GAP) + px * 0.5, px * 0.5)
			var pts := PackedVector2Array()
			for j in BHqLook.STAR_POINTS * 2:
				var r: float = px * 0.5 * (1.0 if j % 2 == 0 else STAR_INNER)
				pts.append(at + Vector2.from_angle(-PI * 0.5 + PI * j / BHqLook.STAR_POINTS) * r)
			c.draw_colored_polygon(pts, MAX_FOIL if i < lit else Color(Palette.TEXT_LO, 0.6)))
	return c


## A sticker's name under it, `w` px wide: centred on one line, shrunk (not under NAME_MIN_SCALE) to fit. Never
## trimmed, never wrapped.
func _tile_name(t: String, w: float, col: Color) -> Label:
	var l := BHqLook.text(t, Palette.display(), UiTheme.font_px(UiTheme.CAPTION), col, true)
	l.name = "Title"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fit_name(l, w)
	# hq_ig5: the tile grows with its grid; the name refits to the room it is given (never below the start width)
	l.resized.connect(func() -> void: _fit_name(l, maxf(w, l.size.x)))
	return l


## Sizes a tile's name: CAPTION, stepped down (to NAME_MIN_SCALE, the condensed step) until it sits on one line. Never
## wraps (round 5); at the floor a name that still does not fit widens its tile rather than wrap or clip.
func _fit_name(l: Label, w: float) -> void:
	var font: Font = Palette.display()
	var top: int = UiTheme.font_px(UiTheme.CAPTION)
	var low: int = maxi(1, int(top * NAME_MIN_SCALE))
	var px: int = top
	while px > low and font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		px -= 1
	if l.get_theme_font_size(&"font_size") != px:
		l.add_theme_font_size_override(&"font_size", px)
	l.max_lines_visible = 1


func _centred(t: String, font: Font, px: int, col: Color) -> Label:
	var l := BHqLook.text(t, font, px, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


# ------------------------------------------------------------------ head

## The answer in words (`note`) as a toast at the bottom centre over the panels (it takes no layout room); none while
## there is nothing to say.
func _build_toast() -> void:
	_note = null
	if note == "":
		return
	_note = BHqLook.text(note, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Palette.HEAT_FLAGGED if note_refused else Palette.CELL_ACID, true)
	_note.name = "Note"
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var p := PanelContainer.new()
	p.name = "Toast"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := BHqLook.box(Color(Palette.INK, 0.85), Palette.HEAT_FLAGGED if note_refused else Palette.CELL_ACID, 1.0, 4)
	sb.set_content_margin_all(UiTheme.SP_S)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(_note)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, TOAST_MARGIN)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(p)


## The screen's title as a small cut-corner tab (ink, cyan keyline) leading the /ROOT frame's head; its line is the
## tooltip (between raids: why the workshop is closed).
func _title_tab() -> PanelContainer:
	var tab := PanelContainer.new()
	tab.name = "TitleTab"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.INK
	sb.border_color = SLATE_EDGE
	sb.set_border_width_all(1)
	sb.corner_radius_top_left = TITLE_TAB_CUT
	sb.corner_radius_bottom_right = TITLE_TAB_CUT
	sb.corner_detail = 1
	sb.content_margin_left = UiTheme.SP_S
	sb.content_margin_right = UiTheme.SP_S
	tab.add_theme_stylebox_override("panel", sb)
	tab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var line: String = tr("repair it . build it out . stock the next raid")
	if not BCampaignSession.WS_SCREENS.has(gs.c.screen):
		line = tr("The workshop opens between raids, back in the city.")
	tab.tooltip_text = line
	var t := BHqLook.text(tr("HQ  //  OUR SERVER"), Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	t.name = "Title"
	tab.add_child(t)
	return tab


## A8's server room behind the panels: rack columns with LED rows, a cool light pool behind /ROOT (a shader, kept
## dark: the glass panels stay the read). Every colour a Palette token.
func _server_room() -> ColorRect:
	var r := ColorRect.new()
	r.name = "ServerRoom"
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SERVER_ROOM
	mat.set_shader_parameter("col_room", Palette.INK)
	mat.set_shader_parameter("col_rack", Palette.NET_BG_INNER.lightened(RACK_LIFT))
	mat.set_shader_parameter("col_edge", BHqLook.cyan())
	mat.set_shader_parameter("col_led_a", BHqLook.cyan())
	mat.set_shader_parameter("col_led_b", Palette.CELL_ACID)
	mat.set_shader_parameter("col_led_c", Palette.ROUTE_ELITE)
	r.material = mat
	r.resized.connect(func() -> void: mat.set_shader_parameter("px_size", r.size))
	return r


# ------------------------------------------------------------------ /root (the hero) and BUILD

## /ROOT: the platter (the first read) with the NEXT sector ringed, the integrity line under it, the REPAIR card beside.
func _build_root(col: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var sub: String = tr("corrupted in the last raid") if c.hq_hp < c.hq_max else tr("every sector intact")
	var pv := _frame(col, "ROOT", tr("/root"), PRIMARY, sub, PRIMARY, "hero", true)
	var head := pv.get_child(0) as HBoxContainer
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp)
	head.add_child(_title_tab())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.SP_S)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 0)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var stage := Control.new()
	stage.name = "PlatterStage"
	stage.custom_minimum_size = STAGE_SIZE
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(stage)
	# hq_ig5 (the /root panel's blank lower third): the disk, its tapes and its ring scale as one into the stage's room
	var disk := Control.new()
	disk.name = "Disk"
	disk.size = STAGE_SIZE
	disk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(disk)
	stage.resized.connect(func() -> void:
		var k: float = clampf(minf(stage.size.x / STAGE_SIZE.x, stage.size.y / STAGE_SIZE.y), 1.0, DISK_GROW_MAX)
		disk.scale = Vector2(k, k)
		disk.position = ((stage.size - STAGE_SIZE * k) * 0.5).floor())
	platter_slot = Control.new()
	platter_slot.name = "PlatterSlot"
	platter_slot.custom_minimum_size = PLATTER_SIZE
	platter_slot.size = PLATTER_SIZE
	platter_slot.position = (STAGE_SIZE - PLATTER_SIZE) * 0.5
	platter_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disk.add_child(platter_slot)
	_mount_platter(c.hq_hp, c.hq_max)
	_corrupt_tapes(disk)
	_next_ring(disk)
	var pl := platter_slot.get_child(0) as HqPlatter
	var readout := _centred(BHqWhy.tr_fmt(TextDb.mark("%d of %d sectors intact"), [pl.intact_count(), pl.wedge_count()]), Palette.body(),
		UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	readout.name = "IntegrityReadout"
	left.add_child(readout)
	var right := VBoxContainer.new()
	right.name = "RepairColumn"
	right.add_theme_constant_override("separation", UiTheme.SP_S)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(right)
	_repair_card(right)
	_repair_hq(right)


## A8's taped CORRUPTED strips: masking tape across the damaged arc (spread along it; the NEXT sector is not DAMAGED, so
## none sits on it), along the radius at alternating tilts. None when every sector is intact.
func _corrupt_tapes(stage: Control) -> void:
	var pl := platter_slot.get_child(0) as HqPlatter
	var n: int = pl.wedge_count()
	var dead: Array[int] = []
	for i in n:
		if pl.wedge_state(i) == HqPlatter.Wedge.DAMAGED:
			dead.append(i)
	if dead.is_empty():
		return
	var count: int = mini(CORRUPT_TAPES, ceili(dead.size() / 3.0))
	for t in count:
		var idx: int = dead[int((float(t) + 0.5) / float(count) * dead.size())]
		var deg: float = pl.look.start_deg + (float(idx) + 0.5) * 360.0 / float(maxi(1, n))
		var dir := Vector2(sin(deg_to_rad(deg)), -cos(deg_to_rad(deg)))
		var at: Vector2 = STAGE_SIZE * 0.5 + dir * PLATTER_SIZE.x * 0.5 * CORRUPT_TAPE_AT
		var tape := Control.new()
		tape.name = "CorruptTape_%d" % t
		tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tape.size = CORRUPT_TAPE
		tape.pivot_offset = CORRUPT_TAPE * 0.5
		tape.position = at - CORRUPT_TAPE * 0.5
		# along the radius (the word reads upright: kept within -90..90), tilted by turns either way
		var tilt: float = CORRUPT_TAPE_TILT * (1.0 if t % 2 == 0 else -1.0)
		tape.rotation_degrees = fposmod(deg - 90.0 + tilt + 90.0, 180.0) - 90.0
		tape.draw.connect(func() -> void:
			var r := Rect2(Vector2.ZERO, tape.size)
			var notch: float = r.size.y * 0.25
			var pts := PackedVector2Array([Vector2.ZERO, Vector2(r.size.x, 0.0), Vector2(r.size.x - notch, r.size.y * 0.5),
				Vector2(r.size.x, r.size.y), Vector2(0.0, r.size.y), Vector2(notch, r.size.y * 0.5)])
			tape.draw_colored_polygon(pts, Color(BHqLook.MANILA, TAPE_ALPHA)))
		stage.add_child(tape)
		var w := _centred(tr("CORRUPTED"), Palette.display(), UiTheme.font_px(UiTheme.CAPTION), PRIMARY)
		w.clip_text = false
		w.size = CORRUPT_TAPE
		w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tape.add_child(w)


## The grease ring and NEXT round the sector one REPAIR restores (nothing when every sector is intact).
func _next_ring(stage: Control) -> void:
	var pl := platter_slot.get_child(0) as HqPlatter
	var idx: int = pl.next_index()
	if idx < 0:
		return
	var n: int = maxi(1, pl.wedge_count())
	var deg: float = pl.look.start_deg + (float(idx) + 0.5) * 360.0 / float(n)
	var dir := Vector2(sin(deg_to_rad(deg)), -cos(deg_to_rad(deg)))
	var centre: Vector2 = STAGE_SIZE * 0.5
	var at: Vector2 = centre + dir * PLATTER_SIZE.x * 0.5 * NEXT_RING_AT
	var r: float = PLATTER_SIZE.x * NEXT_RING_R
	var ring := Control.new()
	ring.name = "NextRing"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.draw.connect(func() -> void:
		var pts := PackedVector2Array()
		for i in NEXT_RING_STEPS + 4:
			var a: float = TAU * float(i) / float(NEXT_RING_STEPS)
			var wob: float = 1.0 + NEXT_RING_WOBBLE * sin(a * 3.0 + float(idx))
			pts.append(at + Vector2(cos(a) * r * wob, sin(a) * r * 1.35 * wob).rotated(deg_to_rad(deg)))
		ring.draw_polyline(pts, Palette.TEXT_HI, NEXT_RING_PX, true))
	stage.add_child(ring)
	var nx := BHqLook.text(tr("NEXT"), Palette.hand(), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI)
	nx.name = "NextMark"
	nx.position = (at + dir * r * 1.6 - Vector2(UiTheme.font_px(UiTheme.LABEL), UiTheme.font_px(UiTheme.LABEL) * 0.6)).clamp(Vector2.ZERO, STAGE_SIZE - Vector2(48, 24))
	nx.rotation_degrees = -8.0
	stage.add_child(nx)


## The REPAIR card: the screen's one loud action, a lit pink card (filled, glowing) with the word, the wrench, what one
## REPAIR does, PATCH +N and the one solid BUY. Refused, it dims and the reason stands under its pill.
func _repair_card(row: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	var why: Dictionary = gs.ws_why("repair", "")
	var card := Button.new()
	card.name = "RepairCard"
	card.text = ""
	card.custom_minimum_size = REPAIR_SIZE
	card.set_meta("words", tr("REPAIR"))
	card.tooltip_text = tr("REPAIR")
	var lit: bool = why.is_empty() or why.has("need")
	for k in ["normal", "focus", "disabled", "hover", "pressed", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		var hot: bool = k in ["hover", "pressed", "hover_pressed", "focus"]
		sb.bg_color = (PRIMARY.lightened(0.12) if hot else PRIMARY) if lit else PRIMARY.darkened(0.55)
		sb.border_color = PRIMARY.lightened(0.45) if lit else PRIMARY
		sb.set_border_width_all(3)
		sb.corner_radius_top_left = CUT
		sb.corner_radius_bottom_right = CUT
		sb.corner_detail = 1
		sb.shadow_color = Color(PRIMARY, 0.55 if lit else 0.2)
		sb.shadow_size = GLOW_HERO + (6 if hot else 0)
		card.add_theme_stylebox_override(k, sb)
	card.pressed.connect(func() -> void: intent.emit("ws:repair"))
	buttons["ws:repair"] = card
	row.add_child(card)
	if lit:
		card.add_child(_card_light(card))
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, UiTheme.SP_S)
	card.add_child(m)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", UiTheme.SP_XS)
	m.add_child(box)
	var ink: Color = Palette.INK if lit else Palette.TEXT_MID
	box.add_child(_centred(tr("REPAIR"), Palette.display(), UiTheme.font_px(UiTheme.HEADING), ink))
	var wr := _stat_icon(StatIcon.HP, UiTheme.font_px(UiTheme.HEADING), ink)
	wr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(wr)
	var what := BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("restore %d corrupted sector of /root"), [K.lv("repairAmt")]), Palette.body(),
		UiTheme.font_px(UiTheme.CAPTION), ink, true)
	what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(what)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sp)
	box.add_child(_centred(BHqWhy.tr_fmt(TextDb.mark("PATCH +%d"), [K.lv("repairAmt")]), Palette.display(), UiTheme.font_px(UiTheme.TITLE), ink))
	var pill := _pill(K.lv("repairCost"), why, true)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(pill)
	if not why.is_empty() and not why.has("need"):
		var rs := BHqLook.text(BHqWhy.text(why), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_HI, true)
		rs.name = "RepairWhy"
		rs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(rs)
	_grey_if(card, why)


## The REPAIR card's light over its pink fill (under its words): a vertical gradient (lifted top, deep foot), an inner
## glow along the chamfered edge, a bright rim and faint scanlines. Redraws on hover (a little brighter).
func _card_light(card: Button) -> Control:
	var c := Control.new()
	c.name = "CardLight"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_entered.connect(c.queue_redraw)
	card.mouse_exited.connect(c.queue_redraw)
	c.draw.connect(func() -> void:
		var w: float = c.size.x
		var h: float = c.size.y
		var k: float = float(CUT)
		var hot: float = 0.08 if card.is_hovered() else 0.0
		var top: Color = PRIMARY.lightened(CARD_TOP_LIFT + hot)
		var foot: Color = PRIMARY.darkened(CARD_FOOT_DARK - hot)
		var shape := PackedVector2Array([Vector2(k, 0.0), Vector2(w, 0.0), Vector2(w, h - k), Vector2(w - k, h), Vector2(0.0, h), Vector2(0.0, k)])
		var cols := PackedColorArray()
		for pt in shape:
			cols.append(top.lerp(foot, pt.y / maxf(1.0, h)))
		c.draw_polygon(shape, cols)
		for i in CARD_GLOW_PX:
			var a: float = CARD_GLOW_A * (1.0 - float(i) / float(CARD_GLOW_PX))
			var d: float = float(i) + 1.5
			var ring := PackedVector2Array([Vector2(k + d * 0.4, d), Vector2(w - d, d), Vector2(w - d, h - k - d * 0.4), Vector2(w - k - d * 0.4, h - d),
				Vector2(d, h - d), Vector2(d, k + d * 0.4), Vector2(k + d * 0.4, d)])
			c.draw_polyline(ring, Color(PRIMARY.lightened(CARD_RIM_LIFT), a), 1.0, true)
		var y: float = k
		while y < h - k:
			c.draw_line(Vector2(1.0, y), Vector2(w - 1.0, y), Color(Palette.INK, CARD_SCAN_A), 1.0)
			y += CARD_SCAN_PITCH
		var rim := shape.duplicate()
		rim.append(shape[0])
		c.draw_polyline(rim, PRIMARY.lightened(CARD_RIM_LIFT), 2.0, true))
	return c


## REPAIR HQ +N (a city service): the secondary repair under the card (A7), a quiet glass tile with its outlined pill.
func _repair_hq(col: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	var why: Dictionary = gs.shop_why("hq", "")
	var word: String = BHqWhy.tr_fmt(TextDb.mark("REPAIR HQ +%d"), [K.lv("shopHq")])
	var b := _bare("shop:hq", word, Vector2(REPAIR_SIZE.x, 0))
	b.name = "Service_hq"
	b.add_theme_stylebox_override("normal", _slab(false))
	b.add_theme_stylebox_override("hover", _slab(true))
	_bevel_on(b)
	col.add_child(b)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, UiTheme.SP_XS)
	b.add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	m.add_child(v)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", UiTheme.SP_XS)
	v.add_child(h)
	h.add_child(_stat_icon(StatIcon.HOME, UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID))
	var t := BHqLook.text(word, Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	t.name = "Title"
	h.add_child(t)
	var line := BHqLook.text(tr("several sectors at once"), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true)
	line.custom_minimum_size.x = REPAIR_SIZE.x - UiTheme.SP_XS * 2
	v.add_child(line)
	var pill := _pill(K.lv("shopHqCost"), why, false)
	_price_only(pill, K.lv("shopHqCost"), why)
	v.add_child(pill)
	m.minimum_size_changed.connect(func() -> void: b.custom_minimum_size.y = m.get_combined_minimum_size().y)
	b.custom_minimum_size.y = m.get_combined_minimum_size().y
	_grey_if(b, why)
	if not why.is_empty() and not why.has("need"):
		b.tooltip_text = BHqWhy.text(why)


## A locked pill in a tight row: the lock and the price ("22 cr"); the shortfall in words is its tooltip.
func _price_only(pill: PanelContainer, cost: int, why: Dictionary) -> void:
	var pl: Label = pill.find_child("Price", true, false)
	if pl != null and why.has("need"):
		pl.text = BHqWhy.tr_fmt(TextDb.mark("%d cr"), [cost])
		pl.tooltip_text = BWorkshopScreen.needs_words(int(why["need"]))


## BUILD: INVENTORY, DEPOT and VAULT as rack bays (built / empty, now / max) with their own price pills.
func _build_partitions(col: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	var u: Dictionary = gs.c.up
	var pv := _frame(col, "BUILD", tr("BUILD"), BHqLook.MANILA, tr("partitions"), SLATE_EDGE, "b")
	(pv.get_parent() as Control).custom_minimum_size.y = BUILD_H
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.GUTTER)
	pv.add_child(row)
	_partition(row, tr("INVENTORY"), StatIcon.ARMORY, int(u["inv"]), K.lv("buyInvMax"), K.lv("buyInv"), "ws:inv", gs.ws_why("inv", ""))
	_partition(row, tr("DEPOT"), StatIcon.RACK, int(u["depot"]), K.lv("depotMax"), K.lv("buyDepot"), "ws:depot", gs.ws_why("depot", ""))
	_partition(row, tr("VAULT"), StatIcon.LOCK, int(u["vault"]), K.lv("vaultMax"), K.lv("buyVault"), "ws:vault", gs.ws_why("vault", ""))


## One partition: its icon, name and now / max, a bay per slot (built: a lit drive; empty: the recess with "+1"), the pill.
func _partition(row: HBoxContainer, word: String, kind: StringName, now: int, most: int, cost: int, move: String, why: Dictionary) -> void:
	var built: bool = now >= most
	var b := _bare(move, word, Vector2(0, 0))
	b.name = "Partition_" + word
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", UiTheme.SP_XS)
	b.add_child(box)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	head.add_child(_stat_icon(kind, UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID))
	var t := BHqLook.text(word, Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	t.name = "Title"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(BHqLook.text("%d/%d" % [now, most], Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID))
	# round 5: the bays sit sunk in a rack tray (hardware, not a flat box)
	var tray := PanelContainer.new()
	tray.name = "Tray"
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tray.add_theme_stylebox_override("panel", _well())
	box.add_child(tray)
	var bays := HBoxContainer.new()
	bays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bays.add_theme_constant_override("separation", BAY_GAP)
	tray.add_child(bays)
	for i in mini(most, BAY_MAX_DRAWN):
		bays.add_child(_bay(i < now, kind))
	var pill := _pill(cost, why if not built else {"rule": "built"}, false, tr("BUILT") if built else "")
	box.add_child(pill)
	box.resized.connect(func() -> void: b.custom_minimum_size.y = box.get_combined_minimum_size().y)
	b.custom_minimum_size.y = box.get_combined_minimum_size().y
	_grey_if(b, why if not built else {})


## A rack bay: the recess (an empty slot reads "+1", its head in shade) or a built drive (a raised slate face with its
## bevel and a small LED).
func _bay(built: bool, kind: StringName) -> Control:
	var c := Control.new()
	c.custom_minimum_size = BAY
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, c.size)
		c.draw_rect(r, Color(Palette.INK, WELL_A))
		c.draw_line(Vector2(0.0, 1.0), Vector2(r.size.x, 1.0), Color(Palette.INK, BEVEL_DARK_A), 2.0)
		c.draw_line(Vector2(0.0, r.size.y - 0.5), Vector2(r.size.x, r.size.y - 0.5), Color(Palette.TEXT_HI, BEVEL_LIGHT_A), 1.0)
		if built:
			var f: Rect2 = r.grow(-3.0)
			c.draw_rect(f, SLATE.lightened(SLAB_LIFT * 3.0))
			_bevel(c, f)
			c.draw_circle(r.end - Vector2(7, 7), 2.0, PICKED)
		else:
			StatIcon.draw(c, Vector2(c.size.x * 0.5, c.size.y * 0.38), c.size.x * 0.18, kind, Color(Palette.TEXT_LO, 0.8))
			c.draw_string(Palette.display(), Vector2(0, c.size.y - 4.0), "+1", HORIZONTAL_ALIGNMENT_CENTER, c.size.x,
				UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID))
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


# ------------------------------------------------------------------ WORKSHOP (devices + NEXT RAID) and WEAPON ORDER

func _build_workshop(col: VBoxContainer) -> void:
	var pv := _frame(col, "WORKSHOP", tr("WORKSHOP"), PLATE_YELLOW, BHqWhy.tr_fmt(TextDb.mark("+1 star . %d cr"), [gs.K.lv("buyDevStar")]),
		SLATE_EDGE, "a")
	# hq_ig5: one grid of DEVICE_COLS_MIN columns that fill the panel (round 5: NEXT RAID is its own card by the crew)
	var grid := GridContainer.new()
	grid.name = "DeviceGrid"
	grid.columns = DEVICE_COLS_MIN
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiTheme.SP_XS)
	grid.add_theme_constant_override("v_separation", UiTheme.SP_XS)
	pv.add_child(grid)
	# round 6: the full rows fill the grid; a short last row stands centred under them (no empty slot)
	var ks: Array = gs.cr.workshop_devices
	var full: int = ks.size() - ks.size() % DEVICE_COLS_MIN
	for i in full:
		_device_tile(grid, String(ks[i]))
	if full < ks.size():
		var last := HBoxContainer.new()
		last.name = "DeviceRowLast"
		last.add_theme_constant_override("separation", UiTheme.SP_XS)
		pv.add_child(last)
		var side: float = (DEVICE_COLS_MIN - (ks.size() - full)) * 0.5
		last.add_child(_side_gap(side))
		for i in range(full, ks.size()):
			_device_tile(last, String(ks[i]))
		last.add_child(_side_gap(side))


## A blank that takes `ratio` of a tile's width in a centred row.
func _side_gap(ratio: float) -> Control:
	var g := Control.new()
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.size_flags_stretch_ratio = ratio
	return g


## One device sticker: its own tint, its pictogram, the name, its stars (MAX in gold foil when starred), the price.
func _device_tile(grid: Container, k: String) -> void:
	var d: BDeviceData = gs.RK.devices.get(k)
	var nm: String = TextDb.t(d, "display_name") if d != null else k
	var why: Dictionary = gs.ws_why("dev", k)
	var done: bool = (gs.c.up["dev"] as Dictionary).has(k)
	var b := _bare("ws:dev:" + k, nm, DEVICE_TILE)
	b.name = "Device_" + k
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(b)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 1)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(box)
	var ic: Control = BHqLook.icon(gs.RK, k, true, Vector2(STICKER_ICON, STICKER_ICON), Palette.PAPER)
	var st := _sticker(DEVICE_STICKER, _device_tint(d), ic, done)
	st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(st)
	if done:
		var chip := _chip(tr("MAX"), MAX_FOIL)
		chip.position = Vector2(DEVICE_STICKER.x - 22.0, -6.0)
		st.add_child(chip)
	box.add_child(_tile_name(nm.to_upper(), DEVICE_TILE.x, Palette.TEXT_HI))
	var stars := _stars(2 if done else 1, 2)
	stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(stars)
	# round 6: the price sits on the tile's foot, so every BUY pill of a row shares one baseline
	var foot := Control.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(foot)
	if not done:
		var pill := _pill(gs.K.lv("buyDevStar"), why, false)
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pill.custom_minimum_size.y = PILL_H * 0.8
		_price_only(pill, gs.K.lv("buyDevStar"), why)
		box.add_child(pill)
	_grey_if(b, why)
	if not why.is_empty() and not done and not why.has("need"):
		b.tooltip_text = BHqWhy.text(why)


## A device's sticker tint: the content's own color (BDeviceData.color), else the HQ cyan, deepened for the sticker field.
func _device_tint(d: BDeviceData) -> Color:
	if d != null and d.color != "" and Color.html_is_valid(d.color):
		return Color(d.color).darkened(0.25)
	return BHqLook.cyan().darkened(0.45)


## NEXT RAID (round 5: its own card by the crew): only what the session holds, never an outcome. The target (the
## cell's HQ, /root), the Heat it starts at (the next unfired Heat mark, or queued once crossed) against the Heat now,
## and the weapon order waiting for its deploy (ticked); with no order waiting it says so (no invented plans).
func _build_next_raid(col: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var pv := _frame(col, "NEXTRAID", tr("NEXT RAID"), BHqLook.MANILA, BHqWhy.tr_fmt(TextDb.mark("raid %d"), [c.raids.size() + 1]),
		SLATE_EDGE, "b")
	var box := VBoxContainer.new()
	box.name = "NextRaid"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 1)
	pv.add_child(box)
	_plan_row(box, tr("TARGET"), tr("/root . our HQ"))
	var at: int = -1
	for lever in gs.cr.heat_mark_levers:
		var t: int = gs.K.lv(lever)
		if not c.fired.has(t) and (at < 0 or t < at):
			at = t
	var when: String = tr("no Heat mark left")
	if not c.raid_q.is_empty():
		when = BHqWhy.tr_fmt(TextDb.mark("queued . Heat %d now"), [c.heat])
	elif at >= 0:
		when = BHqWhy.tr_fmt(TextDb.mark("at Heat %d . %d now"), [at, c.heat])
	_plan_row(box, tr("STARTS"), when).name = "PlanHeat"
	var od: Variant = c.up.get("order")
	if od is Dictionary and not (od as Dictionary).is_empty():
		var h := _plan_row(box, tr("ORDER"), "")
		h.add_child(_stat_icon(StatIcon.CHECK, UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_HI))
		var w := BHqLook.text(_weapon_name(String(od["k"])).to_lower(), Palette.body_medium(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_HI)
		w.name = "PlanOrder"
		h.add_child(w)
		h.add_child(_stars(int(od["st"]), int(od["st"]), STAR_PX * 0.8))
	else:
		var h := _plan_row(box, tr("ORDER"), "")
		var none := BHqLook.text(tr("nothing ordered yet"), Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
		none.name = "PlanEmpty"
		h.add_child(none)


## One NEXT RAID line: the key in small display type, its value in body type (empty: the caller fills the row).
func _plan_row(box: VBoxContainer, key: String, value: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", UiTheme.SP_XS)
	box.add_child(h)
	var k := BHqLook.text(key, Palette.display(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
	k.custom_minimum_size.x = PLAN_KEY_W
	h.add_child(k)
	if value != "":
		var v := BHqLook.text(value, Palette.body_medium(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_HI)
		v.name = "Value"
		h.add_child(v)
	return h


## The weapon order (delivered at the next raid): weapon stickers by class, the star stepper, the picked weapon, ORDER.
func _build_order(col: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	var pv := _frame(col, "ORDER", tr("Weapon order"), PLATE_YELLOW, tr("arrives next raid"), SLATE_EDGE, "a", true)
	var od: Variant = gs.c.up.get("order")
	var waiting: bool = od is Dictionary and not (od as Dictionary).is_empty()
	var keys: Array = _orderable()
	if order_key == "" and waiting and keys.has(String(od["k"])):
		order_key = String(od["k"])
		order_st = int(od["st"])
	if order_key == "" or not keys.has(order_key):
		order_key = String(keys[0]) if not keys.is_empty() else ""
	var per: int = ORDER_COLS * ORDER_ROWS
	var pages: int = maxi(1, ceili(keys.size() / float(per)))
	if order_page < 0:
		order_page = maxi(0, keys.find(order_key)) / per
	order_page = clampi(order_page, 0, pages - 1)
	_page_arrows(pv.get_child(0) as HBoxContainer, pages)
	var chips := GridContainer.new()
	chips.name = "OrderChips"
	chips.columns = ORDER_COLS
	chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips.add_theme_constant_override("h_separation", UiTheme.SP_XS)
	chips.add_theme_constant_override("v_separation", UiTheme.SP_S)
	# round 6: the frame's spare height splits above and below the two rows (never a gap between them)
	var lead := Control.new()
	lead.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(lead)
	pv.add_child(chips)
	for i in range(order_page * per, mini(keys.size(), (order_page + 1) * per)):
		chips.add_child(_weapon_chip(String(keys[i])))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(fill)
	order_star = SpinBox.new()
	order_star.min_value = 1
	order_star.max_value = maxi(1, K.lv("orderStarMax"))
	order_st = clampi(order_st, 1, int(order_star.max_value))
	order_star.value = order_st
	# round 6: the footer is one bar in a slab: the picked weapon, the STAR stepper, the ORDER price, centred on one line
	var bar := PanelContainer.new()
	bar.name = "OrderBar"
	var bsb := _slab(false)
	bsb.content_margin_left = UiTheme.SP_XS
	bsb.content_margin_right = UiTheme.SP_XS
	bar.add_theme_stylebox_override("panel", bsb)
	pv.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiTheme.SP_XS)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	bar.add_child(row)
	var mv: String = order_move()
	var ow: Dictionary = gs.ws_why("order", mv.trim_prefix("ws:order:"))
	var waiting_rule: bool = ow.get("rule", "") == "order_waiting"
	# hq_ig5: while an order waits, the state chip stands alone (NEXT RAID names the weapon)
	if order_key != "" and not waiting_rule:
		var plate := _chip(_weapon_name(order_key).to_upper(), Palette.TEXT_HI, UiTheme.CAPTION)
		plate.name = "OrderPick"
		plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(plate)
	var sl := BHqLook.text(tr("STAR"), Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(sl)
	var stepper := ValueStepper.new(order_star, "OrderStar")
	row.add_child(stepper)
	stepper.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	order_star.value_changed.connect(func(v: float) -> void:
		order_st = int(v)
		refresh())
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sp)
	var ob := _bare("", tr("ORDER"), Vector2(0, 0))
	ob.name = "OrderTile"
	ob.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ob.pressed.connect(func() -> void: intent.emit(mv))
	buttons["ws:order"] = ob
	row.add_child(ob)
	var oh := HBoxContainer.new()
	oh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oh.add_theme_constant_override("separation", UiTheme.SP_XS)
	ob.add_child(oh)
	var pill := _pill(gs.ws_order_cost(order_st), ow, false, tr("ORDERED  .  arrives next raid") if waiting_rule else "")
	if waiting_rule:
		# hq_ig5 (a tiny WAITING undersold the order): the state at body size, ticked
		pill.name = "OrderedChip"
		var wl: Label = pill.find_child("Price", true, false)
		if wl != null:
			wl.add_theme_font_override(&"font", Palette.body_medium())
			wl.add_theme_font_size_override(&"font_size", UiTheme.font_px(UiTheme.BODY))
	var pl: Label = pill.find_child("Price", true, false)
	if pl != null and ow.is_empty():
		pl.text = BHqWhy.tr_fmt(TextDb.mark("ORDER %d cr"), [gs.ws_order_cost(order_st)])
	oh.add_child(pill)
	ob.custom_minimum_size = oh.get_combined_minimum_size()
	oh.resized.connect(func() -> void: ob.custom_minimum_size = oh.get_combined_minimum_size())
	_grey_if(ob, ow)
	if not ow.is_empty() and not ow.has("need"):
		ob.tooltip_text = BHqWhy.text(ow)


## WEAPON ORDER's paging in its head (right): <, the page (n / N), >. An arrow at an end greys and does nothing.
func _page_arrows(head: HBoxContainer, pages: int) -> void:
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp)
	head.add_child(_page_arrow("OrderPrev", "<", -1, order_page > 0))
	var n := BHqLook.text("%d / %d" % [order_page + 1, pages], Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	n.name = "OrderPage"
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(n)
	head.add_child(_page_arrow("OrderNext", ">", 1, order_page < pages - 1))


func _page_arrow(nm: String, glyph: String, step: int, live: bool) -> Button:
	var b := Button.new()
	b.name = nm
	b.text = glyph
	b.custom_minimum_size = PAGE_ARROW
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_ALL
	var edge: Color = Color(Palette.TEXT_MID, SECONDARY_EDGE_ALPHA) if live else Color(Palette.TEXT_LO, ROW_EDGE_ALPHA)
	b.add_theme_stylebox_override("normal", BHqLook.box(Color(Palette.INK, 0.4), edge, 1.0, 4))
	b.add_theme_stylebox_override("hover", BHqLook.box(SLATE.lightened(SLAB_HOT), Palette.TEXT_HI if live else edge, 1.0, 4))
	b.add_theme_stylebox_override("pressed", BHqLook.box(SLATE.lightened(SLAB_HOT), Palette.TEXT_HI if live else edge, 1.0, 4))
	b.add_theme_font_override("font", Palette.display())
	b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.BODY))
	b.add_theme_color_override("font_color", Palette.TEXT_HI if live else REFUSED)
	b.tooltip_text = tr("previous page") if step < 0 else tr("next page")
	b.pressed.connect(func() -> void:
		if live:
			order_page += step
			refresh())
	return b


## One weapon sticker of the order picker: tinted by its class, its pictogram, the name, PICKED on the picked one.
func _weapon_chip(k: String) -> Button:
	var b := _bare("", _weapon_name(k), WEAPON_TILE)
	b.name = "OrderWeapon_" + k
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var on: bool = k == order_key
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(box)
	# room above the sticker for the PICKED chip that stands on its edge (inside the tile: never clipped)
	var head := Control.new()
	head.custom_minimum_size.y = TILE_HEAD
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	var ic: Control = BHqLook.icon(gs.RK, k, false, Vector2(STICKER_ICON, STICKER_ICON), Palette.PAPER)
	var st := _sticker(WEAPON_STICKER, _weapon_tint(k), ic, false, on)
	st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(st)
	if on:
		var chip := _chip(tr("PICKED"), PICKED)
		chip.name = "PickedChip"
		chip.position = Vector2(WEAPON_STICKER.x - 38.0, -TILE_HEAD)
		st.add_child(chip)
	box.add_child(_tile_name(_weapon_name(k).to_upper(), WEAPON_TILE.x, PICKED if on else Palette.TEXT_HI))
	b.pressed.connect(func() -> void:
		order_key = k
		refresh())
	return b


## A weapon's sticker tint: the class it leans to (BWeaponData.starter_bias_classes), else the HQ cyan.
func _weapon_tint(k: String) -> Color:
	var w: BWeaponData = gs.RK.weapons.get(k)
	if w != null and not w.starter_bias_classes.is_empty():
		return BHqLook.class_color(String(w.starter_bias_classes[0])).darkened(0.25)
	return BHqLook.cyan().darkened(0.45)


## The order move of the picked weapon and star ("ws:order:KEY:STAR").
func order_move() -> String:
	if order_key == "":
		return "ws:order:"
	return "ws:order:%s:%d" % [order_key, order_st]


## The weapon keys the workshop can order now, in the order the pages show them: the weapons the picked operative's
## class leans to first (the class's starter bias: campaign rules' starter_weapon_bias, the weapon's
## starter_bias_classes), then the rest; each group sorted by id.
func orderable_keys() -> Array:
	return _orderable()


func _orderable() -> Array:
	var sel: BOperativeState = _selected_op()
	var lean: Array = gs.cr.starter_weapon_bias.get(sel.cls, []) if sel != null else []
	var first: Array = []
	var rest: Array = []
	for k in gs.RK.weapons:
		if not gs.orderable(String(k)):
			continue
		var w: BWeaponData = gs.RK.weapons[k]
		var carries: bool = lean.has(String(k)) or (sel != null and w.starter_bias_classes.has(sel.cls))
		(first if carries else rest).append(String(k))
	IdSort.sort_ids(first)
	IdSort.sort_ids(rest)
	return first + rest


## The operative the crew column shows picked (the first one when none is picked), or null with no crew.
func _selected_op() -> BOperativeState:
	for o in gs.c.crew:
		if o.id == picked_op:
			return o
	return gs.c.crew[0] if not gs.c.crew.is_empty() else null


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


# ------------------------------------------------------------------ CITY SERVICES and CREW

## The city services as rows (the map sells nothing; these live on the HQ): DEFLECT HEAT, SAFETY NET (REPAIR HQ +N sits
## under the REPAIR card, the secondary repair).
func _build_services(col: VBoxContainer) -> void:
	var K: TakeoverContent = gs.K
	var pv := _frame(col, "SERVICES", tr("City services"), BHqLook.MANILA, "", SLATE_EDGE, "b")
	_service(pv, tr("DEFLECT HEAT"), BHqWhy.tr_fmt(TextDb.mark("Heat -%d"), [K.lv("shopHeatDown")]), StatIcon.COOLING, K.lv("shopHeat"),
		"shop:heat", gs.shop_why("heat", ""))
	var net_why: Dictionary = gs.shop_why("net", "")
	_service(pv, tr("SAFETY NET"), tr("restored") if gs.c.safety_net else tr("restore the net"), StatIcon.ICE, K.lv("shopNet"), "shop:net", net_why,
		tr("READY") if gs.c.safety_net else "")


## One service row: the ringed icon, the name and its line, the price pill (or READY).
func _service(pv: VBoxContainer, word: String, line: String, kind: StringName, cost: int, move: String, why: Dictionary, done_word: String = "",
		row_h: float = SVC_ROW_H) -> Button:
	var b := _bare(move, word, Vector2(0, row_h))
	b.name = "Service_" + move.trim_prefix("shop:")
	b.add_theme_stylebox_override("normal", _slab(false))
	b.add_theme_stylebox_override("hover", _slab(true))
	_bevel_on(b)
	pv.add_child(b)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, UiTheme.SP_S)
	b.add_child(m)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", UiTheme.SP_S)
	m.add_child(h)
	var rs: float = minf(SVC_RING, row_h - UiTheme.SP_XS)
	var ring := Control.new()
	ring.custom_minimum_size = Vector2(rs, rs)
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func() -> void:
		var cc: Vector2 = ring.size * 0.5
		ring.draw_circle(cc, rs * 0.48, Color(Palette.INK, WELL_A))
		ring.draw_arc(cc, rs * 0.48, 0.0, TAU, 32, Color(Palette.TEXT_MID, SECONDARY_EDGE_ALPHA), 1.5, true)
		StatIcon.draw(ring, cc, rs * 0.24, kind, Palette.TEXT_HI))
	h.add_child(ring)
	var tv := VBoxContainer.new()
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 0)
	h.add_child(tv)
	var t := BHqLook.text(word, Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	t.name = "Title"
	t.clip_text = true
	tv.add_child(t)
	var ln := BHqLook.text(line, Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID)
	ln.name = "Line"
	ln.clip_text = true
	tv.add_child(ln)
	var pill := _pill(cost, why, false, done_word)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_price_only(pill, cost, why)
	h.add_child(pill)
	_grey_if(b, why)
	if not why.is_empty() and not why.has("need"):
		b.tooltip_text = BHqWhy.text(why)
	return b


## CREW: the operatives as polaroids (the picked one lifted under the orange tape), their class / trait and state, the
## loadout chips, the picked file's own buys (the slot, restation, a talent pick), the RECRUIT / STASH / TALENTS doors.
func _build_crew(col: VBoxContainer) -> void:
	var c: BCampaignState = gs.c
	var pv := _frame(col, "CREW", tr("Crew"), PLATE_YELLOW, tr("click to open"), SLATE_EDGE, "a", true)
	var sc := _scroll()
	pv.add_child(sc)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", UiTheme.SP_XS)
	sc.add_child(inner)
	# the picked polaroid's tape stands above its card: room for it inside the scroll
	var tape_room := Control.new()
	tape_room.custom_minimum_size.y = TAPE_SIZE.y * 0.6
	tape_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(tape_room)
	if c.crew.is_empty():
		inner.add_child(BHqLook.text(tr("No operatives yet."), Palette.body(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID))
	var sel: BOperativeState = _selected_op()
	var grid := GridContainer.new()
	grid.columns = 2
	# round 6: room for the tilt and lift between prints (they never overlap)
	grid.add_theme_constant_override("h_separation", UiTheme.SP_M)
	grid.add_theme_constant_override("v_separation", UiTheme.SP_M)
	inner.add_child(grid)
	for o in c.crew:
		grid.add_child(_polaroid(o, o == sel))
	if sel != null:
		_build_restation(inner, sel)
		_build_talents(inner, sel)
		_slot_row(pv, sel)
	var doors := HBoxContainer.new()
	doors.add_theme_constant_override("separation", UiTheme.SP_XS)
	pv.add_child(doors)
	for d in [[tr("RECRUIT"), BWorkshopScreen.TAB_RECRUIT, StatIcon.PLUS, Palette.ROUTE_ELITE, ""],
			[tr("STASH"), BWorkshopScreen.TAB_WEAPONS, StatIcon.ARMORY, BHqLook.cyan(), "S"],
			[tr("TALENTS"), BWorkshopScreen.TAB_TALENTS, StatIcon.RANK, Palette.NEON_VIOLET, "T"]]:
		doors.add_child(_door(String(d[0]), String(d[1]), d[2], d[3], String(d[4])))


## One door sticker: its tinted sticker with the icon, the word under it, the key in a box.
func _door(word: String, tab: String, kind: StringName, tint: Color, key: String) -> Button:
	var b := _bare("", word, DOOR_TILE)
	b.name = "Door_" + word.to_upper()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void: tab_requested.emit(tab))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(v)
	var st := _sticker(DOOR_STICKER, tint.darkened(0.2), _stat_icon(kind, DOOR_ICON, Palette.PAPER))
	st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(st)
	var w := word if key == "" else "%s [%s]" % [word, key]
	v.add_child(_centred(w, Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI))
	return b


## An operative's polaroid (a button that opens the file): the white print with the bust (PortraitFeed with the round 39
## finish: rim light, class haze, scan lines), the callsign and level, the station chip (the real station), the class
## badge; the picked one lifted and tilted under the orange SELECTED tape with an orange glow. Under it: class . trait
## and the state.
func _polaroid(o: BOperativeState, picked: bool) -> Control:
	var c: BCampaignState = gs.c
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 0)
	# round 5: the print sits in a plain mount so its tilt and lift hold (a container resets rotation and scale)
	var mount := Control.new()
	mount.name = "Mount"
	mount.custom_minimum_size = POLAROID
	mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(mount)
	var b := _bare("", o.cs, POLAROID)
	b.name = "Crew_%d" % o.id
	b.size = POLAROID
	b.pivot_offset = POLAROID * 0.5
	b.rotation_degrees = PICKED_TILT if picked else REST_TILT
	if picked:
		b.scale = Vector2.ONE * PICKED_LIFT
	b.tooltip_text = crew_file_text(o)
	var oid: int = o.id
	b.pressed.connect(func() -> void:
		picked_op = oid
		refresh())
	mount.add_child(b)
	var card := Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.draw.connect(func() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.STICKER_DIE_CUT
		sb.set_corner_radius_all(2)
		sb.shadow_color = Color(SELECTED, 0.6) if picked else Color(Palette.INK, 0.6)
		sb.shadow_size = GLOW_HERO if picked else 4
		card.draw_style_box(sb, Rect2(Vector2.ZERO, card.size)))
	b.add_child(card)
	var photo := Control.new()
	photo.name = "Photo"
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.clip_contents = true
	photo.position = Vector2(POLAROID_PAD, POLAROID_PAD)
	photo.size = POLAROID_PHOTO
	b.add_child(photo)
	var set_id: StringName = BHqLook.CLASS_BUST.get(o.cls.to_upper(), &"")
	if set_id != &"" and PortraitBust.has_class(set_id):
		var feed := PortraitFeed.new(set_id, StringName(o.cs), o.cs, PortraitFeed.Mode.IDLE)
		feed.name = "Feed"
		feed.chrome = false
		feed.size = POLAROID_PHOTO * 1.35
		feed.position = Vector2((POLAROID_PHOTO.x - feed.size.x) * 0.5, POLAROID_PHOTO.y - feed.size.y * 0.92)
		feed.set_finish(PORTRAIT_RIM, PORTRAIT_HAZE)
		photo.add_child(feed)
	else:
		photo.add_child(BHqLook.bust(o.cls, o.cs, POLAROID_PHOTO))
	var station: String = String(c.station_of(o.id))
	var at := _chip(BHqWhy.tr_fmt(TextDb.mark("AT %s"), [station.to_upper()]), Palette.PAPER)
	at.name = "Station"
	at.position = Vector2(POLAROID_PHOTO.x - 50.0, POLAROID_PHOTO.y - 14.0)
	b.add_child(at)
	var badge := Control.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(POLAROID.x - BADGE_R * 1.6, POLAROID_PAD + BADGE_R * 0.4)
	badge.size = Vector2(BADGE_R, BADGE_R) * 2.0
	var tint: Color = BHqLook.class_color(o.cls)
	badge.draw.connect(func() -> void:
		var pts := PackedVector2Array()
		for i in 7:
			pts.append(Vector2(BADGE_R, BADGE_R) + Vector2.from_angle(PI / 6.0 + TAU * i / 6.0) * BADGE_R)
		badge.draw_colored_polygon(pts, Palette.STICKER_DIE_CUT)
		var inner := PackedVector2Array()
		for i in 7:
			inner.append(Vector2(BADGE_R, BADGE_R) + Vector2.from_angle(PI / 6.0 + TAU * i / 6.0) * (BADGE_R - 3.0))
		badge.draw_colored_polygon(inner, tint)
		StatIcon.draw(badge, Vector2(BADGE_R, BADGE_R), BADGE_R * 0.45, StatIcon.OPERATIVE, Palette.PAPER))
	b.add_child(badge)
	var name_row := HBoxContainer.new()
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.position = Vector2(POLAROID_PAD, POLAROID_PAD + POLAROID_PHOTO.y + 2.0)
	name_row.size = Vector2(POLAROID_PHOTO.x, POLAROID_NAME_H)
	b.add_child(name_row)
	var nm := BHqLook.text(o.cs.to_upper(), Palette.display(), UiTheme.font_px(UiTheme.TITLE), Palette.INK)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	name_row.add_child(nm)
	var lv := BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("LV%d"), [o.lv]), Palette.display(), UiTheme.font_px(UiTheme.BODY), Palette.INK)
	lv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(lv)
	var tape := ColorRect.new()
	tape.name = "SelectedTape" if picked else "Tape"
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tape.color = Color(SELECTED, 0.92) if picked else Color(BHqLook.MANILA, TAPE_ALPHA * 0.8)
	tape.size = TAPE_SIZE if picked else TAPE_SIZE * Vector2(0.6, 0.8)
	tape.position = Vector2((POLAROID.x - tape.size.x) * 0.5, -tape.size.y * 0.5)
	tape.rotation_degrees = 2.0 if picked else -4.0
	b.add_child(tape)
	if picked:
		var tl := _centred(tr("SELECTED"), Palette.display(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK)
		tl.size = TAPE_SIZE
		tape.add_child(tl)
	var trait_word: String = _talent_name(o.traits[0]) if not o.traits.is_empty() else ""
	var cls_line: String = _class_name(o.cls).to_upper() + ((" . " + trait_word.to_upper()) if trait_word != "" else "")
	# round 6: the class . trait line is printed on the card (inside its edge), fitted onto one line
	# (fitted once to the photo's width: a free label grows to its text, so it never refits to its own size)
	var cl := BHqLook.text(cls_line, Palette.display(), UiTheme.font_px(UiTheme.CAPTION), Palette.INK)
	cl.name = "Role"
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.autowrap_mode = TextServer.AUTOWRAP_OFF
	cl.clip_text = true
	_fit_name(cl, POLAROID_PHOTO.x)
	cl.position = Vector2(POLAROID_PAD, POLAROID_PAD + POLAROID_PHOTO.y + 2.0 + POLAROID_NAME_H)
	cl.size = Vector2(POLAROID_PHOTO.x, POLAROID_ROLE_H)
	b.add_child(cl)
	holder.add_child(_loadout(o))
	return holder


## The loadout chips under a polaroid: each weapon the operative carries (its sticker, its stars).
func _loadout(o: BOperativeState) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.custom_minimum_size.x = POLAROID.x
	f.add_theme_constant_override("h_separation", 2)
	f.add_theme_constant_override("v_separation", 2)
	var ws: Array = []
	for k in o.starters:
		ws.append([String(k), 1])
	for kp in o.keep:
		ws.append([String(kp["k"]), int(kp.get("st", 1))])
	for w in ws:
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_constant_override("separation", 1)
		h.tooltip_text = _weapon_name(String(w[0]))
		var ic: Control = BHqLook.icon(gs.RK, String(w[0]), false, Vector2(LOADOUT_CHIP.y - 6.0, LOADOUT_CHIP.y - 6.0), Palette.PAPER)
		h.add_child(_sticker(Vector2(LOADOUT_CHIP.y + 4.0, LOADOUT_CHIP.y), _weapon_tint(String(w[0])), ic))
		h.add_child(_stars(int(w[1]), int(w[1]), STAR_PX * 0.8))
		f.add_child(h)
	return f


## The picked operative's weapon slot as one row of the crew frame: the slot, whose it is and how many are bought, the
## price pill (locked: the lock and the price; the shortfall is its tooltip).
func _slot_row(pv: VBoxContainer, o: BOperativeState) -> void:
	var slots: int = int((gs.c.up["slots"] as Dictionary).get(o.id, 0))
	var b := _service(pv, tr("WEAPON SLOT +1"), BHqWhy.tr_fmt(TextDb.mark("for %s . %d bought"), [o.cs.to_upper(), slots]), StatIcon.SLOTS,
		gs.ws_slot_cost(), "ws:slot:%d" % o.id, gs.ws_why("slot", str(o.id)), "", SLOT_ROW_H)
	b.name = "SlotBuy"
	b.set_meta("words", BHqWhy.tr_fmt(TextDb.mark("WEAPON SLOT +1  (bought %d)"), [slots]))


## The crew file in words (the polaroid's tooltip): callsign, level, class, traits, talents, weapons.
func crew_file_text(o: BOperativeState) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("%s  %s" % [o.cs.to_upper(), BHqWhy.tr_fmt(TextDb.mark("LV%d"), [o.lv])])
	lines.append(_class_name(o.cls).to_upper())
	var tr_words: PackedStringArray = PackedStringArray()
	for k in o.traits:
		tr_words.append(_talent_name(String(k)))
	var tal_words: PackedStringArray = PackedStringArray()
	for k in o.tal:
		tal_words.append(_talent_name(String(k)))
	var ws: PackedStringArray = PackedStringArray()
	for k in o.starters:
		ws.append(_weapon_name(String(k)))
	for kp in o.keep:
		ws.append("%s %s" % [_weapon_name(String(kp["k"])), BHqLook.stars(int(kp.get("st", 1)))])
	var none: String = tr("none")
	lines.append(BHqWhy.tr_fmt(TextDb.mark("Traits: %s"), [", ".join(tr_words) if not tr_words.is_empty() else none]))
	lines.append(BHqWhy.tr_fmt(TextDb.mark("Talents: %s"), [", ".join(tal_words) if not tal_words.is_empty() else none]))
	lines.append(BHqWhy.tr_fmt(TextDb.mark("Weapons: %s"), [", ".join(ws) if not ws.is_empty() else none]))
	return "\n".join(lines)


func _build_talents(col: VBoxContainer, o: BOperativeState) -> void:
	if o.offers.is_empty():
		return
	var first: Array = o.offers[0]
	if gs.c.screen != BCampaignState.SCREEN_AFTER:
		col.add_child(BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("%d talent offers wait for the next raid's aftermath."), [o.offers.size()]),
			Palette.body(), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true))
		return
	col.add_child(BHqLook.text(tr("Pick a talent:"), Palette.display(), UiTheme.font_px(UiTheme.BODY), PICKED))
	for i in first.size():
		var x: Dictionary = first[i]
		col.add_child(_row_button(_talent_name(String(x["k"])), "talent:%d@%d" % [o.id, i]))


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
				col.add_child(BHqLook.text(BHqWhy.tr_fmt(TextDb.mark("RESTATION %s"), [o.cs]), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), PICKED))
			col.add_child(_row_button(BHqWhy.tr_fmt(TextDb.mark("TO %s (%s)"), [String(d), price]), "station:%d@%s:%s" % [o.id, String(d), pay]))


## A plain row button of the crew file (restation, a talent pick) in the frame's glass.
func _row_button(words: String, move: String) -> Button:
	var b := Button.new()
	b.text = words
	b.set_meta("words", words)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.add_theme_stylebox_override("normal", _slab(false))
	b.add_theme_stylebox_override("hover", _slab(true))
	_bevel_on(b)
	b.add_theme_font_override("font", Palette.display())
	b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	b.pressed.connect(func() -> void: intent.emit(move))
	buttons[move] = b
	return b


func _move_words(move: String) -> String:
	var b: Button = buttons.get(move)
	if b == null:
		return move
	return String(b.get_meta("words")) if b.has_meta("words") else b.text
