extends BView
## Netrun street on the real city (RC1b; designer 2026-11-16: "No staged streets ... each netrun is along those exact
## city streets and we zoom to those exact building. Nothing faked."). The campaign's own 3D city (`StreetCity`, a
## CityView3D with art's zoom-rule dress, motion, night look and grade: `stage_city`) framed on the netrun's real street
## (`gs.street_polyline()`, BStreetStage.city_camera: the window's layers, the current layer and its options always in
## frame), each room drawn on its real building (`gs.room_lot(node)`: a marker on the building and its footprint outlined).
## The web is drawn as generated: links as wax lines in the ring grammar (you / walked lime, next orange, ahead white
## dashes, cut off grey). Only the current room and its options are drawn in full (A-127), the rest dimmed. Hover = the
## hovered NEXT room only (pink edge, fill and beam). Node words via BWords (ELITE ROUTER, SERVER RACK ...; maskTypes:
## no wheel name). A click on a room emits `go:ID` (the session refuses a room that is not next, worded by BWords).
## `WholeStreet`: the whole web small, with the frame's window. Golden mode (no city) draws the web as a flat diagram.
## Art seams: `StreetCity` (zoom-to-building, LOD as it zooms, the final street lighting: it is handed `cam` only),
## `RoomWeb` (room stickers / room art replace its placeholder markers; it needs `room_rect(id)`,
## `room_footprint(id)` and the `go:ID` intent only).
## Art (zoom to building on RC1b): a drawn city lands on the in-street pose (BStreetStage.street_pose: on the netrun
## street, looking at the current room, before the first step the first option, and its options); the first time a street
## shows, CityZoomToRun plays the zoom from the city view down to it (the jack-in's dive time; the rooms show when it
## lands); `room_rect` / `room_footprint` are placed by the live Camera3D on that pose. Headless, or no pose fits: the
## RC1b iso framing.
## Art (the integrated street, B-106 / B-107): when the city is drawn, the rooms are the city's own buildings cut away from the
## street camera, our 3D room kit inside each (`rooms3d`, CityStreetRooms: BStreetRooms.room_box on the drawn building's
## storefront, below grade for an underground room, whose foreground goes transparent), the links lit lines on the road along
## the real street, the ring states as rings round the openings (you / walked lime, next amber, hover pink, ahead a faint
## white ring on the closed wall); RC1b's 2D markers, footprint outlines and polylines are not drawn (the tags, the legend and
## the whole-street strip stay). The MAINFRAME sign only inside Rebel Cell territory. Headless / golden mode: RC1b's 2D web.
## Art (the plate view on RC3, golden_plates/hq_rebel_cell_decision): with build's straight street run (`gs.street_run()`)
## and zr_net_plate_on, everything is driven from the run: the plate camera on its center_lot (BStreetStage.run_pose; the
## zoom from the city lands on it), the near side flattened (its near_side cells and the camera-side foreground), the section
## at build's curb grade, frontage rooms cut at their storey (BStreetRooms.storey_box), underground rooms in their tier's
## section slot at x_along_bu (BStreetStage.under_slot / slot_box), the links as walkways (BStreetRooms.walk_path), and the
## plate dress (CityNetrunPlate: shop band, lamps, roof props, band fade, the street look) from config.

## Art lane A (netrun E6): the hover card picture's duotone (room_picture_material).
const PICTURE_TINT := preload("res://shaders/picture_tint.gdshader")
const RING_COL: Array[Color] = [Palette.CELL_ACID, Palette.CELL_ACID, Palette.CRT_AMBER, Palette.TEXT_HI, Palette.TEXT_LO]
## Dimmed rooms (not counted toward the 6): alpha of their fill and edge (art NOTES call 3: x0.6).
const DIM_K := 0.6
## The salt of a side room's warm / cool tone (E12 round 5).
const SIDE_TONE_SALT := 7193
## Size of the view before it has one (the body under the top bar at 1280 x 720).
const REF_SIZE := Vector2(1280, 680)
## The top bar (title, health, hint), the legend strip and the frame's padding (px).
const HEAD_H := 84.0
const LEGEND_H := 34.0
const SAFE_PAD := 16.0

var hover_room: int = -1
## PTC1 NR2 / NR3: the room under the mouse (any room, not only a next one) wearing the grease pen hover mark (loop, the room's type
## written, an arrow); its own PencilSet, so an unhover wipes only it.
var pen_room: int = -1
var _hover_pen: PencilSet = null
## The street camera of the last layout (null in golden mode; art seam).
var cam: CityIsoCamera = null
var _web: Control = null
## SC5a: the HUD over the street (header, column, controls, minimap) and whether its minimap is open (kept across rebuilds).
var hud: BStreetHud = null
var mini_open: bool = true
var _hud_vs: Vector2 = Vector2.ZERO
## Art lane A (B4): the corporation whose room stills stand in for a room outside any corp's territory (room_picture).
const PICTURE_CORP := &"rebel_cell"
## Art lane A (B4): the route marks over the 3D street (NetrunB4Marks).
var marks: NetrunB4Marks = null
var _rects: Dictionary = {}
var _feet: Dictionary = {}
var _poly: PackedVector2Array = PackedVector2Array()
var _street_px: PackedVector2Array = PackedVector2Array()
var _city: CityView3D = null
var _tex: TextureRect = null
## LIFE1: the live moving lights over the held picture while a board covers the street.
var _life_tex: TextureRect = null
var _grounded: bool = false
var _focus: float = 0.0
## Art (zoom to building): the room the camera zoomed to (BStreetStage.zoom_room) and its building's lot, the zoom from
## the city view playing / played (once per street, kept across the view being remade after a fight: `_zoomed_street`),
## and whether `cam` is the in-street pose.
var zoom_node: int = -1
var zoom_lot: Vector2i = Vector2i.ZERO
var zoom: CityZoomToRun = null
## PZ1: the map's camera the jack's dive starts from and its dive back lands on (set_map_cam; null: the lot's city pose).
var map_cam: CityIsoCamera = null
static var _zoomed_street: String = ""
var in_street: bool = false
## Art (the integrated street): the rooms, cutaways and links in the city (null headless) and the room records with their boxes
## (node id -> BCityMap.room_lot record + "box"), each room's city territory (id -> StringName).
var rooms3d: CityStreetRooms = null
## Art (the ruling): the frontage pose of the last layout (BStreetStage.frontage_pose: cam, run, look, frontage, fits, off).
var frontage: Dictionary = {}
var _recs: Dictionary = {}
## Art (pass 5): rooms not yet reachable (AHEAD) shown open and lit (CityConfig.zr_room_all_lit; a capture may set it).
var all_lit: bool = CityView3D.CONFIG.zr_room_all_lit
var _terr: Dictionary = {}
## Art (RC3 plate view): build's street run of the current street ({} = the frontage_pose path), the plate dress, its key.
var run: Dictionary = {}
var plate: CityNetrunPlate = null
var _plate_key: String = ""
## Art lane B (transitions v6): the street camera's moves (node zoom, T2 into a room, T4 back; BStreetMotion, under the city).
var motion: BStreetMotion = null
## Art lane B: the jack's room fronts as bits over the street picture (BRoomFx; view only).
var fronts_fx: BRoomFx = null
## PCN1 (CY5 beats 8-12, NR14 beats 1-3): the swap between the landed 3D street and the netrun plate (BStreetCine), and whether
## the plate is off (the departure dissolved it: the 3D city shows for the jack-out's zoom).
var cine: BStreetCine = null
var _plate_off: bool = false
## PCN2: the room sticker hidden while its bits fly (NR13).
var _hidden_sticker: Control = null
## Art lane A (netrun E, A-184): the close camera ([Z], the "dollhouse": BStreetStage.fit_e_pose close) instead of the side-on
## overview, and each room's opening on screen (id -> Rect2: its box's street face projected, unclamped; the pins sit in it).
var e_close: bool = false
var _open: Dictionary = {}
## A-186 (6): each room's opening as projected (id -> PackedVector2Array: bottom-left, bottom-right, top-right, top-left).
var _quads: Dictionary = {}
## Art lane A (netrun E12): the section stage (NetrunSectionStage, its own world; CityConfig zr_e_stage_on) and its picture,
## the last stage layout (NetrunSectionLayout.lay).
var stage: NetrunStageBase = null
var _stage_step: RenderStep = null
## Netrun E13 / FASTPATH R2: the kit stage's composer inputs (NetrunKitInput.make's; recomposed by _sync_rooms3d).
var _kit_ctx: Dictionary = {}
var _stage_tex: TextureRect = null
var stage_lay: Dictionary = {}
var _card_seen := Rect2()
var _card_raw := Rect2()
var _dock_key: String = ""  # R2b: the rooms and card the hover card was last docked for
## PZ2B (zr_pz2_on; designer 2026-11-28, the netrun on the final stretch of real street): the netrun lot built into the
## street's own city (CityNetrunLot on the run's columns), its build key, the layer its focus framing is on (-2: the
## arrival's overview), and whether its camera glide ran last frame (the rooms' rects follow when it lands).
var lot: CityNetrunLot = null
## PZ2F (S7): the pen, outlines and stickers over the lot's 3D rooms (NetrunN3dMarks fed by NetrunLotMarks through this view's
## projection), and the bridge's leg gap (m) the pen's legs step out into.
var lot_marks: NetrunN3dMarks = null
var _lot_gap_m: float = 0.0
var _lot_key: String = ""
var _lot_cur: int = -2
var _lot_gliding: bool = false


func _ready() -> void:
	resized.connect(_place)


## The street's city on the campaign's own city seed (`gs.c.city_seed`, the city the rules built the rooms on; the
## default city in golden mode): made on the first rebuild, made again when the campaign changes cities.
func _ensure_city() -> void:
	if not CityView3D.can_render():
		return
	var want: int = city_seed()
	if _city != null and _city.city_seed == want:
		return
	if _city != null:
		bury(_city)
		bury(_tex)
	_grounded = false
	_city = CityView3D.new()
	_city.name = "StreetCity"
	_city.city_seed = want
	_city.detail_rect = detail_rect_of(gs)  # PERF2: dressed only around the site network
	_city.neon_async = true  # PERF2: the street's neon plans on a worker during the jack-in
	_city.zoom_async = true  # PERF3: the street frontage plans on a worker (the slides and the jack-in zoom)
	_city.staged_build = true  # PERF3: the city's arrival a few steps a frame
	# Art (RC3 plate view): the street netrun look (as the plate fixture), not the city map's art districts
	_city.art_look = not CityView3D.CONFIG.zr_net_plate_on
	_city.size = Vector2i(_view_size() * (BStreetStage.REF_VIEW.x / _view_size().x))
	add_child(_city)
	_tex = TextureRect.new()
	_tex.name = "StreetCityPicture"
	_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_tex.texture = _city.get_texture()
	stage_city(_city, _tex)
	add_child(_tex)
	move_child(_tex, 0)
	_city.model_ready.connect(_place)
	rooms3d = CityStreetRooms.new()
	rooms3d.name = "StreetRooms"
	_city.add_child(rooms3d)
	rooms3d.setup(_city)
	plate = CityNetrunPlate.new(_city, rooms3d)
	plate.name = "NetrunPlate"
	plate.set_finish(_tex.material as ShaderMaterial)  # pass 5: the netrun look holds the picture's finish crisp
	_city.add_child(plate)
	_plate_key = ""
	# Art lane B: the street camera's moves (Signal Up: the chrome alpha and the landing come back as signals)
	motion = BStreetMotion.new()
	motion.name = "StreetMotion"
	_city.add_child(motion)
	motion.setup(CityView3D.CONFIG, _city, _tex, rooms3d)
	motion.map_cam = map_cam
	motion.settled.connect(_place)
	motion.chrome_changed.connect(set_chrome_alpha)
	if fronts_fx != null:
		bury(fronts_fx)
	fronts_fx = BRoomFx.new()
	add_child(fronts_fx)
	move_child(fronts_fx, 1)
	motion.front_turned.connect(_on_front_turned)
	motion.dive_back.connect(_on_dive_back)
	motion.finished.connect(_on_motion_finished)
	if cine != null:
		bury(cine)
	cine = BStreetCine.new()
	cine.fx = fronts_fx
	cine.rooms_of = _cine_rooms
	add_child(cine)
	move_child(cine, 2)
	_plate_off = false


## Art (lane A, pass 4; lane B's T5 captures): the jack-out's street side has landed on the city pose: the netrun view is over,
## so its city lets go of the street. The NETRUN view band (CityZoomToRun.dress) is released so the city beyond the street's
## band draws again, the plate comes off (the outer ground back, the section and shop band gone, the haze its own) and the
## flattened foreground, the movers and the elevated features come back.
func _on_motion_finished(kind: StringName) -> void:
	if kind != CityZoomMotion.K_EXIT or _city == null or not is_instance_valid(_city):
		return
	release_city()


## The street's city given back to the plain city (see _on_motion_finished); safe to call twice.
func release_city() -> void:
	if _city == null or not is_instance_valid(_city):
		return
	if plate != null and is_instance_valid(plate):
		plate.clear()
	_plate_key = ""
	_drop_lot()
	if _city.zoom_street != null:
		_city.zoom_street.set_flatten({})
		_city.zoom_street.dive_hide = false
		_city.zoom_street.dive_amt = 1.0
		_city.zoom_street.land_amt = 0.0
	if _city.features != null:
		_city.features.visible = true
	_city.band_lock = -1


## The seed of the city this street is drawn on: the campaign's own (`gs.c.city_seed`, the city the rules laid the rooms
## on), the running default in golden mode.
func city_seed() -> int:
	return gs.c.city_seed if gs != null and gs.c.city_seed != 0 else CityPlan.current_seed()


## Dresses `city` (in the tree) and its picture `tex` with art's street look (S8f plate match, minus the staged run, which
## RC1b withdrew: no target is set, the city stays the real city): the zoom rules on and the round-1 per-zoom layers off
## (CityZoomLayers); the city's own life and night look (CityViewMotion drives CityView3D.set_night_share: lit windows,
## corp tints, the r6 grade, ink and fog); the netrun band held (see-through LOD and the map grade); the network decal
## hidden; the G1 2D finish on the picture (as NeonCity).
static func stage_city(city: CityView3D, tex: CanvasItem) -> void:
	# Art: the same dress plus the B street light (CityZoomToRun.dress: zr_b_street_light on the zoom street's post look).
	CityZoomToRun.dress(city, tex)


## PCN2 NR13: the share (0..1) the camera has moved into the chosen room: the move in (T2) eased, the move back (T4) reversed, 1 while
## the room's combat pose stands.
func _room_cam_share() -> float:
	if motion == null or motion.room < 0:
		return 0.0
	var cfg_c: CityConfig = CityView3D.CONFIG
	if motion.kind == CityZoomMotion.K_T2:
		var from_s: float = cfg_c.zr_mo_t2_cam_from_s
		return CityZoomMotion.eased((motion.t - from_s) / maxf(cfg_c.zr_mo_t2_s - from_s, 0.001), cfg_c.zr_mo_cam_trans, cfg_c.zr_mo_cam_ease)
	if motion.kind == CityZoomMotion.K_T4 or motion.kind == CityZoomMotion.K_T4_LOST:
		return 1.0 - CityZoomMotion.eased(motion.t / maxf(motion.length(), 0.001), cfg_c.zr_mo_cam_trans, cfg_c.zr_mo_cam_ease)
	return 1.0 if motion.kind == &"" and CityZoomMotion.in_combat(motion.mode) else 0.0


## PCN2 NR13: the sticker slapped on room `id` (the jack-in's ROUTER, ...) goes (hidden; the caller flies its bits); returns its centre in
## this view's px, or INF when the street has none. `show_room_sticker` brings it back (the move back to the street).
func dissolve_room_sticker(id: int) -> Vector2:
	var r: Rect2 = _rects.get(id, Rect2())
	if not (stage is NetrunN3dStage) or not r.has_area():
		return Vector2.INF
	var st: NetrunN3dStage = stage as NetrunN3dStage
	if st.stack == null or st.stack.marks == null:
		return Vector2.INF
	var best: Control = null
	var best_d: float = INF
	for c: Control in st.stack.marks.stickers:
		if not is_instance_valid(c) or not c.has_meta(&"room_rect"):
			continue
		var rr: Rect2 = c.get_meta(&"room_rect")
		if not rr.has_area():
			continue
		var d: float = rr.get_center().distance_to(r.get_center())
		if d < best_d:
			best_d = d
			best = c
	if best == null or best_d > maxf(r.size.x, r.size.y):
		return Vector2.INF
	_hidden_sticker = best
	best.visible = false
	return best.position + best.size * 0.5


## PCN2: the sticker `dissolve_room_sticker` hid is back.
func show_room_sticker() -> void:
	if _hidden_sticker != null and is_instance_valid(_hidden_sticker):
		_hidden_sticker.visible = true
	_hidden_sticker = null


## PCN2 NR13: the netrun picture (the 3D diorama's render) zooms toward the chosen room and pans so the room sits on the right of the
## wheel (a scale about a fixed pivot: the room's centre moves linearly to its place as the scale grows linearly).
func _lay_room_cam() -> void:
	if _stage_tex == null or not is_instance_valid(_stage_tex):
		return
	var k: float = _room_cam_share()
	var rect: Rect2 = _rects.get(motion.room, Rect2()) if motion != null else Rect2()
	if k <= 0.0 or not rect.has_area():
		if _stage_tex.scale != Vector2.ONE:
			_stage_tex.scale = Vector2.ONE
			if _tex != null:
				_tex.visible = in_city_view() or plate_hidden()
			show_room_sticker()
		return
	if _tex != null:
		_tex.visible = true  # the 3D city fills what the zoomed picture leaves bare: never a black frame
	var c: Vector2 = rect.get_center()
	var s_end: float = clampf(Motion.amplitude(&"pcn2_plate_zoom") * size.x / maxf(rect.size.x, 1.0), 1.5, 2.6)
	var to: Vector2 = Vector2(size.x * Motion.amplitude(&"pcn2_plate_pan"), c.y)
	_stage_tex.pivot_offset = c - (to - c) / (s_end - 1.0)
	_stage_tex.scale = Vector2.ONE * (1.0 + k * (s_end - 1.0))


func _process(_d: float) -> void:
	_lay_room_cam()
	if lot != null and is_instance_valid(lot):
		var g: bool = lot.motion_running()
		if _lot_gliding and not g:
			_place()  # PZ2B: the focus framing landed: the rooms' rects and the pen follow it
		_lot_gliding = g
		if lot_marks != null and is_instance_valid(lot_marks):
			lot_marks.visible = lot_active() and not g and not _plate_off  # PZ2F: laid again when the camera lands
	_fade_snap(_d)
	if not zooming() and _city != null and _city.zoom_street != null and _city.zoom_street.dive_hide:
		# PZ1: the jack-out's dive back gives the corridor's buildings back before the map's picture comes over it
		var w: float = dive_share(false)
		if w >= 0.0:
			_city.zoom_street.land_amt = CityZoomTo.land_blend(CityView3D.CONFIG, w)  # the landed street's set hands over
			if map_cam != null:
				_city.zoom_street.dive_amt = CityZoomTo.dive_melt(CityView3D.CONFIG, w, true, CityView3D.CONFIG.zr_pz_out_fade)
	# The city's ground lands a little after the view opens: re-seat the camera and the rooms once on it.
	if _city != null and not _grounded and _city.model != null:
		_grounded = true
		_place()
	# Netrun E12 / E13: the docked card slides and lays out after the marks were made: redraw them while it moves (the
	# leader meets the card where it is drawn)
	if stage_on() and hud != null and _web != null and hud.card_rect() != _card_raw:
		_card_raw = hud.card_rect()
		_web.queue_redraw()
	if stage_on() and hud != null:
		_dock_card()


func _view_size() -> Vector2:
	return size if size.x > 2.0 and size.y > 2.0 else REF_SIZE


## True when the street's city is drawn and its chunks are placed (headless: always).
func city_built() -> bool:
	return _city == null or _city.built()


func _keep(n: Node) -> bool:
	return n == _city or n == _tex or n == _snap or n == fronts_fx or n == cine or n == stage or n == _stage_tex or (_life_tex != null and n == _life_tex)  # LIFE3: the overlay is not chrome (chrome alpha 0 hid it); art lane B: the jack's fronts overlay stays


func _rebuild() -> void:
	_ensure_city()
	for ch in get_children():
		if not _keep(ch):
			bury(ch)
	var s: StreetState = gs.c.street
	var op: BOperativeState = gs.ss.runner()
	# art lane A (B4): the route marks over the street, under the top bar and the web's chrome
	marks = NetrunB4Marks.new()
	add_child(marks)
	lot_marks = NetrunN3dMarks.new()  # PZ2F: laid only while the netrun lot draws the street
	lot_marks.name = "LotMarks"
	lot_marks.visible = false
	add_child(lot_marks)
	_web = Control.new()
	_web.name = "RoomWeb"
	_web.set_anchors_preset(Control.PRESET_FULL_RECT)
	_web.mouse_filter = Control.MOUSE_FILTER_STOP
	_web.draw.connect(_draw_web)
	_web.gui_input.connect(_web_input)
	_web.mouse_exited.connect(set_pen_room.bind(-1))
	add_child(_web)
	# SC5a (B4 look): the HUD over the street: header strip, the glass column, the controls and the minimap
	hud = BStreetHud.new()
	hud.kind_color = _kind_col
	hud.picture_source = self
	hud.mini_open = mini_open
	hud.go_pressed.connect(_on_go)
	hud.grid_pressed.connect(_on_grid)
	hud.mini_toggled.connect(func(open: bool) -> void: mini_open = open)
	add_child(hud)
	_hud_vs = _view_size()
	hud.build(gs, _hud_vs)
	_sync_hud()
	_place()


## Seats the street camera on the current layer and lays the rooms out under it (Call Down from refresh / resize). City
## mode: the camera framed on the real netrun street, each room on its real building. Golden mode (no city): the web as
## a flat diagram, the city hidden.
func _place() -> void:
	if gs == null or gs.c.street == null:
		return
	var s: StreetState = gs.c.street
	if hud != null and _hud_vs != _view_size():
		_hud_vs = _view_size()  # SC5a: the HUD is laid out for the view's size
		hud.build(gs, _hud_vs)
		_sync_hud()
	var cfg: CityConfig = CityView3D.CONFIG
	var depth: int = s.layers.size()
	if _city != null and _city.layer(&"network") != null:
		_city.layer(&"network").visible = false  # the plates hide the network decal (nr_zoom); kept off once the city lands
	_focus = BStreetStage.focus_layer(depth, BStreetStage.cur_layer(s))
	var vs: Vector2 = _view_size()
	var safe: Rect2 = safe_rect()
	_poly = gs.street_polyline()
	_rects.clear()
	_feet.clear()
	_street_px = PackedVector2Array()
	if _poly.size() > 1:
		var ground: Callable = Callable()
		if _city != null and _city.model != null:
			ground = _city.model.ground_at
		var rooms: Dictionary = {}
		# Art (RC3): build's straight street run drives the plate view when the city is drawn
		run = gs.street_run() if cfg.zr_net_plate_on and _city != null and _city.model != null else {}
		if hud != null:
			# NS1 (b): a frontage side +1 run reads right to left under the street camera; the street map follows it
			hud.set_mini_rtl(cfg.zr_e_on and not run.is_empty() and not BStreetStage.route_ltr(cfg, run))
		var rp: Dictionary = {}
		if not run.is_empty():
			# pass 2 (designer: tall buildings run off the top; the camera only keeps every room node in frame): the plate camera
			# fitted to the run's rooms (target and distance only), the rooms placed on the fitted pose
			var place := func(pose: Dictionary) -> Dictionary:
				var out: Dictionary = {}
				for nd in s.nodes():
					out[nd.id] = _plate_boxed(nd.id, gs.room_lot(nd.id), ground, pose)
				return out
			var fit: Dictionary = {}
			if cfg.zr_e_on:
				# art lane A (netrun E): the overview on the layers round the current one, or the close view on the current room
				var cid: int = BStreetStage.zoom_room(s)
				var ids: Array = e_close_ids(s) if e_close else e_over_ids(s)  # E5: the overview frames cur +- 2 layers
				# E8: the current room and its forks in full, clear of the street map
				var group: Array = [cid]
				for nid in next_ids():
					if not group.has(nid):
						group.append(nid)
				var lvl: Dictionary = {}  # E11c: each room's run level (the grid's columns)
				for li in s.layers.size():
					for nd in s.layers[li]:
						lvl[(nd as StreetNodeState).id] = li
				var ugd: Dictionary = {}  # E11e: build's PG8a underground of this run (null: golden mode / off: the stub)
				if cfg.zr_e_ug_real and gs.city != null:
					var ug_obj: Underground = gs.city.underground_of(s.site_id, s)  # the raw run (street_run() drops its junctions)
					if ug_obj != null:
						ugd = ug_obj.to_dict()
				fit = BStreetStage.fit_e_pose(cfg, run, vs, e_fit_safe(safe), place, ground, ids, cid, e_close, group, lvl, ugd)
			else:
				var b4: Dictionary = b4_track(s)
				fit = BStreetStage.fit_run_pose(cfg, run, vs, safe, place, ground, b4.get("track", Vector2.INF),
					b4.get("keep", []))
			rp = fit.get("pose", {})
			rooms = fit.get("rooms", {})
		if rp.is_empty():
			for node in s.nodes():
				rooms[node.id] = _boxed(node.id, gs.room_lot(node.id), ground)
		_recs = rooms
		# Art (designer ruling: "a single straight street ... looking at the buildings on that street ... like the golden plate
		# of the netrun street"): a drawn city lands on the frontage pose (the plates' street camera square on to the straight
		# run of the netrun street holding the step's rooms, BStreetStage.frontage_pose); headless, RC1b's iso framing.
		var pose: CityIsoCamera = null
		frontage = {}
		if not rp.is_empty():
			frontage = rp
			pose = rp["cam"]
		elif _city != null and _city.model != null:
			frontage = BStreetStage.frontage_pose(cfg, _poly, s, rooms, vs, safe, ground)
			pose = frontage.get("cam", null)
		in_street = pose != null
		cam = pose if pose != null else BStreetStage.city_camera(cfg, _poly, s, rooms, _focus, vs, safe, ground)
		if in_street and _sync_lot(s, vs):
			cam = lot.cam_now()  # PZ2B: the lot's overview / focus framing (its glide drives the city's camera)
		elif motion != null and in_street:
			cam = motion.framed(cam, rooms)  # art lane B: the framing of the street camera's move (node zoom, combat pose)
		if _city != null:
			# The city renders at art's reference width (its zoom bands are px per BU at 1920 wide), scaled to the view.
			var rs: Vector2 = vs * (BStreetStage.REF_VIEW.x / vs.x)
			_city.set_view_size(Vector2i(rs.round()))
			_seat_city(s, rooms)
		if _tex != null:
			_tex.visible = true
		var px: Callable = _px_fn()
		_open.clear()
		_quads.clear()
		for node in s.nodes():
			if in_street:
				_rects[node.id] = BStreetStage.pose_room_rect(cfg, cam, rooms[node.id], ground, px)
				var oq: PackedVector2Array = e_quad(rooms[node.id], px)
				if oq.size() == 4:
					var orc: Rect2 = quad_rect(oq)
					if orc.has_area():
						_open[node.id] = orc
						_quads[node.id] = oq
				_feet[node.id] = BStreetStage.pose_footprint(cfg, rooms[node.id], ground, px)
			else:
				_rects[node.id] = BStreetStage.city_room_rect(cfg, cam, rooms[node.id], ground)
				_feet[node.id] = BStreetStage.footprint(cfg, cam, rooms[node.id], ground)
		_street_px = BStreetStage.pose_street_px(cfg, _poly, ground, px) if in_street else BStreetStage.street_px(cfg, cam, _poly, ground)
		# Rooms framed out of the safe rect (far layers) are not drawn over the top bar or the legend.
		# art lane B: off the street wide (a move, the node framing, the combat pose) the rooms stay as the wide street shows them
		var wide_only: bool = motion == null or (not motion.playing() and motion.mode == CityZoomMotion.Mode.WIDE)
		var keep: Array[int] = BStreetStage.counted(s)
		for id in _rects.keys():
			if wide_only and not keep.has(int(id)) and not safe.grow(8.0).encloses(_rects[id]):
				_rects.erase(id)
				_feet.erase(id)
	else:
		cam = null
		_recs.clear()
		if _tex != null:
			_tex.visible = false
		for li in depth:
			for n in s.layers[li]:
				var node: StreetNodeState = n
				_rects[node.id] = BStreetStage.schematic_rect(safe, li, node.row, _focus)
	_place_stage(s)
	_lot_rects(s)
	if _web != null:
		_web.visible = not zooming()
		if motion != null:
			set_chrome_alpha(float(motion.last.get("chrome", CityZoomMotion.static_chrome(motion.mode))))  # art lane B
		_web.queue_redraw()
	_sync_rooms3d()


## Art lane A (B4 hover card seam, for build's SC5a): the inset picture of room `room_id`: the baked node still of its kind
## (NodeBackdrop, round 36's dressed tower rooms; a boss is the street's final SERVER RACK) for the corporation whose territory
## the room's building stands in, else PICTURE_CORP's. Deterministic (same room, same picture), cheap at 1080p (one cached
## jpg, no extra viewport). null for an unknown room or a kind with no still.
func room_picture(room_id: int) -> Texture2D:
	var node: StreetNodeState = gs.c.street.node(room_id) if gs != null and gs.c.street != null else null
	if node == null:
		return null
	var path: String = picture_path(node.type, _terr.get(room_id, &""))
	return load(path) as Texture2D if path != "" else null


## Art lane A (netrun E6): the hover card picture's material: the still as a duotone in room `room_id`'s kind colour
## (kind_col; shaders/picture_tint.gdshader, gain zr_e_pic_tint_gain, keep zr_e_pic_tint_keep), so a red-lit still never
## reads as threat. null for an unknown room.
func room_picture_material(room_id: int) -> Material:
	var node: StreetNodeState = gs.c.street.node(room_id) if gs != null and gs.c.street != null else null
	if node == null:
		return null
	var cfg: CityConfig = CityView3D.CONFIG
	var m := ShaderMaterial.new()
	m.shader = PICTURE_TINT
	m.set_shader_parameter(&"tint", kind_col(node))
	m.set_shader_parameter(&"gain", cfg.zr_e_pic_tint_gain)
	m.set_shader_parameter(&"keep", cfg.zr_e_pic_tint_keep)
	return m


## The still room_picture shows for a room of node type `node_type` in territory `terr` (pure): the kind's still for `terr`,
## else for PICTURE_CORP; "" when neither exists.
static func picture_path(node_type: String, terr: StringName) -> String:
	var kind: String = StreetNodeState.T_RACK if node_type == StreetNodeState.T_BOSS else node_type
	for corp: StringName in [terr, PICTURE_CORP]:
		if NodeBackdrop.has_still(kind, corp):
			return NodeBackdrop.path_for(kind, corp)
	return ""


## Art lane A (B4): true when the B4 look drives the street (zr_b4_on on build's straight street run).
func b4_on() -> bool:
	return CityView3D.CONFIG.zr_b4_on and not run.is_empty()


## Art lane A (netrun E12): true when the section stage draws the street (zr_e_stage_on on the E street, the city's zoom
## landed, a renderer).
func stage_on() -> bool:
	return (CityView3D.CONFIG.zr_e_stage_on or kit_on()) and e_on() and not zooming() and CityView3D.can_render()


## Art lane A (netrun E13): true when the 2D E7 kit stage draws the street (zr_e_kit_on; wins over the 3D stage).
func kit_on() -> bool:
	return CityView3D.CONFIG.zr_e_kit_on


## N3D spike 3: true when the layered 3D diorama (NetrunN3dStage) draws the composed street (zr_n3d_on on the kit path).
func n3d_on() -> bool:
	return NetrunN3dStage.enabled(CityView3D.CONFIG) and kit_on()


## The stage class the street is drawn on: the 3D diorama only with the kit and the N3D flag both on, else the 2D kit
## stage, else (no kit) the section stage.
static func stage_script(kit: bool, n3d: bool) -> GDScript:
	if not kit:
		return NetrunSectionStage
	return NetrunN3dStage if n3d else NetrunKitStage


## Art lane A (netrun E12): lays the street on the section stage (NetrunSectionLayout on the run's levels, the current room
## and its forks first; the reachable rooms cut open; build's PG8a underground of the run, else the stub) and frames it
## (overview or close); the rooms' rects, openings and quads come from the stage camera. Off: the stage's picture hides and
## the city's shows.
func _place_stage(s: StreetState) -> void:
	if lot_active():  # PZ2C (perf): the netrun lot draws the street; the plate's stage (four layer viewports) is never built
		if stage != null and is_instance_valid(stage):
			stage.queue_free()
		stage = null
		if _stage_tex != null and is_instance_valid(_stage_tex):
			_stage_tex.queue_free()
		_stage_tex = null
		return
	if not stage_on():
		if _stage_tex != null:
			_stage_tex.visible = false
		return
	var cfg: CityConfig = CityView3D.CONFIG
	if stage != null and is_instance_valid(stage) and ((stage is NetrunKitStage) != kit_on() or (stage is NetrunN3dStage) != n3d_on()):
		stage.queue_free()  # the other stage
		stage = null
		if _stage_tex != null:
			_stage_tex.queue_free()
			_stage_tex = null
	if stage == null or not is_instance_valid(stage):
		stage = stage_script(kit_on(), n3d_on()).new()
		stage.name = "KitStage" if kit_on() else "SectionStage"
		add_child(stage)
		stage.setup(cfg)
		_stage_tex = TextureRect.new()
		_stage_tex.name = "SectionStagePicture"
		_stage_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		_stage_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_stage_tex.stretch_mode = TextureRect.STRETCH_SCALE
		_stage_tex.texture = stage.get_texture()
		add_child(_stage_tex)
	move_child(_stage_tex, 1)
	var vs: Vector2 = _view_size()
	var want := Vector2i(vs.round())
	if stage is NetrunN3dStage:
		# N3D spike 3: the 3D layers render at the window's resolution (the view is scaled up to it), not the canvas'
		var wk: float = float(get_viewport().get_texture().get_size().y) / maxf(get_viewport().get_visible_rect().size.y, 1.0) * get_global_transform().get_scale().y
		(stage as NetrunN3dStage).ui_k = maxf(wk, 1.0)
		if (stage as NetrunN3dStage).stack != null:
			(stage as NetrunN3dStage).stack.async_build = true  # PERF4: a new slice's layers built on a worker
		want = Vector2i((vs * maxf(wk, 1.0)).round())
	if stage.size != want:
		stage.size = want
	var recs: Dictionary = {}
	for nd in s.nodes():
		recs[nd.id] = gs.room_lot(nd.id)
	var cid: int = BStreetStage.zoom_room(s)
	var forks: Array = []
	for nid in next_ids():
		forks.append(nid)
	var kinds: Dictionary = {}
	var types: Dictionary = {}
	var fin: StreetNodeState = BStreetInfo.final_node(s)
	for nd in s.nodes():
		kinds[nd.id] = BStreetRooms.kit_kind(nd.type)
		# PTC1 NR12: the street's final room is drawn as the kit's vault (its own room design, a lift to it, its plate always on),
		# whatever its node type: the rules keep the node's type, only the kit's picture changes
		types[nd.id] = StreetNodeState.T_BOSS if nd == fin else nd.type
	stage_lay = NetrunSectionLayout.lay(cfg, s, recs, cid, forks, kinds)
	var plan: Dictionary = {}
	if cfg.zr_e_ug_real and gs.city != null:
		var ug_obj: Underground = gs.city.underground_of(s.site_id, s)  # the raw run (street_run() drops its junctions)
		if ug_obj != null:
			plan = ug_obj.to_dict()
	var key: String = String(run.get("run_id", ""))
	if plan.is_empty() and not kit_on():
		var len_m: float = float(stage_lay["x1"]) - float(stage_lay["x0"])
		plan = NetrunUnderStub.slots_along(cfg, {"length_m": len_m * cfg.zr_e_ug_lot_m / maxf(cfg.zr_e_stage_col_m, 0.001),
			"seed": key.hash(), "key": key})
	var open_ids: Array[int] = BStreetStage.e_cut_set(s)
	var links: Array = []  # the links between open rooms, by node id then option id (the stage's stair shafts)
	for nd in s.nodes():
		if not open_ids.has(nd.id):
			continue
		var outs: Array = nd.links.duplicate()
		IdSort.sort_ids(outs)
		for l in outs:
			if open_ids.has(int(l)):
				links.append([nd.id, int(l)])
	# E12 round 5: the boxes hand-placed (sizes by kind, halls, two-storey rooms), the shafts kept clear
	NetrunSectionLayout.shape(cfg, stage_lay, links, kinds)
	if stage is NetrunKitStage:
		# FASTPATH R2: the pure composer (NetrunKitCompose, the kit proof's rules) on the real run (NetrunKitInput: its
		# rooms and route, its frontage buildings, its PG8a plan); the rooms' boxes move onto the composed rooms
		var cseed: int = gs.city.city_seed if gs.city != null else 0
		_kit_ctx = {"site_id": String(s.site_id), "street_id": key, "open_ids": open_ids, "links": links, "plan": plan,
			"buildings": NetrunKitBuildings.of_run(cfg, run, cseed), "kinds": kinds, "types": types, "seed": cseed}
		_kit_compose(s, true)
	else:
		(stage as NetrunSectionStage).build(stage_lay, open_ids, plan, key.hash(), links)
	var focus: Array = [cid]
	focus.append_array(forks)
	# the window in the view's terms (the view can run past it): the stage frames into the window, as alt_E7 frames the screen
	var win: Rect2 = get_viewport_rect()
	var vis := Rect2(win.position - global_position, win.size)
	if stage is NetrunKitStage:
		# the view can be scaled to the window: the window in the view's own px (its inverse transform)
		var to_me: Transform2D = get_global_transform().affine_inverse()
		var p0: Vector2 = to_me * win.position
		vis = Rect2(p0, to_me * win.end - p0)
		if e_close:
			# R2c: the close view frames its rooms above the GO / CITY controls (their row and its margins reserved)
			vis.size.y -= BStreetLook.CONTROLS_H + BStreetLook.MARGIN * 2.0
	stage.frame(e_close, focus, Rect2(vis.position * Vector2(stage.size) / vs, vis.size * Vector2(stage.size) / vs))
	if hud != null:
		hud.set_mini_rtl(false)  # the stage runs L1 at the left
	var k := Vector2(vs.x / maxf(float(stage.size.x), 1.0), vs.y / maxf(float(stage.size.y), 1.0))
	var px := func(w: Vector3) -> Vector2:
		var p: Vector2 = stage.project(w)
		return p if p == Vector2.INF else p * k
	_rects.clear()
	_feet.clear()
	_open.clear()
	_quads.clear()
	var boxes: Dictionary = stage_lay["boxes"]
	for id in boxes.keys():
		var q: PackedVector2Array = e_quad({"box": boxes[id]}, px)
		if q.size() != 4:
			continue
		var r: Rect2 = quad_rect(q)
		if not r.has_area():
			continue
		_rects[id] = r
		_open[id] = r
		_quads[id] = q
		_feet[id] = q
	_street_px = PackedVector2Array()
	if _tex != null:
		_tex.visible = in_city_view()  # PTC1 NR9: the wheel's city shows the 3D city, the kit stage's picture fades out
	_stage_tex.visible = true
	_stage_tex.modulate.a = 0.0 if in_city_view() else 1.0
	if plate_hidden():
		# PCN1: the 3D street shows under the plate while the arrival holds or the departure dissolves it (the cine owns its alpha)
		if _tex != null:
			_tex.visible = true
		if cine != null and cine.playing():
			cine.plate = _stage_tex
			cine.stage = stage
			cine.relay()
		else:
			_stage_tex.modulate.a = 0.0


## PZ2B: true when the netrun lot draws the street (zr_pz2_on, built on this street's run).
func lot_active() -> bool:
	var vc: CityConfig = CityView3D.CONFIG  # through a var: CONFIG.x folds at compile time
	return lot != null and is_instance_valid(lot) and vc.zr_pz2_on


## PZ2B (zr_pz2_on): builds the netrun lot of this street into its city once (CityNetrunLot on NetrunLotSlice of the run's
## final-stretch columns; the city's map is in final-stretch mode with the flag on, BCitySource.map_for) and keeps its
## framing: the overview of every column from the street's arrival until the dive lands, then the focus framing on the
## current and the next column, eased along the street as the player advances (on a room clear or pick). False when the
## lot does not draw this street (flag off, no drawn city, no columns).
func _sync_lot(s: StreetState, vs: Vector2) -> bool:
	var cfg: CityConfig = CityView3D.CONFIG
	if not cfg.zr_pz2_on or _city == null or _city.model == null or run.is_empty() or not run.has("columns") or gs.city == null:
		_drop_lot()
		return false
	var key: String = "%s/%d/%d/%d" % [String(run.get("run_id", "")), s.seed, s.st, s.layers.size()]
	var rvs: Vector2 = vs * (BStreetStage.REF_VIEW.x / maxf(vs.x, 1.0))  # the city renders at the reference width
	if lot == null or not is_instance_valid(lot) or key != _lot_key:
		_drop_lot()
		var recs: Dictionary = {}
		for nd in s.nodes():
			recs[nd.id] = gs.room_lot(nd.id)
		var def3d: NetrunKit3dDef = CityNetrunLot.game_def()
		var kit: NetrunKitDef = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef
		var built: Dictionary = NetrunLotSlice.from_run(cfg, kit, def3d, run, s, recs, _city.model, gs.city.city_seed)
		if built.is_empty():
			return false
		lot = CityNetrunLot.new()
		lot.build(_city, built, def3d, run["columns"], "over")  # PZ2C: the overview's cheap kit over every column
		lot.set_meta(&"expect", built["expect"])
		# PZ2F (S6): the walls sealed while the dive comes in (the arrival dissolves them), open at once otherwise; ranked by layer
		lot.set_ranks(NetrunLotMarks.ranks_of(s))
		lot.set_walls(0.0 if zooming() and BStreetMotion.animates() else 1.0)
		_lot_gap_m = NetrunDioramaBridge.m(float((def3d.dims.get("bridge", {}) as Dictionary).get("gap_px", 120.0)), kit)
		_city.add_child(lot)
		_lot_key = key
		_lot_cur = -2
		lot.glide(CityNetrunLot.overview_cam(cfg, lot.frame, lot.rooms(), lot.spans, rvs), true)
	if motion != null:
		motion.lot_cam = true  # PZ2D: the lot's glide holds the camera (BStreetMotion plays the rest)
	# PZ2F: the arrival (walls, pen, stickers) plays on the parked overview; the focus framing follows once it is done
	if not zooming() and not cine_playing() and _zoomed_street == "%d/%d/%d" % [s.seed, s.st, s.layers.size()]:
		lot.hold = 1.0  # landed: the lot IS the street (its band eases the dive in only; the overview stands past the band)
		var cur: int = BStreetStage.cur_layer(s)
		if cur != _lot_cur:
			_lot_cur = cur
			# PZ2C (perf): the kit in full over the focus window only (current and next columns), rebuilt as it moves on
			lot.set_window(CityNetrunLot.focus_cols(cfg, lot.spans.size(), cur), "focus",
				CityNetrunLot.focus_x_range(cfg, lot.frame, lot.rooms(), lot.spans, cur, rvs))
			lot.glide(CityNetrunLot.focus_cam(cfg, lot.frame, lot.rooms(), lot.spans, cur, rvs))
	return true


## PZ2B: the netrun lot leaves the street's city (its hidden prisms and look given back).
func _drop_lot() -> void:
	if lot != null and is_instance_valid(lot):
		if lot.get_parent() != null:
			lot.get_parent().remove_child(lot)
		lot.queue_free()
	lot = null
	if motion != null:
		motion.lot_cam = false
	_lot_key = ""
	_lot_cur = -2
	_lot_gliding = false


## PZ2B: with the lot drawing the street, the rooms' rects (clicks, pen, hover) are the kit rooms' faces (the slice's
## expected rooms, stage m, on the facade) through the city's camera, and the stage's picture stays off.
func _lot_rects(s: StreetState) -> void:
	if not lot_active() or _city == null:
		if lot_marks != null and is_instance_valid(lot_marks):
			lot_marks.visible = false
		return
	if _stage_tex != null:
		_stage_tex.visible = false
	if _tex != null:
		_tex.visible = true
	var ex: Dictionary = lot.get_meta(&"expect", {})
	var px: Callable = _px_fn()
	_rects.clear()
	_feet.clear()
	_open.clear()
	_quads.clear()
	var ups: Dictionary = {}
	for r0: Dictionary in (lot.data.get("slice", {}) as Dictionary).get("rooms", []):
		ups[int(r0["id"])] = r0
	for nd in s.nodes():
		if not ex.has(nd.id):
			continue
		var r: Rect2 = ex[nd.id]
		# PZ2F (S7): the room's open face (the facade line above grade, the section plane under it), the pen's projection
		var q: PackedVector2Array = NetrunLotMarks.face_quad(lot.frame, r, NetrunLotMarks.face_z(lot.def3d.dims, ups.get(nd.id, {"up": true})), px)
		if q.size() != 4:
			continue
		var rr: Rect2 = quad_rect(q)
		if not rr.has_area():
			continue
		if lot.built_mode == "over":
			# PZ2D (designer 2A): the overview's rooms are ~40 px; each one's pen box and sticker is sized for the overview
			rr = CityNetrunLot.marker_rect(CityView3D.CONFIG, rr, _view_size().x / BStreetStage.REF_VIEW.x)
			q = PackedVector2Array([rr.position, Vector2(rr.end.x, rr.position.y), rr.end, Vector2(rr.position.x, rr.end.y)])
		_rects[nd.id] = rr
		_open[nd.id] = rr
		_quads[nd.id] = q
		_feet[nd.id] = q
	_street_px = PackedVector2Array()
	_lay_lot_marks(s, px)


## PZ2F (S7): the pen links, the rooms' outlines and the stickers over the lot's 3D rooms, through projection `px` (the one the
## rooms' hover / click rects came from: each outline IS its room's rect; the pen stops at it, NetrunN3dMarks). Laid again
## on every _place (each camera landing: the overview, the focus, the next focus); the arrival's cine drives its reveal.
func _lay_lot_marks(s: StreetState, px: Callable) -> void:
	if lot_marks == null or not is_instance_valid(lot_marks):
		return
	var vs: Vector2 = _view_size()
	lot_marks.position = Vector2.ZERO
	lot_marks.size = vs
	var d: Dictionary = NetrunLotMarks.lay_of(s, lot.data.get("slice", {}), lot.def3d.dims, _lot_gap_m, lot.frame, px, _rects,
		Rect2(Vector2.ZERO, vs))
	lot_marks.lay(d["routes"], d["outlines"], d["tags"], Rect2(Vector2.ZERO, vs), d["rooms"])
	lot_marks.visible = not lot.motion_running() and not _plate_off
	if cine != null and cine.playing():
		cine.stage = lot_marks
		cine.walls = lot
		cine.relay()


## PCN1: true while the netrun plate is (partly) off: the arrival or the departure plays, or the departure has dissolved it.
func plate_hidden() -> bool:
	return _plate_off or (cine != null and cine.playing())


## PCN1: true while the plate's arrival or departure plays.
func cine_playing() -> bool:
	return cine != null and cine.playing()


## The rooms' rects (this view's px) the cine's bits and walls use: the rooms the plate shows.
func _cine_rooms() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var ids: Array = _rects.keys()
	IdSort.sort_ids(ids)
	for id: Variant in ids:
		out.append(_rects[id] as Rect2)
	return out


## PERF3: the kept composer results (input hash -> [input, result]), the newest COMPOSE_KEEP.
var _compose_memo: Dictionary = {}
const COMPOSE_KEEP := 6
## PERF4: the composition the stage shows now (its memo key) and the stage it was shown on.
var _shown_ck: int = 0
var _shown_stage: NetrunKitStage = null


## FASTPATH R2: composes the street (NetrunKitInput of the run in _kit_ctx, the rooms' route states from their rings) and
## shows it on the kit stage; every room's layout box moves onto its composed room (NetrunKitStage.box_on), so the rects,
## picks, pins, route and card follow the picture. `log`: print the lookups that found no piece (once per placed street).
func _kit_compose(s: StreetState, log: bool) -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	var kst: NetrunKitStage = stage as NetrunKitStage
	var reach: Dictionary = BStreetStage.reach(s)
	var open_ids: Array = _kit_ctx["open_ids"]
	var types: Dictionary = _kit_ctx["types"]
	var kinds: Dictionary = _kit_ctx["kinds"]
	var rooms: Array = []
	for nd in s.nodes():
		var st: String = "ahead"
		var ring_of: int = BStreetStage.ring(s, nd.id, reach)
		match ring_of:
			BStreetStage.Ring.YOU:
				st = "current"
			BStreetStage.Ring.NEXT:
				st = "next"
			BStreetStage.Ring.WALKED, BStreetStage.Ring.CUT:
				st = "walked"
		var typ: String = String(types.get(nd.id, ""))
		rooms.append({"id": nd.id, "type": typ, "name": BWords.node_word(nd.type) if typ != "" else "",  # PTC1: the node's own word
			"kind": String(kinds.get(nd.id, "")), "state": st, "cut": ring_of == BStreetStage.Ring.CUT,  # PTN1 NR19: cut = past, unvisited
			"open": open_ids.has(nd.id), "crew": st == "current" or cfg.zr_e_kit_crew_types.has(String(types.get(nd.id, "")))})
	# PERF3: the composer is pure: its input (the layout's columns and cells, the rooms and their states, the links, the run's
	# buildings and plan) seen again gives the kept result (each refresh composed twice, ~0.1 s each)
	var ck := hash([stage_lay.get("cols", 1), stage_lay.get("cells", {}), rooms, _kit_ctx["links"], _kit_ctx["site_id"], _kit_ctx["street_id"],
		_kit_ctx["seed"], kst.kit.get_instance_id(), (_kit_ctx["buildings"] as Array).size(), (_kit_ctx["plan"] as Dictionary).size()])
	if ck == _shown_ck and is_instance_valid(_shown_stage) and kst == _shown_stage and _compose_memo.has(ck):
		# PERF4: the stage shows this composition already (a refresh with the street unchanged: a reward pick, a page over the
		# street); only this layout's boxes take the rooms' kit sizes again
		_kit_boxes(kst, (_compose_memo[ck][1] as Dictionary)["rooms"])
		return
	var inp: Dictionary
	var res: Dictionary
	if _compose_memo.has(ck):
		inp = _compose_memo[ck][0]
		res = (_compose_memo[ck][1] as Dictionary).duplicate(true)
	else:
		inp = NetrunKitInput.make(cfg, kst.kit, stage_lay, rooms, _kit_ctx["links"], _kit_ctx["buildings"],
			_kit_ctx["plan"], String(_kit_ctx["site_id"]), String(_kit_ctx["street_id"]), int(_kit_ctx["seed"]))
		res = NetrunKitCompose.make(inp, kst.kit, cfg, int(_kit_ctx["seed"]))
		_compose_memo[ck] = [inp, res.duplicate(true)]
		while _compose_memo.size() > COMPOSE_KEEP:
			_compose_memo.erase(_compose_memo.keys()[0])
	var ents: Array[Dictionary] = res["entries"]
	kst.show_entries(ents, cfg.zr_e_kit_c_grid["bg"], Rect2(res["origin"], res["size"]), res["rooms"], res["labels"])
	if kst is NetrunN3dStage:
		(kst as NetrunN3dStage).show_run(res, inp, NetrunB4Marks.pick_numbers(s), _vault_id(s), int(_kit_ctx["seed"]))
	_shown_ck = ck
	_shown_stage = kst
	_kit_boxes(kst, res["rooms"])
	if log and cfg.zr_e_kit_log_misses:
		for ms: String in res["missed"]:
			push_warning("NetrunKit miss: %s" % ms)


## The layout's room boxes sized to the composed rooms `rr` (the kit's room sizes).
func _kit_boxes(kst: NetrunKitStage, rr: Dictionary) -> void:
	var boxes: Dictionary = stage_lay.get("boxes", {})
	for id in rr.keys():
		if boxes.has(id):
			boxes[id] = NetrunKitStage.box_on(kst.kit, boxes[id], rr[id])


## N3D spike 3: the street's vault room (its last layer's one room, as NetrunB4Marks.marks_of), -1 for none.
static func _vault_id(s: StreetState) -> int:
	if s.layers.is_empty():
		return -1
	var last: Array = s.layers[s.layers.size() - 1]
	return (last[0] as StreetNodeState).id if last.size() == 1 else -1


## Art lane A (netrun E12): the route's screen waypoints on the stage ("a-b" -> PackedVector2Array): for each link between
## rooms of neighbouring columns, the floor of `a` at the column line, down / up the stair shaft (through the street at
## grade when it crosses), the floor of `b` at the column line. The marks join the pins through them.
func _stage_paths(s: StreetState) -> Dictionary:
	var out: Dictionary = {}
	var cfg: CityConfig = CityView3D.CONFIG
	var boxes: Dictionary = stage_lay.get("boxes", {})
	var cells: Dictionary = stage_lay.get("cells", {})
	var vs: Vector2 = _view_size()
	var k := Vector2(vs.x / maxf(float(stage.size.x), 1.0), vs.y / maxf(float(stage.size.y), 1.0))
	var px := func(w: Vector3) -> Vector2:
		var p: Vector2 = stage.project(w)
		return p if p == Vector2.INF else p * k
	var lift: float = cfg.zr_e_stage_floor_lift_m
	for nd in s.nodes():
		if not cells.has(nd.id):
			continue
		for l in nd.links:
			if not cells.has(int(l)):
				continue
			var ca: Vector2i = cells[nd.id]
			var cb: Vector2i = cells[int(l)]
			if absi(ca.x - cb.x) != 1:
				continue
			var ba: Dictionary = boxes[nd.id]
			var bb: Dictionary = boxes[int(l)]
			var xs: float = NetrunSectionLayout.col_x(cfg, int(stage_lay.get("cols", 1)), mini(ca.x, cb.x)) + cfg.zr_e_stage_col_m * 0.5
			if stage is NetrunKitStage:
				var bl: Dictionary = ba if ca.x < cb.x else bb
				var br: Dictionary = bb if ca.x < cb.x else ba
				xs = ((bl["centre"] as Vector3).x + (bl["half"] as Vector3).x + (br["centre"] as Vector3).x - (br["half"] as Vector3).x) * 0.5
			var za: float = (ba["centre"] as Vector3).z + (ba["half"] as Vector3).z
			var zb: float = (bb["centre"] as Vector3).z + (bb["half"] as Vector3).z
			var ya: float = float(ba["base"]) + lift
			var yb: float = float(bb["base"]) + lift
			var pts: Array[Vector3] = [Vector3(xs, ya, za)]
			if (ya > 0.0) != (yb > 0.0):
				pts.append(Vector3(xs, 0.0, za))
				pts.append(Vector3(xs, 0.0, zb))
			pts.append(Vector3(xs, yb, zb))
			var sp := PackedVector2Array()
			for w in pts:
				var p2: Vector2 = px.call(w)
				if p2 == Vector2.INF:
					sp = PackedVector2Array()
					break
				sp.append(p2)
			if not sp.is_empty():
				out["%d-%d" % [nd.id, int(l)]] = sp
	return out


## R2b: the hover card docked clear of every composed room on screen and its pin (BStreetHud.dock), again whenever the
## rooms' screen rects or the card's size change.
func _dock_card() -> void:
	var to_hud: Transform2D = hud.get_global_transform().affine_inverse() * get_global_transform()
	var bl: Array[Rect2] = []
	var wt: Array[float] = []
	var key_ids: Array[int] = next_ids()
	key_ids.append(hover_room)
	if gs != null and gs.c.street != null:
		key_ids.append(gs.c.street.pos)
		if stage is NetrunN3dStage:
			key_ids.append(_vault_id(gs.c.street))  # N3D spike 4: the card docks clear of the vault and its sticker
	for id: int in _rects.keys():
		bl.append(to_hud * (_rects[id] as Rect2))
		wt.append(float(CityView3D.CONFIG.zr_e_kit_c_dock["key_w"]) if key_ids.has(id) else 1.0)
	var focus := Rect2()
	var cr: int = card_room()
	if _rects.has(cr):
		focus = to_hud * (_rects[cr] as Rect2)  # POLISH1 S2: the card docks beside this room
	var key: String = "%s|%s|%s|%s" % [str(bl), str(hud.card_rect()), str(hud.size), str(focus)]
	if key == _dock_key:
		return
	_dock_key = key
	hud.dock(bl, hud.size if hud.size.x > 2.0 else _view_size(), wt, focus)


## Art lane A (netrun E12): the docked hover card's rect in this view's px (the HUD's rect moved by the HUD's offset from
## the view); empty without a card.
func _card_in_view() -> Rect2:
	if hud == null:
		return Rect2()
	var r: Rect2 = hud.card_rect()
	if r.has_area():
		# card_rect is the card's global offset from the HUD (canvas units): back to canvas points, then into this view's own px
		var to_me: Transform2D = get_global_transform().affine_inverse()  # the view can be scaled to the window
		var p0: Vector2 = to_me * (hud.global_position + r.position)
		r = Rect2(p0, to_me * (hud.global_position + r.end) - p0)
	if r != _card_seen:
		# a new card is laid out by its container a frame later: draw the marks again then (the leader meets the card)
		_card_seen = r
		if is_inside_tree() and _web != null and not get_tree().process_frame.is_connected(_web.queue_redraw):
			get_tree().process_frame.connect(_web.queue_redraw, CONNECT_ONE_SHOT)  # the marks draw in the web
	return r


## Art lane A (netrun E, A-184): true when the E street drives the view (zr_e_on on build's straight street run).
func e_on() -> bool:
	return CityView3D.CONFIG.zr_e_on and not run.is_empty()


## Art lane A (netrun E): the close camera on (`on`) or the side-on overview; re-lays the street. The [Z] key's seam (build's
## NE0 CLOSE-UP / OVERVIEW control calls it too).
func set_close(on: bool) -> void:
	if on == e_close:
		return
	e_close = on
	_place()


## Art lane A (netrun E, A-186 6: outlines follow the camera): placed room `rec`'s opening, the street face of its box (the
## face toward the camera side, -t), projected by `px`: [bottom-left, bottom-right, top-right, top-left] (left / right along
## the box's s); empty when it has no box or a corner is behind the eye.
static func e_quad(rec: Dictionary, px: Callable) -> PackedVector2Array:
	var out := PackedVector2Array()
	var box: Dictionary = rec.get("box", {}) if not rec.is_empty() else {}
	if box.is_empty():
		return out
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var sd: Vector2 = box["s"]
	var t: Vector2 = box["t"]
	var f: Vector2 = Vector2(c.x, c.z) - t * h.z
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var q: Vector2 = f + sd * (h.x * corner.x)
		var p: Vector2 = px.call(Vector3(q.x, c.y + h.y * corner.y, q.y))
		if p == Vector2.INF:
			return PackedVector2Array()
		out.append(p)
	return out


## The screen rect round quad `q` (Rect2() for none). Pure.
static func quad_rect(q: PackedVector2Array) -> Rect2:
	if q.is_empty():
		return Rect2()
	var r := Rect2(q[0], Vector2.ZERO)
	for p in q:
		r = r.expand(p)
	return r


## Art lane A (netrun E): the screen rect of placed room `rec`'s opening (quad_rect of e_quad).
static func e_opening(rec: Dictionary, px: Callable) -> Rect2:
	return quad_rect(e_quad(rec, px))


## Art lane A (netrun E4): the rooms the close view frames: where the run stands and its options, and every room of the layers
## zr_e_close_layers round the current one (the frontage row's neighbours: the row is the subject). Id order.
func e_close_ids(s: StreetState) -> Array:
	return e_span_ids(s, CityView3D.CONFIG.zr_e_close_layers)


## Art lane A (netrun E5): the rooms the overview frames: where the run stands and its options, and every room of the layers
## zr_e_over_layers round the current one (rooms at a readable size; the camera pans along the run, the street map shows the
## rest). Id order.
func e_over_ids(s: StreetState) -> Array:
	if CityView3D.CONFIG.zr_e_grid_on and CityView3D.CONFIG.zr_e_over_whole:  # E11d: the grid's reachable cells only
		var ids: Array = []
		for id in BStreetStage.e_cut_set(s):
			ids.append(id)
		return ids
	if CityView3D.CONFIG.zr_e_over_whole:  # E11: the whole run street
		return e_span_ids(s, Vector2i(-s.layers.size(), s.layers.size()))
	return e_span_ids(s, CityView3D.CONFIG.zr_e_over_layers)


## Art lane A (netrun E): the current room and its options, then every room of the layers cur + span.x .. cur + span.y (clamped
## to the street). Id order.
static func e_span_ids(s: StreetState, span: Vector2i) -> Array:
	var out: Array = []
	for id in BStreetStage.counted(s):
		out.append(id)
	var cur: int = BStreetStage.cur_layer(s)
	for li in range(maxi(cur + span.x, 0), mini(cur + span.y, s.layers.size() - 1) + 1):
		for n in s.layers[li]:
			if not out.has((n as StreetNodeState).id):
				out.append((n as StreetNodeState).id)
	IdSort.sort_ids(out)
	return out


## Art lane A (B4): the marks of the street on screen (NetrunB4Marks.marks_of on the rooms' rects) and the L1..Ln ticks: per
## layer, the road centre (the run's line through the frontage pose's mid, at the section's grade) level with the layer's rooms
## (their mean along the run), projected by the live camera. Ticks behind the eye or off the view are left out.
func _b4_marks(s: StreetState) -> Dictionary:
	var e_opts: Dictionary = {}
	if e_on():
		e_opts = {"open": _open, "quad": _quads, "close": e_close, "walks": _walk_keys(s, BStreetStage.reach(s)),
			"keep_out": keep_out(), "card": _card_in_view()}
		if stage_on() and stage != null:
			e_opts["walks"] = {}
			e_opts["stage"] = true
			var gk := Vector2(_view_size().x / maxf(float(stage.size.x), 1.0), _view_size().y / maxf(float(stage.size.y), 1.0))
			var gp: Vector2 = stage.project(Vector3(0.0, 0.0, CityView3D.CONFIG.zr_e_stage_street_m))
			if gp != Vector2.INF:
				e_opts["grade_px"] = gp.y * gk.y
			e_opts["paths"] = _stage_paths(s)
			# E13 k6: the stage frames into the whole window, so a room is "left out" only off the window (view coords)
			e_opts["window"] = get_global_transform().affine_inverse() * get_viewport_rect()
	var d: Dictionary = NetrunB4Marks.marks_of(CityView3D.CONFIG, s, _rects, hover_room, safe_rect(), e_opts)
	var ticks: Array[Dictionary] = []
	if frontage.has("mid") and frontage.has("head") and not e_on():  # A-186 (5): no L1..Ln labels on the E street
		var cfg: CityConfig = CityView3D.CONFIG
		var mid: Vector2 = frontage["mid"]
		var head: Vector2 = (frontage["head"] as Vector2).normalized()
		var gy: float = float(frontage.get("grade", 0.0))
		var px: Callable = _px_fn()
		var view := Rect2(Vector2.ZERO, _view_size())
		for li in s.layers.size():
			var sum := 0.0
			var n := 0
			for nd in s.layers[li]:
				var rec: Dictionary = _recs.get((nd as StreetNodeState).id, {})
				if rec.has("pos"):
					sum += (Vector2(rec["pos"]) - mid).dot(head)
					n += 1
			if n == 0:
				continue
			var lot: Vector2 = mid + head * (sum / float(n))
			var p: Vector2 = px.call(CityIsoCamera.lot_to_world(cfg, lot, gy))
			if p != Vector2.INF and view.has_point(p):
				ticks.append({"p": p, "layer": li + 1})
	d["ticks"] = NetrunB4Marks.clear_ticks(CityView3D.CONFIG, ticks, d)
	return d


## Art lane A (B4): what the B4 street camera tracks: {track: the lot point of the zoom room (the current room; before the
## first step the first option), keep: the room ids from zr_b4_keep_back layers behind the current layer onward (the fit keeps
## them in frame)}; {} with B4 off.
func b4_track(s: StreetState) -> Dictionary:
	var cfg: CityConfig = CityView3D.CONFIG
	if not cfg.zr_b4_on or s == null:
		return {}
	var zr: int = BStreetStage.zoom_room(s)
	var rec: Dictionary = gs.room_lot(zr) if zr >= 0 else {}
	if rec.is_empty():
		return {}
	var from: int = maxi(BStreetStage.cur_layer(s) - cfg.zr_b4_keep_back, 0)
	var keep: Array = []
	for li in range(from, s.layers.size()):
		for n in s.layers[li]:
			keep.append((n as StreetNodeState).id)
	return {"track": Vector2(rec["pos"]), "keep": keep}


## Art (the integrated street): room `id`'s record `rec` with its box (BStreetRooms.with_box) on the drawn building of its cell
## (the city model's lowest prism on the cell: its footprint and base) when the city is drawn, else on its cell; records the
## room's city territory (the CityPlan of the street's city seed, at the room's lot).
func _boxed(id: int, rec: Dictionary, ground: Callable) -> Dictionary:
	if rec.is_empty():
		return rec
	var gy: float = float(ground.call(rec["pos"])) if ground.is_valid() else 0.0
	var foot := PackedVector2Array()
	var base: float = INF
	if _city != null and _city.model != null and not bool(rec.get("underground", false)):
		var m: CityModel = _city.model
		var cell: Rect2i = rec["cell"]
		var best: int = -1
		var cell_rect: Rect2 = BStreetRooms.cell_rect_of(m.cfg, cell)
		for ck in CityModel.chunk_keys(m.cfg, cell):
			if not m.chunks.has(ck):
				continue
			for n: int in (m.chunks[ck]["prisms"] as PackedInt32Array):
				var pr: Dictionary = m.prisms[n]
				if bool(pr.get("hq", false)) or not (pr["cell"] as Rect2i).intersects(cell):
					continue
				if BStreetRooms.host_beats(m.prisms, n, best, cell_rect):
					best = n
		if best >= 0:
			foot = BStreetRooms.foot_in_cell(m.prisms[best]["poly"], cell_rect)
			base = float(m.prisms[best]["y0"])
	var lot: Vector2i = rec["lot"]
	var tp: Array = CityPlan.for_seed(city_seed()).territory_pair(lot.x, lot.y) if CityView3D.can_render() else []
	_terr[id] = StringName(tp[0]) if not tp.is_empty() else &""
	return BStreetRooms.with_box(CityView3D.CONFIG, rec, gy, foot, base)


## Art (RC3 plate view): room `id`'s record `rec` (gs.room_lot: place, storey, tier, x_along_bu ...) with its box on the plate
## pose `rp` (BStreetStage.run_pose): a frontage room cut at its storey in its building (BStreetRooms.storey_box), an
## underground room in its tier's section slot at x_along_bu (BStreetStage.under_slot / slot_box; "slot" kept on the record),
## a street-fallback room as before (_boxed). Records the room's territory.
func _plate_boxed(id: int, rec: Dictionary, ground: Callable, rp: Dictionary) -> Dictionary:
	if rec.is_empty():
		return rec
	var place: String = String(rec.get("place", ""))
	if place != BStreetRun.PLACE_FRONTAGE and place != BStreetRun.PLACE_UNDERGROUND and int(rec.get("tier", -1)) < 0:
		return _boxed(id, rec, ground)
	var lot: Vector2i = rec["lot"]
	var tp: Array = CityPlan.for_seed(city_seed()).territory_pair(lot.x, lot.y) if CityView3D.can_render() else []
	_terr[id] = StringName(tp[0]) if not tp.is_empty() else &""
	return BStreetStage.plate_room(CityView3D.CONFIG, _city.model if _city != null else null, run, rp, rec, ground)


## Art (the integrated street): hands the city the rooms in frame (their kits, cutaways, rings and MAINFRAME signs) and the
## links between them as lines on the road (CityStreetRooms). Cleared while the zoom from the city plays (the rooms show when
## it lands), headless and in golden mode. The current room, its options and the walked rooms are open (the walked dim and
## turned toward our colour), the hovered option pick B (pink ring, brighter), the rooms ahead closed with a faint ring.
## Netrun E11b: the section rooms' boxes (the voids the section's outline goes round): the reachable ones laid open.
func _under_voids() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var s: StreetState = gs.c.street if gs != null else null
	if s == null:
		return out
	for id in BStreetStage.e_cut_set(s):
		var rec: Dictionary = _recs.get(id, {})
		var g: float = float(frontage.get("grade", NAN))
		var bx: Dictionary = rec.get("box", {}) if not rec.is_empty() else {}
		if bx.is_empty():
			continue
		# under grade (E11d: a grid cell can put a frontage fork under grade too)
		if BStreetStage.plate_level(rec) != "frontage" or (not is_nan(g) and float(bx["base"]) < g - 0.01):
			out.append(bx)
	return out


func _sync_rooms3d() -> void:
	if rooms3d == null:
		return
	var s: StreetState = gs.c.street if gs != null else null
	if s == null or (zooming() and not CityView3D.CONFIG.zr_mo_dive_street_look) or not look_3d() or lot_active():  # art lane B: the dive in the street look; PZ2B: the kit draws the rooms
		rooms3d.clear()
		if plate != null:
			plate.clear()
			_plate_key = ""
		return
	var cfg: CityConfig = CityView3D.CONFIG
	var reach: Dictionary = BStreetStage.reach(s)
	var order: Array[int] = BStreetStage.counted(s)
	for k in range(s.path.size() - 1, -1, -1):
		if not order.has(int(s.path[k])):
			order.append(int(s.path[k]))
	var rest: Array = []
	for id in _rects.keys():
		if not order.has(int(id)):
			rest.append(id)
	IdSort.sort_ids(rest)
	for id in rest:
		order.append(int(id))
	var home: StringName = BCityConfigData.shipped().home_territory
	var list: Array[Dictionary] = []
	for id in order:
		var rec: Dictionary = _recs.get(id, {})
		var node: StreetNodeState = s.node(id)
		if rec.is_empty() or node == null or not _rects.has(id) or (rec.get("box", {}) as Dictionary).is_empty():
			continue
		var rg: int = BStreetStage.ring(s, id, reach)
		var b4: bool = cfg.zr_b4_on and not run.is_empty()
		var en: bool = e_on()
		if rg == BStreetStage.Ring.CUT and not b4 and not en:
			continue
		if en and rg == BStreetStage.Ring.CUT and (cfg.zr_e_cut_off_plain or not (rec.get("slot", {}) as Dictionary).is_empty()):
			# E4: a cut-off section room stays shut in the section wall; A-192 (1): any cut-off room is no room at all (the
			# ordinary facade: no cut, no shutter)
			continue
		var kind: String = BStreetRooms.kit_kind(node.type)
		var col: Color = CityStreetRooms.kit_color(kind, node.is_elite())
		var ring: Color = RING_COL[rg]
		var open: float = 1.0
		var energy: float = cfg.zr_room_energy_lit
		# art lane A (B4): the state light; `lk` scales the room's lamp and spill with it
		var lk: float = 1.0
		match rg:
			BStreetStage.Ring.YOU, BStreetStage.Ring.WALKED:
				col = col.lerp(Palette.CELL_ACID, cfg.zr_room_ours_k)
				if b4:
					ring = NetrunStreetInk.WALKED
				if rg == BStreetStage.Ring.WALKED:
					energy = cfg.zr_room_energy_walked
					ring = Color(ring * DIM_K, 1.0)
			BStreetStage.Ring.NEXT:
				if b4:
					ring = NetrunStreetInk.NEXT
					energy *= cfg.zr_b4_next_k
			BStreetStage.Ring.AHEAD:
				open = 1.0 if all_lit else 0.0
				ring = Color(ring * DIM_K * DIM_K, 1.0)
				if b4:
					# B4: the rooms still reachable half-lit (their wall cut, the light down), no ring (the white dashes say it)
					open = cfg.zr_b4_ahead_open
					energy *= cfg.zr_b4_ahead_k
					lk = cfg.zr_b4_ahead_k
					ring = Palette.CLEAR
			BStreetStage.Ring.CUT:
				# B4: the cut-off rooms open but dark (the marks grey their sticker), no ring, no lamp
				energy *= cfg.zr_b4_cut_k
				lk = 0.0
				ring = Palette.CLEAR
		if id == hover_room:
			ring = NetrunStreetInk.HOVERED if b4 else PUNK
			energy = cfg.zr_room_energy_hover * (cfg.zr_b4_hover_k if b4 else 1.0)
		var lt: Dictionary = {}
		if en:
			# art lane A (netrun E): the room lit by its kind, its state in the frame and the light's strength (NetrunELight)
			lt = NetrunELight.room_light(cfg, rg, id == hover_room, NetrunELight.steps_to(s, id))
			# E5: ours by the pen, not by a lime wash (the room keeps its kind light: a lit interior, not a pale block)
			col = NetrunELight.ours_col(cfg, CityStreetRooms.kit_color(kind, node.is_elite()), rg)
			col = NetrunELight.desaturate(col, float(lt["desat"]))
			lk = float(lt["lamp"])  # A-186: a walked room stays open, its lights off
			energy = cfg.zr_room_energy_lit * float(lt["k"])
			ring = lt["ring"]
			open = float(lt["open"])
		var sign: String = BWords.node_word(node.type) if BStreetRooms.mainframe_sign(node.type, _terr.get(id, &""), home) else ""
		var e: Dictionary = {"id": id, "box": rec["box"], "kind": kind, "elite": node.is_elite(), "col": col, "energy": energy,
			"ring": ring, "open": open, "sign": sign, "sign_col": Palette.CELL_ACID}
		if not run.is_empty():
			# the plate's lit, furnished rooms (as the fixture): white-ish cutaways, the props lit, a warm lamp and spill
			e["col"] = col.lerp(Palette.TEXT_HI, cfg.zr_e_in_white_k if en else cfg.zr_room_white_k)
			e["energy"] = energy * cfg.zr_room_net_gain * (cfg.zr_e_in_gain_k if en else 1.0)
			if en:
				# E8: the interior in its kind's colour (CityStreetRooms.show_street); E9: dark walls, bright accents, its
				# exposure set here (no net gain), no sheen and no screen / lamp glows over it
				e["energy"] = cfg.zr_e_in_energy * float(lt["k"])
				e["in_tint_k"] = cfg.zr_e_in_tint_k
				e["in_prop_k"] = cfg.zr_e_in_prop_k
				e["in_e"] = true
				e["sheen"] = false
				e["glow"] = false
			e["prop"] = cfg.zr_room_prop
			e["spill"] = cfg.zr_room_spill_gain * lk
			e["light"] = cfg.zr_room_light_energy * lk
			e["pool"] = cfg.zr_room_pool_gain * open * lk  # a closed room (its wall shown) pools no light
			if en:
				e["lamp_col"] = cfg.zr_room_spill_col.lerp(CityStreetRooms.kit_color(kind, node.is_elite()), cfg.zr_e_lamp_kind_k)
				e["shutter"] = bool(lt["shutter"])
				e["spill"] = float(e["spill"]) * cfg.zr_e_spill_k  # A-186: softer lights
				e["pool"] = float(e["pool"]) * cfg.zr_e_spill_k
			if not (rec.get("slot", {}) as Dictionary).is_empty():
				# a section slot room, as the fixture's slots: recessed, warm, its props lit, no glare frame, no street spill (the
				# section's cut opens it, no face cut of its own); its state reads in its energy
				e["cut"] = false
				e["col"] = col.lerp(cfg.zr_net_section_slot_warm, cfg.zr_net_section_slot_warm_k)
				e["energy"] = energy * cfg.zr_room_net_gain * cfg.zr_net_section_slot_k
				e["frame_k"] = 0.0
				e["spill"] = 0.0
				e["glow"] = cfg.zr_net_section_slot_glow
				e["pool"] = cfg.zr_room_pool_gain * cfg.zr_net_section_slot_pool_k * open * lk
				if b4:
					# B4's ground-row fix: the slot rooms no longer clip their interior light
					e["energy"] = float(e["energy"]) * cfg.zr_b4_slot_emit_k
					e["light"] = float(e["light"]) * cfg.zr_b4_slot_light_k
					e["pool"] = float(e["pool"]) * cfg.zr_b4_slot_spill_k
		list.append(e)
	if stage_on() and stage != null:
		# Netrun E12: the rooms on the section stage's grid (the live city keeps no cut)
		var halos: Array = []
		var dress: Array = []
		var over: Dictionary = {"back": cfg.zr_e_stage_in_back, "floor": cfg.zr_e_stage_in_floor, "side": cfg.zr_e_stage_in_side,
			"ceil": cfg.zr_e_stage_in_ceil, "tint_k": cfg.zr_e_stage_in_tint_k}
		for e: Dictionary in list:
			e["box"] = (stage_lay.get("boxes", {}) as Dictionary).get(int(e["id"]), e["box"])
			e["cut"] = false
			var rg2: int = BStreetStage.ring(s, int(e["id"]), reach)
			# E12 hierarchy: YOU and the forks at full light, every other room a step down
			var lead: bool = rg2 == BStreetStage.Ring.YOU or rg2 == BStreetStage.Ring.NEXT
			# E12 round 7: the live forks hold the brightest, warm light; YOU a step under; the rest further down
			var fork: bool = rg2 == BStreetStage.Ring.NEXT
			var lk2: float = 1.0 if fork else (cfg.zr_e_stage_you_k if lead else cfg.zr_e_stage_dim_k)
			e["energy"] = float(e["energy"]) * cfg.zr_e_stage_room_gain * lk2
			var kc0: Color = CityStreetRooms.kit_color(String(e["kind"]), bool(e["elite"]))
			if fork:
				e["col"] = (e["col"] as Color).lerp(cfg.zr_e_stage_side_warm, cfg.zr_e_stage_fork_warm_k)
				kc0 = kc0.lerp(cfg.zr_e_stage_side_warm, cfg.zr_e_stage_fork_warm_k)
			if not lead:
				# E12 round 5: a side or walked room still a lit interior, warm or cool by its id
				var lit_e: float = cfg.zr_e_in_energy * cfg.zr_e_stage_room_gain * cfg.zr_e_stage_side_floor_k
				e["energy"] = maxf(float(e["energy"]), lit_e)
				var tone: Color = cfg.zr_e_stage_side_warm if hash([int(e["id"]), SIDE_TONE_SALT]) % 2 == 0 else cfg.zr_e_stage_side_cool
				e["col"] = (e["col"] as Color).lerp(tone, cfg.zr_e_stage_side_tint_k)
				kc0 = kc0.lerp(tone, cfg.zr_e_stage_side_tint_k)
			# E12 lit dioramas: a bright interior, the furniture as silhouettes against it
			var ov: Dictionary = over.duplicate()
			var kc: Color = kc0
			var pc: Color = kc * cfg.zr_e_stage_in_prop_k
			ov["prop"] = [pc.r, pc.g, pc.b]
			e["in_over"] = ov
			var ring_c: Color = e["ring"]
			var bx: Dictionary = e["box"]
			var c3: Vector3 = bx["centre"]
			var h3: Vector3 = bx["half"]
			var face := Rect2(c3.x - h3.x, float(bx["base"]), h3.x * 2.0, float(bx["top"]) - float(bx["base"]))
			if lead and ring_c.a > 0.0:
				halos.append({"rect": face, "z": c3.z + h3.z, "col": Color(ring_c, 1.0)})
			dress.append({"box": bx, "col": kc, "k": lk2 if lead else maxf(cfg.zr_e_stage_dim_k, cfg.zr_e_stage_side_floor_k), "id": int(e["id"]), "kind": String(e["kind"])})
		if stage is NetrunKitStage:
			# the rooms' route states (their rings) recomposed into the picture
			if not _kit_ctx.is_empty() and _kit_ctx.has("open_ids"):
				_kit_compose(s, false)
		else:
			var sst: NetrunSectionStage = stage as NetrunSectionStage
			sst.rooms.show_street(list, [])
			sst.set_halos(halos)
			sst.set_dress(dress)
		rooms3d.clear()
		return
	rooms3d.show_street(list, _links3d(s, reach))
	# Netrun E10: the section cut through every reachable room's building (BStreetStage.e_cut_set / e_cut_plane)
	var pl: Dictionary = {}
	if e_on() and cfg.zr_e_cut_on and not run.is_empty() and frontage.has("look"):
		pl = BStreetStage.e_cut_plane(cfg, _recs, BStreetStage.e_cut_set(s), frontage["look"], float(frontage.get("grade", NAN)))
	rooms3d.set_plane(pl)
	rooms3d.show_under(frontage.get("under", {}) if e_on() and cfg.zr_e_cut_on else {}, _under_voids())
	_sync_plate(list)
	if motion != null:
		motion.walls_shown()  # art lane B: the move's walls on the rooms just shown


## Art (RC3 plate view): lays the plate dress (CityNetrunPlate) on build's street run once per run and pose (hover and
## re-layouts keep it): the section with a hole for each underground room shown, the shop band skipping the frontage rooms'
## storefronts, the roof props and the street look. Off the plate path it is cleared.
func _sync_plate(list: Array[Dictionary]) -> void:
	if plate == null:
		return
	if run.is_empty() or frontage.is_empty() or not frontage.has("mid") or lot_active():  # PZ2B: the kit is the street (no shop band)
		plate.clear()
		_plate_key = ""
		return
	var slots: Array[Dictionary] = []
	var boxes: Array[Dictionary] = []
	var ids: Array = []
	for e: Dictionary in list:
		var rec: Dictionary = _recs.get(int(e["id"]), {})
		var slot: Dictionary = rec.get("slot", {})
		if not slot.is_empty():
			var sl: Dictionary = slot.duplicate()
			sl["kit"] = false
			slots.append(sl)
		else:
			boxes.append(e["box"])
		ids.append(int(e["id"]))
	var key: String = "%s/%s/%s" % [String(run.get("run_id", "")), str((frontage["cam"] as CityIsoCamera).target), str(ids)]
	if key == _plate_key and plate.shown:
		return
	_plate_key = key
	plate.show(gs.city, run, frontage, slots, boxes, true)


## The links between the rooms in frame as lines on the road (BStreetRooms.link_path), in the ring grammar: walked lime (wide),
## you -> next amber (the hovered one pink, wide), ahead white dashes, cut off grey; before the first step, the street's start
## to each option in amber. Siblings (the links out of one room) take lanes side by side across the road.
func _links3d(s: StreetState, reach: Dictionary) -> Array[Dictionary]:
	var cfg: CityConfig = CityView3D.CONFIG
	var ground: Callable = _city.model.ground_at if _city != null and _city.model != null else Callable()
	var out: Array[Dictionary] = []
	if not run.is_empty():
		return _walks3d(s, reach)
	for node in s.nodes():
		if not _rects.has(node.id):
			continue
		var outs: Array = []
		for l in node.links:
			if _rects.has(l):
				outs.append(l)
		IdSort.sort_ids(outs)
		for k in outs.size():
			var l: int = int(outs[k])
			var lane: float = (float(k) - float(outs.size() - 1) * 0.5) * cfg.zr_link_lane_bu
			var col: Color = Color(DIM * DIM_K * DIM_K, 1.0)
			var w: float = cfg.zr_link_w_bu
			var dash: float = 0.0
			if s.path.has(node.id) and s.path.has(l):
				col = Palette.CELL_ACID
				w = cfg.zr_link_w_hi_bu
				lane = 0.0
			elif node.id == s.pos:
				col = PUNK if l == hover_room else Palette.CRT_AMBER
				w = cfg.zr_link_w_hi_bu if l == hover_room else cfg.zr_link_w_bu
			elif reach.has(node.id) and reach.has(l):
				col = Color(INK * DIM_K * DIM_K, 1.0)  # ahead: quieter than the live links (the shader draws no alpha)
				dash = cfg.zr_link_dash_bu
			out.append({"pts": BStreetRooms.link_path(cfg, _poly, _recs[node.id], _recs[l], ground, cfg.zr_link_lift_bu, lane),
				"col": col, "width": w, "dash": dash})
	if s.pos < 0:
		var nx: Array = []
		for id in next_ids():
			if _rects.has(id):
				nx.append(id)
		IdSort.sort_ids(nx)
		for k in nx.size():
			var id: int = int(nx[k])
			var lane0: float = (float(k) - float(nx.size() - 1) * 0.5) * cfg.zr_link_lane_bu
			out.append({"pts": BStreetRooms.link_path(cfg, _poly, {}, _recs[id], ground, cfg.zr_link_lift_bu, lane0),
				"col": PUNK if id == hover_room else Palette.CRT_AMBER,
				"width": cfg.zr_link_w_hi_bu if id == hover_room else cfg.zr_link_w_bu, "dash": 0.0})
	return out


## Art (RC3 plate view): the links of build's run (`run.links`, [node, option] by id) between the rooms in frame as the plate
## draws them: lit walkways and stairs along the frontage (BStreetRooms.walk_path between the two rooms' boxes), in the ring
## grammar (walked lime, you -> next amber / the hovered pink, ahead white dashes, cut off grey); before the first step the
## options' rooms are lit amber with no walkway in.
func _walks3d(s: StreetState, reach: Dictionary) -> Array[Dictionary]:
	var cfg: CityConfig = CityView3D.CONFIG
	var out: Array[Dictionary] = []
	var en: bool = e_on()
	if en and not cfg.zr_e_walkways:
		return out
	if cfg.zr_b4_on and not cfg.zr_b4_walkways and not en:
		return out  # art lane A (B4): the route is the overlay's marks (NetrunB4Marks), not lit walkways
	for pair: Array in run.get("links", []):
		var a: int = int(pair[0])
		var b: int = int(pair[1])
		if not _rects.has(a) or not _rects.has(b):
			continue
		var ra: Dictionary = _recs.get(a, {})
		var rb: Dictionary = _recs.get(b, {})
		# a walkway only between two rooms on one level of the plate (both in the frontage, or both in the section's slots):
		# a link between levels or off the run would cut diagonally across the street and the city behind
		if BStreetStage.plate_level(ra) == "" or BStreetStage.plate_level(ra) != BStreetStage.plate_level(rb):
			continue
		var ba: Dictionary = ra.get("box", {})
		var bb: Dictionary = rb.get("box", {})
		var col: Color = Color(DIM * DIM_K * DIM_K, 1.0)
		var dash: float = 0.0
		if en:
			# art lane A (netrun E): lit catwalks in the state colours, ahead fading by steps, cut off unlit (not drawn)
			var st: StringName = NetrunB4Marks.link_state(s, a, b, reach, hover_room)
			var lk: float = NetrunELight.link_k(cfg, st, NetrunELight.steps_to(s, b))
			if st == &"" or lk <= 0.0:
				continue
			out.append({"pts": BStreetRooms.walk_path(cfg, ba, bb), "walk": true, "col": Color(NetrunStreetInk.color_of(st) * lk, 1.0),
				"dash": 0.0, "a": a, "b": b})
			continue
		if s.path.has(a) and s.path.has(b):
			col = Palette.CELL_ACID
		elif a == s.pos:
			col = PUNK if b == hover_room else Palette.CRT_AMBER
		elif reach.has(a) and reach.has(b):
			col = Color(INK * DIM_K, 1.0)
			dash = cfg.zr_link_dash_bu
		else:
			continue  # cut off: the rooms' rings say it; no walkway (the plate's links stay quiet)
		out.append({"pts": BStreetRooms.walk_path(cfg, ba, bb), "walk": true, "col": col, "dash": dash})
	return out


## Art lane A (netrun E): the links drawn as walkways ("a-b" -> true): the 2D marks leave them out (no cable over a catwalk).
func _walk_keys(s: StreetState, reach: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if run.is_empty() or _city == null:
		return out
	for w: Dictionary in _walks3d(s, reach):
		if w.has("a"):
			out["%d-%d" % [int(w["a"]), int(w["b"])]] = true
	return out


## Art (RC3 plate view): the prisms the plate flattens: the foreground between the camera and the frontage (BStreetStage.
## foreground_keys) and build's near-side building cells (run.near_side.cells, BStreetStage.near_keys).
func _flat_keys() -> Dictionary:
	var cfg: CityConfig = CityView3D.CONFIG
	var keys: Dictionary = BStreetStage.foreground_keys(cfg, frontage, _city.model.prisms, cfg.zr_net_flat_margin_lots, not run.is_empty())
	if not run.is_empty():
		keys.merge(BStreetStage.near_keys(_city.model.prisms, (run.get("near_side", {}) as Dictionary).get("cells", [])))
	if lot_active():
		keys.merge(CityNetrunLot.foreground(cfg, lot.frame, _city.model.prisms, lot.win))  # PZ2B: nothing between the lot camera and the run
	return keys


## Art: points the city at `cam`. The first in-street pose of a street plays the zoom from the city view down to it
## (CityZoomToRun over the jack-in's dive; the rooms show when it lands); a later step (or a re-layout) seats the pose at
## once. The zoom room's building and its options' buildings are kept out of the occluder melt.
func _seat_city(s: StreetState, rooms: Dictionary) -> void:
	zoom_node = BStreetStage.zoom_room(s)
	var rec: Dictionary = rooms.get(zoom_node, {})
	zoom_lot = rec.get("lot", Vector2i.ZERO)
	if in_street and _city.zoom_street != null:
		_city.zoom_street.set_hosts(_host_keys(s, rooms))
	if _city.zoom_street != null:
		# the ruling: everything between the camera and the netrun frontage is flattened (the far skyline stays)
		var fl: Dictionary = _flat_keys() if in_street else {}
		if plate != null:
			plate.show_hqs()
			if in_street and not run.is_empty():
				plate.hide_hqs(fl)
		if in_street and not run.is_empty():
			# the plate's flatten line (the netrun frontage): the neon and props standing in front of it go too
			var cfg: CityConfig = CityView3D.CONFIG
			var mid: Vector2 = frontage["mid"]
			var lk: Vector2 = frontage["look"]
			var fw: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + lk * 0.5)
			var lw: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + lk * 1.5) - fw
			var ln := Vector2(lw.x, lw.z).normalized()
			_city.zoom_street.set_flatten(fl, Vector4(fw.x, fw.z, ln.x, ln.y), cfg.lot_bu)
			if plate != null and b4_on():
				plate.hide_landmarks_in_front(Vector4(fw.x, fw.z, ln.x, ln.y))  # art lane A (B4): no HQ rim over the street
		else:
			_city.zoom_street.set_flatten(fl)
	if _city.features != null:
		_city.features.visible = not in_street  # the elevated decks and pillars are foreground models too
	var key: String = "%d/%d/%d" % [s.seed, s.st, s.layers.size()]
	if zooming():
		zoom.final_cam = cam
	elif in_street and _zoomed_street != key:
		_zoomed_street = key
		if zoom != null and is_instance_valid(zoom):
			zoom.queue_free()
		zoom = CityZoomToRun.new()
		zoom.name = "CityZoomToRun"
		_city.add_child(zoom)
		zoom.finished.connect(_on_zoom_landed)
		if motion != null:
			motion.land()  # art lane B: the jack-in's dive: walls shut, no chrome until the entry beats (K_ENTRY on landing)
		if map_cam != null and CityView3D.CONFIG.zr_pz_on and CityView3D.CONFIG.zr_mo_dive_band_free:
			_city.band_lock = -1  # PZ1: the dive from the map's camera draws the city as the map does (the band comes back on landing)
		zoom.start(_city, zoom_lot, cam, map_cam)
		if _city.zoom_street != null:
			_city.zoom_street.set_hosts(_host_keys(s, rooms))  # start() set the lot's own street walls: ours are the rooms
			# PZ1: start() made the zoom node, after the flatten above found none: the band the landing sets, for its hand-over
			_city.zoom_street.land_flat = _flat_keys()
	else:
		_city.set_iso(cam)


## Art lane B: a room's front turned to (or from) bits in the jack's REVEAL or its reverse: the bits over its place on screen.
func _on_front_turned(id: int, closing: bool) -> void:
	if fronts_fx != null and is_instance_valid(fronts_fx) and motion != null:
		fronts_fx.front(motion.room_px(id, size), closing)


## Art lane B: the jack-out's dive back leaves the street look (the plate dress) for the city's night grade, as the jack-in's dive.
func _on_dive_back() -> void:
	if _city != null and CityView3D.CONFIG.zr_mo_dive_band_free:
		_look_snap()  # PZ1: the street's look dissolves into the dive's
		_city.band_lock = -1
	if plate != null:
		plate.clear()
		_plate_key = ""
	if _city != null and _city.zoom_street != null:
		_city.zoom_street.dive_hide = true  # PCN1 NR14: as the jack-in's dive, no building between the camera and the street
		# PZ1: it starts on the landed street's set and hands over to the corridor (the jack-in's landing reversed)
		_city.zoom_street.land_amt = CityZoomTo.land_blend(CityView3D.CONFIG, 1.0)


## PZ1: the city's last picture before a band switch (the dive's free band <-> the street's netrun band: LOD, grade), laid
## over the new one and dissolved out over `zr_pz_look_fade_k` x pcn1_land_hold, so the look changes without a jump.
func _look_snap() -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	var dur: float = Motion.seconds_live(&"pcn1_land_hold") * cfg.zr_pz_look_fade_k
	if not cfg.zr_pz_on or map_cam == null or dur <= 0.0 or not BStreetMotion.animates() or _tex == null \
			or not _tex.visible or _city == null or DisplayServer.get_name() == "headless":
		return
	# the last frame on screen (the city's picture through its finish; the finish shader keeps its alpha whole, so the
	# raw city picture under it could not fade), cut to this view
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	var vr: Rect2 = get_viewport().get_visible_rect()
	var k: Vector2 = Vector2(img.get_size()) / vr.size.max(Vector2.ONE)
	var gr: Rect2 = get_global_rect()
	var cut := Rect2i(Vector2i((gr.position - vr.position) * k), Vector2i(gr.size * k)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if not cut.has_area():
		return
	if cut.size != img.get_size():
		img = img.get_region(cut)
	if _snap != null and is_instance_valid(_snap):
		_snap.queue_free()
	_snap = TextureRect.new()
	_snap.name = "PzLookSnap"
	_snap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_snap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_snap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_snap.stretch_mode = TextureRect.STRETCH_SCALE
	_snap.texture = ImageTexture.create_from_image(img)
	add_child(_snap)
	move_child(_snap, _tex.get_index() + 1)
	_snap_s = dur
	_snap_left = dur


var _snap: TextureRect = null
var _snap_s: float = 0.0
var _snap_left: float = 0.0


func _fade_snap(d: float) -> void:
	if _snap == null:
		return
	_snap_left -= d
	if _snap_left <= 0.0 or not is_instance_valid(_snap):
		if is_instance_valid(_snap):
			_snap.queue_free()
		_snap = null
		return
	_snap.modulate.a = smoothstep(0.0, 1.0, _snap_left / maxf(_snap_s, 0.001))


func _on_zoom_landed() -> void:
	_plate_off = false
	if _city != null and is_instance_valid(_city):
		_look_snap()
		_city.band_lock = CityLod.Band.NETRUN  # PZ1: the dive freed it (CityZoomToRun.dress holds it for the street)
	# PCN1 (CY5 beats 8-12): on the plate the swap itself is the reveal: the landed 3D street holds on its facades, they break into
	# bits that reveal the plate's rooms, the pen traces them, the stickers slap on, then interaction (the LANDED street's
	# K_ENTRY landed at once). Off the plate (no stage), the 3D street's own REVEAL / MARK / ZOOM.
	var on_lot: bool = lot_active()
	var swap: bool = cine != null and BStreetMotion.animates() and (stage_on() or on_lot) and motion != null \
		and motion.mode == CityZoomMotion.Mode.LANDED and not (zoom != null and is_instance_valid(zoom) and zoom.skipped)
	if on_lot and not swap:
		lot.set_walls(1.0)  # PZ2F: no arrival (no animation, or a press landed the dive): the walls open at once
	if swap:
		cine.plate = null
		cine.stage = lot_marks if on_lot else null
		cine.walls = lot if on_lot else null
		if not cine.done.is_connected(_on_cine_done):
			cine.done.connect(_on_cine_done)
		cine.arrive()  # before the layout, so the stage's first lay keeps the 3D street and the pen and stickers hidden
	_place()
	if swap:
		return
	if motion != null and motion.mode == CityZoomMotion.Mode.LANDED:
		motion.play(CityZoomMotion.K_ENTRY)  # art lane B: REVEAL, MARK, ZOOM (v6 T1)
		if zoom != null and is_instance_valid(zoom) and zoom.skipped:
			motion.complete_motion()  # PCN1: the press that landed the dive lands the arrival too


## PCN1: the arrival landed (interaction on: the street's entry lands at once) or the departure did (the plate stays off).
func _on_cine_done(k: StringName) -> void:
	if k == BStreetCine.K_ARRIVE:
		if motion != null and motion.mode == CityZoomMotion.Mode.LANDED:
			motion.play(CityZoomMotion.K_ENTRY)
			motion.complete_motion()
		_place()
	elif k == BStreetCine.K_DEPART:
		_plate_off = true
		_place()


## PCN1 (NR14 beats 1-3, a coroutine): the street's departure before the jack-out's zoom: the pen wipes, the walls seal with
## rising bits, the plate breaks back into the 3D street. Returns true when a press skipped it (the caller lands the rest at
## once). Off the plate or with no animation: nothing plays (the plate just goes).
func depart() -> bool:
	if cine != null and lot_active():
		# PZ2F (S6): on the netrun lot the pen wipes, the stickers peel and the rooms' walls seal back in the 3D street
		cine.plate = null
		cine.stage = lot_marks
		cine.walls = lot
		if not cine.done.is_connected(_on_cine_done):
			cine.done.connect(_on_cine_done)
		cine.depart()
		if cine.playing():
			await cine.done
		return cine.skipped
	if cine != null:
		cine.walls = null
	if cine == null or not stage_on() or _stage_tex == null:
		_plate_off = true
		_place()
		return false
	cine.plate = _stage_tex
	cine.stage = stage
	if not cine.done.is_connected(_on_cine_done):
		cine.done.connect(_on_cine_done)
	if _tex != null:
		_tex.visible = true  # PZ1: the 3D street under the dissolving plate (it was hidden under the plate: black under the bits)
	cine.depart()
	if cine.playing():
		await cine.done
	return cine.skipped


## PTFIX1 B1: the street is arriving: the dive plays, or it has landed and the entry beats that open the rooms have not finished.
func arriving() -> bool:
	return zooming() or (motion != null and (motion.mode == CityZoomMotion.Mode.LANDED or motion.kind == CityZoomMotion.K_ENTRY))


## True while the zoom from the city view to the street plays (the rooms show when it lands).
func zooming() -> bool:
	return zoom != null and is_instance_valid(zoom) and zoom.playing


## PZ1: sets the map's live camera the jack's dive starts from and its dive back lands on (null: the lot's city pose).
func set_map_cam(c: CityIsoCamera) -> void:
	map_cam = c.copy() if c != null else null
	if motion != null:
		motion.map_cam = map_cam


## PZ1: where the street's camera is on the jack's zoom path (0 = the map's camera, 1 = the street pose): the jack-in's dive
## while it plays (0 while it holds for the city; `jack_in`), the jack-out's dive back (and the map's camera it landed on;
## not `jack_in`); -1 outside it.
func dive_share(jack_in: bool = true) -> float:
	if jack_in:
		return zoom.progress() if zooming() else -1.0
	if motion != null:
		return motion.dive_back_share()
	return -1.0


## PZ1: the street city's camera now (null without a city).
func city_cam() -> CityIsoCamera:
	return _city.iso if _city != null and is_instance_valid(_city) else null


## The prisms of the counted rooms' buildings (prism key -> true): the subject of the in-street frame, never melted.
func _host_keys(s: StreetState, rooms: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if _city == null or _city.model == null:
		return out
	var cells: Array[Rect2i] = []
	var ids: Array[int] = BStreetStage.counted(s)
	for id in s.path:
		ids.append(int(id))
	if not run.is_empty():
		out.merge(CityNetrunPlate.frontage_hosts(CityView3D.CONFIG, _city.model, gs.city, run))
	var off: Array = frontage.get("off", [])
	for id in ids:
		if off.has(id):
			continue  # a room off the faced frontage stands in the flattened foreground (reported, not kept)
		var r: Dictionary = rooms.get(id, {})
		if not r.is_empty():
			cells.append(r["cell"])
	# PERF5f: the prisms standing on a room's lots, from the prism index (a prism intersects a cell when it covers one of its lots)
	var pgrid := CityPrismGrid.of(CityView3D.CONFIG, _city.model)
	for c in cells:
		for ly in range(c.position.y, c.end.y):
			for lx in range(c.position.x, c.end.x):
				for n: int in pgrid.at_lot(Vector2i(lx, ly)):
					out[int((_city.model.prisms[n] as Dictionary)["key"])] = true
	return out


## Screen px (of this view) of a world point under `cam`: the live Camera3D's projection (CityView3D renders at art's
## reference width, scaled to the view) when the city shows `cam`, else BStreetStage.pose_px.
func _px_fn() -> Callable:
	var c3: Camera3D = _city.camera if _city != null and not zooming() else null
	if c3 != null and c3.projection == Camera3D.PROJECTION_FRUSTUM:
		c3 = null  # a lens-shifted frustum: unproject_position disagrees with the render maths (open), use pose_px
	var k: float = _view_size().x / maxf(float(_city.size.x), 1.0) if _city != null else 1.0
	var pose: CityIsoCamera = cam
	return func(w: Vector3) -> Vector2:
		if c3 != null and c3.is_inside_tree():
			return Vector2.INF if c3.is_position_behind(w) else c3.unproject_position(w) * k
		return BStreetStage.pose_px(pose, w)


## The part of the view the rooms are framed in (px): under the top bar, over the legend.
func safe_rect() -> Rect2:
	return safe_rect_of(_view_size())


## Netrun E8: the HUD panels over the street picture (BStreetHud.keep_out_rects), each grown zr_e_keep_out_pad_px.
func keep_out() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if hud != null:
		for r: Rect2 in hud.keep_out_rects():
			out.append(r.grow(CityView3D.CONFIG.zr_e_keep_out_pad_px))
	return out


## Netrun E8: the frame the E cameras fit the route in: `safe` above the street map (when the map's top lies inside it).
func e_fit_safe(safe: Rect2) -> Rect2:
	return BStreetStage.clear_of(safe, keep_out())


## The safe rect (px) of a view `vs` px big: under the top bar, over the legend (the frame the netrun camera fits the rooms in).
static func safe_rect_of(vs: Vector2) -> Rect2:
	var col: float = BStreetLook.column_w(vs) + BStreetLook.MARGIN  # SC5a: the HUD's right column
	return Rect2(SAFE_PAD, HEAD_H + SAFE_PAD, vs.x - SAFE_PAD * 2.0 - col, vs.y - HEAD_H - LEGEND_H - SAFE_PAD * 2.0)


## The screen rect of room `id` (art seam).
func room_rect(id: int) -> Rect2:
	return _rects.get(id, Rect2())


## The screen outline of room `id`'s real building on the ground (empty in golden mode; art seam).
func room_footprint(id: int) -> PackedVector2Array:
	return _feet.get(id, PackedVector2Array())


## RC2: true when room `id` is an underground room (below grade under open land; `gs.room_lot(id).depth_bu` is its depth).
## Art seam: the transparent-foreground cut over underground rooms only (DECISIONS 2026-11-16).
func is_underground(id: int) -> bool:
	return gs != null and bool(gs.room_lot(id).get("underground", false))


## The ids of the rooms the runner may enter now.
func next_ids() -> Array[int]:
	var out: Array[int] = []
	if gs == null or gs.c.street == null:
		return out  # the street is over (the view stays up while it leaves)
	for n in gs.c.street.next_nodes():
		out.append(n.id)
	return out


## The room under `p`: the next rooms first (the ones a click can take), then the rest; of those whose marker holds `p`,
## the nearest center (ties by id).
func _room_at(p: Vector2) -> int:
	if lot_active() and lot.motion_running():
		return -1  # PZ2F: the lot camera glides; its rects are laid again (with the pen) once it lands
	var nx: Array[int] = next_ids()
	var rest: Array = []
	for id in _rects.keys():
		if not nx.has(int(id)):
			rest.append(id)
	IdSort.sort_ids(rest)
	for group in [nx, rest]:
		var best: int = -1
		var best_d: float = INF
		for id in group:
			var r: Rect2 = _rects.get(id, Rect2())
			if r.has_area() and r.grow(4.0).has_point(p):
				var d: float = r.get_center().distance_squared_to(p)
				if d < best_d:
					best_d = d
					best = int(id)
		if best >= 0:
			return best
	return -1


func _web_input(e: InputEvent) -> void:
	if motion != null and motion.playing():
		return  # art lane B: no picks while the camera moves
	var wb := e as InputEventMouseButton
	if wb != null and wb.pressed and motion != null and look_3d() and not zooming() \
			and (wb.button_index == MOUSE_BUTTON_WHEEL_UP or wb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		wheel_zoom(wb.button_index == MOUSE_BUTTON_WHEEL_UP)
		return
	if in_city_view():
		set_pen_room(-1)
		return  # PTC1 NR9: from the city only the wheel (back in) does anything
	if e is InputEventMouseMotion:
		var h: int = _room_at((e as InputEventMouseMotion).position)
		set_hover(h if next_ids().has(h) else -1)
		set_pen_room(h)
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var id: int = _room_at(mb.position)
		if id >= 0:
			if marks != null:
				marks.lift_room(id)   # STFX5: the picked room's sticker lifts
			click_room(id)


## PTC1 NR2 / NR3: the hover pen on room `id` (-1 = none): a loop round the room, its type written beside it, an arrow. Unhover
## wipes only this pen (its own set); every other mark stays.
func set_pen_room(id: int) -> void:
	if id == pen_room:
		return
	pen_room = id
	_lay_room_pen()


## Lays (or wipes) the hover pen of `pen_room` on its room rect.
func _lay_room_pen() -> void:
	if _hover_pen == null or not is_instance_valid(_hover_pen):
		_hover_pen = PencilSet.under(self)
		_hover_pen.name = "HoverPen"
	var n: StreetNodeState = gs.c.street.node(pen_room) if gs != null and gs.c.street != null and pen_room >= 0 else null
	# PTN1 NR17: no hover words on a room that already carries a sticker (YOU, the next rooms)
	if n == null or not _rects.has(pen_room) or has_room_sticker(pen_room):
		BHoverPen.clear(_hover_pen)
		return
	var r: Rect2 = _rects[pen_room]
	_hover_pen.begin()
	BHoverPen.lay(_hover_pen, BHoverPen.TAG, BWords.node_word(n.type), r.get_center(), r.size * 0.5, Rect2(Vector2.ZERO, _view_size()),
		GreasePencilMark.Ink.PLAN_NETRUN, false)
	_hover_pen.end()


## PTN1 NR17: whether room `id` wears a sticker (the room we stand in and the next rooms: the stage's YOU / room-word stickers).
func has_room_sticker(id: int) -> bool:
	return gs != null and gs.c.street != null and (id == gs.c.street.pos or next_ids().has(id))


## Hovers room `id` (only a next room lights; -1 = none).
func set_hover(id: int) -> void:
	id = id if next_ids().has(id) else -1
	if id != hover_room:
		hover_room = id
		_sync_hud()
		if _web != null:
			_web.queue_redraw()
		_sync_rooms3d()


## SC5a: the room the hover card shows (the hovered next room, else the only next room; -1 = none).
func card_room() -> int:
	if hover_room >= 0:
		return hover_room
	var nx: Array[int] = next_ids()
	return nx[0] if nx.size() == 1 else -1


## Hands the HUD the card room, the room GO takes and the hovered room.
func _sync_hud() -> void:
	if hud != null and gs != null and gs.c.street != null:
		var c: int = card_room()
		hud.set_focus(c, c, hover_room)
	if stage is NetrunKitStage:
		(stage as NetrunKitStage).set_hover(hover_room)


## GO (the key or ENTER): enters the card room.
func _on_go() -> void:
	var id: int = card_room()
	if id >= 0:
		click_room(id)


## PTC1 NR9: the mouse wheel (or G): out = the abbreviated zoom to the city (K_CITY_OUT, from the street or its node framing), in =
## from the city back to the street, else the node zoom. The run stays active; only between combats (a room's screen over the
## street, a combat pose or a playing move takes no wheel).
func wheel_zoom(in_: bool) -> void:
	if motion == null or gs == null or gs.c.street == null or motion.playing() or hud == null:
		return
	if hud.modulate.a < 0.5 and not in_city_view():
		return
	set_pen_room(-1)
	if in_city_view():
		if in_:
			motion.play(CityZoomMotion.K_CITY_IN)
	elif in_:
		frame_node(true)
	else:
		motion.play(CityZoomMotion.K_CITY_OUT)


## True while the street shows the city (the wheel's zoom out; the run is still active).
func in_city_view() -> bool:
	return motion != null and motion.mode == CityZoomMotion.Mode.CITY


## G: the wheel's zoom out to the city, or back.
func _on_grid() -> void:
	if motion != null and look_3d() and not zooming() and not motion.playing():
		wheel_zoom(in_city_view())


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or hud == null or not is_visible_in_tree():
		return
	if motion != null and motion.playing():
		return
	if hud.modulate.a < 0.5 and not in_city_view():
		return  # a room's screen is over the street
	if in_city_view() and k.keycode != KEY_G:
		return
	if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		_on_go()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_G:
		_on_grid()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_Z and e_on() and look_3d() and not zooming():
		set_close(not e_close)  # art lane A (netrun E): CLOSE-UP / OVERVIEW
		get_viewport().set_input_as_handled()


## Enter room `id` (the session refuses a room that is not next).
func click_room(id: int) -> void:
	intent.emit("go:%d" % id)


## The kind colour of room `node` (E5: red is reserved for damage and threat, so no kind is red: the final room takes the
## target's cool cyan, an elite or a rack the fight violet, its strength said in words).
static func kind_col(node: StreetNodeState) -> Color:
	if node.type == StreetNodeState.T_BOSS:
		return NetrunStreetInk.TARGET_E
	if node.type == StreetNodeState.T_SHOP:
		return Palette.RESIST_GOLD
	if node.type == StreetNodeState.T_EVENT:
		return TEAL
	return Palette.NEON_VIOLET


func _kind_col(node: StreetNodeState) -> Color:
	return kind_col(node)


func _draw_web() -> void:
	var s: StreetState = gs.c.street
	if s == null:
		return  # art lane B: the street over, still shown under the jack-out (T5)
	var font: Font = get_theme_default_font()
	var reach: Dictionary = BStreetStage.reach(s)
	var full: Array[int] = BStreetStage.counted(s)
	if marks != null:
		# N3D spike 3: the 3D stage's overlay (pencil and stickers) is the route's marks there
		# PZ2F: on the netrun lot the route's marks are the lot's (lot_marks)
		marks.show_marks(_b4_marks(s) if look_3d() and b4_on() and not (stage is NetrunN3dStage and stage_on()) and not lot_active() else {})
	if look_3d() and b4_on():
		# Art lane A (B4): the rooms are lit by state in the city, the route is NetrunB4Marks' (no word chips on the rooms)
		# SC5a merge: the legend / whole-street drawing moved to the HUD (BStreetHud), so the web draws nothing here
		return
	if look_3d():
		# Art (the integrated street): the rooms, links and rings are the city's (CityStreetRooms); only the words stay on top,
		# as small quiet chips (pass 5): the next rooms and the hovered one full, the rest quieter
		var nxt: Array[int] = next_ids()
		var placed: Array[Rect2] = []
		for node in s.nodes():
			var rt: Rect2 = _rects.get(node.id, Rect2())
			if rt.has_area() and (full.has(node.id) or node.id == hover_room):
				var loud: bool = node.id == hover_room or nxt.has(node.id)
				placed.append(_draw_chip(font, rt, BWords.node_word(node.type), _kind_col(node), loud, placed))
		return
	# The real street under the rooms (city mode): the netrun walks it to the site's door.
	if _street_px.size() > 1:
		_web.draw_polyline(_street_px, Color(TEAL, 0.45), 3.0)
	# The real buildings of the counted rooms (and the hovered one): their footprints on the ground, tied to the marker.
	for node in s.nodes():
		var fp: PackedVector2Array = _feet.get(node.id, PackedVector2Array())
		var r0: Rect2 = _rects.get(node.id, Rect2())
		if fp.size() < 3 or not (full.has(node.id) or node.id == hover_room):
			continue
		var rc: Color = PUNK if node.id == hover_room else RING_COL[BStreetStage.ring(s, node.id, reach)]
		var loop: PackedVector2Array = fp.duplicate()
		loop.append(fp[0])
		_web.draw_colored_polygon(fp, Color(rc, 0.16))
		_web.draw_polyline(loop, Color(rc, 0.9), 2.0)
		if r0.has_area():
			var foot_c: Vector2 = (fp[0] + fp[2]) * 0.5
			if is_underground(node.id):
				_web.draw_dashed_line(foot_c, r0.get_center(), Color(rc, 0.8), 2.0, 6.0)  # RC2: the shaft down to the room below grade
			else:
				_web.draw_line(foot_c, r0.get_center(), Color(rc, 0.6), 1.5)
	# Links (wax): walked lime, you -> next orange, ahead white dashes, cut off grey.
	for node in s.nodes():
		var a: Rect2 = _rects.get(node.id, Rect2())
		for l in node.links:
			var b: Rect2 = _rects.get(l, Rect2())
			if not a.has_area() or not b.has_area():
				continue
			var p0: Vector2 = a.get_center()
			var p1: Vector2 = b.get_center()
			if s.path.has(node.id) and s.path.has(l):
				_web.draw_line(p0, p1, Palette.CELL_ACID, 5.0)
			elif node.id == s.pos:
				_web.draw_line(p0, p1, Palette.CRT_AMBER, 4.0 if l == hover_room else 3.0)
			elif reach.has(node.id) and reach.has(l):
				_web.draw_dashed_line(p0, p1, Color(INK, 0.8), 2.0, 10.0)
			else:
				_web.draw_line(p0, p1, Color(DIM, 0.35), 1.5)
	if s.pos < 0:
		var entry: Vector2 = _street_px[0] if not _street_px.is_empty() else Vector2(0, 0)
		for id in next_ids():
			var b0: Rect2 = _rects.get(id, Rect2())
			if b0.has_area():
				_web.draw_line(entry if not _street_px.is_empty() else Vector2(0, b0.get_center().y), b0.get_center(), Palette.CRT_AMBER, 3.0)
	# The beam above the hovered next room.
	if hover_room >= 0 and _rects.has(hover_room):
		var hr: Rect2 = _rects[hover_room]
		_web.draw_line(Vector2(hr.get_center().x, HEAD_H), Vector2(hr.get_center().x, hr.position.y), Color(PUNK, 0.55), 4.0)
	for node in s.nodes():
		var r: Rect2 = _rects.get(node.id, Rect2())
		if not r.has_area():
			continue
		var rg: int = BStreetStage.ring(s, node.id, reach)
		var k: float = 1.0 if full.has(node.id) or rg == BStreetStage.Ring.WALKED else DIM_K
		if rg == BStreetStage.Ring.CUT:
			k *= DIM_K
		_web.draw_rect(r, Color(_kind_col(node).darkened(0.55), 0.9 * k))
		var ring_col: Color = RING_COL[rg]
		_web.draw_rect(r, Color(ring_col, k), false, 3.0 if full.has(node.id) else 1.5)
		if node.id == hover_room:
			_web.draw_rect(r.grow(5.0), Color(PUNK, 0.22))
			_web.draw_rect(r.grow(5.0), PUNK, false, 4.0)
		var word_col: Color = Color(INK, k)
		var fs_px: int = UiTheme.font_px(UiTheme.CAPTION)
		if full.has(node.id) or node.id == hover_room:
			_draw_tag(font, r, BWords.node_word(node.type), k)
		else:
			_web.draw_string(font, r.position + Vector2(3, r.size.y * 0.5 + fs_px * 0.35), BWords.node_word(node.type).left(1),
				HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 4, fs_px, word_col)
		if node.id == s.pos:
			_web.draw_circle(r.position + Vector2(r.size.x - 8, 8), 6.0, Palette.CELL_ACID)


## True when the rooms are drawn in the city (art, the integrated street): the city is drawn and framed on the real street.
func look_3d() -> bool:
	return _city != null and cam != null and _poly.size() > 1


# ---------------------------------------------------------------- art lane B: the street camera's moves (hooks only)

## Art lane B: the street chrome's alpha (everything but the city and its picture: the top bar, tags, legend and the room web).
## Below half it takes no picks (a room's screen over the street gets every click).
func set_chrome_alpha(a: float) -> void:
	for ch in get_children():
		if not _keep(ch) and ch is CanvasItem:
			(ch as CanvasItem).modulate.a = a
		if ch is BaseButton:
			(ch as BaseButton).disabled = a < 0.5
	if hud != null:
		hud.set_enabled(a >= 0.5)  # SC5a: the HUD's keys take no picks under a room's screen
	# PTC1 NR9: in the wheel's zoom to the city (and while it plays) the kit stage's picture fades with the chrome and the 3D city
	# shows under it; the web keeps the wheel (in = back to the street)
	var city_pose: bool = motion != null and (motion.mode == CityZoomMotion.Mode.CITY or motion.kind == CityZoomMotion.K_CITY_OUT
		or motion.kind == CityZoomMotion.K_CITY_IN)
	if _stage_tex != null and is_instance_valid(_stage_tex) and not plate_hidden():
		_stage_tex.modulate.a = a if city_pose else 1.0
		if city_pose and _tex != null:
			_tex.visible = true
	if _web != null:
		_web.mouse_filter = Control.MOUSE_FILTER_STOP if a >= 0.5 or in_city_view() else Control.MOUSE_FILTER_IGNORE
		# the tags and the whole-street strip are laid on the framing shown: hidden while the camera moves
		_web.visible = not zooming() and (motion == null or not motion.playing())


## Art lane B: true when the street can stay under a room's screen and move its camera into the room (T2 / T4): the city is
## drawn on the in-street pose and the move is there.
func can_dock() -> bool:
	return motion != null and look_3d() and in_street and not zooming()


## PERF5g: true while a room's board covers the street (the city behind it draws at a lower rate).
func set_under_room(on: bool) -> void:
	var n: int = CityView3D.CONFIG.under_room_render_step if on else 1
	if _city != null:
		_set_life(on and n == RenderStep.FROZEN)  # LIFE1: the picture holds, the moving lights stay live over it
		_city.set_render_step(n)
	if _stage_step == null:
		_stage_step = RenderStep.new()
	_stage_step.apply(stage if on else null, n)  # the kit stage's layers (street, rooms, sky) too


## LIFE1: the city's moving lights draw live over the held picture (additive, under the board's blur); off: the live city again.
func _set_life(on: bool) -> void:
	_city.set_life_overlay(on)
	if _life_tex != null:
		_life_tex.queue_free()
		_life_tex = null
	if not on:
		return
	var cfg: CityConfig = CityView3D.CONFIG
	_life_tex = TextureRect.new()
	_life_tex.name = "StreetCityLife"
	_life_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_life_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_life_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_life_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_life_tex.texture = _city.life_texture()
	_life_tex.modulate.a = cfg.life_alpha
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_life_tex.material = add
	add_child(_life_tex)
	move_child(_life_tex, _tex.get_index() + 1)


## Art lane B: the node zoom: `in_` true frames the current node close (the zoom room: the current room, before the first step
## the first option), false goes back to the street wide.
func frame_node(in_: bool) -> void:
	if motion == null or gs == null or gs.c.street == null:
		return
	if in_:
		motion.play(CityZoomMotion.K_NODE_IN, BStreetStage.zoom_room(gs.c.street))
	else:
		motion.play(CityZoomMotion.K_NODE_OUT)


## Art (pass 5): the room's word chip (`word`, kind colour `kc`) centred over its rect `r` (under it when a chip in `placed`
## is there), full when `loud`, else quieter (CityConfig zr_net_tag_*). Returns the chip's rect.
func _draw_chip(font: Font, r: Rect2, word: String, kc: Color, loud: bool, placed: Array[Rect2]) -> Rect2:
	var cfg: CityConfig = CityView3D.CONFIG
	var fs_px: int = maxi(1, roundi(UiTheme.font_px(UiTheme.CAPTION) * cfg.zr_net_tag_font_k))
	var pad: float = cfg.zr_net_tag_pad_px
	var bar: float = cfg.zr_net_tag_bar_px
	var tw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_px).x + bar + pad * 2.0
	var th: float = fs_px + pad
	var at := Vector2(r.get_center().x - tw * 0.5, r.position.y - th - cfg.zr_net_tag_gap_px)
	var tag := Rect2(at, Vector2(tw, th))
	for p: Rect2 in placed:
		if p.intersects(tag):
			tag.position.y = r.end.y + cfg.zr_net_tag_gap_px
			break
	var a: float = 1.0 if loud else cfg.zr_net_tag_quiet_a
	_web.draw_rect(tag, Color(PANEL, cfg.zr_net_tag_panel_a * a))
	_web.draw_rect(Rect2(tag.position, Vector2(bar, tag.size.y)), Color(kc, a))
	_web.draw_string(font, tag.position + Vector2(bar + pad, fs_px + pad * 0.5 - 1.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_px,
		Color(INK, a))
	return tag


## The word tag of a room beside its rect `r` (alpha `k`).
func _draw_tag(font: Font, r: Rect2, word: String, k: float) -> void:
	var fs_px: int = UiTheme.font_px(UiTheme.CAPTION)
	var tw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_px).x + 10.0
	var tag := Rect2(Vector2(r.end.x + 4, r.get_center().y - (fs_px + 4) * 0.5), Vector2(tw, fs_px + 4))
	_web.draw_rect(tag, Color(PANEL, 0.85 * k))
	_web.draw_string(font, tag.position + Vector2(4, fs_px - 1), word, HORIZONTAL_ALIGNMENT_LEFT, tag.size.x - 6, fs_px, Color(INK, k))
