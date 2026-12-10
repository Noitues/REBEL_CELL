extends BView
## Campaign map (S8a, placeholder overlays on art's 3D city): the site grid (chains by tier, our HQ left, the Corp
## HQ right) with states, claims and the operatives stationed there; the crew list (pick a runner); Heat with its
## raid marks and HQ integrity; launch, restation, the advance stickers, the doors and the map shop. Intents:
## `site:ID@OP`, `station:OP@SITE:cr`, `advance:yes|no`. The map sells nothing (HQ2: the shop moves are on the HQ screen). Art seam: `SiteLayer` (the overlay
## drawn over `CityBackdrop`), `AdvanceLayer` (the STAY / GO stickers).
## RC1b city mode (designer 2026-11-16, "Real city lots"): `CityBackdrop` is the campaign's own 3D city (a CityView3D,
## its picture `CityBackdropPicture`) under an iso camera fitted to every station; each site is drawn on its real
## building (`g.city.site_place(id)`: the footprint outlined, the label box beside it), the links between stations as
## the real street walks between their doors, and while a raid is called (`rctx.route`) its whole route
## (`g.city.route_polyline(path)`) as a line on the city. Golden mode (no city): the site grid as a diagram.

## SC1 (B-107): the doors of the map page (CREW / MARKET / DEFENSE) open the HQ screens over the map; recruit, the city
## armory, the city merges and talents live on those screens (BRecruitScreen, BWeaponsScreen, BTalentsScreen), the HQ
## upgrades behind DEFENSE (BHqScreen). After a won netrun the advance choice is two stickers on the map: STAY over the
## operative's station, GO over the site just taken (keys S / G); GO alone is left out when the rules would refuse it.

## The player asked for the HQ upgrades (the DEFENSE door; BGame opens BHqScreen over the map; not a move).
signal hq_requested
## The player asked for an HQ workshop screen (BWorkshopScreen.TAB_*; the CREW / MARKET doors).
signal workshop_requested(tab: String)

const CELL := Vector2(150, 74)
const GAP := Vector2(46, 26)
## City mode: a site's label box (px), and the frame's padding round the stations (px).
const CITY_CELL := Vector2(96, 42)
const CITY_PAD := 24.0
## City mode: the label box stands this far (px) above its building's center.
const LABEL_LIFT := 34.0
## Size of the view before it has one (the body under the top bar at 1280 x 720).
const REF_SIZE := Vector2(1280, 680)
## SC1b (A-152): the site panel's size at the foot.
const ADVANCE_PANEL_W := 400.0
## A-157: the gap (px) between the STAY tag and its station's box (STAY stands beside the box, clear of the END ring).
const STAY_GAP := 14.0
## Critic r1 (city 3): STAY / GO are die-cut stickers (BAdvanceSticker) at this tilt, a tail from each to its site's
## beacon (tip clear of it by the rim), and the wax arrow STAY > GO with its head and ring.
const STAY_TILT := -3.0
const GO_TILT := 3.0
const TAIL_RIM := 2.0
const ARROW_BEND := 0.22
const ARROW_HEAD := 12.0
const ARROW_POINTS := 12
const ARROW_RING_GAP := 6.0
## The advance layer's dispatch line and key chip: their lift over the dock (px).
const ADVANCE_LINE_LIFT := 30.0
const ADVANCE_KEYS_W := 170.0
## The SitePanel's spot scan: the step (px) up each side's column.
const ADVANCE_PANEL_STEP := 40.0
## Critic r2 (city_03): the half width (px) of the band along the STAY > GO arrow that the beacon chips keep clear of.
const ARROW_BAND_HALF := 10.0

## The operative picked in the crew list (a view selection, not game state).
var sel_op: int = -1
var hover_site: String = ""
## The map camera of the last layout (null in golden mode; art seam).
var cam: CityIsoCamera = null
var _sites: Control = null
## SC4d HUD pieces (separate, movable controls; `_place_hud` stands them): the top bar, the dock and its tabs, crew cards and
## dispatch block, the raid banner and order, the hover card.
var _top: Control = null
var _dock: PanelContainer = null
var _tabs: VBoxContainer = null
var _cards: HBoxContainer = null
var _dispatch: VBoxContainer = null
## PTC1 CY4: the grease pen hover mark (loop, "Jack in", arrow) on the site layer; its own set, so an unhover wipes only it.
var _hover_pen: PencilSet = null
## PTC1 CY2: the runner's deck (the "Slap Stack" dog-ear on the crew choice) is open over the map; its page.
var stack_open: bool = false
var _stack_page: int = 0
var _stack_tab: ClosedNotebook = null
var _stack_sheet: StickerSheet = null
## PNA1 NB5 / NB6: the ROSTER notebook is open over the map (the crew's photos, one operative's spread), and the one it shows.
var roster_open: bool = false
var _roster_op: int = -1
var _roster: BRosterBook = null
## PNC1 (2.4): the stage that opened the ROSTER book from its closed cover (null when it was built open, e.g. a jump start).
var _roster_stage: NotebookStage = null
var _roster_anim: bool = false
var _banner: PanelContainer = null
var _order: PanelContainer = null
var _hover_card: PanelContainer = null
## The site last hovered: the dispatch line and JACK IN follow it (a view selection, not game state).
var focus_site: String = ""
var _rects: Dictionary = {}
## City mode: site id ("_home" = our HQ) -> footprint outline (px, SiteLayer-local); link and route lines (px).
var _feet: Dictionary = {}
var _links: Array[PackedVector2Array] = []
var _route_px: PackedVector2Array = PackedVector2Array()
## Art lane B (B-106): the called raid's stop rings in screen space, [{role, parts: Array[PackedVector2Array]}].
var _stop_px: Array[Dictionary] = []
var _city: CityView3D = null
var _tex: TextureRect = null
var _grounded: bool = false
## Art lane B (B-106): the marks as 3D light in the city (CityMapMarks; null in golden mode or with zr_mm_on off).
var marks3d: CityMapMarks = null
## Critic r1 city / C3: site id -> its building's ground point (SiteLayer px), the beacons as drawn ([{id, g, state, tier,
## home, corp, hot, words, pips}], id order), each beacon's chip rect, and the called raid's stop marks on the map (the
## raid look's RaidStopMarksLayer: dotted route, rings, chips); the wax of the advance choice.
var _anchors: Dictionary = {}
var _beacons: Array[Dictionary] = []
var _chip_rects: Dictionary = {}
var stop_marks: RaidStopMarksLayer = null
var _pencil: PencilSet = null
## The city picture's grade (C3: off-graph grade-down, local light round the sites).
var _grade: ShaderMaterial = null
## C3: site id -> the kind pictogram over its lit beacon (the kit's GlyphIcon).
var _glyphs: Dictionary = {}
## Critic r1 (city 03): rects (SiteLayer px) the beacon chips keep clear of: the advance choice's SitePanel and stickers.
var _chip_block: Array[Rect2] = []
## Critic r2 (city_03): the STAY > GO wax arrow's band as boxes along its curve (SiteLayer px), blocked for the chips.
var _arrow_band: Array[Rect2] = []


func _ready() -> void:
	resized.connect(_place)


## The seed of the city the map is drawn on: the campaign's own (`gs.c.city_seed`), the running default in golden mode.
func city_seed() -> int:
	return gs.c.city_seed if gs != null and gs.c.city_seed != 0 else CityPlan.current_seed()


## The map's city on the campaign's own city seed: made on the first rebuild, made again when the campaign changes
## cities (golden mode draws no city).
func _ensure_city() -> void:
	if not CityView3D.can_render() or gs.city == null:
		return
	var want: int = city_seed()
	if _city != null and _city.city_seed == want:
		return
	if _city != null:
		bury(_city)
		bury(_tex)
	_grounded = false
	_city = CityView3D.new()
	_city.name = "CityBackdrop"
	_city.city_seed = want
	_city.detail_rect = detail_rect_of(gs)  # PERF2: dressed only around the site network
	_city.merge_chunks = CityView3D.CONFIG.map_merge_chunks  # PERF2: the map's draw calls
	_city.neon_async = true  # PERF2: the map's neon plans on a worker
	_city.staged_build = true  # PERF3: the city's arrival a few steps a frame
	_city.size = Vector2i(_vs())
	add_child(_city)
	var net: Node3D = _city.layer(&"network")
	if net != null:
		net.visible = false
	_motion = CityViewMotion.make(_city)
	_city.add_child(_motion)
	marks3d = null
	if CityView3D.CONFIG.zr_mm_on:
		marks3d = CityMapMarks.new()  # art lane B (B-106)
		_city.add_child(marks3d)
	_tex = TextureRect.new()
	_tex.name = "CityBackdropPicture"
	_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.modulate = Palette.TEXT_MID
	_tex.texture = _city.get_texture()
	add_child(_tex)
	move_child(_tex, 0)
	_city.model_ready.connect(_place)


func _process(_d: float) -> void:
	# The city's ground lands a little after the view opens: re-seat the camera and the sites once on it.
	if _city != null and not _grounded and _city.model != null:
		_grounded = true
		_place()


func _vs() -> Vector2:
	return size if size.x > 2.0 and size.y > 2.0 else REF_SIZE


## True when the map's city is drawn and its chunks are placed (headless or golden mode: always).
func city_built() -> bool:
	if _city == null:
		return true
	# PERF5f: a drawn map's motion layers (traffic, sky) arrive a step a frame after its chunks: built once they are in
	var layers_due: bool = CityView3D.can_render() and _city.staged_build and _motion != null and is_instance_valid(_motion) and _motion.layers == null
	return _city.built() and not layers_due

## PERF6: the jack-in holds the map's remaining chunk builds (the map is hidden right after; they go on when it returns).
func hold_city_build(on: bool) -> void:
	if _city != null:
		_city.hold_chunks = on


## PERF5f: the map city's motion node (its layers arrive staged).
var _motion: CityViewMotion = null


func _keep(n: Node) -> bool:
	return n == _city or n == _tex



func _rebuild() -> void:
	_ensure_city()
	for ch in get_children():
		if not _keep(ch):
			bury(ch)
	var c: BCampaignState = gs.c
	if sel_op < 0 or c.op(sel_op) == null:
		sel_op = c.crew[0].id if not c.crew.is_empty() else -1
	_banner = null
	_order = null
	stop_marks = null
	_chip_block.clear()
	_glyphs.clear()
	_sites = Control.new()
	_sites.name = "SiteLayer"
	_sites.mouse_filter = Control.MOUSE_FILTER_STOP
	_sites.draw.connect(_draw_sites)
	_sites.gui_input.connect(_site_input)
	_sites.mouse_exited.connect(_hover_to.bind(""))
	add_child(_sites)
	_top = Control.new()
	_top.name = "TopRail"
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	add_child(_top)
	_dock = PanelContainer.new()
	_dock.name = "Dock"
	_dock.add_theme_stylebox_override("panel", BMapLook.panel())
	add_child(_dock)
	_doors()
	_crew_cards()
	_dispatch_block()
	_raid_pending()
	_advance_stickers()
	_hover_card = PanelContainer.new()
	_hover_card.name = "HoverCard"
	_hover_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_card.visible = false
	add_child(_hover_card)
	_stack_tab = ClosedNotebook.new(tr("ROSTER"))  # PTN1 CY8 / PNA1 NB1: the crew's roster, a sticker-bombed closed notebook on the crew dock
	_stack_tab.name = "RosterNotebook"
	_stack_tab.pressed.connect(open_roster)
	_stack_tab.visible = false  # PHB1: the HUD dock carries the ROSTER on every screen now (this book stays for the map's own selection sync)
	add_child(_stack_tab)
	if stack_open:
		_build_stack_sheet()
	if roster_open:
		_build_roster()
	_place()
	_show_info()


## The height (px) the bottom dock takes: the camera keeps the stations clear of it (art's seam: the margin).
func bottom_margin() -> float:
	return BMapLook.DOCK_H + BMapLook.DOCK_GAP * 2.0


## A text label in the screens' lettering (display or mono face).
func _txt(t: String, px: int, col: Color, mono: bool = false) -> Label:
	return BHqLook.text(t, Palette.mono() if mono else Palette.display(), px, col)


## The Heat track under the HUD bar: the rail with its band names and RAID / PURGE marks (the session's own thresholds). The
## Heat number, credits, HQ integrity and crew places are the HUD bar's (HUD1).
func _draw_top() -> void:
	if gs == null or _top == null:
		return
	var c: BCampaignState = gs.c
	var disp: Font = Palette.display()
	var mono: Font = Palette.mono()
	var marks: Array[int] = []
	for m in gs.cr.heat_marks:
		marks.append(int(m))
	var hmax: int = maxi(1, gs.K.lv("heatMax"))
	var band: int = HeatPoster.band_of(c.heat, marks)
	var bcol: Color = Palette.HEAT_BAND_COLORS[mini(band, Palette.HEAT_BAND_COLORS.size() - 1)]
	var cap: int = UiTheme.font_px(UiTheme.CAPTION)
	# CO1: the heat rail's strip is the one glass, not a flat dark bar
	_top.draw_style_box(GlassPanel.new(BMapLook.GLASS, BMapLook.edge(), false, false), Rect2(Vector2.ZERO, Vector2(_top.size.x, BMapLook.TOP_H)))
	var x0: float = BMapLook.RAIL_X
	var x1: float = _top.size.x - BMapLook.RAIL_RIGHT_W
	var y: float = BMapLook.RAIL_Y
	var hx: float = x0 + (x1 - x0) * float(c.heat) / float(hmax)
	_top.draw_line(Vector2(x0, y), Vector2(x1, y), Color(Palette.TEXT_LO, 0.6), BMapLook.RAIL_W)
	_top.draw_line(Vector2(x0, y), Vector2(hx, y), bcol, BMapLook.RAIL_W)
	_top.draw_circle(Vector2(hx, y), BMapLook.DIAMOND * 0.7, Palette.TEXT_HI)
	var d: float = BMapLook.DIAMOND
	for i in marks.size():
		var mx: float = x0 + (x1 - x0) * float(marks[i]) / float(hmax)
		var last: bool = i == marks.size() - 1
		var mc: Color = Palette.HARM if last else Palette.HEAT_BAND_COLORS[mini(i + 1, Palette.HEAT_BAND_COLORS.size() - 1)]
		var dia := PackedVector2Array([Vector2(mx, y - d), Vector2(mx + d, y), Vector2(mx, y + d), Vector2(mx - d, y)])
		if last or c.fired.has(marks[i]):
			_top.draw_colored_polygon(dia, mc)
		else:
			_top.draw_polyline(PackedVector2Array([dia[0], dia[1], dia[2], dia[3], dia[0]]), mc, 1.5)
		var word: String = tr("PURGE") if last else tr("RAID")
		_top.draw_string(mono, Vector2(mx - 40.0, y - d - 4.0), "%d %s" % [marks[i], word], HORIZONTAL_ALIGNMENT_CENTER, 80.0, cap, mc)
	for b in mini(marks.size(), 4):
		var lo: float = 0.0 if b == 0 else float(marks[b - 1])
		var cx: float = x0 + (x1 - x0) * (lo + float(marks[b])) * 0.5 / float(hmax)
		var bc: Color = Palette.HEAT_BAND_COLORS[mini(b, Palette.HEAT_BAND_COLORS.size() - 1)] if b == band else Palette.TEXT_LO
		_top.draw_string(disp, Vector2(cx - 60.0, y + 26.0), tr(HeatPoster.BAND_WORDS[b]).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 120.0, UiTheme.font_px(UiTheme.BODY), bc)


## The dock's tabs (CREW / MARKET / DEFENSE) with their sub-counts; they open the HQ screens over the map (SC1).
func _doors() -> void:
	var c: BCampaignState = gs.c
	_tabs = VBoxContainer.new()
	_tabs.name = "Doors"
	_tabs.add_theme_constant_override("separation", UiTheme.SP_XS)
	add_child(_tabs)
	var raid_on: bool = not c.rctx.is_empty()
	var defs: Array = [["DoorCrew", tr("CREW"), "%d / %d" % [c.crew.size(), gs.roster_cap()], BWorkshopScreen.TAB_RECRUIT, BHqLook.cyan()],
		["DoorMarket", tr("MARKET"), "", BWorkshopScreen.TAB_WEAPONS, Palette.CELL_ACID],
		["OpenHq", tr("DEFENSE"), tr("RAID PENDING") if raid_on else tr("NO RAID"), "", Palette.CELL_PINK]]
	for d in defs:
		var col: Color = d[4]
		var b := Button.new()
		b.name = String(d[0])
		b.text = ("%s   %s" % [String(d[1]), String(d[2])]) if String(d[2]) != "" else String(d[1])
		b.custom_minimum_size = Vector2(BMapLook.TABS_W, 32.0)
		GlassPanel.style_chip(b, col, col)
		b.add_theme_font_override("font", Palette.display())
		b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.BODY))
		var t: String = d[3]
		if t == "":
			b.pressed.connect(func() -> void: hq_requested.emit())
		else:
			b.pressed.connect(func() -> void: workshop_requested.emit(t))
		_tabs.add_child(b)


## WHO GOES IN: one card per operative (portrait, callsign, level, class and station, READY / GOES), the picked one in
## a lime frame; an empty card names the free places.
func _crew_cards() -> void:
	var c: BCampaignState = gs.c
	_cards = HBoxContainer.new()
	_cards.name = "WhoGoesIn"
	_cards.add_theme_constant_override("separation", UiTheme.SP_S)
	add_child(_cards)
	for o in c.crew:
		var b := Button.new()
		b.name = "Op_%d" % o.id
		var st: String = c.station_of(o.id)
		UiTip.note(b, tr("%s  %s  lv %d  deck %d  @ %s") % [o.cs, o.cls.to_upper(), o.lv, o.deck.size(), st])
		b.toggle_mode = true
		b.button_pressed = o.id == sel_op
		b.custom_minimum_size = BMapLook.CARD
		var picked: bool = o.id == sel_op
		var col: Color = BMapLook.SELECT if picked else BMapLook.edge()
		for sn in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(sn, GlassPanel.new(Color(BMapLook.GLASS, 1.0), col, picked, false))
		var bust: Control = BHqLook.bust(o.cls, o.cs, Vector2.ONE * BMapLook.BUST)
		bust.position = Vector2(6, 6)
		b.add_child(bust)
		var nm: Label = _txt(o.cs, UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI)
		nm.position = Vector2(BMapLook.BUST + 12.0, 6)
		b.add_child(nm)
		var lv: Label = _txt("R%d" % o.lv, UiTheme.font_px(UiTheme.BODY), BHqLook.class_color(o.cls))
		lv.position = Vector2(BMapLook.BUST + 12.0, 30)
		b.add_child(lv)
		var cl: Label = _txt("%s . %s" % [o.cls.to_upper(), st], UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true)
		cl.position = Vector2(6, 58)
		b.add_child(cl)
		var tag: Label = _txt(tr("READY . GOES") if picked else tr("READY"), UiTheme.font_px(UiTheme.CAPTION), Palette.INK if picked else BMapLook.edge(), true)
		tag.position = Vector2(6, 74)
		if picked:
			var bar := ColorRect.new()
			bar.color = BMapLook.SELECT
			bar.position = Vector2(0, 72)
			bar.size = Vector2(BMapLook.CARD.x, 20)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(bar)
		b.add_child(tag)
		var oid: int = o.id
		b.pressed.connect(func() -> void:
			sel_op = oid
			_rebuild())
		_cards.add_child(b)
	var free: int = gs.roster_cap() - c.crew.size()
	if free > 0:
		var p := PanelContainer.new()
		p.name = "FreePlaces"
		p.custom_minimum_size = BMapLook.CARD
		p.add_theme_stylebox_override("panel", BHqLook.glass(Palette.TEXT_LO, Color(BMapLook.GLASS, 0.5)))
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var l1: Label = _txt(tr("%d SLOTS") % free, UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID)
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var l2: Label = _txt(tr("recruit at HQ"), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_LO, true)
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l1)
		v.add_child(l2)
		p.add_child(v)
		_cards.add_child(p)


## The dispatch block: "DISPATCH", the one line "OP > SITE NAME" and the site's chips. `_show_info` fills it.
func _dispatch_block() -> void:
	_dispatch = VBoxContainer.new()
	_dispatch.name = "DispatchBlock"
	_dispatch.add_theme_constant_override("separation", UiTheme.SP_XS)
	add_child(_dispatch)


## PNA1 NB5: opens the ROSTER notebook over the map (its crew page; a click on a photo opens that operative's spread).
func open_roster() -> void:
	if roster_open or stack_open or gs == null:
		return
	roster_open = true
	_roster_op = -1
	_roster_anim = true  # PNC1 (2.4): a press on the cover opens it through the notebook stage (slide up, park, open)
	_rebuild()


## Closes the ROSTER notebook (through the stage's close motion when the book was opened by it).
func close_roster() -> void:
	if not roster_open:
		return
	if _roster_stage != null and is_instance_valid(_roster_stage) and _roster_stage.state == NotebookStage.State.OPEN and _roster != null:
		_roster_stage.content = _roster.stage_node()
		_roster_stage.closed.connect(_finish_close_roster, CONNECT_ONE_SHOT)
		_roster_stage.close()
		return
	_finish_close_roster()


func _finish_close_roster() -> void:
	if not roster_open:
		return
	roster_open = false
	_roster_stage = null
	_rebuild()


func _build_roster() -> void:
	var b := BRosterBook.new().setup(gs, _roster_op)
	b.closed.connect(close_roster)
	b.intent.connect(func(m: String) -> void: intent.emit(m))  # PRS2: bench / field / sell, a move up
	b.picked.connect(func(id: int) -> void:
		_roster_op = id
		sel_op = id)
	b.deck_requested.connect(func(id: int) -> void:
		sel_op = id
		roster_open = false
		open_stack())
	add_child(b)
	_roster = b
	_roster_stage = null
	if _roster_anim:
		_roster_anim = false
		# PNC1 (2.4): the closed ROSTER book slides up from its dock, parks and opens as two pages splayed side by side
		var cover := ClosedNotebook.new(tr("ROSTER"))
		cover.fit(_stack_tab.size, _stack_tab.word_scale)
		cover.rotation_degrees = _stack_tab.rotation_degrees
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cover.focus_mode = Control.FOCUS_NONE
		var book: Control = b.stage_node()
		var stage := NotebookStage.new()
		stage.attach(cover, book, NotebookStage.style_of(&"ROSTER"), Rect2(_stack_tab.position, _stack_tab.size), Rect2())
		add_child(stage)
		_roster_stage = stage
		# the book is placed once the view has its size: park the cover in the middle of it, then open
		(func() -> void:
			if is_instance_valid(stage) and is_instance_valid(book):
				stage.park = Rect2(book.position + (book.size - cover.size) * 0.5, cover.size)
				stage.open()).call_deferred()


## PTC1 CY2: opens the picked runner's deck as the Slap Stack sheet over the map (the sheet's own back dog-ear returns).
func open_stack() -> void:
	if stack_open or gs == null or gs.c.op(sel_op) == null:
		return
	stack_open = true
	_stack_page = 0
	_rebuild()


## Back from the sheet to the runner choice.
func close_stack() -> void:
	if not stack_open:
		return
	stack_open = false
	_rebuild()


func _build_stack_sheet() -> void:
	var op: BOperativeState = gs.c.op(sel_op)
	if op == null:
		stack_open = false
		return
	var pairs: Array = []
	for cs in op.deck:
		pairs.append({"k": cs.k, "up": cs.up})
	var scrim := ColorRect.new()  # the page covers the map: nothing under it takes a press
	scrim.name = "StackScrim"
	scrim.color = Color(BMapLook.GLASS, BMapLook.STACK_SCRIM_A)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)
	var sh := StickerSheet.new()
	sh.name = "StackSheet"
	var vs: Vector2 = _vs()
	sh.size = Vector2(BMapLook.STACK_W, vs.y - BMapLook.TOP_H - BMapLook.STACK_MARGIN * 2.0)
	sh.position = Vector2((vs.x - sh.size.x) * 0.5, BMapLook.TOP_H + BMapLook.STACK_MARGIN)
	sh.setup(tr("Slap Stack"), StickerSheet.group(pairs, func(k: String) -> BCardData: return gs.K.card(k)), _stack_page)
	sh.back_pressed.connect(close_stack)
	sh.page_turned.connect(func(p: int) -> void: _stack_page = p)
	add_child(sh)
	_stack_sheet = sh


## PTC1 CY4: no JACK IN sticker. A click on a site launches the picked operative at once; the hovered site wears a grease pen
## loop with "Jack in" written beside it and an arrow from the words to the loop (`_lay_hover_pen`), and SPACE launches at
## the site last hovered. Whether that site can be launched at (the session's own refusal, null when it can).
func can_launch(id: String) -> bool:
	return id != "" and gs != null and not gs.c.site(id).is_empty() and gs.site_why(id, sel_op).is_empty()


## Raid pending: the RAID INCOMING banner on the map and the raid order (the called raid's name and route, as the review
## step has them). Forecasts stay dev-only: no outcome words here.
func _raid_pending() -> void:
	var c: BCampaignState = gs.c
	if c.rctx.is_empty():
		return
	_banner = PanelContainer.new()
	_banner.name = "RaidIncomingBanner"
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_theme_stylebox_override("panel", BHqLook.glass(Palette.PAPER, Color(Palette.HARM, 0.88)))
	_banner.add_child(_txt(tr("RAID INCOMING"), UiTheme.font_px(UiTheme.TITLE), Palette.INK))
	add_child(_banner)
	_order = PanelContainer.new()
	_order.name = "RaidOrder"
	_order.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_order.add_theme_stylebox_override("panel", BMapLook.panel(Palette.HARM))
	var v := VBoxContainer.new()
	v.add_child(_txt(tr("CORP ORDER"), UiTheme.font_px(UiTheme.CAPTION), Palette.HARM, true))
	v.add_child(_txt(String(c.rctx.get("name", "")), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_HI))
	var stops: Variant = c.rctx.get("stops")
	var rt: Variant = c.rctx.get("route")
	var names: Variant = (rt as Dictionary).get("streets") if rt is Dictionary else null
	var ids: PackedStringArray = PackedStringArray()
	if stops is Array:
		for id in stops:
			ids.append(String(id))
	elif names is Array:
		for id in names:
			ids.append(String(id))
	if not ids.is_empty():
		var l: Label = _txt(tr("ROUTE  %s") % " > ".join(ids), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size.x = BMapLook.ORDER_W - 20.0
		v.add_child(l)
	v.add_child(_txt(tr("TARGET  our HQ"), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID, true))
	_order.add_child(v)
	add_child(_order)


## Puts the layers and the HUD pieces where they stand (Call Down from `_place`): the site layer between the top bar
## and the dock, then the bar, the dock and its parts, the raid order.
func _place_hud() -> void:
	var vs: Vector2 = _vs()
	var m: float = BMapLook.MARGIN
	_sites.position = Vector2(0.0, BMapLook.TOP_H)
	_sites.size = Vector2(vs.x, maxf(vs.y - BMapLook.TOP_H - bottom_margin(), 1.0))
	_top.position = Vector2.ZERO
	_top.size = Vector2(vs.x, BMapLook.TOP_H)
	_top.queue_redraw()
	var dy: float = vs.y - BMapLook.DOCK_H - BMapLook.DOCK_GAP
	var dock_w: float = vs.x - m * 2.0
	_dock.position = Vector2(m, dy)
	_dock.custom_minimum_size = Vector2(dock_w, BMapLook.DOCK_H)
	_dock.size = Vector2(dock_w, BMapLook.DOCK_H)
	_tabs.position = Vector2(m + UiTheme.SP_S, dy + UiTheme.SP_S + 8.0)
	_cards.position = Vector2(m + BMapLook.TABS_W + UiTheme.SP_L, dy + (BMapLook.DOCK_H - BMapLook.CARD.y) * 0.5)
	var cards_w: float = _cards.get_combined_minimum_size().x
	_dispatch.position = Vector2(_cards.position.x + cards_w + UiTheme.SP_L, dy + UiTheme.SP_M)
	_stack_tab.position = Vector2(m + dock_w - _stack_tab.size.x - UiTheme.SP_M, dy + (BMapLook.DOCK_H - _stack_tab.size.y) * 0.5)
	_dispatch.custom_minimum_size.x = maxf(m + dock_w - _dispatch.position.x - UiTheme.SP_M - _stack_tab.size.x, 40.0)
	if _banner != null:
		_banner.position = Vector2((vs.x - _banner.get_combined_minimum_size().x) * 0.5, BMapLook.TOP_H + m)
	if _order != null:
		_order.position = Vector2(vs.x - _order.get_combined_minimum_size().x - m, BMapLook.TOP_H + m)


## The hovered site changes (hover card and dispatch follow; the last hovered site stays the JACK IN target).
func _hover_to(id: String) -> void:
	if id == hover_site:
		return
	hover_site = id
	if id != "":
		focus_site = id
	_hot_beacons()
	_show_info()
	_lay_hover_pen()
	if _sites != null:
		_sites.queue_redraw()


## PTC1 CY4: the hover pen of the hovered site: a loop round its beacon, "Jack in" written beside it, an arrow from the words to
## the loop (BHoverPen). Only a site that can be launched at is marked; unhover (or a site the session refuses) wipes it. The pen is
## its own set under the site layer, so no other mark is touched.
func _lay_hover_pen() -> void:
	if _sites == null or not is_instance_valid(_sites):
		return
	if _hover_pen == null or not is_instance_valid(_hover_pen) or _hover_pen.get_parent() != _sites:
		_hover_pen = PencilSet.under(_sites)
		_hover_pen.name = "HoverPen"
	var b: Dictionary = {}
	for bb in _beacons:
		if String(bb["id"]) == hover_site:
			b = bb
	if hover_site == "" or b.is_empty() or not can_launch(hover_site):
		BHoverPen.clear(_hover_pen)
		return
	var sp: Dictionary = BMapBeacon.spec(String(b["state"]), int(b["tier"]), "" if bool(b["corp"]) else "site", bool(b["home"]))
	_hover_pen.begin()
	BHoverPen.lay(_hover_pen, BHoverPen.TAG, tr("Jack in"), Vector2(b["g"]), BMapBeacon.ring_radii(sp),
		Rect2(Vector2.ZERO, _sites.size), GreasePencilMark.Ink.PLAN)
	_hover_pen.end()


## "A2 . T2 . OPEN" line, name, reward chips, the stat rows and the Heat after the run (the session's own numbers).
func _show_info() -> void:
	if _hover_card == null or _dispatch == null:
		return
	clear(_hover_card)
	clear(_dispatch)
	var c: BCampaignState = gs.c
	var o: BOperativeState = c.op(sel_op)
	var fs: Dictionary = c.site(focus_site) if focus_site != "" else {}
	_dispatch.add_child(_txt(tr("DISPATCH"), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_MID, true))
	if fs.is_empty() or o == null:
		_dispatch.add_child(_txt(tr("Hover a site."), UiTheme.font_px(UiTheme.LABEL), Palette.TEXT_LO))
	else:
		_dispatch.add_child(_txt("%s > %s  %s" % [o.cs, String(fs["id"]), String(fs["name"]).to_upper()], UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI))
		var chips := HFlowContainer.new()
		chips.add_theme_constant_override("h_separation", UiTheme.SP_S)
		for ch in _chips(fs):
			chips.add_child(ch)
		_dispatch.add_child(chips)
	var s: Dictionary = c.site(hover_site) if hover_site != "" else {}
	_hover_card.visible = not s.is_empty()
	if not s.is_empty():
		_fill_card(s)
	_place_card()


## The site's chips: kind, Heat after a win, tier and state.
func _chips(s: Dictionary) -> Array[Control]:
	var out: Array[Control] = []
	var st: String = gs.site_state(s)
	if s["kind"] != null:
		out.append(BMapLook.chip(String(s["kind"]).to_upper(), Palette.CELL_ACID))
	out.append(BMapLook.chip(tr("HEAT +%d") % gs.clear_heat(s), BMapLook.OPEN))
	out.append(BMapLook.chip("T%d . %s" % [int(s["tier"]), BWords.site_state_word(st).to_upper()], BMapLook.state_color(st)))
	return out


## The names of the sites next to `s` one column before (opened by) or after (opens) it; our HQ before the first column.
func _chain(s: Dictionary, step: int) -> String:
	var out: PackedStringArray = PackedStringArray()
	var id: String = String(s["id"])
	if step < 0 and int(s["col"]) == 1:
		return tr("our HQ")
	for nid in gs.nbr_ids(id):
		var o: Dictionary = gs.c.site(String(nid))
		if not o.is_empty() and int(o["row"]) == int(s["row"]) and int(o["col"]) == int(s["col"]) + step:
			out.append(String(o["id"]))
	IdSort.sort_ids(out)
	return ", ".join(out)


## EV1 (C8, page uqChanceTx): at rarity5Rule 1 a tier 3 site (not the HQ) says whether its final rack's card offer can show a unique card
## ("" = no line: another tier, the HQ, or the old unique roll).
func unique_line(s: Dictionary) -> String:
	if gs.K.lv("rarity5Rule") != 1 or int(s["tier"]) != 3 or String(s["id"]) == "HQ":
		return ""
	if gs.c.uq_found != "":
		return tr("Unique card: already found")
	return tr("Unique card: the final rack's card offer can show one")


func _fill_card(s: Dictionary) -> void:
	var st: String = gs.site_state(s)
	var col: Color = BMapLook.state_color(st)
	_hover_card.add_theme_stylebox_override("panel", BMapLook.panel(col))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiTheme.SP_XS)
	_hover_card.add_child(v)
	v.add_child(_txt("%s . T%d . %s" % [String(s["id"]), int(s["tier"]), BWords.site_state_word(st).to_upper()], UiTheme.font_px(UiTheme.BODY), col, true))
	var nm: Label = _txt(String(s["name"]).to_upper(), UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD
	nm.custom_minimum_size.x = BMapLook.HOVER_W - 2.0 * UiTheme.SP_S
	v.add_child(nm)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", UiTheme.SP_S)
	for ch in _chips(s):
		chips.add_child(ch)
	v.add_child(chips)
	var rows: Array = []
	if s["kind"] != null:
		rows.append([tr("TYPE"), String(s["kind"]).to_upper()])
	var by: String = _chain(s, -1)
	if by != "":
		rows.append([tr("OPENED BY"), by])
	var opens: String = _chain(s, 1)
	if opens != "":
		rows.append([tr("OPENS"), opens])
	rows.append([tr("EST. HEAT"), "+%d" % gs.clear_heat(s)])
	var occ: PackedStringArray = PackedStringArray()
	for o in gs.occupants(String(s["id"])):
		occ.append(o.cs)
	if not occ.is_empty():
		rows.append([tr("STATIONED"), ", ".join(occ)])
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiTheme.SP_M)
	for r in rows:
		grid.add_child(_txt(String(r[0]), UiTheme.font_px(UiTheme.CAPTION), Palette.TEXT_LO, true))
		grid.add_child(_txt(String(r[1]), UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI, true))
	v.add_child(grid)
	var after: int = clampi(gs.c.heat + gs.clear_heat(s), 0, gs.K.lv("heatMax"))
	v.add_child(_txt(tr("Heat after the run: %d") % after, UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID, true))
	var uq: String = unique_line(s)
	if uq != "":
		var ul: Label = _txt(uq, UiTheme.font_px(UiTheme.BODY), Palette.TEXT_MID, true)
		ul.name = "UniqueLine"
		ul.autowrap_mode = TextServer.AUTOWRAP_WORD
		ul.custom_minimum_size.x = BMapLook.HOVER_W - 2.0 * UiTheme.SP_S
		v.add_child(ul)
	_hover_card.custom_minimum_size.x = BMapLook.HOVER_W


## The card stands up-right of the site's box, flipped at the screen edges, clear of the top bar and the dock.
func _place_card() -> void:
	if _hover_card == null or not _hover_card.visible or not _rects.has(hover_site):
		return
	var r: Rect2 = _rects[hover_site]
	var sz: Vector2 = _hover_card.get_combined_minimum_size()
	var vs: Vector2 = _vs()
	var at: Vector2 = _sites.position + Vector2(r.end.x, r.position.y - sz.y) + BMapLook.HOVER_OFFSET
	if at.x + sz.x > vs.x - BMapLook.MARGIN:
		at.x = _sites.position.x + r.position.x - sz.x - BMapLook.HOVER_OFFSET.x
	at.x = maxf(at.x, BMapLook.MARGIN)
	at.y = clampf(at.y, BMapLook.TOP_H + BMapLook.MARGIN, vs.y - bottom_margin() - sz.y)
	_hover_card.position = at



## The advance choice after a won netrun (`c.adv`): the GO move is legal when the site just taken is still claimed and
## has a free station place (the rules' advance_move checks; preview == result in test_sc1_advance_stickers).
func go_why() -> Dictionary:
	var c: BCampaignState = gs.c
	if c.adv.is_empty():
		return {"ok": false, "why": BCampaignSession.WHY_NO_ADVANCE}
	if c.op(int(c.adv["op"])) == null:
		return {"ok": false, "why": BCampaignSession.WHY_NO_OP}
	var s: Dictionary = c.site(String(c.adv["site"]))
	if s.is_empty() or String(s["state"]) != "claimed" or gs.occupants(String(s["id"])).size() >= gs.K.lv("stationCap"):
		return {"ok": false, "why": BCampaignSession.WHY_STATION, "rule": "full"}
	return {}


## STAY over the operative's station (our HQ's box when stationed home), GO over the site just taken, a dispatch line,
## the key chip. Positioned by `_place_advance` once the sites are laid out.
func _advance_stickers() -> void:
	var c: BCampaignState = gs.c
	if c.adv.is_empty():
		return
	var o: BOperativeState = c.op(int(c.adv["op"]))
	var site: Dictionary = c.site(String(c.adv["site"]))
	var from_id: String = c.station_of(o.id) if o != null else BCampaignState.HQ
	var from_name: String = tr("our HQ") if from_id == BCampaignState.HQ else String(c.site(from_id).get("name", from_id))
	var to_name: String = String(site.get("name", c.adv["site"]))
	var layer := Control.new()
	layer.name = "AdvanceLayer"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	var stay := BAdvanceSticker.new("STAY", Palette.TEXT_HI, STAY_TILT, tr("hold %s") % from_name)
	stay.name = "Move_advance_no"
	stay.set_meta("move", "advance:no")
	stay.set_meta("at", from_id)
	UiTip.note(stay, tr("hold %s") % from_name)
	stay.pressed.connect(func() -> void: intent.emit("advance:no"))
	layer.add_child(stay)
	var gw: Dictionary = go_why()
	if gw.is_empty():
		var go := BAdvanceSticker.new("GO", Palette.CELL_ACID, GO_TILT, tr("move up"))
		go.name = "Move_advance_yes"
		go.set_meta("move", "advance:yes")
		go.set_meta("at", String(c.adv["site"]))
		UiTip.note(go, tr("move up to %s") % to_name)
		go.pressed.connect(func() -> void: intent.emit("advance:yes"))
		layer.add_child(go)
	var line: String = tr("DISPATCH // %s is ours. Move %s up, or hold %s?") % [to_name, o.cs if o != null else "?", from_name]
	if not gw.is_empty():
		line = tr("DISPATCH // %s is ours. %s holds %s: %s") % [to_name, o.cs if o != null else "?", from_name, BWords.why(gw)]
	# critic r1 (city, placeholder skin): the dispatch line in the dock's glass with the lime edge, the keys as kit chips
	var disp := PanelContainer.new()
	disp.name = "Dispatch"
	disp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disp.add_theme_stylebox_override("panel", BMapLook.panel(Palette.CELL_ACID))
	var dl: Label = _txt(line, UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI, true)
	dl.name = "DispatchLine"
	disp.add_child(dl)
	layer.add_child(disp)
	layer.add_child(_advance_panel(site, o, from_name, to_name, gw.is_empty()))
	var keys := HBoxContainer.new()
	keys.name = "AdvanceKeys"
	keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keys.add_theme_constant_override("separation", UiTheme.SP_S)
	if gw.is_empty():
		keys.add_child(BMapLook.chip(tr("G  GO"), Palette.CELL_ACID))
	keys.add_child(BMapLook.chip(tr("S  STAY"), Palette.TEXT_HI))
	layer.add_child(keys)
	_pencil = PencilSet.under(layer)  # critic r1 (city 3): the wax arrow STAY > GO and the ring round GO's site, over the stickers


## The site panel of the advance choice: the site taken (tier, name), who goes, what it gives, and STAY / GO as the two
## options with their keys.
func _advance_panel(site: Dictionary, o: BOperativeState, from_name: String, to_name: String, can_go: bool) -> Control:
	var panel := PanelContainer.new()
	panel.name = "SitePanel"
	panel.add_theme_stylebox_override("panel", BMapLook.panel(Palette.CELL_ACID))
	panel.custom_minimum_size = Vector2(ADVANCE_PANEL_W, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UiTheme.SP_XS)
	panel.add_child(v)
	var head: Label = _txt(tr("T%d // %s") % [int(site.get("tier", 0)), to_name.to_upper()], UiTheme.font_px(UiTheme.TITLE), Palette.TEXT_HI)
	head.name = "SiteHead"
	v.add_child(head)
	var who: String = o.cs.to_upper() if o != null else "?"
	v.add_child(_txt(tr("CREW HERE  %s") % who if can_go else tr("CREW  %s  holds %s") % [who, from_name], UiTheme.font_px(UiTheme.CAPTION), BHqLook.cyan(), true))
	var gives: PackedStringArray = PackedStringArray()
	var a: Variant = site.get("assets")
	if a is Dictionary:
		var ks: Array = (a as Dictionary).keys()
		IdSort.sort_ids(ks)
		for k in ks:
			gives.append("%s x%d" % [String(k).to_upper(), int((a as Dictionary)[k])])
	var gl: Label = _txt(tr("GIVES  %s") % (" . ".join(gives) if not gives.is_empty() else tr("a street to hold")), UiTheme.font_px(UiTheme.CAPTION), Palette.CELL_ACID, true)
	gl.name = "Gives"
	gl.autowrap_mode = TextServer.AUTOWRAP_WORD
	gl.max_lines_visible = 1
	gl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	gl.custom_minimum_size.x = ADVANCE_PANEL_W - 24.0
	v.add_child(gl)
	var stay: Label = _txt(tr("S  STAY   hold %s") % from_name, UiTheme.font_px(UiTheme.BODY), Palette.TEXT_HI)
	stay.name = "OptionStay"
	v.add_child(stay)
	var go: Label = _txt(tr("G  GO     move up to %s") % to_name if can_go else tr("GO     not possible now"), UiTheme.font_px(UiTheme.BODY),
		Palette.CELL_ACID if can_go else Palette.TEXT_LO)
	go.name = "OptionGo"
	v.add_child(go)
	return panel


## Puts STAY / GO over their sites' boxes (SiteLayer px + its offset), the dispatch line and the key chip at the foot.
func _place_advance() -> void:
	var layer: Control = get_node_or_null("AdvanceLayer")
	if layer == null or _sites == null:
		return
	var tips: Dictionary = {}
	for n in ["Move_advance_no", "Move_advance_yes"]:
		var s: BAdvanceSticker = layer.get_node_or_null(n)
		if s == null:
			continue
		var id: String = String(s.get_meta("at"))
		var r: Rect2 = _rects.get("_home" if id == BCampaignState.HQ else id, Rect2())
		if not r.has_area():
			r = Rect2(Vector2(40, 40), Vector2.ZERO)
		var sz: Vector2 = s.size
		# critic r1 (city 3): GO stands up-right of its site's beacon with its tail down to it, never over it
		var at: Vector2 = _sites.position + Vector2(r.end.x + STAY_GAP, r.position.y - sz.y - STAY_GAP)
		if n == "Move_advance_no":
			# A-157: STAY stands beside its station (left of the box, else right), never over the ring drawn at the END stop;
			# critic r1 (city 03): of left and right, the side covering fewer beacon chips and boxes (ties: left)
			var left: Vector2 = _sites.position + Vector2(r.position.x - sz.x - STAY_GAP, r.get_center().y - sz.y * 0.5)
			var right: Vector2 = _sites.position + Vector2(r.end.x + STAY_GAP, r.get_center().y - sz.y * 0.5)
			at = left
			if left.x < 2.0 or (right.x + sz.x <= _vs().x - 2.0 and _covers(Rect2(right, sz), id) < _covers(Rect2(left, sz), id)):
				at = right
		s.position = Vector2(clampf(at.x, 2.0, _vs().x - sz.x - 2.0), clampf(at.y, BMapLook.TOP_H, _vs().y - bottom_margin() - sz.y))
		var bc: Vector2 = _sites.position + r.get_center()
		var sc: Vector2 = s.position + sz * 0.5
		var d: Vector2 = (sc - bc).normalized() if sc != bc else Vector2.UP
		var tip: Vector2 = bc + d * (minf(r.size.x, r.size.y) * 0.5 + TAIL_RIM * 2.0)
		s.tail_to = tip - s.position
		tips[n] = {"sticker": Rect2(s.position, sz), "badge": bc, "r": minf(r.size.x, r.size.y) * 0.5}
	_lay_advance_pencil(tips)
	var disp: Control = layer.get_node_or_null("Dispatch")
	if disp != null:
		disp.position = Vector2(BMapLook.MARGIN, _vs().y - bottom_margin() - ADVANCE_LINE_LIFT - disp.get_combined_minimum_size().y * 0.5)
	var panel: Control = layer.get_node_or_null("SitePanel")
	if panel != null:
		var py: float = _vs().y - bottom_margin() - panel.get_combined_minimum_size().y - 34.0
		# critic r1 (city 03, C3): build's place (bottom right over the dock) unless it covers beacons: then the first spot
		# covering the fewest of a fixed scan (right column bottom-up in ADVANCE_PANEL_STEP, then the left column bottom-up;
		# covering a STAY / GO sticker, its site or the dispatch line counts as more than every beacon)
		var spots: Array[Vector2] = []
		for x in [_vs().x - ADVANCE_PANEL_W - 14.0, BMapLook.MARGIN]:
			var y: float = py
			while y >= BMapLook.TOP_H + BMapLook.MARGIN:
				spots.append(Vector2(x, y))
				y -= ADVANCE_PANEL_STEP
		var best: Vector2 = spots[0]
		var best_n: int = -1
		for at in spots:
			var box := Rect2(at - _sites.position, Vector2(ADVANCE_PANEL_W, panel.get_combined_minimum_size().y))
			var n: int = 0
			for id in _rects:
				if box.intersects(_rects[id]) or box.intersects(_chip_rects.get(id, Rect2())):
					n += 1
			if disp != null and Rect2(at, box.size).intersects(Rect2(disp.position, disp.get_combined_minimum_size())):
				n += _rects.size() + 1  # never over the dispatch line
			for t in tips:
				var tb: Vector2 = tips[t]["badge"]
				var tr_: float = float(tips[t]["r"])
				if Rect2(at, box.size).intersects(tips[t]["sticker"]) or Rect2(at, box.size).intersects(Rect2(tb - Vector2(tr_, tr_), Vector2(tr_, tr_) * 2.0)):
					n += _rects.size() + 1  # never over STAY / GO or the sites they point at
			if best_n < 0 or n < best_n:
				best = at
				best_n = n
		panel.position = best
	# critic r1 (city 03): the beacon chips are laid again clear of the panel and the STAY / GO stickers
	var block: Array[Rect2] = []
	if panel != null:
		block.append(Rect2(panel.position - _sites.position, panel.get_combined_minimum_size()))
	for t in tips:
		block.append(Rect2((tips[t]["sticker"] as Rect2).position - _sites.position, (tips[t]["sticker"] as Rect2).size))
		var st: BAdvanceSticker = layer.get_node_or_null(String(t))
		if st != null and st.subline_rect().has_area():
			# critic r2 (city_03): the sticker's whole extent, its subline under the slab too
			var sub: Rect2 = st.subline_rect()
			block.append(Rect2(st.position + sub.position - _sites.position, sub.size))
	block.append_array(_arrow_band)
	if block != _chip_block and not _beacons.is_empty():
		_chip_block = block
		_sync_beacons()
		_sites.queue_redraw()
	var keys: Control = layer.get_node_or_null("AdvanceKeys")
	if keys != null:
		keys.position = Vector2(_vs().x - ADVANCE_KEYS_W, _vs().y - bottom_margin() - ADVANCE_LINE_LIFT)


## How many beacons (pick box or chip) screen rect `r` covers, its own site `own` aside (critic r1 city 03).
func _covers(r: Rect2, own: String) -> int:
	var box := Rect2(r.position - _sites.position, r.size)
	var n: int = 0
	for id in _rects:
		if String(id) == own or (own == BCampaignState.HQ and String(id) == BMapBeacon.HOME):
			continue
		if box.intersects(_rects[id]) or box.intersects(_chip_rects.get(id, Rect2())):
			n += 1
	return n


## Critic r1 (city 3, advance_choice): the player's plan in wax (the kit's PencilSet): an arrow bent from STAY up to GO's
## site, stopping short of its beacon, and a hand ring round that beacon. Laid again each layout (the marks keep their
## write-on). No GO (the rules refuse it): no pencil.
func _lay_advance_pencil(tips: Dictionary) -> void:
	_arrow_band.clear()
	if _pencil == null or not is_instance_valid(_pencil):
		return
	_pencil.begin()
	if tips.has("Move_advance_no") and tips.has("Move_advance_yes"):
		var st: Rect2 = tips["Move_advance_no"]["sticker"]
		var bc: Vector2 = tips["Move_advance_yes"]["badge"]
		var br: float = float(tips["Move_advance_yes"]["r"])
		var a := Vector2(st.end.x, st.position.y)
		var d: Vector2 = (bc - a).normalized() if bc != a else Vector2.UP
		var b: Vector2 = bc - d * (br + ARROW_HEAD)
		var mid: Vector2 = (a + b) * 0.5 + (b - a).orthogonal() * ARROW_BEND
		var curve := PackedVector2Array()
		for i in ARROW_POINTS + 1:
			var t: float = float(i) / float(ARROW_POINTS)
			curve.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
		_arrow_band = BMapBeacon.arrow_band(curve, ARROW_BAND_HALF, _sites.position)
		var hd: Vector2 = (b - curve[curve.size() - 2]).normalized()
		var head := PackedVector2Array([b - hd * ARROW_HEAD + hd.orthogonal() * ARROW_HEAD * 0.6, b, b - hd * ARROW_HEAD - hd.orthogonal() * ARROW_HEAD * 0.6])
		_pencil.stroke("advance_arrow", [curve, head] as Array[PackedVector2Array], GreasePencilMark.Ink.PLAN)
		var rr: float = br + ARROW_RING_GAP
		_pencil.circle("advance_ring", bc, Vector2(rr, rr), GreasePencilMark.Ink.PLAN)
	_pencil.end()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or gs == null:
		return
	if gs.c.adv.is_empty():
		if k.keycode == KEY_SPACE and can_launch(focus_site) and is_visible_in_tree():
			click_site(focus_site)
			accept_event()
		return
	if k.keycode == KEY_G and go_why().is_empty():
		intent.emit("advance:yes")
		accept_event()
	elif k.keycode == KEY_S:
		intent.emit("advance:no")
		accept_event()




## Lays the sites out (Call Down from refresh / resize): city mode on the campaign's real city, else the diagram.
func _place() -> void:
	if gs == null or _sites == null or not is_instance_valid(_sites):
		return
	_place_hud()
	_feet.clear()
	_links.clear()
	_route_px = PackedVector2Array()
	_stop_px = []
	if gs.city != null:
		_layout_city()
	else:
		cam = null
		if _tex != null:
			_tex.visible = false
		_layout_sites()
	_place_advance()
	_place_card()
	_lay_hover_pen()
	_sites.queue_redraw()


## The part of the view the stations are framed in (px): the site layer between the top bar and the dock.
func frame_rect() -> Rect2:
	var r := Rect2(_sites.position, _sites.size) if _sites != null else Rect2(Vector2.ZERO, _vs())
	r.size.y = minf(r.size.y, _vs().y - r.position.y - bottom_margin())
	return r.grow(-CITY_PAD)


## The places on the map (site id -> BCityMap place; "_home" = our HQ).
func _places() -> Dictionary:
	var out: Dictionary = {}
	var m: BCityMap = gs.city
	for s in gs.c.sites:
		var p: Dictionary = m.site_place(String(s["id"]))
		if not p.is_empty():
			out[String(s["id"])] = p
	var home: Dictionary = m.place_at(0, m.our_row)
	if not home.is_empty():
		out["_home"] = home
	return out


## City mode: the iso camera fitted to every station's building (and the called raid's route), each site's label box
## above its real building, the links as real street walks, the route line.
func _layout_city() -> void:
	_rects.clear()
	_anchors.clear()
	var cfg: CityConfig = CityView3D.CONFIG
	var m: BCityMap = gs.city
	var vs: Vector2 = _vs()
	var ground: Callable = Callable()
	if _city != null and _city.model != null:
		ground = _city.model.ground_at
	var places: Dictionary = _places()
	var route: PackedVector2Array = route_lots()
	var pts: Array[Vector3] = []
	for id in places:
		var cell: Rect2i = places[id]["cell"]
		for corner in [Vector2(cell.position), Vector2(cell.end)]:
			pts.append(CityIsoCamera.lot_to_world(cfg, corner, _g(ground, corner)))
	for lp in route:
		pts.append(CityIsoCamera.lot_to_world(cfg, lp, _g(ground, lp)))
	cam = CityIsoCamera.for_view(cfg, "grid", vs)
	# C3: the camera is cropped to the site clusters between the top bar and the dock (frame_rect keeps bottom_margin()),
	# with room above the sites for their beams and below them for their chips.
	var fr: Rect2 = frame_rect()
	fr.position.y += BMapLook.BEACON_TOP_ROOM
	fr.size.y -= BMapLook.BEACON_TOP_ROOM + BMapLook.BEACON_FOOT_ROOM
	BStreetStage.fit_in_rect(cam, pts, CITY_CELL.x * 0.5 * float(cfg.views["grid"][2]) / vs.x, float(cfg.views["netrun"][2]),
		float(cfg.views["grid"][2]) * 2.0, fr)
	if _city != null:
		_city.set_view_size(Vector2i(vs.round()))
		_city.set_iso(cam)
	if _tex != null:
		_tex.visible = true
	var off: Vector2 = _sites.position
	var ids: Array = places.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var p: Dictionary = places[id]
		var cell: Rect2i = p["cell"]
		var foot := PackedVector2Array()
		var gy: float = _g(ground, p["pos"])
		for corner in [Vector2(cell.position), Vector2(cell.end.x, cell.position.y), Vector2(cell.end), Vector2(cell.position.x, cell.end.y)]:
			foot.append(cam.project(CityIsoCamera.lot_to_world(cfg, corner, gy)) - off)
		_feet[id] = foot
		var c: Vector2 = cam.project(CityIsoCamera.lot_to_world(cfg, p["pos"], gy)) - off
		_anchors[id] = c
		_rects[id] = Rect2(c - Vector2(CITY_CELL.x * 0.5, LABEL_LIFT + CITY_CELL.y), CITY_CELL)
	# Links: the real street walk between neighboring stations (and from each first-tier site home).
	for s in gs.c.sites:
		var a := [int(s["col"]), int(s["row"])]
		for nid in gs.nbr_ids(String(s["id"])):
			var o: Dictionary = gs.c.site(String(nid))
			if not o.is_empty() and String(nid) > String(s["id"]):
				_links.append(_px(cfg, m.route_polyline([a, [int(o["col"]), int(o["row"])]]), ground, off))
		if int(s["col"]) == 1:
			var home_path: Array = [a, [0, int(s["row"])]]
			if int(s["row"]) != m.our_row:
				home_path.append([0, m.our_row])
			_links.append(_px(cfg, m.route_polyline(home_path), ground, off))
	if not route.is_empty():
		_route_px = _px(cfg, route, ground, off)
	if marks3d != null:
		var mk: Dictionary = CityMapMarks.marks_for(gs, places, route)
		if not gs.c.rctx.is_empty() and gs.raid != null and not gs.raid.route_banner().is_empty():
			mk["stops"] = [] as Array[Dictionary]  # critic r1 (city 4): the raid's stops are the raid look's 2D mark set (stop_marks)
		mk["inks"] = BMapLook.mark_inks()  # critic r1 C3: open links orange, locked dashed, outlines in the beacons' inks
		marks3d.visible = true  # PCN1: the jack's wipe hid it
		marks3d.show_marks(mk, ground, cam.ortho / maxf(vs.x, 1.0))  # art lane B (B-106)
		if marks3d.cfg.zr_mm_route_screen:
			_route_px = PackedVector2Array()  # art lane B (B-106): the route at the 3D stop rings' height, drawn in screen space
			for p in marks3d.route_world:
				var q: Vector2 = cam.project(p)
				if q != Vector2.INF:
					_route_px.append(q - off)
		if marks3d.cfg.zr_mm_stops_screen:
			for st: Dictionary in marks3d.stop_rings:  # art lane B (B-106): the stop rings over the roofs, in screen space
				var parts: Array[PackedVector2Array] = []
				for part: PackedVector3Array in st["parts"]:
					var pp := PackedVector2Array()
					for p in part:
						var q: Vector2 = cam.project(p)
						if q != Vector2.INF:
							pp.append(q - off)
					parts.append(pp)
				_stop_px.append({"role": st["role"], "parts": parts})
	_sync_beacons()
	_layout_stop_marks(places, ground)
	_apply_grade()


## Critic r1 city / C3: one beacon per site and our HQ (BMapBeacon on the site marker kit) on its building's ground
## point, its chip under it (SiteMarkerLayout's declutter: no chip over another or over a beacon; a chip with no free
## spot keeps its place under the ring); `_rects` becomes each beacon's pick box (ring and beam foot; its chip picks it too).
func _sync_beacons() -> void:
	var c: BCampaignState = gs.c
	_beacons.clear()
	_chip_rects.clear()
	var ids: Array = _anchors.keys()
	IdSort.sort_ids(ids)
	var discs: Dictionary = {}
	var specs: Dictionary = {}
	var sizes: Dictionary = {}
	var prio: Dictionary = {}
	for id in ids:
		var sid: String = String(id)
		var home: bool = sid == BMapBeacon.HOME
		var s: Dictionary = {} if home else c.site(sid)
		var corp: bool = not home and s.get("kind") == null
		var st: String = BMapBeacon.ST_CLAIMED if home else gs.site_state(s)
		var tier: int = int(s.get("tier", 0))
		var sp: Dictionary = BMapBeacon.spec(st, tier, "" if corp else "site", home)
		var n: int = SiteMarker.pip_count(sp)
		var words: String = BMapBeacon.chip_words(sid, tier, home, corp, c.hq_hp, c.hq_max)
		_beacons.append({"id": sid, "g": _anchors[id], "state": st, "tier": tier, "home": home, "corp": corp, "hot": sid == hover_site,
			"words": words, "pips": n, "spec": sp})
		discs[StringName(sid)] = _anchors[id]
		specs[StringName(sid)] = sp
		sizes[StringName(sid)] = BMapBeacon.chip_size(words, n)
		prio[StringName(sid)] = 0 if home else (1 if st != BMapBeacon.ST_LOCKED else 2)
	var laid: Dictionary = SiteMarkerLayout.place_labels(discs, specs, sizes, prio, Rect2(Vector2.ZERO, _sites.size), _chip_block)
	var taken: Array[Rect2] = _chip_block.duplicate()
	for k in laid:
		taken.append(laid[k])
	for b in _beacons:
		var k := StringName(String(b["id"]))
		var cr: Rect2 = laid.get(k, Rect2())
		if not laid.has(k):
			# critic r1 (city 03): no spot of the kit's free: its place under the ring, else stepped down, then up, a chip
			# height (and gap) at a time, the first spot clear of the blocked rects and the laid chips; none: under the ring
			var base: Rect2 = BMapBeacon.chip_rect(b["g"], b["spec"], sizes[k])
			cr = base
			var step: float = base.size.y + BMapLook.BEACON_CHIP_GAP
			for dy in [0.0, step, step * 2.0, -step * 2.0, step * 3.0, -step * 3.0]:
				var q := Rect2(base.position + Vector2(0.0, dy), base.size)
				var clear: bool = Rect2(Vector2.ZERO, _sites.size).encloses(q)
				for t in taken:
					if q.intersects(t):
						clear = false
						break
				if clear:
					cr = q
					break
			taken.append(cr)
		_chip_rects[String(b["id"])] = cr
		_rects[String(b["id"])] = BMapBeacon.hit_rect(b["g"], b["spec"])
	_sync_glyphs()


## C3: the kind pictogram (the kit's glyph atlas) over each open, claimed or taken beacon and the Corp HQ, on the beam
## `BEACON_GLYPH_LIFT` over the ground; none on locked beacons and our HQ (its heart). Made on first use, id order.
func _sync_glyphs() -> void:
	var want: Dictionary = {}
	for b in _beacons:
		var id: String = String(b["id"])
		if bool(b["home"]) or (String(b["state"]) == BMapBeacon.ST_LOCKED and not bool(b["corp"])):
			continue
		var kind: Variant = gs.c.site(id).get("kind")
		var gl: StringName = BMapLook.GLYPH_CORP if kind == null else StringName(BMapLook.GLYPH_OF.get(String(kind), BMapLook.GLYPH_CORP))
		var gi: GlyphIcon = _glyphs.get(id)
		if gi == null or not is_instance_valid(gi):
			gi = GlyphIcon.make(gl, BMapLook.BEACON_GLYPH_PX)
			gi.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_sites.add_child(gi)
			_glyphs[id] = gi
		gi.glyph = gl
		gi.position = Vector2(b["g"]) - Vector2(0.0, BMapLook.BEACON_GLYPH_LIFT) - GlyphIcon.cell_size_for(BMapLook.BEACON_GLYPH_PX) * 0.5
		want[id] = true
	for id in _glyphs.keys():
		if not want.has(id):
			if is_instance_valid(_glyphs[id]):
				(_glyphs[id] as Node).queue_free()
			_glyphs.erase(id)
	_sync_boss_tapes()
	if stop_marks != null and is_instance_valid(stop_marks):
		_sites.move_child(stop_marks, -1)


## BOSSUI1: a tape of the boss ability each tier 3 site switches off, above the site's glyph (struck through when the site is held).
## The pairs are the rules' table (BBossTape.tapes); only while the HQ boss is the AUTOCLAVE.
func _sync_boss_tapes() -> void:
	for ch in _sites.get_children():
		if ch is BBossTape:
			_sites.remove_child(ch)
			ch.queue_free()
	var placed: Array[Rect2] = []
	for t in BBossTape.tapes(gs.c.sites, gs.c.seed, gs.K, BCampaignSession.TIERS):
		var sid: String = String(t["site"])
		if not _anchors.has(sid) and not _anchors.has(StringName(sid)):
			continue
		var g: Vector2 = Vector2(_anchors[sid] if _anchors.has(sid) else _anchors[StringName(sid)])
		var tp: BBossTape = BBossTape.new().setup(sid, String(t["name"]), bool(t["off"]))
		tp.position = g - Vector2(tp.size.x * 0.5, BMapLook.BEACON_GLYPH_LIFT + BMapLook.BEACON_GLYPH_PX + tp.size.y)
		var hit: bool = true
		while hit:  # a tape over another steps up one tape height (ids in the rules' table order: deterministic)
			hit = false
			for q in placed:
				if q.intersects(Rect2(tp.position, tp.size)):
					tp.position.y = q.position.y - tp.size.y
					hit = true
		placed.append(Rect2(tp.position, tp.size))
		_sites.add_child(tp)


## The beacons' hover flag follows the hovered site (a view selection).
func _hot_beacons() -> void:
	for b in _beacons:
		b["hot"] = String(b["id"]) == hover_site


## Critic r1 city / C3: the city picture's grade: a soft lit blob round every site, our HQ and the raid's stops; the
## rest of the city desaturated, darkened and washed cool (shaders/city/city_map_grade.gdshader, BMapLook GRADE_*). Every
## site is a blob, so no raid entry site is graded away.
func _apply_grade() -> void:
	if _tex == null:
		return
	if _grade == null:
		_grade = ShaderMaterial.new()
		_grade.shader = BMapLook.GRADE_SHADER
		_tex.material = _grade
	var vs: Vector2 = _vs()
	var pts: PackedVector2Array = BMapBeacon.grade_spots(_anchors, stop_marks.stops if stop_marks != null else [] as Array[Dictionary], _sites.position, vs)
	var n: int = pts.size()
	pts.resize(BMapLook.GRADE_SPOTS)
	_grade.set_shader_parameter("spots", pts)
	_grade.set_shader_parameter("spot_count", n)
	_grade.set_shader_parameter("px_size", vs)
	_grade.set_shader_parameter("spot_r", BMapLook.GRADE_R)
	_grade.set_shader_parameter("spot_soft", BMapLook.GRADE_SOFT)
	_grade.set_shader_parameter("off_value", BMapLook.GRADE_OFF_VALUE)
	_grade.set_shader_parameter("off_sat", BMapLook.GRADE_OFF_SAT)
	_grade.set_shader_parameter("off_wash", BMapLook.GRADE_WASH)
	_grade.set_shader_parameter("off_wash_k", BMapLook.GRADE_WASH_K)
	_grade.set_shader_parameter("on_lift", BMapLook.GRADE_ON_LIFT)
	_grade.set_shader_parameter("exposure", BMapLook.GRADE_EXPOSURE)
	_grade.set_shader_parameter("gamma", BMapLook.GRADE_GAMMA)
	_grade.set_shader_parameter("contrast", BMapLook.GRADE_CONTRAST)
	_grade.set_shader_parameter("soften_px", BMapLook.GRADE_SOFTEN_PX)
	_grade.set_shader_parameter("sharpen_k", BMapLook.GRADE_SHARPEN_K)
	_grade.set_shader_parameter("black_pt", BMapLook.GRADE_BLACK_PT)


## Critic r1 (city 4): the called raid on the map in the raid look's own mark set (A-161 / B-108, RaidStopMarksLayer):
## the stops of the rules' route banner at review (TARGET current, THEN to come, END . HQ with the heart), their rings
## and chips crisp in the corp's and our inks, and the route dotted with its arrowheads. No raid called: none.
func _layout_stop_marks(places: Dictionary, ground: Callable) -> void:
	var b: Dictionary = gs.raid.route_banner() if gs.raid != null and not gs.c.rctx.is_empty() else {}
	if b.is_empty() or cam == null:
		if stop_marks != null and is_instance_valid(stop_marks):
			stop_marks.queue_free()
		stop_marks = null
		return
	if stop_marks == null or not is_instance_valid(stop_marks):
		stop_marks = RaidStopMarksLayer.new()
		_sites.add_child(stop_marks)
		_sites.move_child(stop_marks, -1)
	stop_marks.position = Vector2.ZERO
	stop_marks.size = _sites.size
	stop_marks.board = Rect2(Vector2.ZERO, _sites.size)
	var cfg: CityConfig = CityView3D.CONFIG
	var bpp: float = cam.ortho / maxf(_vs().x, 1.0)
	var lift: float = CityStopSeam.stop_lift(cfg)
	var off: Vector2 = _sites.position
	var st: Array[Dictionary] = RaidStopMarks.stops(b, BRaidView.STEP_BRIEF, false)
	for s in st:
		var key: String = BMapBeacon.HOME if bool(s["hq"]) else String(s["id"])
		var cell: Rect2i = (places[key]["cell"] as Rect2i) if places.has(key) else Rect2i()
		var p: Vector2 = Vector2.INF
		var parts: Array[PackedVector2Array] = []
		var r_px: float = 0.0
		if cell.has_area():
			var m: Dictionary = RaidStopMarks.project_stop(cfg, cam, cell, ground, lift, bpp, String(s["role"]), String(s["state"]), off)
			p = m["c"]
			parts = m["parts"]
			r_px = float(m["r_px"])
		var anchor: Vector2 = p
		if bool(s["hq"]) and _anchors.has(BMapBeacon.HOME):
			# our HQ's heart is its own beacon on the map, not drawn twice; END . HQ hangs over that beacon
			anchor = _anchors[BMapBeacon.HOME]
			r_px = BMapBeacon.ring_radii(BMapBeacon.spec(BMapBeacon.ST_CLAIMED, 0, "", true)).x
		s.merge({"c": p, "parts": parts, "r_px": r_px, "on": p != Vector2.INF, "anchor": anchor, "hq": false}, true)
	var legs: Array[Dictionary] = []
	var whole: PackedVector2Array = route_lots()
	if whole.size() > 1:
		legs.append({"pts": RaidStopMarks.project_lots(cfg, cam, whole, ground, lift, off), "off": false})
	else:
		for lg in RaidStopMarks.legs(st):
			var a: Array = RaidStopMarks.station(gs.c, String(st[int(lg["from"])]["id"]))
			var z: Array = RaidStopMarks.station(gs.c, String(st[int(lg["to"])]["id"]))
			if a.is_empty() or z.is_empty():
				continue
			legs.append({"pts": RaidStopMarks.project_lots(cfg, cam, gs.city.route_polyline([a, z]), ground, lift, off), "off": bool(lg["off"])})
	stop_marks.stops = st
	stop_marks.legs = legs
	stop_marks.keep_out = _home_box()
	var avoid: Array[Rect2] = []
	var cids: Array = _chip_rects.keys()
	IdSort.sort_ids(cids)
	for id in cids:
		avoid.append(_chip_rects[id])
	stop_marks.chip_avoid = avoid
	stop_marks.queue_redraw()


## Our HQ's beacon box (plate, heart and chip, `_sites` px) the route's dots keep out of; none without it.
func _home_box() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _rects.has(BMapBeacon.HOME) and _anchors.has(BMapBeacon.HOME):
		out.append((_rects[BMapBeacon.HOME] as Rect2).merge(_chip_rects.get(BMapBeacon.HOME, _rects[BMapBeacon.HOME])))
	return out


## The called raid's whole route on the city (lot centers, source first; empty when no road raid is called).
func route_lots() -> PackedVector2Array:
	var rt: Variant = gs.c.rctx.get("route")
	if gs.city == null or not (rt is Dictionary) or not (rt as Dictionary).has("path"):
		return PackedVector2Array()
	return gs.city.route_polyline((rt as Dictionary)["path"])


## The screen outline (SiteLayer-local px) of site `id`'s real building ("_home" = our HQ; empty in golden mode).
func site_footprint(id: String) -> PackedVector2Array:
	return _feet.get(id, PackedVector2Array())


func _px(cfg: CityConfig, lots: PackedVector2Array, ground: Callable, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for lp in lots:
		var p: Vector2 = cam.project(CityIsoCamera.lot_to_world(cfg, lp, _g(ground, lp)))
		if p != Vector2.INF:
			out.append(p - off)
	return out


static func _g(ground: Callable, lot: Vector2) -> float:
	return float(ground.call(lot)) if ground.is_valid() else 0.0


func _layout_sites() -> void:
	_rects.clear()
	var c: BCampaignState = gs.c
	var rows: int = maxi(1, c.n_ch)
	var top: float = maxf(0.0, (520.0 - rows * (CELL.y + GAP.y)) / 2.0)
	var home := Rect2(Vector2(0, top + (rows - 1) * (CELL.y + GAP.y) / 2.0), CELL)
	for s in c.sites:
		var col: int = int(s["col"])
		var row: float = float(s["row"])
		_rects[String(s["id"])] = Rect2(Vector2(col * (CELL.x + GAP.x), top + row * (CELL.y + GAP.y)), CELL)
	_rects["_home"] = home


## The site id under local point `p` of the site layer ("" = none; our HQ is "HQ" only for restation).
func site_at(p: Vector2) -> String:
	if not _beacons.is_empty():
		return _beacon_at(p)
	var ids: Array = _rects.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		if String(id) != "_home" and (_rects[id] as Rect2).has_point(p):
			return String(id)
	return ""


## C3: the beacon under `p`: of the beacons whose pick box holds `p`, the one whose box centre is nearest (ties by
## id); else the chip under `p` picks its own site. Our HQ is not a site ("").
func _beacon_at(p: Vector2) -> String:
	var best: String = ""
	var best_d: float = INF
	for b in _beacons:
		var id: String = String(b["id"])
		var box: Rect2 = _rects.get(id, Rect2())
		if id == BMapBeacon.HOME or not box.has_point(p):
			continue
		var d: float = p.distance_to(box.get_center())
		if d < best_d or (d == best_d and IdSort.less(id, best)):
			best = id
			best_d = d
	if best != "":
		return best
	var ids: Array = _chip_rects.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		if String(id) != BMapBeacon.HOME and (_chip_rects[id] as Rect2).has_point(p):
			return String(id)
	return ""


func _site_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var h: String = site_at((e as InputEventMouseMotion).position)
		_hover_to(h)
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed:
		var id: String = site_at(mb.position)
		if id == "":
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			click_site(id)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			restation(id)


## Launch the picked operative at site `id` (our HQ is not a launch target).
func click_site(id: String) -> void:
	var c: BCampaignState = gs.c
	if id == BCampaignState.HQ and c.site(id).is_empty():
		return
	intent.emit("site:%s@%d" % [id, sel_op])


## Restation the picked operative to site `id` (paid in credits; the session words a refusal).
func restation(id: String) -> void:
	intent.emit("station:%d@%s:cr" % [sel_op, id])




func _draw_sites() -> void:
	var c: BCampaignState = gs.c
	var font: Font = get_theme_default_font()
	if cam != null:
		_draw_city_marks()
		if not _beacons.is_empty():
			_draw_beacons()
			return  # critic r1 city / C3: the sites are beacons with chips (BMapBeacon), not boxes
	else:
		# links
		for s in c.sites:
			var a: Rect2 = _rects[String(s["id"])]
			for nid in gs.nbr_ids(String(s["id"])):
				if _rects.has(nid) and String(nid) > String(s["id"]):
					_sites.draw_line(a.get_center(), (_rects[nid] as Rect2).get_center(), Color(DIM, 0.5), 2.0)
		for s in c.sites:
			if int(s["col"]) == 1 and _rects.has("_home"):
				_sites.draw_line((_rects["_home"] as Rect2).get_center(), (_rects[String(s["id"])] as Rect2).get_center(), Color(TEAL, 0.4), 2.0)
	var home: Rect2 = _rects.get("_home", Rect2())
	var home_occ: PackedStringArray = []
	for o in gs.occupants(BCampaignState.HQ):
		home_occ.append(o.cs)
	if home.has_area():
		_draw_box(home, tr("OUR HQ"), tr("HQ %d / %d") % [c.hq_hp, c.hq_max] + "  " + ", ".join(home_occ), TEAL, font, false)
	for s in c.sites:
		var id: String = String(s["id"])
		var st: String = gs.site_state(s)
		var col: Color = ENAMEL
		match st:
			"claimed": col = PUNK
			"open": col = TEAL.darkened(0.3)
			"taken": col = PENCIL_RED.darkened(0.3)
		var occ: PackedStringArray = []
		# "HQ" is both the Corp HQ site and our HQ station: the operatives at home are drawn on OUR HQ
		for o in (gs.occupants(id) if id != BCampaignState.HQ else []):
			occ.append(o.cs)
		var sub: String = BWords.site_state_word(st) + ("  " + ", ".join(occ) if not occ.is_empty() else "")
		if _rects.has(id):
			_draw_box(_rects[id], "%s  T%d" % [id, int(s["tier"])], sub, col, font, id == hover_site)


## City mode: the street links, the called raid's route, each station's real building outlined and tied to its box.
func _draw_city_marks() -> void:
	_draw_hover_lot()
	if marks3d != null:
		if stop_marks == null:
			_draw_route()  # art lane B (B-106): the links and buildings are 3D light in the city (CityMapMarks); the route stays 2D
		return
	for line in _links:
		if line.size() > 1:
			_sites.draw_polyline(line, Color(TEAL, 0.45), 2.0)
	for id in _feet:
		var fp: PackedVector2Array = _feet[id]
		if fp.size() < 3:
			continue
		var hot: bool = String(id) == hover_site
		var col: Color = PENCIL_YELLOW if hot else INK
		var loop: PackedVector2Array = fp.duplicate()
		loop.append(fp[0])
		_sites.draw_colored_polygon(fp, Color(col, 0.18))
		_sites.draw_polyline(loop, col, 2.0)
		var r: Rect2 = _rects.get(id, Rect2())
		if r.has_area():
			_sites.draw_line(Vector2(r.get_center().x, r.end.y), (fp[0] + fp[2]) * 0.5, Color(col, 0.7), 1.5)
	_draw_route()


## Critic r1 city / C3: every beacon (locked first, so the lit ones stand over them; then by id), then every chip.
func _draw_beacons() -> void:
	var order: Array[Dictionary] = _beacons.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var la: bool = String(a["state"]) == BMapBeacon.ST_LOCKED and not bool(a["home"])
		var lb: bool = String(b["state"]) == BMapBeacon.ST_LOCKED and not bool(b["home"])
		if la != lb:
			return la
		if bool(a["hot"]) != bool(b["hot"]):
			return bool(b["hot"])
		return IdSort.less(String(a["id"]), String(b["id"])))
	for b in order:
		BMapBeacon.draw(_sites, b)
	for b in order:
		BMapBeacon.draw_chip(_sites, b, _chip_rects.get(String(b["id"]), Rect2()))


## Critic r1 city / C3: the hovered site's lot washed in its beacon's ink, its edge drawn (the "raised and lit" lot).
func _draw_hover_lot() -> void:
	var fp: PackedVector2Array = _feet.get(hover_site, PackedVector2Array())
	if fp.size() < 3:
		return
	var s: Dictionary = gs.c.site(hover_site)
	var ink: Color = BMapBeacon.ink(gs.site_state(s), false, not s.is_empty() and s.get("kind") == null)
	var loop: PackedVector2Array = fp.duplicate()
	loop.append(fp[0])
	for g in Geometry2D.offset_polygon(fp, BMapLook.HOVER_WASH_GROW, Geometry2D.JOIN_ROUND):
		_sites.draw_colored_polygon(g, Color(ink, BMapLook.HOVER_WASH_ALPHA))
	_sites.draw_polyline(loop, ink, BMapLook.HOVER_EDGE_W)


## The called raid's route: the red line with its source dot and its head at our HQ.
func _draw_route() -> void:
	if _route_px.size() > 1:
		_sites.draw_polyline(_route_px, Color(PENCIL_RED, 0.35), 9.0)
		_sites.draw_polyline(_route_px, PENCIL_RED, 4.0)
		var a: Vector2 = _route_px[_route_px.size() - 2]
		var b: Vector2 = _route_px[_route_px.size() - 1]
		var d: Vector2 = (b - a).normalized() if a != b else Vector2.RIGHT
		_sites.draw_colored_polygon(PackedVector2Array([b + d * 12.0, b - d * 6.0 + d.orthogonal() * 9.0, b - d * 6.0 - d.orthogonal() * 9.0]), PENCIL_RED)
		_sites.draw_circle(_route_px[0], 7.0, PENCIL_RED)
	if _stop_px.is_empty():
		return
	var mc: CityConfig = marks3d.cfg if marks3d != null else CityView3D.CONFIG
	for st: Dictionary in _stop_px:
		var col: Color = CityMapMarks.stop_colour(String(st["role"]))
		for pp: PackedVector2Array in st["parts"]:
			if pp.size() > 1:
				_sites.draw_polyline(pp, Color(col, mc.zr_mm_stop_halo_alpha), mc.zr_mm_stop_halo_px)
				_sites.draw_polyline(pp, col, mc.zr_mm_stop_line_px)


func _draw_box(r: Rect2, title: String, sub: String, col: Color, font: Font, hot: bool) -> void:
	var t_y: float = r.size.y * 0.36
	_sites.draw_rect(r, Color(col, 0.85))
	_sites.draw_rect(r, PENCIL_YELLOW if hot else INK, false, 3.0 if hot else 1.0)
	_sites.draw_string(font, r.position + Vector2(8, t_y), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, UiTheme.font_px(UiTheme.LABEL), INK)
	_sites.draw_string(font, r.position + Vector2(8, t_y * 2.0), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 12, UiTheme.font_px(UiTheme.CAPTION), INK)


# ---------------------------------------------------------------- PCN1: the jack's map side (CY5) and the map's return (NR14)

## CY5: the jack's path from our HQ to site `id` in the view's own global px: our HQ's beacon, then the real street walk over the
## stations between (the shortest chain of linked sites, fewest hops, ties by id), ending on the site's beacon. Empty when the
## view draws no city (golden mode) or the site has no beacon.
func jack_path_px(id: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	if cam == null or _sites == null or gs == null or gs.city == null or not _anchors.has(id):
		return out
	var m: BCityMap = gs.city
	var chain: Array = _jack_chain(id)
	if chain.is_empty():
		return out
	var ground: Callable = _city.model.ground_at if _city != null and _city.model != null else Callable()
	var wp: Array = [[0, m.our_row]]
	for sid in chain:
		var s: Dictionary = gs.c.site(String(sid))
		wp.append([int(s["col"]), int(s["row"])])
	var lots: PackedVector2Array = m.route_polyline(wp)
	for lp in lots:
		var p: Vector2 = cam.project(CityIsoCamera.lot_to_world(CityView3D.CONFIG, lp, _g(ground, lp)))
		if p != Vector2.INF:
			out.append(p + global_position)
	return out


## The shortest chain of site ids from a first-tier site (the ones our HQ links to) to `id`, by breadth first search with the
## neighbours in id order; empty when `id` is no site.
func _jack_chain(id: String) -> Array:
	var c: BCampaignState = gs.c
	var target: Dictionary = c.site(id)
	if target.is_empty():
		return []
	var firsts: Array = []
	for s in c.sites:
		if int(s["col"]) == 1:
			firsts.append(String(s["id"]))
	IdSort.sort_ids(firsts)
	var prev: Dictionary = {}
	var queue: Array = []
	for f in firsts:
		prev[f] = ""
		queue.append(f)
	var head: int = 0
	while head < queue.size():
		var cur: String = String(queue[head])
		head += 1
		if cur == id:
			break
		var nb: Array = gs.nbr_ids(cur).duplicate()
		IdSort.sort_ids(nb)
		for n in nb:
			if not prev.has(String(n)):
				prev[String(n)] = cur
				queue.append(String(n))
	if not prev.has(id):
		return [id]
	var chain: Array = []
	var at: String = id
	while at != "":
		chain.push_front(at)
		at = String(prev[at])
	return chain


## CY5 beat 2: the map's grease pen wipes and everything but the picked site's beacon goes, `share` (0..1) of the way: the
## sites layer and the dock's cards fade, the 3D links and rings hide past half way. View only.
func jack_wipe(share: float) -> void:
	if share <= 0.0:
		BHoverPen.clear(_hover_pen)
		if _pencil != null and is_instance_valid(_pencil):
			_pencil.begin()
			_pencil.end()
	jack_chrome(1.0 - clampf(share, 0.0, 1.0))


## The map's chrome (the sites layer, the dock's cards, the banners, the advance layer, the 3D marks) at alpha `a` (the
## jack's wipe; PZ1: back in after the jack-out's dive has landed on the map's camera). View only.
func jack_chrome(a: float) -> void:
	if _sites != null and is_instance_valid(_sites):
		_sites.modulate.a = a
	for n: Control in [_dock, _hover_card, _banner, _order, get_node_or_null("AdvanceLayer")]:
		if n != null and is_instance_valid(n):
			n.modulate.a = a
	if marks3d != null and is_instance_valid(marks3d):
		marks3d.visible = a > 0.5


## PZ1: the map lies over the jack's dive (`on`): it takes no input and stands still, its city keeps drawing (and its life
## moving); off: its picture whole and its city back on its own camera.
func jack_overlay(on: bool) -> void:
	_jack_over = on
	process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	if on:
		_hide_chrome()
	else:
		for n: Variant in _jack_hidden:
			if is_instance_valid(n):
				(n as CanvasItem).visible = true
		_jack_hidden.clear()
	if _city != null and is_instance_valid(_city):
		_city.process_mode = Node.PROCESS_MODE_ALWAYS if on else Node.PROCESS_MODE_INHERIT
		_city.hold_chunks = on  # PERF6: no chunk builds for a map that only lies over the dive
		if not on and cam != null:
			_city.set_iso(cam)
	if not on:
		jack_picture(1.0)


## PZ1: the map's city on the jack's dive camera `c`, as its orthographic twin (the same target, heading, pitch and frame
## width: the map's own projection, so the first frame of the dive is the map). View only.
func jack_follow(c: CityIsoCamera) -> void:
	if _jack_over:
		_hide_chrome()  # a re-layout while over the dive made it again
	if _city == null or not is_instance_valid(_city) or c == null:
		return
	var o: CityIsoCamera = c.copy()
	o.fov_deg = 0.0
	o.shift_y = 0.0
	o.near_bu = 0.0
	o.roll_deg = 0.0
	if cam != null:
		o.distance = cam.distance
	_city.set_iso(o)


## PZ1: true while the map lies over the jack's dive; the chrome it hid for it (given back by jack_overlay(false)).
var _jack_over: bool = false
var _jack_hidden: Array = []


## PZ1: over the dive only the city's picture shows (the chrome stands still on screen while the city moves under it).
func _hide_chrome() -> void:
	for ch: Node in get_children():
		if ch is CanvasItem and not _keep(ch) and (ch as CanvasItem).visible:
			(ch as CanvasItem).visible = false
			_jack_hidden.append(ch)


## PZ1: the whole map (its picture and whatever chrome shows) at alpha `a` over the jack's dive.
func jack_picture(a: float) -> void:
	modulate.a = clampf(a, 0.0, 1.0)


## NR14 last beat: the map's grease pen and its GO / STAY stickers slap down, `share` (0..1): the layer scales in from over-size
## with its alpha. View only; share 1 is the settled map.
func jack_slap(share: float) -> void:
	var k: float = clampf(share, 0.0, 1.0)
	var layer: Control = get_node_or_null("AdvanceLayer")
	if layer == null or not is_instance_valid(layer):
		return
	layer.modulate.a = k
	layer.pivot_offset = layer.size * 0.5
	var over: float = 1.0 + (1.0 - k) * 0.18
	layer.scale = Vector2(over, over)
