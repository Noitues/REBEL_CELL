class_name NetrunB4Marks
extends Control
## Art lane A (netrun street B4 "Down the wet street", designer pick A-169): the route marks over the real 3D street, drawn in
## screen space from points the street view projects (Camera3D.unproject_position): each room's sticker by state (walked lime
## ring, next orange ring and frame, hovered pink ring and frame, ahead a thin white ring and smaller, cut off the grey `past`
## sticker, small and dim in a thin grey ring), the links (walked lime solid, next orange, the hovered room's onward links pink,
## ahead white dashes; cut-off links omitted), the L1..Ln ticks on the road, the neutral pencil labels (YOU, JACK IN, THE VAULT)
## and the vault's red ring round its sticker. No two stickers' footprints overlap (place_stickers), and the vault label and
## the L labels sit clear of them. Colours are NetrunStreetInk's (shared with build's ROUTE KEY); sizes are CityConfig zr_b4_*.
## Draw only: it never takes a pick (mouse ignored) and never changes state. `marks_of` is the pure part (tests).

## Netrun E9: the ground link path is sampled every LINK_STEP px.
const LINK_STEP := 6.0
## Netrun E9: a fork's name tag steps up a line at most TAG_TRIES times to clear a neighbour's.
const TAG_TRIES := 3
const LABEL_YOU := "YOU" # TR
const LABEL_JACK_IN := "JACK IN" # TR
const LABEL_VAULT := "THE VAULT" # TR
## Bezier steps per link.
const CURVE_STEPS := 16
## E12 stage paths: a leg steeper than 1 / STEP_SNAP is a stair (snapped upright); legs shorter than STEP_MIN_PX are not stepped.
const STEP_SNAP := 0.35
const STEP_MIN_PX := 0.5
## The vault ring's pencil overshoot (radians past a full turn: the hand-drawn loop's overlap) and its start angle.
const VAULT_OVERSHOOT := 0.45
const VAULT_START := -2.2
## The hovered room's second (pink) ring: its centre radius, in ring widths past the sticker's edge.
const HOVER_RING_AT := 2.0
## Arc segments per ring.
const RING_SEGS := 48
## THE VAULT label's slots beside the vault ring, in order (round 4: attached to the ring; above, under the beam, first, then
## below-left): unit directions; a slot's near edge (or corner, for a diagonal) touches the ring. Each further ring of slots
## steps VAULT_LABEL_STEP_K label heights out, at most VAULT_LABEL_RINGS rings.
const VAULT_LABEL_DIRS: Array[Vector2] = [Vector2(0, -1), Vector2(-1, 1), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 1),
	Vector2(1, 0), Vector2(-1, -1), Vector2(1, -1)]
const VAULT_LABEL_STEP_K := 0.5
const VAULT_LABEL_RINGS := 6
## The cut-off sticker's X: its arms' reach, a share of the sticker's radius.
const CUT_X_K := 0.8
## The pencil labels' dark under-stroke px (YOU, JACK IN).
const LABEL_STROKE := 6
## The order stickers are placed in (pure): the loud states first (hovered, next, walked: they keep their own spot), the vault,
## then ahead, then cut off; within a rank by layer, then by room id.
const PLACE_RANK := {&"hovered": 0, &"next": 1, &"walked": 2, &"vault": 3, &"ahead": 4, &"cut": 5}
## The ring directions a crowded sticker is nudged along, in order (up first: along the facade).
const NUDGE_DIRS: Array[Vector2] = [Vector2(0, -1), Vector2(0.7, -0.7), Vector2(-0.7, -0.7), Vector2(1, 0), Vector2(-1, 0),
	Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0, 1)]

var data: Dictionary = {}
## The searchlight's own canvas item: additive, behind the marks.
var _beam_ci: Control = null
## Netrun E (A-186): the wax pen (links, the current room's circle and arrow, the walked X).
var _pen: PencilSet = null
## STFX5: room id -> the StickerFx of its sticker texture (the hovered room's sticker peels, a picked one lifts). The state rings,
## links and ticks are marks and stay put; only the texture inside the ring is the sticker.
var _fx: Dictionary = {}
var _fx_active: Dictionary = {}


func _init() -> void:
	name = "B4Marks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_beam_ci = Control.new()
	_beam_ci.name = "VaultBeam"
	_beam_ci.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beam_ci.set_anchors_preset(Control.PRESET_FULL_RECT)
	_beam_ci.show_behind_parent = true
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_beam_ci.material = mat
	_beam_ci.draw.connect(_draw_beam)
	add_child(_beam_ci)
	_pen = PencilSet.new()
	_pen.name = "Pen"
	add_child(_pen)


## Shows marks `d` (marks_of's result plus `ticks`: clear_ticks' result); {} clears.
func show_marks(d: Dictionary) -> void:
	data = d
	_sync_fx()
	queue_redraw()
	_beam_ci.queue_redraw()
	_lay_pen()


## STFX5: the sticker texture's rect of room `rm` (what `_sticker` draws it in).
func _tex_rect(cfg: CityConfig, rm: Dictionary) -> Rect2:
	var st: StringName = rm["state"]
	var px: float = float(rm.get("px", sticker_px(cfg, rm["rect"], st)))
	var c: Vector2 = rm.get("at", sticker_at(cfg, rm["rect"], st))
	return Rect2(c - Vector2(px, px) * 0.5, Vector2(px, px))


## STFX5: whether room `rm` draws a sticker texture of its own (not cut off, not named by the stage's plate).
func _has_tex(rm: Dictionary) -> bool:
	if rm["state"] == NetrunStreetInk.STATE_CUT or (bool(data.get("stage", false)) and plated(rm)):
		return false
	var kind: String = String(rm["kind"])
	return RouteOverlay.sticker_art(StreetNodeState.T_RACK if kind == StreetNodeState.T_BOSS else kind, false) != null


## STFX5: one StickerFx per hovered room (peel on hover enter, back on exit). A room the pointer leaves keeps its fx until the
## peel is back to rest; `_process` frees it and redraws the plain texture then.
func _sync_fx() -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	var hovered: Dictionary = {}
	for rm: Dictionary in data.get("rooms", []):
		if rm["state"] != NetrunStreetInk.STATE_HOVERED or not _has_tex(rm):
			continue
		var id: int = int(rm["id"])
		hovered[id] = true
		var kind: String = String(rm["kind"])
		var tex: Texture2D = RouteOverlay.sticker_art(StreetNodeState.T_RACK if kind == StreetNodeState.T_BOSS else kind, false)
		var fx: StickerFx = _fx.get(id) as StickerFx
		var fresh: bool = fx == null
		if fresh:
			fx = StickerFx.new()
			add_child(fx)
			_fx[id] = fx
		fx.set_texture(tex, _tex_rect(cfg, rm))
		if fresh:
			fx.hover_enter(get_local_mouse_position())
	for id: int in _fx.keys():
		if not hovered.has(id):
			var gone: StickerFx = _fx[id] as StickerFx
			gone.set_lifted(false)
			gone.hover_exit()
	set_process(not _fx.is_empty())


## STFX5: a room was picked (pressed): its sticker lifts.
func lift_room(id: int) -> void:
	var fx: StickerFx = _fx.get(id) as StickerFx
	if fx != null:
		fx.set_lifted(true)


func _process(_delta: float) -> void:
	var now: Dictionary = {}
	for id: int in _fx.keys():
		var fx: StickerFx = _fx[id] as StickerFx
		var live: bool = fx.state.is_active() or fx.state.is_animating()
		now[id] = live
		if not live and not fx.state.hovered:
			fx.queue_free()
			_fx.erase(id)
	if now != _fx_active:
		_fx_active = now
		queue_redraw()
	if _fx.is_empty():
		set_process(false)


## Netrun E (A-186 3, 4): lays the wax pen for the marks shown: each drawn link a pen stroke in its state's ink (ahead dashed,
## the what-if), the current room's circle and downward arrow, and with zr_e_walked_x a pen X over each walked room. Off E:
## nothing (the pass wipes what was laid).
func _lay_pen() -> void:
	if _pen == null:
		return
	_pen.begin()
	if bool(data.get("e", false)):
		var cfg: CityConfig = CityView3D.CONFIG
		if cfg.zr_e_pen_links and not bool(data.get("stage", false)):
			for e: Dictionary in data.get("links", []):
				var pts: PackedVector2Array = e.get("pts", PackedVector2Array())
				if pts.size() < 2:
					continue
				var st: StringName = e["state"]
				var ia: int = int(e.get("ia", 0))
				var ib: int = int(e.get("ib", 0))
				_pen.stroke("ln_%d_%d" % [ia, ib], [pts] as Array[PackedVector2Array], pen_ink(st), PencilSet.AUTO, 0.0,
					NetrunStreetInk.is_dashed(st), ia * 131 + ib)
		if data.has("cur"):
			_pen.stroke("cur", cur_strokes(cfg, data["cur"], 7), GreasePencilMark.Ink.ROUTE_WALKED)
		if cfg.zr_e_walked_x:
			var k := 0
			for r: Rect2 in data.get("walked", []):
				_pen.cross("wx_%d" % k, r, GreasePencilMark.Ink.ROUTE_WALKED, cfg.zr_b4_sticker_gap_px, k + 1)
				k += 1
	_pen.end()


## The B4 state of room `id` (NetrunStreetInk.STATE_*): walked (the path or where the run stands), hovered (the hovered next
## room), next, ahead (still reachable: `reach` from BStreetStage.reach) or cut. Pure.
static func state_of(s: StreetState, id: int, reach: Dictionary, hover: int) -> StringName:
	var rg: int = BStreetStage.ring(s, id, reach)
	match rg:
		BStreetStage.Ring.YOU, BStreetStage.Ring.WALKED:
			return NetrunStreetInk.STATE_WALKED
		BStreetStage.Ring.NEXT:
			return NetrunStreetInk.STATE_HOVERED if id == hover else NetrunStreetInk.STATE_NEXT
		BStreetStage.Ring.AHEAD:
			return NetrunStreetInk.STATE_AHEAD
	return NetrunStreetInk.STATE_CUT


## The B4 state of the link `a` -> `b` (NetrunStreetInk.STATE_*), or &"" when it is not drawn (cut-off links are omitted):
## walked between two walked rooms, from where the run stands to every option next (orange, the hovered one too: round 2, the
## key's orange always shows), on from the hovered room hovered, between two reachable rooms ahead. Pure.
static func link_state(s: StreetState, a: int, b: int, reach: Dictionary, hover: int) -> StringName:
	var wa: bool = a == s.pos or s.path.has(a)
	var wb: bool = b == s.pos or s.path.has(b)
	if wa and wb:
		return NetrunStreetInk.STATE_WALKED
	if a == s.pos and reach.has(b) and _is_next(s, b):
		return NetrunStreetInk.STATE_NEXT
	if hover >= 0 and a == hover and reach.has(b):
		return NetrunStreetInk.STATE_HOVERED
	if reach.has(a) and reach.has(b):
		return NetrunStreetInk.STATE_AHEAD
	return &""


static func _is_next(s: StreetState, id: int) -> bool:
	for n in s.next_nodes():
		if n.id == id:
			return true
	return false


## The marks of street `s` on screen (pure): rooms [{id, rect, state, kind (node type), layer (0-based), vault (bool), at (the
## placed sticker centre), fp (its footprint radius, footprint)}] in id order for every room with a rect in `rects` (id ->
## Rect2), links [{a, b: Vector2 (the placed stickers), state, ra, rb (their footprint radii: a link runs rim to rim)}] in draw
## order (ahead, next, walked, hovered: the loudest last), the vault (the last layer's room: its rect; vault_at, vault_fp: its
## sticker centre and footprint; vault_label: the label's rect, beside the ring), the type tags under the next and hovered
## stickers (tags: [{id, state, word, rect}]), and the label anchors (YOU: where the run stands; JACK IN: the first walked
## room). Stickers stay inside `bounds` when it has an area.
## Netrun E (A-184; `eo` not empty: {open: id -> the room's opening rect, close: bool, walks: "a-b" -> true}): each room's rect is
## its opening; the stickers are pins inside it (place_pins: no stalks, no nudging out), a cut-off room has none (its shutter
## says it), the next rooms carry their number tags (nums: [{id, n, rect}], pick_numbers), the type tags show on the close view
## only (zr_e_tags_close_only), and a link drawn as a walkway in 3D is left out (the rest are thin cables, "e": true).
static func marks_of(cfg: CityConfig, s: StreetState, rects: Dictionary, hover: int, bounds: Rect2 = Rect2(), eo: Dictionary = {}) -> Dictionary:
	var reach: Dictionary = BStreetStage.reach(s)
	var en: bool = not eo.is_empty()
	var opens: Dictionary = eo.get("open", {})
	var quads: Dictionary = eo.get("quad", {})
	var rooms: Array[Dictionary] = []
	var cut_quads: Array = []
	var ids: Array = rects.keys()
	IdSort.sort_ids(ids)
	var vault_id := -1
	if not s.layers.is_empty():
		var last: Array = s.layers[s.layers.size() - 1]
		if last.size() == 1:
			vault_id = (last[0] as StreetNodeState).id
	for id in ids:
		var n: StreetNodeState = s.node(int(id))
		var r: Rect2 = rects[id]
		if en and opens.has(id):
			r = opens[id]
		if n == null or not r.has_area():
			continue
		var st0: StringName = state_of(s, int(id), reach, hover)
		if en and st0 == NetrunStreetInk.STATE_CUT:
			if quads.has(id) and not cfg.zr_e_cut_off_plain:
				cut_quads.append(quads[id])  # E6: its outline crossed out (frame_of); A-192 (1): none, it is plain facade
			continue  # E: a cut-off room is shut (its shutter in the street), no pin
		rooms.append({"id": int(id), "rect": r, "state": st0, "kind": n.type,
			"layer": BStreetStage.layer_of(s, int(id)), "vault": int(id) == vault_id, "cur": int(id) == s.pos})
		if en and quads.has(id):
			rooms[rooms.size() - 1]["quad"] = quads[id]
	var reserved: Dictionary = {}
	var at: Dictionary = {}
	var fp_of: Dictionary = {}
	if en:
		var nums: Dictionary = shown_numbers(cfg, s)
		var pins: Dictionary = place_pins(cfg, rooms, nums, bool(eo.get("close", false)), reserved)
		var keep: Array[Dictionary] = []
		for rm: Dictionary in rooms:
			var pn: Dictionary = pins.get(int(rm["id"]), {})
			if pn.is_empty():
				continue  # a crowded ahead pin hides
			rm["at"] = pn["at"]
			rm["px"] = pn["px"]
			rm["fp"] = pn["fp"]
			at[int(rm["id"])] = pn["at"]
			fp_of[int(rm["id"])] = float(pn["fp"])
			keep.append(rm)
		rooms = keep
	else:
		at = place_stickers(cfg, rooms, bounds, reserved)
		for rm: Dictionary in rooms:
			rm["at"] = at[int(rm["id"])]
			rm["fp"] = footprint(cfg, rm)
			fp_of[int(rm["id"])] = float(rm["fp"])
	var walks: Dictionary = eo.get("walks", {})
	var order: Array[StringName] = [NetrunStreetInk.STATE_AHEAD, NetrunStreetInk.STATE_NEXT, NetrunStreetInk.STATE_WALKED,
		NetrunStreetInk.STATE_HOVERED]
	var by: Dictionary = {}
	for st in order:
		by[st] = []
	for id in ids:
		var n: StreetNodeState = s.node(int(id))
		if n == null or not at.has(int(id)):
			continue
		var outs: Array = n.links.duplicate()
		IdSort.sort_ids(outs)
		for l in outs:
			if not at.has(int(l)):
				continue
			var st: StringName = link_state(s, int(id), int(l), reach, hover)
			if st == &"" or walks.has("%d-%d" % [int(id), int(l)]):
				continue
			if en and st == NetrunStreetInk.STATE_AHEAD and NetrunELight.steps_to(s, int(l)) > cfg.zr_e_ahead_steps:
				continue  # E: only the ahead links within two steps
			var a: Vector2 = at[int(id)]
			var b: Vector2 = at[int(l)]
			var path: PackedVector2Array = ground_path(cfg, a, b) if en and cfg.zr_e_link_ground else curve(cfg, a, b)
			var via: Dictionary = eo.get("paths", {})
			if via.has("%d-%d" % [int(id), int(l)]):
				# E12 (the section stage): along the floors and the stair shaft between the two rooms
				path = stage_path(a, via["%d-%d" % [int(id), int(l)]], b)
			var pts: PackedVector2Array = _trimmed(path, fp_of[int(id)], fp_of[int(l)])
			if en:
				pts = in_frame(pts, bounds, eo.get("keep_out", []), cfg.zr_e_link_stub_px)  # E8: no lines across the foreground
				if pts.size() < 2:
					continue
			(by[st] as Array).append({"a": a, "b": b, "ia": int(id), "ib": int(l), "state": st, "ra": fp_of[int(id)], "rb": fp_of[int(l)],
				"pts": pts})
	var links: Array[Dictionary] = []
	for st in order:
		for e: Dictionary in by[st]:
			links.append(e)
	var out: Dictionary = {"rooms": rooms, "links": links, "tags": reserved.get("tags", [])}
	if en:
		out["e"] = true
		out["stage"] = bool(eo.get("stage", false))
		out["nums"] = reserved.get("nums", [])
		out["cut_quads"] = cut_quads
		var edge_rects: Dictionary = {}
		for id in ids:
			edge_rects[id] = opens.get(id, rects[id])
		# E6: the options the frame leaves out; E8: at the frame's own edge, lifted only over a HUD panel under it
		var edges: Array[Dictionary] = edge_pointers(cfg, s, edge_rects, bounds, hover)
		var win: Rect2 = eo.get("window", Rect2())
		if win.has_area():
			# E13 k6: a next room whose own number tag shows in the window takes no second badge at the frame's edge
			var shown: Dictionary = {}
			for nm: Dictionary in reserved.get("nums", []):
				if win.encloses(nm["rect"]):
					shown[int(nm["id"])] = true
			edges = edges.filter(func(e: Dictionary) -> bool: return not shown.has(int(e["id"])))
		out["edges"] = clear_pointers(edges, eo.get("keep_out", []), cfg)
		var card: Rect2 = eo.get("card", Rect2())
		if cfg.zr_e_leader and hover >= 0 and card.has_area() and opens.has(hover):
			var hr: Rect2 = opens[hover]
			if bounds.intersects(hr) or not bounds.has_area():
				out["leader"] = leader(card, hr)  # E9: the hover card's line to its room
				if bool(eo.get("stage", false)):
					out["leader"] = stage_leader(card, hr, cfg.zr_e_stage_leader_elbow_px, float(eo.get("grade_px", NAN)))
	if vault_id >= 0 and at.has(vault_id) and not bool(eo.get("stage", false)):
		out["vault"] = rects[vault_id]
		out["vault_at"] = at[vault_id]
		out["vault_fp"] = fp_of[vault_id]
		out["vault_label"] = reserved.get("vault_label", Rect2())
	if en:
		# A-186 (3): no words for position: the current room's pen circle and arrow, the walked rooms (an optional pen X)
		for rm: Dictionary in rooms:
			if int(rm["id"]) == s.pos:
				out["cur"] = {"at": rm["at"], "px": float(rm["px"]), "rect": rm["rect"]}
		var walked: Array = []
		for id in s.path:
			if int(id) != s.pos and opens.has(int(id)):
				walked.append(opens[int(id)])
		out["walked"] = walked
		return out
	if s.pos >= 0 and rects.has(s.pos):
		out["you"] = rects[s.pos]
	if not s.path.is_empty() and rects.has(int(s.path[0])) and int(s.path[0]) != s.pos:
		out["jack_in"] = rects[int(s.path[0])]
	return out


## Netrun E8: link polyline `pts` kept out of the foreground: whole when every point lies in `bounds` (when it has an area)
## and under none of `keep_out` (the HUD panels); else, from the first end that does, cut to a stub `stub_px` long that
## stops where it would leave the frame (stub_px 0: empty); neither end in frame: empty (not drawn). Pure.
static func in_frame(pts: PackedVector2Array, bounds: Rect2, keep_out: Array, stub_px: float) -> PackedVector2Array:
	var ok := func(p: Vector2) -> bool:
		if bounds.has_area() and not bounds.has_point(p):
			return false
		for k in keep_out:
			if (k as Rect2).has_point(p):
				return false
		return true
	var all_in := true
	for p in pts:
		if not ok.call(p):
			all_in = false
			break
	if all_in or pts.size() < 2:
		return pts
	if stub_px <= 0.0:
		return PackedVector2Array()
	var src: PackedVector2Array = pts
	if not ok.call(pts[0]):
		if not ok.call(pts[pts.size() - 1]):
			return PackedVector2Array()
		src = PackedVector2Array()
		for i in range(pts.size() - 1, -1, -1):
			src.append(pts[i])
	var out := PackedVector2Array([src[0]])
	var left: float = stub_px
	for i in range(1, src.size()):
		var p: Vector2 = src[i]
		var q: Vector2 = out[out.size() - 1]
		var d: float = q.distance_to(p)
		if d >= left:
			p = q.lerp(p, left / maxf(d, 0.001))
		if not ok.call(p):
			break
		out.append(p)
		left -= minf(d, left)
		if left <= 0.0:
			break
	return out if out.size() >= 2 else PackedVector2Array()


## Netrun E9: the link from pin `a` to pin `b` along the ground under the rooms: down from each pin to zr_e_link_drop_px
## under the lower one, across, then up; sampled every LINK_STEP px (the pen and the trim read it as a polyline). Pure.
static func ground_path(cfg: CityConfig, a: Vector2, b: Vector2) -> PackedVector2Array:
	var y: float = maxf(a.y, b.y) + cfg.zr_e_link_drop_px
	var corners: Array[Vector2] = [a, Vector2(a.x, y), Vector2(b.x, y), b]
	var out := PackedVector2Array([a])
	for i in range(1, corners.size()):
		var p: Vector2 = corners[i - 1]
		var q: Vector2 = corners[i]
		var n: int = maxi(ceili(p.distance_to(q) / LINK_STEP), 1)
		for k in range(1, n + 1):
			out.append(p.lerp(q, float(k) / float(n)))
	return out


## Netrun E12: the link from pin `a` through the stage's waypoints `mids` (the floor at the stair shaft, the shaft, the next
## floor) to pin `b`, sampled every LINK_STEP px. Pure.
static func stage_path(a: Vector2, mids: PackedVector2Array, b: Vector2) -> PackedVector2Array:
	# neat 90-degree steps: a near-vertical leg (the stair shaft under perspective) is snapped upright, any other leg goes
	# across first, then up or down
	var corners := PackedVector2Array([a])
	var cur: Vector2 = a
	var goals := PackedVector2Array(mids)
	if goals.size() >= 1:
		goals[0] = Vector2(goals[0].x, a.y)
		goals[goals.size() - 1] = Vector2(goals[goals.size() - 1].x, b.y)
	goals.append(b)
	for i in goals.size():
		var q: Vector2 = goals[i]
		if i < goals.size() - 1 and absf(q.x - cur.x) < absf(q.y - cur.y) * STEP_SNAP:
			q = Vector2(cur.x, q.y)
		if absf(q.x - cur.x) > STEP_MIN_PX and absf(q.y - cur.y) > STEP_MIN_PX:
			corners.append(Vector2(q.x, cur.y))
		corners.append(q)
		cur = q
	var out := PackedVector2Array([a])
	for i in range(1, corners.size()):
		var p: Vector2 = corners[i - 1]
		var q: Vector2 = corners[i]
		var n: int = maxi(ceili(p.distance_to(q) / LINK_STEP), 1)
		for k in range(1, n + 1):
			out.append(p.lerp(q, float(k) / float(n)))
	return out


## Netrun E12 round 5: the docked card's leader on the stage: up from the room's top a short `elbow`, then across to the
## card's facing edge at that height; a room under grade (`grade_y` px; NAN unknown) runs up to just over the grade first,
## so the line crosses the street, never the section. Kept within the card's height. Pure.
static func stage_leader(card: Rect2, room: Rect2, elbow: float, grade_y: float = NAN) -> PackedVector2Array:
	var ex: float = card.position.x if room.get_center().x < card.position.x else card.end.x
	var tx: float = clampf(room.get_center().x, room.position.x, room.end.x)
	var y: float = room.position.y - elbow
	if not is_nan(grade_y):
		y = minf(y, grade_y - elbow)
	y = clampf(y, card.position.y + elbow, card.end.y - elbow)
	if y > room.position.y:
		y = room.position.y - elbow
	return PackedVector2Array([Vector2(tx, room.position.y), Vector2(tx, y), Vector2(ex, y)])


## Netrun E9: the hover card's leader to its room: [from (on the card's edge facing the room), to (the room opening's
## nearest point to it)]. Pure.
static func leader(card: Rect2, room: Rect2) -> PackedVector2Array:
	if CityView3D.CONFIG.zr_e_leader_docked:
		# E11d (alt_E7's docked card): from the card's edge across at the card's foot, then straight down onto the room's top;
		# never across the section
		var ex: float = card.position.x if room.get_center().x < card.position.x else card.end.x
		var fy2: float = card.end.y - 8.0
		var tx: float = clampf(room.get_center().x, room.position.x, room.end.x)
		if room.position.y <= fy2:
			fy2 = room.position.y - 8.0
		return PackedVector2Array([Vector2(ex, fy2), Vector2(tx, fy2), Vector2(tx, room.position.y)])
	var rc: Vector2 = room.get_center()
	var fx: float = card.position.x if rc.x < card.position.x else (card.end.x if rc.x > card.end.x else rc.x)
	var fy: float = clampf(rc.y, card.position.y, card.end.y)
	var from := Vector2(fx, fy)
	var to := Vector2(clampf(from.x, room.position.x, room.end.x), clampf(from.y, room.position.y, room.end.y))
	return PackedVector2Array([from, to])


## Netrun E8: edge pointers `edges` (edge_pointers') with any that falls in a rect of `keep_out` (a HUD panel) lifted to
## zr_e_edge_inset_px above that panel. Pure.
static func clear_pointers(edges: Array[Dictionary], keep_out: Array, cfg: CityConfig) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in edges:
		var d: Dictionary = e.duplicate()
		var at: Vector2 = d["at"]
		for k in keep_out:
			var r: Rect2 = k
			if r.grow(cfg.zr_e_edge_inset_px).has_point(at):
				at.y = r.position.y - cfg.zr_e_edge_inset_px
		d["at"] = at
		out.append(d)
	return out


## Netrun E (A-186 4): the pen ink of link / mark state `st`: walked lime, next orange, hovered pink, ahead white. Pure.
static func pen_ink(st: StringName) -> GreasePencilMark.Ink:
	match st:
		NetrunStreetInk.STATE_WALKED:
			return GreasePencilMark.Ink.ROUTE_WALKED
		NetrunStreetInk.STATE_NEXT:
			return GreasePencilMark.Ink.PLAN_NETRUN
		NetrunStreetInk.STATE_HOVERED:
			return GreasePencilMark.Ink.HOME
	return GreasePencilMark.Ink.NOTE


## Netrun E (A-186 3): the current room's pen marks (pure): a hand circle round its pin (radii zr_e_cur_ring_k x the pin) and
## a downward arrow ending just over the opening's top edge, zr_e_cur_arrow_px.x long (head .y): Array of strokes.
static func cur_strokes(cfg: CityConfig, cur: Dictionary, seed: int) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if cur.is_empty():
		return out
	var c: Vector2 = cur["at"]
	var rr: float = float(cur["px"]) * cfg.zr_e_cur_ring_k
	if rr > 0.0:  # A-210: zr_e_cur_ring_k 0 draws no ring (no circling where to look)
		out.append(PencilShapes.hand_circle(c, Vector2(rr, rr), seed))
	if cfg.zr_e_cur_arrow_px.x <= 0.0:  # A-210: no arrow over the current room
		return out
	var r: Rect2 = cur["rect"]
	var tip := Vector2(r.get_center().x, r.position.y - cfg.zr_b4_sticker_gap_px)
	var shaft := PackedVector2Array([tip - Vector2(0.0, cfg.zr_e_cur_arrow_px.x), tip])
	for st: PackedVector2Array in PencilShapes.arrow(shaft, cfg.zr_e_cur_arrow_px.y, seed):
		out.append(st)
	return out


## PZ2L4 (designer 2026-11-29: "orange boxes with numbers ... never part of the design"): the numbers the marks draw: none on
## the real-street lot (zr_pz2_on) unless zr_pz2_num_tags_on, else pick_numbers. Pure.
static func shown_numbers(cfg: CityConfig, s: StreetState) -> Dictionary:
	if cfg.zr_pz2_on and not cfg.zr_pz2_num_tags_on:
		return {}
	return pick_numbers(s)


## Netrun E: the number (the pick key: 1, 2 ...) of each next room of street `s` (id -> n): the next rooms by row, then by id.
## Build's PICK keys read the same numbers. Pure.
static func pick_numbers(s: StreetState) -> Dictionary:
	var nx: Array = []
	for n in s.next_nodes():
		nx.append(n)
	nx.sort_custom(func(a: StreetNodeState, b: StreetNodeState) -> bool:
		return a.row < b.row if a.row != b.row else a.id < b.id)
	var out: Dictionary = {}
	for i in nx.size():
		out[(nx[i] as StreetNodeState).id] = i + 1
	return out


## Netrun E6 (fit by room size): the edge pointers of the next rooms the frame leaves out: for each next room (pick_numbers order)
## whose screen rect `rects[id]` is not inside `bounds` (nor zr_e_edge_seen_k of it on screen), a pen arrow at `bounds` shrunk by zr_e_edge_inset_px, at the point
## nearest the room, pointing at it: [{id, n (its number), at, dir (unit), state}]. A room with no rect (behind the eye) gets
## none; nothing when `bounds` has no area. Pure.
static func edge_pointers(cfg: CityConfig, s: StreetState, rects: Dictionary, bounds: Rect2, hover: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not bounds.has_area():
		return out
	var nums: Dictionary = shown_numbers(cfg, s)
	var ids: Array = nums.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return int(nums[a]) < int(nums[b]))
	var inner: Rect2 = bounds.grow(-cfg.zr_e_edge_inset_px)
	for id in ids:
		var r: Rect2 = rects.get(id, Rect2())
		if not r.has_area() or bounds.encloses(r):
			continue
		var seen: Rect2 = bounds.intersection(r)
		if seen.has_area() and seen.get_area() >= r.get_area() * cfg.zr_e_edge_seen_k:
			continue  # E13 k5: mostly on screen, its own number tag shows (no second badge at the edge)
		var c: Vector2 = r.get_center()
		var at := Vector2(clampf(c.x, inner.position.x, inner.end.x), clampf(c.y, inner.position.y, inner.end.y))
		var d: Vector2 = c - at
		if d.length() < 0.5:
			d = Vector2(0.0, 1.0) if r.end.y > bounds.end.y else (Vector2(1.0, 0.0) if r.end.x > bounds.end.x else Vector2(-1.0, 0.0))
		out.append({"id": int(id), "n": int(nums[id]), "at": at, "dir": d.normalized(),
			"state": NetrunStreetInk.STATE_HOVERED if int(id) == hover else NetrunStreetInk.STATE_NEXT})
	return out


## Netrun E6 (A-186 7): the outline of a room in state `st` as drawn round its projected opening: {col, w (px), x (true: the
## cut-off cross)}. Walked lime, next orange, hovered pink, ahead the white dashes' ink at zr_e_frame_ahead_a, cut off the dim
## grey with an X. Pure.
static func frame_of(cfg: CityConfig, st: StringName) -> Dictionary:
	var col: Color = NetrunStreetInk.color_of(st)
	if st == NetrunStreetInk.STATE_AHEAD:
		col = Color(col, cfg.zr_e_frame_ahead_a)
	elif st == NetrunStreetInk.STATE_CUT:
		col = Color(NetrunStreetInk.CUT_HATCH, cfg.zr_e_frame_cut_a)
	return {"col": col, "w": cfg.zr_e_frame_w_px, "x": st == NetrunStreetInk.STATE_CUT}


## Netrun E: the pin size px in opening `r` (state `st`): zr_e_pin_k of its height, clamped to [zr_e_pin_px.x, .y] (`close`:
## .z), ahead x zr_e_pin_ahead_k; E4: never more than zr_e_pin_open_k of the opening's height or width (it stays inside the
## lit opening), never under zr_e_pin_floor_px. Pure.
static func pin_px(cfg: CityConfig, r: Rect2, st: StringName, close: bool = false) -> float:
	var px: float = clampf(r.size.y * cfg.zr_e_pin_k, cfg.zr_e_pin_px.x, cfg.zr_e_pin_px.z if close else cfg.zr_e_pin_px.y)
	if st == NetrunStreetInk.STATE_AHEAD:
		px *= cfg.zr_e_pin_ahead_k
	px = minf(px, minf(r.size.x, r.size.y) * cfg.zr_e_pin_open_k)
	return maxf(px, cfg.zr_e_pin_floor_px)


## Netrun E4: a pin's centre in opening `r` for a pin `px` big: on its lower front edge, zr_e_pin_inset_k x px in from the
## bottom-left corner (inside the lit opening, never above the roofline). Pure.
static func pin_at(cfg: CityConfig, r: Rect2, px: float) -> Vector2:
	return Vector2(r.position.x + px * cfg.zr_e_pin_inset_k, r.end.y - px * cfg.zr_e_pin_inset_k)


## Netrun E4: a next room's number tag rect in its opening `r`: zr_e_num_px.x square, zr_e_num_inset_px in from the
## bottom-right corner (no larger than the opening's height). Pure.
static func num_rect(cfg: CityConfig, r: Rect2) -> Rect2:
	var sz: float = minf(cfg.zr_e_num_px.x, maxf(r.size.y - cfg.zr_e_num_inset_px * 2.0, cfg.zr_e_pin_floor_px))
	return Rect2(Vector2(r.end.x - sz - cfg.zr_e_num_inset_px, r.end.y - sz - cfg.zr_e_num_inset_px), Vector2(sz, sz))


## Netrun E4: the vault chip's size (THE VAULT in the mono face at zr_e_vault_chip_px.y, padded .x). Pure.
static func vault_chip_size(cfg: CityConfig) -> Vector2:
	var fs: int = roundi(cfg.zr_e_vault_chip_px.y)
	var w: float = Palette.mono().get_string_size(TranslationServer.translate(LABEL_VAULT), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return Vector2(w, float(fs)) + Vector2.ONE * cfg.zr_e_vault_chip_px.x * 2.0


## Netrun E: the pins (pure, deterministic): id -> {at, px, fp} for `rooms` (marks_of's records, `rect` the opening), in
## PLACE_RANK order (then layer, then id). Each pin sits in its own opening (pin_at, never moved out); one whose footprint
## comes within zr_b4_sticker_gap_px of one placed before shrinks by zr_e_pin_shrink_k steps to zr_e_pin_px.x; still crowded,
## an ahead pin is left out (the loud states always show). `nums` (pick_numbers) adds each next room's number tag (reserved
## nums: [{id, n, rect}]); `close` with zr_e_tags_close_only (or always without it) the type tag under a next or hovered
## pin (reserved tags), and the vault's label slot (reserved vault_label).
static func place_pins(cfg: CityConfig, rooms: Array, nums: Dictionary, close: bool, reserved: Dictionary = {}) -> Dictionary:
	var order: Array = rooms.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = _rank(a)
		var rb: int = _rank(b)
		if ra != rb:
			return ra < rb
		if int(a["layer"]) != int(b["layer"]):
			return int(a["layer"]) < int(b["layer"])
		return int(a["id"]) < int(b["id"]))
	var placed: Array[Rect2] = []
	var out: Dictionary = {}
	var tags_on: bool = (close or not cfg.zr_e_tags_close_only) and cfg.zr_e_room_tags  # A-195 (1): none by default
	for rm: Dictionary in order:
		var r: Rect2 = rm["rect"]
		var st: StringName = rm["state"]
		var px: float = pin_px(cfg, r, st, close)
		var min_px: float = minf(px, cfg.zr_e_pin_px.x * (cfg.zr_e_pin_ahead_k if st == NetrunStreetInk.STATE_AHEAD else 1.0))
		var ok := false
		var c := Vector2.ZERO
		var f := 0.0
		while true:
			c = pin_at(cfg, r, px)
			f = _pin_fp(cfg, rm, px)
			if _free(cfg, foot_rect(c, f), placed):
				ok = true
				break
			if px <= min_px + 0.001:
				break
			px = maxf(px * cfg.zr_e_pin_shrink_k, min_px)
		if not ok and st == NetrunStreetInk.STATE_AHEAD:
			continue
		placed.append(foot_rect(c, f))
		out[int(rm["id"])] = {"at": c, "px": px, "fp": f}
		if nums.has(int(rm["id"])):
			var nr: Rect2 = num_rect(cfg, r)
			placed.append(nr)
			var ns: Array = reserved.get("nums", [])
			ns.append({"id": int(rm["id"]), "n": int(nums[int(rm["id"])]), "rect": nr})
			reserved["nums"] = ns
		if tags_on and (st == NetrunStreetInk.STATE_NEXT or st == NetrunStreetInk.STATE_HOVERED):
			var word: String = tag_word(String(rm.get("kind", "")))
			if word != "":
				var fs: int = roundi(cfg.zr_b4_tag_px.x)
				var w: float = Palette.mono().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				var tr_ := Rect2(Vector2(c.x - f, c.y - f - cfg.zr_b4_tag_px.y - fs), Vector2(w, float(fs)))  # over the pin, inside the room
				if cfg.zr_e_tag_above:
					# E8: the room's name above its opening, centred on it
					tr_ = Rect2(Vector2(r.get_center().x - w * 0.5, r.position.y - cfg.zr_b4_tag_px.y - float(fs)), Vector2(w, float(fs)))
					for k in TAG_TRIES:  # E9: a neighbour's name already there: one line up
						if _free(cfg, tr_, placed):
							break
						tr_.position.y -= float(fs) + cfg.zr_b4_tag_px.y
				placed.append(tr_)
				var tags: Array = reserved.get("tags", [])
				tags.append({"id": int(rm["id"]), "state": st, "word": word, "rect": tr_})
				reserved["tags"] = tags
		if bool(rm.get("vault", false)) and cfg.zr_e_room_tags:
			var lr: Rect2 = vault_label_slot(cfg, c, f, placed, Rect2(), vault_chip_size(cfg))
			placed.append(lr)
			reserved["vault_label"] = lr
	return out


## Netrun E: a pin's footprint radius (pin `px`): as footprint, at the pin's size.
static func _pin_fp(cfg: CityConfig, rm: Dictionary, px: float) -> float:
	var st: StringName = rm["state"]
	var w: float = ring_w(cfg, st)
	var f: float = px * 0.5 + w
	if st == NetrunStreetInk.STATE_HOVERED:
		f += w * (HOVER_RING_AT - 0.5)
	f += cfg.zr_b4_shadow_px * 0.5
	if bool(rm.get("vault", false)):
		f += cfg.zr_b4_vault_ring_px + cfg.zr_b4_vault_ring_w_px
	return f


## The sticker size (px) for room rect `r` in state `st`: zr_b4_sticker_k of its height, clamped to [zr_b4_sticker_min_px,
## zr_b4_sticker_max_px] (the far layers never shrink under the minimum); ahead and cut-off rooms zr_b4_small_k of that (round
## 3: the loud states read first). Pure.
static func sticker_px(cfg: CityConfig, r: Rect2, st: StringName = NetrunStreetInk.STATE_NEXT) -> float:
	var px: float = clampf(r.size.y * cfg.zr_b4_sticker_k, cfg.zr_b4_sticker_min_px, cfg.zr_b4_sticker_max_px)
	if st == NetrunStreetInk.STATE_AHEAD or st == NetrunStreetInk.STATE_CUT:
		px *= cfg.zr_b4_small_k
	return px


## The state ring's width px (zr_b4_ring_w_px: loud, ahead, cut off). Pure.
static func ring_w(cfg: CityConfig, st: StringName) -> float:
	match st:
		NetrunStreetInk.STATE_AHEAD:
			return cfg.zr_b4_ring_w_px.y
		NetrunStreetInk.STATE_CUT:
			return cfg.zr_b4_ring_w_px.z
	return cfg.zr_b4_ring_w_px.x


## The radius px of room `rm`'s sticker footprint: the sticker, its state ring (the hovered room's pink ring outside it), the
## dark under-shadow, and for the vault its red ring. Pure.
static func footprint(cfg: CityConfig, rm: Dictionary) -> float:
	var st: StringName = rm["state"]
	var w: float = ring_w(cfg, st)
	var f: float = sticker_px(cfg, rm["rect"], st) * 0.5 + w
	if st == NetrunStreetInk.STATE_HOVERED:
		f += w * (HOVER_RING_AT - 0.5)
	f += cfg.zr_b4_shadow_px * 0.5
	if bool(rm.get("vault", false)):
		f += cfg.zr_b4_vault_ring_px + cfg.zr_b4_vault_ring_w_px
	return f


## The square a footprint of radius `f` centred on `c` covers. Pure.
static func foot_rect(c: Vector2, f: float) -> Rect2:
	return Rect2(c - Vector2(f, f), Vector2(f, f) * 2.0)


static func _rank(rm: Dictionary) -> int:
	if bool(rm.get("vault", false)) and int(PLACE_RANK.get(StringName(rm["state"]), 9)) > int(PLACE_RANK[&"vault"]):
		return int(PLACE_RANK[&"vault"])
	return int(PLACE_RANK.get(StringName(rm["state"]), 9))


## Where each room's sticker goes (pure, deterministic): id -> centre. Each starts on its lintel (sticker_at); one whose
## footprint comes within zr_b4_sticker_gap_px of a footprint already placed (PLACE_RANK order) is nudged out in rings of
## zr_b4_sticker_step_k x its size along NUDGE_DIRS (at most zr_b4_sticker_tries rings), then straight up or down the facade
## (at most zr_b4_sticker_climb steps), to the first free spot inside `bounds` (the view's safe rect; no area = anywhere);
## none free: its own spot. Round 4: what is placed reserves room before the quieter stickers go: a next or hovered room's
## type tag under its sticker (tag_rect) and THE VAULT label beside the vault's ring (vault_label_slot); `reserved` receives
## them (tags: [{id, state, word, rect}], vault_label: Rect2).
static func place_stickers(cfg: CityConfig, rooms: Array, bounds: Rect2 = Rect2(), reserved: Dictionary = {}) -> Dictionary:
	var order: Array = rooms.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = _rank(a)
		var rb: int = _rank(b)
		if ra != rb:
			return ra < rb
		if int(a["layer"]) != int(b["layer"]):
			return int(a["layer"]) < int(b["layer"])
		return int(a["id"]) < int(b["id"]))
	var placed: Array[Rect2] = []
	var out: Dictionary = {}
	for rm: Dictionary in order:
		var r: Rect2 = rm["rect"]
		var st: StringName = rm["state"]
		var px: float = sticker_px(cfg, r, st)
		var f: float = footprint(cfg, rm)
		var home: Vector2 = sticker_at(cfg, r, st)
		var tries: Array[Vector2] = [home]
		var step: float = px * cfg.zr_b4_sticker_step_k
		for ring in range(1, maxi(cfg.zr_b4_sticker_tries, 0) + 1):
			for d: Vector2 in NUDGE_DIRS:
				tries.append(home + d * step * float(ring))
		for k in range(maxi(cfg.zr_b4_sticker_tries, 0) + 1, maxi(cfg.zr_b4_sticker_tries, 0) + maxi(cfg.zr_b4_sticker_climb, 0) + 1):
			tries.append(home + Vector2.UP * step * float(k))
			tries.append(home + Vector2.DOWN * step * float(k))
		var pick: Vector2 = home
		for c: Vector2 in tries:
			if _free(cfg, foot_rect(c, f), placed) and (not bounds.has_area() or bounds.encloses(foot_rect(c, f))):
				pick = c
				break
		placed.append(foot_rect(pick, f))
		out[int(rm["id"])] = pick
		if st == NetrunStreetInk.STATE_NEXT or st == NetrunStreetInk.STATE_HOVERED:
			var word: String = tag_word(String(rm.get("kind", "")))
			if word != "":
				var tr_: Rect2 = tag_rect(cfg, pick, f, word)
				placed.append(tr_)
				var tags: Array = reserved.get("tags", [])
				tags.append({"id": int(rm["id"]), "state": st, "word": word, "rect": tr_})
				reserved["tags"] = tags
		if bool(rm.get("vault", false)):
			var lr: Rect2 = vault_label_slot(cfg, pick, f, placed, bounds)
			placed.append(lr)
			reserved["vault_label"] = lr
	return out


## The room-type word of node kind `kind` for its tag (BWords.node_word; the final rack's tag reads SERVER RACK, as the
## street names it); "" for an unknown kind. Pure.
static func tag_word(kind: String) -> String:
	if kind == "":
		return ""
	return BWords.node_word(StreetNodeState.T_RACK if kind == StreetNodeState.T_BOSS else kind)


## The type tag's rect under a sticker (centre `c`, footprint radius `f`): the word at zr_b4_tag_px.x in the mono face,
## centred, zr_b4_tag_px.y under the footprint. Pure.
static func tag_rect(cfg: CityConfig, c: Vector2, f: float, word: String) -> Rect2:
	var fs: int = roundi(cfg.zr_b4_tag_px.x)
	var w: float = Palette.mono().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return Rect2(Vector2(c.x - w * 0.5, c.y + f + cfg.zr_b4_tag_px.y), Vector2(w, float(fs)))


static func _free(cfg: CityConfig, fr: Rect2, placed: Array[Rect2]) -> bool:
	var g: Rect2 = fr.grow(cfg.zr_b4_sticker_gap_px)
	for p: Rect2 in placed:
		if g.intersects(p):
			return false
	return true


## Where room rect `r`'s sticker sits (its centre) in state `st`: over the room's lintel, zr_b4_sticker_lift_px above the rect,
## so the lit room stays in sight under it (B4: stickers on the lintels). Pure.
static func sticker_at(cfg: CityConfig, r: Rect2, st: StringName = NetrunStreetInk.STATE_NEXT) -> Vector2:
	return Vector2(r.get_center().x, r.position.y - sticker_px(cfg, r, st) * 0.5 - cfg.zr_b4_sticker_lift_px)


## THE VAULT label's rect (pure): attached to the vault's ring (centre `c`, footprint radius `f`): the first VAULT_LABEL_DIRS
## slot (above, under the beam; then below-left, ...), ring by ring further out, inside `bounds` (when it has an area) and
## clear of every rect in `placed` (the stickers and tags placed so far) by zr_b4_sticker_gap_px. It may lie over dashed
## links (its dark under-stroke keeps it legible). None free: the first below-left slot.
static func vault_label_slot(cfg: CityConfig, c: Vector2, f: float, placed: Array[Rect2], bounds: Rect2 = Rect2(),
		size: Vector2 = Vector2.ZERO) -> Rect2:
	var sz: Vector2 = size if size != Vector2.ZERO else label_size(cfg, LABEL_VAULT)
	var gap: float = cfg.zr_b4_sticker_gap_px
	for ring in VAULT_LABEL_RINGS + 1:
		for d: Vector2 in VAULT_LABEL_DIRS:
			var lr := _slot(c, f, d, sz, 2.0 * gap + ring * sz.y * VAULT_LABEL_STEP_K)  # clear by the gap after _free grows it
			if (not bounds.has_area() or bounds.encloses(lr)) and _free(cfg, lr, placed):
				return lr
	return _slot(c, f, VAULT_LABEL_DIRS[1], sz, 2.0 * gap)


## A `sz` rect beside the footprint square (half side `f`) round `c` in direction `d` (axis: centred on that side; diagonal:
## its near corner on the square's corner), `out` px further out. Pure.
static func _slot(c: Vector2, f: float, d: Vector2, sz: Vector2, out: float) -> Rect2:
	var s := Vector2(signf(d.x), signf(d.y))
	var centre: Vector2 = c + s * (f + out) + Vector2(s.x * sz.x * 0.5, s.y * sz.y * 0.5)
	return Rect2(centre - sz * 0.5, sz)


## True when any polyline of `lines` (PackedVector2Array each) enters rect `r`. Pure.
static func hits_lines(r: Rect2, lines: Array) -> bool:
	var corners: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for pts: PackedVector2Array in lines:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			if r.has_point(a) or r.has_point(b):
				return true
			for k in 4:
				if Geometry2D.segment_intersects_segment(a, b, corners[k], corners[(k + 1) % 4]) != null:
					return true
	return false


## The size px of pencil word `word` (translated) at zr_b4_label_px. Pure (the font is a static resource).
static func label_size(cfg: CityConfig, word: String) -> Vector2:
	var fs: int = roundi(cfg.zr_b4_label_px)
	return Vector2(Palette.pencil().get_string_size(TranslationServer.translate(word), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, float(fs))


## The road ticks placed clear (pure): `ticks` [{p: Vector2 (the road point), layer: int (1-based)}] -> the same with `label`
## (the L word's rect): under the tick, else beside that spot (right, then left), stepped down the road zr_b4_tick_px.y at a
## time (at most zr_b4_tick_clear_tries), to the first spot clear of every sticker footprint and link of `marks` (marks_of's
## result), the vault label, the type tags and the earlier ticks' labels; none clear: under the tick.
static func clear_ticks(cfg: CityConfig, ticks: Array, marks: Dictionary) -> Array[Dictionary]:
	var keep: Array[Rect2] = []
	for rm: Dictionary in marks.get("rooms", []):
		keep.append(foot_rect(rm["at"], float(rm["fp"])))
	if marks.has("vault_label"):
		keep.append(marks["vault_label"])
	for tg: Dictionary in marks.get("tags", []):
		keep.append(tg["rect"])
	var lines: Array = []
	for e: Dictionary in marks.get("links", []):
		lines.append(e.get("pts", PackedVector2Array()))
	var gap: float = cfg.zr_b4_sticker_gap_px
	var fs: int = roundi(cfg.zr_b4_tick_px.y)
	var mono: Font = Palette.mono()
	var out: Array[Dictionary] = []
	for t: Dictionary in ticks:
		var p: Vector2 = t["p"]
		var word: String = ""  # A-186 (5): no layer numbers, the tick is a bare mark
		var tw: float = mono.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var home := Rect2(Vector2(p.x - tw * 0.5, p.y), Vector2(tw, float(fs)))
		var pick: Rect2 = home
		var found := false
		for i in maxi(cfg.zr_b4_tick_clear_tries, 0) + 1:
			for dx: float in [0.0, tw + gap, -(tw + gap)]:
				var lr := Rect2(home.position + Vector2(dx, cfg.zr_b4_tick_px.y * i), home.size)
				if _free(cfg, lr, keep) and not hits_lines(lr.grow(gap), lines):
					pick = lr
					found = true
					break
			if found:
				break
		keep.append(pick)
		out.append({"p": p, "layer": int(t["layer"]), "label": pick})
	return out


## The points of the link from `a` to `b`: a quadratic curve bowed up by zr_b4_curve_k of its length. Pure.
static func curve(cfg: CityConfig, a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c: Vector2 = (a + b) * 0.5 + Vector2.UP * a.distance_to(b) * cfg.zr_b4_curve_k
	for i in CURVE_STEPS + 1:
		var t: float = float(i) / float(CURVE_STEPS)
		out.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return out


func _draw() -> void:
	if data.is_empty():
		return
	var cfg: CityConfig = CityView3D.CONFIG
	var shadow: Color = NetrunStreetInk.STROKE_SHADOW
	var en: bool = bool(data.get("e", false))
	# leader lines from a nudged sticker back to its room (B4; E pins never move out of their room)
	for rm: Dictionary in ([] if en else data.get("rooms", [])):
		var r: Rect2 = rm["rect"]
		var st: StringName = rm["state"]
		var home: Vector2 = sticker_at(cfg, r, st)
		var at: Vector2 = rm.get("at", home)
		if at.distance_to(home) > 1.0:
			var col: Color = Color(NetrunStreetInk.color_of(st), NetrunStreetInk.CUT_HATCH_ALPHA)
			var foot := Vector2(r.get_center().x, r.position.y)
			var from: Vector2 = at + (foot - at).normalized() * float(rm.get("fp", 0.0))
			draw_line(from, foot, shadow, cfg.zr_b4_shadow_px, true)
			draw_line(from, foot, col, cfg.zr_b4_ring_w_px.z, true)
	# links: under-shadow, then the stroke, from footprint rim to footprint rim
	for e: Dictionary in data.get("links", []):
		var st: StringName = e["state"]
		var pts: PackedVector2Array = e.get("pts", _trimmed(curve(cfg, e["a"], e["b"]), float(e.get("ra", 0.0)), float(e.get("rb", 0.0))))
		if pts.size() < 2:
			continue
		var w: float = _stroke_w(cfg, st)
		var col: Color = NetrunStreetInk.color_of(st)
		if en and bool(data.get("stage", false)):
			# E12: the route as part of the place: next / hovered heavy, the walked line thin and dim (lamp off), ahead dashed
			var sw: Vector4 = cfg.zr_e_stage_link_px
			var lw: float = sw.x if st == NetrunStreetInk.STATE_WALKED else (sw.y if st == NetrunStreetInk.STATE_NEXT else
				(sw.z if st == NetrunStreetInk.STATE_HOVERED else sw.w))
			var lc: Color = col
			if st == NetrunStreetInk.STATE_WALKED:
				lc = Color(col * cfg.zr_e_stage_walked_k, 1.0)
			if NetrunStreetInk.is_dashed(st):
				_dashed(pts, shadow, lw + cfg.zr_b4_shadow_px, cfg.zr_b4_dash_px)
				_dashed(pts, lc, lw, cfg.zr_b4_dash_px)
			else:
				draw_polyline(pts, shadow, lw + cfg.zr_b4_shadow_px, true)
				draw_polyline(pts, lc, lw, true)
			if (st == NetrunStreetInk.STATE_NEXT or st == NetrunStreetInk.STATE_HOVERED) and pts.size() >= 3:
				# an arrowhead into the fork room
				var tip: Vector2 = pts[pts.size() - 1]
				var dv: Vector2 = (tip - pts[maxi(pts.size() - 4, 0)]).normalized()
				var tb: Vector2 = e.get("b", tip)
				if tb.distance_to(tip) > 1.0:
					dv = (tb - tip).normalized()  # into the target's pin
				var ah: float = cfg.zr_e_stage_arrow_px
				var head := PackedVector2Array([tip + dv * ah * 0.35, tip - dv * ah + dv.orthogonal() * ah * 0.6,
					tip - dv * ah - dv.orthogonal() * ah * 0.6])
				var sh := PackedVector2Array()
				for hp in head:
					sh.append(hp + (hp - tip).normalized() * cfg.zr_b4_shadow_px * 0.5)
				draw_colored_polygon(sh, shadow)
				draw_colored_polygon(head, lc)
			continue
		if en and cfg.zr_e_pen_links:
			continue  # A-186 (4): the wax pen draws it (_lay_pen)
		if en:
			# E: a link with no catwalk is a thin cable in its state colour
			draw_polyline(pts, Color(shadow, cfg.zr_e_cable_a), cfg.zr_e_cable_w_px + cfg.zr_b4_shadow_px, true)
			draw_polyline(pts, Color(col, cfg.zr_e_cable_a), cfg.zr_e_cable_w_px, true)
			continue
		if NetrunStreetInk.is_dashed(st):
			_dashed(pts, shadow, w + cfg.zr_b4_shadow_px, cfg.zr_b4_dash_px)
			_dashed(pts, col, w, cfg.zr_b4_dash_px)
		else:
			draw_polyline(pts, shadow, w + cfg.zr_b4_shadow_px, true)
			draw_polyline(pts, col, w, true)
	# frames: orange round a next room; the hovered one the key's swatch, a plain pink outline. E6 (A-186 7): every room's
	# projected opening in its state colour (frame_of), the cut-off ones crossed out
	if bool(data.get("e", false)):
		for rm: Dictionary in data.get("rooms", []):
			if rm.has("quad"):
				_quad_frame(cfg, rm["quad"], frame_of(cfg, rm["state"]), shadow)
		for cq in data.get("cut_quads", []):
			_quad_frame(cfg, cq, frame_of(cfg, NetrunStreetInk.STATE_CUT), shadow)
	for rm: Dictionary in data.get("rooms", []):
		var st: StringName = rm["state"]
		var r: Rect2 = rm["rect"]
		if rm.has("quad") and bool(data.get("e", false)):
			continue
		if st == NetrunStreetInk.STATE_NEXT or st == NetrunStreetInk.STATE_HOVERED:
			var w: float = cfg.zr_b4_ring_w_px.x * 0.75
			draw_rect(r, shadow, false, w + cfg.zr_b4_shadow_px)
			draw_rect(r, NetrunStreetInk.color_of(st), false, w)
	for rm: Dictionary in data.get("rooms", []):
		if bool(data.get("stage", false)) and plated(rm):
			continue  # R2c: a room with a name plate (the stage draws it) carries no type icon too
		_sticker(cfg, rm)
	# E: the next rooms' number tags (the pick keys), orange squares with the digit
	var numf: Font = Palette.mono()
	var nfs: int = roundi(cfg.zr_e_num_px.y)
	for nm: Dictionary in data.get("nums", []):
		var nr: Rect2 = nm["rect"]
		draw_rect(nr.grow(cfg.zr_b4_shadow_px * 0.5), shadow)
		draw_rect(nr, NetrunStreetInk.NEXT)
		var word: String = str(int(nm["n"]))
		var ww: float = numf.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs).x
		draw_string(numf, Vector2(nr.get_center().x - ww * 0.5, nr.get_center().y + nfs * 0.35), word, HORIZONTAL_ALIGNMENT_LEFT, -1,
			nfs, shadow)
	# E6: the next rooms the frame leaves out: a pen arrow at the frame edge pointing at the room, its number beside it
	for eg: Dictionary in data.get("edges", []):
		var ea: Vector2 = eg["at"]
		var ed: Vector2 = eg["dir"]
		var ecol: Color = NetrunStreetInk.color_of(StringName(eg["state"]))
		var tip: Vector2 = ea + ed * cfg.zr_e_edge_arrow_px.x * 0.5
		var tail: Vector2 = ea - ed * cfg.zr_e_edge_arrow_px.x * 0.5
		var hd: float = cfg.zr_e_edge_arrow_px.y
		var head := PackedVector2Array([tip - ed.rotated(0.5) * hd, tip, tip - ed.rotated(-0.5) * hd])
		for pass_i in 2:
			var pc: Color = shadow if pass_i == 0 else ecol
			var pw: float = cfg.zr_e_frame_w_px + (cfg.zr_b4_shadow_px if pass_i == 0 else 0.0)
			draw_line(tail, tip, pc, pw, true)
			draw_polyline(head, pc, pw, true)
		var nsz := Vector2(cfg.zr_e_num_px.x, cfg.zr_e_num_px.x)
		var nr2 := Rect2(tail - ed * nsz.x * 0.75 - nsz * 0.5, nsz)
		draw_rect(nr2.grow(cfg.zr_b4_shadow_px * 0.5), shadow)
		draw_rect(nr2, ecol)
		var ew: String = str(int(eg["n"]))
		var eww: float = numf.get_string_size(ew, HORIZONTAL_ALIGNMENT_LEFT, -1, nfs).x
		draw_string(numf, Vector2(nr2.get_center().x - eww * 0.5, nr2.get_center().y + nfs * 0.35), ew, HORIZONTAL_ALIGNMENT_LEFT, -1,
			nfs, shadow)


	# E9: the hover card's leader to its room (a dark under-stroke, the hovered ink)
	if data.has("leader"):
		var ld: PackedVector2Array = data["leader"]
		var lw: float = CityView3D.CONFIG.zr_e_leader_px
		if bool(data.get("stage", false)):
			# E12: a thin dashed line in the card's neutral ink (no route colour), a dot on the room
			var sl: Vector2 = cfg.zr_e_stage_leader_px
			_dashed(ld, shadow, sl.x + cfg.zr_b4_shadow_px, Vector2(sl.y, sl.y))
			_dashed(ld, Palette.TEXT_MID, sl.x, Vector2(sl.y, sl.y))
			draw_circle(ld[0], sl.x * 2.0, Palette.TEXT_MID)
		else:
			draw_polyline(ld, shadow, lw + cfg.zr_b4_shadow_px, true)
			draw_polyline(ld, NetrunStreetInk.HOVERED, lw, true)
	# the type tags under the next and hovered stickers, in the state's colour
	var mono_tag: Font = Palette.mono()
	var tfs: int = roundi(cfg.zr_b4_tag_px.x)
	for tg: Dictionary in data.get("tags", []):
		var tr_: Rect2 = tg["rect"]
		var tat := Vector2(tr_.position.x, tr_.end.y - mono_tag.get_descent(tfs))
		draw_string_outline(mono_tag, tat, tg["word"], HORIZONTAL_ALIGNMENT_LEFT, -1, tfs, roundi(cfg.zr_b4_shadow_px * 2.0), shadow)
		draw_string(mono_tag, tat, tg["word"], HORIZONTAL_ALIGNMENT_LEFT, -1, tfs, NetrunStreetInk.color_of(StringName(tg["state"])))
	# the vault's red ring round its sticker alone, its label beside the ring (a heavy dark under-stroke: it may lie on dashes)
	var pen: Font = Palette.pencil()
	var lp: int = roundi(cfg.zr_b4_label_px)
	if data.has("vault_at"):
		var vc: Vector2 = data["vault_at"]
		var vw: float = cfg.zr_b4_vault_ring_w_px
		var rr: float = float(data["vault_fp"]) - vw * 0.5
		draw_arc(vc, rr, VAULT_START, VAULT_START + TAU + VAULT_OVERSHOOT, RING_SEGS, shadow, vw + cfg.zr_b4_shadow_px, true)
		draw_arc(vc, rr, VAULT_START, VAULT_START + TAU + VAULT_OVERSHOOT, RING_SEGS,
			NetrunStreetInk.TARGET_E if en else NetrunStreetInk.LABEL_TARGET, vw, true)
		if false and data.has("vault_label") and en:  # PTS1 NR11: no THE VAULT label beside the ring
			# E4 (alt_E3): the cyan chip, not the red pencil
			var cr: Rect2 = data["vault_label"]
			var cfs: int = roundi(cfg.zr_e_vault_chip_px.y)
			var mf: Font = Palette.mono()
			draw_rect(cr.grow(cfg.zr_b4_shadow_px * 0.5), shadow)
			draw_rect(cr, NetrunStreetInk.CUT_FILL)
			draw_rect(cr, NetrunStreetInk.TARGET_E, false, cfg.zr_e_vault_chip_px.z)
			draw_string(mf, Vector2(cr.position.x + cfg.zr_e_vault_chip_px.x, cr.end.y - cfg.zr_e_vault_chip_px.x - mf.get_descent(cfs)),
				tr(LABEL_VAULT), HORIZONTAL_ALIGNMENT_LEFT, -1, cfs, NetrunStreetInk.TARGET_E)
		elif false and data.has("vault_label"):
			var lr: Rect2 = data["vault_label"]
			_label(pen, lp, tr(LABEL_VAULT), Vector2(lr.get_center().x, lr.end.y - pen.get_descent(lp)), NetrunStreetInk.LABEL_TARGET,
				roundi(cfg.zr_b4_vault_label_stroke_px))
	if data.has("you") and en:
		var eyr: Rect2 = data["you"]
		_label(pen, lp, tr(LABEL_YOU), Vector2(eyr.get_center().x, eyr.end.y + lp), NetrunStreetInk.LABEL_WALKED)  # E: under the room
	elif data.has("you"):
		var yr: Rect2 = data["you"]
		var ys: Vector2 = _at_of(data, yr, cfg)
		_label(pen, lp, tr(LABEL_YOU), Vector2(ys.x, ys.y - sticker_px(cfg, yr) * 0.5 - lp * 0.25), NetrunStreetInk.LABEL_WALKED)
	if data.has("jack_in") and en:
		var ejr: Rect2 = data["jack_in"]
		_label(pen, lp, tr(LABEL_JACK_IN), Vector2(ejr.get_center().x, ejr.end.y + lp), NetrunStreetInk.LABEL_WALKED)
	elif data.has("jack_in"):
		var jr: Rect2 = data["jack_in"]
		var jw: float = pen.get_string_size(tr(LABEL_JACK_IN), HORIZONTAL_ALIGNMENT_LEFT, -1, lp).x
		_label(pen, lp, tr(LABEL_JACK_IN), Vector2(jr.position.x - jw * 0.5 - cfg.zr_b4_sticker_lift_px * 2.0, jr.end.y), NetrunStreetInk.LABEL_WALKED)
	# the road ticks L1..Ln last, over the nodes; a label stepped clear hangs on a line from the tick's foot
	var mono: Font = Palette.mono()
	var fs: int = roundi(cfg.zr_b4_tick_px.y)
	for t: Dictionary in data.get("ticks", []):
		var p: Vector2 = t["p"]
		var h: float = cfg.zr_b4_tick_px.x
		var lr: Rect2 = t.get("label", Rect2(p, Vector2.ZERO))
		var low := Vector2(clampf(p.x, lr.position.x, lr.end.x), clampf(p.y, lr.position.y, lr.end.y))
		for pair: Array in [[shadow, cfg.zr_b4_ring_w_px.x], [NetrunStreetInk.ROAD_TICK, cfg.zr_b4_ring_w_px.y]]:
			draw_line(p, p - Vector2(0, h), pair[0], pair[1])
			if low.distance_to(p) > 1.0:
				draw_line(p, low, pair[0], pair[1])


## The placed sticker centre of the room whose rect is `r` (its own lintel spot when not listed).
func _at_of(d: Dictionary, r: Rect2, cfg: CityConfig) -> Vector2:
	for rm: Dictionary in d.get("rooms", []):
		if (rm["rect"] as Rect2) == r:
			return rm.get("at", sticker_at(cfg, r, rm["state"]))
	return sticker_at(cfg, r)


## Polyline `pts` with `ra` px cut off its start and `rb` px off its end (a link starts and ends at the stickers' rims). Pure.
static func _trimmed(pts: PackedVector2Array, ra: float, rb: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() < 2:
		return out
	var a: Vector2 = pts[0]
	var b: Vector2 = pts[pts.size() - 1]
	for p in pts:
		if p.distance_to(a) >= ra and p.distance_to(b) >= rb:
			out.append(p)
	return out


func _draw_beam() -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	if cfg.zr_b4_vault_beam_on and data.has("vault_at"):
		var a: Vector2 = data["vault_at"]
		var tl: float = deg_to_rad(cfg.zr_b4_beam_tilt_deg)
		_beam(cfg, {"a": a, "b": a + Vector2(sin(tl), -cos(tl)) * cfg.zr_b4_beam_len_px})


func _beam(cfg: CityConfig, bm: Dictionary) -> void:
	var a: Vector2 = bm["a"]
	var b: Vector2 = bm["b"]
	var d: Vector2 = b - a
	if d.length() < 1.0:
		return
	var n: Vector2 = Vector2(-d.y, d.x).normalized()
	var w0: float = cfg.zr_b4_beam_w_px.x * 0.5
	var w1: float = cfg.zr_b4_beam_w_px.y * 0.5
	var bc: int = cfg.zr_e_beam_col if bool(data.get("e", false)) else cfg.zr_b4_beam_col
	var col: Color = cfg.zr_beam_colors[clampi(bc, 0, cfg.zr_beam_colors.size() - 1)]
	var hot := Color(col, cfg.zr_b4_beam_alpha)
	var off := Color(col, 0.0)
	# the flanks: transparent at the edge, the core colour at the centre line, gone at the far end
	for sd: float in [-1.0, 1.0]:
		var pts := PackedVector2Array([a, a + n * w0 * sd, b + n * w1 * sd, b])
		var cols := PackedColorArray([hot, off, off, off])
		_beam_ci.draw_polygon(pts, cols)
	var core := PackedVector2Array([a - n * w0 * 0.3, a + n * w0 * 0.3, b + n * w1 * 0.15, b - n * w1 * 0.15])
	_beam_ci.draw_polygon(core, PackedColorArray([hot, hot, off, off]))


func _stroke_w(cfg: CityConfig, st: StringName) -> float:
	match st:
		NetrunStreetInk.STATE_WALKED:
			return cfg.zr_b4_stroke_px.x
		NetrunStreetInk.STATE_NEXT:
			return cfg.zr_b4_stroke_px.y
		NetrunStreetInk.STATE_HOVERED:
			return cfg.zr_b4_stroke_px.z
	return cfg.zr_b4_stroke_px.w


## A dashed polyline along `pts`: `dash` (x on, y off) px.
func _dashed(pts: PackedVector2Array, col: Color, w: float, dash: Vector2) -> void:
	var on := true
	var left: float = dash.x
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var seg: float = a.distance_to(b)
		var pos := 0.0
		while pos < seg:
			var step: float = minf(left, seg - pos)
			var p0: Vector2 = a.lerp(b, pos / seg)
			var p1: Vector2 = a.lerp(b, (pos + step) / seg)
			if on:
				draw_line(p0, p1, col, w, true)
			pos += step
			left -= step
			if left <= 0.0:
				on = not on
				left = dash.x if on else dash.y


## Room `rm`'s sticker by state: the kind's sticker in a state ring over the dark under-shadow (the hovered option keeps its
## orange next ring, the pink hover ring round it); cut off (round 4: it must not read as a faint ahead room): a dark disc, the
## grey `past` sticker dimmed in it, a thin cut-grey ring, crossed out with a grease-pencil X in NetrunStreetInk.CUT.
## R2c: whether the kit stage names room `rm` with a plate (the current room, the next rooms, the hovered room and the
## vault; NetrunKitCompose._plate): such a room draws no type icon. Pure.
static func plated(rm: Dictionary) -> bool:
	var st: StringName = rm["state"]
	return bool(rm.get("cur", false)) or bool(rm.get("vault", false)) or st == NetrunStreetInk.STATE_NEXT \
		or st == NetrunStreetInk.STATE_HOVERED


func _sticker(cfg: CityConfig, rm: Dictionary) -> void:
	var st: StringName = rm["state"]
	var r: Rect2 = rm["rect"]
	var px: float = float(rm.get("px", sticker_px(cfg, r, st)))
	var c: Vector2 = rm.get("at", sticker_at(cfg, r, st))
	var kind: String = String(rm["kind"])
	if kind == StreetNodeState.T_BOSS:
		kind = StreetNodeState.T_RACK
	var cut: bool = st == NetrunStreetInk.STATE_CUT
	var hov: bool = st == NetrunStreetInk.STATE_HOVERED
	var tex: Texture2D = RouteOverlay.sticker_art(kind, cut)
	var w: float = ring_w(cfg, st)
	var rr: float = px * 0.5 + w * 0.5
	var shade: float = float(rm.get("fp", footprint(cfg, rm))) if not bool(rm.get("vault", false)) else footprint(cfg, {"state": st, "rect": r})
	if rm.has("px"):
		shade = _pin_fp(cfg, {"state": st}, px)  # E: the pin's own shadow (the vault ring is drawn round it)
	draw_circle(c, shade, NetrunStreetInk.CUT_FILL if cut else NetrunStreetInk.STROKE_SHADOW)
	draw_arc(c, rr, 0.0, TAU, RING_SEGS, NetrunStreetInk.NEXT if hov else NetrunStreetInk.color_of(st), w, true)
	if hov:
		draw_arc(c, px * 0.5 + w * HOVER_RING_AT, 0.0, TAU, RING_SEGS, NetrunStreetInk.HOVERED, w, true)
	var in_fx: bool = _fx.has(int(rm.get("id", -1))) and (_fx[int(rm.get("id", -1))] as StickerFx).state.is_active()
	if tex != null and not in_fx:
		var a: float = cfg.zr_b4_cut_sticker_a if cut else 1.0
		draw_texture_rect(tex, Rect2(c - Vector2(px, px) * 0.5, Vector2(px, px)), false, Color(Palette.NO_TINT, a))
	if cut:
		var k: float = px * 0.5 * CUT_X_K
		for arm: Array in [[Vector2(-k, -k), Vector2(k, k)], [Vector2(k, -k), Vector2(-k, k)]]:
			draw_line(c + arm[0], c + arm[1], NetrunStreetInk.STROKE_SHADOW, cfg.zr_b4_cut_x_px + cfg.zr_b4_shadow_px, true)
		for arm: Array in [[Vector2(-k, -k), Vector2(k, k)], [Vector2(k, -k), Vector2(-k, k)]]:
			draw_line(c + arm[0], c + arm[1], NetrunStreetInk.CUT, cfg.zr_b4_cut_x_px, true)


## A pencil word centred on `at` (its baseline), with the dark under-stroke (`stroke` px; 0: the pencil labels' default).
func _label(font: Font, fs: int, word: String, at: Vector2, col: Color, stroke: int = 0) -> void:
	var tw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(at.x - tw * 0.5, at.y)
	draw_string_outline(font, p, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, stroke if stroke > 0 else LABEL_STROKE,
		NetrunStreetInk.STROKE_SHADOW)
	draw_string(font, p, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## E6: a projected opening `q` (4 points) outlined in `fr` (frame_of: col, w, x) over a dark under-stroke; x: crossed out.
func _quad_frame(cfg: CityConfig, q: PackedVector2Array, fr: Dictionary, shadow: Color) -> void:
	if q.size() != 4:
		return
	var loop: PackedVector2Array = q.duplicate()
	loop.append(q[0])
	var w: float = float(fr["w"])
	var col: Color = fr["col"]
	draw_polyline(loop, Color(shadow, shadow.a * col.a), w + cfg.zr_b4_shadow_px, true)
	draw_polyline(loop, col, w, true)
	if bool(fr["x"]):
		draw_line(q[0], q[2], col, w, true)
		draw_line(q[1], q[3], col, w, true)
