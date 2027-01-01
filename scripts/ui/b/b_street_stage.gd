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
## The hit size of a room on the iso framing (headless, the fallback): width (BU) and the share of a floor's height it fills
## round the room's anchor (the box's middle, `_marker_world`; art: the room art is the cutaway, BStreetRooms / CityStreetRooms).
const ROOM_W_BU := 2.6
const ROOM_FILL := 0.8
## The smallest marker on screen (px): a sparse street (the Solace lawn) is framed wide, the markers keep this size.
const ROOM_MIN_PX := Vector2(40, 22)
## LAND1: the most of the pitch between two adjacent section-slot rooms (one lot) a slot's minimum hit width may take.
const SLOT_PITCH_SHARE := 0.9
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


## The world point a room stands on: the centre of its box (art, B-106 / B-107: BStreetRooms.room_box, the record's "box" when
## the view placed it on its drawn building, else from the record's cell): a street room on its building's ground-floor
## storefront facing the street, an underground room (RC2) below grade under its open lot. The room's anchor for the
## framing, the hit rect and the cutaway.
## A section-slot room (pass 2, RC4b: rows of underground rooms on neighbouring lots, stacked tiers) anchors on its open front
## in the wall plane, not its box's middle deep in the wall.
static func _marker_world(cfg: CityConfig, rec: Dictionary, ground_y: float) -> Vector3:
	var box: Dictionary = _box_of(cfg, rec, ground_y)
	if _is_slot(rec):
		var pts: Array[Vector3] = BStreetRooms.front_face(box)
		return (pts[0] + pts[3]) * 0.5
	return box["centre"]


## The open front's mid-height left and right points and its top and bottom middles: a hit rect inside the face (the face's
## vertical edges lean in perspective away from the frame's middle; their bounds would reach over the neighbour's).
static func _front_cross(box: Dictionary) -> Array[Vector3]:
	var f: Array[Vector3] = BStreetRooms.front_face(box)
	if f.size() < 4:
		return f
	return [(f[0] + f[2]) * 0.5, (f[1] + f[3]) * 0.5, (f[0] + f[1]) * 0.5, (f[2] + f[3]) * 0.5]


static func _is_slot(rec: Dictionary) -> bool:
	return not (rec.get("slot", {}) as Dictionary).is_empty() and not (rec.get("box", {}) as Dictionary).is_empty()


## Room `rec`'s box: its "box" (placed by the view) or BStreetRooms.room_box on its cell.
static func _box_of(cfg: CityConfig, rec: Dictionary, ground_y: float) -> Dictionary:
	var box: Dictionary = rec.get("box", {})
	return box if not box.is_empty() else BStreetRooms.room_box(cfg, rec, ground_y)


## The screen size (px) of room `rec`'s box placed by `px(world) -> Vector2` (its corners' bounds; a section slot's open front
## only); Vector2.ZERO when a corner is behind the eye.
static func _box_px(cfg: CityConfig, rec: Dictionary, ground_y: float, px: Callable) -> Vector2:
	var r := Rect2()
	var first := true
	var box: Dictionary = _box_of(cfg, rec, ground_y)
	# a section slot's hit rect is its open front (the box's depth runs into the wall and, in perspective, spreads over its
	# neighbours': RC4b's rows of underground rooms on adjacent lots stay distinct nodes)
	for w: Vector3 in (_front_cross(box) if _is_slot(rec) else BStreetRooms.corners(box)):
		var p: Vector2 = px.call(w)
		if p == Vector2.INF:
			return Vector2.ZERO
		if first:
			r = Rect2(p, Vector2.ZERO)
			first = false
		else:
			r = r.expand(p)
	return r.size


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
	# the iso framing (headless, the fallback) keeps RC1b's hit size round the room's anchor
	var sz := (Vector2(ROOM_W_BU, cfg.zr_floor_bu * ROOM_FILL) / maxf(cam.bu_per_px(), 0.0001)).max(ROOM_MIN_PX)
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


# ---------------------------------------------------------------- art: the frontage pose (designer ruling, the netrun street plates)

## Designer ruling (2026-11-16, via the art lead): "Netruns should be a single straight street. We should be looking at the
## buildings on that street. We should flatten all foreground buildings and other models between the camera and the netrun
## buildings. Our netrun should look like the golden plate of the netrun street." The camera of the netrun street plates
## (CityZoomRules.street_cam: zr_ppb_target px per BU on the frontage, zr_fov, eye zr_eye_bu over the ground, a level look,
## the horizon at zr_horizon) square on to ONE straight stretch of the real netrun street, looking across it at the frontage
## that holds the step's rooms. Until the rules lay every street straight with its rooms on one frontage (build), the
## stretch is the longest straight run of `poly` (constant lot step) holding the most counted rooms (the current room and
## its options; ties: the run holding the zoom room, then the longer run, then the first), the faced side the one holding
## most of them (ties: the zoom room's side), the frame centred along the run on their middle. Returns {cam, run: Vector2i
## (first, last index of the run on poly), look: Vector2 (unit lot vector across the street, toward the frontage),
## frontage: Vector2 (lot point on the frontage line at the frame's centre), fits: bool (every counted room on the faced
## frontage of the run and its rect in `safe`), off: Array[int] (the counted rooms that are not)}; {} without a street.
static func frontage_pose(cfg: CityConfig, poly: PackedVector2Array, s: StreetState, rooms: Dictionary, viewport: Vector2,
		safe: Rect2, ground: Callable = Callable()) -> Dictionary:
	if poly.size() < 2:
		return {}
	var runs: Array[Vector2i] = straight_runs(poly)
	var ids: Array[int] = counted(s)
	var zr: int = zoom_room(s)
	var best: Vector2i = runs[0]
	var best_k := Vector3(-1.0, -1.0, -1.0)
	for r in runs:
		var n := 0
		var has_zoom := 0
		for id in ids:
			var rec: Dictionary = rooms.get(id, {})
			if rec.is_empty():
				continue
			var a: int = int(rec.get("along", -1))
			if a >= r.x and a <= r.y:
				n += 1
				if id == zr:
					has_zoom = 1
		var k := Vector3(float(n), float(has_zoom), float(r.y - r.x))
		if k > best_k:
			best_k = k
			best = r
	var head: Vector2 = (poly[best.y] - poly[best.x]).normalized() if best.y > best.x else Vector2.RIGHT
	var left := Vector2(-head.y, head.x)
	# the side of each counted room on the run: + left, - right of the heading
	var side_n := {1: 0, -1: 0}
	var zoom_side: int = 0
	for id in ids:
		var rec: Dictionary = rooms.get(id, {})
		if rec.is_empty():
			continue
		var a: int = int(rec.get("along", -1))
		if a < best.x or a > best.y:
			continue
		var sd: int = _side_of(rec, poly, a, left)
		side_n[sd] = int(side_n[sd]) + 1
		if id == zr:
			zoom_side = sd
	var side: int = 1 if int(side_n[1]) > int(side_n[-1]) else (-1 if int(side_n[-1]) > int(side_n[1]) else (zoom_side if zoom_side != 0 else 1))
	var look: Vector2 = left * float(side)
	# the frame's centre along the run: the middle of the faced rooms (all counted rooms on the run when none faces)
	var lo := INF
	var hi := -INF
	for id in ids:
		var rec: Dictionary = rooms.get(id, {})
		if rec.is_empty():
			continue
		var a: int = int(rec.get("along", -1))
		if a < best.x or a > best.y or _side_of(rec, poly, a, left) != side:
			continue
		var t: float = (Vector2(rec["street"]) + Vector2(0.5, 0.5) - poly[best.x]).dot(head)
		lo = minf(lo, t)
		hi = maxf(hi, t)
	if lo == INF:
		lo = 0.0
		hi = (poly[best.y] - poly[best.x]).length()
	var mid: Vector2 = poly[best.x] + head * ((lo + hi) * 0.5)
	var front: Vector2 = mid + look * 0.5  # the street lot's edge on the faced side: the frontage line
	var cam: CityIsoCamera = plate_cam(cfg, mid, look, viewport, ground)
	var off: Array[int] = []
	var px := func(w: Vector3) -> Vector2: return pose_px(cam, w)
	for id in ids:
		var rec: Dictionary = rooms.get(id, {})
		if rec.is_empty():
			off.append(id)
			continue
		var a: int = int(rec.get("along", -1))
		var rr: Rect2 = pose_room_rect(cfg, cam, rec, ground, px)
		if a < best.x or a > best.y or _side_of(rec, poly, a, left) != side or not rr.has_area() or not safe.encloses(rr):
			off.append(id)
	return {"cam": cam, "run": best, "look": look, "frontage": front, "fits": off.is_empty(), "off": off,
		"section": section_of(cfg, cam, mid, head, look, ground)}


## The golden plate's camera (designer: golden_plates/hq_rebel_cell_decision.png, "that is the look we are striving for"):
## high oblique and square on to the street, `zr_net_pitch_deg` (23.8) down, the plate's 30 mm lens as a horizontal fov
## (`zr_net_fov_h_deg`, 61.9 on a 36 mm sensor), no lens shift (the plate's is a few hundredths: left out so the view's
## Camera3D stays a plain perspective and room_rect stays exact); framing `zr_net_frame_w_bu` across at the aim, which is
## `zr_net_aim_lots` lots from the street lot centre `mid` (lots) toward the camera, `zr_net_aim_bu` over the ground.
static func plate_cam(cfg: CityConfig, mid: Vector2, look: Vector2, viewport: Vector2, ground: Callable = Callable()) -> CityIsoCamera:
	var c := CityIsoCamera.new()
	var l: Vector2 = look.normalized()
	c.viewport = viewport
	c.yaw_deg = rad_to_deg(atan2(-l.y, l.x))
	c.pitch_deg = cfg.zr_net_pitch_deg
	c.fov_deg = cfg.zr_net_fov_h_deg
	c.shift_y = 0.0
	c.near_bu = cfg.zr_near
	var d: float = cfg.zr_net_frame_w_bu * 0.5 / tan(deg_to_rad(c.fov_deg) * 0.5)
	c.ortho = 2.0 * d * tan(deg_to_rad(c.fov_deg) * 0.5)
	var aim_lot: Vector2 = mid - l * cfg.zr_net_aim_lots
	c.target = CityIsoCamera.lot_to_world(cfg, aim_lot, _g(ground, aim_lot) + cfg.zr_net_aim_bu)
	return c


## The ground's section along the near side of the street (the plate: the ground in front of the street is cut open, the
## below-grade tiers showing): {a, b: Vector2 (world x/z ends of the near curb line, along the run), look: Vector2 (unit world
## x/z toward the frontage), grade: float (BU, the ground at the curb), depth: float (BU, `zr_net_section_depth_bu`), width:
## float (BU, how far toward the camera it reaches, out past the frame's foot), top: float (BU, the cut's top: over the
## highest ground the cut spans)}. The view cuts the ground over it and draws
## its tiers (CityStreetRooms.show_section).
## `grade`: the curb grade (BU) when the caller knows it (RC3: gs.street_run().section.grade_bu), NAN = sampled from `ground`.
static func section_of(cfg: CityConfig, cam: CityIsoCamera, mid: Vector2, head: Vector2, look: Vector2, ground: Callable,
		grade: float = NAN) -> Dictionary:
	var curb: Vector2 = mid - look * 0.5
	var cw: Vector3 = CityIsoCamera.lot_to_world(cfg, curb)
	var hw: Vector3 = CityIsoCamera.lot_to_world(cfg, curb + head) - cw
	var lw: Vector3 = CityIsoCamera.lot_to_world(cfg, curb + look) - cw
	var h2 := Vector2(hw.x, hw.z).normalized()
	var l2 := Vector2(lw.x, lw.z).normalized()
	var half: float = cfg.zr_net_frame_w_bu * cfg.zr_net_section_len_k * 0.5
	var c2 := Vector2(cw.x, cw.z)
	var e: Vector3 = cam.eye()
	var g: float = _g(ground, curb) if is_nan(grade) else grade
	var width: float = maxf(Vector2(e.x, e.z).distance_to(c2) * cfg.zr_net_section_w_k, cfg.lot_bu)
	# the cut's top: over the highest ground it spans (a street at the foot of a rise: the rise toward the camera goes too)
	var top: float = g + cfg.zr_net_section_over_bu
	if ground.is_valid():
		var hl: float = half / cfg.lot_bu
		var wl: float = width / cfg.lot_bu
		for i in 9:
			for j in 5:
				var p: Vector2 = curb + head * (hl * (float(i) / 4.0 - 1.0)) - look * (wl * float(j) / 4.0)
				top = maxf(top, float(ground.call(p)) + cfg.zr_net_section_over_bu)
	return {"a": c2 - h2 * half, "b": c2 + h2 * half, "look": l2, "grade": g, "top": top,
		"depth": cfg.zr_net_section_depth_bu, "width": width}


# ---------------------------------------------------------------- art: the plate view on build's street run (RC3)

## The plate pose on build's straight street run `run` (gs.street_run(): cells, dir, frontage_side, center_lot, section): the
## plate camera (plate_cam) on the run's centre lot looking at its frontage, and the section at build's curb grade for that
## lot. Same keys as frontage_pose ({cam, run, look, frontage, fits, off, section}) plus head (unit lot vector along the run),
## mid (the centre lot's centre, lots) and grade; {} for an empty run.
static func run_pose(cfg: CityConfig, run: Dictionary, viewport: Vector2, ground: Callable = Callable()) -> Dictionary:
	if run.is_empty() or (run.get("cells", []) as Array).is_empty():
		return {}
	var cells: Array = run["cells"]
	var dir: Vector2i = run["dir"]
	var side: int = int(run["frontage_side"])
	var look := Vector2(Vector2i(-dir.y, dir.x) * side)
	var head := Vector2(dir)
	var cl: Vector2i = run["center_lot"]
	var mid: Vector2 = Vector2(cl) + Vector2(0.5, 0.5)
	var cam: CityIsoCamera = plate_cam(cfg, mid, look, viewport, ground)
	var grade: float = run_grade(run, cl)
	return {"cam": cam, "run": Vector2i(0, cells.size() - 1), "look": look, "head": head, "mid": mid, "frontage": mid + look * 0.5,
		"fits": true, "off": [], "grade": grade, "section": section_of(cfg, cam, mid, head, look, ground, grade)}


## The plate pose of `run` fitted to its rooms (pass 2; designer: tall buildings run off the top of the frame, the camera only
## has to keep every room node in frame): run_pose, then `zr_net_fit_passes` rounds of placing the rooms on the pose
## (`place.call(pose) -> {id: placed record with "box"}`, e.g. plate_room over gs.room_lot) and fitting the camera to them
## (fit_cam), the section taken again from each fitted camera (its slots move with it). {pose, rooms}: the last pose and the
## rooms placed on it; {} for an empty run. Pure for a pure `place`.
static func fit_run_pose(cfg: CityConfig, run: Dictionary, viewport: Vector2, safe: Rect2, place: Callable, ground: Callable = Callable(),
		track: Vector2 = Vector2.INF, fit_ids: Array = []) -> Dictionary:
	var rp: Dictionary = run_pose(cfg, run, viewport, ground)
	if rp.is_empty():
		return {}
	if cfg.zr_b4_on and track != Vector2.INF:
		# art lane A (B4): the slight high angle down the street, aimed at the tracked layer
		rp["cam"] = b4_cam(cfg, rp["mid"], rp["look"], rp["head"], track, viewport, ground)
		rp["section"] = section_of(cfg, rp["cam"], rp["mid"], rp["head"], rp["look"], ground, float(rp["grade"]))
		rp["b4"] = true
	var rooms: Dictionary = place.call(rp)
	var cam0: CityIsoCamera = rp["cam"]
	for i in maxi(cfg.zr_net_fit_passes, 1):
		var cam: CityIsoCamera = fit_cam(cfg, cam0, _fit_recs(rooms, fit_ids), safe, ground)
		if cam.target.is_equal_approx((rp["cam"] as CityIsoCamera).target) and is_equal_approx(cam.ortho, (rp["cam"] as CityIsoCamera).ortho):
			break
		var nx: Dictionary = rp.duplicate()
		nx["cam"] = cam
		nx["section"] = section_of(cfg, cam, rp["mid"], rp["head"], rp["look"], ground, float(rp["grade"]))
		rp = nx
		rooms = place.call(rp)
	return {"pose": rp, "rooms": rooms}


## The placed records the fit keeps in frame: every room of `rooms` (id -> record), or only `ids` when given (B4: from the layer
## behind the current one onward).
static func _fit_recs(rooms: Dictionary, ids: Array) -> Array:
	if ids.is_empty():
		return rooms.values()
	var out: Array = []
	var keys: Array = rooms.keys()
	IdSort.sort_ids(keys)
	for id in keys:
		if ids.has(id):
			out.append(rooms[id])
	return out


## Art lane A (B4 "Down the wet street", designer pick A-169): the netrun street camera as a slight high angle down the street:
## zr_b4_fov_h_deg (30 mm), zr_b4_pitch_deg down, turned zr_b4_yaw_deg from square-on to the frontage (`look`) toward the run's
## heading (`head`: the layers ahead), so the earlier layers are near and the later ones recede. The angle never changes with
## the run (the overlay's projection stays stable); the aim tracks the street: `track` (a lot point, the current room's) moved
## onto the run's line through `mid`, zr_b4_lead_lots further along `head`, on the frontage line, zr_b4_aim_bu over the ground,
## zr_b4_frame_w_bu across there. Pure.
static func b4_cam(cfg: CityConfig, mid: Vector2, look: Vector2, head: Vector2, track: Vector2, viewport: Vector2,
		ground: Callable = Callable()) -> CityIsoCamera:
	var c := CityIsoCamera.new()
	var a: float = deg_to_rad(cfg.zr_b4_yaw_deg)
	var h: Vector2 = head.normalized()
	var lk: Vector2 = look.normalized()
	var l: Vector2 = (lk * cos(a) + h * sin(a)).normalized()
	c.viewport = viewport
	c.yaw_deg = rad_to_deg(atan2(-l.y, l.x))
	c.pitch_deg = cfg.zr_b4_pitch_deg
	c.fov_deg = cfg.zr_b4_fov_h_deg
	c.shift_y = 0.0
	c.near_bu = cfg.zr_near
	c.ortho = cfg.zr_b4_frame_w_bu
	var along: float = (track - mid).dot(h) + cfg.zr_b4_lead_lots
	var aim_lot: Vector2 = mid + h * along + lk * 0.5
	c.target = CityIsoCamera.lot_to_world(cfg, aim_lot, _g(ground, aim_lot) + cfg.zr_b4_aim_bu)
	return c


## Art lane A (netrun E on the real street, A-184; alt_E3_overview / alt_E3_close): the side-on street camera on the run's
## frontage: turned zr_e_yaw_deg (close: zr_e_close_yaw_deg) from square-on toward the run's heading `head`, zr_e_pitch_deg
## (close: zr_e_close_pitch_deg) down, zr_e_fov_h_deg (close: zr_e_close_fov_h_deg), zr_e_frame_w_bu across at its aim (the
## frontage line at `mid`, on the ground). The frame is then fitted to the rooms (e_fit). Pure.
static func e_cam(cfg: CityConfig, mid: Vector2, look: Vector2, head: Vector2, viewport: Vector2, ground: Callable = Callable(),
		close: bool = false) -> CityIsoCamera:
	var c := CityIsoCamera.new()
	var a: float = deg_to_rad(cfg.zr_e_close_yaw_deg if close else cfg.zr_e_yaw_deg)
	var h: Vector2 = head.normalized()
	var lk: Vector2 = look.normalized()
	var l: Vector2 = (lk * cos(a) + h * sin(a)).normalized()
	c.viewport = viewport
	c.yaw_deg = rad_to_deg(atan2(-l.y, l.x))
	c.pitch_deg = cfg.zr_e_close_pitch_deg if close else cfg.zr_e_pitch_deg
	c.fov_deg = cfg.zr_e_close_fov_h_deg if close else cfg.zr_e_fov_h_deg
	c.shift_y = 0.0
	c.near_bu = cfg.zr_near
	c.ortho = cfg.zr_e_frame_w_bu
	var aim: Vector2 = mid + lk * 0.5
	c.target = CityIsoCamera.lot_to_world(cfg, aim, _g(ground, aim))
	return c


## True when the run `run` reads left to right under the street camera (its first layer at the left: screen right runs along
## the run's heading). The camera stands on the street looking at the frontage, so this is fixed by the frontage side (build's
## run pick): frontage_side -1 reads left to right. Pure.
static func route_ltr(cfg: CityConfig, run: Dictionary) -> bool:
	if run.is_empty():
		return true
	var dir: Vector2i = run["dir"]
	var side: int = int(run["frontage_side"])
	var look := Vector2(Vector2i(-dir.y, dir.x) * side)
	var c: CityIsoCamera = e_cam(cfg, Vector2.ZERO, look, Vector2(dir), Vector2(1920, 1080))
	var hw: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(dir)) - CityIsoCamera.lot_to_world(cfg, Vector2.ZERO)
	return c.right().dot(hw) > 0.0


## The screen rect (px under `cam`) of the boxes of placed rooms `recs` (every corner), with their mean depth along the view:
## {rect, ok (false when none, or a corner is behind the eye), z}. Pure.
static func boxes_px(cam: CityIsoCamera, recs: Array) -> Dictionary:
	var r := Rect2()
	var first := true
	var zs := 0.0
	var nz := 0
	for rec: Dictionary in recs:
		var box: Dictionary = rec.get("box", {}) if not rec.is_empty() else {}
		if box.is_empty():
			continue
		for w: Vector3 in BStreetRooms.corners(box):
			var p: Vector2 = cam.project(w)
			if p == Vector2.INF:
				return {"rect": Rect2(), "ok": false, "z": 0.0}
			zs += (w - cam.eye()).dot(cam.forward())
			nz += 1
			if first:
				r = Rect2(p, Vector2.ZERO)
				first = false
			else:
				r = r.expand(p)
	return {"rect": r, "ok": not first, "z": zs / float(maxi(nz, 1))}


## Art lane A (netrun E4: the building row is the subject): `cam0` (e_cam) fitted, angle and lens kept, in zr_e_fit_iters
## rounds: the frame width scales so the `subject` rooms (the frontage rooms; placed records with a box) span zr_e_fill_k
## (close: zr_e_close_fill_k) of fit_inner(safe)'s width, and the aim slides so they are centred across (with `centre`, the
## close view's current room, that room is centred and the span measured both ways from it) and the frontage foot `base`
## (a world point: the frontage line at grade) sits zr_e_base_y_k (close: zr_e_close_base_y_k) down the view: the road a
## strip at the bottom. Then every room of `keep` (the subject and the other fitted rooms, e.g. a section room among the
## options) must lie inside fit_inner(safe): one below it slides the picture up (the foot rises) and one still out widens
## the next round's frame by zr_e_fit_grow_k (at most zr_e_fit_grow_max times). Pure.
static func e_fit(cfg: CityConfig, cam0: CityIsoCamera, subject: Array, safe: Rect2, centre: Dictionary = {}, close: bool = false,
		keep: Array = [], base: Vector3 = Vector3.INF) -> CityIsoCamera:
	var inner: Rect2 = fit_inner(cfg, safe)
	var fill: float = cfg.zr_e_close_fill_k if close else cfg.zr_e_fill_k
	var base_y: float = cam0.viewport.y * (cfg.zr_e_close_base_y_k if close else cfg.zr_e_base_y_k)
	var all: Array = keep if not keep.is_empty() else subject
	var c: CityIsoCamera = cam0.copy()
	var grow: int = 0
	for it in maxi(cfg.zr_e_fit_iters, 1):
		var b: Dictionary = boxes_px(c, subject)
		if not bool(b["ok"]):
			c.ortho *= 1.5  # a room behind the eye: stand further back
			continue
		var r: Rect2 = b["rect"]
		var cx: float = _centre_x(c, r, centre)
		var w: float = r.size.x
		if not centre.is_empty():
			w = 2.0 * maxf(cx - r.position.x, r.end.x - cx)
		var room_k: float = fill / pow(cfg.zr_e_fit_grow_k, float(grow))
		var k: float = maxf(w / maxf(inner.size.x * room_k, 1.0), r.size.y / maxf(inner.size.y * room_k, 1.0))
		if k > 0.0:
			c.ortho *= k
		b = boxes_px(c, subject)
		if not bool(b["ok"]):
			continue
		r = b["rect"]
		cx = _centre_x(c, r, centre)
		var by: float = r.end.y
		if base != Vector3.INF:
			var bp: Vector2 = c.project(base)
			if bp != Vector2.INF:
				by = bp.y
		var d := Vector2(inner.get_center().x - cx, base_y - by)
		_slide(c, d, float(b["z"]))
		# keep the other fitted rooms in frame: slide up, else widen the next round
		var kb: Dictionary = boxes_px(c, all)
		if not bool(kb["ok"]):
			continue
		var kr: Rect2 = kb["rect"]
		if kr.end.y > inner.end.y:
			_slide(c, Vector2(0.0, inner.end.y - kr.end.y), float(kb["z"]))
			kr.position.y += inner.end.y - kr.end.y
		if (kr.position.y < inner.position.y - 0.5 or kr.position.x < inner.position.x - 0.5 or kr.end.x > inner.end.x + 0.5) \
				and grow < (cfg.zr_e_close_grow_max if close else cfg.zr_e_fit_grow_max):
			grow += 1
	return c


## Art lane A (netrun E6: fit by room size, not by the option set): `cam0` (e_cam: yaw and lens kept) sized from the anchor
## room `anchor` (a placed record with a box: the current room): the frame width at the room's front face is its width over
## zr_e_close_room_frac (close) / zr_e_over_room_frac (overview), so the room spans that share of the view width.
## Close: the aim is the room's front face at its mid-height and the eye stands zr_e_close_eye_storeys storeys above its
## grade `grade_y` (the run's; NAN: the room's floor), zr_floor_bu a storey (the pitch follows, clamped to
## zr_e_close_pitch_clamp); the room is centred across fit_inner(safe) by a level slide
## (no slide up). Overview: the pitch kept, the rooms `across` (the span's frontage rooms) centred across fit_inner(safe) and
## the frontage foot `base` at zr_e_base_y_k down the view. Nothing else is kept in frame (off-frame options get edge
## pointers). cam0 unchanged when the anchor has no box. Pure.
## Art lane A (netrun E6): the room the E cameras are sized by: the current room `cur` when it is on the frontage, else the
## frontage room of `frontage` nearest it (the facade stays the subject; the current room keeps its arrow, or an edge pointer).
## `cur` itself when there is no frontage room. Pure.
static func e_anchor(cur: Dictionary, frontage: Array) -> Dictionary:
	if plate_level(cur) == "frontage" or frontage.is_empty():
		return cur
	var cb: Dictionary = cur.get("box", {})
	if cb.is_empty():
		return cur
	var at: Vector3 = cb["centre"]
	var best: Dictionary = {}
	var bd: float = INF
	for rec: Dictionary in frontage:
		var b: Dictionary = rec.get("box", {})
		if b.is_empty() or plate_level(rec) != "frontage":
			continue
		var d: float = Vector2((b["centre"] as Vector3).x - at.x, (b["centre"] as Vector3).z - at.z).length()
		if d < bd - 0.0001:
			bd = d
			best = rec
	return best if not best.is_empty() else cur


static func e_room_fit(cfg: CityConfig, cam0: CityIsoCamera, anchor: Dictionary, safe: Rect2, close: bool, across: Array = [],
		base: Vector3 = Vector3.INF, grade_y: float = NAN) -> CityIsoCamera:
	var c: CityIsoCamera = cam0.copy()
	var box: Dictionary = anchor.get("box", {}) if not anchor.is_empty() else {}
	if box.is_empty():
		return c
	var inner: Rect2 = fit_inner(cfg, safe)
	var h: Vector3 = box["half"]
	var ctr: Vector3 = box["centre"]
	var t: Vector2 = box["t"]
	var sd: Vector2 = box["s"]
	# the box as the camera sees it (whatever way the room's own face points): its width across the view and the face
	# nearest the eye
	var r3: Vector3 = c.right()
	var rl: Vector2 = Vector2(r3.x, r3.z).normalized()
	var fl: Vector2 = Vector2(c.forward().x, c.forward().z).normalized()
	var wide: float = 2.0 * (absf(sd.dot(rl)) * h.x + absf(t.dot(rl)) * h.z)
	var deep: float = absf(sd.dot(fl)) * h.x + absf(t.dot(fl)) * h.z
	var face: Vector2 = Vector2(ctr.x, ctr.z) - fl * deep
	var frac: float = cfg.zr_e_close_room_frac if close else cfg.zr_e_over_room_frac
	c.ortho = wide / maxf(frac, 0.01)
	if close and cfg.zr_e_one_angle:
		# A-192 (3): the overview's angle, zoomed: the room's front face centred
		var aim1 := Vector3(face.x, ctr.y, face.y)
		c.target = aim1
		var ap1: Vector2 = c.project(aim1)
		if ap1 != Vector2.INF:
			_slide_level(c, inner.get_center().x - ap1.x)
		return c
	if close:
		var storey: float = cfg.zr_floor_bu
		var grade: float = grade_y if not is_nan(grade_y) else float(box.get("base", ctr.y - h.y))
		var aim := Vector3(face.x, ctr.y, face.y)
		var eye_h: float = grade + cfg.zr_e_close_eye_storeys * storey
		var dist: float = c.eye_distance()
		var p: float = rad_to_deg(asin(clampf((eye_h - aim.y) / maxf(dist, 0.001), -1.0, 1.0)))
		c.pitch_deg = clampf(p, cfg.zr_e_close_pitch_clamp.x, cfg.zr_e_close_pitch_clamp.y)
		c.target = aim
		var ap: Vector2 = c.project(aim)
		if ap != Vector2.INF:
			_slide_level(c, inner.get_center().x - ap.x)
		return c
	c.target = Vector3(face.x, c.target.y, face.y)
	var recs: Array = across if not across.is_empty() else [anchor]
	for it in maxi(cfg.zr_e_over_fit_iters, 1):
		var b: Dictionary = boxes_px(c, recs)
		if not bool(b["ok"]):
			break
		var r: Rect2 = b["rect"]
		var by: float = r.end.y
		if base != Vector3.INF:
			var bp: Vector2 = c.project(base)
			if bp != Vector2.INF:
				by = bp.y
		_slide(c, Vector2(inner.get_center().x - r.get_center().x, c.viewport.y * cfg.zr_e_base_y_k - by), float(b["z"]))
	return c


## Slides `c`'s aim along its level right vector so its picture moves `dx` px across (at the aim's depth): the eye height kept.
static func _slide_level(c: CityIsoCamera, dx: float) -> void:
	var bu_px: float = c.ortho / c.viewport.x
	var r: Vector3 = c.right()
	var lv := Vector3(r.x, 0.0, r.z).normalized()
	c.target += -lv * (dx * bu_px)


static func _centre_x(c: CityIsoCamera, r: Rect2, centre: Dictionary) -> float:
	if not centre.is_empty():
		var cb: Dictionary = boxes_px(c, [centre])
		if bool(cb["ok"]):
			return (cb["rect"] as Rect2).get_center().x
	return r.get_center().x


## Slides `c`'s aim so its picture moves by `d` px (at depth `z` along the view).
static func _slide(c: CityIsoCamera, d: Vector2, z: float) -> void:
	var bu_px: float = c.ortho / c.viewport.x * z / maxf(c.eye_distance(), 0.001)
	c.target += -c.right() * (d.x * bu_px) + c.up() * (d.y * bu_px)


## Art lane A (netrun E): the E pose of `run` fitted to its rooms (as fit_run_pose: run_pose, the camera e_cam, rooms placed by
## `place`, zr_net_fit_passes rounds of fitting with the section taken again from each camera). Overview: every room placed
## (`fit_ids` empty) or those of `fit_ids`; close: the room `centre_id` centred with `fit_ids` (its options) in frame. E4: the
## frontage rooms among them are the subject (e_fit), the rest only kept in frame; the frontage foot is the frontage line at
## the run's grade through the pose's mid. {pose, rooms}; {} for an empty run. Pure for a pure `place`.
## E8: `group_ids` (the current room and its forks) are then brought into the frame in full (e_group_fit, zr_e_fit_group).
static func fit_e_pose(cfg: CityConfig, run: Dictionary, viewport: Vector2, safe: Rect2, place: Callable, ground: Callable = Callable(),
		fit_ids: Array = [], centre_id: int = -1, close: bool = false, group_ids: Array = [], layers: Dictionary = {},
		under: Dictionary = {}) -> Dictionary:
	var rp: Dictionary = run_pose(cfg, run, viewport, ground)
	if rp.is_empty():
		return {}
	rp["cam"] = e_cam(cfg, rp["mid"], rp["look"], rp["head"], viewport, ground, close)
	rp["section"] = section_of(cfg, rp["cam"], rp["mid"], rp["head"], rp["look"], ground, float(rp["grade"]))
	rp["e"] = true
	rp["close"] = close
	var g: float = float(rp["grade"])
	var base: Vector3 = CityIsoCamera.lot_to_world(cfg, (rp["mid"] as Vector2) + (rp["look"] as Vector2) * 0.5, g if not is_nan(g) else 0.0)
	var ukey: String = String(run.get("run_id", ""))
	var useed: int = ukey.hash()
	var rooms: Dictionary = e_share_faces(cfg, place.call(rp))
	var ug: Dictionary = e_layout(cfg, rooms, layers, rp["look"], g, useed, ukey, group_ids, under)
	if not ug.is_empty():
		rooms = ug["rooms"]
	for i in maxi(cfg.zr_net_fit_passes, 1):
		var ids: Array = fit_ids.duplicate()
		if close and centre_id >= 0 and not ids.has(centre_id):
			ids.append(centre_id)
		var keep: Array = _fit_recs(rooms, ids)
		var subject: Array = []
		for rec: Dictionary in keep:
			if plate_level(rec) == "frontage":
				subject.append(rec)
		if subject.is_empty():
			subject = keep
		var cam: CityIsoCamera = null
		if cfg.zr_e_room_fit and not (rooms.get(centre_id, {}) as Dictionary).is_empty():
			# E6: sized by the current room (the nearest frontage room when it is not on the frontage: the facade face-on), the
			# span's frontage rooms centred (overview); off-frame options get edge pointers
			# A-192: the close view is a zoom on the current room itself, on its own level
			var anc: Dictionary = rooms[centre_id] if (close and cfg.zr_e_one_angle) else e_anchor(rooms[centre_id], subject)
			rp["anchor"] = int(rooms.find_key(anc)) if rooms.find_key(anc) != null else centre_id
			cam = e_room_fit(cfg, rp["cam"], anc, safe, close, subject, base, g)
			if close:
				cam = e_cap_height(cfg, cam, anc)  # E9: the room at most zr_e_close_room_h_max of the view height
			if not close and cfg.zr_e_over_whole:
				# E11: the whole run (the section below grade shows through the ground cut); E11b: never so far that a room
				# drops under zr_e_over_room_h_min: then the current room and its forks, the overview scrolling with the run
				var top_k: float = minf(cfg.zr_e_over_max_k, e_h_cap(cam, _fit_recs(rooms, ids), cfg.zr_e_over_room_h_min) / cam.ortho)
				var whole: CityIsoCamera = e_level_fit(cfg, cam, _fit_recs(rooms, ids), safe, cfg.zr_e_group_y_k, top_k)
				if not e_fits(cfg, whole, _fit_recs(rooms, ids), safe) and not group_ids.is_empty():
					# the widest readable frame, centred on the current room and its forks (it scrolls with the run)
					var wide: CityIsoCamera = cam.copy()
					wide.ortho = cam.ortho * top_k
					whole = e_level_fit(cfg, wide, _fit_recs(rooms, group_ids), safe, cfg.zr_e_group_y_k, 1.0)
				cam = e_grade_at(cfg, whole, base, safe)
			elif cfg.zr_e_fit_group and not group_ids.is_empty():
				# E8: the current room and its forks in full; close: only those on the anchor's level (E11: the close view
				# never tilts to chase a deep fork; A-192 one angle: no tilt at all, so every fork is fitted by pulling back,
				# within zr_e_close_group_max_k, else it keeps its edge pointer)
				var grp: Array = []
				for rec: Dictionary in _fit_recs(rooms, group_ids):
					if not close or cfg.zr_e_one_angle or plate_level(rec) == plate_level(anc):
						grp.append(rec)
				if cfg.zr_e_one_angle:
					var hmin: float = cfg.zr_e_close_room_h_min if close else cfg.zr_e_over_room_h_min
					var mk: float = minf(cfg.zr_e_close_group_max_k if close else cfg.zr_e_group_max_k, e_h_cap(cam, grp, hmin) / cam.ortho)
					cam = e_level_fit(cfg, cam, grp, safe, cfg.zr_e_close_group_y_k if close else cfg.zr_e_group_y_k, mk)
				else:
					cam = e_group_fit(cfg, cam, grp, safe, close)
		else:
			cam = e_fit(cfg, rp["cam"], subject, safe, rooms.get(centre_id, {}) if close else {}, close,
				keep if (not close or cfg.zr_e_close_keep_section) else subject, base)
		if not ug.is_empty():
			rp["under"] = ug["plan"]
		if cam.target.is_equal_approx((rp["cam"] as CityIsoCamera).target) and is_equal_approx(cam.ortho, (rp["cam"] as CityIsoCamera).ortho):
			break
		var nx: Dictionary = rp.duplicate()
		nx["cam"] = cam
		nx["section"] = section_of(cfg, cam, rp["mid"], rp["head"], rp["look"], ground, float(rp["grade"]))
		rp = nx
		rooms = e_share_faces(cfg, place.call(rp))
		ug = e_layout(cfg, rooms, layers, rp["look"], g, useed, ukey, group_ids, under)
		if not ug.is_empty():
			rooms = ug["rooms"]
			rp["under"] = ug["plan"]
	return {"pose": rp, "rooms": rooms}


## Art lane A (netrun E11c): the E rooms laid out: the run grid (e_layout_grid) with zr_e_grid_on and the rooms' run levels
## `layers` (id -> level index), else the section rooms into the plan's volumes (e_layout_under). Pure.
static func e_layout(cfg: CityConfig, rooms: Dictionary, layers: Dictionary, look: Vector2, grade: float, seed: int, key: String,
		focus: Array = [], under: Dictionary = {}) -> Dictionary:
	if cfg.zr_e_grid_on and not layers.is_empty():
		return e_layout_grid(cfg, rooms, layers, look, grade, seed, key, focus, under)
	return e_layout_under(cfg, rooms, look, grade, seed, key)


## Art lane A (netrun E11c, coordinator on alt_E7): the run as one even grid on the cut. Each run level is a column
## zr_e_grid_col_bu wide along the street (the columns in the run's own direction, the grid centred on the rooms' span);
## each room a row by its tier: a frontage room its storey row above grade (from its storey in build's place: rows
## zr_e_grid_row_bu apart from zr_e_grid_ground_bu over grade, at most zr_e_grid_up_rows), a section room a band row under
## grade (tier 0 the basement band, tier 1 the deep band of the plan). Two rooms of one column in one row: the higher id
## moves to the next free row away from grade (above) or deeper (below), within the rows there are. Every room stands
## centred in its cell, its front face on the frontage's front line. The underground plan's lots are the columns (a basement
## under each). {rooms (a copy; each moved room carries its cell), plan (as e_layout_under's)}; {} with no frontage line. Pure.
static func e_layout_grid(cfg: CityConfig, rooms: Dictionary, layers: Dictionary, look: Vector2, grade: float, seed: int, key: String,
		focus: Array = [], under: Dictionary = {}) -> Dictionary:
	if is_nan(grade):
		return {}
	var lw: Vector3 = CityIsoCamera.lot_to_world(cfg, look) - CityIsoCamera.lot_to_world(cfg, Vector2.ZERO)
	var n: Vector2 = -Vector2(lw.x, lw.z).normalized()
	if n == Vector2.ZERO:
		return {}
	var ax := Vector2(-n.y, n.x)
	var ids: Array = rooms.keys()
	IdSort.sort_ids(ids)
	var front: float = -INF
	var lv_sum: Dictionary = {}
	var a_lo: float = INF
	var a_hi: float = -INF
	var lmax: int = 0
	for id in ids:
		var rec: Dictionary = rooms[id]
		var box: Dictionary = rec.get("box", {}) if not rec.is_empty() else {}
		if box.is_empty():
			continue
		var c: Vector3 = box["centre"]
		var a: float = ax.dot(Vector2(c.x, c.z))
		a_lo = minf(a_lo, a)
		a_hi = maxf(a_hi, a)
		if plate_level(rec) == "frontage":
			for w: Vector3 in BStreetRooms.corners(box):
				front = maxf(front, n.dot(Vector2(w.x, w.z)))
		if layers.has(id):
			var li: int = int(layers[id])
			lmax = maxi(lmax, li)
			var acc: Array = lv_sum.get(li, [0.0, 0])
			lv_sum[li] = [float(acc[0]) + a, int(acc[1]) + 1]
	if front == -INF:
		return {}
	var dir: float = 1.0  # the run's direction along the cut: its first level's mean against its last's
	if lv_sum.has(0) and lv_sum.has(lmax) and lmax > 0:
		var m0: float = float(lv_sum[0][0]) / float(lv_sum[0][1])
		var m1: float = float(lv_sum[lmax][0]) / float(lv_sum[lmax][1])
		dir = 1.0 if m1 >= m0 else -1.0
	# E11e: the cells sized by the rooms themselves (independent of the lot size or the metre: PG0)
	var wmax: float = 0.0
	var hmax: float = 0.0
	for id in ids:
		var bx: Dictionary = (rooms[id] as Dictionary).get("box", {})
		if bx.is_empty():
			continue
		var hh3: Vector3 = bx["half"]
		var s3: Vector2 = bx["s"]
		var t3: Vector2 = bx["t"]
		wmax = maxf(wmax, 2.0 * (absf(s3.dot(ax)) * hh3.x + absf(t3.dot(ax)) * hh3.z))
		hmax = maxf(hmax, hh3.y * 2.0)
	var cw: float = wmax * cfg.zr_e_grid_col_k if wmax > 0.0 else cfg.zr_e_grid_col_bu
	var rh: float = hmax * cfg.zr_e_grid_row_k if hmax > 0.0 else cfg.zr_e_grid_row_bu
	var cols: int = lmax + 1
	var mid: float = (a_lo + a_hi) * 0.5
	var mpb: float = maxf(cfg.fr_m_per_bu, 0.001)
	var org: float = mid - float(cols) * 0.5 * cw - cfg.zr_e_cut_side_bu
	var lots: Array = []
	for li in cols:
		var c0: float = _col_a(mid, dir, li, cols, cw) - cw * 0.5 - org
		lots.append([c0 * mpb, (c0 + cw) * mpb])
	lots.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var length_bu: float = float(cols) * cw + cfg.zr_e_cut_side_bu * 2.0
	var plan: Dictionary = NetrunUnderStub.slots_along(cfg, {"length_m": length_bu * mpb, "lots": lots, "seed": seed, "key": key})
	var kx: float = 1.0 / mpb
	var sorg: float = org
	if cfg.zr_e_ug_real and not under.is_empty() and not (under.get("strata", []) as Array).is_empty():
		# E11e: build's PG8a Underground (to_dict) stretched along the grid: its edge (lots x lot_m) over the columns
		plan = under
		var lm: float = maxf(float(under.get("lots", 0)) * float(under.get("lot_m", 0.0)), 0.001)
		sorg = mid - float(cols) * 0.5 * cw
		kx = float(cols) * cw / lm
	var b: PackedFloat32Array = cfg.zr_e_ug_bands_m
	var taken: Dictionary = {}
	var out: Dictionary = rooms.duplicate()
	# E11d: the current room (focus[0]) first, so its forks (the rest of focus) can sit within zr_e_grid_fork_rows of its row
	var order: Array = []
	if not focus.is_empty() and rooms.has(focus[0]):
		order.append(focus[0])
	for id in ids:
		if not order.has(id):
			order.append(id)
	var cur_row: int = 0
	var has_cur := false
	for id in order:
		var rec: Dictionary = (rooms[id] as Dictionary).duplicate()
		var box: Dictionary = rec.get("box", {})
		if box.is_empty() or not layers.has(id):
			continue
		box = box.duplicate()
		var h: Vector3 = box["half"]
		var s2: Vector2 = box["s"]
		var t2: Vector2 = box["t"]
		var dn: float = absf(s2.dot(n)) * h.x + absf(t2.dot(n)) * h.z
		var li: int = int(layers[id])
		var up: bool = plate_level(rec) == "frontage"
		var row: int = 0
		if up:
			row = clampi(roundi((float(box["base"]) - grade - cfg.zr_e_grid_ground_bu) / maxf(rh, 0.01)), 0,
				maxi(cfg.zr_e_grid_up_rows - 1, 0))
		else:
			row = -1 - clampi(int((rec.get("slot", {}) as Dictionary).get("tier", 0)), 0, 1)
		if has_cur and focus.has(id):
			row = clampi(row, cur_row - cfg.zr_e_grid_fork_rows, cur_row + cfg.zr_e_grid_fork_rows)
			if up:
				row = maxi(row, 0)
			else:
				row = mini(row, -1)
		if has_cur and focus.has(id) and cfg.zr_e_grid_fork_cross and taken.has("%d/%d" % [li, row]):
			# E11d: its row near the current room taken (two forks in one column): the row on the current room's other side
			var other: int = cur_row - (row - cur_row) if row != cur_row else cur_row - 1
			if other == 0 and cur_row < 0:
				other = 0
			if not taken.has("%d/%d" % [li, other]) and other >= -2 and other < cfg.zr_e_grid_up_rows:
				row = other
		var tries: int = 0
		while taken.has("%d/%d" % [li, row]) and tries < 8:
			if up:
				row = row + 1 if row + 1 < cfg.zr_e_grid_up_rows else 0
			else:
				row = row - 1 if row - 1 >= -2 else -1
			tries += 1
		taken["%d/%d" % [li, row]] = true
		if not focus.is_empty() and id == focus[0]:
			cur_row = row
			has_cur = true
		var y_top: float = 0.0
		if row >= 0:
			y_top = grade + cfg.zr_e_grid_ground_bu + float(row) * rh + h.y * 2.0
		else:
			y_top = grade - (b[1] if row == -1 else b[3]) / mpb - cfg.zr_e_ug_inset_bu
		var cxz: Vector2 = ax * _col_a(mid, dir, li, cols, cw) + n * (front - dn)
		var ctr: Vector3 = box["centre"]
		var nc := Vector3(cxz.x, y_top - h.y, cxz.y)
		var dlt: Vector3 = nc - ctr
		box["centre"] = nc
		box["base"] = nc.y - h.y
		box["top"] = nc.y + h.y
		if box.has("door"):
			box["door"] = (box["door"] as Vector2) + Vector2(dlt.x, dlt.z)
		rec["box"] = box
		rec["grid_cell"] = Vector2i(li, row)
		out[id] = rec
	var strata: Array[Dictionary] = []
	for st: Dictionary in plan["strata"]:
		strata.append(_world_stratum(cfg, st, sorg, grade, mpb, kx))
	return {"rooms": out, "plan": {"strata": strata, "n": n, "ax": ax, "front": front, "grade": grade, "a_org": org}}


## The grid column `li`'s centre along the cut (of `cols` columns `cw` wide round `mid`, in direction `dir`). Pure.
static func _col_a(mid: float, dir: float, li: int, cols: int, cw: float) -> float:
	return mid + dir * (float(li) - float(cols - 1) * 0.5) * cw


## Art lane A (netrun E11b): the widest frame (`cam.ortho`, BU at its aim) at which the shortest box of `recs` still stands
## `frac` of the view height (at the aim's depth); INF with no box. Pure.
static func e_h_cap(cam: CityIsoCamera, recs: Array, frac: float) -> float:
	var h: float = INF
	for rec in recs:
		var b: Dictionary = (rec as Dictionary).get("box", {}) if rec is Dictionary else {}
		if not b.is_empty():
			h = minf(h, float(b["top"]) - float(b["base"]))
	if h == INF or frac <= 0.0:
		return INF
	return h * cam.viewport.x / (cam.viewport.y * frac)


## True when every box of `recs` lies inside fit_inner(safe) under `cam`. Pure.
static func e_fits(cfg: CityConfig, cam: CityIsoCamera, recs: Array, safe: Rect2) -> bool:
	var b: Dictionary = boxes_px(cam, recs)
	return bool(b["ok"]) and fit_inner(cfg, safe).grow(0.5).encloses(b["rect"])


## Art lane A (netrun E11b): `cam` slid straight up or down (the eye with it, the angle kept) so the world point `base` (the
## frontage foot at grade) stands zr_e_grade_y_k down fit_inner(safe): the section the lower part of the view. Unchanged for
## an INF base. Pure.
static func e_grade_at(cfg: CityConfig, cam: CityIsoCamera, base: Vector3, safe: Rect2) -> CityIsoCamera:
	var c: CityIsoCamera = cam.copy()
	if base == Vector3.INF:
		return c
	var inner: Rect2 = fit_inner(cfg, safe)
	for k in 3:
		var p: Vector2 = c.project(base)
		if p == Vector2.INF:
			break
		c.target.y -= (p.y - (inner.position.y + inner.size.y * cfg.zr_e_grade_y_k)) * c.ortho / c.viewport.x
	return c


## Art lane A (netrun E11b, A-195 (2)): the section rooms of placed `rooms` (id -> record; the frontage storeys untouched)
## laid into an underground plan's host volumes (NetrunUnderStub.slots_along: build's PG8a Underground stands in its place
## when it lands), the run street seen along `look` (lot space) at grade `grade` (world y), the plan seeded by `seed` / `key`.
## The edge runs along the street axis over every room's span, zr_e_cut_side_bu more each side. In node-id order each section
## room (a slot record: tier 0 a basement / service corridor, tier 1 the metro / station / tunnel band; another host when its
## tier has none) takes the free stretch nearest its own place along the street, zr_e_ug_gap_bu from a room already there,
## its top zr_e_ug_inset_bu under the volume's; its front face on the frontage's front line (one plane behind the cut).
## {rooms (a copy), plan: {strata: the plan's strata in world terms [{kind, a0, a1, y0, y1}], n, ax, front, grade, a_org}};
## {} with zr_e_ug_on off, no section room or no frontage line. Pure.
static func e_layout_under(cfg: CityConfig, rooms: Dictionary, look: Vector2, grade: float, seed: int, key: String) -> Dictionary:
	if not cfg.zr_e_ug_on or is_nan(grade):
		return {}
	var lw: Vector3 = CityIsoCamera.lot_to_world(cfg, look) - CityIsoCamera.lot_to_world(cfg, Vector2.ZERO)
	var n: Vector2 = -Vector2(lw.x, lw.z).normalized()
	if n == Vector2.ZERO:
		return {}
	var ax := Vector2(-n.y, n.x)
	var ids: Array = rooms.keys()
	IdSort.sort_ids(ids)
	var front: float = -INF
	var a0: float = INF
	var a1: float = -INF
	var under: Array = []
	for id in ids:
		var rec: Dictionary = rooms[id]
		var box: Dictionary = rec.get("box", {}) if not rec.is_empty() else {}
		if box.is_empty():
			continue
		for w: Vector3 in BStreetRooms.corners(box):
			var a: float = ax.dot(Vector2(w.x, w.z))
			a0 = minf(a0, a)
			a1 = maxf(a1, a)
			if plate_level(rec) == "frontage":
				front = maxf(front, n.dot(Vector2(w.x, w.z)))
		if plate_level(rec) != "frontage":
			under.append(id)
	if under.is_empty() or front == -INF:
		return {}
	var mpb: float = maxf(cfg.fr_m_per_bu, 0.001)
	var org: float = a0 - cfg.zr_e_cut_side_bu
	var length_bu: float = (a1 - a0) + cfg.zr_e_cut_side_bu * 2.0
	var plan: Dictionary = NetrunUnderStub.slots_along(cfg, {"length_m": length_bu * mpb, "seed": seed, "key": key})
	var used: Dictionary = {}  # host index -> [[a0, a1] BU along, from org]
	var out: Dictionary = rooms.duplicate()
	var hosts: Array = plan["slots"]
	for id in under:
		var rec: Dictionary = (rooms[id] as Dictionary).duplicate()
		var box: Dictionary = (rec["box"] as Dictionary).duplicate()
		var h: Vector3 = box["half"]
		var s: Vector2 = box["s"]
		var t: Vector2 = box["t"]
		var wide: float = 2.0 * (absf(s.dot(ax)) * h.x + absf(t.dot(ax)) * h.z)
		var dn: float = absf(s.dot(n)) * h.x + absf(t.dot(n)) * h.z
		var hh: float = h.y * 2.0
		var ctr: Vector3 = box["centre"]
		var want: float = ax.dot(Vector2(ctr.x, ctr.z)) - org
		var tier: int = int((rec.get("slot", {}) as Dictionary).get("tier", 0))
		var best: Array = []  # [cost, host index, pos]
		for pass_i in 2:
			for hi in hosts.size():
				var hb: Dictionary = hosts[hi]
				var kind: String = String((hosts[hi] as Dictionary)["kind"])
				var deep: bool = kind == "metro" or kind == "station" or kind == "tunnel"
				if pass_i == 0 and deep != (tier >= 1):
					continue
				if (float(hb["z1"]) - float(hb["z0"])) / mpb < hh + cfg.zr_e_ug_inset_bu:
					continue
				for iv in _free_runs(float(hb["x0"]) / mpb, float(hb["x1"]) / mpb, used.get(hi, []), cfg.zr_e_ug_gap_bu):
					if iv.y - iv.x < wide:
						continue
					var pos: float = clampf(want, iv.x + wide * 0.5, iv.y - wide * 0.5)
					var cost: float = absf(pos - want)
					if best.is_empty() or cost < float(best[0]) - 0.0001:
						best = [cost, hi, pos]
			if not best.is_empty():
				break
		if best.is_empty():
			continue  # no room left in the plan: it stays where build put it
		var hb2: Dictionary = hosts[int(best[1])]
		var runs: Array = used.get(int(best[1]), [])
		runs.append([float(best[2]) - wide * 0.5, float(best[2]) + wide * 0.5])
		used[int(best[1])] = runs
		var top: float = grade - float(hb2["z0"]) / mpb - cfg.zr_e_ug_inset_bu
		var cxz: Vector2 = ax * (org + float(best[2])) + n * (front - dn)
		var nc := Vector3(cxz.x, top - h.y, cxz.y)
		var dlt: Vector3 = nc - ctr
		box["centre"] = nc
		box["base"] = nc.y - h.y
		box["top"] = nc.y + h.y
		if box.has("door"):
			box["door"] = (box["door"] as Vector2) + Vector2(dlt.x, dlt.z)
		rec["box"] = box
		rec["host"] = NetrunUnderStub.draw_key(cfg, hb2)
		out[id] = rec
	var strata: Array[Dictionary] = []
	for st: Dictionary in plan["strata"]:
		strata.append(_world_stratum(cfg, st, org, grade, mpb))
	return {"rooms": out, "plan": {"strata": strata, "n": n, "ax": ax, "front": front, "grade": grade, "a_org": org}}


## A PG8a-shaped stratum `st` (metres: x along from the edge's start, z down from grade) in the section's world terms:
## {kind (its drawing key, NetrunUnderStub.draw_key), a0, a1 (BU along the cut from `org`), y0, y1 (world y)}. Pure.
static func _world_stratum(cfg: CityConfig, st: Dictionary, org: float, grade: float, mpb: float, kx: float = NAN) -> Dictionary:
	var k: float = kx if not is_nan(kx) else 1.0 / mpb  # along: metres to BU (E11e: or stretched over the grid)
	return {"kind": NetrunUnderStub.draw_key(cfg, st), "a0": org + float(st["x0"]) * k, "a1": org + float(st["x1"]) * k,
		"y0": grade - float(st["z1"]) / mpb, "y1": grade - float(st["z0"]) / mpb}


## The free stretches of [h0, h1] round the taken runs `taken` ([[a0, a1]]), each kept `gap` clear. Sorted. Pure.
static func _free_runs(h0: float, h1: float, taken: Array, gap: float) -> Array[Vector2]:
	var ts: Array = taken.duplicate()
	ts.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var out: Array[Vector2] = []
	var a: float = h0
	for r: Array in ts:
		var e0: float = float(r[0]) - gap
		if e0 > a:
			out.append(Vector2(a, minf(e0, h1)))
		a = maxf(a, float(r[1]) + gap)
	if a < h1:
		out.append(Vector2(a, h1))
	return out


## Art lane A (netrun E10): the rooms the section cut lays open: every room still reachable (reach: the options and what
## they lead to), the current room and the walked path; never a cut-off room (it stays shuttered). Sorted ids. Pure.
static func e_cut_set(s: StreetState) -> Array[int]:
	var out: Array[int] = []
	var r: Dictionary = reach(s)
	for id in r.keys():
		out.append(int(id))
	if s.pos >= 0 and not out.has(s.pos):
		out.append(s.pos)
	for id in s.path:
		if not out.has(int(id)):
			out.append(int(id))
	IdSort.sort_ids(out)
	return out


## Art lane A (netrun E10, E11 at the kerb): the section plane of placed rooms `rooms` (id -> record) for the cut set `ids`
## under a camera looking along `look` (lot space, from the street toward the frontage), the run's grade `grade` (world y;
## NAN: the lowest frontage floor): {n: Vector2 (world x/z, the plane's normal toward the camera), off: float (a world point
## w is on the camera side when n . w.xz > off), span: Vector4 (along the street axis (-n.y, n.x): from, to; height: from,
## to), earth: Vector4 (the ground block the cut lays open: top (grade), bottom, back (n . w.xz of its far face), unused)}.
## E11: the plane stands zr_e_cut_kerb_bu in front of the frontmost face of any box of the set (the near kerb: the street's
## near half, the near side and the ground in front are cut; every room of the set stays whole behind it). The span covers
## every box, zr_e_cut_side_bu more each side, from the earth's bottom to zr_e_cut_head_bu over the highest top. The earth
## runs from the plane back zr_e_cut_earth_back_bu past the deepest room under grade, down zr_e_cut_earth_foot_bu under the
## lowest one (at least zr_e_cut_earth_min_bu each way with none). {} with no box in the set. Pure.
static func e_cut_plane(cfg: CityConfig, rooms: Dictionary, ids: Array, look: Vector2, grade: float = NAN) -> Dictionary:
	var lw: Vector3 = CityIsoCamera.lot_to_world(cfg, look) - CityIsoCamera.lot_to_world(cfg, Vector2.ZERO)
	var n: Vector2 = -Vector2(lw.x, lw.z).normalized()
	if n == Vector2.ZERO:
		return {}
	var ax := Vector2(-n.y, n.x)
	var front: float = -INF
	var a0: float = INF
	var a1: float = -INF
	var y0: float = INF
	var y1: float = -INF
	var fy: float = INF
	var boxes: Array[Dictionary] = []
	for id in ids:
		var rec: Dictionary = rooms.get(id, {})
		var box: Dictionary = rec.get("box", {}) if not rec.is_empty() else {}
		if box.is_empty():
			continue
		boxes.append(box)
		for w: Vector3 in BStreetRooms.corners(box):
			var a: float = ax.dot(Vector2(w.x, w.z))
			a0 = minf(a0, a)
			a1 = maxf(a1, a)
			y0 = minf(y0, w.y)
			y1 = maxf(y1, w.y)
			front = maxf(front, n.dot(Vector2(w.x, w.z)))
		if plate_level(rec) == "frontage":
			fy = minf(fy, float(box["base"]))
	if boxes.is_empty():
		return {}
	var g: float = grade if not is_nan(grade) else (fy if fy != INF else y1)
	var off: float = front + cfg.zr_e_cut_kerb_bu
	var back: float = off - cfg.zr_e_cut_earth_min_bu
	var bottom: float = g - cfg.zr_e_cut_earth_min_bu
	for box in boxes:
		if float(box["base"]) >= g - 0.001:
			continue  # above grade: not in the ground
		for w: Vector3 in BStreetRooms.corners(box):
			back = minf(back, n.dot(Vector2(w.x, w.z)) - cfg.zr_e_cut_earth_back_bu)
			bottom = minf(bottom, w.y - cfg.zr_e_cut_earth_foot_bu)
	return {"n": n, "off": off,
		"span": Vector4(a0 - cfg.zr_e_cut_side_bu, a1 + cfg.zr_e_cut_side_bu, minf(bottom, y0), y1 + cfg.zr_e_cut_head_bu),
		"earth": Vector4(g, bottom, back, 0.0)}


## Art lane A (netrun E9): `cam` pulled back (its frame widened zr_e_fit_grow_k a round, at most zr_e_group_iters rounds)
## until room `rec`'s box stands at most zr_e_close_room_h_max of the view height; the aim and angle kept. Pure.
static func e_cap_height(cfg: CityConfig, cam: CityIsoCamera, rec: Dictionary) -> CityIsoCamera:
	var c: CityIsoCamera = cam.copy()
	if rec.is_empty() or (rec.get("box", {}) as Dictionary).is_empty():
		return c
	var cap: float = c.viewport.y * cfg.zr_e_close_room_h_max
	for it in maxi(cfg.zr_e_group_iters, 1) * 2:
		var b: Dictionary = boxes_px(c, [rec])
		if bool(b["ok"]) and (b["rect"] as Rect2).size.y <= cap:
			break
		c.ortho *= cfg.zr_e_fit_grow_k
	return c


## Art lane A (netrun E8): `safe` cut above each rect of `keep_out` (the street map in the bottom corner) whose top lies
## inside it and that spans its bottom edge; unchanged when none does. Pure.
static func clear_of(safe: Rect2, keep_out: Array) -> Rect2:
	var out: Rect2 = safe
	for k in keep_out:
		var r: Rect2 = k
		if r.intersects(out) and r.position.y > out.position.y and r.end.y >= out.end.y:
			out.size.y = r.position.y - out.position.y
	return out


## Art lane A (netrun E8): `cam` (e_room_fit's) with the rooms `group` (placed records with a box: the current room and its
## forks) brought into fit_inner(safe): the group's screen rect centred across by a level slide and its middle brought
## zr_e_group_y_k (close: zr_e_close_group_y_k) down by tilting the camera about its eye (the pitch within
## zr_e_group_pitch_clamp; the eye never drops: a slide down would take it under the street), the frame widened zr_e_fit_grow_k
## a round (the eye pulled back) until the rect fits, never past zr_e_group_max_k (close: zr_e_close_group_max_k) times `cam`'s width and at most
## zr_e_group_iters rounds (a fork still out keeps its edge pointer). Close: the tilt stays within zr_e_close_group_tilt deg
## of `cam`'s pitch, and a group that cannot fit leaves `cam` as it is (the room fit). The yaw and lens are kept. Records
## without a box are ignored; none left: `cam` unchanged. Pure.
static func e_group_fit(cfg: CityConfig, cam: CityIsoCamera, group: Array, safe: Rect2, close: bool) -> CityIsoCamera:
	var c: CityIsoCamera = cam.copy()
	var recs: Array = []
	for rec in group:
		if rec is Dictionary and not ((rec as Dictionary).get("box", {}) as Dictionary).is_empty():
			recs.append(rec)
	if recs.is_empty():
		return c
	var inner: Rect2 = fit_inner(cfg, safe)
	var yk: float = cfg.zr_e_close_group_y_k if close else cfg.zr_e_group_y_k
	var want := Vector2(inner.get_center().x, inner.position.y + inner.size.y * yk)
	var top_w: float = cam.ortho * maxf(cfg.zr_e_close_group_max_k if close else cfg.zr_e_group_max_k, 1.0)
	var pc: Vector2 = cfg.zr_e_group_pitch_clamp
	if close:
		pc = Vector2(maxf(pc.x, cam.pitch_deg - cfg.zr_e_close_group_tilt), minf(pc.y, cam.pitch_deg + cfg.zr_e_close_group_tilt))
	var n: int = maxi(cfg.zr_e_group_iters, 1)
	for it in n + 1:
		for k in 2:  # linear at the aim's depth: twice under perspective
			var b: Dictionary = boxes_px(c, recs)
			if not bool(b["ok"]):
				break
			var r: Rect2 = b["rect"]
			_slide_level(c, want.x - r.get_center().x)
			_tilt(c, (r.get_center().y - want.y) * _v_fov_deg(c) / maxf(c.viewport.y, 1.0), pc)
		var b2: Dictionary = boxes_px(c, recs)
		if bool(b2["ok"]) and inner.grow(0.5).encloses(b2["rect"]):
			return c
		if it == n or c.ortho >= top_w - 0.0001:
			break
		c.ortho = minf(c.ortho * cfg.zr_e_fit_grow_k, top_w)
	return cam.copy() if close else c


## Art lane A (netrun E11): `cam` with the boxes of placed rooms `recs` in frame, its pitch, yaw and lens kept (never tilted):
## slid level across and straight up or down (the eye with it) until their rect's middle stands zr_e_* `y_k` down
## fit_inner(safe), the frame widened zr_e_fit_grow_k a round until the rect fits, at most `max_k` times `cam`'s width and
## zr_e_group_iters * 2 rounds. Records without a box are ignored; none left: `cam` unchanged. Pure.
static func e_level_fit(cfg: CityConfig, cam: CityIsoCamera, recs_in: Array, safe: Rect2, y_k: float, max_k: float) -> CityIsoCamera:
	var c: CityIsoCamera = cam.copy()
	var recs: Array = []
	for rec in recs_in:
		if rec is Dictionary and not ((rec as Dictionary).get("box", {}) as Dictionary).is_empty():
			recs.append(rec)
	if recs.is_empty():
		return c
	var inner: Rect2 = fit_inner(cfg, safe)
	var want := Vector2(inner.get_center().x, inner.position.y + inner.size.y * y_k)
	var top_w: float = cam.ortho * maxf(max_k, 1.0)
	var n: int = maxi(cfg.zr_e_group_iters, 1) * 2
	for it in n + 1:
		for k in 3:  # linear at the aim's depth: a few times under perspective
			var b: Dictionary = boxes_px(c, recs)
			if not bool(b["ok"]):
				break
			var r: Rect2 = b["rect"]
			_slide_level(c, want.x - r.get_center().x)
			c.target.y -= (r.get_center().y - want.y) * c.ortho / c.viewport.x
		var b2: Dictionary = boxes_px(c, recs)
		if bool(b2["ok"]) and inner.grow(0.5).encloses(b2["rect"]):
			return c
		if it == n or c.ortho >= top_w - 0.0001:
			break
		c.ortho = minf(c.ortho * cfg.zr_e_fit_grow_k, top_w)
	return c


## `c`'s vertical field of view (deg) from its horizontal one and its viewport's aspect (a perspective camera). Pure.
static func _v_fov_deg(c: CityIsoCamera) -> float:
	var h: float = deg_to_rad(maxf(c.fov_deg, 0.001))
	return rad_to_deg(2.0 * atan(tan(h * 0.5) * c.viewport.y / maxf(c.viewport.x, 1.0)))


## Tilts `c` `d` degrees down (negative: up) about its eye, its pitch kept within `clamp`: the eye stays where it is.
static func _tilt(c: CityIsoCamera, d: float, clamp: Vector2) -> void:
	var e0: Vector3 = c.eye()
	c.pitch_deg = clampf(c.pitch_deg + d, clamp.x, clamp.y)
	c.target = e0 + c.forward() * c.eye_distance()


## Art lane A (netrun E7): placed rooms `rooms` (id -> record) with the frontage rooms that stand on one lot's face and overlap
## in height (two rooms of one corner lot, both turned to the run street: zr_e_face_run) set side by side: the face split into
## equal bays in node id order along the face (s), zr_e_room_side_bu * 2 between them, each room at its own storey and depth.
## Every other record unchanged; a copy (the records are never changed in place). Off with zr_e_face_run. Pure.
static func e_share_faces(cfg: CityConfig, rooms: Dictionary) -> Dictionary:
	if not cfg.zr_e_face_run:
		return rooms
	var groups: Dictionary = {}
	var keys: Array = []
	var ids: Array = rooms.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var rec: Dictionary = rooms[id]
		var b: Dictionary = rec.get("box", {}) if not rec.is_empty() else {}
		if b.is_empty() or plate_level(rec) != "frontage":
			continue
		var t: Vector2 = b["t"]
		var k: String = "%s/%d/%d" % [str(rec.get("lot", Vector2i.ZERO)), roundi(t.x), roundi(t.y)]
		if not groups.has(k):
			groups[k] = []
			keys.append(k)
		(groups[k] as Array).append(id)
	var out: Dictionary = rooms.duplicate()
	for k in keys:
		var g: Array = groups[k]
		if g.size() < 2:
			continue
		var clash := false
		for i in g.size():
			for j in range(i + 1, g.size()):
				var a: Dictionary = (rooms[g[i]] as Dictionary)["box"]
				var c: Dictionary = (rooms[g[j]] as Dictionary)["box"]
				if float(a["base"]) < float(c["top"]) - 0.001 and float(c["base"]) < float(a["top"]) - 0.001:
					clash = true
		if not clash:
			continue
		var n: int = g.size()
		var gap: float = cfg.zr_e_room_side_bu * 2.0
		for i in n:
			var rec: Dictionary = (rooms[g[i]] as Dictionary).duplicate()
			var b: Dictionary = (rec["box"] as Dictionary).duplicate()
			var h: Vector3 = b["half"]
			var sd: Vector2 = b["s"]
			var bay: float = (h.x * 2.0 - gap * float(n - 1)) / float(n)
			var off: float = -h.x + bay * 0.5 + float(i) * (bay + gap)
			var ctr: Vector3 = b["centre"]
			b["centre"] = ctr + Vector3(sd.x, 0.0, sd.y) * off
			b["half"] = Vector3(bay * 0.5, h.y, h.z)
			b["door"] = (b["door"] as Vector2) + sd * off
			rec["box"] = b
			out[g[i]] = rec
	return out


## The screen bounds (px, under `cam`'s projection: pose_px, the view's own for a lens-shift-free camera) of rooms `recs`
## (placed records with a box): every box corner and each room's hit rect (pose_room_rect). Rect2() with ok false when a
## corner is behind the eye: {rect, ok, z (the corners' mean depth along forward)}.
static func rooms_px(cfg: CityConfig, cam: CityIsoCamera, recs: Array, ground: Callable = Callable()) -> Dictionary:
	var r := Rect2()
	var first := true
	var zs := 0.0
	var nz := 0
	var px := func(w: Vector3) -> Vector2: return pose_px(cam, w)
	for rec: Dictionary in recs:
		if rec.is_empty() or (rec.get("box", {}) as Dictionary).is_empty():
			continue
		var pts: Array[Vector2] = []
		for w: Vector3 in BStreetRooms.corners(rec["box"]):
			var p: Vector2 = cam.project(w)
			if p == Vector2.INF:
				return {"rect": Rect2(), "ok": false, "z": 0.0}
			pts.append(p)
			zs += (w - cam.eye()).dot(cam.forward())
			nz += 1
		var hr: Rect2 = pose_room_rect(cfg, cam, rec, ground, px)
		if hr.has_area():
			pts.append(hr.position)
			pts.append(hr.end)
		for p in pts:
			if first:
				r = Rect2(p, Vector2.ZERO)
				first = false
			else:
				r = r.expand(p)
	return {"rect": r, "ok": not first, "z": zs / float(maxi(nz, 1))}


## The frame rooms must stay in: `safe` less zr_net_fit_margin_k of its height on every side.
static func fit_inner(cfg: CityConfig, safe: Rect2) -> Rect2:
	return safe.grow(-safe.size.y * cfg.zr_net_fit_margin_k)


## The plate camera `cam0` fitted to rooms `recs` (placed records with a box): the plate's pitch, lens and yaw kept; the first
## distance from the plate's (cam0.ortho, the frame width at the aim) up to zr_net_fit_dist_max_k x it, in zr_net_fit_dist_step_k
## steps, at which sliding the target in the image plane (right / up, the least slide: a room set already in frame keeps the
## plate's own framing) brings every room's box and hit rect inside fit_inner(safe). None fits: the widest, slid to centre
## the rooms. Pure.
static func fit_cam(cfg: CityConfig, cam0: CityIsoCamera, recs: Array, safe: Rect2, ground: Callable = Callable()) -> CityIsoCamera:
	var inner: Rect2 = fit_inner(cfg, safe)
	var steps: int = maxi(0, ceili((cfg.zr_net_fit_dist_max_k - 1.0) / maxf(cfg.zr_net_fit_dist_step_k, 0.001) - 0.0001))
	var last: CityIsoCamera = cam0.copy()
	for i in steps + 1:
		var k: float = minf(1.0 + float(i) * cfg.zr_net_fit_dist_step_k, cfg.zr_net_fit_dist_max_k)
		var c: CityIsoCamera = cam0.copy()
		c.ortho = cam0.ortho * k
		var widest: bool = i == steps
		for it in maxi(cfg.zr_net_fit_iters, 1):
			var b: Dictionary = rooms_px(cfg, c, recs, ground)
			if not bool(b["ok"]):
				break
			var r: Rect2 = b["rect"]
			var d := Vector2.ZERO
			if r.size.x > inner.size.x or r.size.y > inner.size.y:
				if not widest:
					break
				d = inner.get_center() - r.get_center()  # the widest still too small: centre the rooms
			else:
				d.x = inner.position.x - r.position.x if r.position.x < inner.position.x else (inner.end.x - r.end.x if r.end.x > inner.end.x else 0.0)
				d.y = inner.position.y - r.position.y if r.position.y < inner.position.y else (inner.end.y - r.end.y if r.end.y > inner.end.y else 0.0)
			if d == Vector2.ZERO:
				return c
			# the image moves by d px when the camera slides by -d x (BU per px at the rooms' depth) along right / up
			var bu_px: float = c.ortho / c.viewport.x * float(b["z"]) / maxf(c.eye_distance(), 0.001)
			c.target += -c.right() * (d.x * bu_px) + c.up() * (d.y * bu_px)
		last = c
	return last


## True when every room of `recs` (placed, with a box) lies inside fit_inner(safe) under `cam` (box corners and hit rects), with
## `tol` px of slack.
static func rooms_in_frame(cfg: CityConfig, cam: CityIsoCamera, recs: Array, safe: Rect2, ground: Callable = Callable(), tol: float = 0.5) -> bool:
	var b: Dictionary = rooms_px(cfg, cam, recs, ground)
	return bool(b["ok"]) and fit_inner(cfg, safe).grow(tol).encloses(b["rect"])


## Build's curb grade (BU) at run lot `lot` (RC3 section.grade_bu, per run lot); NAN when the run has none for it.
static func run_grade(run: Dictionary, lot: Vector2i) -> float:
	var cells: Array = run.get("cells", [])
	var g: PackedFloat32Array = (run.get("section", {}) as Dictionary).get("grade_bu", PackedFloat32Array())
	var i: int = cells.find(lot)
	return float(g[i]) if i >= 0 and i < g.size() else NAN


## The section slot (CityStreetRooms.show_section) of an underground room of `run` (its contract record `room`: tier 0 under the
## road, 1 the lower drop; x_along_bu from the run's first lot centre along `dir`) on section `sec`: {at: share of the section's
## length, tier, w: BU, under: the room's under_kind (art dresses the slot's surround by it)}. {} for a room above grade.
static func under_slot(cfg: CityConfig, sec: Dictionary, run: Dictionary, room: Dictionary) -> Dictionary:
	var tier: int = int(room.get("tier", -1))
	if tier < 0 or sec.is_empty():
		return {}
	var c0: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(run["cells"][0]) + Vector2(0.5, 0.5))
	var d: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(run["cells"][0]) + Vector2(0.5, 0.5) + Vector2(run["dir"])) - c0
	var dw := Vector2(d.x, d.z).normalized()
	var p: Vector2 = Vector2(c0.x, c0.z) + dw * float(room.get("x_along_bu", 0.0))
	var a: Vector2 = sec["a"]
	var b: Vector2 = sec["b"]
	var length: float = maxf(a.distance_to(b), 0.001)
	return {"at": (p - a).dot((b - a) / length) / length, "tier": mini(tier, 1), "w": cfg.lot_bu - cfg.zr_room_side_bu * 2.0,
		"under": String(room.get("under_kind", ""))}


## The box of section slot `slot` (under_slot) on section `sec`: a room `slot.w` wide let into its tier's wall (tier 0 the
## tunnel's back wall, recessed zr_net_section_recess_bu under the road; tier 1 the drop wall), zr_room_floors storeys tall,
## zr_room_depth_bu x zr_net_section_slot_depth_k deep, open toward the camera (a BStreetRooms box, "underground" false: the
## section holds it open). The same maths CityStreetRooms.show_section cuts the wall's hole with.
static func slot_box(cfg: CityConfig, sec: Dictionary, slot: Dictionary) -> Dictionary:
	if sec.is_empty() or slot.is_empty():
		return {}
	var a: Vector2 = sec["a"]
	var b: Vector2 = sec["b"]
	var to: Vector2 = -(sec["look"] as Vector2)
	var g: float = float(sec["grade"])
	var dd: float = float(sec["depth"])
	var s_dir: Vector2 = (b - a).normalized()
	var length: float = a.distance_to(b)
	var wu: float = float(sec["width"]) * cfg.zr_net_section_ledge_w_k
	var yu: float = g - dd * cfg.zr_net_section_ledge_k
	var yl: float = g - dd
	var up: bool = int(slot.get("tier", 1)) == 0
	var ar: Vector2 = a - to * cfg.zr_net_section_recess_bu
	var da: Vector2 = a + to * wu
	var c: Vector2 = (ar if up else da) + s_dir * (length * float(slot["at"]))
	var rh: float = cfg.zr_room_floors * cfg.zr_floor_bu
	var sdepth: float = cfg.zr_room_depth_bu * cfg.zr_net_section_slot_depth_k
	var y0: float = yu if up else yl
	var ctr: Vector2 = c - to * (sdepth * 0.5)
	return {"centre": Vector3(ctr.x, y0 + rh * 0.5, ctr.y), "half": Vector3(float(slot["w"]) * 0.5, rh * 0.5, sdepth * 0.5),
		"s": s_dir, "t": -to, "door": c, "base": y0, "top": y0 + rh, "underground": false}


## Room record `rec` (gs.room_lot on RC3: place, storey, tier, x_along_bu ...) with its box on the plate pose `rp` (run_pose
## of `run`): a frontage room cut at its storey in its building (BStreetRooms.storey_box over `m`'s prisms on its cell), an
## underground room in its tier's section slot at x_along_bu (under_slot / slot_box; the slot kept under "slot"), anything
## else (a street fallback, no model) its plain box (BStreetRooms.with_box). Pure: the same records give the same boxes.
static func plate_room(cfg: CityConfig, m: CityModel, run: Dictionary, rp: Dictionary, rec: Dictionary, ground: Callable) -> Dictionary:
	if rec.is_empty():
		return rec
	var place: String = String(rec.get("place", ""))
	var gy: float = _g(ground, rec["pos"])
	if place == BStreetRun.PLACE_UNDERGROUND or int(rec.get("tier", -1)) >= 0:
		var slot: Dictionary = under_slot(cfg, rp["section"], run, rec)
		var out: Dictionary = rec.duplicate()
		out["slot"] = slot
		out["box"] = slot_box(cfg, rp["section"], slot)
		return out
	if place != BStreetRun.PLACE_FRONTAGE or m == null:
		return BStreetRooms.with_box(cfg, rec, gy)
	var prs: Array[Dictionary] = []
	for n in CityNetrunPlate.prisms_on(m, rec["cell"]):
		prs.append(m.prisms[n])
	if cfg.zr_e_on and cfg.zr_e_storefront:
		# art lane A (netrun E4); E7: the front on the run street's face (toward the camera), never a corner lot's cross street
		var fo := Vector2.ZERO
		if cfg.zr_e_face_run and rp.has("look"):
			var lk: Vector2 = rp["look"]
			var w: Vector3 = CityIsoCamera.lot_to_world(cfg, -lk) - CityIsoCamera.lot_to_world(cfg, Vector2.ZERO)
			fo = Vector2(w.x, w.z)
		return BStreetRooms.storefront_box(cfg, rec, gy, prs, int(rec.get("storey", 0)), fo)
	return BStreetRooms.storey_box(cfg, rec, gy, prs, int(rec.get("storey", 0)))


## The plate level room record `rec` (plate_room's) stands on: "frontage" (cut at its storey in the frontage), "slot" (a
## section slot), "" (a street fallback or no record: off the plate). Walkways join only rooms on one level.
static func plate_level(rec: Dictionary) -> String:
	if rec.is_empty():
		return ""
	if not (rec.get("slot", {}) as Dictionary).is_empty():
		return "slot"
	return "frontage" if String(rec.get("place", "")) == BStreetRun.PLACE_FRONTAGE else ""


## The prisms (indices into `prisms`, CityModel) standing on build's near-side building cells `cells` (RC3 near_side.cells):
## the lots between the camera and the street art flattens. Index -> true.
static func near_keys(prisms: Array[Dictionary], cells: Array) -> Dictionary:
	var mk: Array = ["near", _prisms_sig(prisms), cells.hash()]
	if _keys_memo.has(mk):
		return (_keys_memo[mk] as Dictionary).duplicate()  # PERF4: every street layout asked again (~20 ms a call)
	var out := _near_keys(prisms, cells)
	_keep_keys(mk, out)
	return out


## PERF4: the last few key sets (near_keys / foreground_keys inputs -> result), the newest KEYS_KEEP.
static var _keys_memo: Dictionary = {}
const KEYS_KEEP := 8


## A city's prisms told apart by their count and end keys (the views of one model share them).
static func _prisms_sig(prisms: Array[Dictionary]) -> Array:
	if prisms.is_empty():
		return [0]
	return [prisms.size(), int(prisms[0].get("key", -1)), int(prisms[-1].get("key", -1))]


static func _keep_keys(mk: Array, out: Dictionary) -> void:
	_keys_memo[mk] = out.duplicate()
	while _keys_memo.size() > KEYS_KEEP:
		_keys_memo.erase(_keys_memo.keys()[0])


static func _near_keys(prisms: Array[Dictionary], cells: Array) -> Dictionary:
	var out: Dictionary = {}
	if cells.is_empty():
		return out
	# PERF5g: the prisms covering a lot of the cells (CityPrismGrid), not a walk of every prism; ascending as the walk was
	var grid := CityPrismGrid.for_prisms(CityView3D.CONFIG, prisms)
	var seen := {}
	for c: Rect2i in cells:
		var box := grid.in_lot_box(c.position, c.end - Vector2i.ONE) if c.has_area() else ([] as Array[int])
		for n: int in box:
			seen[n] = true
	var hits: Array[int] = []
	for n: int in seen:
		hits.append(n)
	IdSort.sort_ids(hits)
	for n: int in hits:
		if not bool(prisms[n].get("hq", false)):
			out[n] = true
	return out


## The straight runs of `poly` (lot centres): [first, last] index pairs of maximal stretches with one lot step direction, in
## order along the street (a lone point is a run of its own).
static func straight_runs(poly: PackedVector2Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if poly.size() < 2:
		if poly.size() == 1:
			out.append(Vector2i(0, 0))
		return out
	var start: int = 0
	var dir: Vector2 = (poly[1] - poly[0]).normalized()
	for i in range(1, poly.size() - 1):
		var d: Vector2 = (poly[i + 1] - poly[i]).normalized()
		if d.distance_to(dir) > 0.01:
			out.append(Vector2i(start, i))
			start = i
			dir = d
	out.append(Vector2i(start, poly.size() - 1))
	return out


## The side (+1 left, -1 right of the run's heading) of the street room `rec` standing at index `a` of `poly`.
static func _side_of(rec: Dictionary, poly: PackedVector2Array, a: int, left: Vector2) -> int:
	var c: Rect2i = rec["cell"]
	var cc: Vector2 = Vector2(c.position) + Vector2(c.size) * 0.5
	return 1 if (cc - poly[clampi(a, 0, poly.size() - 1)]).dot(left) >= 0.0 else -1


## The prisms of `prisms` (CityModel) standing between the frontage pose's eye and its frontage line (designer ruling:
## "flatten all foreground buildings ... between the camera and the netrun buildings"): their footprint centre in front of
## the frontage line (on the camera's side, beyond `-margin` lots) and within the frame's width plus `margin` lots either
## side, out to the eye and `margin` lots behind it. Prism index (into `prisms`) -> true. `pose` is frontage_pose's record.
## `with_hq`: a corp HQ's tiers in that foreground go too (RC3 plate view: build's run may put the camera over an HQ block;
## the ruling flattens ALL foreground buildings).
static func foreground_keys(cfg: CityConfig, pose: Dictionary, prisms: Array[Dictionary], margin: float, with_hq: bool = false) -> Dictionary:
	if pose.is_empty():
		return {}
	var cam0: CityIsoCamera = pose["cam"]
	var mk: Array = ["fg", cfg.get_instance_id(), _prisms_sig(prisms), cam0.eye(), cam0.fov_deg, pose["look"], pose["frontage"],
		bool(pose.get("b4", false)), margin, with_hq]
	if _keys_memo.has(mk):
		return (_keys_memo[mk] as Dictionary).duplicate()  # PERF4: the same pose again
	var out := _foreground_keys(cfg, pose, prisms, margin, with_hq)
	_keep_keys(mk, out)
	return out


static func _foreground_keys(cfg: CityConfig, pose: Dictionary, prisms: Array[Dictionary], margin: float, with_hq: bool) -> Dictionary:
	var out: Dictionary = {}
	if pose.is_empty():
		return out
	var cam: CityIsoCamera = pose["cam"]
	var look: Vector2 = pose["look"]
	var front: Vector2 = pose["frontage"]
	var e: Vector3 = cam.eye()
	var el: Vector2 = CityIsoCamera.world_to_lot(cfg, e)
	var depth: float = (front - el).dot(look)
	var half_w: float = depth * tan(deg_to_rad(cam.fov_deg) * 0.5) + margin
	if bool(pose.get("b4", false)):
		half_w = cfg.zr_b4_flat_reach_lots  # art lane A (B4): the view looks along the street, so the whole near band goes
	var across := Vector2(-look.y, look.x)
	# PERF5g: only the prisms whose cell centre can lie in the strip (a centre's floor lot is a lot the prism covers), plus the HQ
	# blocks (tested by their extent): CityPrismGrid, ascending as the full walk was
	var grid := CityPrismGrid.for_prisms(cfg, prisms)
	var f_lo: float = -half_w if bool(pose.get("b4", false)) else -margin
	var lo := Vector2(INF, INF)
	var hi := -lo
	for fw: float in [f_lo, depth]:
		for sw: float in [-half_w, half_w]:
			var q: Vector2 = el + look * fw + across * sw
			lo = lo.min(q)
			hi = hi.max(q)
	var cand: Array[int] = grid.in_lot_box(Vector2i(lo.floor()) - Vector2i.ONE, Vector2i(hi.ceil()) + Vector2i.ONE)
	if with_hq:
		for h: int in grid.hq_prisms():
			cand.append(h)
		IdSort.sort_ids(cand)
	var last := -1
	for n: int in cand:
		if n == last:
			continue
		last = n
		var pr: Dictionary = prisms[n]
		var c: Rect2i = pr["cell"]
		var cc: Vector2 = Vector2(c.position) + Vector2(c.size) * 0.5
		if bool(pr.get("hq", false)):
			# an HQ block: flattened (with_hq) when it reaches into the foreground at all (its centre may lie far behind the eye)
			if not with_hq:
				continue
			var nearest: Vector2 = el.clamp(Vector2(c.position), Vector2(c.end))
			var fn: float = (nearest - el).dot(look)
			if fn > depth - 0.5 or absf((nearest - el).dot(Vector2(-look.y, look.x))) > half_w:
				continue
			out[n] = true
			continue
		var f: float = (cc - el).dot(look)
		if f < (-half_w if bool(pose.get("b4", false)) else -margin) or f > depth - 0.5:
			continue
		if absf((cc - el).dot(across)) > half_w:
			continue
		out[n] = true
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
	var fallback: CityIsoCamera = null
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
					# art (the integrated street): the first pose that also sees every counted room's open front
					# (its cutaway) wins; else the first that fits (RC1b's rule)
					if _faces(cfg, cam, recs, ground):
						return cam
					if fallback == null:
						fallback = cam
				back += step
		rise += maxf(cfg.zr_to_net_eye_bu, 1.0)
	return fallback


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


## Art (the integrated street): true when the eye of `cam` stands in front of every room's open front (BStreetRooms.room_box: the
## cutaway reads from the street camera), at least `zr_to_net_face_min` (the cosine) off the wall; an underground room (seen
## from above through the cut ground) always.
static func _faces(cfg: CityConfig, cam: CityIsoCamera, recs: Array[Dictionary], ground: Callable) -> bool:
	var e: Vector3 = cam.eye()
	for r in recs:
		var box: Dictionary = _box_of(cfg, r, _g(ground, r["pos"]))
		if bool(box["underground"]):
			continue
		var to_eye := Vector2(e.x, e.z) - (box["door"] as Vector2)
		if to_eye.length() < 0.001 or to_eye.normalized().dot(-(box["t"] as Vector2)) < cfg.zr_to_net_face_min:
			return false
	return true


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
	var sz := _box_px(cfg, rec, _g(ground, rec["pos"]), px)
	var ppb: float = cam.viewport.x / (2.0 * z * tan(deg_to_rad(cam.fov_deg) * 0.5)) if cam.perspective() else 1.0 / maxf(cam.bu_per_px(), 0.0001)
	if sz == Vector2.ZERO:
		sz = Vector2(ROOM_W_BU, cfg.zr_floor_bu * ROOM_FILL) * ppb
	var lo: Vector2 = ROOM_MIN_PX
	if _is_slot(rec):
		# LAND1: a row of underground rooms on adjacent lots sits one lot apart; framed wide (the whole run in view) a lot is
		# under ROOM_MIN_PX, so the minimum never exceeds a share of the pitch (the hit rects stay distinct nodes)
		lo.x = minf(lo.x, cfg.lot_bu * ppb * SLOT_PITCH_SHARE)
	sz = sz.clamp(lo, ROOM_MAX_PX)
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
