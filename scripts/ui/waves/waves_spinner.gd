class_name WavesSpinner
extends Control
## The Shifting Waves wheel (GDD 2.1, 2.12): the tower and its 3 rings drawn from a WavesState, and nothing restating it
## as a grid. Display A units (cream HP pips, red hit chevrons, cyan barrier bracket, steel armor cap), landing arcs on the
## tower bezel with red diamonds for the HP that gets through, the Trigger path, Scorch marks, the Adjuster's orbit and
## lash, Brace and soak marks. A view: it reads the state it is given and emits what the mouse does (Signal Up); it never
## changes game state. All colors and sizes come from one WavesLookData.

## The mouse moved over `hit` ({kind, id, ring, sector}; kind &"none" when over nothing).
signal hovered(hit: Dictionary)
## A left click on `hit`.
signal clicked(hit: Dictionary)
## A right click (inspect) on `hit`.
signal inspected(hit: Dictionary)

const KIND_NONE := &"none"
const KIND_UNIT := &"unit"
const KIND_SLICE := &"slice"
## An empty cell of a wave ring: id = sector, ring = the ring.
const KIND_CELL := &"cell"
## MO3 drawing (px; layout, not motion): the target mark's line and how far outside the unit it runs; a killed unit's
## cross (arm as a share of the ring's depth, line, dark rim); a dying unit's fill alpha; the turn ghost's line and the
## arrow's gap outside the bezel and head; the run-HP hurt ring's line.
const MARK_W := 4.0
const MARK_OUTSET := 4.0
const KILL_X_SHARE := 0.42
const KILL_X_W := 6.0
const KILL_X_RIM := 4.0
const DYING_FILL := 0.55
const GHOST_W := 2.0
const ARROW_GAP := 8.0
const ARROW_HEAD := 8.0
const HURT_W := 6.0

var look: WavesLookData
var rules: WavesRules
## The state drawn (the real one, or the state after a previewed play).
var state: WavesState
## V1h B1: the real (un-previewed) state. The mouse and the target outlines read it: the previewed `state` has the target
## of a Trigger consumed (a kill) or moved (a Shove / Pull), so a click on the unit under the pointer found an empty ring.
var live_state: WavesState
## WavesForecast.unit_fates for `state`.
var fates: Dictionary = {}
## A previewed END TURN's `land` events, drawn as the strong landing arcs.
var landing_events: Array[Dictionary] = []
## V1k: next turn's `land` events under the chosen / hovered SET, drawn as an outer accent arc per landing sector.
var set_landing_events: Array[Dictionary] = []
## A previewed Trigger's log and where it was fired from: {ring, sector}.
var trigger_events: Array[Dictionary] = []
var trigger_source: Dictionary = {}
## Highlighted targets of the armed card: [{kind, id, ring}] (ring = -1 unless Twist).
var targets: Array[Dictionary] = []
## The focused target (Tab / hover), drawn stronger.
var focus_target: int = -1
## Slice indices marked to soak at END TURN.
var soak: PackedInt32Array = PackedInt32Array()
## V1b: slice indices the previewed play's END TURN would break (a red ghost cross over them).
var ghost_slices: PackedInt32Array = PackedInt32Array()
## Drawing a previewed state (tinted).
var preview_mode: bool = false

## MO1 (WavesMotion drives these; view only): the board a running motion draws instead of `state` (a copy the motion
## owns, stepped from the state before a play or END TURN to the one after it); null = draw `state`.
var motion_state: WavesState = null
## MO1: a flash over a unit (unit id -> alpha) or over a tower slice (slice index -> alpha).
var unit_flash: Dictionary = {}
var slice_flash: Dictionary = {}
## MO1: units sliding (unit id -> {from: Vector2(ring, sector), to: Vector2(ring, sector)}, fractional) at `slide_p` (0..1).
var slides: Dictionary = {}
var slide_p: float = 1.0
## MO1: a unit's sideways shake (unit id -> px).
var unit_shake: Dictionary = {}
## MO1: the tower's drawn turn and each ring's (ring -> sectors) on top of the state's.
var tower_turn: float = 0.0
var ring_turn: Dictionary = {}
## MO3 (PB-V2-005 M1-M4; WavesMotion drives these, view only): a unit marked as the next hit's target (unit id -> alpha)
## in `mark_color` (unit id -> Color); a unit just killed or spent, drawn where it was while it fades (unit id ->
## {r0, r1, a0, a1, color, x, a}: `x` crosses it out); a slice's guard (a Brace or a block: slice index -> alpha) drawn
## `guard_px` wide on the bezel; the tower drawn where it was before a turn (`tower_ghost` sectors off the drawn tower,
## alpha `ghost_alpha`, with an arrow to where each slice went); the red hurt ring round the tower (run HP hit, alpha);
## a unit's alpha while it fades in (the next wave entering).
var unit_mark: Dictionary = {}
var mark_color: Dictionary = {}
var dying: Dictionary = {}
var slice_guard: Dictionary = {}
var guard_px: float = 0.0
var tower_ghost: float = 0.0
var ghost_alpha: float = 0.0
var tower_hurt: float = 0.0
var unit_alpha: Dictionary = {}

var _hover: Dictionary = {"kind": KIND_NONE, "id": -1, "ring": -1, "sector": -1}
var _font: Font
var _mono: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(MotionSkip.CLICK_GROUP)  # I1: a click on the wheel is not eaten by a running subtitle
	if look == null:
		look = load(WavesLookData.CONFIG_PATH)
	_load_fonts()


## Gives the view its look and rules (call before the first state).
func setup(p_look: WavesLookData, p_rules: WavesRules) -> void:
	look = p_look
	rules = p_rules
	_load_fonts()
	queue_redraw()


## Shows `p_state` with its unit prints; overlays are cleared by `clear_overlays`.
func show_state(p_state: WavesState, p_fates: Dictionary, p_live: WavesState = null) -> void:
	state = p_state
	live_state = p_live
	fates = p_fates
	queue_redraw()


## Clears the previewed overlays (landing arcs of an END TURN, the Trigger path).
func clear_overlays() -> void:
	landing_events = []
	set_landing_events = []
	trigger_events = []
	trigger_source = {}
	ghost_slices = PackedInt32Array()
	preview_mode = false
	queue_redraw()


## MO1: drops every motion override (the board draws `state` again).
func clear_motion() -> void:
	motion_state = null
	unit_flash = {}
	slice_flash = {}
	slides = {}
	slide_p = 1.0
	unit_shake = {}
	tower_turn = 0.0
	ring_turn = {}
	unit_mark = {}
	mark_color = {}
	dying = {}
	slice_guard = {}
	tower_ghost = 0.0
	ghost_alpha = 0.0
	tower_hurt = 0.0
	unit_alpha = {}
	queue_redraw()


## MO1: true while a motion override is drawn.
func in_motion() -> bool:
	return motion_state != null


## The state drawn now (a running motion's board, else `state`).
func drawn() -> WavesState:
	return motion_state if motion_state != null else state


## MO1: the global point at the middle of unit `uid` as drawn now (the Adjuster on its orbit); Vector2.INF when it is
## not on the drawn board.
func unit_point(uid: int) -> Vector2:
	var st := drawn()
	if st == null or rules == null:
		return Vector2.INF
	if uid == st.adjuster.id:
		if not (st.has_adjuster and WavesGeometry.adj_alive(st)):
			return Vector2.INF
		var o := _orbit()
		return get_global_transform() * _pt((o.x + o.y) * 0.5, _ang(float(WavesGeometry.adj_sector(st)) + 0.5))
	for d in st.rings.size():
		var u := st.rings[d].find(uid)
		if u != null:
			var pl := _placement(d, u)
			var b := _band_f(pl.x)
			return get_global_transform() * _pt((b.x + b.y) * 0.5, _ang(pl.y + float(u.width) * 0.5))
	return Vector2.INF


## MO1: the global point at the middle of tower slice `i` as drawn now. MO3: `rim` = on its outer edge (the bezel).
func slice_point(i: int, rim: bool = false) -> Vector2:
	var st := drawn()
	var sec := float(WavesGeometry.sector_of(st, i, rules)) + tower_turn
	return get_global_transform() * _pt(look.tower_r + look.bezel_w if rim else look.tower_r * 0.5 + 6.0, _ang(sec + 0.5))


## MO1: the global point on the tower bezel at `sector` (where a landing or a gun's shot meets the rings).
func bezel_point(sector: int) -> Vector2:
	return get_global_transform() * _pt(look.tower_r + look.bezel_w, _ang(float(sector) + 0.5))


## MO1: the global point in the middle of ring `ring`'s cell at `sector`.
func cell_point(sector: int, ring: int) -> Vector2:
	var b := _band(ring)
	return get_global_transform() * _pt((b.x + b.y) * 0.5, _ang(float(sector) + 0.5))


## MO1: the global point on ring `ring` nearest the hand (its bottom).
func ring_point(ring: int) -> Vector2:
	var b := _band(ring)
	return get_global_transform() * (_center() + Vector2(0.0, (b.x + b.y) * 0.5))


## MO1: the tower's hub (global).
func hub_point() -> Vector2:
	return get_global_transform() * _center()


## MO3: where unit `uid` is drawn now as {r0, r1, a0, a1} (local radii and angles), for a `dying` entry; {} when it is
## not on the drawn board.
func unit_geom(uid: int) -> Dictionary:
	var st := drawn()
	if st == null or rules == null:
		return {}
	if uid == st.adjuster.id:
		if not (st.has_adjuster and WavesGeometry.adj_alive(st)):
			return {}
		var o := _orbit()
		var s := float(WavesGeometry.adj_sector(st))
		return {"r0": o.x, "r1": o.y, "a0": _ang(s) + look.unit_pad, "a1": _ang(s + 1.0) - look.unit_pad}
	for d in st.rings.size():
		var u := st.rings[d].find(uid)
		if u != null:
			var pl := _placement(d, u)
			var b := _band_f(pl.x)
			return {"r0": b.x + 2.0, "r1": b.y - 2.0, "a0": _ang(pl.y) + look.unit_pad, "a1": _ang(pl.y + float(u.width)) - look.unit_pad}
	return {}


## "shot dead" / "lands T+k for N" / "waits" for one unit_fates entry.
static func fate_text(f: Dictionary) -> String:
	if f.is_empty():
		return ""
	match int(f["fate"]):
		WavesForecast.Fate.SHOT_DEAD:
			return TranslationServer.translate("shot dead")
		WavesForecast.Fate.LANDS:
			var k := int(f["turns_ahead"])
			if k <= 0:
				return TranslationServer.translate("lands this turn for %d") % int(f["run_hp"])
			return TranslationServer.translate("lands T+%d for %d") % [k, int(f["run_hp"])]
	return TranslationServer.translate("waits")


## The sector (0-based, clockwise from the top) under a local point and its distance from the center.
func sector_at(p: Vector2) -> int:
	var v := p - _center()
	var a := fposmod(atan2(v.y, v.x) + PI * 0.5, TAU)
	return int(floor(a / TAU * float(_n()))) % _n()


## What is under a local point.
func hit_test(p: Vector2) -> Dictionary:
	var out := {"kind": KIND_NONE, "id": -1, "ring": -1, "sector": -1}
	var st := _ref()
	if st == null or rules == null:
		return out
	var r := (p - _center()).length()
	var s := sector_at(p)
	out["sector"] = s
	if r <= look.tower_r:
		out["kind"] = KIND_SLICE
		out["id"] = WavesGeometry.slice_at(st, s, rules)
		return out
	for d in st.rings.size():
		var b := _band(d)
		if r >= b.x and r <= b.y:
			out["ring"] = d
			for u in st.rings[d].units:
				if WavesGeometry.covers_sector(u, s, rules):
					out["kind"] = KIND_UNIT
					out["id"] = u.id
					return out
			out["kind"] = KIND_CELL
			out["id"] = s
			return out
	var ob := _orbit()
	if st.has_adjuster and WavesGeometry.adj_alive(st) and r >= ob.x and r <= ob.y \
			and s == WavesGeometry.adj_sector(st):
		out["kind"] = KIND_UNIT
		out["id"] = st.adjuster.id
	return out


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := hit_test(event.position)
		if h["kind"] != _hover["kind"] or h["id"] != _hover["id"] or h["ring"] != _hover["ring"]:
			_hover = h
			hovered.emit(h)
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		var h2 := hit_test(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit(h2)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			inspected.emit(h2)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = {"kind": KIND_NONE, "id": -1, "ring": -1, "sector": -1}
		hovered.emit(_hover)
		queue_redraw()


# ---- geometry helpers ---------------------------------------------------------------------------------------------

## The state the mouse and the target outlines read: the real one when the view draws a preview.
func _ref() -> WavesState:
	return live_state if live_state != null else state


func _n() -> int:
	return rules.config.sectors


func _center() -> Vector2:
	return size * 0.5


func _ang(sector_f: float) -> float:
	return -PI * 0.5 + sector_f * TAU / float(_n())


## Inner and outer radius of wave ring `d`.
func _band(d: int) -> Vector2:
	var inner := look.tower_r + look.ring_gap + float(d) * (look.ring_w + look.ring_gap)
	return Vector2(inner, inner + look.ring_w)


## MO1: `_band` at a fractional depth (a unit sliding between rings; the ring past the last is where a wave enters from).
func _band_f(df: float) -> Vector2:
	var inner := look.tower_r + look.ring_gap + df * (look.ring_w + look.ring_gap)
	return Vector2(inner, inner + look.ring_w)


## MO1: where unit `u` on ring `d` is drawn now, Vector2(ring, sector) and fractional: sliding (`slides` at `slide_p`), or
## its cell turned by its ring's drawn turn.
func _placement(d: int, u: WavesUnitState) -> Vector2:
	if slides.has(u.id):
		var s: Dictionary = slides[u.id]
		return (s["from"] as Vector2).lerp(s["to"] as Vector2, slide_p)
	return Vector2(float(d), float(u.sector) + float(ring_turn.get(d, 0.0)))


## The Adjuster's orbit band, outside the last ring.
func _orbit() -> Vector2:
	var outer := _band(rules.config.rings - 1).y
	return Vector2(outer + look.ring_gap + 4.0, outer + look.ring_gap + 4.0 + look.ring_w * 0.5)


func _pt(r: float, a: float) -> Vector2:
	return _center() + Vector2(cos(a), sin(a)) * r


func _arc_poly(r0: float, r1: float, a0: float, a1: float) -> PackedVector2Array:
	var steps := maxi(2, int(ceil(absf(a1 - a0) / TAU * float(_n()) * float(look.arc_steps))))
	var pts := PackedVector2Array()
	for i in steps + 1:
		pts.append(_pt(r1, lerpf(a0, a1, float(i) / float(steps))))
	for i in steps + 1:
		pts.append(_pt(r0, lerpf(a1, a0, float(i) / float(steps))))
	return pts


func _arc_line(r: float, a0: float, a1: float, col: Color, w: float) -> void:
	var steps := maxi(2, int(ceil(absf(a1 - a0) / TAU * float(_n()) * float(look.arc_steps))))
	var pts := PackedVector2Array()
	for i in steps + 1:
		pts.append(_pt(r, lerpf(a0, a1, float(i) / float(steps))))
	draw_polyline(pts, col, w, true)


func _outline(pts: PackedVector2Array, col: Color, w: float) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, col, w, true)


func _load_fonts() -> void:
	if look == null:
		return
	_font = load(look.font_path) as Font
	_mono = load(look.font_mono_path) as Font
	if _font == null:
		_font = ThemeDB.fallback_font
	if _mono == null:
		_mono = _font


func _text(pos: Vector2, s: String, col: Color, fs: int, centered: bool = true) -> void:
	var w := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := pos - Vector2(w * 0.5 if centered else 0.0, -float(fs) * 0.35)
	draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


# ---- drawing --------------------------------------------------------------------------------------------------------

func _draw() -> void:
	if state == null or rules == null or look == null:
		return
	if _font == null:
		_load_fonts()
	# MO1: a running motion draws its own board (and no prints: they are the result's, read once it lands).
	var real := state
	var real_fates := fates
	if motion_state != null:
		state = motion_state
		fates = {}
	_draw_rings()
	_draw_ward_column()
	_draw_scorch()
	for d in range(state.rings.size() - 1, -1, -1):
		for u in state.rings[d].units:
			_draw_unit(d, u)
	_draw_dying()
	_draw_orbit()
	_draw_tower()
	_draw_tower_ghost()
	if tower_hurt > 0.0:
		draw_arc(_center(), look.tower_r + look.bezel_w * 0.5, 0.0, TAU, look.arc_steps * _n(), Color(look.bad, tower_hurt), HURT_W, true)
	if motion_state == null:
		_draw_landings()
		_draw_trigger_path()
	state = real
	fates = real_fates
	_draw_targets()
	_draw_hover()


func _draw_rings() -> void:
	var n := _n()
	for d in state.rings.size():
		var b := _band(d)
		var col := look.ring_fill
		if preview_mode:
			col = col.lerp(look.preview_tint, 0.5)
		draw_colored_polygon(_arc_poly(b.x, b.y, _ang(0.0), _ang(float(n)) - 0.0001), col)
		for s in n:
			draw_line(_pt(b.x, _ang(float(s))), _pt(b.y, _ang(float(s))), look.sector_line, 1.0)
		_arc_line(b.y, _ang(0.0), _ang(float(n)), look.ring_line, 1.5)
		_arc_line(b.x, _ang(0.0), _ang(float(n)), look.ring_line, 1.0)


func _draw_ward_column() -> void:
	if not (state.has_adjuster and WavesGeometry.adj_alive(state)) or rules.config.ward <= 0:
		return
	var s := WavesGeometry.adj_sector(state)
	var out := _orbit().y
	draw_colored_polygon(_arc_poly(look.tower_r, out, _ang(float(s)), _ang(float(s + 1))),
		Color(look.adjuster_edge, 0.12))


func _draw_scorch() -> void:
	var outer := _band(rules.config.rings - 1).y
	for s in _n():
		var c := state.scorch[s]
		if c <= 0:
			continue
		for k in c:
			_arc_line(outer - 3.0 - 4.0 * float(k), _ang(float(s)) + 0.04, _ang(float(s + 1)) - 0.04, look.scorch, 3.0)
		_text(_pt(outer - 22.0, _ang(float(s) + 0.5)), "^", look.scorch, look.font_small)


func _unit_colors(u: WavesUnitState) -> Array[Color]:
	if u.kind == WavesRules.ADJUSTER_KIND:
		return [look.adjuster_fill, look.adjuster_edge]
	return [look.unit_fill, look.unit_edge]


func _draw_unit(d: int, u: WavesUnitState) -> void:
	var pl := _placement(d, u)
	var b := _band_f(pl.x)
	var a0 := _ang(pl.y) + look.unit_pad
	var a1 := _ang(pl.y + float(u.width)) - look.unit_pad
	draw_set_transform(Vector2(float(unit_shake.get(u.id, 0.0)), 0.0))
	var poly := _arc_poly(b.x + 2.0, b.y - 2.0, a0, a1)
	var cols := _unit_colors(u)
	var fill := cols[0]
	var edge := cols[1]
	if WavesGeometry.warded(state, u, rules):
		edge = edge.lerp(look.barrier, 0.4)
	if unit_alpha.has(u.id):  # MO3: fading in (the next wave entering): its shape only until it is in
		var ua := float(unit_alpha[u.id])
		draw_colored_polygon(poly, Color(fill, fill.a * ua))
		_outline(poly, Color(edge, edge.a * ua), 1.5)
		draw_set_transform(Vector2.ZERO)
		return
	draw_colored_polygon(poly, fill)
	_outline(poly, edge, 1.5)
	_draw_pips(u, b, a0, a1)
	_draw_chevrons(u, b, pl.y)
	var df := WavesDamage.defense(state, u, rules)
	if df == WavesUnitData.Defense.ARMOR:
		_arc_line(b.y - 2.5, a0 + 0.01, a1 - 0.01, look.armor, 5.0)
	if u.barrier > 0 or u.barrier_max > 0:
		_draw_barrier(u, b, a0, a1)
	var f: Dictionary = fates.get(u.id, {})
	if not f.is_empty() and int(f["fate"]) == WavesForecast.Fate.SHOT_DEAD:
		var c := _pt((b.x + b.y) * 0.5, (a0 + a1) * 0.5)
		draw_line(c + Vector2(-9, -9), c + Vector2(9, 9), look.good, 3.0)
		draw_line(c + Vector2(-9, 9), c + Vector2(9, -9), look.good, 3.0)
	if WavesGeometry.warded(state, u, rules):
		_text(_pt(b.y - 8.0, (a0 + a1) * 0.5), "W", look.barrier, look.font_small)
	if unit_flash.has(u.id):
		draw_colored_polygon(poly, Color(look.hover, float(unit_flash[u.id])))
	if unit_mark.has(u.id):
		_draw_mark(b.x + 2.0, b.y - 2.0, a0, a1, u.id)
	draw_set_transform(Vector2.ZERO)


## MO3: the target mark, an outline outside the unit's shape (thick, in its `mark_color`).
func _draw_mark(r0: float, r1: float, a0: float, a1: float, uid: int) -> void:
	var col: Color = mark_color.get(uid, look.accent)
	var pad := MARK_OUTSET / maxf(r1, 1.0)
	_outline(_arc_poly(r0 - MARK_OUTSET, r1 + MARK_OUTSET, a0 - pad, a1 + pad), Color(col, col.a * float(unit_mark[uid])), MARK_W)


## MO3: units killed or spent, where they were, fading: a killed one red and crossed out.
func _draw_dying() -> void:
	var ids := dying.keys()
	IdSort.sort_ids(ids)
	for uid in ids:
		var g: Dictionary = dying[uid]
		var a := float(g["a"])
		var col: Color = g["color"]
		var r0 := float(g["r0"])
		var r1 := float(g["r1"])
		var a0 := float(g["a0"])
		var a1 := float(g["a1"])
		var poly := _arc_poly(r0, r1, a0, a1)
		draw_colored_polygon(poly, Color(col, DYING_FILL * a))
		_outline(poly, Color(col, a), MARK_W * 0.5)
		if not bool(g["x"]):
			continue
		var c := _pt((r0 + r1) * 0.5, (a0 + a1) * 0.5)
		var arm := (r1 - r0) * KILL_X_SHARE
		for dir in [Vector2(1, 1), Vector2(1, -1)]:
			draw_line(c - dir * arm, c + dir * arm, Color(look.bg, a), KILL_X_W + KILL_X_RIM, true)
			draw_line(c - dir * arm, c + dir * arm, Color(look.bad, a), KILL_X_W, true)


## MO3: the tower where it stood before a Nudge / Spin (outlines and names), an arrow from each slice's old place to its
## new one.
func _draw_tower_ghost() -> void:
	if ghost_alpha <= 0.0:
		return
	var col := Color(look.hover, look.hover.a * ghost_alpha)
	var r_arrow := look.tower_r + look.bezel_w + ARROW_GAP
	for i in state.tower.size():
		var sec := float(WavesGeometry.sector_of(state, i, rules))
		var g0 := sec + tower_ghost
		var poly := _arc_poly(14.0, look.tower_r - 2.0, _ang(g0) + 0.03, _ang(g0 + 1.0) - 0.03)
		_outline(poly, col, GHOST_W)
		_text(_pt(look.tower_r * 0.5 + 6.0, _ang(g0 + 0.5)), String(state.tower[i].kind).left(4).to_upper(), col, look.font_small)
		var from := _ang(g0 + 0.5)
		var to := _ang(sec + 0.5)
		if absf(to - from) < 0.001:
			continue
		_arc_line(r_arrow, from, to, Color(look.accent, ghost_alpha), GHOST_W * 1.5)
		var tip := _pt(r_arrow, to)
		var tangent := Vector2(-sin(to), cos(to)) * signf(to - from)
		var normal := Vector2(cos(to), sin(to))
		draw_colored_polygon(PackedVector2Array([tip + tangent * ARROW_HEAD, tip - tangent * ARROW_HEAD * 0.4 + normal * ARROW_HEAD * 0.7,
			tip - tangent * ARROW_HEAD * 0.4 - normal * ARROW_HEAD * 0.7]), Color(look.accent, ghost_alpha))


func _draw_pips(u: WavesUnitState, b: Vector2, a0: float, a1: float) -> void:
	var n := maxi(u.max_hp, 1)
	var r := b.x + look.ring_w * 0.5
	for i in n:
		var a := lerpf(a0, a1, (float(i) + 0.5) / float(n))
		var p := _pt(r, a)
		if i < u.hp:
			draw_circle(p, look.pip_r, look.pip_full)
		else:
			draw_arc(p, look.pip_r, 0.0, TAU, 10, look.pip_empty, 1.0)


func _draw_chevrons(u: WavesUnitState, b: Vector2, sector_f: float) -> void:
	var hit := WavesDamage.unit_hit(u, rules)
	if hit <= 0:
		return
	var r := b.x + 8.0
	for s in range(u.width):
		var mid := _ang(sector_f + float(s) + 0.5)
		for k in hit:
			var a := mid + (float(k) - float(hit - 1) * 0.5) * 0.085
			var p := _pt(r, a)
			var inward := (_center() - p).normalized()
			var tan := Vector2(-inward.y, inward.x)
			var sz := look.chevron_size
			draw_polyline(PackedVector2Array([p - tan * sz - inward * sz * -0.6, p + inward * sz * 0.6,
				p + tan * sz - inward * sz * -0.6]), look.chevron, 2.0, true)


func _draw_barrier(u: WavesUnitState, b: Vector2, a0: float, a1: float) -> void:
	var n := maxi(u.barrier_max, 1)
	var r := b.y - 8.0
	for i in n:
		var s0 := lerpf(a0, a1, float(i) / float(n)) + 0.01
		var s1 := lerpf(a0, a1, float(i + 1) / float(n)) - 0.01
		var col := look.barrier if i < u.barrier else Color(look.barrier, 0.2)
		_arc_line(r, s0, s1, col, 3.0)


## The Adjuster: its own orbit outside the rings; bright and with a pointer to the tower when in range.
func _draw_orbit() -> void:
	if not state.has_adjuster:
		return
	var o := _orbit()
	var a0 := _ang(float(WavesGeometry.adj_sector(state))) + look.unit_pad
	var a1 := _ang(float(WavesGeometry.adj_sector(state) + 1)) - look.unit_pad
	var alive := WavesGeometry.adj_alive(state)
	if not alive:
		return
	var in_range := WavesGeometry.adj_in_range(state, rules)
	var poly := _arc_poly(o.x, o.y, a0, a1)
	var fill := look.adjuster_fill
	var edge := look.adjuster_edge
	if not in_range:
		fill = Color(fill, 0.55)
		edge = Color(edge, 0.5)
	draw_colored_polygon(poly, fill)
	_outline(poly, edge, 2.0)
	if unit_flash.has(state.adjuster.id):
		draw_colored_polygon(poly, Color(look.hover, float(unit_flash[state.adjuster.id])))
	if unit_mark.has(state.adjuster.id):
		_draw_mark(o.x, o.y, a0, a1, state.adjuster.id)
	var adj := state.adjuster
	var n := maxi(adj.max_hp, 1)
	for i in n:
		var p := _pt((o.x + o.y) * 0.5, lerpf(a0, a1, (float(i) + 0.5) / float(n)))
		if i < adj.hp:
			draw_circle(p, 2.6, look.pip_full)
		else:
			draw_arc(p, 2.6, 0.0, TAU, 8, look.pip_empty, 1.0)
	var df := WavesDamage.defense(state, adj, rules)
	if df == WavesUnitData.Defense.ARMOR:
		_arc_line(o.y - 2.0, a0 + 0.01, a1 - 0.01, look.armor, 4.0)
	var mid := (a0 + a1) * 0.5
	_text(_pt(o.y + 12.0, mid), tr("ADJ") if in_range else tr("ADJ (out of range)"), edge, look.font_small)
	if in_range:
		draw_line(_pt(o.x, mid), _pt(look.tower_r, mid), Color(edge, 0.5), 1.0)
	if WavesGeometry.adj_lashes(state, rules):
		var lash := WavesDamage.hit_value(state, adj, rules)
		draw_line(_pt(o.x, mid), _pt(look.tower_r + 2.0, mid), look.chevron, 4.0)
		_text(_pt(look.tower_r + 26.0, mid), "%s %d" % [tr("LASH"), lash], look.chevron, look.font_small)


func _slice_color(sl: WavesSliceState) -> Color:
	var data := rules.slice(sl.kind)
	if sl.hp <= 0:
		return look.slice_broken
	if data == null:
		return look.panel_edge
	match data.role:
		WavesSliceData.Role.SHIELD:
			return look.slice_shield
		WavesSliceData.Role.REPAIR:
			return look.slice_repair
	return look.slice_burst if data.shots > 1 else look.slice_turret


func _draw_tower() -> void:
	var n := _n()
	for i in state.tower.size():
		var sl := state.tower[i]
		var sec := float(WavesGeometry.sector_of(state, i, rules)) + tower_turn  # MO1: the drawn turn of a Nudge / Spin
		var a0 := _ang(sec) + 0.03
		var a1 := _ang(sec + 1.0) - 0.03
		var poly := _arc_poly(14.0, look.tower_r - 2.0, a0, a1)
		var col := _slice_color(sl)
		draw_colored_polygon(poly, Color(col, 0.45 if sl.hp > 0 else 0.8))
		if slice_flash.has(i):
			draw_colored_polygon(poly, Color(look.hover, float(slice_flash[i])))
		var edge := col
		if soak.has(i):
			edge = look.soak_mark
		_outline(poly, edge, 3.0 if soak.has(i) else 1.5)
		var mid := (a0 + a1) * 0.5
		var label := String(sl.kind).left(4).to_upper()
		_text(_pt(look.tower_r * 0.5 + 6.0, mid), label, look.text, look.font_small)
		# HP: one pip per max HP near the rim.
		for k in sl.max_hp:
			var pa := mid + (float(k) - float(sl.max_hp - 1) * 0.5) * 0.14
			var pp := _pt(look.tower_r - 12.0, pa)
			if k < sl.hp:
				draw_circle(pp, 3.4, look.pip_full)
			else:
				draw_arc(pp, 3.4, 0.0, TAU, 8, look.pip_empty, 1.0)
		if sl.glitched:
			_text(_pt(look.tower_r * 0.5 - 8.0, mid), "!", look.accent, look.font_normal)
		if i < state.brace.size() and state.brace[i] == 1:
			_arc_line(look.tower_r + 1.0, a0, a1, look.hover, 4.0)
		if slice_guard.has(i):  # MO3: a Brace laid or a landing blocked, held on the slice it covers
			var ga := float(slice_guard[i])
			_arc_line(look.tower_r + guard_px * 0.5, a0, a1, Color(look.barrier, ga), guard_px)
			_outline(poly, Color(look.barrier, ga), MARK_W)
		if soak.has(i):
			_text(_pt(look.tower_r * 0.5 + 22.0, mid), "S", look.soak_mark, look.font_small)
		if ghost_slices.has(i):
			draw_colored_polygon(poly, Color(look.bad, 0.35))
			_outline(poly, look.bad, 3.0)
			_text(_pt(look.tower_r * 0.5 - 10.0, mid), "X", look.bad, look.font_normal)
	draw_arc(_center(), 14.0, 0.0, TAU, 16, look.ring_line, 1.5)
	_arc_line(look.tower_r + look.bezel_w, _ang(0.0), _ang(float(n)), Color(look.ring_line, 0.5), 1.0)


## Landing arcs on the bezel: an END TURN preview's land events (strong), else each unit's print (this turn strong,
## later turns faint), with red diamonds for the HP that gets through.
func _draw_landings() -> void:
	var r0 := look.tower_r + look.bezel_w + 2.0
	for e in set_landing_events:
		_land_arc(int(e["sector"]), 1, int(e["to_hp"]), r0 + 14.0, 0.8)
	if not landing_events.is_empty():
		for e in landing_events:
			_land_arc(int(e["sector"]), 1, int(e["to_hp"]), r0, 1.0)
		return
	for uid in fates:
		var f: Dictionary = fates[uid]
		if int(f["fate"]) != WavesForecast.Fate.LANDS:
			continue
		var k := int(f["turns_ahead"])
		for h in f["hits"]:
			_land_arc(int(h["sector"]), 1, int(h["to_hp"]), r0 + 5.0 * float(k), 1.0 if k == 0 else 0.35)


func _land_arc(sector: int, width: int, through: int, r: float, alpha: float) -> void:
	var a0 := _ang(float(sector)) + 0.04
	var a1 := _ang(float(sector + width)) - 0.04
	_arc_line(r, a0, a1, Color(look.land_arc, look.land_arc.a * alpha), look.bezel_w)
	for k in through:
		var a := lerpf(a0, a1, 0.5) + (float(k) - float(through - 1) * 0.5) * 0.11
		var c := _pt(r + 9.0, a)
		var q := look.diamond_r
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -q), c + Vector2(q, 0), c + Vector2(0, q),
			c + Vector2(-q, 0)]), Color(look.land_arc, alpha))


func _draw_trigger_path() -> void:
	if trigger_events.is_empty() or trigger_source.is_empty():
		return
	var src_ring := int(trigger_source["ring"])
	var src_r := (_band(src_ring).x + _band(src_ring).y) * 0.5
	for e in trigger_events:
		if e["type"] != "trigger_unit" and e["type"] != "trigger_tower":
			continue
		var a := _ang(float(int(e["sector"])) + 0.5)
		var end_r := look.tower_r
		if e["type"] == "trigger_unit":
			var b := _band(int(e["ring"]))
			end_r = (b.x + b.y) * 0.5
		draw_line(_pt(src_r, a), _pt(end_r, a), look.trigger_path, 3.0)
		var head := _pt(end_r, a)
		var inward := (_center() - head).normalized()
		var tan := Vector2(-inward.y, inward.x)
		draw_colored_polygon(PackedVector2Array([head + inward * 4.0, head - inward * 6.0 + tan * 6.0,
			head - inward * 6.0 - tan * 6.0]), look.trigger_path)
		if e["type"] == "trigger_tower":
			_land_arc(int(e["sector"]), 1, int(e.get("hit", 0)), look.tower_r + look.bezel_w + 2.0, 1.0)


func _unit_poly(hit: Dictionary) -> PackedVector2Array:
	var st := _ref()
	var id := int(hit["id"])
	if id == st.adjuster.id and st.has_adjuster:
		var o := _orbit()
		var s := WavesGeometry.adj_sector(st)
		return _arc_poly(o.x, o.y, _ang(float(s)), _ang(float(s + 1)))
	for d in st.rings.size():
		var u := st.rings[d].find(id)
		if u != null:
			var b := _band(d)
			return _arc_poly(b.x, b.y, _ang(float(u.sector)), _ang(float(u.sector + u.width)))
	return PackedVector2Array()


func _target_poly(t: Dictionary) -> PackedVector2Array:
	match StringName(t["kind"]):
		KIND_UNIT:
			return _unit_poly(t)
		KIND_SLICE:
			var sec := WavesGeometry.sector_of(_ref(), int(t["id"]), rules)
			return _arc_poly(14.0, look.tower_r, _ang(float(sec)), _ang(float(sec + 1)))
		KIND_CELL:
			var s := int(t["id"])
			return _arc_poly(look.tower_r + look.ring_gap, _band(rules.config.rings - 1).y, _ang(float(s)), _ang(float(s + 1)))
		&"ring":
			var b := _band(int(t["ring"]))
			return _arc_poly(b.x, b.y, _ang(0.0), _ang(float(_n())) - 0.0001)
	return PackedVector2Array()


func _draw_targets() -> void:
	for i in targets.size():
		var poly := _target_poly(targets[i])
		if poly.size() < 3:
			continue
		var strong := i == focus_target
		_outline(poly, look.target if strong else Color(look.target, 0.45), 3.0 if strong else 1.5)


func _draw_hover() -> void:
	if _hover["kind"] == KIND_NONE or state == null:
		return
	var h := _hover
	var poly := _target_poly(h)
	if poly.size() >= 3 and h["kind"] != KIND_CELL:
		_outline(poly, look.hover, 2.0)
	if h["kind"] == KIND_UNIT:
		var f: Dictionary = fates.get(int(h["id"]), {})
		var txt := fate_text(f)
		if txt != "":
			var c := poly[poly.size() / 2] if poly.size() > 0 else _center()
			var w := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, look.font_normal).x
			var rect := Rect2(c + Vector2(-w * 0.5 - 4, -34), Vector2(w + 8, look.font_normal + 6))
			draw_rect(rect, Color(look.bg, 0.9))
			draw_rect(rect, look.panel_edge, false, 1.0)
			draw_string(_font, rect.position + Vector2(4, look.font_normal + 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1,
				look.font_normal, look.text)
