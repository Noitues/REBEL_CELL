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
## Art seam: `city_camera` is the framing art's zoom-to-building builds on (LOD as it zooms, the final street lighting);
## art's in-street pose (`street_pose`: the camera on the netrun street looking at the zoom room and its options, the
## landing of the zoom from the city view) replaces it in a drawn city, with `pose_room_rect` / `pose_footprint` on it.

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
## Art (the in-street pose): the largest marker on screen (px), so a room near the lens stays a marker on its building.
const ROOM_MAX_PX := Vector2(120, 66)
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


# ---------------------------------------------------------------- art: the in-street pose (zoom to building)

## The room the street zooms to: the current room; before the first step the first option (by id). -1 when none.
static func zoom_room(s: StreetState) -> int:
	if s.pos >= 0:
		return s.pos
	var ids: Array = []
	for n in s.next_nodes():
		ids.append(n.id)
	IdSort.sort_ids(ids)
	return int(ids[0]) if not ids.is_empty() else -1


## The in-street pose on the real netrun street (art's landing for the zoom to building, RC1b seam): the eye ON the
## street `poly`, `back` lots (polyline steps) behind the zoom room's street lot (zoom_room; its record's "along"),
## `zr_to_net_eye_bu` over the street, pitched `zr_to_net_pitch_deg` down, the street camera's lens (zr_fov, zr_near, no
## lens shift), looking at the middle of the counted rooms' markers. It backs off from zr_to_net_back_lots.x to .y (steps
## of zr_to_net_back_step) until every counted room's rect (pose_room_rect, pose_px) lies in `safe`. Behind the netrun
## street's first lot the eye goes on back along its first stretch, only over lots `street_ok(lot) -> bool` calls real
## street (the street the netrun came in by; an invalid Callable: never past the start). When nothing behind fits, the
## same search ahead of the room looking back (up to the site's door). Null when none fits (the caller
## keeps the iso framing, city_camera), the zoom room has no record, or the street has no length.
static func street_pose(cfg: CityConfig, poly: PackedVector2Array, s: StreetState, rooms: Dictionary, viewport: Vector2,
		safe: Rect2, ground: Callable = Callable(), street_ok: Callable = Callable()) -> CityIsoCamera:
	var rec: Dictionary = rooms.get(zoom_room(s), {})
	if poly.size() < 2 or rec.is_empty():
		return null
	var recs: Array[Dictionary] = []
	for id in counted(s):
		var r: Dictionary = rooms.get(id, {})
		if not r.is_empty():
			recs.append(r)
	var along: float = float(rec.get("along", 0))
	var step: float = maxf(cfg.zr_to_net_back_step, 0.05)
	var inner: Rect2 = safe.grow(-4.0)
	var last: float = float(poly.size() - 1)
	# Behind the zoom room first (looking on down the street); then, when nothing behind holds the rooms (the street's
	# first rooms right at its start), from ahead of it looking back.
	# The eye rises in steps of zr_to_net_eye_bu (up to zr_to_net_rise_max_bu more) only when no pose at a lower eye holds
	# the rooms (rooms on both sides right at the street's start want a higher look down the street).
	var rise: float = 0.0
	while rise <= cfg.zr_to_net_rise_max_bu + 0.0001:
		for dir in [-1.0, 1.0]:
			var back: float = cfg.zr_to_net_back_lots.x
			while back <= cfg.zr_to_net_back_lots.y + 0.0001:
				var t: float = along + dir * back
				if t > last:
					break  # past the site's door: the netrun street ends there
				var lp: Vector2 = _eye_lot(poly, t)
				if t < 0.0 and not (street_ok.is_valid() and bool(street_ok.call(Vector2i(lp.floor())))):
					break  # past the netrun street's start and not on the street it came in by
				var cam: CityIsoCamera = _pose_at(cfg, lp, recs, viewport, ground, rise)
				if cam != null and _fits(cfg, cam, recs, inner, ground):
					return cam
				back += step
		rise += maxf(cfg.zr_to_net_eye_bu, 1.0)
	return null


## The eye's lot point at fractional index `t` of `poly`; below 0, -t lots back along its first stretch.
static func _eye_lot(poly: PackedVector2Array, t: float) -> Vector2:
	if t >= 0.0:
		return _poly_at(poly, t)
	var d: Vector2 = poly[0] - poly[mini(2, poly.size() - 1)]
	return poly[0] + (d.normalized() if d.length() > 0.0 else Vector2.ZERO) * -t


static func _pose_at(cfg: CityConfig, lp: Vector2, recs: Array[Dictionary], viewport: Vector2,
		ground: Callable, rise: float = 0.0) -> CityIsoCamera:
	var eye := CityIsoCamera.lot_to_world(cfg, lp, _g(ground, lp) + cfg.zr_to_net_eye_bu + rise)
	var aim := Vector3.ZERO
	for r in recs:
		aim += _marker_world(cfg, r, _g(ground, r["pos"]))
	aim /= float(maxi(recs.size(), 1))
	var dl := Vector2(aim.x - eye.x, aim.z - eye.z)
	if dl.length() < 0.01:
		return null
	var cam := CityIsoCamera.new()
	cam.viewport = viewport
	cam.yaw_deg = rad_to_deg(atan2(-dl.y, dl.x))
	# looks at the rooms' middle, never flatter than zr_to_net_pitch_deg
	cam.pitch_deg = maxf(cfg.zr_to_net_pitch_deg, rad_to_deg(atan2(eye.y - aim.y, dl.length())))
	cam.fov_deg = CityZoomRules.fov_h_of(cfg.zr_fov, viewport.x / viewport.y)
	cam.near_bu = cfg.zr_near
	cam.shift_y = 0.0
	var d: float = dl.length() / maxf(cos(deg_to_rad(cam.pitch_deg)), 0.1)
	cam.ortho = 2.0 * d * tan(deg_to_rad(cam.fov_deg) * 0.5)
	cam.target = eye + cam.forward() * d
	return cam


static func _fits(cfg: CityConfig, cam: CityIsoCamera, recs: Array[Dictionary], inner: Rect2, ground: Callable) -> bool:
	var px := func(w: Vector3) -> Vector2: return pose_px(cam, w)
	for r in recs:
		var rr: Rect2 = pose_room_rect(cfg, cam, r, ground, px)
		if not rr.has_area() or not inner.encloses(rr):
			return false
	return true


## The point (lots) at fractional index `t` of `poly` (clamped to its ends).
static func _poly_at(poly: PackedVector2Array, t: float) -> Vector2:
	var tc: float = clampf(t, 0.0, float(poly.size() - 1))
	var i: int = clampi(floori(tc), 0, poly.size() - 1)
	var j: int = mini(i + 1, poly.size() - 1)
	return poly[i].lerp(poly[j], tc - i)


## The screen pixel of world point `w` under the in-street pose `cam` (Vector2.INF behind the eye): CityIsoCamera.project.
## The netrun pose has no lens shift, so CityView3D.set_iso gives it a plain perspective Camera3D (KEEP_WIDTH, fov =
## cam.fov_deg) and this is that Camera3D's projection (test_city_zoom_to); used for poses not yet applied (the fit) and
## whenever the view's live camera is a FRUSTUM (a lens shift), where Camera3D.unproject_position and project disagree (open).
static func pose_px(cam: CityIsoCamera, w: Vector3) -> Vector2:
	return cam.project(w)


## The screen rect of room `rec` on the in-street pose `cam`: the marker on its building (as city_room_rect) placed by
## `px(world) -> Vector2` (pose_px, or the live Camera3D), sized by the perspective scale at its depth (at least
## ROOM_MIN_PX); empty behind the eye or for an empty record.
static func pose_room_rect(cfg: CityConfig, cam: CityIsoCamera, rec: Dictionary, ground: Callable, px: Callable) -> Rect2:
	if rec.is_empty():
		return Rect2()
	var w: Vector3 = _marker_world(cfg, rec, _g(ground, rec["pos"]))
	var c: Vector2 = px.call(w)
	var z: float = (w - cam.eye()).dot(cam.forward())
	if c == Vector2.INF or z <= 0.0:
		return Rect2()
	var ppb: float = cam.viewport.x / (2.0 * z * tan(deg_to_rad(cam.fov_deg) * 0.5)) if cam.perspective() else 1.0 / maxf(cam.bu_per_px(), 0.0001)
	var sz := (Vector2(ROOM_W_BU, cfg.zr_floor_bu * ROOM_FILL) * ppb).clamp(ROOM_MIN_PX, ROOM_MAX_PX)
	return Rect2(c - sz * 0.5, sz)


## Room `rec`'s building footprint on the ground placed by `px` (empty when any corner is behind the eye).
static func pose_footprint(cfg: CityConfig, rec: Dictionary, ground: Callable, px: Callable) -> PackedVector2Array:
	var out := PackedVector2Array()
	if rec.is_empty():
		return out
	var c: Rect2i = rec["cell"]
	var gy: float = _g(ground, rec["pos"])
	for corner in [Vector2(c.position), Vector2(c.end.x, c.position.y), Vector2(c.end), Vector2(c.position.x, c.end.y)]:
		var p: Vector2 = px.call(CityIsoCamera.lot_to_world(cfg, corner, gy))
		if p == Vector2.INF:
			return PackedVector2Array()
		out.append(p)
	return out


## The street `poly` on the ground placed by `px` (points behind the eye dropped).
static func pose_street_px(cfg: CityConfig, poly: PackedVector2Array, ground: Callable, px: Callable) -> PackedVector2Array:
	var out := PackedVector2Array()
	for lp in poly:
		var p: Vector2 = px.call(CityIsoCamera.lot_to_world(cfg, lp, _g(ground, lp)))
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
