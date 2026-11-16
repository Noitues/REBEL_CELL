class_name BStreetStage
extends RefCounted
## The Campaign B netrun street on art's staged street (S8a2; DECISIONS 2026-11-15 "netrun street view approved",
## A-126 "Keep the web" + pick-B variant B, A-127 zoom window). Pure view maths, no state: the web is drawn as
## generated, one street layer every PITCH_LOTS lots along the staged segment (CityZoomTarget, its length grown with
## the depth: 16 lots for an 8-layer street, 20 for the 10-layer HQ street), one room per story (the node's row) on the
## frontage line, on a floor the frame shows (CityZoomStage.node_floor). The street camera is art's
## (CityZoomRules.street_cam) slid along the segment so the current layer and its options are in frame. Only the
## current room and its options count toward the "at most 6 rooms" rule (A-127); the rest of the web is dimmed.

## Layer pitch along the street (lots). A-127: at most 2 lots keeps 3.5 layers inside the 8 % frame margins.
const PITCH_LOTS := 2.0
## Share of the frame width kept clear at each side (A-127, the 8 % margins).
const FRAME_MARGIN := 0.08
## The most rooms in full (A-127: the current room and its options only).
const MAX_FULL_ROOMS := 6
## Placeholder room size until art has room art: width (BU) and the share of a floor's height it fills.
const ROOM_W_BU := 2.6
const ROOM_FILL := 0.8

## Art's reference frame of the street camera (the zoom rules' 1080p tables).
const REF_VIEW := Vector2(1920, 1080)

## A room's ring state (bible 4.6 ring grammar: you / walked lime, next orange, ahead white, cut off grey).
enum Ring { YOU, WALKED, NEXT, AHEAD, CUT }


## The staged segment's length (lots) for a street `depth` layers deep.
static func segment_lots(depth: int) -> float:
	return depth * PITCH_LOTS


## How many layers the street camera shows inside its margins.
static func window_layers(cfg: CityConfig) -> float:
	return 2.0 * CityZoomFrame.half_width_lots(cfg) * (1.0 - 2.0 * FRAME_MARGIN) / PITCH_LOTS


## The layer index (0-based, into `s.layers`) of node `id`, -1 when it is not on the street.
static func layer_of(s: StreetState, id: int) -> int:
	for li in s.layers.size():
		for n in s.layers[li]:
			if (n as StreetNodeState).id == id:
				return li
	return -1


## The current layer (-1 before the first step).
static func cur_layer(s: StreetState) -> int:
	return -1 if s.pos < 0 else layer_of(s, s.pos)


## The layer (fractional) at the frame centre: the current layer near the left margin, its options and the layers
## ahead to the right; clamped so the frame never runs past either end of the street.
static func focus_layer(cfg: CityConfig, depth: int, cur: int) -> float:
	var lead: float = window_layers(cfg) * 0.5 - 0.5
	var hi: float = maxf(lead, depth - 1 - lead)
	return clampf(cur + lead, lead, hi)


## True when layer `li` is inside the frame centred on `focus`.
static func in_window(cfg: CityConfig, li: int, focus: float) -> bool:
	return absf(li - focus) <= window_layers(cfg) * 0.5


## The staged target segment of a street `depth` layers deep (art's default netrun street, its length by depth).
static func target_for(cfg: CityConfig, depth: int) -> CityZoomTarget:
	var t := CityZoomTarget.make(cfg)
	t.half_len_lots = segment_lots(depth) * 0.5
	# A target with layers is staged as ONE run (CityZoomStreet.set_target): the buildings between the camera and the
	# frontage melt, gaps get infill, the shopfronts fill the frame like art's plates (S8f).
	t.layers = maxi(depth, 1)
	t.pitch_lots = PITCH_LOTS
	return t


## The staged target of a street `depth` layers deep, placed where art's picker finds a clean run near the default street
## (CityZoomSegment.pick over the city `m`; `solid` = the view's cleared lots); the default place when none is eligible.
static func picked_target(cfg: CityConfig, depth: int, m: CityModel, solid: Dictionary) -> CityZoomTarget:
	var t: CityZoomTarget = target_for(cfg, depth)
	var anchor: Vector2i = anchor_lot(cfg, t, m)
	var g := func(l: Vector2) -> float: return m.ground_at(l)
	var p: Dictionary = CityZoomSegment.pick(cfg, CityZoomFrame.occupancy(m.prisms), CityZoomPlan.street_set(m.streets, m.plazas), anchor, depth, g, -1, solid)
	var pt: CityZoomTarget = p["target"]
	if pt != null:
		t.centre = pt.centre
		t.look = pt.look
		# The picked run's own length (CityZoomTarget.for_layers: the layers plus zr_segment_margin_lots at each end), as on art's plates.
		t.half_len_lots = pt.half_len_lots
	return t


## The lot the street's run is picked near: the centre of the HQ rect named by `cfg.zr_b_street_anchor_hq` (art's staged-run
## plates anchor at Meridian), else the default target `t`'s centre.
static func anchor_lot(cfg: CityConfig, t: CityZoomTarget, m: CityModel) -> Vector2i:
	if m != null and cfg.zr_b_street_anchor_hq != &"":
		for k in m.hqs:
			if StringName(k) == cfg.zr_b_street_anchor_hq:
				return (m.hqs[k] as Rect2i).get_center()
	return Vector2i(roundi(t.centre.x), roundi(t.centre.y))


## The frontage lot (lot coordinates) of layer `li` (fractional) of a street `depth` layers deep.
static func layer_lot(t: CityZoomTarget, li: float, depth: int) -> Vector2:
	return t.frontage_lot() + Vector2(t.heading()) * (li - (depth - 1) * 0.5) * PITCH_LOTS


## The street camera at `focus` (CityZoomRules.street_cam on the frontage at the reference frame, the eye on the ground
## under it), drawn at `viewport` (the horizontal field of view is kept, so every window shows the same frontage).
## `ground(lot) -> float` is the terrain height (an invalid Callable: flat at 0).
static func camera(cfg: CityConfig, t: CityZoomTarget, depth: int, focus: float, viewport: Vector2,
		ground: Callable = Callable()) -> CityIsoCamera:
	var lot: Vector2 = layer_lot(t, focus, depth)
	# The pose at art's 1080 reference (the frame keeps its width, A-127's 50.5 BU of frontage), drawn at `viewport`.
	var cam := CityZoomRules.street_cam(cfg, CityIsoCamera.lot_to_world(cfg, lot, _g(ground, lot)), Vector2(t.look), REF_VIEW)
	cam.viewport = viewport
	var e: Vector3 = cam.eye()
	cam.target.y += (_g(ground, CityIsoCamera.world_to_lot(cfg, e)) + cfg.zr_eye_bu) - e.y
	return cam


static func _g(ground: Callable, lot: Vector2) -> float:
	return float(ground.call(lot)) if ground.is_valid() else 0.0


## The screen rect of a room of layer `li`, story `row`, under `cam` (empty when it is behind the camera).
static func room_rect(cfg: CityConfig, cam: CityIsoCamera, t: CityZoomTarget, li: int, row: int, depth: int,
		ground: Callable = Callable()) -> Rect2:
	var lot: Vector2 = layer_lot(t, li, depth)
	var base: Vector3 = CityIsoCamera.lot_to_world(cfg, lot, _g(ground, lot))
	var depth_bu: float = (base - cam.eye()).dot(cam.forward())
	var fl: int = CityZoomStage.node_floor(cfg, row, INF, depth_bu)
	var y0: float = base.y + (fl + (1.0 - ROOM_FILL) * 0.5) * cfg.zr_floor_bu
	var r: Vector3 = cam.right() * ROOM_W_BU * 0.5
	var out := Rect2()
	var first := true
	for p in [base - r, base + r]:
		for y in [y0, y0 + cfg.zr_floor_bu * ROOM_FILL]:
			var w: Vector3 = p
			w.y = y
			var px: Vector2 = cam.project(w)
			if px == Vector2.INF:
				return Rect2()
			out = Rect2(px, Vector2.ZERO) if first else out.expand(px)
			first = false
	return out


## The rooms that count toward the MAX_FULL_ROOMS rule: the current room (if any) and its options, in that order.
static func counted(s: StreetState) -> Array[int]:
	var out: Array[int] = []
	if s.pos >= 0:
		out.append(s.pos)
	for n in s.next_nodes():
		out.append(n.id)
	return out


## The rooms still reachable from here (the options and everything they link to), id -> true.
static func reach(s: StreetState) -> Dictionary:
	var out: Dictionary = {}
	var todo: Array[int] = []
	for n in s.next_nodes():
		todo.append(n.id)
	while not todo.is_empty():
		var id: int = todo.pop_back()
		if out.has(id):
			continue
		out[id] = true
		var n: StreetNodeState = s.node(id)
		if n != null:
			for l in n.links:
				todo.append(l)
	return out


## The ring state of room `id` (`r` from reach()).
static func ring(s: StreetState, id: int, r: Dictionary) -> int:
	if id == s.pos:
		return Ring.YOU
	if s.path.has(id):
		return Ring.WALKED
	for n in s.next_nodes():
		if n.id == id:
			return Ring.NEXT
	return Ring.AHEAD if r.has(id) else Ring.CUT
