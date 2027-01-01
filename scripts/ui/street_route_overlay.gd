class_name StreetRouteOverlay
extends Control
## NA-23b: the street netrun's overlay on `RouteRig`: the grease-pencil links (PIPELINE_SPEC 9.2: walked lime, option orange, ahead
## white dashes, past grey), the room frames, the vinyl stickers (9.3: type by shape; the three D4 kinds have provisional shapes),
## the option number chips, the operative token, the hover tag, the red-pencil TARGET circle and word, and the TARGET edge arrow
## (9.5b: arrow at or below half visible, with the visible part of the circle). Draws what the rules say; changes no game state.
## Wax stays clear of stickers, chips and the UI rects it is given (`avoid`): a link run that would touch them is not drawn.

const ART_DIR := "res://assets/netrun/route/"
const ART_OF := {"router": "router", "terminal": "terminal", "mainframe": "shop", "server_rack": "rack",
	"rest": "rest", "workshop": "workshop", "cache": "cache"}
const WORD_TARGET := "TARGET"
const TARGET_SHARE := 1.75
const TARGET_SQUASH := 0.86
const TARGET_FONT := 40
## The TARGET's word and arrow lie over lit walls: their dark rim is so much wider.
const TARGET_RIM := 4.0
## How finely (px) a line is asked where something hides it.
const HIDE_STEP_PX := 4.0
## Share of the TARGET word's width kept free round it by the safe-frame test (its -0.12 rad tilt, the pencil wobble).
const TARGET_WORD_PAD := 0.15
## Places tried along the edge of the frame for an arrow that would lie on a room.
const ARROW_TRIES := 41
## A shut window is left for a place this near (tries), and not for an edge of it under so much of the word (share of its width).
const SHUT_TRIES := 21
const SHUT_EDGE := 0.15
## Kept free between the arrow and a room, px.
const ARROW_AIR := 8.0
## Kept free beside it for the word that says what it is (`RoomWords`), px.
const ARROW_WORD := 180.0
## A word that moves less than this is where it was (px): it only answers the pointer.
const SAID_MOVES := 6.0
const HEAD_PX := 20.0
const SHAFT_PX := 64.0
const WORD_BACK := 30.0
const ARROW_SEED := 352
const LOOP_SEED := 211
const SAMPLE_PX := 4.0
const CHIP_FONT := 14
const TAG_FONT := 14
const GLOW_ALPHA := 0.18
## A sign seen from so far off that it is hardly more than a dot, as a share of a sticker's radius.
const DOT_R := 0.5
const DIM_IDLE := 0.7
## A sign hangs on its window's edge: so far outside of it is its middle, in shares of its radius.
const HANG := 0.35
## What one can go to only later has a smaller sign.
const LATER := 0.84
## And while it is no choice its light is weaker.
const DIM_GONE := 0.62  ## of a room that is behind us or closed
const LATER_LIGHT := Palette.CLIP_METAL
## Where we are is large while the whole run is seen: the token, the way we came and the ring, times as large.
const HERE_LARGE := 1.3
const WALKED_LARGE := 1.0
const OPTION_LARGE := 1.7
## How far round the last room's window the pencil goes, in shares of it.
const LOOP_AIR := 1.32

## The rig that gives the projections, the run data and the state (`current`, `visited`, `options`).
var rig: RouteRig = null
var data: StreetRouteData = null
var state: Dictionary = {"current": "", "visited": [], "options": []}
## The hovered node ("" = none), the selected one, and the tags to show (id -> text).
var focus: String = ""
var selected: String = ""
var tags: Dictionary = {}
## True while the legend is hovered: the whole graph lights (D7).
var lit_all := false
## Only the rooms on offer, those walked and the last one have their stickers, the others are dots until something is pointed at (a whole climb in one picture).
var dots := false
## How far the whole run is in the picture (0 to 1): then the signs are larger.
var spread := 0.0
## What is written at the rooms (`RoomWords`), px: the arrow keeps clear of it.
var said: Array[Rect2] = []
## The usable area (px in this control): the frame minus the HUD, legend and ROUTE window; the pencil clips to it and the arrow
## stands on its border. `avoid` are the UI rects the wax must keep clear of.
var usable: Rect2 = Rect2()
var avoid: Array[Rect2] = []
## The branch the hover lights (ids), set by the view.
var branch: Array = []
## HQ-LADDER-UI (the Solace ladder): id -> overlay kind for rooms with their own sticker (rest, mini-boss), and the
## "<from>><to>" keys of the ACROSS bridge links. A bridge is the same grease pencil and wax state as an UP link, told apart
## by form only: one stroke that lifts into a raised arc over the gap between the towers and lands.
var kind_overrides: Dictionary = {}
var across_keys: Dictionary = {}
## False where these links run over a real bridge (`HelixRouteView`): they keep the way they have there.
var arched := true
## The bridge arc's lift at its middle, as a share of the link's drawn length (px follow the link, so it scales with the view).
const ACROSS_LIFT := 0.28
## The bridge stroke's density: one point per this many px of link length, never fewer than the minimum.
const ACROSS_STEP_PX := 6.0
const ACROSS_MIN_POINTS := 24

var _clip: Control = null
var _pencil: PencilSet = null
var _arrow_mark: GreasePencilMark = null
var _arrow_word: GreasePencilWord = null
## The arrow to a TARGET over the picture stands this near its edge (px), its word level beside it (0: as ever, the word behind its tail).
var arrow_beside := 0.0
## The pencil lines between the rooms are this share as thick as in a street.
var line_share := 1.0
## The same for the thin white lines of what comes later: thinner than a pixel they are not seen before a house full of light.
var ahead_share := 1.0
## The TARGET's word by its circle: its size, its tilt (rad).
var target_word := Vector2(TARGET_FONT, -0.12)
## That word stands to the left of its circle.
var target_left := false
## Whether a point of the World (a link's path) is hidden behind something, so that the line is not drawn there; none: never.
var behind := Callable()
## Gives what hangs before the paths, as outlines in px: a line goes on behind them. None: nothing does.
var covers := Callable()
## Gives the lit signs on the walls, as outlines in px: the arrow lies on none while there is another place.
var signs := Callable()
var _arrow_on := false
var _arrow_k := 0.0
var _share := 1.0
var _stick_px: Dictionary = {}  # id -> Vector2
var _chip_rects: Dictionary = {}
var _art: Dictionary = {}
var _dirty := true
## NA-25: the entry sequence's staging. While `intro` is on, links write on by layer (`reveal_s` seconds into the REVEAL of
## `reveal_total` s; < 0 = none yet) and the stickers, rings, numbers and the TARGET circle come in over `mark_s` seconds into
## MARK (< 0 = none yet). Off, the overlay draws the whole route.
var intro := false
var reveal_s := -1.0
var reveal_total := 0.0
var mark_s := -1.0
var _intro_index: Dictionary = {}
## The way out of a room: how far the links to the next rooms are written (0..1), and the scale of the next rooms' stickers and
## numbers (0 = not there yet). 1 / 1 outside a passage.
var next_k := 1.0
var next_pop := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clip = Control.new()
	_clip.name = "PencilClip"
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_pencil = PencilSet.under(_clip)
	_arrow_mark = GreasePencilMark.new()
	_arrow_mark.name = "Arrow"
	_arrow_mark.ink = GreasePencilMark.Ink.THREAT
	_arrow_mark.seed = ARROW_SEED
	_arrow_mark.auto_write = false
	_arrow_mark.rim = TARGET_RIM
	add_child(_arrow_mark)
	_arrow_word = GreasePencilWord.new()
	_arrow_word.name = "ArrowWord"
	_arrow_word.ink = GreasePencilMark.Ink.THREAT
	_arrow_word.auto_write = false
	_arrow_word.rim = TARGET_RIM
	add_child(_arrow_word)
	_arrow_mark.visible = false
	_arrow_word.visible = false
	_arrow_word.text = String(WORD_TARGET)


## The overlay follows `p_rig`'s camera.
func bind(p_rig: RouteRig, p_data: StreetRouteData) -> void:
	rig = p_rig
	data = p_data
	rig.pose_changed.connect(mark_dirty)


## Redraw next frame.
func mark_dirty() -> void:
	_dirty = true


func _cfg() -> StreetRouteConfigData:
	return StreetRouteConfigData.shipped()


## Screen scale: px at the 1080 reference per px here.
func k() -> float:
	return size.y / float(_cfg().stickers["ref_h"])


func _process(delta: float) -> void:
	if rig == null or data == null:
		return
	var want := 1.0 if _arrow_on else 0.0
	var fade := float(_cfg().target["fade_s"])
	if _instant():
		_arrow_k = want
	elif not is_equal_approx(_arrow_k, want):
		_arrow_k = move_toward(_arrow_k, want, delta / maxf(fade, 0.001))
		_dirty = true
	if _dirty:
		_dirty = false
		queue_redraw()
		_lay_target()


func _instant() -> bool:
	return DisplayServer.get_name() == "headless" or Settings.reduce_effects


# --- Geometry ---------------------------------------------------------------------------------

## The centre of room `id`'s sign: on the left edge of its window, at half its height.
func sticker_pos(id: String) -> Vector2:
	var c := rig.room_corners_px(id)
	if c.size() < 4:
		return Vector2(INF, INF)
	var idx := [0, 1, 2, 3]
	idx.sort_custom(func(a: int, b: int) -> bool: return c[a].x < c[b].x)
	var left := [c[idx[0]], c[idx[1]]]
	left.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	return (left[0] as Vector2).lerp(left[1], 0.5) - Vector2(sticker_radius() * HANG, 0.0)


## Rooms whose whole sign is one sticker laid over this overlay (`RoomWords`), and where it lies (px): nothing of them is drawn here, and no line runs there.
var worn: Dictionary[String, Rect2] = {}


## Takes over the stickers that lie on the windows now.
func wear(now: Dictionary[String, Rect2]) -> void:
	if now != worn:
		worn = now
		mark_dirty()


## The picture on room `id`'s sign.
func art_of_room(id: String) -> Texture2D:
	return _art_of(kind_name(id), false)


## The room that has no sign of its own: where we are stands the token. What we have been in and what is closed keeps its sign, dim.
func is_bare(id: String) -> bool:
	return not lit_all and id != focus and id == String(state["current"])


## The sticker's outer reach in px.
func sticker_radius() -> float:
	return float(_cfg().stickers["radius_px"]) * k() * lerpf(1.0, float(_cfg().world["overview_signs"]), spread)


## The node under pixel `p` (a sticker first, then a room's front), "" when none. Ties go to the lowest id.
func node_at(p: Vector2) -> String:
	var ids: Array = data.rooms().keys()
	IdSort.sort_ids(ids)
	var r := sticker_radius()
	for id: String in ids:
		if worn.has(id) and worn[id].has_point(p):
			return id
	for id: String in ids:
		var s := sticker_pos(id)
		if s.is_finite() and s.distance_to(p) <= r and not is_bare(id):
			return id
	for id: String in ids:
		var c := rig.room_outline_px(id)
		if c.size() >= 4 and Geometry2D.is_point_in_polygon(p, c):
			return id
	return ""


## The derive's front quad runs bottom, bottom, top, top around the room: already a ring.
static func _ordered(c: PackedVector2Array) -> PackedVector2Array:
	return PackedVector2Array([c[0], c[1], c[2], c[3]])


func _kind_of(id: String) -> String:
	return String(data.rooms()[id]["kind"])


func _elite(id: String) -> bool:
	for n: Dictionary in data.run_graph["nodes"]:
		if String(n["id"]) == id:
			return bool(n["elite"])
	return false


## The overlay kind of node `id` (CityMapOverlay.KIND_* for the four types, the D4 names otherwise).
func kind_name(id: String) -> String:
	if kind_overrides.has(id):
		return String(kind_overrides[id])
	match _kind_of(id):
		"router":
			return CityMapOverlay.KIND_ELITE if _elite(id) else CityMapOverlay.KIND_FIGHT
		"terminal":
			return CityMapOverlay.KIND_EVENT
		"mainframe":
			return CityMapOverlay.KIND_SHOP
		"server_rack":
			return CityMapOverlay.KIND_RACK
	return _kind_of(id)


func _node_state(id: String) -> String:
	return StreetRouteRules.node_state(data.run_graph, id, String(state["current"]), state["visited"], state["options"])


# --- Draw -------------------------------------------------------------------------------------

func _draw() -> void:
	if rig == null or data == null or rig.pose == null:
		return
	_stick_px.clear()
	_chip_rects.clear()
	var ids: Array = data.rooms().keys()
	IdSort.sort_ids(ids)
	var r := sticker_radius()
	var kk := k()
	_layout_stickers()
	var options: Array = state["options"]
	if not intro or EntryBeats.rings_on(mark_s) and mark_s >= 0.0:
		_draw_frames(ids, kk)
	_draw_links(kk, r)
	for id: String in ids:
		if not _stick_px.has(id) or worn.has(id) or is_bare(id):
			continue
		if not intro and (next_pop == 1.0 or not options.has(id)):
			_draw_sticker(id, _stick_px[id], r, kk)
			continue
		var sc := next_pop if not intro else EntryBeats.slap_scale(_intro_idx(id), mark_s) if mark_s >= 0.0 else 0.0
		if sc > 0.0:
			var at: Vector2 = _stick_px[id]
			draw_set_transform(at * (1.0 - sc), 0.0, Vector2(sc, sc))
			_draw_sticker(id, at, r, kk)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not intro and next_pop > 0.0 or intro and mark_s >= 0.0 and EntryBeats.numbers_on(mark_s):
		for i in options.size():
			var oid := String(options[i])
			if _chip_rects.has(oid) and not worn.has(oid):
				_draw_chip(_chip_rects[oid], i + 1, kk)
	if not intro or mark_s >= 0.0 and EntryBeats.numbers_on(mark_s):
		_draw_token(r, kk)
	if not intro:
		_draw_tags(kk, r)


## The sticker's place in the MARK's slap order: layer, then id (ties by id, never by dictionary order).
func _intro_idx(id: String) -> int:
	if _intro_index.is_empty():
		var ids: Array = data.rooms().keys()
		ids.sort_custom(func(a: String, b: String) -> bool:
			var la := StreetRouteRules.layer_of(data.run_graph, a)
			var lb := StreetRouteRules.layer_of(data.run_graph, b)
			return la < lb if la != lb else IdSort.less(a, b))
		for i in ids.size():
			_intro_index[String(ids[i])] = i
	return int(_intro_index.get(id, 0))


## The sticker centres and the option chip rects for the displayed pose.
func _layout_stickers() -> void:
	var ids: Array = data.rooms().keys()
	IdSort.sort_ids(ids)
	var r := sticker_radius()
	var kk := k()
	for id: String in ids:
		var s := sticker_pos(id)
		if s.is_finite():
			_stick_px[id] = s
	var options: Array = state["options"]
	for i in options.size():
		var oid := String(options[i])
		if _stick_px.has(oid):
			var c: Vector2 = _stick_px[oid]
			var cs := float(_cfg().stickers["chip_px"]) * kk
			_chip_rects[oid] = Rect2(Vector2(c.x - r - cs * 1.05, c.y - cs * 0.5), Vector2(cs, cs))


## True while room `id` is only a dot (`dots`).
func is_dot(id: String) -> bool:
	if not dots or lit_all or focus != "" or data.derive["edges"].all(func(e: Dictionary) -> bool: return e["a"] != id):
		return false
	return not _node_state(id) in [StreetRouteRules.STATE_WALKED, StreetRouteRules.STATE_NEXT] and id != String(state["current"])


## How much of its sticker room `id` has (0 to 1): over the whole run what lies behind us is the line alone.
func sticker_share(id: String) -> float:
	var behind := _node_state(id) in [StreetRouteRules.STATE_WALKED, StreetRouteRules.STATE_CUT] and id != String(state["current"])
	return 1.0 - spread if behind and not lit_all and id != focus else 1.0


func _dim_of(id: String) -> float:
	var st := _node_state(id)
	if lit_all or branch.has(id) or id == focus or st == StreetRouteRules.STATE_WALKED or st == StreetRouteRules.STATE_NEXT:
		return 1.0
	return DIM_IDLE


func _draw_frames(ids: Array, kk: float) -> void:
	var cur := String(state["current"])
	var options: Array = state["options"]
	for id: String in ids:
		var c := rig.room_outline_px(id)
		if c.size() < 4:
			continue
		var col: Color
		var w := 3.0 * kk
		if id == cur:
			col = RouteInk.RING_WALKED
			w *= lerpf(1.0, HERE_LARGE, spread)
		elif options.has(id):
			col = RouteInk.RING_AVAILABLE
			w = 4.0 * kk
		elif lit_all or branch.has(id):
			col = Color(RouteInk.RING_UNAVAILABLE, 0.8)
			w = 2.0 * kk
		else:
			continue
		var ring := c.duplicate()
		ring.append(ring[0])
		draw_polyline(ring, Color(RouteInk.KEYLINE, 0.6), w + 2.0 * kk, true)
		draw_polyline(ring, col, w, true)


func _link_style(st: String) -> Dictionary:
	return _cfg().links[st]


func _draw_links(kk: float, r: float) -> void:
	for row: Dictionary in _collect_links(kk, r):
		var style: Dictionary = row["style"]
		var col: Color = row["color"]
		var width: float = float(style["width"]) * kk * (ahead_share if row["state"] == StreetRouteRules.LINK_AHEAD else line_share) * lerpf(1.0, float({StreetRouteRules.LINK_WALKED: WALKED_LARGE, StreetRouteRules.LINK_OPTION: OPTION_LARGE}.get(row["state"], 1.0)), spread)
		for run: PackedVector2Array in row["runs"]:
			if float(style["glow"]) > 0.0:
				draw_polyline(run, Color(col, GLOW_ALPHA * col.a), width * 3.0, true)
			var dash: Array = style["dash"]
			if dash.is_empty():
				draw_polyline(run, col, width, true)
			else:
				_dashes(run, col, width, float(dash[0]) * kk, float(dash[1]) * kk)


## Every link as the overlay draws it: `{key, state, style, color, runs}` in drawing order (past, ahead, walked, option), the
## runs being the pencil that stays clear of the stickers, the number chips and the avoided UI rects.
func _collect_links(kk: float, r: float) -> Array:
	var out: Array = []
	var cur := String(state["current"])
	var wob := float(_cfg().links["wobble_px"]) * kk
	var pad := float(_cfg().links["clear_pad_px"]) * kk
	var blocks: Array[Rect2] = []
	for id: String in worn:
		blocks.append(worn[id])
	for id: String in _chip_rects:
		blocks.append((_chip_rects[id] as Rect2).grow(pad))
	var order := {StreetRouteRules.LINK_PAST: 0, StreetRouteRules.LINK_AHEAD: 1, StreetRouteRules.LINK_WALKED: 2, StreetRouteRules.LINK_OPTION: 3}
	var keyed: Array = []
	for e: Dictionary in (data.derive["edges"] as Array):
		var st := StreetRouteRules.link_state(data.run_graph, String(e["a"]), String(e["b"]), cur, state["visited"], state["options"])
		keyed.append([order[st], "%s>%s" % [e["a"], e["b"]], st, e])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else IdSort.less(a[1], b[1]))
	var before: Array = covers.call() if covers.is_valid() else []
	if covers.is_valid():
		for id: String in data.rooms():  # from window to window, never across one
			var window := rig.room_outline_px(id)
			if window.size() >= 4 and window[0].is_finite():
				before.append(window)
	for row: Array in keyed:
		var e: Dictionary = row[3]
		var st: String = row[2]
		var style := _link_style(st)
		var pts := PackedVector2Array()
		var ok := true
		for q: Array in e["path"]:
			var s := rig.to_screen(q)
			if not s.is_finite():
				ok = false
				break
			pts.append(s)
		if not ok or pts.size() < 2 or not (arched and across_keys.has(row[1])) and _out_of_sight(pts):
			continue
		var dim := 1.0
		if st == StreetRouteRules.LINK_AHEAD or st == StreetRouteRules.LINK_PAST:
			var lit := lit_all or (branch.has(String(e["a"])) and branch.has(String(e["b"])))
			dim = 1.0 if lit else DIM_IDLE
		var col := _color(style["color"], float(style["alpha"]) * dim)
		if not _fits(pts):
			if (not intro or reveal_s >= 0.0) and (st != StreetRouteRules.LINK_OPTION or next_k > 0.0):
				var runs: Array[PackedVector2Array] = []
				for piece in _in_sight(pts):
					if behind.is_valid():
						for part in _seen_parts(e["path"], PencilShapes.resample(piece, SAMPLE_PX), true):
							runs.append_array(_runs_clear(part, r + pad, blocks))
						continue
					runs.append_array(_runs_clear(_wobbled(PencilShapes.resample(piece, SAMPLE_PX), String(row[1]), wob), r + pad, blocks))
				out.append({"key": row[1], "state": st, "style": style, "color": col, "runs": runs})
			continue
		var rs := PencilShapes.resample(pts, SAMPLE_PX)
		if arched and across_keys.has(row[1]):
			rs = _arched(rs)
		if intro:
			var wk := EntryBeats.write_k(StreetRouteRules.layer_of(data.run_graph, String(e["b"])), int(data.run_graph["layers"]), reveal_total, reveal_s) 					if reveal_s >= 0.0 else 0.0
			if wk <= 0.0:
				continue
			rs = rs.slice(0, maxi(2, ceili(float(rs.size()) * wk)))
		elif next_k < 1.0 and st == StreetRouteRules.LINK_OPTION:
			if next_k <= 0.0:
				continue
			rs = rs.slice(0, maxi(2, ceili(float(rs.size()) * next_k)))
		if behind.is_valid():
			for part in _seen_parts(e["path"], rs):
				out.append({"key": row[1], "state": st, "style": style, "color": col, "runs": _runs_clear(part, r + pad, blocks)})
			continue
		for part in _uncovered(_wobbled(rs, String(row[1]), wob), before):
			out.append({"key": row[1], "state": st, "style": style, "color": col, "runs": _runs_clear(part, r + pad, blocks)})
	return out


## `pts` as a hand draws them: each a little off, by up to `wob` px.
static func _wobbled(pts: PackedVector2Array, key: String, wob: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size():
		var j := _wobble(key, i) * wob
		out.append(pts[i] + Vector2(j, -j * 0.6))
	return out


## So many times the screen's diagonal a link may be long before only what is in sight of it is drawn: the camera goes through a front into a room, and
## what it passes has points a million px away, which nobody can draw step by step in one frame.
const LONGEST := 4.0
## What counts as in sight (px round the screen).
const ROUND := 200.0


func _fits(pts: PackedVector2Array) -> bool:
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	return total <= size.length() * LONGEST or size == Vector2.ZERO


## Nothing of the link `pts` can be in the picture, however thick it is drawn: on the way into a room most links run far past the screen.
func _out_of_sight(pts: PackedVector2Array) -> bool:
	return size != Vector2.ZERO and not _box_of(pts).intersects(Rect2(Vector2.ZERO, size).grow(ROUND))


func _in_sight(pts: PackedVector2Array) -> Array[PackedVector2Array]:
	var box := Rect2(Vector2.ZERO, size).grow(ROUND)
	return Geometry2D.intersect_polyline_with_polygon(pts, PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]))


## `pts` as a bridge arc: the chord between the link's two ends (the street path's own bends are dropped), sampled densely (one point per ACROSS_STEP_PX, at least
## ACROSS_MIN_POINTS) and lifted by a half sine to the chord's upward side, so it leaves the first room, peaks over the gap
## and lands on the second as one smooth curve with no visible corners.
static func _arched(pts: PackedVector2Array) -> PackedVector2Array:
	var n0 := pts.size()
	if n0 < 2:
		return pts
	var from := pts[0]
	var chord := pts[n0 - 1] - from
	var total := chord.length()
	if total <= 0.0:
		return pts
	var norm := Vector2(chord.y, -chord.x) / total
	if norm.y > 0.0 or (is_zero_approx(norm.y) and norm.x > 0.0):
		norm = -norm
	var lift := total * ACROSS_LIFT
	var n := maxi(ACROSS_MIN_POINTS, ceili(total / ACROSS_STEP_PX) + 1)
	var out := PackedVector2Array()
	for i in n:
		var t := float(i) / float(n - 1)
		out.append(from + chord * t + norm * lift * sin(PI * t))
	return out


## The parts of the line `pts` (px) that lie in none of the outlines `before`.
static func _uncovered(pts: PackedVector2Array, before: Array) -> Array[PackedVector2Array]:
	if before.is_empty():
		return [pts]
	var out: Array[PackedVector2Array] = []
	var parts: Array[PackedVector2Array] = [pts]
	var reach := _box_of(pts)
	for area: PackedVector2Array in before:
		if not reach.intersects(_box_of(area)):
			continue
		out = []
		for part in parts:
			if part.size() > 1:
				out.append_array(Geometry2D.clip_polyline_with_polygon(part, area))
		parts = out
	return parts


static func _box_of(pts: PackedVector2Array) -> Rect2:
	var out := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		out = out.expand(p)
	return out.grow(1.0)


## The points (px) in sight where the World hides the straight way from `a` to `b`: halved until the steps are short, what is out of sight left out at once.
func _dark_in_sight(a: Vector3, b: Vector3, dark: PackedVector2Array) -> void:
	var box := Rect2(Vector2.ZERO, size).grow(ROUND)
	var parts: Array[Array] = [[a, b, rig.to_screen([a.x, a.y, a.z]), rig.to_screen([b.x, b.y, b.z])]]
	while not parts.is_empty():
		var q: Array = parts.pop_back()
		var from: Vector2 = q[2]
		var to: Vector2 = q[3]
		if not box.intersects(Rect2(from, Vector2.ZERO).expand(to), true):
			continue
		var mid: Vector3 = (q[0] as Vector3).lerp(q[1], 0.5)
		var at := rig.to_screen([mid.x, mid.y, mid.z])
		if from.distance_to(to) > HIDE_STEP_PX and mid != q[0] and mid != q[1]:
			parts.append([q[0], mid, from, at])
			parts.append([mid, q[1], at, to])
		elif behind.call(mid):
			dark.append(at)


## The parts of the line `pts` (px) that nothing of the World hides (`behind`), `path` being its points there. `far`: it goes far out of sight.
func _seen_parts(path: Array, pts: PackedVector2Array, far: bool = false) -> Array[PackedVector2Array]:
	var dark := PackedVector2Array()
	for i in path.size() - 1:
		var a := Vector3(path[i][0], path[i][1], path[i][2])
		var b := Vector3(path[i + 1][0], path[i + 1][1], path[i + 1][2])
		if far:
			_dark_in_sight(a, b, dark)
			continue
		var n := maxi(1, ceili(rig.to_screen(path[i]).distance_to(rig.to_screen(path[i + 1])) / HIDE_STEP_PX))
		for j in n + 1:
			var p := a.lerp(b, float(j) / n)
			if behind.call(p):
				dark.append(rig.to_screen([p.x, p.y, p.z]))
	var out: Array[PackedVector2Array] = [PackedVector2Array()]
	for p in pts:
		var off := false
		for q in dark:
			if q.distance_squared_to(p) < HIDE_STEP_PX * HIDE_STEP_PX:
				off = true
				break
		if not off:
			out[-1].append(p)
		elif not out[-1].is_empty():
			out.append(PackedVector2Array())
	return out.filter(func(run: PackedVector2Array) -> bool: return run.size() > 1)


## The link pencil as it is drawn now: each link's runs of points (px in this control). The wax-clear test reads them.
func link_runs() -> Array:
	var out: Array = []
	if rig == null or rig.pose == null:
		return out
	_stick_px.clear()
	_chip_rects.clear()
	_layout_stickers()
	for row: Dictionary in _collect_links(k(), sticker_radius()):
		for run: PackedVector2Array in row["runs"]:
			out.append(run)
	return out


static func _wobble(key: String, i: int) -> float:
	return float(hash([key, i]) % 2001) / 1000.0 - 1.0


static func _color(rgb: Array, alpha: float) -> Color:
	return Color(float(rgb[0]), float(rgb[1]), float(rgb[2]), alpha)


## The runs of `pts` that stay `reach` px off every sticker centre and out of every `blocks` rect and every avoided UI rect.
func _runs_clear(pts: PackedVector2Array, reach: float, blocks: Array[Rect2]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if pts.size() < 2:
		return out
	# only what stands by the line can be in its way
	var box := _box_of(pts)
	var round_it := box.grow(reach)
	var near: Array[Vector2] = []
	for id: String in _stick_px:
		if not worn.has(id) and round_it.has_point(_stick_px[id]):
			near.append(_stick_px[id])
	var rects: Array[Rect2] = []
	for b in blocks:
		if b.intersects(box):
			rects.append(b)
	for u: Rect2 in avoid:
		if u.intersects(box):
			rects.append(u)
	if near.is_empty() and rects.is_empty():
		out.append(pts)
		return out
	var cur := PackedVector2Array()
	for p in pts:
		var bad := false
		for q in near:
			if q.distance_to(p) < reach:
				bad = true
				break
		if not bad:
			for b in rects:
				if b.has_point(p):
					bad = true
					break
		if bad:
			if cur.size() >= 2:
				out.append(cur)
			cur = PackedVector2Array()
		else:
			cur.append(p)
	if cur.size() >= 2:
		out.append(cur)
	return out


func _dashes(pts: PackedVector2Array, col: Color, width: float, on: float, off: float) -> void:
	var carry := 0.0
	for q in pts.size() - 1:
		var a := pts[q]
		var b := pts[q + 1]
		var length := a.distance_to(b)
		if length <= 0.0:
			continue
		var dir := (b - a) / length
		var t := carry
		while t < length:
			var t1 := minf(t + on, length)
			if t1 > maxf(t, 0.0):
				draw_line(a + dir * maxf(t, 0.0), a + dir * t1, col, width)
			t += on + off
		carry = t - length


func _art_of(kind_id: String, past: bool) -> Texture2D:
	var node := String(ART_OF.get(_kind_to_type(kind_id), ""))
	if kind_id == CityMapOverlay.KIND_ELITE:
		node = "elite"
	if node == "":
		return null
	var name := "node_%s%s" % [node, "_past" if past else ""]
	if not _art.has(name):
		_art[name] = load(ART_DIR + name + ".png") as Texture2D
	return _art[name]


## The sticker of a room of derive kind `kind` ("router", ...; an elite's own), as the room's back wall wears it; null = none.
static func art_for(kind: String, elite: bool) -> Texture2D:
	var node := "elite" if elite and kind == "router" else String(ART_OF.get(kind, ""))
	return load("%snode_%s.png" % [ART_DIR, node]) as Texture2D if node != "" else null


static func _kind_to_type(kind_id: String) -> String:
	match kind_id:
		CityMapOverlay.KIND_FIGHT:
			return "router"
		CityMapOverlay.KIND_EVENT:
			return "terminal"
		CityMapOverlay.KIND_SHOP:
			return "mainframe"
		CityMapOverlay.KIND_RACK:
			return "server_rack"
	return kind_id


func _draw_sticker(id: String, p: Vector2, r: float, kk: float) -> void:
	if is_dot(id):
		var small := _art_of(kind_name(id), false)
		if small != null:
			var half := Vector2(small.get_width(), small.get_height()) * r * DOT_R / maxf(1.0, float(small.get_width()))
			draw_texture_rect(small, Rect2(p - half, half * 2.0), false, LATER_LIGHT)
		return
	var st := _node_state(id)
	var there := sticker_share(id)
	if there <= 0.0:
		return
	var dim := _dim_of(id) * there
	var cut := r * (1.0 if st == StreetRouteRules.STATE_NEXT or id == focus else LATER)
	var kind_id := kind_name(id)
	var tex := _art_of(kind_id, false)
	if tex != null:
		var sz := Vector2(tex.get_width(), tex.get_height()) * (cut * 2.0 / maxf(1.0, float(tex.get_width())))
		draw_texture_rect(tex, Rect2(p - sz * 0.5, sz), false, Color(Palette.NO_TINT if st == StreetRouteRules.STATE_NEXT or id == focus or lit_all or branch.has(id) else LATER_LIGHT, DIM_GONE if st == StreetRouteRules.STATE_CUT or st == StreetRouteRules.STATE_WALKED else 1.0) * Color(Palette.NO_TINT, there))
	else:
		_draw_d4(kind_id, p, cut, dim, kk)


## Provisional D4 stickers (9.3 rule 1): REST a crescent, WORKSHOP a hexagon, CACHE a notched crate square.
func _draw_d4(kind_id: String, p: Vector2, rr: float, dim: float, kk: float) -> void:
	draw_circle(p, rr, Color(RouteInk.KEYLINE, 0.9 * dim))
	draw_circle(p, rr - 2.4 * kk, Color(RouteInk.DIE_CUT, dim))
	var fill := _color(StreetRouteConfigData.shipped().rooms["colors"].get(kind_id, [0.7, 0.7, 0.7]), dim)
	var inner := rr - 5.0 * kk
	match kind_id:
		"rest":
			# A crescent: the disc with a die-cut disc bitten out of its right side (the polygon form did not triangulate).
			draw_circle(p, inner, fill)
			draw_circle(p + Vector2(inner * 0.42, -inner * 0.1), inner * 0.8, Color(RouteInk.DIE_CUT, dim))
		"workshop":
			var pts2 := PackedVector2Array()
			for i in 6:
				pts2.append(p + Vector2.from_angle(TAU * float(i) / 6.0) * inner)
			draw_colored_polygon(pts2, fill)
		_:
			var q := inner * 0.85
			var n := q * 0.4
			draw_colored_polygon(PackedVector2Array([p + Vector2(-q, -q), p + Vector2(-n, -q), p + Vector2(0, -q + n), p + Vector2(n, -q), p + Vector2(q, -q),
				p + Vector2(q, q), p + Vector2(-q, q)]), fill)


func _draw_chip(box: Rect2, n: int, kk: float) -> void:
	draw_rect(box.grow(kk), Color(RouteInk.KEYLINE, 0.9))
	draw_rect(box, RouteInk.RING_AVAILABLE)
	var f := Palette.mono()
	var fs := maxi(1, roundi(float(CHIP_FONT) * kk * 1.4))
	var y := box.get_center().y + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5
	draw_string(f, Vector2(box.position.x, y), str(n), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, fs, RouteInk.KEYLINE)


## The operative token's texture (the cached RouteOverlay copy; null if the art is missing).
func token_texture() -> Texture2D:
	return RouteOverlay.token_art()


## The operative token's centre in px (INF when there is no current room): where the current room's sign would be: it is the only one there.
func token_center() -> Vector2:
	var cur := String(state["current"])
	if cur == "" or not _stick_px.has(cur):
		return Vector2(INF, INF)
	return (_stick_px[cur] as Vector2) - Vector2(sticker_radius() * spread, 0.0)


func _draw_token(r: float, kk: float) -> void:
	var at := token_center()
	if not is_finite(at.x):
		return
	# The cached texture (RouteOverlay keeps the reference): a bare load() per draw was freed before the frame
	# rendered, so the token drew as a flat white quad (TOKEN-FIX).
	var tex := token_texture()
	if tex == null:
		return
	var side := r * 2.4 * lerpf(1.0, HERE_LARGE, spread)
	var sz := Vector2(tex.get_width(), tex.get_height()) * (side / maxf(1.0, float(tex.get_width())))
	draw_texture_rect(tex, Rect2(at - sz * 0.5, sz), false)


## The hover tag (9.3 rule 3: tags show only on hover; the legend lights them all).
func _draw_tags(kk: float, r: float) -> void:
	var f := Palette.mono()
	var fs := maxi(1, roundi(float(TAG_FONT) * kk * 1.4))
	var ids: Array = tags.keys()
	IdSort.sort_ids(ids)
	for id: String in ids:
		if not (id == focus or lit_all) or not _stick_px.has(id):
			continue
		var text := String(tags[id])
		if text == "":
			continue
		var sz := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var p: Vector2 = _stick_px[id]
		var box := Rect2(Vector2(p.x + r * 1.1, p.y - sz.y - r * 0.8), sz + Vector2(10.0, 6.0) * kk)
		draw_rect(box, Color(Palette.NIGHT_SKY, 0.92))
		draw_rect(box, Color(RouteInk.RING_AVAILABLE, 0.9), false, kk)
		draw_string(f, box.position + Vector2(5.0 * kk, sz.y + 1.0 * kk), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.TEXT_HI)


# --- TARGET pencil and arrow ------------------------------------------------------------------

## The TARGET's screen box (its room front plus the circle's reach), px in this control.
func target_box() -> Rect2:
	var tid := StreetRouteRules.target_of(data.run_graph)
	var box := rig.room_box_px(tid)
	if box.size == Vector2.ZERO:
		return Rect2()
	var pad := float(_cfg().target["circle_pad_px"]) * k()
	return box.grow(pad)


## The visible share of the TARGET inside `usable` (0..1) under the displayed pose.
func target_share() -> float:
	return StreetRouteRules.visible_share(target_box(), usable)


## A sticker at the last room says TARGET: the pencil draws its ring only.
var target_said := false


## True while the edge arrow is shown (or fading in).
func arrow_showing() -> bool:
	return _arrow_on


## The visible-share the last layout used.
func last_share() -> float:
	return _share


func _lay_target() -> void:
	if _pencil == null:
		return
	var cfgt: Dictionary = _cfg().target
	var tid := StreetRouteRules.target_of(data.run_graph)
	_share = target_share()
	_arrow_on = StreetRouteRules.arrow_on(_share, _arrow_on, float(cfgt["switch_share"]), float(cfgt["hysteresis"]))
	var origin := usable.position
	_clip.position = usable.position
	_clip.size = usable.size
	var kk := k()
	_clip.visible = not intro or (mark_s >= 0.0 and EntryBeats.target_on(mark_s))
	_pencil.begin()
	var tword := String(WORD_TARGET)
	var at := sticker_pos(tid)  # not `_stick_px`: that is the picture before this one
	if _share > 0.0 and at.is_finite() and not (_arrow_on and not intro):  # the arrow says it while most of the room is out of the picture
		var window := rig.room_box_px(tid)
		var c := window.get_center() - origin
		var rr := maxf(window.size.x * 0.5 * LOOP_AIR, sticker_radius() * TARGET_SHARE)
		_pencil.circle("target_loop", c, Vector2(rr, maxf(window.size.y * 0.5 * LOOP_AIR, sticker_radius() * TARGET_SHARE * TARGET_SQUASH)), GreasePencilMark.Ink.THREAT, LOOP_SEED, PencilSet.AUTO, true)
		if not target_said:
			var wk := maxf(kk, 0.5)
			var tf := int(target_word.x)
			var wsz := PencilSet.word_size(tword, tf) * wk
			var place := StreetRouteRules.target_word_place(c, rr, wsz, wsz.x * TARGET_WORD_PAD, Rect2(Vector2.ZERO, Vector2(minf(usable.size.x, c.x + rr) if target_left else usable.size.x, usable.size.y)))
			var base: Vector2 = place["baseline"]
			var wc := PencilSet.centre_of(base, tword, tf, wk, target_word.y)
			_pencil.word("target_word", tword, wc, tf, GreasePencilMark.Ink.THREAT, wk, PencilSet.AUTO, 0.0, target_word.y).rim = TARGET_RIM
	_pencil.end()
	_lay_arrow(tid, kk)


## What is written at the rooms lies at `rects` now (px): the arrow makes room when that is somewhere else than before.
func keep_clear_of(rects: Array[Rect2]) -> void:
	var same := rects.size() == said.size()
	for i in rects.size() if same else 0:
		same = same and rects[i].position.distance_to(said[i].position) < SAID_MOVES and rects[i].size.distance_to(said[i].size) < SAID_MOVES
	if not same:
		said = rects
		if _arrow_mark != null:
			_lay_arrow(StreetRouteRules.target_of(data.run_graph), k())


func _lay_arrow(tid: String, kk: float) -> void:
	var show_it := _arrow_k > 0.001 and usable.size.x > 0.0 and not intro
	var box := rig.room_box_px(tid)
	if not show_it or box.size == Vector2.ZERO:
		_arrow_mark.visible = false
		_arrow_word.visible = false
		return
	var margin := (arrow_beside if arrow_beside > 0.0 else float(_cfg().target["margin_px"])) * kk
	var e := TargetEdgeMarker.edge_point(usable, box.get_center(), margin)
	if bool(e["inside"]):
		var cc := usable.get_center()
		var d := (box.get_center() - cc).normalized() if box.get_center() != cc else Vector2.UP
		e = TargetEdgeMarker.edge_point(usable, cc + d * usable.size.length(), margin)
	var at: Vector2 = e["at"]
	var dir: Vector2 = e["dir"]
	var written := _arrow_word.global_rect()
	var wsize := written.size
	var off := written.position - _arrow_word.global_position  # its letters do not begin where it stands
	at += _clear_of_rooms(Rect2(at, Vector2.ZERO).expand(at - dir * (SHAFT_PX + WORD_BACK) * kk).grow_individual(0.0, wsize.y * 0.5, 0.0, wsize.y * 0.5)
		.merge(Rect2(at - dir * (SHAFT_PX + WORD_BACK) * kk - wsize * 0.5 + off, wsize)), absf(dir.x) >= absf(dir.y))
	var tail := at - dir * SHAFT_PX * kk
	_arrow_mark.clear()
	for s in PencilShapes.arrow(PackedVector2Array([tail, tail.lerp(at, 0.5), at]), HEAD_PX * kk, ARROW_SEED):
		_arrow_mark.add_stroke(s)
	_arrow_word.position = tail - dir * WORD_BACK * kk - wsize * 0.5
	if arrow_beside > 0.0 and absf(dir.y) > absf(dir.x):
		_arrow_word.position = tail.lerp(at, 0.5) + Vector2(WORD_BACK * 0.6 * kk, -wsize.y * 0.5)
	_arrow_mark.visible = true
	_arrow_word.visible = true
	_arrow_mark.modulate.a = _arrow_k
	_arrow_word.modulate.a = _arrow_k


## How far the arrow with its word (`mark`) moves along its edge of the frame, up and down or (`upright` false) sideways, to lie on no room one can choose
## and, where there is such a place, on no lit board either, nor, close by, on a shut window: the shortest way, up or left first; zero when there is no free place.
func _clear_of_rooms(mark: Rect2, upright: bool) -> Vector2:
	var rooms: Array[Rect2] = []
	for id: String in state["options"]:
		rooms.append(rig.room_box_px(id).grow(ARROW_AIR * k()).grow_side(SIDE_RIGHT, ARROW_WORD * k() if said.is_empty() else 0.0))
	rooms.append_array(said)
	var step := Vector2(0.0, mark.size.y * 0.25) if upright else Vector2(mark.size.x * 0.25, 0.0)
	var boards: Array[Rect2] = []
	var shut: Array[Rect2] = []  # the windows nobody can go to now: a word may reach over their edge
	for id: String in data.rooms():
		var window := rig.room_box_px(id)
		if not (state["options"] as Array).has(id) and window.has_area() and window.position.is_finite():
			var edge := mark.size.x * SHUT_EDGE
			if minf(window.size.x, window.size.y) > edge * 2.0:  # from afar it is all edge
				shut.append(window.grow(-edge))
	for from: Callable in [covers, signs]:
		if from.is_valid():
			for board: PackedVector2Array in from.call():
				boards.append(_box_of(board))
	for q: Array in [[rooms + boards + shut, SHUT_TRIES], [rooms + boards, ARROW_TRIES], [rooms, ARROW_TRIES]]:
		var taken: Array[Rect2] = q[0]
		for i in int(q[1]):
			var by := step * float((i + 1) / 2) * (-1.0 if i % 2 == 1 else 1.0)
			var there := Rect2(mark.position + by, mark.size)
			if (i == 0 or usable.encloses(there)) and not taken.any(func(b: Rect2) -> bool: return b.intersects(there)):
				return by
	return Vector2.ZERO


## The pencil rects (px in this control) the wax occupies: the arrow's box and its word (the "wax clear of UI" test reads them).
func arrow_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _arrow_mark != null and _arrow_mark.visible:
		out.append(_arrow_mark.global_rect())
		out.append(_arrow_word.global_rect())
	return out


## Every sticker ring rect (centre +- reach) and chip rect, px: what the wax must keep clear of.
func sticker_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var r := sticker_radius()
	for id: String in _stick_px:
		out.append(Rect2((_stick_px[id] as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0))
	for id: String in _chip_rects:
		out.append(_chip_rects[id])
	return out
