class_name BRaidView
extends BView
## Campaign B raid screen (S8c; raids PROVISIONAL): four steps over the session's raid side (BCampaignRaid) on the 3D
## city at raid zoom. (1) BRIEF: the intercepted work order (the waves as pictures, routes, entry, target, Heat mark),
## defense slots, evacuate, credits to bring, DEPLOY. (2) PLAN: the shop (buy / reroll / sell / merge / mods / devices /
## train / talents, prices, refusals red with the reason before the press), weapons docked on the slots near each
## operative's post (pick a weapon, its slots light, the dock radius shows; place on a lit slot), undo inside the
## round, restart the raid, SEND IT. (3) PLAYBACK: the round's tick frames on the board (units, shots, kills with who
## did them, chain callouts), step / play / end. (4) AFTERMATH: the result as facts (BRaidFacts), relic and talent
## picks, CONTINUE. Every placement question goes through BRaidPlaceModel (v42 route slots change only that).
## Art's raid look (RaidLookSkin, scripts/ui/raid/look) dresses the seams after each rebuild; Tab held unfolds the order.
## Art seams (named nodes): `RaidCity` (CityView3D) + `RaidCityPicture`, `RaidBoard` (BRaidBoard), `WorkOrder`
## (BRaidWorkOrder), `CrewPanel`, `StepPanel`, `RaidStrip`, `Primary`, `FactsPanel`.

## A refusal found by the view itself (a slot the held piece may not take), worded by the rules.
signal refused(text: String)
## The player asked to restart the raid from its first move (BGame.restart; not a move).
signal restart_requested
## The player opened the HQ workshop (BGame.open_hq; the briefing and the aftermath, where the workshop's moves are
## legal: the page's bot buys devices and slots there).
signal hq_requested

const STEP_BRIEF := "brief"
const STEP_PLAN := "plan"
const STEP_PLAYBACK := "playback"
const STEP_AFTER := "after"
const REF_SIZE := Vector2(1280, 686)
const LEFT_W := 250.0
const RIGHT_W := 370.0
const STRIP_H := 64.0
const ORDER_MAX_H := 230.0
const PLAYBACK_MOTION := &"raid_move"
## SC2 round bar: the playback speed of its 2x button (a multiple of the motion entry's pace; view only).
const PLAY_FAST := 2.0
## SC2 FIELD SUPPLY / RESUPPLY tiles (B-107 raid_b / raid_d): a tile's size and its pictogram's.
const TILE_SIZE := Vector2(164, 44)
const TILE_ICON := Vector2(56, 30)
## SC4c: a supply tile's hero pictogram (square: the glyph fills its short side), the unplaced-items tray's tile and glyph.
const TILE_HERO := Vector2(34, 34)
const TRAY_TILE := Vector2(54, 54)
const TRAY_ICON := Vector2(38, 38)
## SC4c: the gap under the work order card and between floating panels; the inset from the screen edge for the corner buttons.
const PANEL_GAP := 16.0
## SC4c: the room kept under the right column for SEND IT and its key hint.
const SIDE_FOOT := 92.0
const EDGE_INSET := 24.0
## SC5c (designer B5 hybrid, 1920 x 1080 reference scaled by the view's width): the corp card's top (under the host's menu
## row), the right column's x / width / rows (INVENTORY, UNDO + Z, SEND IT), the gap above the shelf, the key that undoes.
const REF_W := 1920.0
const CARD_TOP := 52.0
const CARD_RIGHT := 20.0
const COL_X := 1612.0
const COL_W := 288.0
const INV_Y := 900.0
const INV_H := 44.0
const UNDO_Y := 956.0
const SHELF_GAP := 8.0
## SC5f: the upgrades block (mods / RARE / FORTIFY / TRAIN) is secondary: its keyline alpha, its tile word's size; the Undo
## control's size at the 1920 reference (px) and the key caps' edge.
const UPGRADES_EDGE_ALPHA := 0.4
const UPGRADES_WORD_PX := UiTheme.LABEL
const UNDO_SIZE := Vector2(112, 40)
const UNDO_DISABLED_ALPHA := 0.55
const TEXT_KEY := Palette.TEXT_MID
const UNDO_KEY := KEY_Z
## SC4c: the floating panels are translucent glass over the full-bleed city (alpha of the panel fill).
const GLASS_ALPHA := 0.72
## SC4c: the held piece's sticker follows the cursor at this scale of its tray tile, and snaps to a hovered cell.
const HELD_SCALE := 1.3
const HELD_TILT_DEG := -7.0
const HELD_SHADOW_ALPHA := 0.75
const HELD_SHADOW_PX := 10
const HELD_BADGE_SHARE := 0.55
## SC5h: the held sticker hangs below and left of the pointer (its top right corner at the cursor plus this gap, px), so the slot
## under the pointer and the TARGET chip beside it stay visible.
const HELD_CURSOR_GAP := Vector2(-18, 22)
## RH2: the UPGRADES tab inside the shelf (1920 reference px): columns, a chip's size, the gap, the chip's name / price sizes,
## the class badge / glyph, and the shelf width (in offer tiles) the tab asks for.
const UPG_COLS := 3
const UPG_CHIP := Vector2(300, 52)
const UPG_NAME_MIN_W := 150.0
const UPG_GAP := 8.0
const UPG_NAME_PX := 20
const UPG_PRICE_PX := 22
const UPG_ICON_PX := 36.0
const UPG_REFUSED_ALPHA := 0.5
const UPG_TILES_WIDE := 7
## SC2b: the after-action report's value column is at least this wide (a long value wraps inside it).
const REPORT_VALUE_W := 170.0
## Critic r1 (raid 3, r3_aftermath): the report is a sheet centred on the board, tilted this far (deg), sized to its
## contents (no scrollbar while it fits the screen less this margin, px).
const REPORT_TILT := -1.5
const REPORT_MARGIN := 24.0

## View selections (never game state): the held piece, the playback frame, the last round whose playback closed.
var held: String = ""
## SC4f: the dev strip is shown (BGame sets it): RESTART RAID and the planning forecast chips (HOLDS / FALLS / HQ) draw only then.
var dev: bool = true
var tick: int = 0
var playing: bool = false
## The playback's pace (1 or PLAY_FAST; the round bar's 1x / 2x).
var play_speed: float = 1.0
var seen_round: int = -1
## Credits to bring at DEPLOY (the briefing's spin box).
var bring: int = -1
## Controls by move id or control id (tests, keys).
var buttons: Dictionary = {}
var board: BRaidBoard = null
var order: BRaidWorkOrder = null
var model: BRaidPlaceModel = null
var _city: CityView3D = null
var _tex: TextureRect = null
var _preview: BRaidState = null
var _preview_key: String = ""
var _play_t: float = 0.0
var _grounded: bool = false
## The raided place (lots), cached per raid (the land search runs once).
var _lot := Vector2.ZERO
## RC1b: the briefing's route line (board-local px) and its layer.
var route_px: PackedVector2Array = PackedVector2Array()
var _route_line: Control = null
var _lot_key: String = ""
## B-108 (art lane B): the camera `_place` last seated on the raid city (the stop seam's when no city renders).
var _seated: CityIsoCamera = null
## Critic r5: the city's facade quiet the view set last (RaidLook.plan_quiet of the step; 1.0 = untouched).
var quiet_now: float = 1.0
## RS1b pass 10: the room round the primary verb's sticker inside its plate (1920 reference px).
const PRIMARY_PAD := 14.0
## Raid op id -> crew id (crew_ids), cached per shown state and round.
var _crew_ids: Dictionary = {}
var _crew_key: String = ""
## SC5c: the shelf, the roster and the corp card (HUD controls), and the offers seen this round (a bought one stays a BOUGHT
## cut-out: "w:<slot>" / "d:<slot>" -> offer key; reset on a new round or a reroll).
var shelf: BRaidShelf = null
var roster_row: BRaidRoster = null
var corp_card: BRaidCorpCard = null
var _offer_memo: Dictionary = {}
var _offer_memo_key: String = ""
## SC2b: the aftermath whose report has slid in (it slides once per aftermath).
## SC4c: the resupply's inventory tray is open (a view selection kept across rebuilds).
var _inv_open: bool = false
## SC4c: the held piece's sticker over the map (follows the cursor, snaps to a hovered cell).
var _held_sticker: Control = null
## SC5h: a pointer position (view px) a capture or a test stands the held sticker on; INF = the real pointer.
var pointer_seam: Vector2 = Vector2(INF, INF)
## RAIDUX1: the refusal of the last refused placement, shown at the cursor (`refusal_text`) for REFUSAL_SECS (`_refusal_left`).
var refusal_text: String = ""
var _refusal_left: float = 0.0
var _refusal_tip: PanelContainer = null
## RAIDUX1: the SEND IT question (undocked weapons) while it is open.
var send_dialog: ConfirmDialog = null
## RAIDUX1: how long a refusal stays at the cursor (s), its lettering (px at the 1920 reference), the gap to the cursor.
const REFUSAL_SECS := 2.5
const REFUSAL_PX := 20.0
const REFUSAL_W := 300.0
const REFUSAL_GAP := Vector2(18.0, 18.0)
## RAIDUX1: the words (TextDb keys) of a refusal that has none from the rules, of a press off the grid, of the SEND IT question.
const WORDS_NO_REASON := "Not there."  # TR
const WORDS_OFF_GRID := "Not a cell. Click a lit one."  # TR
const WORDS_SEND_ONE := "1 weapon will not fire. Send anyway?"  # TR
const WORDS_SEND_MANY := "%d weapons will not fire. Send anyway?"  # TR

## RH2: which tab of the shelf's supply section is open (BRaidShelf.TAB_OFFERS / TAB_UPGRADES), kept across rebuilds.
var supply_tab: String = BRaidShelf.TAB_OFFERS
var _report_key: String = ""
## M9RAIDEND: the raid's end moment over the map (BRaidEnd) and the aftermath it was last played for (once per aftermath).
var end_moment: BRaidEnd = null
var _end_key: String = ""
var _report_tw: Tween = null
var _report_bg: Control = null

## Art's raid look on the seams (scripts/ui/raid/look): dressed after each rebuild, its pencil laid once a frame.
var skin: RaidLookSkin = null
## SC2: the raid moments over the view (stop banner, stickers, HQ tape, round bar; BRaidMoments), rebuilt with it.
var moments: BRaidMoments = null
## A-196 raid noir stage (integration, behind RaidLook.noir): the dedicated 3D stage built from the real raid and city
## map, and its picture under the board (null when the switch is off or nothing renders).
var noir_stage: RaidNoirStage = null
var _noir_tex: TextureRect = null
var _noir_tags: RaidNoirTags = null
## A-196 blend (RaidLook noir_mode plan_only): the blend's clock (s, < 0 = none), its way (true = into the noir
## stage), its two camera poses, and which side the last placement showed (-1 = none yet, 0 live, 1 noir).
var _blend_t: float = -1.0
var _blend_to_noir: bool = false
var _blend_from: CityIsoCamera = null
var _blend_to: CityIsoCamera = null
var _last_noir: int = -1
## A-203 holo mode (RaidLook noir_mode "holo"): the holoboard share shown (0 = the city view, 1 = the holoboard), the
## transition's clock (s, < 0 = none) and its ends, the two seated poses (city, holoboard), the player's pan of the city
## view (world BU), the execution view toggle (true = the city view), the drag in progress, the verdict beat's key,
## the lanes' host, the execution overlay and the stage picture's grade.
var _holo: float = 0.0
var _holo_t: float = -1.0
var _holo_from: float = 0.0
var _holo_to: float = 0.0
var _holo_seen: bool = false
var _cam_c: CityIsoCamera = null
var _cam_h: CityIsoCamera = null
var _holo_rt: Dictionary = {}
var pan_off: Vector3 = Vector3.ZERO
var exec_city: bool = false
var _drag_from: Vector2 = Vector2.INF
var _dragging: bool = false
var _verdict_key: String = ""
## The intel lane counts per stop (kept while a held piece hides the lane chips).
var _lane_counts: Dictionary = {}
var _reveal_key: String = ""
var _holo_lanes: Control = null
var feed: RaidFeedLayer = null
var _pic_mat: ShaderMaterial = null
const FEED_SHADER := preload("res://shaders/raid_noir/raid_feed.gdshader")
const GHOST_SHADER := preload("res://shaders/raid_noir/raid_ghost_city.gdshader")
const GHOST_LIGHTS_SHADER := preload("res://shaders/raid_noir/raid_ghost_lights.gdshader")
## A-204 pass 11: the live city's lights added over the holoboard (the lit city under the holo).
var _ghost_lights: TextureRect = null
var _zone_cache: Dictionary = {}
const LANE_SHADER := preload("res://shaders/raid_noir/intel_lane.gdshader")


## The raid look (made on first use).
func look_skin() -> RaidLookSkin:
	if skin == null:
		skin = RaidLookSkin.make(self)
	return skin


## Critic r2 raid (B5 / B3): the raid city's picture (the skin grades it; null headless or before the city is made,
## and on the noir stage, which grades itself).
func city_picture() -> TextureRect:
	# A-204 pass 11: the holo mode's color city carries its own ghost grade (the skin's spot grade stays off it);
	# A-205: with the holoboard off the live view's own grade is back
	if noir_stage_on() and not board_off():
		return null
	return _tex if _tex != null and is_instance_valid(_tex) else null


## A-196: true when the raid shows on the noir stage (RaidLook.noir and a renderer).
func noir_stage_on() -> bool:
	if noir_stage == null or not is_instance_valid(noir_stage):
		return false
	return blending() or _noir_wanted()


## A-196 blend: the step shown wants the noir stage (always in the full mode; the briefing and planning only in
## plan_only).
func _noir_wanted() -> bool:
	if not RaidLook.shared().noir_plan_only():
		return true
	var sp: String = step()
	return sp == STEP_BRIEF or sp == STEP_PLAN


## A-196 blend: true while the blend between the noir stage and the live view runs.
func blending() -> bool:
	return _blend_t >= 0.0


## A-196: the 2D noir side version (RaidNoirLayer, the city's noir grade): noir on without a stage renderer.
func noir_2d() -> bool:
	return RaidLook.shared().noir() and noir_stage == null


## A-203: true when the raid shows in the holo mode (the city view and the holoboard on the noir stage).
## A-203 pass 9: true when foes show in the raiding corp's own ink (RaidNoirStageLook hostile_corp_color, or the
## capture override), false = the fixed hostile ink.
func hostile_corp_on() -> bool:
	return RaidNoirStageLook.shared().hostile_corp_color if RaidNoirStageLook.hostile_override < 0 else RaidNoirStageLook.hostile_override == 1


func holo_on() -> bool:
	return noir_stage != null and is_instance_valid(noir_stage) and RaidLook.shared().noir_holo()


## A-204: the stop markers and labels show on the briefing, planning and execution (the result's own stop chips carry
## the stops after).
func tags_wanted() -> bool:
	return step() in [STEP_BRIEF, STEP_PLAN, STEP_PLAYBACK]


## A-204: true when the holo mode's city view is the live color raid city (RaidNoirStageLook holo_city_live); the
## noir stage then shows only the holoboard, over the city dimmed to its ghost.
func live_city() -> bool:
	return holo_on() and _city != null and RaidNoirStageLook.shared().holo_city_live


## A-205: true when planning and the default execution view are the live raid view's own overhead pose (the
## holoboard off: RaidNoirStageLook holo_board_on false).
func board_off() -> bool:
	return live_city() and not RaidNoirStageLook.shared().holo_board_on


## A-203: the holoboard share the step wants: the briefing and the result on the city view, planning on the
## holoboard, execution on the holoboard unless toggled to the city view.
func holo_goal() -> float:
	match step():
		STEP_PLAN:
			return 1.0
		STEP_PLAYBACK:
			return 0.0 if exec_city else 1.0
	return 0.0


## A-203: true while the city view / holoboard transition runs.
func holo_moving() -> bool:
	return _holo_t >= 0.0


## A-203: the holoboard share now (0 = the city view).
func holo_share() -> float:
	return _holo


## A-203 execution: flips between the holoboard and the city view (the V key and the HUD's VIEW button).
func toggle_exec_view() -> void:
	if step() != STEP_PLAYBACK or not holo_on():
		return
	exec_city = not exec_city
	_place()


## A-203: pans the city view so the picture moves by `delta_px` (a drag's motion), the target kept inside the city's
## lots. Only on the city view (not the holoboard, not while the transition runs).
func pan_city(delta_px: Vector2) -> void:
	if not holo_on() or _cam_c == null or holo_moving() or _holo > 0.0 or holo_goal() > 0.0:
		return
	var c: CityIsoCamera = _cam_c.copy()
	c.target += pan_off
	var mid: Vector2 = c.viewport * 0.5
	var d: Vector3 = c.unproject(mid - delta_px) - c.unproject(mid)
	d.y = 0.0
	var t: Vector3 = _cam_c.target + pan_off + d
	var cfg: CityConfig = CityView3D.CONFIG
	if gs.city != null:
		var lk: RaidNoirStageLook = RaidNoirStageLook.shared()
		var cr: Rect2 = Rect2(gs.city.rect).grow(-lk.pan_margin_lots)
		var lot: Vector2 = CityIsoCamera.world_to_lot(cfg, t)
		lot = lot.clamp(cr.position, cr.end)
		var tw: Vector3 = CityIsoCamera.lot_to_world(cfg, lot)
		t = Vector3(tw.x, t.y, tw.z)
	pan_off = t - _cam_c.target
	_holo_step()


## B-108 seam (art lane B; morning item 12.2's default: the city provides the stop positions, the view draws them):
## the raid city's stop positions on this view (BRaidView-local px), from the city's own camera and ground over its
## picture's rect; without a rendering city (headless) from the camera `_place` seated. Null before the first `_place`.
func city_stops() -> CityStopSeam:
	if _seated == null or board == null or not is_instance_valid(board):
		return null
	var r := Rect2(board.position, board.size)
	# A-196: the noir stage is drawn from the seated camera itself, on flat ground
	if noir_stage_on():
		return CityStopSeam.make(CityView3D.CONFIG, _seated, Callable(), r)
	if _city != null and is_instance_valid(_city) and _city.iso != null:
		return _city.stop_seam(r)
	return CityStopSeam.make(CityView3D.CONFIG, _seated, Callable(), r)


## MotionSkip (ANIM-R6 D7, `register_passive`): true while the after-action report is still on its way in.
func motion_running() -> bool:
	return _report_tw != null and _report_tw.is_valid() and _report_tw.is_running()


## MotionSkip: the report lands at once (any press another helper takes).
func complete_motion() -> void:
	if _report_tw != null and _report_tw.is_valid():
		_report_tw.kill()
	_report_tw = null
	if _report_bg != null and is_instance_valid(_report_bg):
		Motion.settle(_report_bg, ^"position")


func _ready() -> void:
	MotionSkip.register_passive(self)
	if CityView3D.can_render():
		_city = CityView3D.new()
		_city.name = "RaidCity"
		_city.band_lock = CityLod.Band.RAID
		add_child(_city)
		var net: Node3D = _city.layer(&"network")
		if net != null:
			net.visible = false
		_tex = TextureRect.new()
		_tex.name = "RaidCityPicture"
		_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tex.stretch_mode = TextureRect.STRETCH_SCALE
		_tex.texture = _city.get_texture()
		add_child(_tex)
		move_child(_tex, 0)
		_city.model_ready.connect(_on_model_ready)
		if RaidLook.shared().noir():
			noir_stage = RaidNoirStage.new()
			add_child(noir_stage)
			_noir_tex = TextureRect.new()
			_noir_tex.name = "RaidNoirPicture"
			_noir_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_noir_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_noir_tex.stretch_mode = TextureRect.STRETCH_SCALE
			_noir_tex.texture = noir_stage.get_texture()
			add_child(_noir_tex)
			move_child(_noir_tex, 1)
			_noir_tags = RaidNoirTags.new()
			if RaidLook.shared().noir_holo():
				# A-204: the tags are the view's own layer over the picture (the picture fades out on the color city)
				add_child(_noir_tags)
			else:
				_noir_tex.add_child(_noir_tags)
			if RaidLook.shared().noir_holo():
				# A-203: the stage picture's grade (holoboard projection / drone feed), the lanes over it, the overlay
				_pic_mat = ShaderMaterial.new()
				_pic_mat.shader = FEED_SHADER
				_noir_tex.material = _pic_mat
				_holo_lanes = Control.new()
				_holo_lanes.name = "RaidHoloLanes"
				_holo_lanes.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(_holo_lanes)
				move_child(_holo_lanes, _noir_tex.get_index() + 1)
				move_child(_noir_tags, _holo_lanes.get_index() + 1)
				_ghost_lights = TextureRect.new()
				_ghost_lights.name = "RaidGhostLights"
				_ghost_lights.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_ghost_lights.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				_ghost_lights.stretch_mode = TextureRect.STRETCH_SCALE
				_ghost_lights.texture = _city.get_texture()
				var glm := ShaderMaterial.new()
				glm.shader = GHOST_LIGHTS_SHADER
				_ghost_lights.material = glm
				_ghost_lights.visible = false
				add_child(_ghost_lights)
				move_child(_ghost_lights, _noir_tex.get_index() + 1)
				feed = RaidFeedLayer.new()
				feed.view = self
				add_child(feed)
			_tex.visible = false
	resized.connect(_place)


## PHB1: a HUD notebook (ROSTER / ARCHIVE) is open: the playback waits (set by the dock; the round resumes where it stood).
var books_open: bool = false


## PHB1 look-up seam: [kind, id] of the raid unit icon under the global point `g` (the corp card's unit row), empty when none.
func lookup_at(g: Vector2) -> PackedStringArray:
	if corp_card != null and is_instance_valid(corp_card):
		return corp_card.lookup_at(g)
	return PackedStringArray()


func _process(delta: float) -> void:
	_follow_held()
	_tick_refusal(delta)
	if holo_on():
		_holo_process(delta)
		_rv5_process(delta)
	if blending():
		_blend_t += delta * Motion.speed
		_blend_apply()
	look_skin().flush()  # many rebuilds / ticks within one frame lay the look's pencil once
	if _city != null and not _grounded and _city.model != null:
		_grounded = true
		_place()
	if playing and step() == STEP_PLAYBACK and not books_open:
		_play_t += delta * Motion.speed * play_speed
		var e: UiMotionEntryData = Motion.entry(PLAYBACK_MOTION)
		if _play_t >= (e.duration if e != null else 0.5):
			_play_t = 0.0
			if tick + 1 < _frames().size():
				set_tick(tick + 1)
			else:
				playing = false
				_rebuild()


## Tab held unfolds the work order (set 7), at rest and with a piece held; released, it folds back. Read before the
## GUI so focus navigation does not take it.
func _input(e: InputEvent) -> void:
	# A-203: a drag on the city view pans it (a press that moves under `pan_drag_min_px` stays a click)
	if holo_on() and is_visible_in_tree():
		var mb := e as InputEventMouseButton
		if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and holo_goal() == 0.0 and _holo == 0.0:
				_drag_from = mb.position
				_dragging = false
			elif not mb.pressed:
				if _dragging:
					get_viewport().set_input_as_handled()
				_drag_from = Vector2.INF
				_dragging = false
		var mm := e as InputEventMouseMotion
		if mm != null and _drag_from != Vector2.INF and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			if not _dragging and mm.position.distance_to(_drag_from) >= RaidNoirStageLook.shared().pan_drag_min_px:
				_dragging = true
			if _dragging:
				pan_city(mm.relative)
				get_viewport().set_input_as_handled()
	var k := e as InputEventKey
	if k == null or k.echo or k.keycode != KEY_TAB or not is_visible_in_tree():
		return
	look_skin().set_open(k.pressed)
	_fold_order()
	get_viewport().set_input_as_handled()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE and held != "":
		hold("")
		accept_event()
	elif k.keycode == UNDO_KEY and buttons.has("undo") and not (buttons["undo"] as Button).disabled:
		(buttons["undo"] as Button).pressed.emit()
		accept_event()
	elif k.keycode == KEY_SPACE and buttons.has("Primary") and not (buttons["Primary"] as Button).disabled:
		(buttons["Primary"] as Button).pressed.emit()
		accept_event()
	elif k.keycode == KEY_C and holo_on() and step() == STEP_PLAYBACK:
		toggle_exec_view()
		accept_event()


## True when the 3D city is drawn (headless: always).
func city_built() -> bool:
	return _city == null or _city.built()


## The step shown: brief, plan, playback or after.
func step() -> String:
	match gs.c.screen:
		BCampaignState.SCREEN_BRIEF:
			return STEP_BRIEF
		BCampaignState.SCREEN_AFTER:
			return STEP_AFTER
	var ev: Variant = gs.c.rev
	if ev is Dictionary and int(ev.get("round", -1)) != seen_round and not (ev.get("frames", []) as Array).is_empty():
		return STEP_PLAYBACK
	return STEP_PLAN


## The raid state the board shows: the raid, or at the briefing the raid the deploy would build (read only).
func shown_state() -> BRaidState:
	if gs.c.rs != null and gs.c.screen != BCampaignState.SCREEN_BRIEF:
		return gs.c.rs
	var key: String = "%s/%s/%s" % [str(gs.c.rctx.get("seed")), str(gs.c.rctx.get("slots")), str(gs.c.bench)]
	if _preview == null or key != _preview_key:
		_preview = gs.raid.brief_preview()
		_preview_key = key
	return _preview


## Seam for the look (A-135 gap 1): raid op id -> campaign crew id (BOperativeState.id) of the raid shown. The raid
## numbers its ops in the order of the roster the rules hand over (BCampaignRaid.raid_crew, RaidSetup._roster); an
## op whose callsign does not match its roster place is matched by callsign in the crew; -1 = none.
func crew_ids() -> Dictionary:
	var st: BRaidState = shown_state()
	var key: String = "%d/%s" % [st.get_instance_id(), str(st.d.get("round", 0))]
	if key == _crew_key:
		return _crew_ids
	var roster: Array = gs.raid.raid_crew() if gs.c.rctx.get("route") != null else []
	var out: Dictionary = {}
	var ops: Array = st.d.get("ops", [])
	for i in ops.size():
		var o: Dictionary = ops[i]
		var cid: int = -1
		if i < roster.size() and String((roster[i] as Dictionary).get("cs", "")) == String(o["cs"]):
			cid = int((roster[i] as Dictionary)["id"])
		else:
			for x in gs.c.crew:
				if (x as BOperativeState).cs == String(o["cs"]):
					cid = (x as BOperativeState).id
					break
		out[int(o["id"])] = cid
	_crew_ids = out
	_crew_key = key
	return out


## The crew id of raid op `op_id` (-1 = none; A-135 gap 1).
func crew_id_of(op_id: int) -> int:
	return int(crew_ids().get(op_id, -1))


## Seam for the look (A-135 gap 4): the corp of this campaign (BCampaignState.corp, lower case, as the look's icon
## sets name it); "" when the campaign names none (the look keeps its default).
func raid_corp() -> StringName:
	return StringName(gs.c.corp.to_lower()) if gs != null and gs.c.corp != "" else &""


## Seam for the look (A-135 gap 3): a pressed roster gear tag holds that weapon, as the `Hold_` buttons do (planning
## only; pressing the held one drops it).
func hold_gear(pid: String) -> void:
	if step() != STEP_PLAN or pid == "":
		return
	hold("" if held == pid else pid)


## Seam for the look (A-135 gap 5): the aftermath's facts as data (BRaidFacts.data; FactsPanel meta "facts").
func facts_data() -> Dictionary:
	return BRaidFacts.data(gs.c.after, gs.c.crew) if not gs.c.after.is_empty() else {}


func _frames() -> Array:
	var ev: Variant = gs.c.rev
	return (ev as Dictionary).get("frames", []) if ev is Dictionary else []


func _keep(n: Node) -> bool:
	return n == _city or n == _tex or (n != null and (n == noir_stage or n == _noir_tex or n == _holo_lanes or n == feed or n == _noir_tags or n == _ghost_lights or n == _rv5_pen or n == _refusal_tip)) or look_skin().keeps(n)


func _rebuild() -> void:
	for ch in get_children():
		if not _keep(ch):
			bury(ch)
	buttons.clear()
	var st: BRaidState = shown_state()
	model = BRaidPlaceModel.make(st, gs.RK)
	if held != "" and (model.piece(held).is_empty() or step() != STEP_PLAN):
		held = ""
	var sp: String = step()
	if sp != STEP_PLAYBACK:
		playing = false
	board = BRaidBoard.new()
	board.name = "RaidBoard"
	board.gs = gs
	board.rs = st
	board.model = model
	board.held = held
	board.dim = sp == STEP_AFTER
	board.cell_pressed.connect(click_cell)
	board.noir = noir_stage_on()
	add_child(board)
	# RC1b: the briefing shows the raid's whole route on the real city (art seam `RaidRouteLine`).
	_route_line = Control.new()
	_route_line.name = "RaidRouteLine"
	_route_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_route_line.draw.connect(_draw_route)
	add_child(_route_line)
	if sp == STEP_PLAYBACK:
		tick = clampi(tick, 0, _frames().size() - 1)
		board.ev = gs.c.rev
		board.frame = _frames()[tick]
	_build_order(st)
	_build_crew(st)
	_build_strip(st)
	match sp:
		STEP_BRIEF:
			var bv: VBoxContainer = _panel("StepPanel", _side_rect())
			_build_brief(bv)
			_fit_panel(bv, _side_rect().size.y)
		STEP_PLAN:
			var pv: VBoxContainer = _panel("StepPanel", _side_rect())
			_build_plan(pv, st)
			_fit_panel(pv, _side_rect().size.y)
		STEP_AFTER:
			_build_after()
	_build_primary(sp, st)
	look_skin().dress()
	_build_hud(sp, st)
	# critic r1 (raid_10): the camera is seated (and the stop marks laid) before the moments read their stop anchors
	_place()
	_build_moments()
	_build_end(sp)
	# critic r1 (raid_11): the report page lies over the map's result stickers (the stamp no longer prints on it)
	var page: Node = get_node_or_null("FactsPanel")
	if page != null:
		move_child(page, -1)
	_build_held_sticker()


## M9RAIDEND: the end moment of the aftermath: the stamp, one line, the pen marks on the stops. It plays once per aftermath
## (a rebuild after a relic or talent pick shows its end state at once).
func _build_end(sp: String) -> void:
	end_moment = null
	if sp != STEP_AFTER or gs.c.after.is_empty():
		return
	var e := BRaidEnd.new()
	e.after = gs.c.after
	e.board = _free_rect()
	e.stops = gs.raid.route_banner().get("stops", [])
	e.anchor = func(i: int) -> Variant:
		var skin: Object = look_skin()
		return skin.call("stop_screen_pos", i) if skin != null and skin.has_method("stop_screen_pos") else null
	e.position = Vector2.ZERO
	e.size = _vs()
	add_child(e)
	var key: String = str((gs.c.after as Dictionary).hash())
	e.build(Motion.animating() and key != _end_key)
	_end_key = key
	end_moment = e


## The view's scale to the 1920 x 1080 reference of the B5 plates (SC5c).
func _u() -> float:
	return _vs().x / REF_W


## SC5c: the screen-anchored HUD of the B5 hybrid, laid after the look dressed the seams: the corp card (top right), the roster
## row of polaroids (top left), the one bottom shelf (planning). Art's folded order corner and crew stickers stay under them
## as seams (the Tab unfold, the aftermath's LEVEL UP / salvage); its strip is hidden while planning (the shelf and the card
## carry the credits and the round).
func _build_hud(sp: String, st: BRaidState) -> void:
	var u: float = _u()
	var sk: RaidLookSkin = look_skin()
	_fold_order()
	var strip: Control = get_node_or_null("RaidStrip") as Control
	if strip != null:
		strip.visible = sp != STEP_PLAN
	var cl: RaidCrewLook = sk.crew_look
	var after: bool = sp == STEP_AFTER
	if cl != null and is_instance_valid(cl):
		cl.visible = after
		var cp: Control = get_node_or_null("CrewPanel") as Control
		if cp != null:
			cp.mouse_filter = Control.MOUSE_FILTER_IGNORE if not after else Control.MOUSE_FILTER_STOP
	if cl != null and is_instance_valid(cl) and not after:
		roster_row = BRaidRoster.new()
		roster_row.name = BRaidRoster.NODE_NAME
		roster_row.rk = gs.RK
		add_child(roster_row)
		var holder: int = -1
		if held != "" and model != null:
			holder = crew_id_of(int(model.piece(held).get("owner", -1)))
		roster_row.show_roster(cl.roster, sk.crew_states, holder, u * RaidLook.shared().hud_card_k)  # RS1b pass 11
	var rows: Array = order.rows if order != null else []
	var rnd: int = clampi(maxi(1, _round_shown(st) if gs.c.screen != BCampaignState.SCREEN_BRIEF else 1), 1, maxi(1, rows.size()))
	var units: Array[Dictionary] = RaidLookMarks.round_units(rows[rnd - 1]) if rnd - 1 < rows.size() else ([] as Array[Dictionary])
	# RS1b pass 8 (judge raid_ig11): the plan's unit counts are on the map's lane chips only; the card folds
	if sp == STEP_PLAN and RaidLook.shared().intel_on_map_only:
		units = [] as Array[Dictionary]
	corp_card = BRaidCorpCard.new()
	# A-203 pass 9: the card's unit icons in the same ink as the board's foe tokens
	if holo_on() and not hostile_corp_on():
		corp_card.icon_corp = RaidNoirStageLook.shared().hostile_fixed_icons
	add_child(corp_card)
	# RS1b pass 11 (judge raid_ig14: "let the board breathe"): the card at RaidLook hud_card_k of its size
	var ck: float = RaidLook.shared().hud_card_k
	corp_card.early_to = RaidSetup.peek_last_round(st, gs.RK, gs.raid.wave_pre()) if gs.raid != null and gs.raid.wave_pre() > 0 else 0  # SV1: EARLY WARNING
	corp_card.show_card(String(raid_corp()), mini(rnd, _round_total(st)), _round_total(st), units, u * ck)  # RB1: the plan's round total
	corp_card.position = Vector2(_vs().x - CARD_RIGHT * u - BRaidCorpCard.PAPER_SIZE.x * u * ck, CARD_TOP)
	shelf = null
	if sp == STEP_PLAN and st.d.get("result") == null:
		_build_shelf(st, u)


## The work order's folded corner is the corp card now: art's order look shows only while Tab unfolds it.
func _fold_order() -> void:
	var sk: RaidLookSkin = look_skin()
	if sk.order_look != null and is_instance_valid(sk.order_look):
		sk.order_look.visible = sk.open


## The offers bought this round: "w:<slot>" / "d:<slot>" -> the offer's key. The rules null a bought slot, so the view
## remembers what stood there (a new round, a new raid or a reroll starts the memory again).
func _bought_offers(s: BRaidState) -> Dictionary:
	var key: String = "%s/%d/%s" % [str(gs.c.rctx.get("seed")), gs.c.raids.size(), str(s.d.get("round", 0))]
	if key != _offer_memo_key:
		_offer_memo = {}
		_offer_memo_key = key
	var out: Dictionary = {}
	for pair in [["w", "shop"], ["d", "dshop"]]:
		var offers: Array = s.d.get(pair[1], [])
		for i in offers.size():
			var slot: String = "%s:%d" % [pair[0], i]
			if offers[i] != null:
				_offer_memo[slot] = String(offers[i])
			elif _offer_memo.has(slot):
				out[slot] = _offer_memo[slot]
	return out


func _build_shelf(st: BRaidState, u: float) -> void:
	var resup: bool = RaidRolls.is_resupply(st)
	var offers: int = 0
	var bought: Dictionary = _bought_offers(st)
	for pair in [["w", "shop"], ["d", "dshop"]]:
		for o in st.d.get(pair[1], []):
			if o != null:
				offers += 1
	offers += bought.size()
	shelf = BRaidShelf.new()
	shelf.bought = bought
	shelf.upgrades = _build_upgrades_tab(st, gs.RK)
	if shelf.upgrades != null:
		offers = maxi(offers, UPG_TILES_WIDE)
	add_child(shelf)
	var sz: Vector2 = shelf.build(self, st, u, offers, resup)
	shelf.position = Vector2(BRaidShelf.MARGIN * u, _vs().y - (BRaidShelf.MARGIN + BRaidShelf.HEIGHT) * u)
	shelf.size = sz


## The LIFT move of placed piece `pid` as a button in `parent` (registered in `buttons`; the shelf's hidden seam).
func lift_button(parent: Control, pid: String) -> void:
	var lb: Button = _mv(parent, tr("LIFT"), model.lift_move(pid), {}, true)
	lb.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))


## SC4c: the held piece's sticker (its tray tile's glyph at HELD_SCALE) over the map; `_process` moves it.
func _build_held_sticker() -> void:
	_held_sticker = null
	if held == "" or model == null:
		return
	var pc: Dictionary = model.piece(held)
	if pc.is_empty():
		return
	var is_dev: bool = String(pc["kind"]) == BRaidPlaceModel.DEVICE
	var key: String = String(pc["key"])
	var col: Color = Palette.CRT_AMBER if is_dev else BRaidLook.weapon_color(gs.RK, key)
	if rv5_marks():
		_build_held_chip(key, is_dev, col)
		return
	var sz: Vector2 = TRAY_TILE * HELD_SCALE
	var pn := PanelContainer.new()
	pn.name = "HeldSticker"
	pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pn.custom_minimum_size = sz
	pn.size = sz
	pn.add_theme_stylebox_override("panel", BRewardLook.box(BRewardLook.BODY, BRewardLook.DIE_CUT, BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	var ic: Control = BHqLook.icon(gs.RK, key, is_dev, TRAY_ICON * HELD_SCALE, Color(col.lerp(Palette.PAPER, 0.6)))
	pn.add_child(ic)
	# SC5c: tilted, with a soft drop shadow and the owner's class badge on its left
	var held_box: StyleBoxFlat = BRewardLook.box(BRewardLook.BODY, BRewardLook.DIE_CUT, BRewardLook.EDGE_PX, BRewardLook.CORNER_PX)
	held_box.shadow_color = Color(BRewardLook.SHADOW, HELD_SHADOW_ALPHA)
	held_box.shadow_size = HELD_SHADOW_PX
	held_box.shadow_offset = BRewardLook.SHADOW_OFFSET
	pn.add_theme_stylebox_override("panel", held_box)
	var root := Control.new()
	root.name = "HeldRoot"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = sz
	root.pivot_offset = sz * 0.5
	root.rotation = deg_to_rad(HELD_TILT_DEG)
	root.add_child(pn)
	for po in model.posts():
		if int(po["oid"]) == int(pc["owner"]):
			var badge: Control = BHqLook.class_badge(String(po["cls"]), sz.y * HELD_BADGE_SHARE)
			badge.position = Vector2(-badge.size.x * 0.6, (sz.y - badge.size.y) * 0.5)
			root.add_child(badge)
	add_child(root)
	_held_sticker = root
	_follow_held()


## RV5 (A-211): the pointer carries a small item chip (RaidHoloLook drag_px, untilted, no badge or shadow); the tray
## slot shows IN HAND.
func _build_held_chip(key: String, is_dev: bool, col: Color) -> void:
	var px: float = RaidHoloLook.shared().drag_px * _u()
	var sz := Vector2(px, px)
	var pn := PanelContainer.new()
	pn.name = "HeldSticker"
	pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pn.custom_minimum_size = sz
	pn.size = sz
	pn.add_theme_stylebox_override("panel", BRewardLook.box(BRewardLook.BODY, BRewardLook.DIE_CUT, BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	pn.add_child(BHqLook.icon(gs.RK, key, is_dev, sz * 0.7, Color(col.lerp(Palette.PAPER, 0.6))))
	var root := Control.new()
	root.name = "HeldRoot"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = sz
	root.add_child(pn)
	add_child(root)
	_held_sticker = root
	_follow_held()


## Moves the held sticker: it hangs below and left of the pointer (HELD_CURSOR_GAP), never on it, so the slot under the pointer
## and the TARGET chip beside it stay visible (SC5h; the board's own hover marks the slot).
func _follow_held() -> void:
	if _held_sticker == null or not is_instance_valid(_held_sticker):
		return
	var at: Vector2 = get_local_mouse_position() if is_inf(pointer_seam.x) else pointer_seam
	if rv5_marks():
		# RV5: the small chip rides below right of the pointer (RaidHoloLook drag_off_px), always shown
		_held_sticker.position = at + RaidHoloLook.shared().drag_off_px * _u()
		_held_sticker.visible = true
		return
	_held_sticker.position = at + Vector2(-_held_sticker.size.x, 0.0) + HELD_CURSOR_GAP
	# RS1b pass 7 (judge raid_ig10): over a cell it may take, the board's see-through ghost stands in for the sticker
	_held_sticker.visible = not (board != null and is_instance_valid(board) and board.ghost_shown())


## The right column under the work order (the step panel, the aftermath's report).
func _side_rect() -> Rect2:
	var top: float = _card_bottom()
	return Rect2(_vs().x - RIGHT_W, top, RIGHT_W, _vs().y - top - _foot())


## SC5c: where the corp card (paper and its INTEL tab) ends: the column's panels start under it, never over the paper.
func _card_bottom() -> float:
	var ph: float = corp_card.size.y / maxf(_u(), 0.001) if corp_card != null and is_instance_valid(corp_card) else BRaidCorpCard.PAPER_SIZE.y + BRaidCorpCard.TAB_SIZE.y
	return CARD_TOP + ph * _u() + PANEL_GAP


## SC5c: what the bottom of the screen keeps for itself: the shelf (planning) or the raid strip.
func _foot() -> float:
	if step() == STEP_PLAN and shown_state().d.get("result") == null:
		return (BRaidShelf.MARGIN + BRaidShelf.HEIGHT + SHELF_GAP) * _u()
	return SIDE_FOOT


## SC2: the facts the moments layer draws (BRaidMoments.data), all read from the session's rules (BCampaignRaid
## route_banner and the aftermath record); nothing is computed here that the rules do not say.
func moments_data() -> Dictionary:
	var sp: String = step()
	var b: Dictionary = gs.raid.route_banner()
	var a: Dictionary = gs.c.after if sp == STEP_AFTER else {}
	var held_r: bool = String(a.get("grade", "")) == BCampaignRaid.GRADE_HELD
	var hq: int = gs.c.hq_hp
	var minus: int = 0
	if sp == STEP_AFTER and not a.is_empty():
		hq = int(a.get("hq0", hq))
		minus = int(a.get("hqDmg", 0))
	elif sp == STEP_PLAN and dev and b.has("reach_hq") and int(b["reach_hq"]) > 0:
		minus = int(b.get("hq_minus", 0))  # SC5f: the raid outcome forecast is dev-only (designer ruling), never on the player's HQ tape
	var st: BRaidState = shown_state()
	var out: Dictionary = {"step": sp, "banner": b, "banner_words": BWords.route_banner(b), "held": held_r, "after": a,
		"hq": hq, "hq_max": gs.c.hq_max, "hq_minus": minus, "heat": gs.c.heat, "heat_col": _heat_color(), "corp": String(raid_corp()),
		"credits": int(st.d.get("credits", gs.c.credits)) if sp == STEP_PLAN or sp == STEP_PLAYBACK else gs.c.credits,
		"board": _free_rect(), "side": _side_rect(), "dev": dev, "core": int(st.d.get("core", 0)), "core_max": st.lv.core}
	if sp == STEP_PLAYBACK:
		var ev: Dictionary = gs.c.rev
		var leaked: int = 0
		for p in ev.get("paths", []):
			leaked += int((p as Dictionary).get("leaked", 0))
		out["playback"] = {"round": round_counter().x, "rounds": round_counter().y, "tick": tick,
			"ticks": _frames().size(), "speed": play_speed, "playing": playing, "leaked": leaked,
			"hq_hit": gs.raid.hq_hit_for(leaked)}  # RB1: the HQ damage those units cost (capped), for the "HQ -n" chip
	return out


## The Heat band's color (the map's top rail: the band the Heat is in), for the raid's Heat chip.
func _heat_color() -> Color:
	var marks: Array[int] = []
	for m in gs.cr.heat_marks:
		marks.append(int(m))
	var band: int = HeatPoster.band_of(gs.c.heat, marks)
	return Palette.HEAT_BAND_COLORS[mini(band, Palette.HEAT_BAND_COLORS.size() - 1)]


## Lays the moments layer again (a rebuild, a new tick).
func _build_moments() -> void:
	if moments != null and is_instance_valid(moments) and moments.get_parent() == self:
		bury(moments)
	moments = BRaidMoments.new()
	moments.view = self
	moments.position = Vector2.ZERO
	moments.size = _vs()
	moments.data = moments_data()
	add_child(moments)
	moments.build()
	for id in moments.buttons:
		buttons[id] = moments.buttons[id]
	# RS1b pass 6: the board's core counter and the stop marks read the moments' CORE chip (and its rect)
	if board != null and is_instance_valid(board):
		board.queue_redraw()
	if look_skin() != null and look_skin().stop_layer != null and is_instance_valid(look_skin().stop_layer):
		look_skin().stop_layer.queue_redraw()


## The round bar's buttons (Call Down from BRaidMoments): < / > step a tick, 1x / 2x play at that pace (pressing the
## pace that plays pauses), END shows the last tick.
func round_bar(id: String) -> void:
	match id:
		"TickPrev":
			playing = false
			set_tick(tick - 1)
		"TickNext":
			playing = false
			set_tick(tick + 1)
		"TickPlay", "TickFast":
			var pace: float = PLAY_FAST if id == "TickFast" else 1.0
			playing = not (playing and play_speed == pace)
			play_speed = pace
			_play_t = 0.0
			_build_moments()
		"TickEnd":
			playing = false
			set_tick(_frames().size() - 1)


func _vs() -> Vector2:
	return size if size.x > 2.0 and size.y > 2.0 else REF_SIZE


## SC4c: the city and the board run full-bleed under the HUD (the panels float over them).
func _board_rect() -> Rect2:
	return Rect2(Vector2.ZERO, _vs())


## The free window (public for the look's marks: the stop chips keep inside it, clear of the panels and the strip).
func free_rect() -> Rect2:
	return _free_rect()


## Critic r3 (judge raid_ig2, B5): the window the plan step frames its stops in: the free window under the top banner
## (RaidLook plan_frame_top_px) and inside its sides (plan_frame_side_px).
func plan_frame_rect() -> Rect2:
	var lk: RaidLook = RaidLook.shared()
	var f: Rect2 = _free_rect()
	return Rect2(f.position + Vector2(lk.plan_frame_side_px, lk.plan_frame_top_px),
		f.size - Vector2(lk.plan_frame_side_px * 2.0, lk.plan_frame_top_px))


## SC4c: the window the panels leave free (the raid is framed in it, the moments are laid in it).
func _free_rect() -> Rect2:
	var v: Vector2 = _vs()
	return Rect2(LEFT_W, 0, v.x - LEFT_W - RIGHT_W, v.y - (_foot() if _foot() > SIDE_FOOT else STRIP_H))


## The raided place on the 3D city (lots; BRaidStage.target_lot on the city this view draws).
func target_lot() -> Vector2:
	if board == null or board.rs == null:
		return BRaidStage.view_lot(CityView3D.CONFIG)
	# RS1b pass 4: a stop route cuts each stop's grid at its own lots, so the stop and the grid's city origin are keyed
	# too (without them stops 2 and 3 kept stop 1's lot: the board, its routes and the camera stayed on the first stop)
	var key: String = "%s/%d/%d/%d/%s/%s" % [str(gs.c.rctx.get("seed")), gs.c.raids.size(), board.rs.grid.w, board.rs.grid.h,
		str(gs.c.rctx.get("stopIdx")), str(board.rs.grid.city.get("origin"))]
	if key != _lot_key:
		var plan: CityPlan = CityPlan.for_seed(_city.city_seed if _city != null else CityPlan.current_seed())
		_lot = BRaidStage.target_lot(CityView3D.CONFIG, plan, gs.c, board.rs.grid)
		_lot_key = key
	return _lot


## RC1b: the briefing's whole raid route on the campaign's real city (lot centers, source first; `g.city.route_polyline`),
## empty outside the briefing, for a site raid or in golden mode.
func route_lots() -> PackedVector2Array:
	var rt: Variant = gs.c.rctx.get("route")
	if step() != STEP_BRIEF or gs.city == null or not (rt is Dictionary) or not (rt as Dictionary).has("path") or gs.c.rctx.get("sr") != null:
		return PackedVector2Array()
	return gs.city.route_polyline((rt as Dictionary)["path"])


## Critic r1 (raid 5): the lots the camera frames at every step: the raid route's whole path (target, THEN, END . HQ),
## empty for a site raid or without a route.
## A stop route (the multi-stop raid: a site raid whose `path` is only its source; rctx `stops` and gs.city are not
## there in every save) is framed through its stops' cells (TARGET first, END . HQ last); otherwise the route's path.
func frame_lots() -> PackedVector2Array:
	# the stops where the skin draws them (RaidLookSkin.stop_cell: the campaign map's place, else the plan's station)
	var b: Dictionary = gs.raid.route_banner() if gs.raid != null else {}
	var ids: Array = b.get("stops", [])
	if ids.size() > 1:
		var out := PackedVector2Array()
		for i in ids.size():
			var cell: Rect2i = look_skin().stop_cell(String(ids[i]), i == int(b.get("stop", 1)) - 1)
			if cell.has_area():
				out.append(Vector2(cell.position) + Vector2(cell.size) * 0.5)
		if out.size() > 1:
			return out
	if gs.city == null:
		return PackedVector2Array()
	var rt: Variant = gs.c.rctx.get("route")
	if not (rt is Dictionary) or not (rt as Dictionary).has("path") or ((rt as Dictionary)["path"] as Array).size() < 2:
		return PackedVector2Array()
	return gs.city.route_polyline((rt as Dictionary)["path"])


func _draw_route() -> void:
	if route_px.size() < 2:
		return
	_route_line.draw_polyline(route_px, Color(PENCIL_RED, 0.35), 9.0)
	_route_line.draw_polyline(route_px, PENCIL_RED, 4.0)
	_route_line.draw_circle(route_px[0], 7.0, PENCIL_RED)
	var a: Vector2 = route_px[route_px.size() - 2]
	var b: Vector2 = route_px[route_px.size() - 1]
	var d: Vector2 = (b - a).normalized() if a != b else Vector2.RIGHT
	_route_line.draw_colored_polygon(PackedVector2Array([b + d * 12.0, b - d * 6.0 + d.orthogonal() * 9.0, b - d * 6.0 - d.orthogonal() * 9.0]), PENCIL_RED)


## The city's model is in: seat the camera on it, then lay the moments again on the stop marks it moved.
func _on_model_ready() -> void:
	_place()
	if gs != null and moments != null and is_instance_valid(moments):
		_build_moments()
		var page: Node = get_node_or_null("FactsPanel")
		if page != null:
			move_child(page, -1)


## Seats the camera on the raid grid and lays the board under it (Call Down from refresh / resize).
func _place() -> void:
	if gs == null or board == null or not is_instance_valid(board) or not (gs.c.screen in [BCampaignState.SCREEN_BRIEF, BCampaignState.SCREEN_RAID, BCampaignState.SCREEN_AFTER]):
		return
	var r: Rect2 = _board_rect()
	board.position = r.position
	board.size = r.size
	var cfg: CityConfig = CityView3D.CONFIG
	var g: RaidGrid = board.rs.grid
	var at: Vector2 = target_lot()
	# A-196 blend: the stage and the live view swap through the blend (plan_only); while it runs it owns the seats
	if noir_stage != null and is_instance_valid(noir_stage) and RaidLook.shared().noir_plan_only():
		var want: int = 1 if _noir_wanted() else 0
		if blending():
			return
		if _last_noir >= 0 and want != _last_noir and _seated != null and Motion.animating():
			_last_noir = want
			_start_blend(r, want == 1)
			return
		_last_noir = want
	if noir_stage_on():
		_place_noir(r)
		return
	_place_live(r)


## The live raid view's seat (the city's camera and grade, the board under it) for the picture `r`.
func _place_live(r: Rect2) -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	var g: RaidGrid = board.rs.grid
	var at: Vector2 = target_lot()
	if _noir_tex != null and is_instance_valid(_noir_tex):
		_noir_tex.visible = false
		noir_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _city != null:
		_city.covered = false
		_tex.visible = true
		_tex.modulate = Palette.WHITE_HOT
	var route: PackedVector2Array = route_lots()
	var fl: PackedVector2Array = frame_lots()
	var cam: CityIsoCamera = _live_camera(r)
	_seated = cam
	route_px = PackedVector2Array()
	for lp in route:
		route_px.append(cam.project(CityIsoCamera.lot_to_world(cfg, lp)))
	if _route_line != null and is_instance_valid(_route_line):
		_route_line.position = r.position
		_route_line.size = r.size
		_route_line.queue_redraw()
	board.centers = BRaidStage.centers(cfg, g, cam, at)
	board.polys = BRaidStage.polys(cfg, g, cam, at)
	# critic r5: quieter facades while planning (fewer, dimmer lit windows and signs; RaidLook plan_quiet_*), put back after.
	# The view's record is set whether or not a city renders (headless keeps none), so the step's value is always known.
	quiet_now = RaidLook.shared().plan_quiet(step())
	if _city != null:
		_tex.position = r.position
		_tex.size = r.size
		_city.set_view_size(Vector2i(r.size.round()))
		_city.set_iso(cam)
		# critic r5 (judge raid_ig4): no landmark light beam across the stops while planning (RaidLook plan_hide_landmark_beams)
		_city.set_landmark_beams(not (step() == STEP_PLAN and RaidLook.shared().plan_hide_landmark_beams))
		_city.set_building_quiet(quiet_now)
		# critic r6 (judge: bright off-target masses): the city's light strips and the landmarks' lit tops off the route are
		# hidden while planning (RaidLook plan_damp_*), shown again after
		var lkd: RaidLook = RaidLook.shared()
		var keep: Array[Vector3] = []
		for lp in fl:
			keep.append(CityIsoCamera.lot_to_world(cfg, lp))
		keep.append(CityIsoCamera.lot_to_world(cfg, at))
		_city.set_plan_damp(lkd.plan_damp_words if lkd.plan_damp_on and step() == STEP_PLAN else PackedStringArray(), keep,
			lkd.plan_damp_keep_bu)
		_city.set_water_foam(lkd.plan_foam_k if lkd.plan_damp_on and step() == STEP_PLAN else 1.0)
		# critic r1 (raid 4): the city steps back under the raid's marks (the tide raid's grade, TideLookData raid_grade_*)
		if _city.raid_grade_target() != (1.0 if RaidLook.shared().city_grade_under_marks else 0.0):
			_city.set_raid_grade(RaidLook.shared().city_grade_under_marks, TideLookData.shipped(), true)
	board.queue_redraw()
	look_skin().mark_dirty()


## The live raid view's camera for the picture `r` (the stop route framed in SC4c's free window; planning framed
## tighter on the stops). A-204: also the holo mode's color city pose.
func _live_camera(r: Rect2, plan_frame: bool = true) -> CityIsoCamera:
	var cfg: CityConfig = CityView3D.CONFIG
	var g: RaidGrid = board.rs.grid
	var at: Vector2 = target_lot()
	var route: PackedVector2Array = route_lots()
	var free: Rect2 = _free_rect()
	# critic r1 (raid 5): the whole stop route framed, inside SC4c's free window
	var cam: CityIsoCamera = BRaidStage.camera(cfg, g, free.size, at, frame_lots() if cfg.raid_fit_route_always else route)
	# critic r3 (judge raid_ig2, B5): planning frames the stops tighter (RaidLook plan_frame_*), under the top banner
	var lk: RaidLook = RaidLook.shared()
	var fl: PackedVector2Array = frame_lots()
	# A-204 pass 11: the holo mode's color city keeps the briefing's framing on every step (planning is the
	# holoboard), so the transition starts where the briefing left off
	if lk.plan_frame_on and plan_frame and step() == STEP_PLAN and fl.size() > 1:
		free = plan_frame_rect()
		cam = _plan_camera(cfg, g, r, free, at, fl)
		# RS1b pass 6 (judge raid_ig9, B5's scale): a compact raid's plan closes in on the target board
		if lk.plan_target_fill > 0.0 and not look_skin().compact_route().is_empty():
			fill_target(cfg, site_world(cfg, g, at), free.size, cam, lk.plan_target_fill, lk.plan_frame_min_ortho)
	# SC4c: framed in the free window, drawn on the full picture: the same px per world unit, the framed grid kept in the window
	cam.ortho *= r.size.x / free.size.x
	cam.viewport = r.size
	cam.pan_px(r.size * 0.5 - (free.position + free.size * 0.5))
	return cam


## A-204 pass 11: the zone ring's radius (world units) round the stop's centre: the farthest of the stop's cells (every
## piece's slots, the posts, the core) plus RaidNoirStageLook zone_margin_cells, cached per stop; the grid's half
## diagonal when there are no cells.
func zone_r_bu(cfg: CityConfig, g: RaidGrid, at: Vector2) -> float:
	var cell_bu: float = BRaidStage.cell_lots(cfg, g) * cfg.lot_bu
	var key: String = "%s|%s|%d" % [str(at), str(gs.c.rctx.get("seed")) if gs != null else "", g.cells.size()]
	if _zone_cache.has(key):
		return float(_zone_cache[key])
	var ids: Dictionary = {}
	if model != null:
		for pc in model.pieces():
			for c in model.slots(String(pc["id"])):
				ids[int(c)] = true
		for po in model.posts():
			ids[int(po["cell"])] = true
	ids[g.hq] = true
	var zc: Vector3 = CityIsoCamera.lot_to_world(cfg, at)
	var mx: float = -1.0
	for ci in ids.keys():
		if int(ci) < 0 or int(ci) >= g.cells.size():
			continue
		var cl: RaidGrid.Cell = g.cells[int(ci)]
		mx = maxf(mx, CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, cl.x, cl.y, at)).distance_to(zc))
	var out: float = cell_bu * Vector2(g.w, g.h).length() * 0.5 if mx < 0.0 else mx + cell_bu * RaidNoirStageLook.shared().zone_margin_cells
	if model != null and not ids.is_empty():
		_zone_cache[key] = out
	return out


## A-204: the live color city under the holo mode, seen through `cam` (its picture, view size and camera, with the
## live view's own step dressing: quiet facades, no landmark beams while planning, the grade under the marks).
func _live_city_seat(r: Rect2, cam: CityIsoCamera) -> void:
	_city.covered = false
	_tex.visible = true
	_tex.position = r.position
	_tex.size = r.size
	_city.set_view_size(Vector2i(r.size.round()))
	_city.set_iso(cam)
	_city.set_landmark_beams(not (step() == STEP_PLAN and RaidLook.shared().plan_hide_landmark_beams))
	_city.set_building_quiet(quiet_now)
	# pass 11: the briefing's city without the grade under the marks (its lights read)
	var graded: bool = RaidLook.shared().city_grade_under_marks and not (step() == STEP_BRIEF and RaidNoirStageLook.shared().live_brief_bright)
	if _city.raid_grade_target() != (1.0 if graded else 0.0):
		_city.set_raid_grade(graded, TideLookData.shipped(), true)
	# the ghost grade (lights kept over the diffuse base) is the picture's own material while the holoboard shows
	# (A-205: with the holoboard off the live view's own grade keeps the picture)
	if board_off():
		if _tex.material is ShaderMaterial and (_tex.material as ShaderMaterial).shader == GHOST_SHADER:
			_tex.material = null
	elif not (_tex.material is ShaderMaterial) or (_tex.material as ShaderMaterial).shader != GHOST_SHADER:
		var gm := ShaderMaterial.new()
		gm.shader = GHOST_SHADER
		_tex.material = gm


## A-196 raid noir stage: the stage camera (RaidNoirSeat.camera: N5's pose on the stop fought's board, perspective)
## seated for the picture `r`, the board's cells projected through it (so picking is the board's own, unchanged), and
## the stage built from the real raid once per route state (RaidNoirSpec over the campaign's city map). The live
## city stays made (its model, `city_built`) but is covered, so it does not render.
func _place_noir(r: Rect2) -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	var g: RaidGrid = board.rs.grid
	var at: Vector2 = target_lot()
	var lk: RaidNoirStageLook = RaidNoirStageLook.shared()
	var rt: Dictionary = RaidNoirSeat.route(self)
	# A-196 blend: the camera aims part way from the board to the stop fought's node, so it stays in frame
	var aim: Vector2 = at
	var cur_id: String = ""
	for s0: Dictionary in rt["stops"]:
		if int(s0["i"]) == int(rt["cur"]):
			cur_id = String(s0["id"])
	for nd0: Dictionary in rt["nodes"]:
		if String(nd0["id"]) == cur_id:
			var nc: Rect2i = nd0["cell"]
			aim = at.lerp(Vector2(nc.position) + Vector2(nc.size) * 0.5, lk.cam_node_pull)
	var cam: CityIsoCamera = _live_camera(r, false) if live_city() else RaidNoirSeat.camera(cfg, lk, aim, rt["in_dir"], r.size)
	if holo_on():
		cam = _holo_seat(cfg, lk, cam, rt, r)
	_noir_tex.visible = true
	_noir_tex.modulate = Palette.WHITE_HOT
	noir_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	noir_stage.set_blend(1.0)
	_seated = cam
	route_px = PackedVector2Array()
	if _route_line != null and is_instance_valid(_route_line):
		_route_line.queue_redraw()
	board.centers = BRaidStage.centers(cfg, g, cam, at)
	board.polys = BRaidStage.polys(cfg, g, cam, at)
	quiet_now = RaidLook.shared().plan_quiet(step())
	if live_city():
		_live_city_seat(r, cam)
	elif _city != null:
		_city.covered = true
		_tex.visible = false
	_noir_tex.position = r.position
	_noir_tex.size = r.size
	if not board_off():
		noir_stage.set_camera(cam, Vector2i(r.size.round()))
	var b: Dictionary = gs.raid.route_banner() if gs.raid != null else {}
	var key: String = "%s|%s|%s|%s|%s|%s" % [str(b.get("stops")), str(b.get("stop")), str(b.get("fell")), step(), str(at), str(gs.c.rctx.get("seed"))]
	# int14: the cells whose centre lot is open street (the others are drawn only while held, view-only)
	var on_street: Dictionary = {}
	if gs.city != null:
		for ci in g.cells.size():
			var cl0: RaidGrid.Cell = g.cells[ci]
			var lot: Vector2 = BRaidStage.cell_lot(cfg, g, cl0.x, cl0.y, at)
			if not lk.cell_street_only or RaidNoirSpec.is_street(gs.city, Vector2i(lot.floor())):
				on_street[ci] = true
	board.noir_street = on_street
	if gs.city != null and not noir_stage.has_key(key):
		noir_stage.zone_r = zone_r_bu(cfg, g, at)
		var keep := PackedVector2Array()
		for cl in g.cells:
			var cw: Vector3 = CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, cl.x, cl.y, at))
			keep.append(Vector2(cw.x, cw.z))
		var flat: Array[Rect2] = []
		var slots: Dictionary = {}
		for pc in model.pieces():
			for sc in model.slots(String(pc["id"])):
				slots[int(sc)] = true
		for sc2 in slots:
			if not on_street.has(int(sc2)):
				continue
			var cl2: RaidGrid.Cell = g.cells[int(sc2)]
			var a0: Vector3 = CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, cl2.x - 0.5, cl2.y - 0.5, at))
			var a1: Vector3 = CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, cl2.x + 0.5, cl2.y + 0.5, at))
			flat.append(Rect2(Vector2(minf(a0.x, a1.x), minf(a0.z, a1.z)), Vector2(absf(a1.x - a0.x), absf(a1.z - a0.z))).grow(-0.01))
		var spec: Dictionary = RaidNoirSpec.make(gs.city, cfg, lk, at, rt["legs"], rt["nodes"], cam.eye(), keep, flat)
		if board_off():
			noir_stage.tops_only(spec, key)
		else:
			noir_stage.build(spec, key)
	_noir_tags.position = r.position if holo_on() else Vector2.ZERO
	_noir_tags.size = r.size
	_noir_tags.tags = _noir_tag_list(cam, rt)
	var av: Array[Rect2] = []
	# pass 6: the board's cells only while the board shows (the briefing's city view hides it; its cells there are
	# not marks the labels must clear)
	var cells_on: bool = not holo_on() or board.holo_k > 0.0
	for pq: PackedVector2Array in (board.polys if cells_on else []):
		var bb := Rect2(pq[0], Vector2.ZERO)
		for q in pq:
			bb = bb.expand(q)
		av.append(Rect2(bb.position + board.position - _noir_tex.position, bb.size))
	_noir_tags.avoid = av
	if holo_on():
		# A-203 pass 4: the tags stay inside the safe rect and clear of the HUD's panels
		for rr in look_skin().reserved_rects():
			_noir_tags.avoid.append(Rect2(rr.position - r.position, rr.size))
		# pass 7: the crew roster's polaroids (build's row) too
		if roster_row != null and is_instance_valid(roster_row) and roster_row.is_visible_in_tree():
			for pc in roster_row.find_children("Polaroid_*", "Control", true, false):
				var pr: Rect2 = (get_global_transform().affine_inverse() * (pc as Control).get_global_transform()) * Rect2(Vector2.ZERO, (pc as Control).size)
				_noir_tags.avoid.append(Rect2(pr.position - r.position, pr.size).grow(8.0))
		var sf: Rect2 = _holo_safe(r)
		_noir_tags.safe = Rect2(Vector2(sf.position.x, maxf(0.0, sf.position.y - 60.0 * _u())), Vector2(sf.size.x, sf.size.y + 60.0 * _u()))
		# pass 6 / 8: the stop labels may use the whole picture below the top bar on every step (the HUD's panels, the
		# crew polaroids and the tray are in `avoid`); with the zone ring kept clear they need the room round it
		_noir_tags.safe = Rect2(Vector2(16.0, 96.0) * _u(), r.size - Vector2(32.0, 112.0) * _u())
		if shelf != null and is_instance_valid(shelf) and shelf.is_visible_in_tree():
			var shr: Rect2 = (get_global_transform().affine_inverse() * shelf.get_global_transform()) * Rect2(Vector2.ZERO, shelf.size)
			_noir_tags.avoid.append(Rect2(shr.position - r.position, shr.size).grow(8.0))
		# A-204: the VIEW toggle (execution) too
		var vt0: Control = get_node_or_null("ViewToggle") as Control
		if vt0 != null and vt0.is_visible_in_tree():
			var vr: Rect2 = (get_global_transform().affine_inverse() * vt0.get_global_transform()) * Rect2(Vector2.ZERO, vt0.size)
			_noir_tags.avoid.append(Rect2(vr.position - r.position, vr.size).grow(8.0))
		# the zone's own marks (the core, its pips, the badges, the post labels: the board's last draw) come first
		for hbk in board.holo_blocked:
			_noir_tags.avoid.append(Rect2(hbk.position + board.position - _noir_tex.position, hbk.size))
	_noir_tags.queue_redraw()
	if holo_on():
		if step() == STEP_BRIEF and _reveal_key != key and Motion.animating():
			_reveal_key = key
			noir_stage.start_reveal()
		_holo_dress(r)
	board.queue_redraw()
	look_skin().mark_dirty()


## A-196: the node tags for the stage's node buildings under `cam`: "<id> . <role> . STASH n/cap" in the role's
## ink, with the crew stashed (stationed) there; HQ reads "HQ . END".
func _noir_tag_list(cam: CityIsoCamera, rt: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var roles: Dictionary = {}
	# RB1: a passed stop's word is its fate (stop_fates: fell / held), not the round's outcome
	var fates: Dictionary = {}
	for sf: Dictionary in gs.raid.stop_fates():
		fates[String(sf["id"])] = String(sf["fate"])
	var live_id: String = ""  # CO2-b5: the stop being fought
	for s: Dictionary in rt["stops"]:
		if int(s["i"]) == int(rt.get("cur", -1)):
			live_id = String(s["id"])
		var fate: String = String(fates.get(String(s["id"]), ""))
		roles[String(s["id"])] = String(s["live"]) if String(s["live"]) != "" else ("held" if fate == "held" else "fell")
	var cap: int = gs.K.lv("stationCap")
	for nt: Dictionary in noir_stage.node_tops:
		var id: String = String(nt["id"])
		var role: String = String(roles.get(id, ""))
		var word: String = {RaidStopMarks.TARGET: tr("TARGET"), RaidStopMarks.THEN: tr("THEN"), RaidStopMarks.END: tr("END"), "fell": tr("FELL"), "held": tr("HELD")}.get(role, "")
		var crew := PackedStringArray()
		var text: String = "%s · %s · %s" % [tr("HQ"), tr("HOME"), word] if id == RaidRoute.HQ else "%s · %s · %s %d/%d" % [id, word, tr("STASH"), gs.occupants(id).size(), cap]
		if word == "" and id != RaidRoute.HQ:
			text = "%s · %s %d/%d" % [id, tr("STASH"), gs.occupants(id).size(), cap]
		if id != RaidRoute.HQ:
			for o in gs.occupants(id):
				crew.append(o.cs)
		var top0: Vector3 = nt["top"]
		# A-204: on the live color city the stage's tower heights are not the city's: a stop is marked at its foot
		var tp: Vector2 = cam.project(Vector3(top0.x, 0.0, top0.z) if live_city() else top0)
		# pass 6: a tower whose top leaves the frame (the briefing's low camera) is tagged at its foot, on the route
		var pic := Rect2(Vector2.ZERO, _noir_tex.size)
		if not pic.has_point(tp):
			var top3: Vector3 = nt["top"]
			var foot: Vector2 = cam.project(Vector3(top3.x, 0.0, top3.z))
			if foot != Vector2.INF and pic.has_point(foot):
				tp = foot
		# int19: only the nodes on screen carry a tag (A-203 holo: every stop carries one, held at the frame's edge)
		var held_in: bool = false
		if not pic.has_point(tp):
			if not holo_on() or tp == Vector2.INF:
				continue
			tp = tp.clamp(Vector2(60.0, 150.0), _noir_tex.size - Vector2(420.0, 260.0))
			held_in = true
		# pass 6: the marker word (the endpoint glyph drawn on the path, never dropped): the stop's role, HQ its heart
		var mark: String = "hq" if id == RaidRoute.HQ else role
		out.append({"at": tp, "text": text, "ink": nt["ink"], "crew": crew, "id": id, "mark": mark, "held_in": held_in,
			"prio": 0 if role == RaidStopMarks.TARGET else (2 if id == RaidRoute.HQ else 1), "active": id == live_id})
	return out


## A-196 blend: starts the blend from the pose shown (`_seated`) into the noir stage (`to_noir`) or the live view,
## the destination seated first (its picture, its camera); both pictures show while it runs.
func _start_blend(r: Rect2, to_noir: bool) -> void:
	_blend_from = _seated.copy()
	_blend_to_noir = to_noir
	if to_noir:
		_place_noir(r)
	else:
		_place_live(r)
		noir_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_blend_to = _seated.copy()
	_blend_t = 0.0
	if _city != null:
		_city.covered = false
		_tex.visible = true
	_noir_tex.visible = true
	board.noir = true
	_blend_apply()


## A-196 blend: the blend at its clock: the camera between the poses (the noir stage and the board's cells follow it,
## so the placed pieces stay on their cells), the street ribbons dissolving, the noir picture fading over the live
## city as its light comes up; at the end the destination view is rebuilt whole.
func _blend_apply() -> void:
	var lk: RaidNoirStageLook = RaidNoirStageLook.shared()
	var u: float = clampf(_blend_t / maxf(lk.blend_s, 0.001), 0.0, 1.0)
	if u >= 1.0:
		_blend_t = -1.0
		_noir_tex.modulate = Palette.WHITE_HOT
		if _tex != null:
			_tex.modulate = Palette.WHITE_HOT
		noir_stage.set_blend(1.0)
		_rebuild()
		return
	var e: float = smoothstep(0.0, 1.0, u)
	var cam: CityIsoCamera = RaidNoirSeat.cam_lerp(_blend_from, _blend_to, e, lk.blend_fov_min)
	var r: Rect2 = _board_rect()
	_seated = cam
	if not board_off():
		noir_stage.set_camera(cam, Vector2i(r.size.round()))
	var cfg: CityConfig = CityView3D.CONFIG
	board.centers = BRaidStage.centers(cfg, board.rs.grid, cam, target_lot())
	board.polys = BRaidStage.polys(cfg, board.rs.grid, cam, target_lot())
	# the share of the way to the live view (0 = all noir)
	var live: float = u if not _blend_to_noir else 1.0 - u
	noir_stage.set_blend(1.0 - smoothstep(0.0, lk.blend_street_end, live))
	var a: float = 1.0 - smoothstep(lk.blend_fade.x, lk.blend_fade.y, live)
	_noir_tex.modulate = Color(Palette.WHITE_HOT, a)
	if _tex != null:
		var night: Color = Palette.NOIR_RIM_COOL * lk.blend_night_k
		_tex.modulate = Color(night.r, night.g, night.b, 1.0).lerp(Palette.WHITE_HOT, smoothstep(lk.blend_fade.x, 1.0, live))
	board.queue_redraw()
	look_skin().mark_dirty()


## A-203: seats the two poses for the stop fought: the city view (the stage's own pose, closer by `city_zoom_k`, plus
## the player's pan) and the holoboard (pitched to `holo_pitch_deg` over the zone's centre, the zone fitted large
## and centred in the safe area between the HUD and the tray); starts the transition when the step's view changes;
## returns the pose shown now.
func _holo_seat(cfg: CityConfig, lk: RaidNoirStageLook, base: CityIsoCamera, rt: Dictionary, r: Rect2) -> CityIsoCamera:
	var g: RaidGrid = board.rs.grid
	var at: Vector2 = target_lot()
	_holo_rt = rt
	var cc: CityIsoCamera = base.copy()
	if live_city():
		cc.ortho *= lk.exec_live_zoom if step() == STEP_PLAYBACK else 1.0
	else:
		cc.ortho *= lk.city_zoom_k * (lk.exec_city_zoom if step() == STEP_PLAYBACK else 1.0)
	if step() == STEP_PLAYBACK:
		# the drone feed aims at the zone (its centre, a little toward the lanes' mouths), so the fight fills the frame
		var mouth := Vector3.ZERO
		var nm: int = 0
		for p in g.paths:
			if not p.cells.is_empty():
				var cm: RaidGrid.Cell = g.cells[p.cells[0]]
				mouth += CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, cm.x, cm.y, at))
				nm += 1
		var zc: Vector3 = CityIsoCamera.lot_to_world(cfg, at)
		cc.target = zc.lerp(mouth / float(nm), 0.3) if nm > 0 else zc
		# pass 7: in close (exec_city_zoom), but the core (with its HP pips above it) and the lanes' mouths stay in the
		# frame's safe rect: pulled back in small steps until they do
		var keep := PackedVector3Array([zc, zc + Vector3(0.0, BRaidStage.cell_lots(cfg, g) * cfg.lot_bu * 1.5, 0.0)])
		for p2 in g.paths:
			if not p2.cells.is_empty():
				var cm2: RaidGrid.Cell = g.cells[p2.cells[0]]
				keep.append(CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, cm2.x, cm2.y, at)))
		var sf: Rect2 = _holo_safe(r)
		for it in 16:
			var inside: bool = true
			for kq in keep:
				var kp: Vector2 = cc.project(kq)
				if kp == Vector2.INF or not sf.has_point(kp):
					inside = false
					break
			if inside:
				break
			cc.ortho *= 1.07
	_cam_c = cc
	var focus: Vector3 = CityIsoCamera.lot_to_world(cfg, at)
	var zr: float = zone_r_bu(cfg, g, at)
	var ch: CityIsoCamera = cc.copy()
	ch.pitch_deg = lk.holo_pitch_deg
	ch.fov_deg = lk.holo_fov_deg
	ch.target = focus
	ch.ortho = zr * 2.0 * lk.holo_fit_k
	ch.viewport = r.size
	var safe: Rect2 = _holo_safe(r)
	# the hero frame holds the zone and the lanes' off-zone origins (A-206: the overhead execution frames these too)
	var fit := PackedVector3Array()
	for i in 32:
		fit.append(focus + Vector3(cos(TAU * i / 32.0), 0.0, sin(TAU * i / 32.0)) * zr * 1.08)
	var cell_bu: float = BRaidStage.cell_lots(cfg, g) * cfg.lot_bu
	for p in g.paths:
		var lw: PackedVector3Array = _lane_world(cfg, g, at, lk, p)
		if not lw.is_empty():
			fit.append(lw[0] + (lw[0] - lw[1]).normalized() * cell_bu * 0.5)
	for it in 4:
		var bb := Rect2(ch.project(fit[0]), Vector2.ZERO)
		for q in fit:
			bb = bb.expand(ch.project(q))
		var k: float = maxf(bb.size.x / (safe.size.x * 0.96), bb.size.y / (safe.size.y * 0.96))
		ch.ortho *= k
		bb = Rect2(ch.project(fit[0]), Vector2.ZERO)
		for q in fit:
			bb = bb.expand(ch.project(q))
		ch.pan_px(bb.get_center() - safe.get_center())
	_cam_h = ch
	if board_off():
		# A-205: the planning board is the live raid view's own overhead pose (planning framed on the stops);
		# A-206: execution frames the active stop's zone as the color city's execution does (exec_live_zoom)
		_cam_h = _live_camera(r, true)
		if rv5_on() and step() == STEP_PLAN:
			# RV5: the v5 planning pose (pitch, yaw, orthographic, RaidHoloLook frame_lots across), on the active stop
			_cam_h = _rv5_camera(cfg, r, focus, safe)
		if step() == STEP_PLAYBACK:
			# the overhead pose framed on the zone ring (the lanes run in from off frame), filling the safe rect
			var ce: CityIsoCamera = cc.copy()
			ce.target = focus
			var zfit: PackedVector3Array = fit.slice(0, 32)
			for it2 in 4:
				var eb := Rect2(ce.project(zfit[0]), Vector2.ZERO)
				for q in zfit:
					eb = eb.expand(ce.project(q))
				ce.ortho *= maxf(eb.size.x / (safe.size.x * 0.96), eb.size.y / (safe.size.y * 0.96))
				eb = Rect2(ce.project(zfit[0]), Vector2.ZERO)
				for q in zfit:
					eb = eb.expand(ce.project(q))
				ce.pan_px(eb.get_center() - safe.get_center())
			_cam_h = ce
	var goal: float = holo_goal()
	if holo_moving() and is_equal_approx(goal, _holo_to):
		pass
	elif not is_equal_approx(goal, _holo):
		if _holo_seen and Motion.animating():
			_holo_from = _holo
			_holo_to = goal
			_holo_t = 0.0
		else:
			_holo = goal
			_holo_t = -1.0
	_holo_seen = true
	if goal > 0.0:
		pan_off = Vector3.ZERO
	return _holo_cam()


## The pose shown at the holoboard share now: the city pose (panned) eased into the holoboard pose; the drone feed
## rolls the city view's camera while executing (feed_tilt_deg).
func _holo_cam() -> CityIsoCamera:
	var c0: CityIsoCamera = _cam_c.copy()
	c0.target += pan_off
	var e: float = smoothstep(0.0, 1.0, _holo)
	var lkc: RaidNoirStageLook = RaidNoirStageLook.shared()
	# A-204: from the live city's ortho pose the lens opens from a narrow `live_fov_min` (the plan_only blend's trick)
	var c: CityIsoCamera = RaidNoirSeat.cam_lerp(c0, _cam_h, e, lkc.live_fov_min if live_city() else lkc.holo_fov_deg)
	if not c0.perspective() and not _cam_h.perspective():
		# A-205: between two ortho poses the move stays ortho and lands on the overhead pose exactly
		c.fov_deg = _cam_h.fov_deg
		c.shift_y = _cam_h.shift_y
		if e >= 1.0:
			c = _cam_h.copy()
	if step() == STEP_PLAYBACK and (not live_city() or lkc.live_feed_grade):
		c.roll_deg = RaidNoirStageLook.shared().feed_tilt_deg * (1.0 - e)
	return c


## The safe area for the holoboard's zone (picture px): under the top HUD (the reserved rects in the top third),
## over the tray, between the side columns (the view's free rect).
func _holo_safe(r: Rect2) -> Rect2:
	var free: Rect2 = _free_rect()
	var top: float = free.position.y + 96.0 * _u()
	for rr in look_skin().reserved_rects():
		if rr.get_center().y < size.y * 0.3 and rr.end.x > free.position.x and rr.position.x < free.end.x:
			top = maxf(top, rr.end.y + 12.0)
	var bottom: float = free.end.y - 16.0 * _u()
	var out := Rect2(Vector2(free.position.x + 24.0 * _u(), top), Vector2(free.size.x - 48.0 * _u(), maxf(80.0, bottom - top)))
	out.position -= r.position
	return out


func _holo_process(delta: float) -> void:
	var lk: RaidNoirStageLook = RaidNoirStageLook.shared()
	# pass 8: the held piece's card (the sticker riding the pointer) is reserved in the stop labels' layout
	if _noir_tags != null and is_instance_valid(_noir_tags) and _noir_tex != null:
		var hr := Rect2()
		if _held_sticker != null and is_instance_valid(_held_sticker) and _held_sticker.is_visible_in_tree():
			var pn: Control = _held_sticker.find_child("HeldSticker", true, false) as Control
			if pn != null:
				var gr: Rect2 = (get_global_transform().affine_inverse() * pn.get_global_transform()) * Rect2(Vector2.ZERO, pn.size)
				hr = Rect2(gr.position - _noir_tex.position, gr.size).grow(10.0)
		if hr != _noir_tags.held_avoid:
			_noir_tags.held_avoid = hr
			_noir_tags.queue_redraw()
	# A-205: FREE CELLS sits under the CORE chip, which the HUD builds after the seat: kept in step each frame
	if board != null and is_instance_valid(board):
		var fa: Vector2 = Vector2.INF
		var cc0: Control = find_child("CoreChip", true, false) as Control
		if cc0 != null and cc0.is_visible_in_tree():
			var cr0: Rect2 = (get_global_transform().affine_inverse() * cc0.get_global_transform()) * Rect2(Vector2.ZERO, cc0.size)
			fa = Vector2(cr0.position.x, cr0.end.y + 18.0 * _u()) - board.position
		if fa != board.holo_free_at:
			board.holo_free_at = fa
			board.queue_redraw()
		# RC1: the wax was laid before the HUD's CORE chip (and the FREE CELLS chip under it) took their places: laid
		# again once, when either rect differs from the ones it was cut against
		# B5: and when the pointer moves onto or off a lane (its count chip shows on hover only)
		if board.rv5_pencil and rv5_marks() and _rv5_pen != null and is_instance_valid(_rv5_pen) and (_rv5_cut_key() != _rv5_cut_laid
				or rv5_lane_hovered() != _rv5_lane_hover_laid):
			_holo_dress(_board_rect())
	if holo_moving():
		_holo_t += delta * Motion.speed
		var u: float = clampf(_holo_t / maxf(lk.holo_s, 0.001), 0.0, 1.0)
		_holo = lerpf(_holo_from, _holo_to, u)
		if u >= 1.0:
			_holo = _holo_to
			_holo_t = -1.0
		_holo_step()
	# the keys pan the city view (WASD / arrows)
	if is_visible_in_tree() and holo_goal() == 0.0 and _holo == 0.0 and get_viewport().gui_get_focus_owner() == null:
		var d := Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
			d.x += 1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
			d.x -= 1.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			d.y += 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			d.y -= 1.0
		if d != Vector2.ZERO:
			pan_city(d.normalized() * lk.pan_key_px_s * delta)
	if feed != null and is_instance_valid(feed):
		var e: UiMotionEntryData = Motion.entry(PLAYBACK_MOTION)
		feed.tick_u = clampf(_play_t / maxf(e.duration if e != null else 0.5, 0.001), 0.0, 1.0) if playing else 0.0


## Re-seats the pose shown (the transition, a pan): the stage camera, the board's cells, the tags and the holo layer.
func _holo_step() -> void:
	if _cam_c == null or _cam_h == null or board == null or not is_instance_valid(board):
		return
	var r: Rect2 = _board_rect()
	var cam: CityIsoCamera = _holo_cam()
	_seated = cam
	if not board_off():
		noir_stage.set_camera(cam, Vector2i(r.size.round()))
	if live_city():
		_city.set_iso(cam)
	var cfg: CityConfig = CityView3D.CONFIG
	board.centers = BRaidStage.centers(cfg, board.rs.grid, cam, target_lot())
	board.polys = BRaidStage.polys(cfg, board.rs.grid, cam, target_lot())
	if not _holo_rt.is_empty():
		_noir_tags.tags = _noir_tag_list(cam, _holo_rt)
		_noir_tags.queue_redraw()
	_holo_dress(r)
	board.queue_redraw()
	look_skin().mark_dirty()


## The holo layer for the pose shown: the stage's holoboard share and sink, the picture's grade, the core prism, the
## lanes and their badges, the FREE CELLS chip, the execution overlay and its verdict beat, the VIEW toggle.
func _holo_dress(r: Rect2) -> void:
	var lk: RaidNoirStageLook = RaidNoirStageLook.shared()
	var cfg: CityConfig = CityView3D.CONFIG
	var g: RaidGrid = board.rs.grid
	var at: Vector2 = target_lot()
	var cam: CityIsoCamera = _seated
	var hb: float = smoothstep(lk.holo_board_span.x, lk.holo_board_span.y, _holo)
	var live: bool = live_city()
	if live:
		# A-204: the stage is only the holoboard (full holo, the city sunk), faded in over the color city as it dims
		# to its ghost
		hb = 0.0 if board_off() else smoothstep(lk.live_board_span.x, lk.live_board_span.y, _holo)
		noir_stage.set_holo(1.0, 1.0)
		# A-205: with the holoboard off the city ghosts only while the camera moves (deepest mid-move)
		var mg: float = 1.0 - (1.0 - lk.holo_ghost_city_a) * sin(PI * clampf(_holo, 0.0, 1.0)) if board_off() else 1.0
		# RV5: the holo board is the ghost (city_post's holo stage), not the picture's dim
		if rv5_on():
			mg = 1.0
		_tex.modulate = Color(mg, mg, mg, 1.0)
		var gm: ShaderMaterial = _tex.material as ShaderMaterial
		if gm != null and gm.shader == GHOST_SHADER:
			gm.set_shader_parameter(&"ghost_k", smoothstep(lk.live_city_span.x, lk.live_city_span.y, _holo))
			gm.set_shader_parameter(&"base_a", lk.holo_ghost_city_a)
			gm.set_shader_parameter(&"light_a", lk.holo_ghost_light_a)
			gm.set_shader_parameter(&"lum", lk.holo_ghost_lum)
		_noir_tex.visible = hb > 0.001
		if _ghost_lights != null and is_instance_valid(_ghost_lights):
			_ghost_lights.visible = hb > 0.001
			_ghost_lights.position = r.position
			_ghost_lights.size = r.size
			var glm2: ShaderMaterial = _ghost_lights.material as ShaderMaterial
			glm2.set_shader_parameter(&"k", hb * lk.holo_ghost_lights_k)
			glm2.set_shader_parameter(&"thr", lk.holo_ghost_lights_thr)
			glm2.set_shader_parameter(&"gain", lk.holo_ghost_lights_gain)
		noir_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS if hb > 0.001 else SubViewport.UPDATE_DISABLED
	else:
		noir_stage.set_holo(hb, smoothstep(lk.holo_city_span.x, lk.holo_city_span.y, _holo))
	board.holo = true
	board.holo_k = smoothstep(lk.holo_tac_span.x, lk.holo_tac_span.y, _holo)
	# RV5: the v5 board's own marks while planning on it (cells, lanes, pins, legs; no tags, no core pips, no pencil)
	board.rv5 = rv5_marks()
	_rv5_marks(cfg, cam)
	var sp: String = step()
	var fk: float = (1.0 - smoothstep(0.0, 1.0, _holo)) if sp == STEP_PLAYBACK else 0.0
	if _pic_mat != null:
		_pic_mat.set_shader_parameter(&"pic_a", hb if live else 1.0)
		_pic_mat.set_shader_parameter(&"key_k", 1.0 if live else 0.0)
		_pic_mat.set_shader_parameter(&"key_lum", lk.holo_key_lum)
		_pic_mat.set_shader_parameter(&"holo_k", hb)
		_pic_mat.set_shader_parameter(&"feed_k", fk)
		_pic_mat.set_shader_parameter(&"px_size", r.size)
		_pic_mat.set_shader_parameter(&"scale", r.size.y / 1080.0)
		_pic_mat.set_shader_parameter(&"h_scan_period", lk.holo_scan_period_px)
		_pic_mat.set_shader_parameter(&"h_scan_strength", lk.holo_scan_strength)
		_pic_mat.set_shader_parameter(&"h_flicker_hz", lk.holo_flicker_hz)
		_pic_mat.set_shader_parameter(&"h_flicker_amp", lk.holo_flicker_amp if Motion.animating() else 0.0)
		_pic_mat.set_shader_parameter(&"h_band_speed", lk.holo_band_speed)
		_pic_mat.set_shader_parameter(&"h_band_height", lk.holo_band_height)
		_pic_mat.set_shader_parameter(&"h_band_gain", lk.holo_band_gain)
		_pic_mat.set_shader_parameter(&"f_scan_pitch", lk.feed_scan_pitch_px)
		_pic_mat.set_shader_parameter(&"f_scan_strength", lk.feed_scan_strength)
		_pic_mat.set_shader_parameter(&"f_vignette", lk.feed_vignette)
		_pic_mat.set_shader_parameter(&"f_vignette_col", Palette.NET_BG_OUTER)
		_pic_mat.set_shader_parameter(&"f_chroma_px", lk.feed_chroma_px)
		_pic_mat.set_shader_parameter(&"f_desat", lk.feed_desat)
		_pic_mat.set_shader_parameter(&"f_tint", lk.feed_tint)
		_pic_mat.set_shader_parameter(&"f_tint_k", lk.feed_tint_k)
		_pic_mat.set_shader_parameter(&"f_roll_px", lk.feed_roll_px)
		_pic_mat.set_shader_parameter(&"f_roll_gain", lk.feed_roll_gain)
		_pic_mat.set_shader_parameter(&"f_grain", lk.feed_grain)
		var nfr: int = maxi(1, _frames().size())
		_pic_mat.set_shader_parameter(&"f_roll_y", float(tick) / float(nfr) * r.size.y)
		_pic_mat.set_shader_parameter(&"grain_seed", float(absi(hash([gs.c.rctx.get("seed"), gs.c.rctx.get("stopIdx"), tick])) % 997))
	# the core: a holo hex prism on the core cell (9.5 m, 6 m inner, 4 m tall)
	board.holo_core = {}
	if g.hq >= 0 and g.hq < g.cells.size():
		var cl: RaidGrid.Cell = g.cells[g.hq]
		var cw: Vector3 = CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, cl.x, cl.y, at))
		var base := PackedVector2Array()
		var top := PackedVector2Array()
		var inner := PackedVector2Array()
		var ro: float = lk.bu(9.5)
		var ri: float = lk.bu(6.0)
		var hh: float = lk.bu(4.0)
		for i in 6:
			var d := Vector3(cos(TAU * i / 6.0 + PI / 6.0), 0.0, sin(TAU * i / 6.0 + PI / 6.0))
			base.append(cam.project(cw + d * ro))
			top.append(cam.project(cw + d * ro + Vector3(0.0, hh, 0.0)))
			inner.append(cam.project(cw + d * ri + Vector3(0.0, hh, 0.0)))
		board.holo_core = {"base": base, "top": top, "inner": inner}
	# the lanes: from `lane_out_cells` out along the corp's path into its entry cell, the A xN badge at the mouth
	var counts: Dictionary = {}
	var sl: RaidStopMarksLayer = look_skin().stop_layer
	if sl != null and is_instance_valid(sl):
		for ln in sl.lanes:
			var n: int = 0
			for un in ln.get("units", []):
				n += int(un.get("n", 0))
			counts[String(ln["letter"])] = n
	# the counts stay while a held piece hides the lane chips (the same stop's intel)
	var lkey: String = "%s/%s" % [str(gs.c.rctx.get("seed")), str(gs.c.rctx.get("stopIdx"))]
	if not counts.is_empty():
		_lane_counts[lkey] = counts
	elif step() == STEP_PLAN:
		counts = _lane_counts.get(lkey, {})
	board.holo_badges = []
	_rv5_lane_pts = []
	board.rv5_pencil = board.rv5 and RaidHoloLook.shared().pencil()
	for ch in _holo_lanes.get_children():
		ch.queue_free()
	var cell_bu: float = BRaidStage.cell_lots(cfg, g) * cfg.lot_bu
	_holo_lanes.position = r.position
	_holo_lanes.size = r.size
	_holo_lanes.modulate = Color(Palette.WHITE_HOT, board.holo_k)
	_holo_lanes.visible = board.holo_k > 0.0
	for p in g.paths:
		var lw: PackedVector3Array = _lane_world(cfg, g, at, lk, p)
		if lw.size() < 2:
			continue
		# RV5: a lane no unit takes this round is not drawn (the intel counts are the real state)
		if board.rv5 and not counts.is_empty() and int(counts.get(char(65 + p.id), 0)) <= 0:
			continue
		# A-203 pass 6: the lane as one heavy arrowed path, from its spawn badge outside the zone along the real lane
		# cells to the cell before the core (resampled so the chevrons run evenly round the turns)
		var pts := PackedVector2Array()
		var rv5_mouth: Vector3 = lw[0]
		if board.rv5:
			# RV5: the lane runs once from the board's edge (off the frame) in; its chip sits at the mouth (the zone edge)
			var dir: Vector3 = (lw[0] - lw[1]).normalized()
			rv5_mouth = lw[0] - dir * cell_bu * lk.lane_out_cells
			lw.insert(0, lw[0] + dir * RaidHoloLook.shared().frame_lots * cfg.lot_bu)
		for i in range(1, lw.size()):
			var sub: int = 6
			for j in sub:
				var q: Vector3 = lw[i - 1].lerp(lw[i], float(j) / float(sub))
				var pp: Vector2 = cam.project(q)
				if pp != Vector2.INF:
					pts.append(pp)
		var pe: Vector2 = cam.project(lw[lw.size() - 1])
		if pe != Vector2.INF:
			pts.append(pe)
		if pts.size() < 2:
			continue
		var letter: String = char(65 + p.id)
		if board.rv5_pencil:
			# RV5 pencil: the lane is wax (RaidHoloPencil), laid with the other marks; no lit trace
			_rv5_lane_pts.append(pts)
			board.holo_badges.append({"at": _rv5_chip_at(r, lk, pts, cam.project(rv5_mouth)), "letter": letter, "n": int(counts.get(letter, 0))})
			continue
		var ln2 := Line2D.new()
		ln2.points = pts
		ln2.width = (RaidHoloLook.shared().lane_px if board.rv5 else lk.lane_width_px) * r.size.y / 1080.0
		ln2.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		ln2.joint_mode = Line2D.LINE_JOINT_ROUND
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.fill(Palette.WHITE_HOT)
		ln2.texture = ImageTexture.create_from_image(img)
		var lm := ShaderMaterial.new()
		lm.shader = LANE_SHADER
		var L: float = 0.0
		for i in range(1, pts.size()):
			L += pts[i - 1].distance_to(pts[i])
		lm.set_shader_parameter(&"lane_len_px", L)
		lm.set_shader_parameter(&"width_px", ln2.width)
		lm.set_shader_parameter(&"reduce_motion", not Motion.animating())
		lm.set_shader_parameter(&"core_alpha", 1.0)
		lm.set_shader_parameter(&"ghost_alpha", 0.5)
		lm.set_shader_parameter(&"halo_alpha", 0.6)
		lm.set_shader_parameter(&"chev_thick_px", 5.5)
		lm.set_shader_parameter(&"chev_half_px", 14.0)
		# RV5 and the execution: the corp's lane in HARM (CO2-b5: the foe's lanes were noir cyan on execute), its rail too
		lm.set_shader_parameter(&"core_color", Palette.HARM.lightened(0.35))
		lm.set_shader_parameter(&"glow_color", Palette.HARM)
		ln2.material = lm
		# a lit rail under the chevrons so the lane reads as a path on the bright board
		var rail := Line2D.new()
		rail.points = pts
		rail.width = ln2.width * 0.4
		rail.default_color = Color(Palette.HARM, 0.75)
		rail.joint_mode = Line2D.LINE_JOINT_ROUND
		_holo_lanes.add_child(rail)
		_holo_lanes.add_child(ln2)
		var chip_at: Vector2 = cam.project(rv5_mouth if board.rv5 else lw[0])
		if board.rv5:
			chip_at = _rv5_chip_at(r, lk, pts, chip_at)
		board.holo_badges.append({"at": chip_at, "letter": letter, "n": int(counts.get(letter, 0))})
	# RV5 pencil: the marks laid in wax and stickers once the lanes and their chips are known (glow: none)
	if board.rv5 and rv5_marks() and not _holo_rt.is_empty():
		_rv5_pencil(RaidHoloLook.shared(), cam, _board_rect().size.y / 1080.0)
	elif _rv5_pen != null and is_instance_valid(_rv5_pen):
		_rv5_pen.clear()
	# FREE CELLS under the CORE chip
	board.holo_free_at = Vector2.INF
	var core_chip: Control = find_child("CoreChip", true, false) as Control
	if core_chip != null and core_chip.is_visible_in_tree():
		var cr: Rect2 = (get_global_transform().affine_inverse() * core_chip.get_global_transform()) * Rect2(Vector2.ZERO, core_chip.size)
		board.holo_free_at = Vector2(cr.position.x, cr.end.y + 18.0 * _u()) - board.position
	# the briefing's threat: the corp's route from its end to our HQ, dashed with arrowheads
	_noir_tags.threat = PackedVector2Array()
	_noir_tags.focus_only = sp == STEP_PLAYBACK  # CO2-b5: on the execution only the stop fought (and a hovered one) carries words
	if sp == STEP_BRIEF and _holo < 0.5 and not _holo_rt.is_empty():
		for lg: Dictionary in _holo_rt["legs"]:
			for lp: Vector2 in lg["lots"]:
				_noir_tags.threat.append(cam.project(CityIsoCamera.lot_to_world(cfg, lp)))
		_noir_tags.threat_ink = feed.hostile() if feed != null else Palette.NOIR_LEG_TARGET
	# the execution overlay over the board and its marks
	if feed != null and is_instance_valid(feed):
		var zr: float = zone_r_bu(cfg, g, at)
		var zc: Vector3 = CityIsoCamera.lot_to_world(cfg, at)
		var ztop: float = INF
		for i in 24:
			ztop = minf(ztop, cam.project(zc + Vector3(cos(TAU * i / 24.0), 0.0, sin(TAU * i / 24.0)) * zr).y)
		feed.verdict_y = ztop + r.position.y - lk.verdict_gap_px * _u() if ztop != INF else INF
		feed.zone_pts = PackedVector2Array()
		var ring := PackedVector2Array()
		for i in 48:
			var zp: Vector2 = cam.project(zc + Vector3(cos(TAU * i / 48.0), 0.0, sin(TAU * i / 48.0)) * zr)
			feed.zone_pts.append(zp + r.position if zp != Vector2.INF else zp)
			if zp != Vector2.INF:
				ring.append(zp)
		# pass 7: on the holoboard the stop labels stay outside the zone ring (its interior is the cells', the core's
		# and the posts')
		var zone_k: PackedVector2Array = ring if board.holo_k > 0.5 and ring.size() > 2 else PackedVector2Array()
		if _noir_tags.zone != zone_k:
			_noir_tags.zone = zone_k
			_noir_tags.queue_redraw()
		# pass 9: the lanes' mouths for the city feed's edge chevrons (screen point, inward direction, letter)
		feed.lane_marks = []
		for p3 in g.paths:
			if p3.cells.size() >= 2:
				var m0: RaidGrid.Cell = g.cells[p3.cells[0]]
				var m1: RaidGrid.Cell = g.cells[p3.cells[1]]
				var s0: Vector2 = cam.project(CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, m0.x, m0.y, at)))
				var s1: Vector2 = cam.project(CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, m1.x, m1.y, at)))
				if s0 != Vector2.INF and s1 != Vector2.INF:
					feed.lane_marks.append({"at": s0 + r.position, "dir": (s1 - s0).normalized(), "letter": char(65 + p3.id)})
		feed.position = Vector2.ZERO
		feed.size = size
		move_child(feed, -1)
		feed.feed_k = fk
		feed.hud_on = not live_city() or lk.live_feed_grade
		feed.visible = sp == STEP_PLAYBACK
		_holo_verdict()
		feed.queue_redraw()
	# the briefing's corp billing, under the RAID INCOMING sticker
	_noir_tags.corp_plate = {}
	var ri: Control = find_child("RaidIncoming", true, false) as Control
	if ri == null:
		ri = find_child("SiteFell", true, false) as Control
	if sp == STEP_BRIEF and ri != null and ri.is_visible_in_tree() and raid_corp() != &"":
		var rr2: Rect2 = (get_global_transform().affine_inverse() * ri.get_global_transform()) * Rect2(Vector2.ZERO, ri.size)
		_noir_tags.corp_plate = {"at": Vector2(rr2.position.x, rr2.end.y + 10.0 * _u()) - _noir_tex.position, "name": tr(String(raid_corp()).to_upper()),
			"ink": Palette.corp_color(raid_corp())}  # A-204: the billing is the corp's identity, not the foe ink
	# the VIEW toggle (execution)
	var vt: Button = get_node_or_null("ViewToggle") as Button
	if sp == STEP_PLAYBACK:
		if vt == null:
			vt = Button.new()
			vt.name = "ViewToggle"
			vt.focus_mode = Control.FOCUS_NONE
			vt.pressed.connect(toggle_exec_view)
			_kit_chip(vt)
			add_child(vt)
		vt.text = tr("HOLO VIEW  [C]") if exec_city else tr("CITY VIEW  [C]")
		vt.position = Vector2(size.x - 600.0 * _u(), size.y - 96.0 * _u())
		buttons["ViewToggle"] = vt
	elif vt != null:
		vt.queue_free()


# --- RV5 holo planning board (A-211) ------------------------------------------------------------------------------------

## RV5: the board's eased share (0 = the city as it is, 1 = the planning board), seconds into the ping cycle (captures set
## it), and whether the ping clock is held (captures and the lab step it themselves).
var _rv5_k: float = 0.0
var rv5_ping_t: float = 0.0
var rv5_ping_hold: bool = false
var _rv5_key: String = ""
## Tools only (parity capture, holo lab): >= 0 holds the board's share there (frame-time A/B, slider previews).
var rv5_k_override: float = -1.0


## RV5 (A-211, the user's v5 pick): true when planning shows the v5 holo board on the live city (RaidHoloLook on, over
## the A-205 overhead planning).
## RV5 pencil marks (RaidHoloPencil; null until the pencil style first lays), the lanes' picture px this pass, the kept
## outline groups (RaidHoloKeep).
var _rv5_pen: RaidHoloPencil = null
## RC1: the HUD plate rects (CORE chip, FREE CELLS chip) the wax was last cut against (_rv5_cut_key).
var _rv5_cut_laid: Array[Rect2] = []
var _rv5_lane_pts: Array = []
## B5 (house rule 7, as the stop tags: words only on the stop fought or on hover): the lane whose count chip ("A x1") the
## wax was last laid with ("" = none: at rest no lane chip shows).
var _rv5_lane_hover_laid: String = ""
var _rv5_groups: Array[Dictionary] = []
var _rv5_cur_groups: Array[Dictionary] = []
## This pass's legs and pins in picture px (glow: RaidNoirTags draws them; pencil: RaidHoloPencil).
var _rv5_legs_px: Array = []
var _rv5_pins_px: Array = []


func rv5_on() -> bool:
	return board_off() and RaidHoloLook.shared().on


## RV5: the board's share now, eased (city_post's `holo_k`).
func rv5_share() -> float:
	if rv5_k_override >= 0.0:
		return rv5_k_override
	return smoothstep(0.0, 1.0, _rv5_k)


## RV5: true while the planning board's marks replace the A-205 planning marks (planning on the v5 board).
func rv5_marks() -> bool:
	return rv5_on() and step() == STEP_PLAN


## RV5: the planning pose: RaidHoloLook pitch / yaw, orthographic, `frame_lots` lots across a REF_W wide picture, the
## active stop at the safe rect's centre.
func _rv5_camera(cfg: CityConfig, r: Rect2, focus: Vector3, safe: Rect2) -> CityIsoCamera:
	var hl: RaidHoloLook = RaidHoloLook.shared()
	var c: CityIsoCamera = _live_camera(r, true)
	c.pitch_deg = hl.pitch_deg
	c.yaw_deg = hl.yaw_deg
	c.fov_deg = 0.0
	c.shift_y = 0.0
	c.roll_deg = 0.0
	c.viewport = r.size
	# `frame_lots` across the whole window (REF_W wide at 1080p): the picture's share of it
	c.ortho = hl.frame_lots * cfg.lot_bu * r.size.x / maxf(_vs().x, 1.0)
	c.target = focus
	c.pan_px(c.project(focus) - safe.get_center())
	# RC1 (1-lot cells): the stop's whole window (the grid: its lanes' ends, the core, every legal cell) fills the safe
	# rect between the HUD bars, RaidLook plan_window_* (frame_lots alone left a 9 x 5 lot window a small patch)
	var lk: RaidLook = RaidLook.shared()
	if lk.plan_window_fit_on and board != null and board.rs != null:
		fit_window(c, window_world(cfg, board.rs.grid, target_lot()), safe, lk.plan_window_margin_share)
	return c


## RC1: the four ground corners of grid `g`'s whole window (every cell, lanes' ends included), laid round `origin`.
static func window_world(cfg: CityConfig, g: RaidGrid, origin: Vector2) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if g == null or g.cells.is_empty():
		return out
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for cl: RaidGrid.Cell in g.cells:
		lo = Vector2(minf(lo.x, cl.x), minf(lo.y, cl.y))
		hi = Vector2(maxf(hi.x, cl.x), maxf(hi.y, cl.y))
	for d in [Vector2(lo.x - 0.5, lo.y - 0.5), Vector2(hi.x + 0.5, lo.y - 0.5), Vector2(hi.x + 0.5, hi.y + 0.5), Vector2(lo.x - 0.5, hi.y + 0.5)]:
		out.append(CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, d.x, d.y, origin)))
	return out


## RC1: camera `cam` zoomed (in or out) and panned so the world points `pts` fill rect `safe` less `margin` of its size
## on every side: the larger of the two axes' fits, the points' box centred on the rect. Pure (changes `cam` only).
static func fit_window(cam: CityIsoCamera, pts: Array[Vector3], safe: Rect2, margin: float) -> void:
	if pts.is_empty():
		return
	var room: Rect2 = safe.grow_individual(-safe.size.x * margin, -safe.size.y * margin, -safe.size.x * margin, -safe.size.y * margin)
	for it in 2:
		var bb := Rect2(cam.project(pts[0]), Vector2.ZERO)
		for p in pts:
			bb = bb.expand(cam.project(p))
		if bb.size.x <= 0.0 or bb.size.y <= 0.0:
			return
		cam.ortho *= maxf(bb.size.x / maxf(room.size.x, 1.0), bb.size.y / maxf(room.size.y, 1.0))
		bb = Rect2(cam.project(pts[0]), Vector2.ZERO)
		for p in pts:
			bb = bb.expand(cam.project(p))
		cam.pan_px(bb.get_center() - room.get_center())


## RV5: eases the board's share toward the step's (planning = 1) over the transition's time, runs the ping clock while
## motion plays (reduced motion: no ping, the static frame) and hands the look to the city.
func _rv5_process(delta: float) -> void:
	if not rv5_on():
		if _city != null and _city.holo_k > 0.0:
			_city.set_holo(0.0, {})
		return
	var goal: float = 1.0 if step() == STEP_PLAN else 0.0
	if not is_equal_approx(_rv5_k, goal):
		if Motion.animating() and _holo_seen:
			_rv5_k = move_toward(_rv5_k, goal, delta * Motion.speed / maxf(RaidNoirStageLook.shared().holo_s, 0.001))
		else:
			_rv5_k = goal
	if Motion.animating() and not rv5_ping_hold:
		rv5_ping_t += delta * Motion.speed
	rv5_apply()


## RV5: the city's holo look now (RaidHoloLook in BU and picture px, the active stop, the ping), the stop outlines.
func rv5_apply() -> void:
	if _city == null or _city.model == null:
		return
	var k: float = rv5_share()
	if k <= 0.0 and _city.holo_k <= 0.0:
		return
	var hl: RaidHoloLook = RaidHoloLook.shared()
	var lk: RaidNoirStageLook = RaidNoirStageLook.shared()
	var cfg: CityConfig = CityView3D.CONFIG
	var focus: Vector3 = _city.ground_world(target_lot())
	var s: float = _board_rect().size.y / 1080.0
	_city.set_holo(k, rv5_params(hl, hl.grid_lots * cfg.lot_bu, cfg.lot_bu, focus, s, rv5_ping_t, Motion.animating() or rv5_ping_hold))
	_city.set_holo_outline_look(hl.outline_px, hl.outline_glow_px, hl.outline_glow_k, hl.outline_gain, hl.outline_normal_edge,
		hl.depth_edge)
	_rv5_outlines(cfg, hl)


## RV5: city_post's holo uniforms (without the `holo_` prefix) for look `hl`: grid pitch `grid_bu`, `lot` BU a lot, the
## active stop at `focus`, picture scale `s` (px at 1080p), the ping `ping_t` seconds into its cycle (`pinging` false =
## none: the reduced-motion static frame).
static func rv5_params(hl: RaidHoloLook, grid_bu: float, lot: float, focus: Vector3, s: float, ping_t: float,
		pinging: bool) -> Dictionary:
	var rad: float = fmod(maxf(ping_t, 0.0), hl.ping_period_s) * hl.ping_lots_s * lot
	var half: float = hl.ping_width_lots * lot * 0.5
	var amp: float = 0.0
	if pinging:
		amp = hl.ping_amp * smoothstep(0.0, half * 2.0, rad) * (1.0 - smoothstep(0.0, hl.ping_reach_lots * lot, rad))
	return {"plate": _v3(hl.plate), "grid_col": _v3(hl.grid_col), "grid": Vector4(grid_bu, hl.grid_px * s, hl.grid_gain, 0.0),
		"grid_fall": Vector2(hl.grid_fall_lots * lot, hl.grid_floor),
		"fill": Vector4(hl.fill.r, hl.fill.g, hl.fill.b, hl.fill.a), "wire": _v3(hl.wire),
		"wire_k": Vector4(hl.wire_gain, hl.normal_edge, hl.depth_edge, 0.0), "glow": Vector2(hl.glow_px * s, hl.glow_k),
		"centre": focus, "fall": Vector4(hl.fall_lots * lot, hl.fall_floor, hl.facet_k, hl.facet_pow), "ground_y": focus.y,
		"above": hl.above_bu, "ping": Vector4(rad, half, amp, hl.ping_wire),
		"body": Vector4(1.0 if hl.body_lit else 0.0, hl.body_h_ref_lots * lot, hl.body_h_k, hl.body_near_k),
		"win": Vector4(hl.win_cell_bu, hl.win_lit, hl.win_gain, hl.win_roof_k), "win_col": _v3(hl.win_col),
		"win_src": Vector3(1.0 if hl.win_from_city else 0.0, hl.win_city_lo, hl.win_city_hi),
		"bloom": Vector2(hl.bloom_px * s, hl.bloom_k)}


static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## RV5: the stops on the route now with a live role: [{id, role, at: Vector3 (world, the stop's road point: the nearest
## point of the route's legs to its node), color, mark}], END, THEN, TARGET (the active stop last, so it wins).
func rv5_stops() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _holo_rt.is_empty() or noir_stage == null or not is_instance_valid(noir_stage):
		return out
	var cfg: CityConfig = CityView3D.CONFIG
	var hl: RaidHoloLook = RaidHoloLook.shared()
	var tops: Dictionary = {}
	for nt: Dictionary in noir_stage.node_tops:
		tops[String(nt["id"])] = nt["top"]
	var segs: Array[PackedVector2Array] = []
	for lg: Dictionary in _holo_rt["legs"]:
		var w := PackedVector2Array()
		for lp: Vector2 in lg["lots"]:
			var q: Vector3 = CityIsoCamera.lot_to_world(cfg, lp)
			w.append(Vector2(q.x, q.z))
		segs.append(w)
	var rank: Dictionary = {RaidStopMarks.END: 0, RaidStopMarks.THEN: 1, RaidStopMarks.TARGET: 2}
	for st: Dictionary in _holo_rt["stops"]:
		var role: String = String(st["live"])
		var id: String = String(st["id"])
		if role == "" or not tops.has(id):
			continue
		var t3: Vector3 = tops[id]
		var p := Vector2(t3.x, t3.z)
		var best: Vector2 = p
		var bd: float = INF
		for w2: PackedVector2Array in segs:
			for i in range(1, w2.size()):
				var q2: Vector2 = Geometry2D.get_closest_point_to_segment(p, w2[i - 1], w2[i])
				if q2.distance_to(p) < bd:
					bd = q2.distance_to(p)
					best = q2
		var gy: float = 0.0
		if _city != null and _city.model != null:
			gy = _city.ground_world(CityIsoCamera.world_to_lot(cfg, Vector3(best.x, 0.0, best.y))).y
		out.append({"id": id, "role": role, "at": Vector3(best.x, gy, best.y), "color": hl.role_color(role),
			"mark": "hq" if id == RaidRoute.HQ else role, "rank": int(rank.get(role, 0))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["rank"]) != int(b["rank"]):
			return int(a["rank"]) < int(b["rank"])
		return String(a["id"]) < String(b["id"]))
	return out


## RV5: the active stop's legal cells' centres (world X/Z), cell ids ascending.
func rv5_cells_world() -> PackedVector2Array:
	var out := PackedVector2Array()
	if board == null or not is_instance_valid(board) or board.model == null:
		return out
	var cfg: CityConfig = CityView3D.CONFIG
	var g: RaidGrid = board.rs.grid
	var ids: Array = RaidHoloDraw.legal_cells(board).keys()
	IdSort.sort_ids(ids)
	for c in ids:
		if int(c) < 0 or int(c) >= g.cells.size():
			continue
		var cl: RaidGrid.Cell = g.cells[int(c)]
		var w: Vector3 = CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, cl.x, cl.y, target_lot()))
		out.append(Vector2(w.x, w.z))
	return out


## RV5: the stop and cell buildings' outlines (RaidHoloKeep over the live city's prisms), recomputed when the stop, the
## step or the legal cells change.
func _rv5_outlines(cfg: CityConfig, hl: RaidHoloLook) -> void:
	var cells: PackedVector2Array = rv5_cells_world()
	var key: String = "%s|%s|%s|%d|%s" % [str(gs.c.rctx.get("seed")), str(gs.c.rctx.get("stopIdx")), step(), cells.size(),
		str(_holo_rt.get("cur", -1))]
	if key == _rv5_key:
		return
	var stops: Array[Dictionary] = rv5_stops()
	if stops.is_empty():
		return
	_rv5_key = key
	var sl: Array[Dictionary] = []
	for s0: Dictionary in stops:
		var a: Vector3 = s0["at"]
		sl.append({"at": Vector2(a.x, a.z), "color": s0["color"]})
	var grs: Array[Dictionary] = RaidHoloKeep.groups(_city.model.prisms, sl, cells, hl.target, cfg.lot_bu, hl)
	_rv5_groups = grs
	# pencil: the current stop's own buildings (the active stop is passed last), no cell buildings
	_rv5_cur_groups = RaidHoloKeep.groups(_city.model.prisms, [sl[sl.size() - 1]] as Array[Dictionary], PackedVector2Array(),
		hl.target, cfg.lot_bu, hl)
	# pencil: the outlines are wax loops (RaidHoloPencil), not the 3D overlay
	_city.set_holo_outlines([] as Array[Dictionary] if hl.pencil() else grs)


## RV5: the planning board's marks through `cam`: the route legs in the stop colours along the streets and the stop pins
## on the road (RaidNoirTags in its rv5 mode: no map stop tags).
func _rv5_marks(cfg: CityConfig, cam: CityIsoCamera) -> void:
	var hl: RaidHoloLook = RaidHoloLook.shared()
	var on: bool = rv5_marks()
	_noir_tags.rv5 = on
	_noir_tags.rv5_legs = []
	_noir_tags.rv5_pins = []
	if not on or _holo_rt.is_empty():
		_noir_tags.queue_redraw()
		return
	var s: float = _board_rect().size.y / 1080.0
	var kind_col: Dictionary = {"target": hl.target, "then": hl.then, "end": hl.end}
	var ground: bool = _city != null and _city.model != null
	for lg: Dictionary in _holo_rt["legs"]:
		var kd: String = String(lg.get("kind", ""))
		if not kind_col.has(kd):
			continue  # a walked leg is behind us (the stop's fate shows on the strip)
		var pts := PackedVector2Array()
		for lp: Vector2 in lg["lots"]:
			var pp: Vector2 = cam.project(_city.ground_world(lp) if ground else CityIsoCamera.lot_to_world(cfg, lp))
			if pp != Vector2.INF:
				pts.append(pp)
		if pts.size() > 1:
			_noir_tags.rv5_legs.append({"pts": pts, "ink": kind_col[kd]})
	for s0: Dictionary in rv5_stops():
		var sp: Vector2 = cam.project(s0["at"])
		if sp != Vector2.INF:
			_noir_tags.rv5_pins.append({"at": sp, "mark": s0["mark"], "ink": s0["color"]})
	# round 2 (house rule 1: a path is wax): in pencil the legs and pins go to RaidHoloPencil only, never drawn as lines
	_rv5_legs_px = _noir_tags.rv5_legs
	_rv5_pins_px = _noir_tags.rv5_pins
	if hl.pencil():
		_noir_tags.rv5_legs = []
		_noir_tags.rv5_pins = []
	_noir_tags.rv5_pin_px = hl.pin_px * s
	_noir_tags.rv5_lift_px = hl.pin_lift_px * s
	_noir_tags.rv5_leg_px = hl.leg_px * s
	_noir_tags.queue_redraw()


## RV5 marks_style "pencil": the legs, pins, lanes, building outlines, lane chips and crew posts handed to RaidHoloPencil
## (view px: the picture's rect origin + the camera's px); the glow marks are left empty.
func _rv5_pencil(hl: RaidHoloLook, cam: CityIsoCamera, s: float) -> void:
	if _rv5_pen == null or not is_instance_valid(_rv5_pen):
		_rv5_pen = RaidHoloPencil.new()
		add_child(_rv5_pen)
	_rv5_pen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	move_child(_rv5_pen, -1)
	_rv5_pen.modulate = Color(Palette.WHITE_HOT, board.holo_k)
	var o: Vector2 = _noir_tags.position
	var bo: Vector2 = board.position
	var legs: Array = []
	var pins: Array = []
	var lanes: Array = []
	var loops: Array = []
	var core := PackedVector2Array()
	# round 2 (house rule 2): the lane chips and the crew post are stickers in BOTH styles; the wax only in pencil
	if hl.pencil():
		for lg: Dictionary in _rv5_legs_px:
			legs.append({"pts": _shift(lg["pts"], o), "ink": lg["ink"]})
		for pn: Dictionary in _rv5_pins_px:
			pins.append({"at": pn["at"] + o, "mark": pn["mark"], "ink": pn["ink"]})
		for ln: PackedVector2Array in _rv5_lane_pts:
			lanes.append(_shift(ln, bo))
		core = _shift(board.holo_core.get("base", PackedVector2Array()), bo)
		# round 2 (panel: ten loops read as hand-holding): one loop per building of the CURRENT stop only, none on cells
		if _city != null and _city.model != null:
			for g: Dictionary in _rv5_cur_groups:
				for lp: Dictionary in RaidHoloPencil.building_loops(_city.model.prisms, g["prisms"], cam, g["color"],
						hl.loop_grow_px * s, true):
					loops.append({"pts": _shift(lp["pts"], bo), "ink": lp["ink"]})
	var chips: Array = []
	# B5: a lane's count chip only while the pointer is on that lane or its mouth (the intel card carries the counts)
	_rv5_lane_hover_laid = rv5_lane_hovered()
	for lb: Dictionary in board.holo_badges:
		if String(lb["letter"]) != _rv5_lane_hover_laid:
			continue
		var txt: String = String(lb["letter"]) + (" x%d" % int(lb["n"]) if int(lb.get("n", 0)) > 0 else "")
		chips.append({"key": "lane_%s" % String(lb["letter"]), "text": txt, "at": (lb["at"] as Vector2) + bo, "fill": VinylSticker.Fill.WHITE})
	chips.append_array(post_name_chips(board.model.posts(), board.centers, bo, crew_shields_named()))
	# the wax stays on the open board: under the game's top bar, above the tray (v6gP: cut at the HUD and the frame edge)
	var free: Rect2 = _free_rect()
	var top: float = 0.0
	var bar: Control = get_tree().root.find_child("TopBar", true, false) as Control
	if bar != null and bar.is_visible_in_tree():
		top = ((get_global_transform().affine_inverse() * bar.get_global_transform()) * Rect2(Vector2.ZERO, bar.size)).end.y
	var safe := Rect2(0.0, top, _vs().x, maxf(1.0, free.end.y - top))
	# RC1: the board-drawn FREE CELLS chip is a HUD plate too: the wires stop at it (the CORE chip and the strip are
	# controls over the board and mask them already)
	_rv5_cut_laid = _rv5_cut_key()
	var outs: Array[Rect2] = look_skin().reserved_rects()
	if board.holo_free_rect.has_area():
		outs.append(Rect2(board.holo_free_rect.position + bo, board.holo_free_rect.size).grow(4.0))
	_rv5_pen.lay(hl, legs, lanes, loops, pins, chips, hl.pin_px * s, hl.pin_lift_px * s, hl.sticker_step, safe, outs, core)


## B5 follow-up (one name per crew post): true while the playback feed draws each post's shield with its callsign
## sticker under it (RaidFeedLayer._crew); the planning board's post sticker then stands down.
func crew_shields_named() -> bool:
	return feed != null and is_instance_valid(feed) and feed.is_visible_in_tree() and board != null 		and is_instance_valid(board) and not board.frame.is_empty()


## B5 follow-up: the crew post name stickers the planning board lays, one per post on a cell (its callsign on kraft,
## the same word the playback shield carries; never "<CS> POST" next to it). None while `shields_named` (the feed's
## shield names the post then). `centers` board px, shifted by `off` into view px.
static func post_name_chips(posts: Array, centers: Array, off: Vector2, shields_named: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if shields_named:
		return out
	for po in posts:
		var pc: int = int(po["cell"])
		if pc >= 0 and pc < centers.size():
			out.append({"key": "post_%d" % int(po["oid"]), "text": post_name(po), "at": (centers[pc] as Vector2) + off,
				"fill": VinylSticker.Fill.WHITE, "stock": VinylSticker.Stock.KRAFT})
	return out


## B5 follow-up: a crew post's one name: its callsign, upper case (the playback shield's sticker reads the same).
static func post_name(po: Dictionary) -> String:
	return String(po.get("cs", "")).to_upper()


## B5: the letter of the corp lane under the pointer (within the stop tags' hover_px of its wax path or its chip's
## anchor; the nearest wins, ties by letter), "" when none. View px.
func rv5_lane_hovered() -> String:
	if board == null or not is_instance_valid(board) or not is_visible_in_tree():
		return ""
	return lane_under(get_local_mouse_position(), board.holo_badges, _rv5_lane_pts, board.position,
		_noir_tags.hover_px if _noir_tags != null and is_instance_valid(_noir_tags) else 34.0)


## B5: the letter of the lane nearest `at` within `reach` px: `badges` [{at, letter}] and `lanes` [PackedVector2Array] in
## board px, shifted by `off` into `at`'s px; lane i is badge i's lane when both lists line up. "" when none is in reach.
static func lane_under(at: Vector2, badges: Array[Dictionary], lanes: Array, off: Vector2, reach: float) -> String:
	var best: String = ""
	var bd: float = reach
	for i in badges.size():
		var letter: String = String(badges[i]["letter"])
		var d: float = at.distance_to((badges[i]["at"] as Vector2) + off)
		if i < lanes.size():
			var ln: PackedVector2Array = lanes[i]
			for j in range(1, ln.size()):
				d = minf(d, at.distance_to(Geometry2D.get_closest_point_to_segment(at, ln[j - 1] + off, ln[j] + off)))
		if d < bd or (is_equal_approx(d, bd) and best != "" and letter < best):
			bd = d
			best = letter
	return best


## RC1: the HUD plates the wax is cut against that settle after the seat: the CORE chip's rect (view px; empty when
## hidden) and the board's FREE CELLS chip rect.
func _rv5_cut_key() -> Array[Rect2]:
	var cr := Rect2()
	var cc: Control = find_child("CoreChip", true, false) as Control
	if cc != null and cc.is_visible_in_tree():
		cr = (get_global_transform().affine_inverse() * cc.get_global_transform()) * Rect2(Vector2.ZERO, cc.size)
	return [cr, board.holo_free_rect if board != null and is_instance_valid(board) else Rect2()]


static func _shift(pts: PackedVector2Array, o: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(q + o)
	return out


## RV5: a lane chip's place as seen: where the lane comes into the board's safe frame (the zone edge when that is in it).
func _rv5_chip_at(r: Rect2, lk: RaidNoirStageLook, pts: PackedVector2Array, at: Vector2) -> Vector2:
	var sf: Rect2 = _holo_safe(r).grow(-lk.lane_badge_px * 2.0)
	if sf.has_point(at):
		return at
	for q2 in pts:
		if sf.has_point(q2):
			return q2
	return at


## The HELD / LOST beat, once, when the stop's last round has played to its last tick.
func _holo_verdict() -> void:
	var fr: Array = _frames()
	var res: Variant = gs.c.rs.d.get("result") if gs.c.rs != null else null
	if step() != STEP_PLAYBACK or not (res is Dictionary) or fr.is_empty() or tick < fr.size() - 1:
		feed.verdict = ""
		return
	var b: Dictionary = gs.raid.route_banner() if gs.raid != null else {}
	var key: String = "%s/%s/%s" % [str(gs.c.rctx.get("seed")), str(b.get("stop")), str(gs.c.rs.d.get("round"))]
	if key == _verdict_key:
		return
	_verdict_key = key
	var st: Array = b.get("stops", [])
	var si: int = int(b.get("stop", 1)) - 1
	var node: String = ""
	if si >= 0 and si < st.size():
		node = String((st[si] as Dictionary).get("id", "")) if st[si] is Dictionary else str(st[si])
	# the stop's fate, not the round's outcome: a won round whose target was contested still FELL (site_lost_now)
	var held_: bool = not gs.raid.site_lost_now()
	feed.verdict = "%s %s" % [node, tr("HELD") if held_ else tr("LOST")]
	feed.verdict_held = held_
	feed.verdict_t = 0.0
	feed.verdict_sub = "%s · %s %d/%d · %s %d" % [node, tr("CORE"), int(gs.c.rs.d.get("core", 0)), gs.c.rs.lv.core, tr("LEAKED"), int((res as Dictionary).get("leaked", 0))]


# ---------------------------------------------------------------- input (Signal Up)

## Critic r3 / r6: the plan step's camera, fitted in `free` (inside the picture `r`) round the target grid and the
## stops `fl` (END . HQ last). Critic r6 (B5's closer zoom): END is fitted pulled back toward the stop before it, by the
## largest share up to RaidLook plan_frame_last_pull (bisected) that still lands END inside `free` by plan_frame_end_inset_px.
## RS1b pass 6: the target site's corners on the world ground: every cell the plan lights for placing (the weapons'
## slots), else what the board shows (its corp routes, sites and core), grid `g` laid round `origin`.
func site_world(cfg: CityConfig, g: RaidGrid, origin: Vector2) -> Array[Vector3]:
	var cells: Array[int] = []
	if model != null:
		for pc in model.pieces():
			if String(pc["kind"]) == BRaidPlaceModel.WEAPON:
				for c in model.slots(String(pc["id"])):
					if not cells.has(c):
						cells.append(c)
	if cells.is_empty():
		for pth in g.paths:
			cells.append_array(pth.cells)
		for st in g.sites:
			cells.append(int(st["cell"]))
		if g.hq >= 0:
			cells.append(g.hq)
	var out: Array[Vector3] = []
	for c in cells:
		if c < 0 or c >= g.cells.size():
			continue
		var cl: RaidGrid.Cell = g.cells[c]
		for d in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			out.append(CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, cl.x + d.x, cl.y + d.y, origin)))
	return out


## RS1b pass 6: camera `cam` (framing a window `size` px) centred on the site's world points `pts` and zoomed in until
## their screen box is `fill` of the window's area (never out; never below `lo` ortho). Pure (changes `cam` only).
static func fill_target(cfg: CityConfig, pts: Array[Vector3], size: Vector2, cam: CityIsoCamera, fill: float, lo: float) -> void:
	if pts.is_empty():
		return
	var mid := Vector3.ZERO
	for p in pts:
		mid += p
	cam.target = mid / float(pts.size())
	var box := Rect2(cam.project(pts[0]), Vector2.ZERO)
	for p in pts:
		box = box.expand(cam.project(p))
	var share: float = box.get_area() / maxf(1.0, size.x * size.y)
	if share <= 0.0 or share >= fill:
		return
	cam.ortho = maxf(lo, cam.ortho * sqrt(share / fill))


func _plan_camera(cfg: CityConfig, g: RaidGrid, r: Rect2, free: Rect2, at: Vector2, fl: PackedVector2Array) -> CityIsoCamera:
	var lk: RaidLook = RaidLook.shared()
	var n: int = fl.size() - 1
	# END . HQ where the stop marks project it (the ground plus the rings' float), kept where they keep a stop on the board
	# (the free window inset by stop_edge_inset) and inside the plan frame
	var gy: float = _city.ground_world(fl[n]).y if _city != null else 0.0
	var end_w: Vector3 = CityIsoCamera.lot_to_world(cfg, fl[n], gy + CityStopSeam.stop_lift(cfg))
	var inside: Rect2 = free.grow(-lk.plan_frame_end_inset_px).intersection(_free_rect().grow(-lk.stop_edge_inset - lk.plan_frame_end_inset_px))
	var fit := func(pull: float) -> CityIsoCamera:
		var pts: PackedVector2Array = fl.duplicate()
		pts[n] = fl[n].lerp(fl[n - 1], pull)
		return BRaidStage.camera_fit(cfg, g, free.size, at, pts, lk.plan_frame_margin_bu, lk.plan_frame_margin_share,
			lk.plan_frame_min_ortho, cfg.raid_fit_route_max)
	var best: CityIsoCamera = fit.call(0.0)
	if n < 2 or lk.plan_frame_last_pull <= 0.0:
		return _end_inside(best, lk, r, free, inside, end_w)
	var top: CityIsoCamera = fit.call(lk.plan_frame_last_pull)
	if inside.has_point(_seat_project(top, r.size.x / free.size.x, r, free, end_w)):
		return top
	var lo: float = 0.0
	var hi: float = lk.plan_frame_last_pull
	for i in lk.plan_frame_pull_steps:
		var mid: float = (lo + hi) * 0.5
		var cam: CityIsoCamera = fit.call(mid)
		if inside.has_point(_seat_project(cam, r.size.x / free.size.x, r, free, end_w)):
			lo = mid
			best = cam
		else:
			hi = mid
	return _end_inside(best, lk, r, free, inside, end_w)


## PG5c: camera `cam` widened (RaidLook plan_frame_end_zoom_k a step, up to plan_frame_end_zoom_steps) until END . HQ's
## point `end_w` lands inside `inside` once seated; unchanged when it already does. Changes `cam` only.
static func _end_inside(cam: CityIsoCamera, lk: RaidLook, r: Rect2, free: Rect2, inside: Rect2, end_w: Vector3) -> CityIsoCamera:
	for i in lk.plan_frame_end_zoom_steps:
		if inside.has_point(_seat_project(cam, r.size.x / free.size.x, r, free, end_w)):
			break
		cam.ortho *= maxf(1.0, lk.plan_frame_end_zoom_k)
	return cam


## `w` projected (picture px) by `cam` once seated as _place seats it (ortho times `k`, viewport `r`, panned so `free`'s
## centre is the picture's), without changing `cam`.
static func _seat_project(cam: CityIsoCamera, k: float, r: Rect2, free: Rect2, w: Vector3) -> Vector2:
	var o: float = cam.ortho
	var vp: Vector2 = cam.viewport
	var tg: Vector3 = cam.target
	cam.ortho *= k
	cam.viewport = r.size
	cam.pan_px(r.size * 0.5 - (free.position + free.size * 0.5))
	var p: Vector2 = cam.project(w) + r.position
	cam.ortho = o
	cam.viewport = vp
	cam.target = tg
	return p


## Picks up piece `pid` ("" drops the held one); its slots light on the board.
func hold(pid: String) -> void:
	held = pid if model != null and not model.piece(pid).is_empty() else ""
	if board != null:
		board.held = held
		board.queue_redraw()
	_rebuild()


## A press on board cell `c`: with a piece held, place it (a refused slot is worded); on the held piece's own cell,
## take it off; without one, pick up the piece there. Right button drops the held piece.
func click_cell(c: int, button: int = MOUSE_BUTTON_LEFT) -> void:
	if step() != STEP_PLAN or model == null:
		return
	if button == MOUSE_BUTTON_RIGHT:
		hold("")
		return
	if c < 0:
		if held != "":
			say_refusal(tr(WORDS_OFF_GRID))
		return
	if held != "":
		var p: Dictionary = model.piece(held)
		if int(p.get("at", -1)) == c:
			var lift: String = model.lift_move(held)
			held = ""
			intent.emit(lift)
			return
		var why: Dictionary = model.why(held, c)
		if not why.is_empty():
			var words: String = BWords.why(why)
			if words.strip_edges() == "":
				words = String(why.get("short", ""))
			if words.strip_edges() == "":
				words = tr(WORDS_NO_REASON)
			say_refusal(words)
			refused.emit(words)
			return
		var m: String = model.move_for(held, c)
		held = ""
		intent.emit(m)
		return
	var at: String = model.piece_at(c)
	if at != "":
		hold(at)


## RAIDUX1: `text` (the rules' reason) in a small red-ink chip at the cursor for REFUSAL_SECS. A view selection.
func say_refusal(text: String) -> void:
	refusal_text = text
	_refusal_left = REFUSAL_SECS
	if _refusal_tip == null or not is_instance_valid(_refusal_tip):
		_refusal_tip = PanelContainer.new()
		_refusal_tip.name = "RefusalTip"
		_refusal_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_refusal_tip.add_theme_stylebox_override("panel", BRewardLook.box(Color(Palette.NIGHT_SKY, 0.92), PENCIL_RED, 2.0, 4))
		var l := Label.new()
		l.name = "Words"
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_refusal_tip.add_child(l)
		add_child(_refusal_tip)
	var lb: Label = _refusal_tip.get_node("Words") as Label
	lb.text = text
	lb.add_theme_font_override("font", Palette.pencil())
	lb.add_theme_font_size_override("font_size", maxi(9, roundi(REFUSAL_PX * _u())))
	lb.add_theme_color_override("font_color", PENCIL_RED)
	lb.custom_minimum_size = Vector2(REFUSAL_W * _u(), 0.0)
	_refusal_tip.reset_size()
	move_child(_refusal_tip, get_child_count() - 1)
	_refusal_tip.visible = true
	_place_refusal()


func _place_refusal() -> void:
	if _refusal_tip == null or not is_instance_valid(_refusal_tip):
		return
	var at: Vector2 = get_local_mouse_position() if is_inf(pointer_seam.x) else pointer_seam
	var p: Vector2 = at + REFUSAL_GAP * _u()
	var room: Vector2 = _vs() - _refusal_tip.size
	_refusal_tip.position = Vector2(clampf(p.x, 0.0, maxf(0.0, room.x)), clampf(p.y, 0.0, maxf(0.0, room.y)))


func _tick_refusal(delta: float) -> void:
	if _refusal_left <= 0.0:
		return
	_refusal_left -= delta
	if _refusal_left <= 0.0:
		refusal_text = ""
		if _refusal_tip != null and is_instance_valid(_refusal_tip):
			_refusal_tip.visible = false
	else:
		_place_refusal()


## RAIDUX1: how many weapons of fielded operatives sit on no slot (they will not fire).
func undocked_count() -> int:
	return model.undocked().size() if model != null else 0


## RAIDUX1: SEND IT. With undocked weapons it asks once ("N weapons will not fire. Send anyway?", SEND / BACK) and
## returns false; else it sends the round and returns true.
func send_it() -> bool:
	var n: int = undocked_count()
	if n == 0:
		intent.emit("round")
		return true
	if send_dialog != null and is_instance_valid(send_dialog):
		return false
	var q: String = tr(WORDS_SEND_ONE) if n == 1 else tr(WORDS_SEND_MANY) % n
	var d := ConfirmDialog.new(q, "SEND", "BACK", "SEND IT", "", false, "", "")  # TR
	d.resized.connect(func() -> void: d.position = ((_vs() - d.size) * 0.5).floor())
	d.position = ((_vs() - d.custom_minimum_size) * 0.5).floor()
	d.confirmed.connect(func() -> void: intent.emit("round"))
	send_dialog = d
	add_child(d)
	return false


## Shows playback frame `t` (a view selection).
func set_tick(t: int) -> void:
	tick = clampi(t, 0, maxi(0, _frames().size() - 1))
	if board != null and step() == STEP_PLAYBACK:
		board.frame = _frames()[tick]
		board.queue_redraw()
		look_skin().mark_dirty()
		_build_moments()
		if holo_on() and _seated != null:
			_holo_dress(_board_rect())


## Closes the playback of the round shown (back to planning, or to CONTINUE when the raid is over).
func close_playback() -> void:
	var ev: Variant = gs.c.rev
	seen_round = int((ev as Dictionary).get("round", -1)) if ev is Dictionary else -1
	tick = 0
	playing = false
	_rebuild()


# ---------------------------------------------------------------- panels

func _panel(nm: String, r: Rect2) -> VBoxContainer:
	var bg := PanelContainer.new()
	bg.name = nm
	bg.position = r.position
	bg.size = r.size
	bg.add_theme_stylebox_override("panel", BHqLook.glass(Color(TEAL, 0.6), Color(PANEL, GLASS_ALPHA), UiTheme.SP_XS))
	add_child(bg)
	var sc := ScrollContainer.new()
	sc.name = "S"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER  # SC4c: the wheel still scrolls; no bar on the glass
	bg.add_child(sc)
	var v := VBoxContainer.new()
	v.name = "V"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v


## A move button: disabled with the short reason in red (full sentence on hover) when `why` refuses it.
## PTT2b: the level-up pick as one button that opens the wheel (TalentPickPanel) for the operative record `rec`; the pick move it
## confirms goes up as `intent`.
func _pick_button(parent: Control, rec: Dictionary) -> void:
	var b := Button.new()
	b.text = tr("PICK TALENT")
	b.name = "PickTalent_%d" % int(rec["id"])
	b.pressed.connect(func() -> void:
		TalentPickPanel.open(self, gs.RK, rec, func(id: String) -> bool: return gs.cell != null and not gs.cell.bench_of(id).is_empty(), TalentWheel.sheet_full_of(gs.cc),
			func(m: String) -> void: intent.emit(m), true))
	_kit_chip(b)
	parent.add_child(b)


func _mv(parent: Control, text: String, move: String, why: Dictionary = {}, quiet: bool = false) -> Button:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var b := Button.new()
	b.text = text
	b.name = "Move_" + move.replace(":", "_").replace("@", "_")
	b.set_meta("move", move)
	b.disabled = not why.is_empty()
	UiTip.note(b, BWords.why(why) if not why.is_empty() else "")
	b.pressed.connect(func() -> void: intent.emit(move))
	_kit_chip(b)
	row.add_child(b)
	if not why.is_empty() and not quiet:
		row.add_child(make_label(BWords.short(why), UiTheme.font_px(UiTheme.CAPTION), PENCIL_RED))
	buttons[move] = b
	return b


## SC2b (A-159 item 1): a step panel takes its content's height (up to its rect), so the city shows below it instead of
## under a full-height slab. `v` is the VBox `_panel` made.
func _fit_panel(v: VBoxContainer, max_h: float) -> void:
	# fitted again whenever the content's size changes (wrapped rows once laid out; art's badges dressed in after)
	if not v.minimum_size_changed.is_connected(_refit.bind(v, max_h)):
		v.minimum_size_changed.connect(_refit.bind(v, max_h))
	_refit(v, max_h)


func _refit(v: VBoxContainer, max_h: float) -> void:
	if not is_instance_valid(v) or v.get_parent() == null or v.get_parent().get_parent() == null:
		return
	var bg: PanelContainer = v.get_parent().get_parent() as PanelContainer
	if bg == null:
		return
	var sb: StyleBox = bg.get_theme_stylebox("panel")
	var pad: float = sb.get_minimum_size().y if sb != null else 0.0
	bg.size.y = minf(max_h, v.get_combined_minimum_size().y + pad + UiTheme.SP_S)


## SC2b: an amber chip (the plates' "not placed" tag): one per roster entry, its count in the word.
func _amber_chip(word: String) -> Control:
	var c: PanelContainer = BRewardLook.tag_box(word, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), BRewardLook.AMBER, BHqLook.GLASS)
	c.name = "NotPlaced"
	return c


func _head(parent: Control, text: String, col: Color = PUNK) -> void:
	parent.add_child(make_label(text, UiTheme.font_px(UiTheme.LABEL), col))


func _wname(key: String) -> String:
	var w: Resource = gs.RK.weapons.get(key)
	return TextDb.t(w, "display_name") if w != null else key


func _build_order(st: BRaidState) -> void:
	order = BRaidWorkOrder.new()
	order.name = "WorkOrder"
	order.k = gs.RK
	order.rows = BRaidWorkOrder.rows_of(st)
	order.round_now = _round_shown(st) if gs.c.screen != BCampaignState.SCREEN_BRIEF else 0  # the round the strip shows (A-135 gap 2)
	order.heat = int(gs.c.rctx.get("thr", 0))
	var sr: Variant = gs.c.rctx.get("sr")
	order.target = String((sr as Dictionary).get("target", "")) if sr is Dictionary else tr("OUR HQ")
	var lk: RaidLook = RaidLook.shared()
	# SC4c: art's folded card and its unfold key hang below the control's own height: the column starts under them
	var foot: float = lk.doc_pad + lk.corner_size.y + lk.glyph_px * 1.6
	var h: float = maxf(minf(order.needed_height(), ORDER_MAX_H), foot)
	var top: float = _build_talent_panels(st)  # AV1 (PTT2): the talent panels sit at the top of the raid info, the work order under them
	order.position = Vector2(_vs().x - RIGHT_W, top)
	order.size = Vector2(RIGHT_W, h)
	add_child(order)


## PTT2 (wheel2): one "active from talents" panel per stationed operative, at the top of the raid info column. Returns the y the
## column's next block starts at (0 when there are no panels).
func _build_talent_panels(st: BRaidState) -> float:
	if gs.c.w2 == 0:
		return 0.0
	var rows: Array = BRaidTalentPanels.data(st, gs.RK)
	if rows.is_empty():
		return 0.0
	var tp := BRaidTalentPanels.new().setup(rows, TEAL, GlassPanel.FILL, gs.RK)
	tp.position = Vector2(_vs().x - RIGHT_W, 0.0)
	tp.custom_minimum_size = Vector2(RIGHT_W, 0.0)
	add_child(tp)
	return tp.get_combined_minimum_size().y + 6.0


## The crew seam (art's RaidCrewLook sits in it: shown on the aftermath, where its LEVEL UP chips and salvage live). While
## planning, the roster is the polaroid row and the items are the shelf's NOT PLACED tray (SC5c; `_build_hud`).
func _build_crew(_st: BRaidState) -> void:
	var v := _panel("CrewPanel", Rect2(0, 0, LEFT_W, _vs().y - STRIP_H))
	(v.get_parent().get_parent() as PanelContainer).add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_head(v, tr("CREW"))
	_fit_panel(v, _vs().y - STRIP_H)


func _build_strip(st: BRaidState) -> void:
	var bar := HBoxContainer.new()
	bar.name = "RaidStrip"
	bar.position = Vector2(LEFT_W + 8, _vs().y - STRIP_H + 8)
	bar.add_theme_constant_override("separation", 22)
	add_child(bar)
	var rounds: int = _round_total(st)
	# RH1: rounds, CORE and leaked only (credits are the HUD bar's)
	var facts: Array = [tr("ROUND %d / %d") % [_round_shown(st), rounds], tr("CORE %d / %d") % [int(st.d.get("core", 0)), st.lv.core],
		tr("LEAKED %d") % int(st.d.get("leak", 0))]
	for f in facts:
		bar.add_child(make_label(String(f), UiTheme.font_px(UiTheme.LABEL), INK))


func _build_primary(sp: String, st: BRaidState) -> void:
	var box := HBoxContainer.new()
	box.name = "PrimaryBox"
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var text: String = ""
	var move: String = ""
	# SC4c: UNDO / RESTART RAID are small chips at the bottom left (the plates' undo chip), not beside SEND IT
	var chips := HBoxContainer.new()
	chips.name = "UndoChips"
	chips.add_theme_constant_override("separation", UiTheme.SP_S)
	add_child(chips)
	if sp == STEP_BRIEF or sp == STEP_AFTER:
		var hq := Button.new()
		hq.name = "OpenHq"
		hq.text = tr("HQ WORKSHOP")
		hq.pressed.connect(func() -> void: hq_requested.emit())
		_kit_chip(hq)
		buttons["OpenHq"] = hq
		box.add_child(hq)
	match sp:
		STEP_BRIEF:
			var room: int = gs.c.credits - gs.raid.slot_cost_total()
			if bring < 0 or bring > room:
				bring = maxi(0, room)
			text = _deploy_text()
			move = "deploy:%d" % bring
		STEP_PLAN:
			if st.d.get("result") != null:
				text = tr("CONTINUE")
				move = "continue"
			else:
				text = tr("SEND IT")
				move = "round"
				# SC5f: UNDO is a real control, SEND IT's language (display face, die-cut plate) with its Z key cap; it is dimmed only
				# when the rules have nothing to undo.
				var urow := HBoxContainer.new()
				urow.name = "UndoRow"
				urow.add_theme_constant_override("separation", UiTheme.SP_S)
				var u := Button.new()
				u.name = "Undo"
				u.text = tr("UNDO")
				u.set_meta("move", "undo")
				u.disabled = gs.c.rundo.is_empty()
				UiTip.note(u, tr("Undo the last planning move (never past a round)."))
				u.custom_minimum_size = UNDO_SIZE * _u()
				u.pressed.connect(func() -> void: intent.emit("undo"))
				_undo_style(u)
				buttons["undo"] = u
				urow.add_child(u)
				var zk: Control = _keycap(tr("Z"))  # the key that undoes (SC5c)
				zk.name = "UndoKey"
				urow.add_child(zk)
				urow.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # RH1: UNDO + Z sit beside SEND IT, level with its plate
				box.add_child(urow)
				_build_inventory_chip(st)
			if dev:
				var rs := Button.new()
				rs.name = "RestartRaid"
				rs.text = tr("RESTART RAID")
				_kit_chip(rs)
				rs.pressed.connect(func() -> void: restart_requested.emit())
				buttons["RestartRaid"] = rs
				chips.add_child(rs)
		STEP_PLAYBACK:
			text = tr("DONE")
		STEP_AFTER:
			text = tr("CONTINUE")
			move = "continue"
	# CO1: the primary verb is a die-cut vinyl sticker (TO FIELD SUPPLY yellow, SEND IT pink, CONTINUE white)
	var fill: VinylSticker.Fill = VinylSticker.Fill.YELLOW if sp == STEP_BRIEF else (VinylSticker.Fill.PINK if move == "round" else VinylSticker.Fill.WHITE)
	var b: VinylButton = VinylButton.new(text, fill, UiTheme.HEADING)
	b.name = "Primary"
	UiTip.note(b, (tr("bring %d credits") % bring + "  .  " if sp == STEP_BRIEF else "") + tr("SPACE"))
	if move != "":
		b.set_meta("move", move)
		if move == "round":
			b.pressed.connect(func() -> void: send_it())  # RAIDUX1: asks first with an undocked weapon
		else:
			b.pressed.connect(func() -> void: intent.emit(move))
		if move == "round" and not BCampaignRaid.can_start(st):
			b.disabled = true
			UiTip.note(b, BWords.why({"why": BCampaignRaid.WHY_ROUND, "rule": "pending"}))
	else:
		b.pressed.connect(close_playback)
	buttons["Primary"] = b
	if move != "":
		buttons[move] = b
	var wrap := VBoxContainer.new()
	wrap.name = "PrimaryWrap"
	wrap.add_theme_constant_override("separation", 0)
	# RS1b pass 10 (judge raid_ig13: "SEND IT needs at least 12 px of padding inside its button"): the verb sticker sits
	# on the HUD's glass plate with PRIMARY_PAD room on every side (the plate passes the mouse to the sticker)
	var plate := PanelContainer.new()
	plate.name = "PrimaryPlate"
	plate.mouse_filter = Control.MOUSE_FILTER_PASS
	var psb := GlassPanel.new(BRewardLook.GLASS, BHqLook.cyan(), false, false)
	psb.set_content_margin_all(PRIMARY_PAD * _u())
	plate.add_theme_stylebox_override("panel", psb)
	plate.add_child(b)
	wrap.add_child(plate)
	var hint: Control = _keycap(tr("SPACE"))
	hint.name = "PrimaryHint"
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wrap.add_child(hint)
	box.add_child(wrap)
	box.reset_size()
	box.position = Vector2(_vs().x - box.size.x - EDGE_INSET, _vs().y - box.size.y - UiTheme.SP_S)
	_small_chips(chips)
	chips.reset_size()
	if sp == STEP_PLAN and st.d.get("result") == null:
		# SC5c: the column right of the shelf, stacked up from SEND IT: UNDO + Z, then INVENTORY
		# SC5f: kept on screen (the dev strip's RESTART RAID widens the row)
		# RH1: UNDO + Z sit beside SEND IT (left of it, in its box); the dev chips (RESTART RAID) and INVENTORY stack over it, right aligned
		var cx: float = box.position.x + (box.size.x - chips.size.x) * 0.5
		chips.position = Vector2(clampf(cx, UiTheme.SP_S, _vs().x - chips.size.x - EDGE_INSET), box.position.y - chips.size.y - UiTheme.SP_XS)
		var inv_chip: Control = buttons.get("InventoryToggle")
		if inv_chip != null:
			inv_chip.position = Vector2(box.position.x + box.size.x - inv_chip.size.x, chips.position.y - inv_chip.size.y - UiTheme.SP_XS)
	else:
		chips.position = Vector2(UiTheme.SP_S, _vs().y - chips.size.y - UiTheme.SP_S)


## SC5c: INVENTORY n > (the collapsible tray of the step panel, opened by this chip) at the top of the right column.
func _build_inventory_chip(st: BRaidState) -> void:
	var arm: Array = RaidPlan.armory(st)
	if arm.is_empty():
		return
	var u: float = _u()
	var tg := Button.new()
	tg.name = "InventoryToggle"
	tg.toggle_mode = true
	tg.button_pressed = _inv_open
	tg.text = "%s  %d  %s" % [tr("INVENTORY"), arm.size(), "v" if _inv_open else ">"]
	tg.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tg.position = Vector2(COL_X, INV_Y) * u
	tg.size = Vector2(COL_W, INV_H) * u
	tg.add_theme_font_override("font", Palette.display())
	tg.add_theme_font_size_override("font_size", maxi(UiTheme.font_px(UiTheme.CAPTION), roundi(UiTheme.font_px(UiTheme.LABEL) * 0.9)))
	GlassPanel.style_chip(tg, TEAL, TEAL)
	tg.add_theme_font_override("font", Palette.display())
	tg.pressed.connect(func() -> void:
		_inv_open = not _inv_open
		_rebuild())
	buttons["InventoryToggle"] = tg
	add_child(tg)


## SC4c: the buttons of `row` as small glass chips (caption size, the plates' undo chip).
func _small_chips(row: Control) -> void:
	for ch in row.get_children():
		var bt := ch as Button
		if bt != null:
			_kit_chip(bt)


## RH1: one button as the kit's small glass chip (caption size, teal keyline, lime on hover): no default Godot button is left on
## the raid screen.
func _kit_chip(bt: Button) -> void:
	GlassPanel.style_chip(bt, TEAL, Palette.TEXT_HI)
	bt.add_theme_font_override("font", Palette.display())
	bt.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.CAPTION))
	bt.add_theme_color_override("font_hover_color", BRewardLook.LIME)


## SC5f: a key cap (the word of the key in a small glass box with a keyline), the hint under SEND IT and beside UNDO.
func _keycap(word: String) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := GlassPanel.new(Color(BHqLook.GLASS, GLASS_ALPHA), Color(TEAL, 0.9), false, false)
	sb.set_content_margin(SIDE_LEFT, UiTheme.SP_S)
	sb.set_content_margin(SIDE_RIGHT, UiTheme.SP_S)
	sb.set_content_margin(SIDE_TOP, 1.0)
	sb.set_content_margin(SIDE_BOTTOM, 1.0)
	p.add_theme_stylebox_override("panel", sb)
	var l: Label = BRewardLook.text(word, Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), TEXT_KEY)
	p.add_child(l)
	return p


## SC5f / CO1: UNDO is a real control, a glass chip in the teal of the shelf's chips at SEND IT's lettering size; dimmed (never a
## ghost) when disabled.
func _undo_style(b: Button) -> void:
	GlassPanel.style_chip(b, TEAL, Palette.TEXT_HI)
	b.add_theme_font_override("font", Palette.display())
	b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.LABEL))
	b.add_theme_color_override("font_hover_color", BRewardLook.LIME)


## The brief's primary word: round 1 of a raid with the Field Supply goes TO FIELD SUPPLY, a later stop goes TO THE STOP (the
## credits brought stay on the CREDITS TO BRING box and the button's tooltip).
func _deploy_text() -> String:
	var st: BRaidState = shown_state()
	var first: bool = (gs.c.rctx.get("fell", []) as Array).is_empty() and st != null and st.lv.armory_rule != 0
	return tr("TO FIELD SUPPLY") if first else tr("TO THE STOP")


## Restyles a step panel's backing (`_panel`) as the plates' terminal glass with an `edge` keyline.
func _glass(v: VBoxContainer, edge: Color) -> void:
	var bg: PanelContainer = v.get_parent().get_parent() as PanelContainer
	if bg != null:
		var sb := GlassPanel.new(Color(BRewardLook.GLASS, GLASS_ALPHA), edge, false, false)
		sb.set_content_margin(SIDE_LEFT, UiTheme.SP_S)
		sb.set_content_margin(SIDE_RIGHT, UiTheme.SP_S)
		sb.set_content_margin(SIDE_TOP, UiTheme.SP_S)
		sb.set_content_margin(SIDE_BOTTOM, UiTheme.SP_S)
		bg.add_theme_stylebox_override("panel", sb)


# ---------------------------------------------------------------- step 1: brief

func _build_brief(v: VBoxContainer) -> void:
	var rc: Dictionary = gs.c.rctx
	_glass(v, BHqLook.cyan())
	# SC2b (A-159 item 1): compact cards, not a long text list. A card per slot (its kind buttons in a row; a refused kind
	# is dimmed, its sentence on the tooltip), one row per operative (where they fight, a small EVACUATE), the bank row.
	var head := HBoxContainer.new()
	head.name = "BriefHead"
	v.add_child(head)
	head.add_child(make_label(String(rc.get("name", "")), UiTheme.font_px(UiTheme.LABEL), PUNK))
	head.add_child(_amber_chip(tr("slot cost %d   supply %d") % [gs.raid.slot_cost_total(), int(rc.get("supply", 0))]))
	if rc.has("retry"):  # SY34: the Heat 100 raid that follows a lost AUTOCLAVE fight says what it is
		var rl: Label = make_label(tr("HQ retry: one more wave, bigger waves"), UiTheme.font_px(UiTheme.CAPTION), PUNK)
		rl.name = "RetryLine"
		v.add_child(rl)
	for sl in rc.get("slots", []):
		var card := PanelContainer.new()
		card.name = "SlotCard_%s" % String(sl["id"])
		card.add_theme_stylebox_override("panel", BHqLook.glass(Color(TEAL, 0.6), BHqLook.GLASS, UiTheme.SP_XS))
		v.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 0)
		card.add_child(cv)
		cv.add_child(make_label("%s  %s  L%d" % [String(sl["id"]), String(sl["kind"]), int(sl.get("lv", 1))], UiTheme.font_px(UiTheme.CAPTION), INK))
		var g := HFlowContainer.new()
		cv.add_child(g)
		for kd in gs.cr.slot_kinds:
			var m: String = "slot:%s@%s" % [String(sl["id"]), kd]
			# The rules' refusal before the press (v42 BCampaignRaid.slot_why: already that kind, or the credits).
			var why: Dictionary = gs.raid.slot_why(String(sl["id"]), kd)
			if String(why.get("rule", "")) == "already":
				why["short"] = tr("now")
			_mv(g, kd, m, why, true)
	var R: Dictionary = gs.raid.roster_of()
	for o in gs.c.crew:
		var w: Dictionary = (R.get("where", {}) as Dictionary).get(str(o.id), {})
		var wr := HBoxContainer.new()
		wr.name = "Who_%d" % o.id
		v.add_child(wr)
		# PRS2: the raid setup picks the active crew: a benched operative does not fight (FIELD brings it in, up to `active_max`),
		# an active one can sit out (BENCH); the raid below is built from the active ones
		var benched: bool = gs.is_benched(o.id)
		var wl: Label = make_label("%s  %s" % [o.cs, tr("on the bench") if benched else _where_word(String(w.get("kind", "")))], UiTheme.font_px(UiTheme.CAPTION), INK)
		wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wr.add_child(wl)
		var cm: String = "field" if benched else "bench"
		_mv(wr, tr("FIELD") if benched else tr("BENCH"), "%s:%d" % [cm, o.id], gs.crew_why(cm, str(o.id)), true)
		if not benched:
			_mv(wr, tr("EVACUATE"), "evac:%d" % o.id, gs.raid.evac_why(o.id), true)
	_head(v, tr("CREDITS TO BRING"), TEAL)
	var room: int = maxi(0, gs.c.credits - gs.raid.slot_cost_total())
	var spin := SpinBox.new()
	spin.name = "Bring"
	spin.min_value = 0
	spin.max_value = room
	spin.value = clampi(bring, 0, room) if bring >= 0 else room
	spin.value_changed.connect(func(x: float) -> void:
		bring = int(x)
		var p: Button = buttons.get("Primary")
		if p != null:
			var m: String = "deploy:%d" % bring
			p.text = _deploy_text()
			if p is VinylButton:
				(p as VinylButton).sticker.text = p.text.to_upper()
			p.set_meta("move", m)
			for cn in p.pressed.get_connections():
				p.pressed.disconnect(cn["callable"])
			p.pressed.connect(func() -> void: intent.emit(m)))
	buttons["Bring"] = spin
	v.add_child(ValueStepper.new(spin, "Bring"))


func _where_word(kind: String) -> String:
	match kind:
		BCampaignRaid.KIND_SITE: return tr("holds the site")
		BCampaignRaid.KIND_SUPPORT: return tr("supports")
		BCampaignRaid.KIND_HQ: return tr("at HQ")
		BCampaignRaid.KIND_RECALL: return tr("recalled to HQ")
		BCampaignRaid.KIND_AWAY: return tr("away")
		BCampaignRaid.KIND_OUT: return tr("not in this fight")
	return kind


# ---------------------------------------------------------------- step 2: plan

func _build_plan(v: VBoxContainer, s: BRaidState) -> void:
	var k: RaidContent = gs.RK
	if s.d.get("result") != null:
		return  # M9RAIDEND: the end is the stamp's moment (BRaidEnd, laid at the aftermath), not a text bar
	for o in s.d["ops"]:
		var offers: Array = o.get("offers", [])
		if offers.is_empty():
			continue
		_head(v, tr("%s: PICK A TALENT") % String(o["cs"]), Palette.CELL_ACID)
		var first: Array = offers[0]
		if gs.wheel_on() and o.get("wheel") is Dictionary:  # PTT2b: the pick is made on the wheel
			_pick_button(v, o)
			continue
		for i in first.size():
			var tk: String = String((first[i] as Dictionary).get("k", ""))
			var tres: Resource = k.talents.get(tk)
			_mv(v, TextDb.t(tres, "display_name") if tres != null else tk, "talent:%d@%d" % [int(o["id"]), i],
				RaidPlan.why_talent(s, int(o["id"]), i))
	# RH2: the round's upgrades (mods, RARE, FORTIFY, TRAIN) are the UPGRADES tab of the shelf (BRaidShelf), not a strip of their
	# own; the right column keeps the talents, the inventory tray and the merges (and is hidden when it has none).
	var arm: Array = RaidPlan.armory(s)
	# SC4c: the inventory and SELL are their own collapsible tray (closed it is one chip with the count), never a long list
	var inv := VBoxContainer.new()
	inv.name = "InventoryTray"
	v.add_child(inv)
	inv.visible = _inv_open
	var merges: Dictionary = {}
	for w in arm:
		var key: String = String(w["k"])
		var wc := PanelContainer.new()
		wc.name = "InvCard_%d" % int(w["id"])
		wc.add_theme_stylebox_override("panel", BRewardLook.box(BRewardLook.BODY, BRaidLook.weapon_color(k, key), BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
		inv.add_child(wc)
		var wv := VBoxContainer.new()
		wv.add_theme_constant_override("separation", 0)
		wc.add_child(wv)
		var wh := HBoxContainer.new()
		wv.add_child(wh)
		wh.add_child(BHqLook.icon(k, key, false, TILE_HERO, Palette.PAPER))
		var wl := make_label("%s%s" % [_wname(key), "*".repeat(maxi(0, int(w.get("st", 1)) - 1))], UiTheme.font_px(UiTheme.CAPTION),
			BRaidLook.weapon_color(k, key))
		UiTip.note(wl, wl.text)
		wh.add_child(wl)
		var row := HFlowContainer.new()
		wv.add_child(row)
		for o in s.d["ops"]:
			_mv(row, tr("TO %s") % String(o["cs"]), "equip:%d:%d" % [int(w["id"]), int(o["id"])], RaidPlan.why_equip(s, int(w["id"]), int(o["id"])))
		_mv(row, tr("SELL +%d") % RaidPlan.sell_value(s, k, w), "sell:%d" % int(w["id"]), RaidPlan.why_sell(s, int(w["id"])))
		merges["%s:%d" % [key, int(w.get("st", 1))]] = true
	for w in s.d["wpns"]:
		merges["%s:%d" % [String(w["k"]), int(w.get("st", 1))]] = true
	var mk: Array = merges.keys()
	IdSort.sort_ids(mk)
	var mgrid := GridContainer.new()
	mgrid.name = "MergeCards"
	mgrid.columns = 2
	mgrid.add_theme_constant_override("h_separation", UiTheme.SP_S)
	mgrid.add_theme_constant_override("v_separation", UiTheme.SP_S)
	v.add_child(mgrid)
	for m in mk:
		var key: String = String(m).get_slice(":", 0)
		var st: int = int(String(m).get_slice(":", 1))
		if RaidPlan.merge_plan(s, k, key, st) != null:
			_card(mgrid, tr("MERGE %s%s") % [_wname(key), "*".repeat(st)], BHqLook.icon(k, key, false, TILE_ICON, Palette.PAPER), -1,
				"merge:%s:%d" % [key, st], RaidPlan.why_merge(s, k, key, st), BRaidLook.weapon_color(k, key))
	var minv: Array = s.d.get("minv", [])
	for md in minv:
		var row2 := HFlowContainer.new()
		v.add_child(row2)
		row2.add_child(make_label(String(md.get("k", "")), UiTheme.font_px(UiTheme.CAPTION), TEAL))
		for w in s.d["wpns"]:
			if w.get("hold") != null:
				_mv(row2, tr("ON %s") % _wname(String(w["k"])), "mfit:%d@%d" % [int(md["id"]), int(w["id"])], RaidPlan.why_fit(s, k, int(md["id"]), int(w["id"])))
	# SC5h: the column is glass only while it holds something (a talent pick, the open inventory, a merge, a mod to fit)
	var used: bool = false
	for ch in v.get_children():
		var cc := ch as Control
		if cc == null or not cc.visible or (cc == mgrid and mgrid.get_child_count() == 0) or (cc == inv and arm.is_empty()):
			continue
		used = true
	var bg: Control = v.get_parent().get_parent() as Control
	if bg != null:
		bg.visible = used
	if used:
		_glass(v, Color(BRewardLook.AMBER if RaidRolls.is_resupply(s) else BRewardLook.LIME, UPGRADES_EDGE_ALPHA))


## RH2: the round's upgrades as the shelf's UPGRADES tab: a scroll holding the chip grid (`ShopCards`), each chip the upgrade's name
## (it wraps, never cut) and its price, the full effect on the tooltip (the rules' own words). Null = nothing to buy (no tab).
func _build_upgrades_tab(s: BRaidState, k: RaidContent) -> Control:
	var u: float = _u()
	var chips: Array[Button] = []
	var ms: Array = s.d.get("mshop", []) if s.d.get("mshop") is Array else []
	for i in ms.size():
		if ms[i] == null:
			continue
		var mres: Resource = k.mods.get(String(ms[i]))
		var effect: String = ""
		var mname: String = String(ms[i])
		if mres != null:
			mname = TextDb.t(mres, "display_name")
			effect = BWords.clean_text(TextDb.t(mres, "text"))
		chips.append(_upgrade_chip(mname, effect, null, RaidPlan.mod_cost(s, k, String(ms[i])), "mbuy:%d" % i, RaidPlan.why_mbuy(s, k, i), TEAL, u))
	var rare_name: String = ""
	var auc: Variant = s.d.get("auction")
	if auc is Dictionary and (auc as Dictionary).get("wpn") is Dictionary:
		var aw: Dictionary = (auc as Dictionary)["wpn"]
		rare_name = _wname(String(aw.get("k", ""))) + "*".repeat(maxi(0, int(aw.get("st", 1)) - 1))
	chips.append(_upgrade_chip(tr("RARE"), tr("Rare weapon: %s") % rare_name if rare_name != "" else "", null, s.lv.rare_cost, "rare",
		RaidPlan.why_rare(s), BRewardLook.AMBER, u))
	chips.append(_upgrade_chip(tr("FORTIFY  %dc") % RaidPlan.fort_cost(s), tr("+%d HP barricade at a claimed site") % s.lv.fort_hp, null, RaidPlan.fort_cost(s), "fort",
		RaidPlan.why_fort(s), BRewardLook.AMBER, u))
	for o in s.d["ops"]:
		var badge: Control = BHqLook.class_badge(String(o.get("cls", "")), UPG_ICON_PX * u)
		chips.append(_upgrade_chip(tr("TRAIN %s") % String(o["cs"]), tr("+%d XP toward the next level") % s.lv.train_xp, badge, RaidPlan.train_cost(s),
			"train:%d" % int(o["id"]), RaidPlan.why_train(s, int(o["id"])), BRaidLook.class_color(gs.cr.op_classes, String(o.get("cls", ""))), u))
	var shown: Array[Button] = []
	for c in chips:
		if c != null:
			shown.append(c)
	if shown.is_empty():
		return null
	var sc := ScrollContainer.new()
	sc.name = "UpgradesTab"
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var grid := GridContainer.new()
	grid.name = "ShopCards"
	grid.columns = UPG_COLS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", roundi(UPG_GAP * u))
	grid.add_theme_constant_override("v_separation", roundi(UPG_GAP * u))
	sc.add_child(grid)
	for c in shown:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(c)
	return sc


## SC5h: one upgrade chip (the move's button, meta "move"): its glyph (TRAIN's class badge), the name and the price ("N cr") on
## one line, the effect line under it; a refused one is dimmed with its price in red and the rules' reason on hover. Returns
## null for an offer slot with nothing in it (the rules' "no such thing").
func _upgrade_chip(nm: String, effect: String, icon: Control, cost: int, move: String, why: Dictionary, col: Color, u: float) -> Button:
	if String(why.get("why", "")) == RaidPlan.WHY_NO_SUCH:
		if icon != null:
			icon.free()
		return null
	var refused: bool = not why.is_empty()
	var b := Button.new()
	b.name = "Move_" + move.replace(":", "_")
	b.set_meta("move", move)
	b.custom_minimum_size = UPG_CHIP * u
	b.disabled = refused
	UiTip.note(b, "%s  %s\n%s" % [nm.get_slice("  ", 0), tr("$%d") % cost, effect] + ("\n" + BWords.why(why) if refused else ""))
	GlassPanel.style_chip(b, col)
	b.pressed.connect(func() -> void: intent.emit(move))
	var inner := HBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = UiTheme.SP_S
	inner.offset_right = -UiTheme.SP_S
	inner.add_theme_constant_override("separation", UiTheme.SP_S)
	inner.modulate.a = UPG_REFUSED_ALPHA if refused else 1.0
	b.add_child(inner)
	if icon != null:
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inner.add_child(icon)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", 0)
	inner.add_child(texts)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(top)
	var nl: Label = BRewardLook.text(nm.get_slice("  ", 0), Palette.display(), maxi(9, roundi(UPG_NAME_PX * u)), Color(col.lerp(Palette.TEXT_HI, 0.5)))
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD
	nl.custom_minimum_size = Vector2(UPG_NAME_MIN_W * u, 0)
	top.add_child(nl)
	var pl: Label = BRewardLook.text(tr("$%d") % cost, Palette.display(), maxi(9, roundi(UPG_PRICE_PX * u)), PENCIL_RED if refused else BHqLook.cyan())
	pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(pl)
	# RH1: the effect lives on the tooltip (set above), so the chip is just the name and the price
	buttons[move] = b
	return b


## SC2b (A-159 item 4), SC4c: one card of the shop as the plates' sticker tile: the vinyl plate (die-cut edge in `col`), the
## pictogram as the hero (`icon`; without one the card's word is lettered as the hero), the cost coin top left (none for
## `cost` < 0), the stars top right; no name on the tile (the name and price are on the tooltip); refused = dimmed, its short
## word in red under it, the sentence on the tooltip. An offer slot with nothing in it (the rules' "no such thing") is left
## out. The card is the move's button (meta "move"). Returns null when left out.
func _card(parent: Control, nm: String, icon: Control, cost: int, move: String, why: Dictionary, col: Color, stars: int = 0) -> Button:
	var word: String = nm.get_slice("  ", 0)  # a name that carries its price on the tooltip (FORTIFY  4c) is lettered without it
	if String(why.get("why", "")) == RaidPlan.WHY_NO_SUCH:
		if icon != null:
			icon.free()
		return null
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 0)
	parent.add_child(cell)
	var b := Button.new()
	b.name = "Move_" + move.replace(":", "_")
	b.set_meta("move", move)
	b.custom_minimum_size = TILE_SIZE
	b.disabled = not why.is_empty()
	var head: String = nm if nm.contains("  ") else ("%s  %dc" % [nm, cost] if cost >= 0 else nm)
	UiTip.note(b, head + ("\n" + BWords.why(why) if not why.is_empty() else ""))
	b.add_theme_stylebox_override("normal", BRewardLook.box(BRewardLook.BODY, col, BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	b.add_theme_stylebox_override("hover", BRewardLook.box(BHqLook.bg_hot(), BRewardLook.LIME, BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	b.add_theme_stylebox_override("pressed", BRewardLook.box(BHqLook.bg_hot(), BRewardLook.LIME, BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	b.add_theme_stylebox_override("disabled", BRewardLook.box(BRewardLook.BODY, Color(col, 0.3), BRewardLook.EDGE_PX, BRewardLook.CORNER_PX))
	b.pressed.connect(func() -> void: intent.emit(move))
	var dim: float = 0.4 if b.disabled else 1.0
	if icon != null:
		icon.position = (TILE_SIZE - icon.size) * 0.5
		b.add_child(icon)
	else:
		var hero := BRewardLook.text(word, Palette.display(), UiTheme.font_px(UPGRADES_WORD_PX), Color(col, dim))
		hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hero.clip_text = true
		hero.position = Vector2(UiTheme.SP_XL, 0)
		hero.size = Vector2(TILE_SIZE.x - UiTheme.SP_XL * 2.0, TILE_SIZE.y)
		b.add_child(hero)
	if cost >= 0:
		var dot := Control.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.position = Vector2(UiTheme.SP_S, (TILE_SIZE.y - 26.0) * 0.5)
		dot.size = Vector2(26, 26)
		var dpx: int = UiTheme.font_px(UiTheme.LABEL)
		dot.draw.connect(func() -> void:
			dot.draw_circle(Vector2(13, 13), 13.0, Color(Palette.INK, dim))
			dot.draw_circle(Vector2(13, 13), 11.0, Color(Palette.RESIST_GOLD, dim))
			dot.draw_string(Palette.display(), Vector2(0, 13 + dpx * 0.36), str(cost), HORIZONTAL_ALIGNMENT_CENTER, 26, dpx, Color(Palette.INK, dim)))
		b.add_child(dot)
	if stars > 1:
		var sl := BRewardLook.text(BHqLook.stars(stars), Palette.mono(), UiTheme.font_px(UiTheme.CAPTION), Color(BRewardLook.POWER_GOLD, dim))
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sl.position = Vector2(TILE_SIZE.x - UiTheme.SP_S - 40.0, UiTheme.SP_XS)
		b.add_child(sl)
	buttons[move] = b
	cell.add_child(b)
	if not why.is_empty() and String(why.get("why", "")) != RaidPlan.WHY_NO_SUCH:
		cell.add_child(make_label(BWords.short(why), UiTheme.font_px(UiTheme.CAPTION), PENCIL_RED))
	return b


# ---------------------------------------------------------------- step 4: aftermath

func _build_after() -> void:
	var r: Rect2 = _side_rect()  # SC2: the report sits in the right column; the result reads on the map (BRaidMoments)
	var bg := PanelContainer.new()
	bg.name = "FactsPanel"
	bg.set_meta("facts", facts_data())  # the facts as data beside the worded rows (A-135 gap 5)
	bg.position = r.position
	bg.size = r.size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Palette.NOTE_PAPER, 0.96)
	bg.add_theme_stylebox_override("panel", sb)
	add_child(bg)
	# SC2b (A-159 item 3): the report is a page that slides in after the map moment has played (`raid_report_in`: its delay
	# is the moment's time), once per aftermath, not again on every rebuild (a relic pick, a talent).
	# the page fits its contents (critic r1: no scrollbar); only a report taller than the screen scrolls inside it
	var sc := ScrollContainer.new()
	sc.name = "S"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	var a: Dictionary = gs.c.after
	v.add_child(make_label(String(a.get("dist", tr("RAID"))), UiTheme.font_px(UiTheme.HEADING), Palette.INK))
	var grid := GridContainer.new()
	grid.name = "Facts"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	v.add_child(grid)
	for row in BRaidFacts.rows(a, gs.c.crew):
		grid.add_child(make_label(String(row[0]), UiTheme.font_px(UiTheme.LABEL), Palette.HARM_INK))
		var val: Label = make_label(String(row[1]), UiTheme.font_px(UiTheme.LABEL), Palette.INK)
		val.autowrap_mode = TextServer.AUTOWRAP_WORD  # SC2b: a long value wraps inside the card (it ran off the right edge)
		val.custom_minimum_size.x = REPORT_VALUE_W
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(val)
	var rel: Array = a.get("relics", [])
	if not rel.is_empty() and not bool(a.get("relicTaken", false)):
		var rr := HFlowContainer.new()
		v.add_child(rr)
		for id in rel:
			var rp: String = "res://content/b/relic/b_relic_%s.tres" % String(id).to_lower()
			var res: Resource = load(rp) if ResourceLoader.exists(rp) else null
			_mv(rr, TextDb.t(res, "display_name") if res != null else String(id).to_upper(), "relic:%s" % String(id))
		_mv(rr, tr("SKIP"), "relic:skip")
	for o in gs.c.crew:
		if o.offers.is_empty():
			continue
		var tr_row := HFlowContainer.new()
		v.add_child(tr_row)
		tr_row.add_child(make_label(tr("%s: talent") % o.cs, UiTheme.font_px(UiTheme.CAPTION), Palette.INK))
		var first: Array = o.offers[0]
		if gs.wheel_on():  # PTT2b: the pick is made on the wheel
			_pick_button(tr_row, gs.raid.op_record(o))
			continue
		for i in first.size():
			var tk: String = String((first[i] as Dictionary).get("k", ""))
			var tres: Resource = gs.RK.talents.get(tk)
			_mv(tr_row, TextDb.t(tres, "display_name") if tres != null else tk, "talent:%d@%d" % [o.id, i])
	_place_report(bg, sc, r)


## Critic r1 (raid 3): the report sheet centred on the board and tilted, as tall as its contents; a sheet taller than
## the screen keeps `r`'s height and scrolls. Then it slides in once per aftermath (SC2b).
func _place_report(bg: PanelContainer, sc: ScrollContainer, r: Rect2) -> void:
	var want: Vector2 = bg.get_combined_minimum_size()
	want.x = maxf(want.x, r.size.x)
	var room: float = _vs().y - REPORT_MARGIN * 2.0
	if want.y > room:
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		want.y = r.size.y
	var br: Rect2 = _free_rect()
	bg.size = want
	bg.position = Vector2(clampf(br.get_center().x - want.x * 0.5, REPORT_MARGIN, _vs().x - want.x - REPORT_MARGIN),
		clampf(_vs().y * 0.5 - want.y * 0.5, REPORT_MARGIN, maxf(REPORT_MARGIN, _vs().y - want.y - REPORT_MARGIN)))
	bg.pivot_offset = want * 0.5
	bg.rotation = deg_to_rad(REPORT_TILT)
	var key: String = str((gs.c.after as Dictionary).hash())
	if key != _report_key:
		_report_key = key
		_report_tw = Motion.slide_in(bg, Vector2(Motion.amplitude(&"raid_report_in"), 0.0), &"raid_report_in")
		_report_bg = bg
		if _report_tw != null:
			# critic r1 (raid_11): the pencil on the page is laid again where the page came to rest
			_report_tw.finished.connect(func() -> void: look_skin().mark_dirty())


## The round the strip names: the round played back during playback, else the round being planned.
## RB1: the stop's planned rounds (the rules' round_plan total), the one number every round counter divides by.
## A-203 pass 6: lane `p` in world space for the holoboard: its spawn origin (outside the zone circle by
## `lane_out_cells`, on the line in from the entry), then the centre of each of its cells from the entry to the one
## before the core. Empty for a path under two cells.
func _lane_world(cfg: CityConfig, g: RaidGrid, at: Vector2, lk: RaidNoirStageLook, p: RaidGrid.Path) -> PackedVector3Array:
	var out := PackedVector3Array()
	if p.cells.size() < 2:
		return out
	var cell_bu: float = BRaidStage.cell_lots(cfg, g) * cfg.lot_bu
	var zr: float = zone_r_bu(cfg, g, at)
	var zc: Vector3 = CityIsoCamera.lot_to_world(cfg, at)
	var ws := PackedVector3Array()
	for ci in p.cells:
		var c: RaidGrid.Cell = g.cells[ci]
		ws.append(CityIsoCamera.lot_to_world(cfg, BRaidStage.cell_lot(cfg, g, c.x, c.y, at)))
	var dir: Vector3 = (ws[0] - ws[1]).normalized()
	# out along `dir` until clear of the zone circle, then lane_out_cells further
	var t0: float = 0.0
	var rel: Vector3 = ws[0] - zc
	var bq: float = rel.dot(dir)
	var cq: float = rel.length_squared() - zr * zr
	if cq < 0.0:
		t0 = -bq + sqrt(maxf(0.0, bq * bq - cq))
	out.append(ws[0] + dir * (t0 + cell_bu * lk.lane_out_cells))
	for i in maxi(1, ws.size() - 1):
		out.append(ws[i])
	return out


func _round_total(st: BRaidState) -> int:
	return maxi(1, st.lv.rounds)


## A-203 pass 6: the one round counter every raid readout shows (the ROUND bar, the drone feed's RND): x = the round
## on screen (the replayed round `ev.round` while playing back, else round_plan's round), y = round_plan's total.
func round_counter() -> Vector2i:
	var rp: Dictionary = gs.raid.round_plan() if gs.raid != null else {}
	var rd: int = int(rp.get("round", 1))
	if step() == STEP_PLAYBACK and gs.c.rev is Dictionary:
		rd = int((gs.c.rev as Dictionary).get("round", rd))
	return Vector2i(rd, maxi(rd, int(rp.get("total", rd))))


func _round_shown(st: BRaidState) -> int:
	if step() == STEP_PLAYBACK and gs.c.rev is Dictionary:
		return int((gs.c.rev as Dictionary).get("round", 1))
	return int(st.d.get("round", 1))
