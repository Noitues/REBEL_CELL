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

## View selections (never game state): the held piece, the playback frame, the last round whose playback closed.
var held: String = ""
var tick: int = 0
var playing: bool = false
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
## Raid op id -> crew id (crew_ids), cached per shown state and round.
var _crew_ids: Dictionary = {}
var _crew_key: String = ""

## Art's raid look on the seams (scripts/ui/raid/look): dressed after each rebuild, its pencil laid once a frame.
var skin: RaidLookSkin = null


## The raid look (made on first use).
func look_skin() -> RaidLookSkin:
	if skin == null:
		skin = RaidLookSkin.make(self)
	return skin


func _ready() -> void:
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
		_city.model_ready.connect(_place)
	resized.connect(_place)


func _process(delta: float) -> void:
	look_skin().flush()  # many rebuilds / ticks within one frame lay the look's pencil once
	if _city != null and not _grounded and _city.model != null:
		_grounded = true
		_place()
	if playing and step() == STEP_PLAYBACK:
		_play_t += delta * Motion.speed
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
	var k := e as InputEventKey
	if k == null or k.echo or k.keycode != KEY_TAB or not is_visible_in_tree():
		return
	look_skin().set_open(k.pressed)
	get_viewport().set_input_as_handled()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE and held != "":
		hold("")
		accept_event()
	elif k.keycode == KEY_SPACE and buttons.has("Primary") and not (buttons["Primary"] as Button).disabled:
		(buttons["Primary"] as Button).pressed.emit()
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
	var key: String = "%s/%s" % [str(gs.c.rctx.get("seed")), str(gs.c.rctx.get("slots"))]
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
	return n == _city or n == _tex or look_skin().keeps(n)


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
	var panel := _panel("StepPanel", Rect2(_vs().x - RIGHT_W, order.size.y + 8, RIGHT_W, _vs().y - order.size.y - 8 - STRIP_H - 8))
	match sp:
		STEP_BRIEF:
			_build_brief(panel)
		STEP_PLAN:
			_build_plan(panel, st)
		STEP_PLAYBACK:
			_build_playback(panel)
		STEP_AFTER:
			_build_after()
	_build_primary(sp, st)
	look_skin().dress()
	_place()


func _vs() -> Vector2:
	return size if size.x > 2.0 and size.y > 2.0 else REF_SIZE


func _board_rect() -> Rect2:
	var v: Vector2 = _vs()
	return Rect2(LEFT_W, 0, v.x - LEFT_W - RIGHT_W, v.y - STRIP_H)


## The raided place on the 3D city (lots; BRaidStage.target_lot on the city this view draws).
func target_lot() -> Vector2:
	if board == null or board.rs == null:
		return BRaidStage.view_lot(CityView3D.CONFIG)
	var key: String = "%s/%d/%d/%d" % [str(gs.c.rctx.get("seed")), gs.c.raids.size(), board.rs.grid.w, board.rs.grid.h]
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


## Seats the camera on the raid grid and lays the board under it (Call Down from refresh / resize).
func _place() -> void:
	if gs == null or board == null or not is_instance_valid(board):
		return
	var r: Rect2 = _board_rect()
	board.position = r.position
	board.size = r.size
	var cfg: CityConfig = CityView3D.CONFIG
	var g: RaidGrid = board.rs.grid
	var at: Vector2 = target_lot()
	var route: PackedVector2Array = route_lots()
	var cam: CityIsoCamera = BRaidStage.camera(cfg, g, r.size, at, route)
	route_px = PackedVector2Array()
	for lp in route:
		route_px.append(cam.project(CityIsoCamera.lot_to_world(cfg, lp)))
	if _route_line != null and is_instance_valid(_route_line):
		_route_line.position = r.position
		_route_line.size = r.size
		_route_line.queue_redraw()
	board.centers = BRaidStage.centers(cfg, g, cam, at)
	board.polys = BRaidStage.polys(cfg, g, cam, at)
	if _city != null:
		_tex.position = r.position
		_tex.size = r.size
		_city.set_view_size(Vector2i(r.size.round()))
		_city.set_iso(cam)
	board.queue_redraw()
	look_skin().mark_dirty()


# ---------------------------------------------------------------- input (Signal Up)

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
			refused.emit(BWords.why(why))
			return
		var m: String = model.move_for(held, c)
		held = ""
		intent.emit(m)
		return
	var at: String = model.piece_at(c)
	if at != "":
		hold(at)


## Shows playback frame `t` (a view selection).
func set_tick(t: int) -> void:
	tick = clampi(t, 0, maxi(0, _frames().size() - 1))
	if board != null and step() == STEP_PLAYBACK:
		board.frame = _frames()[tick]
		board.queue_redraw()
		look_skin().mark_dirty()
	var lb: Label = find_child("TickLabel", true, false) as Label
	if lb != null:
		lb.text = _tick_text()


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
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PANEL, 0.88)
	bg.add_theme_stylebox_override("panel", sb)
	add_child(bg)
	var sc := ScrollContainer.new()
	sc.name = "S"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(sc)
	var v := VBoxContainer.new()
	v.name = "V"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v


## A move button: disabled with the short reason in red (full sentence on hover) when `why` refuses it.
func _mv(parent: Control, text: String, move: String, why: Dictionary = {}) -> Button:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var b := Button.new()
	b.text = text
	b.name = "Move_" + move.replace(":", "_").replace("@", "_")
	b.set_meta("move", move)
	b.disabled = not why.is_empty()
	b.tooltip_text = BWords.why(why) if not why.is_empty() else ""
	b.pressed.connect(func() -> void: intent.emit(move))
	row.add_child(b)
	if not why.is_empty():
		row.add_child(make_label(BWords.short(why), UiTheme.font_px(UiTheme.CAPTION), PENCIL_RED))
	buttons[move] = b
	return b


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
	var h: float = minf(order.needed_height(), ORDER_MAX_H)
	order.position = Vector2(_vs().x - RIGHT_W, 0)
	order.size = Vector2(RIGHT_W, h)
	add_child(order)


func _build_crew(st: BRaidState) -> void:
	var v := _panel("CrewPanel", Rect2(0, 0, LEFT_W, _vs().y - STRIP_H))
	_head(v, tr("CREW"))
	var plan: bool = step() == STEP_PLAN
	var pcs: Array[Dictionary] = model.pieces()
	for po in model.posts():
		var col: Color = BRaidLook.class_color(gs.cr.op_classes, String(po["cls"]))
		v.add_child(make_label("%s  %s" % [String(po["cs"]), String(po["cls"])], UiTheme.font_px(UiTheme.LABEL), col))
		for pc in pcs:
			if int(pc["owner"]) != int(po["oid"]):
				continue
			_piece_row(v, pc, plan, st)
	var devs: Array = pcs.filter(func(p: Dictionary) -> bool: return String(p["kind"]) == BRaidPlaceModel.DEVICE)
	if not devs.is_empty():
		_head(v, tr("DEVICES"), TEAL)
		for pc in devs:
			_piece_row(v, pc, plan, st)


func _piece_row(v: VBoxContainer, pc: Dictionary, plan: bool, st: BRaidState) -> void:
	var row := HBoxContainer.new()
	v.add_child(row)
	var pid: String = String(pc["id"])
	var key: String = String(pc["key"])
	var nm: String = _wname(key) if String(pc["kind"]) == BRaidPlaceModel.WEAPON else key
	var b := Button.new()
	b.name = "Hold_" + pid.replace(":", "_")
	b.text = ("> " if pid == held else "") + nm + "*".repeat(maxi(0, int(pc["st"]) - 1))
	b.toggle_mode = true
	b.button_pressed = pid == held
	b.disabled = not plan
	b.add_theme_color_override("font_color", BRaidLook.weapon_color(gs.RK, key) if String(pc["kind"]) == BRaidPlaceModel.WEAPON else Palette.CRT_AMBER)
	b.pressed.connect(func() -> void: hold("" if held == pid else pid))
	buttons["hold:" + pid] = b
	row.add_child(b)
	var at: int = int(pc["at"])
	row.add_child(make_label(RaidLayout.cell_name(at, st.grid.w) if at >= 0 else tr("not placed"),
		UiTheme.font_px(UiTheme.CAPTION), DIM if at >= 0 else PENCIL_RED))
	if plan and at >= 0:
		_mv(v, tr("LIFT"), model.lift_move(pid))


func _build_strip(st: BRaidState) -> void:
	var bar := HBoxContainer.new()
	bar.name = "RaidStrip"
	bar.position = Vector2(LEFT_W + 8, _vs().y - STRIP_H + 8)
	bar.add_theme_constant_override("separation", 22)
	add_child(bar)
	var rounds: int = (st.d.get("waves", []) as Array).size()
	var facts: Array = [tr("ROUND %d / %d") % [_round_shown(st), rounds], tr("CORE %d / %d") % [int(st.d.get("core", 0)), st.lv.core],
		tr("CREDITS %d") % int(st.d.get("credits", gs.c.credits) if gs.c.screen != BCampaignState.SCREEN_BRIEF else gs.c.credits),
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
	if sp == STEP_BRIEF or sp == STEP_AFTER:
		var hq := Button.new()
		hq.name = "OpenHq"
		hq.text = tr("HQ WORKSHOP")
		hq.pressed.connect(func() -> void: hq_requested.emit())
		buttons["OpenHq"] = hq
		box.add_child(hq)
	match sp:
		STEP_BRIEF:
			var room: int = gs.c.credits - gs.raid.slot_cost_total()
			if bring < 0 or bring > room:
				bring = maxi(0, room)
			text = tr("DEPLOY  (bring %d)") % bring
			move = "deploy:%d" % bring
		STEP_PLAN:
			if st.d.get("result") != null:
				text = tr("CONTINUE")
				move = "continue"
			else:
				text = tr("SEND IT")
				move = "round"
				var u := Button.new()
				u.name = "Undo"
				u.text = tr("UNDO")
				u.set_meta("move", "undo")
				u.disabled = gs.c.rundo.is_empty()
				u.tooltip_text = tr("Undo the last planning move (never past a round).")
				u.pressed.connect(func() -> void: intent.emit("undo"))
				buttons["undo"] = u
				box.add_child(u)
			var rs := Button.new()
			rs.name = "RestartRaid"
			rs.text = tr("RESTART RAID")
			rs.pressed.connect(func() -> void: restart_requested.emit())
			buttons["RestartRaid"] = rs
			box.add_child(rs)
		STEP_PLAYBACK:
			text = tr("DONE")
		STEP_AFTER:
			text = tr("CONTINUE")
			move = "continue"
	var b := Button.new()
	b.name = "Primary"
	b.text = text
	b.add_theme_font_size_override("font_size", UiTheme.font_px(UiTheme.HEADING))
	b.add_theme_color_override("font_color", PUNK)
	if move != "":
		b.set_meta("move", move)
		b.pressed.connect(func() -> void: intent.emit(move))
		if move == "round" and not BCampaignRaid.can_start(st):
			b.disabled = true
			b.tooltip_text = BWords.why({"why": BCampaignRaid.WHY_ROUND, "rule": "pending"})
	else:
		b.pressed.connect(close_playback)
	buttons["Primary"] = b
	if move != "":
		buttons[move] = b
	box.add_child(b)
	box.reset_size()
	box.position = Vector2(_vs().x - box.size.x - 12, _vs().y - STRIP_H + 6)


# ---------------------------------------------------------------- step 1: brief

func _build_brief(v: VBoxContainer) -> void:
	var rc: Dictionary = gs.c.rctx
	_head(v, String(rc.get("name", "")))
	_route_banner_line(v)
	_head(v, tr("DEFENSE SLOTS"), TEAL)
	for sl in rc.get("slots", []):
		v.add_child(make_label("%s  %s  L%d" % [String(sl["id"]), String(sl["kind"]), int(sl.get("lv", 1))], UiTheme.font_px(UiTheme.CAPTION), INK))
		var g := HFlowContainer.new()
		v.add_child(g)
		for kd in gs.cr.slot_kinds:
			var m: String = "slot:%s@%s" % [String(sl["id"]), kd]
			# The rules' refusal before the press (v42 BCampaignRaid.slot_why: already that kind, or the credits).
			var why: Dictionary = gs.raid.slot_why(String(sl["id"]), kd)
			if String(why.get("rule", "")) == "already":
				why["short"] = tr("now")
			_mv(g, kd, m, why)
	v.add_child(make_label(tr("slot cost %d   supply %d") % [gs.raid.slot_cost_total(), int(rc.get("supply", 0))], UiTheme.font_px(UiTheme.CAPTION), DIM))
	_head(v, tr("WHO FIGHTS"), TEAL)
	var R: Dictionary = gs.raid.roster_of()
	for o in gs.c.crew:
		var w: Dictionary = (R.get("where", {}) as Dictionary).get(str(o.id), {})
		v.add_child(make_label("%s  %s" % [o.cs, _where_word(String(w.get("kind", "")))], UiTheme.font_px(UiTheme.CAPTION), INK))
		_mv(v, tr("EVACUATE %s") % o.cs, "evac:%d" % o.id, gs.raid.evac_why(o.id))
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
			p.text = tr("DEPLOY  (bring %d)") % bring
			p.set_meta("move", m)
			for cn in p.pressed.get_connections():
				p.pressed.disconnect(cn["callable"])
			p.pressed.connect(func() -> void: intent.emit(m)))
	buttons["Bring"] = spin
	v.add_child(spin)


## v47: the route's stop banner (BWords.route_banner), when the raid has a route.
func _route_banner_line(v: VBoxContainer) -> void:
	var t: String = BWords.route_banner(gs.raid.route_banner())
	if t != "":
		var l: Label = make_label(t, UiTheme.font_px(UiTheme.CAPTION), PUNK)
		l.name = "RouteBanner"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(l)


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
	_route_banner_line(v)
	if s.d.get("result") != null:
		_head(v, tr("THE RAID IS OVER"))
		return
	for o in s.d["ops"]:
		var offers: Array = o.get("offers", [])
		if offers.is_empty():
			continue
		_head(v, tr("%s: PICK A TALENT") % String(o["cs"]), Palette.CELL_ACID)
		var first: Array = offers[0]
		for i in first.size():
			var tk: String = String((first[i] as Dictionary).get("k", ""))
			var tres: Resource = k.talents.get(tk)
			_mv(v, TextDb.t(tres, "display_name") if tres != null else tk, "talent:%d@%d" % [int(o["id"]), i],
				RaidPlan.why_talent(s, int(o["id"]), i))
	if s.lv.armory_rule == 0:
		_head(v, tr("SHOP"))
	elif RaidRolls.is_resupply(s):
		_head(v, tr("RESUPPLY (round %d: a few offers, no reroll)") % int(s.d["round"]))
	else:
		_head(v, tr("ARMORY (round 1: the only full shop of this raid)"))
	var shop: Array = s.d.get("shop", [])
	for i in shop.size():
		if shop[i] == null:
			continue
		var key: String = String(shop[i])
		var b: Button = _mv(v, "%s  %dc" % [_wname(key), RaidRolls.weapon_cost(s, k, key)], "buy:%d" % i, RaidPlan.why_buy(s, k, i))
		b.add_theme_color_override("font_color", BRaidLook.weapon_color(k, key))
	_mv(v, tr("REROLL  %dc") % RaidPlan.reroll_cost(s), "reroll", RaidPlan.why_reroll(s))
	var ds: Array = s.d.get("dshop", [])
	for i in ds.size():
		if ds[i] != null:
			_mv(v, "%s  %dc" % [String(ds[i]), RaidRolls.device_cost(s, k, String(ds[i]))], "dbuy:%d" % i, RaidPlan.why_dbuy(s, k, i))
	var ms: Array = s.d.get("mshop", []) if s.d.get("mshop") is Array else []
	for i in ms.size():
		if ms[i] != null:
			_mv(v, "%s  %dc" % [String(ms[i]), RaidPlan.mod_cost(s, k, String(ms[i]))], "mbuy:%d" % i, RaidPlan.why_mbuy(s, k, i))
	_mv(v, tr("RARE"), "rare", RaidPlan.why_rare(s))
	_mv(v, tr("FORTIFY  %dc") % RaidPlan.fort_cost(s), "fort", RaidPlan.why_fort(s))
	for o in s.d["ops"]:
		_mv(v, tr("TRAIN %s  %dc") % [String(o["cs"]), RaidPlan.train_cost(s)], "train:%d" % int(o["id"]), RaidPlan.why_train(s, int(o["id"])))
	var arm: Array = RaidPlan.armory(s)
	if not arm.is_empty():
		_head(v, tr("INVENTORY"), TEAL)
	var merges: Dictionary = {}
	for w in arm:
		var key: String = String(w["k"])
		v.add_child(make_label("%s%s" % [_wname(key), "*".repeat(maxi(0, int(w.get("st", 1)) - 1))], UiTheme.font_px(UiTheme.CAPTION), BRaidLook.weapon_color(k, key)))
		var row := HFlowContainer.new()
		v.add_child(row)
		for o in s.d["ops"]:
			_mv(row, tr("TO %s") % String(o["cs"]), "equip:%d:%d" % [int(w["id"]), int(o["id"])], RaidPlan.why_equip(s, int(w["id"]), int(o["id"])))
		_mv(row, tr("SELL +%d") % RaidPlan.sell_value(s, k, w), "sell:%d" % int(w["id"]), RaidPlan.why_sell(s, int(w["id"])))
		merges["%s:%d" % [key, int(w.get("st", 1))]] = true
	for w in s.d["wpns"]:
		merges["%s:%d" % [String(w["k"]), int(w.get("st", 1))]] = true
	var mk: Array = merges.keys()
	IdSort.sort_ids(mk)
	for m in mk:
		var key: String = String(m).get_slice(":", 0)
		var st: int = int(String(m).get_slice(":", 1))
		if RaidPlan.merge_plan(s, k, key, st) != null:
			_mv(v, tr("MERGE %s%s") % [_wname(key), "*".repeat(st)], "merge:%s:%d" % [key, st], RaidPlan.why_merge(s, k, key, st))
	var minv: Array = s.d.get("minv", [])
	for md in minv:
		var row2 := HFlowContainer.new()
		v.add_child(row2)
		row2.add_child(make_label(String(md.get("k", "")), UiTheme.font_px(UiTheme.CAPTION), TEAL))
		for w in s.d["wpns"]:
			if w.get("hold") != null:
				_mv(row2, tr("ON %s") % _wname(String(w["k"])), "mfit:%d@%d" % [int(md["id"]), int(w["id"])], RaidPlan.why_fit(s, k, int(md["id"]), int(w["id"])))


# ---------------------------------------------------------------- step 3: playback

func _tick_text() -> String:
	var ev: Dictionary = gs.c.rev if gs.c.rev is Dictionary else {}
	return tr("ROUND %d   TICK %d / %d") % [int(ev.get("round", 0)), tick + 1, _frames().size()]


func _build_playback(v: VBoxContainer) -> void:
	var ev: Dictionary = gs.c.rev
	var lb := make_label(_tick_text(), UiTheme.font_px(UiTheme.LABEL), PUNK)
	lb.name = "TickLabel"
	v.add_child(lb)
	var row := HBoxContainer.new()
	v.add_child(row)
	for pair in [["<", "TickPrev", func() -> void: set_tick(tick - 1)], [">", "TickNext", func() -> void: set_tick(tick + 1)],
			[tr("PLAY"), "TickPlay", func() -> void: playing = not playing], [">|", "TickEnd", func() -> void: set_tick(_frames().size() - 1)]]:
		var b := Button.new()
		b.text = pair[0]
		b.name = pair[1]
		b.pressed.connect(pair[2])
		buttons[pair[1]] = b
		row.add_child(b)
	_head(v, tr("THIS ROUND"), TEAL)
	var killed: int = (ev.get("kills", []) as Array).size()
	v.add_child(make_label(tr("killed %d   core %d > %d") % [killed, int(ev.get("coreFrom", 0)), int(ev.get("coreTo", 0))], UiTheme.font_px(UiTheme.CAPTION), INK))
	for p in ev.get("paths", []):
		v.add_child(make_label("%s  %s %d  %s %d" % [char(65 + int(p["p"])), tr("killed"), int(p.get("killed", 0)), tr("leaked"), int(p.get("leaked", 0))],
			UiTheme.font_px(UiTheme.CAPTION), PENCIL_RED if int(p.get("leaked", 0)) > 0 else INK))
	var ch: Dictionary = ev.get("chains", {})
	if not ch.is_empty():
		_head(v, tr("CHAINS"), Palette.CELL_ACID)
		var ks: Array = ch.keys()
		IdSort.sort_ids(ks)
		for c in ks:
			var cx: Variant = ch[c]
			var n_ch: int = int((cx as Dictionary).get("n", 0)) if cx is Dictionary else int(cx)
			var k_ch: int = int((cx as Dictionary).get("kills", 0)) if cx is Dictionary else 0
			v.add_child(make_label(tr("%s  x%d, %d kills") % [String(c), n_ch, k_ch], UiTheme.font_px(UiTheme.CAPTION), Palette.CELL_ACID))


# ---------------------------------------------------------------- step 4: aftermath

func _build_after() -> void:
	var r: Rect2 = _board_rect().grow(-40)
	var bg := PanelContainer.new()
	bg.name = "FactsPanel"
	bg.set_meta("facts", facts_data())  # the facts as data beside the worded rows (A-135 gap 5)
	bg.position = r.position
	bg.size = r.size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(Palette.NOTE_PAPER, 0.96)
	bg.add_theme_stylebox_override("panel", sb)
	add_child(bg)
	var v := VBoxContainer.new()
	bg.add_child(v)
	var a: Dictionary = gs.c.after
	v.add_child(make_label(String(a.get("dist", tr("RAID"))), UiTheme.font_px(UiTheme.HEADING), Palette.INK))
	var grid := GridContainer.new()
	grid.name = "Facts"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	v.add_child(grid)
	for row in BRaidFacts.rows(a, gs.c.crew):
		grid.add_child(make_label(String(row[0]), UiTheme.font_px(UiTheme.LABEL), Palette.HARM_INK))
		grid.add_child(make_label(String(row[1]), UiTheme.font_px(UiTheme.LABEL), Palette.INK))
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
		for i in first.size():
			var tk: String = String((first[i] as Dictionary).get("k", ""))
			var tres: Resource = gs.RK.talents.get(tk)
			_mv(tr_row, TextDb.t(tres, "display_name") if tres != null else tk, "talent:%d@%d" % [o.id, i])


## The round the strip names: the round played back during playback, else the round being planned.
func _round_shown(st: BRaidState) -> int:
	if step() == STEP_PLAYBACK and gs.c.rev is Dictionary:
		return int((gs.c.rev as Dictionary).get("round", 1))
	return int(st.d.get("round", 1))
