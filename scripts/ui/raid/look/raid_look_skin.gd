class_name RaidLookSkin
extends RefCounted
## The raid look (Deface v3, raid direction C, set 7) laid on the raid screen's seams (S8c, STATE_screens "Seam nodes
## for art's raid look"): `WorkOrder` (RaidWorkOrderLook: the folded order, unfolded while Tab is held), `RaidStrip`
## (RaidStripLook: pictograms and numbers), `CrewPanel` (RaidCrewLook: the full roster), `RaidBoard` (RaidBoardLook:
## beacons, v4 units, chain pills) and `FactsPanel` (RaidFactsLook: the after-action report on corp paper). The
## Cell's pencil (kill crosses, damage, roster ticks, tallies and sites, the report's marks) is one PencilSet on one
## layer that stays in the tree across rebuilds and is laid at most once a frame (`flush`; the fight view's lesson).
## Placement (slots, sockets, the held piece's marks, the hold / LIFT controls) stays the board's and the view's.
## The view calls down: `dress` after each rebuild, `place` after layout, `mark_dirty` when the tick changes,
## `flush` each frame, `set_open` on Tab. Never changes game state.

const PENCIL_NAME := "RaidPencil"
## Pencil seeds (each mark kind its own hand).
const SEED_KILL := 31
const SEED_TICK := 37
const SEED_REPORT := 41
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
		int(st.d.get("leak", 0)), int(c.rctx.get("thr", 0)))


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
	if crew_look != null and is_instance_valid(crew_look) and crew_look.is_inside_tree():
		_lay_roster()
	if facts_look != null and is_instance_valid(facts_look) and facts_look.is_inside_tree():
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
		if int(tl.get(cs, 0)) > 0:
			var r: float = look.tally_cross_px
			pen.cross("tally_x_%s" % cs, Rect2(foot - Vector2(r * 2.0, r), Vector2(r, r) * 2.0), GreasePencilMark.Ink.PLAN, 0.0, SEED_TICK + i)
			pen.word("tally_%s" % cs, str(int(tl[cs])), foot + Vector2(r * 1.6, 0.0), look.pencil_step, GreasePencilMark.Ink.PLAN)
		elif String(e["state"]) == RaidLookMarks.PLACED:
			pen.stroke("tick_%s" % cs, [_tick(foot)], GreasePencilMark.Ink.PLAN, PencilSet.AUTO, 0.0, false, SEED_TICK + i)
		elif String(e["state"]) == RaidLookMarks.AWAY and String(e["site"]) != "":
			pen.word("site_%s" % cs, String(e["site"]), foot, look.pencil_step, GreasePencilMark.Ink.THREAT)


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
