class_name RaidLookSkin
extends RefCounted
## The raid look (Deface v3, raid direction C, set 7) laid on the raid screen's seams (S8c, STATE_screens "Seam nodes
## for art's raid look"): `WorkOrder` (RaidWorkOrderLook: the folded order, unfolded while Tab is held), `RaidStrip`
## (RaidStripLook: pictograms and numbers), `CrewPanel` (RaidCrewLook: the full roster), `RaidBoard` (RaidBoardLook:
## beacons, v4 units, chain pills) and `FactsPanel` (RaidFactsLook: the after-action report on corp paper). The
## Cell's pencil (kill crosses, damage, roster ticks, tallies and sites, salvage kept, the city's retake notes and
## falls-back arrows, the report's marks) is one PencilSet on one
## layer that stays in the tree across rebuilds and is laid at most once a frame (`flush`; the fight view's lesson).
## Placement (slots, sockets, the held piece's marks, the hold / LIFT controls) stays the board's and the view's.
## The view calls down: `dress` after each rebuild, `place` after layout, `mark_dirty` when the tick changes,
## `flush` each frame, `set_open` on Tab. Never changes game state.

const PENCIL_NAME := "RaidPencil"
## Pencil seeds (each mark kind its own hand).
const SEED_KILL := 31
const SEED_TICK := 37
const SEED_REPORT := 41
const SEED_FALLS := 43
## Critic r2 raid (B5 / B3): the raid city picture's grade (the map's shader, its spots round the stops).
const GRADE_SHADER := preload("res://shaders/city/city_map_grade.gdshader")
## RS1b pass 5: the district tint texture and the camera key it was laid for (_district_tex).
var _district: ImageTexture = null
var _district_key: String = ""
## Critic r3: the shader's light-pool array size (MAX_POOLS) and the UV that lights nothing (off the picture).
const GRADE_POOLS := 8
## Critic r4: the shader's route array size (MAX_ROUTE).
const GRADE_ROUTE := 64
const NO_LIGHT := Vector2(-10.0, -10.0)
## The pencil heart: points round its outline and the classic heart curve's half width (its units).
const HEART_POINTS := 20
const HEART_UNITS := 16.0

var look: RaidLook = RaidLook.shared()
var view: BRaidView = null
var pencil_host: Control = null
var pen: PencilSet = null
## The work order is unfolded (Tab held): a view selection kept across rebuilds.
var open: bool = false
var order_look: RaidWorkOrderLook = null
var strip_look: RaidStripLook = null
var crew_look: RaidCrewLook = null
var board_look: RaidBoardLook = null
var facts_look: RaidFactsLook = null
## Art lane B batch 4 (A-159 a): the route's stop marks over the raid city, laid under the view's panels.
var stop_layer: RaidStopMarksLayer = null
## A-196: the noir side version's ribbons and ring stacks (null while RaidLook.noir is off).
var noir_layer: RaidNoirLayer = null
## Art lane B batch 4 (A-159 b): crew id -> RaidCrewStates state of the moment shown ({} = no routed raid).
var crew_states: Dictionary = {}
## The stop marks' last state (a rebuild that changes nothing lands no stamp again).
var _stop_sig: String = ""
## RS1b: the compact route's cache (compact_route) and the key it was made for.
var _compact: Dictionary = {}
var _compact_key: String = "?"
var _dirty: bool = false


## A skin for raid view `v`.
static func make(v: BRaidView) -> RaidLookSkin:
	var s := RaidLookSkin.new()
	s.view = v
	return s


## True for the nodes the skin keeps across the view's rebuilds (the pencil layer).
func keeps(n: Node) -> bool:
	return n != null and n == pencil_host


## Lays the look on the seams the rebuild just made (Call Down from BRaidView._rebuild).
func dress() -> void:
	var st: BRaidState = view.shown_state()
	_dress_board()
	_dress_order()
	_dress_strip(st)
	_dress_crew(st)
	if view.step() == BRaidView.STEP_AFTER:
		_dress_facts()
	_dress_stops()
	if pencil_host == null:
		pencil_host = Control.new()
		pencil_host.name = PENCIL_NAME
		pencil_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pencil_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.add_child(pencil_host)
		pen = PencilSet.under(pencil_host)
	else:
		view.move_child(pencil_host, -1)
	mark_dirty()


## Unfolds (true) or folds the work order (Tab held / released).
func set_open(v: bool) -> void:
	open = v
	if order_look != null and is_instance_valid(order_look):
		order_look.open = v


## Asks for the pencil to be laid again (a rebuild, a new tick).
func mark_dirty() -> void:
	_dirty = true
	if board_look != null and is_instance_valid(board_look):
		board_look.queue_redraw()
	layout_stops()


## Lays the pencil if something asked for it (the view calls this once a frame; tests call it directly).
func flush() -> void:
	if _dirty:
		_dirty = false
		lay_pencil()


# ---------------------------------------------------------------- seams

func _dress_board() -> void:
	var b: BRaidBoard = view.board
	if b == null:
		return
	b.look_on = true
	board_look = RaidBoardLook.new()
	board_look.board = b
	board_look.corp = String(view.raid_corp())
	b.add_child(board_look)


func _dress_order() -> void:
	var o: BRaidWorkOrder = view.order
	if o == null:
		return
	o.look_on = true
	order_look = RaidWorkOrderLook.new()
	order_look.k = o.k
	order_look.corp = String(view.raid_corp())
	order_look.rows = o.rows
	order_look.round_now = o.round_now
	order_look.target = o.target
	order_look.lv = view.shown_state().lv if view.shown_state() != null else null  # RV1: the unit legend's numbers
	o.add_child(order_look)
	order_look.open = open


func _dress_strip(st: BRaidState) -> void:
	var bar: Control = view.get_node_or_null("RaidStrip") as Control
	if bar == null:
		return
	for ch in bar.get_children():
		(ch as CanvasItem).visible = false
	strip_look = RaidStripLook.new()
	bar.add_child(strip_look)
	var c: BCampaignState = view.gs.c
	var credits: int = int(st.d.get("credits", c.credits)) if c.screen != BCampaignState.SCREEN_BRIEF else c.credits
	strip_look.show_values(int(st.d.get("core", 0)), st.lv.core, _round_shown(st), (st.d.get("waves", []) as Array).size(), credits,
		int(st.d.get("leak", 0)), int(c.rctx.get("thr", 0)), int(c.after.get("hqDmg", 0)) if view.step() == BRaidView.STEP_AFTER else 0)


func _dress_crew(st: BRaidState) -> void:
	var v: VBoxContainer = view.get_node_or_null("CrewPanel/S/V") as VBoxContainer
	if v == null:
		return
	if v.get_child_count() > 0 and v.get_child(0) is Label:
		(v.get_child(0) as Label).visible = false  # the worded CREW head: the roster is the header now
	crew_look = RaidCrewLook.new()
	v.add_child(crew_look)
	v.move_child(crew_look, 0)
	var sites: Dictionary = {}
	for o in view.gs.c.crew:
		var op: BOperativeState = o
		sites[op.id] = view.gs.c.station_of(op.id)
	crew_look.gear_pressed.connect(view.hold_gear)  # the gear tags are a hold seam (S8e)
	crew_look.show_roster(RaidLookMarks.roster(view.gs.c.crew, st,
		view.gs.RK, look, sites, view.crew_ids()))
	crew_states = crew_states_now()
	var a: Dictionary = view.gs.c.after if view.step() == BRaidView.STEP_AFTER else {}
	var ups: Dictionary = {}
	for o in view.gs.c.crew:
		var op: BOperativeState = o
		var up: int = RaidCrewStates.levels_up(a, op.cs)
		if up > 0:
			ups[op.id] = up
	var salvage: Array[Dictionary] = []
	for x in RaidCrewStates.salvage(a, view.gs.c.crew):
		x["glyph"] = RaidLookMarks.weapon_glyph(look, view.gs.RK, String(x["k"]))
		x["abbr"] = RaidLookMarks.weapon_abbr(view.gs.RK, String(x["k"]))
		salvage.append(x)
	crew_look.show_states(crew_states, ups, salvage)


## Crew id -> RaidCrewStates state of the moment shown, from the rules' roster of the stop (roster_of) while a
## stationed raid runs, and from the aftermath record on the result; {} for a raid without stations.
func crew_states_now() -> Dictionary:
	var c: BCampaignState = view.gs.c
	if not (c.rctx.get("route") is Dictionary) or not view.gs.raid.stn_active():
		return {}
	var where: Dictionary = view.gs.raid.roster_of().get("where", {})
	var fell: Array = c.rctx.get("fell", []) if c.rctx.get("fell") is Array else []
	if view.step() == BRaidView.STEP_AFTER and not c.after.is_empty():
		var crew: Array = []
		for o in c.crew:
			var op: BOperativeState = o
			crew.append({"id": op.id, "cs": op.cs, "station": c.station_of(op.id)})
		var away: Variant = c.rctx.get("awayCs")
		return RaidCrewStates.after(c.after, crew, String(away) if away != null else "", where, fell)
	var ids: Array = c.crew.map(func(o: BOperativeState) -> int: return o.id)
	return RaidCrewStates.during(ids, where, fell)


# ---------------------------------------------------------------- stop marks (art lane B batch 4, A-159 a)

func _dress_stops() -> void:
	stop_layer = RaidStopMarksLayer.new()
	stop_layer.pencil_rings_on = true  # critic r2 raid (B5): the skin lays the planned stops' pencil rings
	var corp: StringName = view.raid_corp()
	stop_layer.corp_ink = Palette.corp_color(corp) if corp != &"" else Palette.CORP_SOLACE
	stop_layer.corp_id = corp
	view.add_child(stop_layer)
	if view.board != null and is_instance_valid(view.board) and view.board.get_parent() == view:
		view.move_child(stop_layer, view.board.get_index() + 1)  # over the city and the board, under the panels
	# A-196: the noir side version's ribbons lie on the city's picture, under the board and every mark
	stop_layer.noir = view.noir_2d()
	stop_layer.stage = view.noir_stage_on()
	# A-196 integration: on the stage only the noir planning layer draws (tags, holo cells); the stop marks are laid
	# (the moments read their anchors) but not shown
	stop_layer.visible = not stop_layer.stage
	noir_layer = null
	# A-196 integration: the noir stage draws the legs and rings in 3D; the 2D ribbon layer is for the live city only
	if view.noir_2d():
		noir_layer = RaidNoirLayer.new()
		view.add_child(noir_layer)
		var pic: TextureRect = view.city_picture()
		if pic != null:
			view.move_child(noir_layer, pic.get_index() + 1)
	layout_stops()
	var sig: String = view.step()
	var stamped: bool = false
	for s in stop_layer.stops:
		sig += "|%s:%s" % [String(s["id"]), String(s["state"])]
		stamped = stamped or RaidStopMarks.label(s) in [RaidStopMarks.FELL, RaidStopMarks.HELD]
	if stamped and sig != _stop_sig:
		stop_layer.land_in()
	_stop_sig = sig


## Lays the stop marks for the camera and board now (Call Down from `dress` and `mark_dirty`, after the view's
## `_place`): B-108, the city provides each stop's screen position, ring and route (`view.city_stops()`: the raid
## city's own camera and ground over its picture's rect), and the layer draws them, so the marks sit on the picture.
func layout_stops() -> void:
	if stop_layer == null or not is_instance_valid(stop_layer) or view.board == null or not is_instance_valid(view.board):
		return
	# SC4c: the board is full-bleed; the stop marks keep inside the panels' free window (clear of the bottom strip)
	var br: Rect2 = view.free_rect() if view.has_method("free_rect") else Rect2(view.board.position, view.board.size)
	stop_layer.position = Vector2.ZERO
	stop_layer.size = view.size
	stop_layer.board = br
	stop_layer.stops = []
	stop_layer.legs = []
	stop_layer.falls = []
	stop_layer.previews = []
	var c: BCampaignState = view.gs.c
	var b: Dictionary = view.gs.raid.route_banner()
	if b.is_empty() or br.size.x < 2.0 or br.size.y < 2.0 or view.board.rs == null:
		stop_layer.queue_redraw()
		return
	var sp: String = view.step()
	var a: Dictionary = c.after if sp == BRaidView.STEP_AFTER else {}
	var st: Array[Dictionary] = RaidStopMarks.stops(b, sp, RaidLookMarks.held(a) if not a.is_empty() else false, RaidStopMarks.lost_of(a))
	# B-108: the city provides the stop positions (its own camera and ground over its picture), the view draws them
	var seam: CityStopSeam = view.city_stops()
	if seam == null:
		stop_layer.queue_redraw()
		return
	var cfg: CityConfig = seam.cfg
	var bpp: float = seam.bpp()
	var lift: float = CityStopSeam.stop_lift(cfg)
	var cells: Array = []
	for s in st:
		var cell: Rect2i = stop_cell(String(s["id"]), int(s["i"]) == int(b.get("stop", 1)) - 1)
		cells.append(cell)
		var p: Vector2 = Vector2.INF
		var parts: Array[PackedVector2Array] = []
		var r_px: float = 0.0
		if cell.has_area():
			var m: Dictionary = RaidStopMarks.project_stop(cfg, seam.cam, cell, seam.ground, lift, bpp, String(s["role"]), String(s["state"]), Vector2.ZERO)
			p = seam.stop_pos(cell)
			for part: PackedVector2Array in m["parts"]:
				parts.append(seam.host_points(part))
			r_px = float(m["r_px"]) * seam.px_scale().x
		var cl: Dictionary = RaidStopMarks.clamp_in(p, br, look.stop_edge_inset)
		s.merge({"c": p, "parts": parts, "r_px": r_px, "on": not bool(cl["moved"]), "anchor": p if not bool(cl["moved"]) else Vector2(cl["p"])})
		# critic r5: the stop's lot on the ground (layer px, corners in order), for its pencil ring as a ground decal
		if cell.has_area():
			var gq: PackedVector2Array = seam.route(PackedVector2Array([Vector2(cell.position), Vector2(cell.end.x, cell.position.y),
				Vector2(cell.end), Vector2(cell.position.x, cell.end.y)]))
			if gq.size() == 4:
				s["ground"] = gq
	for lg in RaidStopMarks.legs(st):
		var ca: Rect2i = cells[int(lg["from"])]
		var cb: Rect2i = cells[int(lg["to"])]
		if not ca.has_area() or not cb.has_area():
			continue
		var lots: PackedVector2Array = _leg_lots(String(st[int(lg["from"])]["id"]), String(st[int(lg["to"])]["id"]), ca, cb)
		stop_layer.legs.append({"pts": seam.route(lots), "off": bool(lg["off"]), "style": String(lg["style"]), "from": int(lg["from"]),
			"lots": lots})
	stop_layer.stops = st
	stop_layer.ends = _edge_ends(seam, st, cells, br)
	stop_layer.compact_rings = not compact_route().is_empty()
	stop_layer.reserved = reserved_rects()
	stop_layer.reserved_src = reserved_rects
	# critic r3: the TARGET's pencil ring rings its slot diamonds, never over them
	stop_layer.ring_clear = _slot_box() if sp == BRaidView.STEP_PLAN else Rect2()
	# critic r4 (judge raid_ig3 fix 3, B5): the plan step names its stops and lays the round's lane counts at the board
	stop_layer.name_stops = sp == BRaidView.STEP_PLAN
	stop_layer.lanes = _lane_chips() if sp == BRaidView.STEP_PLAN else ([] as Array[Dictionary])
	# RS1b pass 7 (raid_ig10): the corp routes' entry badges, for the stop layer to draw outside the ring
	stop_layer.entries = _entries()
	stop_layer.drag_on = view.held != ""
	stop_layer.hq_anchor = Vector2.INF
	if view.board != null and view.board.hq_stop() and view.board.rs != null and view.board.rs.grid.hq >= 0 \
			and view.board.rs.grid.hq < view.board.centers.size():
		stop_layer.hq_anchor = stop_layer.get_global_transform().affine_inverse() \
			* (view.board.get_global_transform() * view.board.centers[view.board.rs.grid.hq])
	# RS1b pass 5 (raid_ig8: one clean route, no loops, round the board): on a compact plan the legs keep outside the
	# stop fought's ring
	stop_layer.clean_legs()
	view.board.entry_badges_on = not stop_layer.compact_plan()
	# RS1b pass 7 (raid_ig10: "the red ring and the cells are the first read"): the corp's intel panels dimmed
	var dim: Color = Palette.NO_TINT.darkened(look.intel_dim) if stop_layer.compact_plan() else Palette.NO_TINT
	for n in [view.order, view.corp_card]:
		if n != null and is_instance_valid(n) and n is CanvasItem:
			(n as CanvasItem).modulate = dim
	# critic r2 raid (B5) / r5 (RR1 / RR2): the later stops' lots with their exact slots, faint (never lit, never counted):
	# the sockets of the crew stationed there now (BCampaignRaid.stop_sockets), cells of the stop's fixed grid
	# (stop_grid) laid round the stop's lot as the board lays the current one; nobody stationed: no squares
	for i in RaidStopMarks.previews(st, sp):
		var cell: Rect2i = cells[i]
		if not cell.has_area() or not bool(st[i]["on"]):
			continue
		var quad: PackedVector2Array = seam.route(PackedVector2Array([Vector2(cell.position), Vector2(cell.end.x, cell.position.y),
			Vector2(cell.end), Vector2(cell.position.x, cell.end.y)]))
		var g: RaidGrid = view.gs.raid.stop_grid(int(st[i]["i"]))
		if quad.size() != 4 or g == null:
			continue
		var origin: Vector2 = Vector2(cell.position) + Vector2(cell.size) * 0.5
		var ids: Array[int] = RaidStopMarks.later_slots(view.gs.raid.stop_sockets(int(st[i]["i"])))
		var sq: Array[PackedVector2Array] = []
		for sc in ids:
			var cl: RaidGrid.Cell = g.cells[sc]
			var lots := PackedVector2Array()
			for d in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
				lots.append(BRaidStage.cell_lot(seam.cfg, g, cl.x + d.x, cl.y + d.y, origin))
			var q: PackedVector2Array = seam.route(lots)
			if q.size() == 4:
				sq.append(q)
		stop_layer.previews.append({"lot": quad, "slots": sq, "stop_i": int(st[i]["i"]), "cells": ids})
	_grade_city(st)
	_layout_noir(st, cells, seam)
	if sp != BRaidView.STEP_AFTER and b.get("carry") is Dictionary:
		var from: String = String((b["carry"] as Dictionary).get("from", ""))
		var fi: int = st.find_custom(func(s: Dictionary) -> bool: return String(s["id"]) == from)
		var hi: int = st.find_custom(func(s: Dictionary) -> bool: return bool(s["hq"]))
		if fi >= 0 and hi >= 0:
			var ids: Array = crew_states.keys()
			IdSort.sort_ids(ids)
			for id in ids:
				var op: BOperativeState = c.op(int(id))
				if op != null and String(crew_states[id]) == RaidCrewStates.FELL_BACK and c.station_of(op.id) == from:
					stop_layer.falls.append({"from": st[fi]["anchor"], "to": st[hi]["anchor"], "cs": op.cs})
	stop_layer.queue_redraw()


## Critic r4 (B5's lane intel): per lane with units in the round the HUD shows (the corp card's round, else the
## order's), the lane's entry cell on the board (stop layer px), the way out from the board's centre, its letter and
## the intel's per-kind counts (BRaidWorkOrder rows, kinds in id order). Lane L enters by the grid's path L - 1.
## RS1b pass 7: each corp route's entry on the board (layer px) with its letter: [{at, letter}].
func _entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var b: BRaidBoard = view.board
	if b == null or b.rs == null or b.centers.is_empty():
		return out
	var to_layer: Transform2D = stop_layer.get_global_transform().affine_inverse() * b.get_global_transform()
	for pth in b.rs.grid.paths:
		if pth.cells.is_empty() or int(pth.cells[0]) >= b.centers.size():
			continue
		out.append({"at": to_layer * b.centers[pth.cells[0]], "letter": char(65 + pth.id)})
	return out


func _lane_chips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var b: BRaidBoard = view.board
	if b == null or b.rs == null or b.centers.is_empty() or view.order == null:
		return out
	var rows: Array = view.order.rows
	if rows.is_empty():
		return out
	var rnd: int = view.corp_card.round_now if view.corp_card != null and is_instance_valid(view.corp_card) else view.order.round_now
	var row: Dictionary = rows[clampi(rnd, 1, rows.size()) - 1]
	var to_layer: Transform2D = stop_layer.get_global_transform().affine_inverse() * b.get_global_transform()
	var mid := Vector2.ZERO
	for c in b.centers:
		mid += c
	mid = to_layer * (mid / float(b.centers.size()))
	var ids: Array = (row.get("lanes", {}) as Dictionary).keys()
	IdSort.sort_ids(ids)
	for ln in ids:
		var pth: int = int(ln) - 1
		if pth < 0 or pth >= b.rs.grid.paths.size() or b.rs.grid.paths[pth].cells.is_empty():
			continue
		var kinds: Array = (row["lanes"][ln] as Dictionary).keys()
		IdSort.sort_ids(kinds)
		var units: Array[Dictionary] = []
		for kd in kinds:
			units.append({"k": String(kd), "n": int(row["lanes"][ln][kd])})
		if units.is_empty():
			continue
		var at: Vector2 = to_layer * b.centers[b.rs.grid.paths[pth].cells[0]]
		var dir: Vector2 = (at - mid).normalized() if at != mid else Vector2.UP
		out.append({"at": at, "out": dir, "letter": char(65 + pth), "units": units})
	return out


## Critic r3: the box (stop layer px) of every weapon slot's diamond on the board (BRaidBoard._slot_diamond); no area
## when the board shows none.
func _slot_box() -> Rect2:
	var b: BRaidBoard = view.board
	if b == null or b.model == null or not b.model.planning() or b.polys.is_empty():
		return Rect2()
	var to_layer: Transform2D = stop_layer.get_global_transform().affine_inverse() * b.get_global_transform()
	var box := Rect2()
	var any: bool = false
	for pc in b.model.pieces():
		if String(pc["kind"]) != BRaidPlaceModel.WEAPON:
			continue
		for c in b.model.slots(String(pc["id"])):
			if c < 0 or c >= b.polys.size():
				continue
			for q in BRaidBoard.slot_poly(b.polys[c], b.centers[c], b.cell_px(), look.target_slot_min_px, look.target_slot_grow_max):
				var p: Vector2 = to_layer * q
				box = box.expand(p) if any else Rect2(p, Vector2.ZERO)
				any = true
	if not any and not compact_route().is_empty():
		# RS1b pass 5: no slot left on a compact raid's board (a later stop): what the board shows (its corp routes and
		# entry badges, its sites and core), each cell's half reach round its centre
		var cells: Array[int] = []
		for pth in b.rs.grid.paths:
			cells.append_array(pth.cells)
		for st in b.rs.grid.sites:
			cells.append(int(st["cell"]))
		if b.rs.grid.hq >= 0:
			cells.append(b.rs.grid.hq)
		var half := Vector2.ONE * b.cell_px() * 0.5
		for c in cells:
			if c < 0 or c >= b.centers.size():
				continue
			var p: Vector2 = to_layer * b.centers[c]
			var cb := Rect2(p - half, half * 2.0)
			box = box.merge(cb) if any else cb
			any = true
	return box


## Critic r2 raid (B5 / B3): the raid city's picture graded: a lit spot round each stop on the board, the rest dimmed
## and desaturated (RaidLook raid_grade_*; the map's shader, BMapBeacon.grade_spots); our marks stay bright over it.
func _grade_city(st: Array) -> void:
	var pic: TextureRect = view.city_picture() if view.has_method("city_picture") else null
	if pic == null or not is_instance_valid(pic):
		return
	# RV5: the v5 planning board is the city's own holo pass: no spot grade (warm pools) over it
	# A-219: and none on execute (the playback step) unless raid_grade_execute_on: no warm pool over the round
	var exec: bool = view.has_method("step") and view.step() == BRaidView.STEP_PLAYBACK and not look.raid_grade_execute_on
	if not look.raid_grade_on or exec or (view.has_method("rv5_marks") and view.rv5_marks()):
		pic.material = null
		return
	if not (pic.material is ShaderMaterial) or (pic.material as ShaderMaterial).shader != GRADE_SHADER:
		var m := ShaderMaterial.new()
		m.shader = GRADE_SHADER
		pic.material = m
	var mat: ShaderMaterial = pic.material
	var r := Rect2(pic.position, pic.size)
	if r.size.x < 2.0 or r.size.y < 2.0:
		return
	var pts: PackedVector2Array = BMapBeacon.grade_spots({}, st, -r.position, r.size)
	var n: int = pts.size()
	pts.resize(BMapLook.GRADE_SPOTS)
	mat.set_shader_parameter("spots", pts)
	mat.set_shader_parameter("spot_count", n)
	mat.set_shader_parameter("px_size", r.size)
	mat.set_shader_parameter("spot_r", look.raid_grade_r)
	# critic r7 (judge: r6 "calm but dead"): the plan step's own off-route grade, a soft halo along the route (RaidLook plan_grade_*)
	var plan: bool = look.plan_grade_on and view != null and view.step() == BRaidView.STEP_PLAN
	mat.set_shader_parameter("spot_soft", look.plan_grade_spot_soft if plan else look.raid_grade_soft)
	mat.set_shader_parameter("off_value", look.plan_grade_off_value if plan else look.raid_grade_off_value)
	mat.set_shader_parameter("off_sat", look.plan_grade_off_sat if plan else look.raid_grade_off_sat)
	mat.set_shader_parameter("off_wash", look.raid_grade_wash)
	mat.set_shader_parameter("off_wash_k", look.raid_grade_wash_k)
	mat.set_shader_parameter("on_lift", look.raid_grade_on_lift)
	mat.set_shader_parameter("contrast", look.raid_grade_contrast)
	mat.set_shader_parameter("gamma", look.raid_grade_gamma)
	# critic r3 (judge raid_ig2): the exposure and B5's light pools (warm on the stop fought, cool on the later stops)
	mat.set_shader_parameter("exposure", look.raid_grade_exposure)
	var lights: Dictionary = RaidStopMarks.grade_lights(st)
	var fi: int = int(lights["focus"])
	mat.set_shader_parameter("focus", ((st[fi]["anchor"] as Vector2) - r.position) / r.size if fi >= 0 else NO_LIGHT)
	mat.set_shader_parameter("focus_tint", look.raid_grade_focus_tint)
	mat.set_shader_parameter("focus_k", look.raid_grade_focus_k)
	mat.set_shader_parameter("focus_r", look.raid_grade_focus_r)
	mat.set_shader_parameter("focus_soft", look.raid_grade_focus_soft)
	var pools := PackedVector2Array()
	for i: int in lights["pools"]:
		if pools.size() < GRADE_POOLS:
			pools.append(((st[i]["anchor"] as Vector2) - r.position) / r.size)
	var pn: int = pools.size()
	pools.resize(GRADE_POOLS)
	mat.set_shader_parameter("pools", pools)
	mat.set_shader_parameter("pool_count", pn)
	mat.set_shader_parameter("pool_tint", look.raid_grade_pool_tint)
	mat.set_shader_parameter("pool_k", look.raid_grade_pool_k)
	mat.set_shader_parameter("pool_r", look.raid_grade_pool_r)
	mat.set_shader_parameter("pool_soft", look.raid_grade_pool_soft)
	mat.set_shader_parameter("light_base", look.raid_grade_light_base)
	# critic r4 (judge raid_ig3 fix 2): the route still to come keeps its corridor lit with a soft glow under it; the
	# city off it and off the stops is calmed, the edges vignetted
	var rt := PackedVector2Array()
	for p: Vector2 in route_corridor(stop_layer.legs, GRADE_ROUTE):
		rt.append((p - r.position) / r.size)
	var rn: int = rt.size()
	rt.resize(GRADE_ROUTE)
	mat.set_shader_parameter("route", rt)
	mat.set_shader_parameter("route_count", rn)
	mat.set_shader_parameter("corridor_r", look.plan_grade_corridor_r if plan else look.raid_grade_corridor_r)
	mat.set_shader_parameter("corridor_soft", look.plan_grade_corridor_soft if plan else look.raid_grade_corridor_soft)
	mat.set_shader_parameter("glow_tint", look.raid_grade_glow_tint)
	mat.set_shader_parameter("glow_r", look.raid_grade_glow_r)
	mat.set_shader_parameter("glow_soft", look.raid_grade_glow_soft)
	mat.set_shader_parameter("glow_k", look.raid_grade_glow_k)
	mat.set_shader_parameter("vignette_k", look.plan_grade_vignette_k if plan else look.raid_grade_vignette_k)
	mat.set_shader_parameter("vignette_r", look.plan_grade_vignette_r if plan else look.raid_grade_vignette_r)
	# RS1b pass 5 (raid_ig8): on a compact plan the target district is lit with a soft bloom, and every district keeps a
	# faint corp tint
	var hl: Dictionary = target_light() if plan else {}
	mat.set_shader_parameter("hero_c", ((hl["c"] as Vector2) - r.position) / r.size if not hl.is_empty() else NO_LIGHT)
	mat.set_shader_parameter("hero_r", float(hl.get("r", 0.0)))
	mat.set_shader_parameter("hero_soft", maxf(1.0, float(hl.get("soft", 1.0))))
	mat.set_shader_parameter("hero_lift", look.plan_target_lift if not hl.is_empty() else 0.0)
	mat.set_shader_parameter("bloom_k", look.plan_bloom_k if not hl.is_empty() else 0.0)
	mat.set_shader_parameter("bloom_px", look.plan_bloom_px)
	mat.set_shader_parameter("bloom_from", look.plan_bloom_from)
	var dt: ImageTexture = _district_tex(r.size) if plan and stop_layer.compact_rings else null
	mat.set_shader_parameter("district_tex", dt)
	mat.set_shader_parameter("district_k", look.plan_district_k if dt != null else 0.0)
	mat.set_shader_parameter("district_lit_k", look.plan_district_lit_k)
	mat.set_shader_parameter("off_hi_from", look.raid_grade_off_hi_from)
	mat.set_shader_parameter("off_hi_k", look.plan_grade_off_hi_k if plan else look.raid_grade_off_hi_k)
	mat.set_shader_parameter("off_thin_k", look.plan_grade_off_thin_k if plan else look.raid_grade_off_thin_k)
	mat.set_shader_parameter("off_thin_px", look.raid_grade_off_thin_px)
	mat.set_shader_parameter("off_thin_cell", look.raid_grade_off_thin_cell)
	mat.set_shader_parameter("off_thin_keep", look.raid_grade_off_thin_keep)
	mat.set_shader_parameter("fog_k", 0.0)
	if view.noir_2d():
		_grade_noir(mat)


## A-196: the noir side version's picture grade (RaidLook noir_*): the ground, trees and roads dark and desaturated off
## the stops' spots (the kept buildings), no corridor, glow, pools or district tints (the ribbons light the route), a
## light fog toward the far city and a stronger vignette.
func _grade_noir(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("spot_r", look.noir_spot_r)
	mat.set_shader_parameter("spot_soft", look.noir_spot_soft)
	mat.set_shader_parameter("off_value", look.noir_grade_value)
	mat.set_shader_parameter("off_sat", look.noir_grade_sat)
	mat.set_shader_parameter("off_wash", look.noir_slate)
	mat.set_shader_parameter("off_wash_k", look.noir_grade_wash_k)
	mat.set_shader_parameter("contrast", look.noir_grade_contrast)
	mat.set_shader_parameter("on_lift", 0.0)
	mat.set_shader_parameter("corridor_r", 0.0)
	mat.set_shader_parameter("corridor_soft", 1.0)
	mat.set_shader_parameter("glow_k", 0.0)
	mat.set_shader_parameter("focus_k", 0.0)
	mat.set_shader_parameter("pool_k", 0.0)
	mat.set_shader_parameter("hero_r", 0.0)
	mat.set_shader_parameter("hero_lift", 0.0)
	mat.set_shader_parameter("bloom_k", 0.0)
	mat.set_shader_parameter("district_k", 0.0)
	mat.set_shader_parameter("vignette_k", look.noir_vignette_k)
	mat.set_shader_parameter("vignette_r", look.noir_vignette_r)
	mat.set_shader_parameter("fog_tint", look.noir_fog_ink)
	mat.set_shader_parameter("fog_k", look.noir_fog_k)
	mat.set_shader_parameter("fog_far", look.noir_fog_far)
	mat.set_shader_parameter("fog_near", look.noir_fog_near)


## A-196: the noir side version laid for the stops `st` (their lot `cells`) through `seam`: the ribbons per leg at its
## strength (walked, next, later, off: RaidLook noir_leg_k), the off-map ends, the holo ring stacks on the stops'
## ground ellipses, and the 3D city's dark slate with the kept stop (and stash) buildings and the route's wall light.
## Off: the city's noir is cleared.
func _layout_noir(st: Array[Dictionary], cells: Array, seam: CityStopSeam) -> void:
	var city: CityView3D = view.get_node_or_null("RaidCity") as CityView3D
	if not view.noir_2d() or noir_layer == null or not is_instance_valid(noir_layer):
		if city != null:
			city.set_noir({}, [] as Array[Vector4], [] as Array[Vector4])
		return
	noir_layer.position = Vector2.ZERO
	noir_layer.size = view.size
	noir_layer.legs = []
	var segs: Array[Vector4] = []
	for lg in stop_layer.legs:
		noir_layer.legs.append({"pts": lg["pts"], "k": float(look.noir_leg_k.get(noir_leg_kind(lg, st), 0.0))})
		var w := PackedVector2Array()
		for lp: Vector2 in RaidNoirLayer.straighten(lg.get("lots", PackedVector2Array())):
			var wp: Vector3 = CityIsoCamera.lot_to_world(seam.cfg, lp)
			w.append(Vector2(wp.x, wp.z))
		for i in range(1, w.size()):
			segs.append(Vector4(w[i - 1].x, w[i - 1].y, w[i].x, w[i].y))
	noir_layer.ends_src = stop_layer
	# the off-map ends along the real streets (the corp's HQ door to the target, the HQ stop on to our real door)
	noir_layer.end_walks = []
	var walks: Array[PackedVector2Array] = []
	for lg in stop_layer.legs:
		walks.append(lg.get("lots", PackedVector2Array()))
	for ew: PackedVector2Array in noir_end_walks():
		noir_layer.end_walks.append(seam.route(ew))
		walks.append(ew)
		var wl := PackedVector2Array()
		for lp: Vector2 in RaidNoirLayer.straighten(ew):
			var wp: Vector3 = CityIsoCamera.lot_to_world(seam.cfg, lp)
			wl.append(Vector2(wp.x, wp.z))
		for i in range(1, wl.size()):
			segs.append(Vector4(wl[i - 1].x, wl[i - 1].y, wl[i].x, wl[i].y))
	noir_layer.nodes = []
	var stop_lots: Array[Vector2] = []
	for cl: Rect2i in cells:
		if cl.has_area():
			stop_lots.append(Vector2(cl.position) + Vector2(cl.size) * 0.5)
	for nl: Vector2 in RaidNoirLayer.corner_lots(walks, stop_lots, look.noir_node_gap_lots, RaidNoirLayer.CORNERS_CAP, look.noir_node_jog_lots):
		var e: Dictionary = _noir_ellipse(seam, nl, look.noir_node_r_lots)
		if noir_layer.nodes.size() < look.noir_nodes_max and not e.is_empty() and stop_layer.board.has_point(e["c"]):
			e["code"] = "%03d" % posmod(int(nl.x) * 37 + int(nl.y) * 11, 1000)
			noir_layer.nodes.append(e)
	for i in st.size():
		var cl2: Rect2i = cells[i]
		if not cl2.has_area() or (String(st[i]["state"]) == RaidStopMarks.CUR and not look.noir_ring_cur):
			continue
		var e2: Dictionary = _noir_ellipse(seam, Vector2(cl2.position) + Vector2(cl2.size) * 0.5, look.noir_stop_r_lots)
		if not e2.is_empty() and stop_layer.board.has_point(e2["c"]):
			e2["code"] = String(st[i]["id"])
			noir_layer.nodes.append(e2)
	noir_layer.rings = []
	noir_layer.queue_redraw()
	if city == null:
		return
	var keep: Array[Vector4] = []
	var grow: float = look.noir_keep_grow_lots
	for cell: Rect2i in noir_keep_cells(cells):
		var a: Vector3 = CityIsoCamera.lot_to_world(seam.cfg, Vector2(cell.position) - Vector2.ONE * grow)
		var z: Vector3 = CityIsoCamera.lot_to_world(seam.cfg, Vector2(cell.end) + Vector2.ONE * grow)
		keep.append(Vector4(minf(a.x, z.x), minf(a.z, z.z), maxf(a.x, z.x), maxf(a.z, z.z)))
	var bu: float = seam.cfg.lot_bu
	city.set_noir({"k": 1.0, "value": look.noir_value, "sat": look.noir_sat, "slate": _rgb(look.noir_slate),
		"slate_k": look.noir_slate_k, "emit": look.noir_emit, "win_keep": look.noir_win_keep, "win_emit": look.noir_win_emit,
		"warm": _rgb(look.noir_warm), "warm_k": look.noir_warm_k, "wall_col": _rgb(look.noir_wall_ink), "wall_k": look.noir_wall_k,
		"wall_r": look.noir_wall_r_lots * bu, "wall_h": look.noir_wall_h_lots * bu}, keep, segs)


## A-196: the off-map ends' street walks (lots, lot centres) on a compact raid: the corp's HQ door to the target's
## door (BCityMap.walk) and the rest of the compact walk past the HQ stop to our real HQ's door. [] when not compact.
func noir_end_walks() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var cr: Dictionary = compact_route()
	var m: BCityMap = view.gs.city
	if cr.is_empty() or m == null:
		return out
	var stops: Array = view.gs.c.rctx.get("stops", [])
	var w: Array = cr["walk"]
	var tp: Dictionary = m.site_place(String(stops[0])) if not stops.is_empty() else {}
	var ck: int = -1
	var keys: Array = m.places.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		if String(m.places[k].get("kind", "")) == BCityMap.KIND_CORP:
			ck = int(k)
			break
	if ck >= 0 and not tp.is_empty():
		var cw := PackedVector2Array()
		for l: Vector2i in m.walk(ck, int(tp["key"])):
			cw.append(Vector2(l) + Vector2(0.5, 0.5))
		if cw.size() > 1:
			out.append(cw)
	var hs: int = int((cr["step"] as Dictionary).get(RaidRoute.HQ, -1))
	if hs >= 0 and hs < w.size() - 1:
		var hw := PackedVector2Array()
		for k2 in range(hs, w.size()):
			hw.append(Vector2(w[k2]) + Vector2(0.5, 0.5))
		out.append(hw)
	return out


## A-196: the ground ellipse (layer px: {c, a, b}) of a circle `r_lots` round lot point `p`, through `seam`; {} when
## it does not project.
func _noir_ellipse(seam: CityStopSeam, p: Vector2, r_lots: float) -> Dictionary:
	var q: PackedVector2Array = seam.route(PackedVector2Array([p + Vector2(-r_lots, -r_lots), p + Vector2(r_lots, -r_lots),
		p + Vector2(r_lots, r_lots), p + Vector2(-r_lots, r_lots)]))
	if q.size() != 4:
		return {}
	var ax: Array[Vector2] = RaidStopMarksLayer.ground_axes(q)
	return {"c": ax[0], "a": ax[1], "b": ax[2]}


## A-196: the strength key (RaidLook noir_leg_k) of stop layer leg `lg` among the stops `st`: "off" past a hold,
## "walked" out of a fallen or taken stop, "next" out of the stop being fought, else "later". Pure.
static func noir_leg_kind(lg: Dictionary, st: Array) -> String:
	var style: String = String(lg.get("style", RaidStopMarks.STYLE_APPROACH))
	if style == RaidStopMarks.STYLE_OFF:
		return "off"
	if style == RaidStopMarks.STYLE_PASSED:
		return "walked"
	var fi: int = int(lg.get("from", -1))
	if fi >= 0 and fi < st.size() and String(st[fi]["state"]) == RaidStopMarks.CUR:
		return "next"
	return "later"


## A-196: the lot rects of the buildings the noir keeps lit: every stop's cell (`cells`, the route's stop buildings)
## and, on a raid that is not compact and with RaidLook noir_keep_stations, every site with crew stationed (the stash
## sites) by its place on the city map; each once, in route then id order.
func noir_keep_cells(cells: Array) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for cl: Rect2i in cells:
		if cl.has_area() and not out.has(cl):
			out.append(cl)
	var m: BCityMap = view.gs.city
	if not look.noir_keep_stations or m == null or not compact_route().is_empty():
		return out
	var ids: Array = []
	for op in view.gs.c.stn_at:
		var sid: String = String(view.gs.c.stn_at[op])
		if sid != "" and not ids.has(sid):
			ids.append(sid)
	IdSort.sort_ids(ids)
	for sid in ids:
		var pl: Dictionary = m.site_place(String(sid))
		if not pl.is_empty() and (pl["cell"] as Rect2i).has_area() and not out.has(pl["cell"]):
			out.append(pl["cell"])
	return out


static func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## RS1b pass 5: the target district's light on a compact plan: {c (layer px), r, soft (px)}: round the stop fought's
## ring, its outer radius (wax included) x RaidLook `plan_target_r_k`, falloff x `plan_target_soft_k`; {} otherwise.
func target_light() -> Dictionary:
	if stop_layer == null or not is_instance_valid(stop_layer) or not stop_layer.compact_plan():
		return {}
	for rg in stop_layer.pencil_rings():
		if bool(rg["cur"]):
			var rr: float = maxf(Vector2(rg["a"]).length(), Vector2(rg["b"]).length()) + GreasePencilMark.stroke_width(bool(rg["hero"])) * 0.5
			return {"c": Vector2(rg["c"]), "r": rr * look.plan_target_r_k, "soft": rr * look.plan_target_soft_k}
	return {}


## RS1b pass 5: each district's corp tint over the picture (`size` px) as a small texture (RaidLook
## `plan_district_res`): per cell, the owner of the lot under its centre on the ground (CityPlan.territory_pair, the
## view's camera unprojected) in its corp colour, alpha 0 where no corp owns it; cached per camera. null without a
## camera or a plan.
func _district_tex(size: Vector2) -> ImageTexture:
	var seam: CityStopSeam = view.city_stops()
	if seam == null or seam.cam == null:
		return null
	var cam: CityIsoCamera = seam.cam
	var key: String = "%s/%s/%s/%s" % [str(cam.transform()), str(cam.ortho), str(size), str(look.plan_district_res)]
	if key == _district_key and _district != null:
		return _district
	var plan: CityPlan = CityPlan.for_seed(CityPlan.current_seed())
	if plan == null:
		return null
	var res: Vector2i = Vector2i(maxi(2, look.plan_district_res.x), maxi(2, look.plan_district_res.y))
	var img: Image = Image.create(res.x, res.y, false, Image.FORMAT_RGBA8)
	for y in res.y:
		for x in res.x:
			var p := Vector2((float(x) + 0.5) / float(res.x) * size.x, (float(y) + 0.5) / float(res.y) * size.y)
			var lot: Vector2 = CityIsoCamera.world_to_lot(seam.cfg, cam.unproject(p, 0.0))
			var tp: Array = plan.territory_pair(int(floor(lot.x)), int(floor(lot.y)))
			var owner: StringName = StringName(tp[0]) if not tp.is_empty() and tp[0] != null else &""
			img.set_pixel(x, y, Color(Palette.corp_color(owner), 1.0) if owner != &"" else Palette.CLEAR)
	_district = ImageTexture.create_from_image(img)
	_district_key = key
	return _district


## Critic r4: the route still to come as one polyline (layer px) for the grade's corridor: the APPROACH legs' points
## in route order, joined, thinned evenly to at most `cap` points (first and last kept). Pure.
static func route_corridor(legs: Array, cap: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for lg in legs:
		if String(lg.get("style", "")) != RaidStopMarks.STYLE_APPROACH:
			continue
		for q: Vector2 in lg["pts"]:
			if pts.is_empty() or pts[pts.size() - 1] != q:
				pts.append(q)
	if pts.size() <= cap or cap < 2:
		return pts
	var out := PackedVector2Array()
	for i in cap:
		out.append(pts[roundi(float(i) * float(pts.size() - 1) / float(cap - 1))])
	return out


## The building of stop `id` on the raid city (lots): its real building on the campaign's city map; without one
## (golden mode) the station's lot on the city plan (BRaidStage.station_lot, as the raid's own target), the stop
## being fought at the board's target lot; an empty rect when the plan has no place for it.
func stop_cell(id: String, current: bool) -> Rect2i:
	var c: BCampaignState = view.gs.c
	var m: BCityMap = view.gs.city
	# RS1b: on a compact raid the stop sits at its place on the compact local graph, its board cut round that lot
	var lots: Dictionary = compact_route().get("lots", {})
	if lots.has(id):
		# RS1b pass 2: the stop's own footprint (its site's building, our HQ's lot), so its ring is sized in world units
		var fp: Dictionary = (m.place_at(0, m.our_row) if id == RaidRoute.HQ else m.site_place(id)) if m != null else {}
		var sz := Vector2i(maxi(1, look.stop_cell_lots), maxi(1, look.stop_cell_lots))
		if not fp.is_empty() and (fp["cell"] as Rect2i).has_area():
			sz = (fp["cell"] as Rect2i).size
		return Rect2i(Vector2i(lots[id]) - sz / 2, sz)
	if m != null:
		var p: Dictionary = m.place_at(0, m.our_row) if id == RaidRoute.HQ else m.site_place(id)
		if not p.is_empty():
			return p["cell"]
	var lot: Vector2 = view.target_lot() if current else stop_lot(id)
	if lot == Vector2.INF:
		return Rect2i()
	var n: int = maxi(1, look.stop_cell_lots)
	return Rect2i(Vector2i(lot.round()) - Vector2i(n / 2, n / 2), Vector2i(n, n))


## The city-plan lot of stop `id` (BRaidStage.station_lot from our HQ's lot to the corp HQ's lot); INF when the plan
## has no such territory or the campaign no such site.
func stop_lot(id: String) -> Vector2:
	var c: BCampaignState = view.gs.c
	var at: Array = RaidStopMarks.station(c, id)
	var city: CityView3D = view.get_node_or_null("RaidCity") as CityView3D
	var plan: CityPlan = CityPlan.for_seed(city.city_seed if city != null else CityPlan.current_seed())
	var corp_id := StringName(c.corp.to_lower())
	if at.is_empty() or plan == null or not plan.has_territory(NeonCity.FIST_TERRITORY) or not plan.has_territory(corp_id):
		return Vector2.INF
	var half := Vector2.ONE * NeonCity.HQ_LOTS * 0.5
	return BRaidStage.station_lot(plan.hq_of(NeonCity.FIST_TERRITORY) + half, plan.hq_of(corp_id) + half, BCampaignSession.TIERS + 1, c.n_ch, c.our_row,
		float(at[0]), float(at[1]))


## The lots a route leg walks: the real street walk on the campaign's city map, else straight from stop to stop.
func _leg_lots(a: String, b: String, ca: Rect2i, cb: Rect2i) -> PackedVector2Array:
	var m: BCityMap = view.gs.city
	# RS1b: a compact leg walks the compact graph's own street walk between the two stops' steps
	var cr: Dictionary = compact_route()
	if (cr.get("step", {}) as Dictionary).has(a) and (cr["step"] as Dictionary).has(b):
		var w: Array = cr["walk"]
		var i0: int = int(cr["step"][a])
		var i1: int = int(cr["step"][b])
		var out := PackedVector2Array()
		var k: int = i0
		while true:
			out.append(Vector2(w[k]) + Vector2(0.5, 0.5))
			if k == i1:
				break
			k += 1 if i1 > i0 else -1
		if out.size() > 1:
			return out
	if m != null:
		var sa: Array = RaidStopMarks.station(view.gs.c, a)
		var sb: Array = RaidStopMarks.station(view.gs.c, b)
		if not sa.is_empty() and not sb.is_empty():
			var walk: PackedVector2Array = m.route_polyline([sa, sb])
			if walk.size() > 1:
				return walk
	return PackedVector2Array([Vector2(ca.position) + Vector2(ca.size) * 0.5, Vector2(cb.position) + Vector2(cb.size) * 0.5])


## Seam for build's stickers (A-159, agreed name): where stop `i` of the route (route_banner's `stops` order) is on
## screen, in BRaidView-local px (BRaidMoments shares that space): its ring's centre on the raid city, or the board's
## edge when the stop lies off the board; Vector2.INF when there is no stop `i` (no routed raid, or out of range).
## RS1b (A-188): the raid's compact local graph, read from the core's seams (BCityMap.compact_lots / compact_steps /
## route_ends; never written): {lots: id -> Vector2i, step: id -> walk index, walk: Array[Vector2i], ends: {corp, home}};
## {} when the raid is not compact (golden mode, compact off, no route). Cached per route and city.
func compact_route() -> Dictionary:
	var m: BCityMap = view.gs.city if view != null and view.gs != null else null
	var stops: Variant = view.gs.c.rctx.get("stops") if m != null else null
	var key: String = "%d|%s" % [m.get_instance_id(), str(stops)] if m != null and stops is Array else ""
	if key == _compact_key:
		return _compact
	_compact_key = key
	_compact = {}
	if key == "":
		return _compact
	var lots: Dictionary = m.compact_lots(stops, m.our_row)
	if lots.is_empty():
		return _compact
	var tp: Dictionary = m.site_place(String(stops[0]))
	var home: Dictionary = m.place_at(0, m.our_row)
	var w: Array[Vector2i] = m.walk(int(tp["key"]), int(home["key"]))
	var idx: Array[int] = m.compact_steps(stops, w)
	var step: Dictionary = {}
	for i in stops.size():
		step[String(stops[i])] = idx[i]
	_compact = {"lots": lots, "step": step, "walk": w, "ends": m.route_ends(stops, m.our_row)}
	return _compact


## RS1b (A-188): the two off-map ends for the stop layer: per end with a stop on the board, where its dotted path
## starts (the TARGET for the corp's end, END . HQ for ours) and its direction on screen (its `dir` projected through a
## probe `edge_end_probe_lots` along it): [{kind ("corp" / "home"), from (layer px), dir (unit)}]; the layer parks the
## glyph (RaidStopMarksLayer.end_spots). Empty when the raid is not compact or the look turns the ends off.
func _edge_ends(seam: CityStopSeam, st: Array[Dictionary], cells: Array, br: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ends: Dictionary = compact_route().get("ends", {})
	if not look.edge_ends_on or ends.is_empty() or st.is_empty():
		return out
	var inner: Rect2 = br.grow(-look.edge_end_inset_px)
	for kind in ["corp", "home"]:
		var i: int = 0 if kind == "corp" else st.size() - 1
		var cell: Rect2i = cells[i]
		if not cell.has_area():
			continue
		var p0: Vector2 = seam.stop_pos(cell)
		# RS1b pass 6: at the plan's closer zoom an end stop may be off the window: its path starts at its edge pin
		if not bool(st[i]["on"]) or not inner.has_point(p0):
			p0 = Vector2(clampf(Vector2(st[i]["anchor"]).x, inner.position.x + 1.0, inner.end.x - 1.0),
				clampf(Vector2(st[i]["anchor"]).y, inner.position.y + 1.0, inner.end.y - 1.0))
		var lot: Vector2 = Vector2(cell.position) + Vector2(cell.size) * 0.5
		var dir: Vector2 = ends[kind]["dir"]
		var q: PackedVector2Array = seam.route(PackedVector2Array([lot, lot + dir * look.edge_end_probe_lots]))
		if q.size() != 2 or q[0].distance_to(q[1]) < 1.0 or not inner.has_point(p0):
			continue
		out.append({"kind": kind, "from": p0, "dir": (q[1] - q[0]).normalized()})
	return out


## RS1b pass 2: the one list of reserved screen rects (view px = the stop layer's) the stop chips and the parked glyphs
## keep clear of: each visible view node named in RaidLook `reserved_nodes` and every crew sticker, grown by
## `reserved_pad_px`.
func reserved_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var to_view: Transform2D = view.get_global_transform().affine_inverse()
	for nm in look.reserved_nodes:
		var n: Control = view.find_child(nm, true, false) as Control
		if n != null and n.is_visible_in_tree() and n.size.x > 0.0 and n.size.y > 0.0:
			out.append(((to_view * n.get_global_transform()) * Rect2(Vector2.ZERO, n.size)).grow(look.reserved_pad_px))
	for o in view.gs.c.crew:
		var r: Rect2 = crew_rect(o.id)
		if r.has_area():
			out.append(r.grow(look.reserved_pad_px))
	return out


func stop_screen_pos(i: int) -> Vector2:
	if stop_layer == null or not is_instance_valid(stop_layer):
		return Vector2.INF
	var p: Vector2 = stop_layer.anchor(i)
	return p + stop_layer.position if p != Vector2.INF else p


## Seam for build's stickers (A-159, agreed name): the CREW sticker of the operative with crew id `id`
## (BOperativeState.id), in BRaidView-local px; an empty Rect2 when the roster does not show it.
func crew_rect(id: int) -> Rect2:
	if crew_look == null or not is_instance_valid(crew_look) or not crew_look.is_inside_tree():
		return Rect2()
	var i: int = crew_look.index_of(id)
	if i < 0:
		return Rect2()
	var r: Rect2 = crew_look.sticker_rect(i)
	var to_view: Transform2D = view.get_global_transform().affine_inverse() * crew_look.get_global_transform()
	return to_view * r


func _dress_facts() -> void:
	var p: PanelContainer = view.get_node_or_null("FactsPanel") as PanelContainer
	if p == null:
		return
	p.add_theme_stylebox_override("panel", RaidFactsLook.panel_style(look))
	facts_look = RaidFactsLook.new()
	facts_look.held = RaidLookMarks.held(view.gs.c.after)
	facts_look.corp = String(view.raid_corp())
	p.add_child(facts_look)
	p.move_child(facts_look, 0)
	var grid: GridContainer = p.find_child("Facts", true, false) as GridContainer
	if grid == null:
		return
	var mono: Font = Palette.mono()
	for i in grid.get_child_count():
		var l := grid.get_child(i) as Label
		if l == null:
			continue
		l.add_theme_font_override("font", mono)
		l.add_theme_font_size_override("font_size", look.doc_px)
		l.add_theme_color_override("font_color", look.label_ink if i % 2 == 0 else look.paper_ink)
	var title := grid.get_parent().get_child(0) as Label
	if title != null:
		title.add_theme_font_override("font", Palette.display())
		title.add_theme_font_size_override("font_size", look.head_px)
		title.add_theme_color_override("font_color", look.paper_ink)


# ---------------------------------------------------------------- pencil

## The point `p` of control `c` in the pencil layer's px.
func _at(c: CanvasItem, p: Vector2) -> Vector2:
	return pencil_host.get_global_transform().affine_inverse() * (c.get_global_transform() * p)


## The ticks, tallies and sites under the roster stickers, the playback's kill crosses and damage, and the report's
## marks, laid in one pass (PencilSet keeps what is still laid and wipes the rest).
func lay_pencil() -> void:
	if pen == null or not is_instance_valid(pen):
		return
	pen.begin()
	if board_look != null and is_instance_valid(board_look) and view.board != null and not view.board.frame.is_empty():
		_lay_playback()
	if crew_look != null and is_instance_valid(crew_look) and crew_look.is_inside_tree() and crew_look.visible:  # SC5c: the polaroids hide it
		_lay_roster()
	if stop_layer != null and is_instance_valid(stop_layer) and stop_layer.is_inside_tree():
		_lay_stops()
	if facts_look != null and is_instance_valid(facts_look) and facts_look.is_visible_in_tree():  # critic r1: no page marks while the page is not shown
		_lay_report()
	pen.end()


func _lay_playback() -> void:
	var b: BRaidBoard = view.board
	var px: float = board_look.cell_px()
	var t: int = int(b.frame.get("t", 0))
	var i: int = 0
	for x in RaidLookMarks.kills_at(b.ev, t):
		var c: Vector2 = _at(b, b.cell_center(int(x["cell"])))
		var half: float = px * look.kill_share
		pen.cross("kill_%d" % i, Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0), GreasePencilMark.Ink.PLAN, 0.0, SEED_KILL + i)
		i += 1
	var j: int = 0
	for p in b.frame.get("pops", []):
		if p.get("cell") == null:
			continue
		var at: Vector2 = _at(b, b.cell_center(int(p["cell"])) + look.pop_offset_share * px)
		pen.word("pop_%d" % j, "-%d" % int(p.get("d", 0)), at, look.pencil_step, GreasePencilMark.Ink.THREAT)
		j += 1


## The kill tally per callsign the roster shows now (playback: this round up to the tick; aftermath: the raid's).
func tally() -> Dictionary:
	if view.step() == BRaidView.STEP_PLAYBACK and view.board != null and not view.board.frame.is_empty():
		return RaidLookMarks.kill_tally(view.board.ev, int(view.board.frame.get("t", 0)))
	if view.step() == BRaidView.STEP_AFTER:
		var out: Dictionary = {}
		for x in view.gs.c.after.get("crewStats", []):
			out[String(x["k"])] = int(x.get("kills", 0))
		return out
	return {}


func _lay_roster() -> void:
	var tl: Dictionary = tally()
	for i in crew_look.roster.size():
		var e: Dictionary = crew_look.roster[i]
		var foot: Vector2 = _at(crew_look, crew_look.foot_of(i))
		var cs: String = String(e["cs"])
		var chip: bool = crew_states.has(int(e["id"]))
		if chip:
			foot += Vector2(crew_look.state_chip_size(i).x * 0.5 + look.tally_cross_px * 2.5, 0.0)  # beside the state chip
		if int(tl.get(cs, 0)) > 0:
			var r: float = look.tally_cross_px
			pen.cross("tally_x_%s" % cs, Rect2(foot - Vector2(r * 2.0, r), Vector2(r, r) * 2.0), GreasePencilMark.Ink.PLAN, 0.0, SEED_TICK + i)
			pen.word("tally_%s" % cs, str(int(tl[cs])), foot + Vector2(r * 1.6, 0.0), look.pencil_step, GreasePencilMark.Ink.PLAN)
		elif chip:
			continue  # the state chip says where it is (HERE / HELPS / AT HQ / OFF / FELL BACK / DEFENDS)
		elif String(e["state"]) == RaidLookMarks.PLACED:
			pen.stroke("tick_%s" % cs, [_tick(foot)], GreasePencilMark.Ink.PLAN, PencilSet.AUTO, 0.0, false, SEED_TICK + i)
		elif String(e["state"]) == RaidLookMarks.AWAY and String(e["site"]) != "":
			pen.word("site_%s" % cs, String(e["site"]), foot, look.pencil_step, GreasePencilMark.Ink.THREAT)
	var sw: String = crew_look.salvage_word()
	if sw != "":
		pen.word("salvage", sw, _at(crew_look, crew_look.salvage_word_at()), look.salvage_px, GreasePencilMark.Ink.PLAN)


## RS1b pass 10: polyline `pts` cut at screen height `y` into [far runs (above y), near runs (at or below y)], each
## run an unbroken stretch (the cut point shared by both sides). Pure.
static func split_by_y(pts: PackedVector2Array, y: float) -> Array:
	var far: Array[PackedVector2Array] = []
	var near: Array[PackedVector2Array] = []
	if pts.size() < 2:
		return [far, near]
	var run := PackedVector2Array([pts[0]])
	var up: bool = pts[0].y < y
	for i in range(1, pts.size()):
		var q: Vector2 = pts[i]
		var q_up: bool = q.y < y
		if q_up != up:
			var p: Vector2 = pts[i - 1]
			var t: float = (y - p.y) / (q.y - p.y) if absf(q.y - p.y) > 0.0001 else 0.0
			var m: Vector2 = p.lerp(q, t)
			run.append(m)
			(far if up else near).append(run)
			run = PackedVector2Array([m])
			up = q_up
		run.append(q)
	(far if up else near).append(run)
	return [far, near]


## The pencil on the raid city (A-159 a): each falls-back arrow (our plan ink: the crew's own move) and the notes
## beside it and beside each lost site ("retake: tier easier", the Cell's plan for the next raid).
func _lay_stops() -> void:
	# critic r2 raid (B5): the stops still in the corp's plan ringed in grease pencil (red TARGET, white THEN, pink HQ)
	for rg in stop_layer.pencil_rings():
		# A-196: in the noir side version the later stops wear the holo ring stack in place of the wax
		if look.noir() and look.noir_rings_replace and not bool(rg["cur"]):
			continue
		var loop := PackedVector2Array()
		for q: Vector2 in rg["pts"]:
			loop.append(_at(stop_layer, q))
		var strokes: Array[PackedVector2Array] = [loop]
		# RS1b pass 10 (judge raid_ig13: "draw the ring as a ground decal, or mask it where it passes behind buildings"):
		# the stop fought's ring on the ground: its far half (above its centre on screen, behind the blocks) is a thinner,
		# fainter wax so it reads as passing behind them; the near half keeps its width
		if bool(rg["cur"]) and look.ring_back_w_k < 1.0:
			var cy: float = _at(stop_layer, Vector2(rg["c"])).y
			var parts: Array = RaidLookSkin.split_by_y(loop, cy)
			pen.stroke(String(rg["key"]), parts[1], int(rg["ink"]) as GreasePencilMark.Ink, PencilSet.AUTO, 0.0, false,
				RaidStopMarksLayer.RING_SEED, bool(rg["hero"]), float(rg.get("w_k", 1.0)))
			pen.stroke(String(rg["key"]) + "_far", parts[0], int(rg["ink"]) as GreasePencilMark.Ink, PencilSet.AUTO, 0.0, false,
				RaidStopMarksLayer.RING_SEED + 1, false, float(rg.get("w_k", 1.0)) * look.ring_back_w_k)
			continue
		pen.stroke(String(rg["key"]), strokes, int(rg["ink"]) as GreasePencilMark.Ink, PencilSet.AUTO, 0.0, false,
			RaidStopMarksLayer.RING_SEED, bool(rg["hero"]), float(rg.get("w_k", 1.0)))
	# A-196 integration: no pencil on the noir stage (the stop layer is not shown there either)
	if stop_layer.stage:
		return
	for i in stop_layer.falls.size():
		var strokes: Array[PackedVector2Array] = []
		for pts in stop_layer.falls_back_strokes(stop_layer.falls[i]):
			var q := PackedVector2Array()
			for p in pts:
				q.append(_at(stop_layer, p))
			strokes.append(q)
		pen.stroke("falls_arrow_%d" % i, strokes, GreasePencilMark.Ink.PLAN, PencilSet.AUTO, 0.0, false, SEED_FALLS + i)
	var page: Rect2 = _page_rect()
	for w in stop_layer.pencil_words():
		var at: Vector2 = _at(stop_layer, w["c"])
		if page.has_point(at):
			continue  # critic r1 (raid_11): a map word under the report page is not written over the page
		pen.word("city_%s" % String(w["key"]), String(w["text"]), at, look.map_pencil_px, GreasePencilMark.Ink.PLAN)


## The report page's rect in the pencil layer's px (its paper included; empty while it is not shown).
func _page_rect() -> Rect2:
	if facts_look == null or not is_instance_valid(facts_look) or not facts_look.is_visible_in_tree():
		return Rect2()
	var r: Rect2 = facts_look.paper_rect()
	var a: Vector2 = _at(facts_look, r.position)
	var b: Vector2 = _at(facts_look, r.end)
	return Rect2(a.min(b), (b - a).abs())


## The round the strip shows: the round played back during playback, else the round being planned.
func _round_shown(st: BRaidState) -> int:
	var ev: Variant = view.gs.c.rev
	if view.step() == BRaidView.STEP_PLAYBACK and ev is Dictionary:
		return int((ev as Dictionary).get("round", 1))
	return int(st.d.get("round", 1))


## A hand-drawn heart round `c` (the pencil's "HQ untouched").
func _heart(c: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var s: float = look.tick_px / HEART_UNITS
	for i in HEART_POINTS + 1:
		var t: float = TAU * float(i) / float(HEART_POINTS)
		var x: float = HEART_UNITS * pow(sin(t), 3.0)
		var y: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(x, y) * s)
	return pts


func _tick(at: Vector2) -> PackedVector2Array:
	var s: float = look.tick_px
	return PackedVector2Array([at + Vector2(-s, 0.0), at + Vector2(-s * 0.3, s * 0.7), at + Vector2(s, -s * 0.9)])


func _lay_report() -> void:
	var grid: GridContainer = view.find_child("Facts", true, false) as GridContainer
	if grid == null:
		return
	var f: Font = Palette.mono()
	var i: int = 0
	for m in RaidLookMarks.report_marks(view.gs.c.after):
		var val: Label = null
		for c in grid.get_child_count() - 1:
			var l := grid.get_child(c) as Label
			if l != null and c % 2 == 0 and l.text == String(m["row"]):
				val = grid.get_child(c + 1) as Label
				break
		if val == null:
			continue
		var w: float = f.get_string_size(val.text, HORIZONTAL_ALIGNMENT_LEFT, -1, look.doc_px).x
		var mid: Vector2 = _at(val, Vector2(w * 0.5, val.size.y * 0.5))
		var end: Vector2 = _at(val, Vector2(w + look.tick_px * 2.0, val.size.y * 0.5))
		match String(m["kind"]):
			RaidLookMarks.MARK_CIRCLE:
				pen.circle("rep_%d" % i, mid, Vector2(w * 0.5 + look.tick_px * 1.5, val.size.y * 0.6), GreasePencilMark.Ink.PLAN, SEED_REPORT + i)
			RaidLookMarks.MARK_TICK:
				pen.stroke("rep_%d" % i, [_tick(end)], GreasePencilMark.Ink.PLAN, PencilSet.AUTO, 0.0, false, SEED_REPORT + i)
			RaidLookMarks.MARK_HEART_TICK:
				pen.stroke("rep_%d_h" % i, [_heart(end)], GreasePencilMark.Ink.PLAN, PencilSet.AUTO, 0.0, false, SEED_REPORT + i)
				pen.stroke("rep_%d" % i, [_tick(end + Vector2(look.tick_px * 3.5, 0.0))], GreasePencilMark.Ink.PLAN, PencilSet.AUTO, 0.0, false,
					SEED_REPORT + i)
		i += 1
