class_name BStreetStage
extends RefCounted
## The Campaign B netrun street on the real city (RC1b; designer 2026-11-16: "No staged streets ... each netrun is along
## those exact city streets and we zoom to those exact building. Nothing faked."). Pure view maths, no state. The street
## is the campaign's own netrun street (`BCampaignSession.street_polyline()`: lot centers, first layer first, ending at the
## site's door) and each room is its real building (`BCampaignSession.room_lot(node)`: the building's cell and center).
## Layer l of D stands at (l + 0.5) / D along the street, as BCityMap.rooms lays it. The camera is the city's iso camera
## (yaw turned so the street's stretch in frame runs left to right on screen) fitted to the layers in the window: the
## current layer and its options are always in frame inside the view's safe rect. Only the current room and its options
## count toward the "at most 6 rooms" rule (A-127); the rest of the web is dimmed. Golden mode (no city: tests and tools)
## draws the web as a flat diagram (`schematic_rect`), never a made-up street.
## Art seam: `city_camera` is the framing art's zoom-to-building builds on (LOD as it zooms, the final street lighting).

## The share of the window's layers kept round the focus (A-127: 3.5 layers in frame).
const WINDOW_LAYERS := 3.5
## The most rooms in full (A-127: the current room and its options only).
const MAX_FULL_ROOMS := 6
## Placeholder room marker until art has room art: width (BU) and the share of a floor's height it fills, standing one
## floor up on its building's center.
const ROOM_W_BU := 2.6
const ROOM_FILL := 0.8
const ROOM_LIFT_FLOORS := 1.0
## The smallest marker on screen (px): a sparse street (the Solace lawn) is framed wide, the markers keep this size.
const ROOM_MIN_PX := Vector2(40, 22)
## The diagram's room size (px) in golden mode.
const SCHEMATIC_ROOM := Vector2(56, 30)

## Art's reference frame of the street camera (the city renders at this width, scaled to the view).
const REF_VIEW := Vector2(1920, 1080)

## A room's ring state (bible 4.6 ring grammar: you / walked lime, next orange, ahead white, cut off grey).
enum Ring { YOU, WALKED, NEXT, AHEAD, CUT }


## How many layers the street frame shows.
static func window_layers() -> float:
	return WINDOW_LAYERS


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


## The layer (fractional) at the frame center: the current layer near the left of the frame, its options and the layers
## ahead to the right; clamped so the frame never runs past either end of the street.
static func focus_layer(depth: int, cur: int) -> float:
	var lead: float = window_layers() * 0.5 - 0.5
	var hi: float = maxf(lead, depth - 1 - lead)
	return clampf(cur + lead, lead, hi)


## True when layer `li` is inside the frame centered on `focus`.
static func in_window(li: int, focus: float) -> bool:
	return absf(li - focus) <= window_layers() * 0.5


## The point (lots) of layer `li` (fractional, clamped to the street) on `poly`: (li + 0.5) / depth along it, as
## BCityMap.rooms stands the layers (the polyline's own points, interpolated between them).
static func layer_point(poly: PackedVector2Array, li: float, depth: int) -> Vector2:
	if poly.is_empty():
		return Vector2.ZERO
	var t: float = clampf((li + 0.5) / float(maxi(depth, 1)), 0.0, 1.0) * float(poly.size() - 1)
	var i: int = clampi(floori(t), 0, poly.size() - 1)
	var j: int = mini(i + 1, poly.size() - 1)
	return poly[i].lerp(poly[j], t - i)


## The street's direction (lots) across the frame centered on `focus`: from the window's first layer to its last (the
## whole street when that stretch folds back on itself).
static func window_heading(poly: PackedVector2Array, depth: int, focus: float) -> Vector2:
	var h: float = window_layers() * 0.5
	var d: Vector2 = layer_point(poly, focus + h, depth) - layer_point(poly, focus - h, depth)
	if d.length() < 0.5 and poly.size() > 1:
		d = poly[poly.size() - 1] - poly[0]
	return d.normalized() if d.length() > 0.0 else Vector2.RIGHT


## The street camera on the real city: the city's iso pitch, its yaw turned so `heading` (lots) runs left to right on
## screen, fitted so every room of the window's layers (`rooms`: node id -> BCityMap.room_lot record) and the window's
## stretch of street land inside `safe` (px of `viewport`), the width clamped to the config's close / netrun views.
## `ground(lot) -> float` is the terrain height (an invalid Callable: flat at 0). Art seam: the framing the zoom-to-building
## builds on.
static func city_camera(cfg: CityConfig, poly: PackedVector2Array, s: StreetState, rooms: Dictionary, focus: float,
		viewport: Vector2, safe: Rect2, ground: Callable = Callable()) -> CityIsoCamera:
	var depth: int = s.layers.size()
	var head: Vector2 = window_heading(poly, depth, focus)
	var cam := CityIsoCamera.make(cfg, Vector3.ZERO, 1.0, viewport)
	cam.yaw_deg = rad_to_deg(atan2(head.x, head.y))
	var pts: Array[Vector3] = []
	var h: float = window_layers() * 0.5
	for k in 5:
		var lp: Vector2 = layer_point(poly, focus - h + k * h * 0.5, depth)
		pts.append(CityIsoCamera.lot_to_world(cfg, lp, _g(ground, lp)))
	for li in depth:
		if not in_window(li, focus):
			continue
		for n in s.layers[li]:
			var rec: Dictionary = rooms.get((n as StreetNodeState).id, {})
			if rec.is_empty():
				continue
			var c: Rect2i = rec["cell"]
			var gy: float = _g(ground, rec["pos"])
			for corner in [Vector2(c.position), Vector2(c.end.x, c.position.y), Vector2(c.end), Vector2(c.position.x, c.end.y)]:
				pts.append(CityIsoCamera.lot_to_world(cfg, corner, gy))
			pts.append(_marker_world(cfg, rec, gy))
	# The markers' centers keep half a marker (and the tag's lead) inside the safe rect; the widest frame is the grid view's.
	var inset: Rect2 = safe.grow_individual(-ROOM_MIN_PX.x * 0.5 - 4.0, -ROOM_MIN_PX.y * 0.5 - 4.0, -ROOM_MIN_PX.x * 0.5 - 4.0,
		-ROOM_MIN_PX.y * 0.5 - 4.0)
	fit_in_rect(cam, pts, ROOM_W_BU * 0.5, float(cfg.views["close"][2]), float(cfg.views["grid"][2]), inset)
	return cam


## Fits `cam` (orthographic) so world points `pts` plus `margin` BU fill rect `safe` (px) of its viewport: the width is
## the larger of what the points need across and up, clamped to [lo, hi]; the points' middle lands on the safe rect's.
static func fit_in_rect(cam: CityIsoCamera, pts: Array[Vector3], margin: float, lo: float, hi: float, safe: Rect2) -> void:
	var vp: Vector2 = cam.viewport
	var r: Vector3 = cam.right()
	var u: Vector3 = cam.up()
	var f: Vector3 = cam.forward()
	var x0 := INF
	var x1 := -INF
	var y0 := INF
	var y1 := -INF
	for w in pts:
		x0 = minf(x0, w.dot(r))
		x1 = maxf(x1, w.dot(r))
		y0 = minf(y0, w.dot(u))
		y1 = maxf(y1, w.dot(u))
	var sx: float = maxf(safe.size.x, 1.0) / vp.x
	var sy: float = maxf(safe.size.y, 1.0) / vp.y
	var need: float = maxf((x1 - x0 + margin * 2.0) / sx, (y1 - y0 + margin * 2.0) / sy * vp.x / vp.y)
	cam.ortho = clampf(need, lo, hi)
	var bu_px: float = cam.ortho / vp.x
	var off: Vector2 = safe.get_center() - vp * 0.5  # px; screen y grows down, the plane's up grows up
	var o: Vector3 = r * ((x0 + x1) * 0.5 - off.x * bu_px) + u * ((y0 + y1) * 0.5 + off.y * bu_px)
	cam.target = o + f * ((0.0 - o.y) / f.y)


## The world point a room's marker stands on: its building's center, ROOM_LIFT_FLOORS floors up; an underground room
## (RC2) halfway down its depth below grade, under its open lot. Art seam: the below-grade marker point.
static func _marker_world(cfg: CityConfig, rec: Dictionary, ground_y: float) -> Vector3:
	if bool(rec.get("underground", false)):
		return CityIsoCamera.lot_to_world(cfg, rec["pos"], ground_y - float(rec.get("depth_bu", 0.0)) * 0.5)
	return CityIsoCamera.lot_to_world(cfg, rec["pos"], ground_y + ROOM_LIFT_FLOORS * cfg.zr_floor_bu)


static func _g(ground: Callable, lot: Vector2) -> float:
	return float(ground.call(lot)) if ground.is_valid() else 0.0


## The screen rect of room `rec` (a BCityMap.room_lot record) under `cam`: the marker on its building (empty when it is
## behind the camera or `rec` is empty).
static func city_room_rect(cfg: CityConfig, cam: CityIsoCamera, rec: Dictionary, ground: Callable = Callable()) -> Rect2:
	if rec.is_empty():
		return Rect2()
	var c: Vector2 = cam.project(_marker_world(cfg, rec, _g(ground, rec["pos"])))
	if c == Vector2.INF:
		return Rect2()
	var bu_px: float = cam.bu_per_px()
	var sz := (Vector2(ROOM_W_BU, cfg.zr_floor_bu * ROOM_FILL) / maxf(bu_px, 0.0001)).max(ROOM_MIN_PX)
	return Rect2(c - sz * 0.5, sz)


## The screen outline of room `rec`'s building footprint on the ground under `cam` (empty when any corner is behind it).
static func footprint(cfg: CityConfig, cam: CityIsoCamera, rec: Dictionary, ground: Callable = Callable()) -> PackedVector2Array:
	var out := PackedVector2Array()
	if rec.is_empty():
		return out
	var c: Rect2i = rec["cell"]
	var gy: float = _g(ground, rec["pos"])
	for corner in [Vector2(c.position), Vector2(c.end.x, c.position.y), Vector2(c.end), Vector2(c.position.x, c.end.y)]:
		var p: Vector2 = cam.project(CityIsoCamera.lot_to_world(cfg, corner, gy))
		if p == Vector2.INF:
			return PackedVector2Array()
		out.append(p)
	return out


## The screen points of the street `poly` (lots) on the ground under `cam`.
static func street_px(cfg: CityConfig, cam: CityIsoCamera, poly: PackedVector2Array, ground: Callable = Callable()) -> PackedVector2Array:
	var out := PackedVector2Array()
	for lp in poly:
		var p: Vector2 = cam.project(CityIsoCamera.lot_to_world(cfg, lp, _g(ground, lp)))
		if p != Vector2.INF:
			out.append(p)
	return out


## Golden mode (no city): the diagram rect of the room of layer `li`, story `row` (of 4), the frame centered on `focus`
## spanning `safe` (px): layers left to right, rows bottom to top.
static func schematic_rect(safe: Rect2, li: int, row: int, focus: float) -> Rect2:
	var w: float = window_layers()
	var x: float = safe.position.x + safe.size.x * ((li - focus) / w + 0.5)
	var y: float = safe.end.y - safe.size.y * (row + 0.5) / 4.0
	return Rect2(Vector2(x, y) - SCHEMATIC_ROOM * 0.5, SCHEMATIC_ROOM)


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
