class_name CityZoomTo
extends RefCounted
## Campaign B: the camera zooms from the city view to ONE exact building (designer 2026-11-16: "each netrun is along those
## exact city streets and we zoom to those exact building. Nothing faked. As we zoom in we build more details, and final
## street view will adjust the lighting to be pleasing"). Given a lot of the real city (a building on a real street), the
## final pose is the street camera (CityZoomRules.street_cam) on that lot's own street, looking at its frontage face; the
## path pushes straight in on the lot (City band), then dollies down (CityZoomRules.dolly_cam), so every zoom band
## (CityZoomRules.band_of, the LOD, the zoom-street children) is crossed in order and adds its detail.
## No staging: no run is picked, nothing is swapped. The target has no layers, so CityZoomStreet builds no CityZoomRun and
## no CityZoomInfill (no view-only buildings close the frontage row); the near-block melt (occluders between the camera and
## the frontage, CityZoomOcclude) and the street-band dress only add to the real street.
## Pure: a function of the config, the model's prisms / streets / ground and the lot; deterministic (faces in N, E, S, W
## order, prisms in index order, lots in ring / y / x order). No Node, no state. The view side is CityZoomToRun.

## The four faces of a footprint, as outward unit lot vectors, in tie-break order (N, E, S, W).
const FACES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## The back-off step (lots) of the eye along the street (eye_spot).
const QUARTER_LOT := 0.25


## The street lots of `m` (lot -> true). Plazas are not street: the camera stands on a real road.
static func street_lots(m: CityModel) -> Dictionary:
	var s := {}
	for st: Dictionary in m.streets:
		s[st["lot"]] = true
	return s


## The index of the first prism (in model order) whose footprint holds `lot`, or -1 (an empty lot).
static func prism_at(m: CityModel, lot: Vector2i) -> int:
	for n in m.prisms.size():
		if (m.prisms[n]["cell"] as Rect2i).has_point(lot):
			return n
	return -1


## The footprint (lots) of the building on `lot`: the union of the cells of every prism of that building; the lot alone
## when no building stands there.
static func footprint(m: CityModel, lot: Vector2i) -> Rect2i:
	var n := prism_at(m, lot)
	if n < 0:
		return Rect2i(lot, Vector2i.ONE)
	var b: int = int(m.prisms[n].get("building", -1))
	var r: Rect2i = m.prisms[n]["cell"]
	if b >= 0:
		for pr: Dictionary in m.prisms:
			if int(pr.get("building", -2)) == b:
				r = r.merge(pr["cell"])
	return r


## The street lots one step out from face `n` (an outward unit lot vector) of footprint `r`, in increasing lot order.
static func face_lots(r: Rect2i, n: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if n.y != 0:
		var y := r.position.y - 1 if n.y < 0 else r.end.y
		for x in range(r.position.x, r.end.x):
			out.append(Vector2i(x, y))
	else:
		var x := r.position.x - 1 if n.x < 0 else r.end.x
		for y in range(r.position.y, r.end.y):
			out.append(Vector2i(x, y))
	return out


## The frontage of the building on `lot`: the face toward the street. A face whose street lot sits right in front of
## `lot` itself wins; then the face with the most street lots in front; ties in FACES order. Returns {"ok", "face"
## (outward unit lot vector), "look" (the camera's axis look, = -face), "front" (lot point: the face line in front of
## `lot`), "street_lot" (the street lot the camera stands over), "footprint", "street_count"}; "ok" false when no face
## of the footprint touches a street.
static func frontage(m: CityModel, lot: Vector2i) -> Dictionary:
	var streets := street_lots(m)
	var r := footprint(m, lot)
	var best := {"ok": false}
	var best_score := -1
	for n: Vector2i in FACES:
		var count := 0
		for l: Vector2i in face_lots(r, n):
			if streets.has(l):
				count += 1
		if count == 0:
			continue
		var own := _own_street_lot(r, lot, n)
		var score := count + (r.size.x + r.size.y + 1) * (1 if streets.has(own) else 0)
		if score > best_score:
			best_score = score
			var street_lot: Vector2i = own if streets.has(own) else _nearest(face_lots(r, n), streets, own)
			best = {"ok": true, "face": n, "look": -n, "front": _front(r, n, Vector2(street_lot) + Vector2(0.5, 0.5)),
				"street_lot": street_lot, "footprint": r, "street_count": count}
	return best


## The roof (BU, world height) of the building on `lot`: the highest prism top of that building; the ground there when
## no building stands on the lot.
static func building_top(m: CityModel, lot: Vector2i) -> float:
	var r := footprint(m, lot)
	var top := m.ground_at(Vector2(lot) + Vector2(0.5, 0.5))
	for pr: Dictionary in m.prisms:
		if (pr["cell"] as Rect2i).intersects(r):
			top = maxf(top, float(pr["y0"]) + float(pr["h"]))
	return top


## The final street camera for `lot`: standing IN the lot's real street, looking down it at the frontage, so the frame is
## a street (the building, its neighbours' shopfronts along the same frontage, the road, sky up the street), not a lone
## tower. The street camera's lens (CityZoomRules.street_cam: zr_fov, zr_eye_bu, zr_near) and a level look; the eye stands
## `zr_to_across_share` of the street's depth out from the face (street_depth), on a street lot up to `zr_to_back_lots`
## back along the street (eye_spot), and aims at the face line `zr_to_aim_ahead_lots` past the lot, at most
## `zr_to_yaw_max_deg` off the face's normal. The focus is never nearer than `zr_to_d_min_bu`; the horizon (lens shift)
## sits at `zr_to_horizon` of the frame. The eye stands `zr_eye_bu` over the ground under it or the frontage's ground, the
## higher. Null when the lot has no street face.
static func street_pose_for_lot(cfg: CityConfig, m: CityModel, lot: Vector2i, viewport: Vector2 = Vector2(1920, 1080)) -> CityIsoCamera:
	var f := frontage(m, lot)
	if not bool(f["ok"]):
		return null
	var front: Vector2 = f["front"]
	var spot := eye_spot(cfg, m, f)
	var eye_lot: Vector2 = spot["eye"]
	var aim_lot: Vector2 = spot["aim"]
	var g_front := m.ground_at(front)
	var cam := CityZoomRules.street_cam(cfg, CityIsoCamera.lot_to_world(cfg, front, g_front), Vector2(f["look"]), viewport)
	var eye := CityIsoCamera.lot_to_world(cfg, eye_lot, maxf(m.ground_at(eye_lot), g_front) + cfg.zr_eye_bu)
	var aim := CityIsoCamera.lot_to_world(cfg, aim_lot, eye.y)
	var dl := Vector2(aim.x - eye.x, aim.z - eye.z)
	cam.yaw_deg = rad_to_deg(atan2(-dl.y, dl.x))
	cam.pitch_deg = 0.0
	var d := maxf(dl.length(), cfg.zr_to_d_min_bu)
	cam.ortho = 2.0 * d * tan(deg_to_rad(cam.fov_deg) * 0.5)
	cam.target = eye + cam.forward() * d
	cam.shift_y = cfg.zr_to_horizon - 0.5
	return cam


## The street lots straight out from the face of frontage `f` (CityZoomTo.frontage), counted from the face up to
## `zr_to_street_max_lots`: the depth of the real street the camera stands in (at least 1: the frontage has a street lot).
static func street_depth(cfg: CityConfig, m: CityModel, f: Dictionary) -> int:
	var streets := street_lots(m)
	var n: Vector2i = f["face"]
	var sl: Vector2i = f["street_lot"]
	var k := 1
	while k < cfg.zr_to_street_max_lots and streets.has(sl + n * k):
		k += 1
	return k


## Where the final street camera stands and aims (lot points) for frontage `f`: {"eye", "aim", "tangent", "back"}. The eye
## is `zr_to_across_share` of the street depth out from the face line, `back` lots along the street behind the frontage
## point (the largest of zr_to_back_lots, then quarter-lot steps down, whose lot is a real street lot and keeps the look
## within zr_to_yaw_max_deg of the face's normal); the two street directions are tried in order (the face turned
## clockwise first), the larger back wins, ties the first. The aim is the face line zr_to_aim_ahead_lots ahead.
static func eye_spot(cfg: CityConfig, m: CityModel, f: Dictionary) -> Dictionary:
	var streets := street_lots(m)
	var n := Vector2(f["face"] as Vector2i)
	var front: Vector2 = f["front"]
	var across := clampf(float(street_depth(cfg, m, f)) * cfg.zr_to_across_share, 0.5, float(cfg.zr_to_street_max_lots))
	var ahead := cfg.zr_to_aim_ahead_lots
	var back_max := clampf(across * tan(deg_to_rad(cfg.zr_to_yaw_max_deg)) - ahead, 0.0, cfg.zr_to_back_lots)
	var best := {"eye": front + n * across, "aim": front, "tangent": Vector2.ZERO, "back": -1.0}
	for t: Vector2 in [Vector2(-n.y, n.x), Vector2(n.y, -n.x)]:
		var back := back_max
		while back >= 0.0:
			var p := front + n * across - t * back
			if streets.has(Vector2i(floori(p.x), floori(p.y))):
				break
			back -= QUARTER_LOT
		if back > float(best["back"]):
			best = {"eye": front + n * across - t * maxf(back, 0.0), "aim": front + t * ahead, "tangent": t, "back": maxf(back, 0.0)}
	return best


## The street's two walls at the building on `lot` (prism key -> true): every prism standing on the lot row just inside its
## street face or on the row across the street (street_depth lots out), `zr_to_row_lots` lots either way along it (the
## building, its neighbours on the frontage, the opposite wall). The street camera's occluder melt keeps them
## (CityZoomStreet.set_hosts): the camera stands IN that street, so its walls are the frame, not occluders; what stands
## nearer the lens or behind them still melts. Empty without a street face.
static func host_keys(cfg: CityConfig, m: CityModel, lot: Vector2i) -> Dictionary:
	var out := {}
	var f := frontage(m, lot)
	if not bool(f["ok"]):
		return out
	var n: Vector2i = f["face"]
	var t := Vector2i(-n.y, n.x)
	var inner: Vector2i = f["street_lot"] - n
	var opposite: Vector2i = f["street_lot"] + n * street_depth(cfg, m, f)
	var row := {}
	for k in range(-cfg.zr_to_row_lots, cfg.zr_to_row_lots + 1):
		row[inner + t * k] = true
		row[opposite + t * k] = true
	for pr: Dictionary in m.prisms:
		var c: Rect2i = pr["cell"]
		for l: Vector2i in row:
			if c.has_point(l):
				out[int(pr["key"])] = true
				break
	return out


## The street-layer target on the lot's own street (CityZoomTarget.make: no layers, so no staged run, no infill): its
## frontage line is the face of the building on `lot`, its centre `rows / 2` lots in front of it. Null without a street face.
static func target_for_lot(cfg: CityConfig, m: CityModel, lot: Vector2i) -> CityZoomTarget:
	var f := frontage(m, lot)
	if not bool(f["ok"]):
		return null
	var look: Vector2i = f["look"]
	var front: Vector2 = f["front"]
	var t := CityZoomTarget.make(cfg, front - Vector2(look) * float(cfg.zr_stage_rows) * 0.5, look)
	return t


## The city camera the zoom starts from: on the lot's frontage point, at the final pose's yaw, the iso pitch and a
## near-orthographic lens (zr_dolly_fov0), `zr_to_city_ppb` px per BU (the City band).
static func city_pose(cfg: CityConfig, fin: CityIsoCamera) -> CityIsoCamera:
	var c := CityIsoCamera.make(cfg, _ground_point(fin), 1.0, fin.viewport)
	c.yaw_deg = fin.yaw_deg
	c.fov_deg = CityZoomRules.fov_h_of(cfg.zr_dolly_fov0, fin.viewport.x / fin.viewport.y)
	c.ortho = fin.viewport.x / cfg.zr_to_city_ppb
	return c


## PZ1: the map's camera `map_cam` (orthographic) as the zoom's first pose toward `fin`: the same target, yaw, pitch and
## frame width in a perspective lens of `zr_pz_fov0_deg` (the parallax against the map's own picture stays a pixel or two),
## at `fin`'s viewport.
static func from_map(cfg: CityConfig, map_cam: CityIsoCamera, fin: CityIsoCamera) -> CityIsoCamera:
	var c := map_cam.copy()
	c.viewport = fin.viewport
	c.fov_deg = cfg.zr_pz_fov0_deg if not map_cam.perspective() else map_cam.fov_deg
	c.shift_y = 0.0
	c.near_bu = 0.0
	c.roll_deg = 0.0
	return c


## The zoom's first pose toward `fin`: the map's live camera `map_cam` (from_map, PZ1) when given and zr_pz_on, else the
## lot's city pose (city_pose).
static func start_pose(cfg: CityConfig, fin: CityIsoCamera, map_cam: CityIsoCamera = null) -> CityIsoCamera:
	if map_cam != null and cfg.zr_pz_on:
		return from_map(cfg, map_cam, fin)
	return city_pose(cfg, fin)


## PZ1: the corridor melt (CityZoomStreet.dive_amt) at share `w` of the zoom path: from the map's camera (`from_map`) 0 while
## the map's picture lies over the dive (`fade`: zr_pz_in_fade or zr_pz_out_fade, gone at its y), up to 1 over
## zr_pz_melt_share; 1 from the city pose.
static func dive_melt(cfg: CityConfig, w: float, from_map: bool, fade: Vector2) -> float:
	if not from_map or not cfg.zr_pz_on:
		return 1.0
	return smoothstep(fade.y, fade.y + maxf(cfg.zr_pz_melt_share, 0.001), w)


## PZ1: the landing hand-over (CityZoomStreet.land_amt) at share `w` of the zoom path: 0 (the dive's corridor hidden) up to
## zr_pz_land.x, 1 (the landed street's set) from zr_pz_land.y; 0 with zr_pz_on off or an empty window (the PCN1 switch).
static func land_blend(cfg: CityConfig, w: float) -> float:
	if not cfg.zr_pz_on or cfg.zr_pz_land.x >= cfg.zr_pz_land.y:
		return 0.0
	return smoothstep(cfg.zr_pz_land.x, cfg.zr_pz_land.y, w)


## The share of the map's picture over the dive at share `w` of the zoom path (PZ1): 1 up to `fade.x`, 0 from `fade.y`
## (smoothstep between).
static func map_alpha(w: float, fade: Vector2) -> float:
	return 1.0 - smoothstep(fade.x, maxf(fade.y, fade.x + 0.001), w)


## The camera at `w` (0..1) of the zoom from `start` (start_pose: the city pose or the map's camera) to `fin`
## (street_pose_for_lot): over zr_to_push_share a push (log frame width, smootherstep) to the dolly's start (the city pose at
## zr_dolly_ppb.x), then CityZoomRules.dolly_cam. From the map's camera the push also turns the heading the short way, eases
## pitch and lens (log) and carries the target so the lot runs to the frame's middle as the frame narrows (the offset scales
## with the zoom: it never swings out of frame). From the city pose (same target, heading, pitch and lens) it is the plain push.
static func cam_at(cfg: CityConfig, start: CityIsoCamera, fin: CityIsoCamera, w: float) -> CityIsoCamera:
	var k := clampf(w, 0.0, 1.0)
	var share := clampf(cfg.zr_to_push_share, 0.0, 1.0)
	var mid := city_pose(cfg, fin)
	mid.viewport = start.viewport
	mid.distance = start.distance
	mid.ortho = start.viewport.x / cfg.zr_dolly_ppb.x
	if share > 0.0 and k < share:
		var u := _smoother(k / share)
		var c := mid.copy()
		c.ortho = exp(lerpf(log(start.ortho), log(mid.ortho), u))
		var s1 := mid.ortho / start.ortho
		var g := 1.0 - u
		if absf(1.0 - s1) > 0.001:
			g = clampf((c.ortho / start.ortho - s1) / (1.0 - s1), 0.0, 1.0)
		c.target = mid.target + (start.target - mid.target) * g
		c.yaw_deg = mid.yaw_deg + wrapf(start.yaw_deg - mid.yaw_deg, -180.0, 180.0) * (1.0 - u)
		c.pitch_deg = lerpf(start.pitch_deg, mid.pitch_deg, u)
		if start.perspective() and mid.perspective():
			c.fov_deg = exp(lerpf(log(start.fov_deg), log(mid.fov_deg), u))
		return c
	var dw := 1.0 if share >= 1.0 else (k - share) / (1.0 - share)
	return CityZoomRules.dolly_cam(cfg, mid, fin, dw)


## The street detail the zoom has added at focus scale `ppb`: the sum over the frontage dress classes (CityZoomDress /
## CityStreetPlan: roof signs, blade signs, shopfronts and fascia text, props and lamps, wet road) of their fade
## (CityZoomPlan.fade_at); 0 below the District band, where CityZoomDress builds nothing.
static func detail_at(cfg: CityConfig, ppb: float) -> float:
	if ppb < cfg.zr_band_edges.y or not cfg.zr_store_on:
		return 0.0
	var sum := 0.0
	for f: Vector4 in CityStreetPlan.fades(cfg):
		if f.y > 0.0:
			sum += CityZoomPlan.fade_at(f, ppb)
	return sum


## The zoom band (CityZoomRules.band_of the focus ppb) at `n` evenly spaced steps of the path, start and end included.
static func bands(cfg: CityConfig, start: CityIsoCamera, fin: CityIsoCamera, n: int) -> Array[int]:
	var out: Array[int] = []
	for i in n:
		var c := cam_at(cfg, start, fin, float(i) / float(maxi(n - 1, 1)))
		out.append(CityZoomRules.band_of(cfg, CityZoomLayers.focus_ppb(c)))
	return out


static func _own_street_lot(r: Rect2i, lot: Vector2i, n: Vector2i) -> Vector2i:
	if n.y != 0:
		return Vector2i(lot.x, r.position.y - 1 if n.y < 0 else r.end.y)
	return Vector2i(r.position.x - 1 if n.x < 0 else r.end.x, lot.y)


static func _nearest(lots: Array[Vector2i], streets: Dictionary, to: Vector2i) -> Vector2i:
	var best := to
	var bd := INF
	for l: Vector2i in lots:
		if streets.has(l):
			var d := Vector2(l - to).length()
			if d < bd:
				bd = d
				best = l
	return best


## The point on face `n`'s line of `r` level with lot point `at` (lot coordinates).
static func _front(r: Rect2i, n: Vector2i, at: Vector2) -> Vector2:
	if n.y < 0:
		return Vector2(at.x, float(r.position.y))
	if n.y > 0:
		return Vector2(at.x, float(r.end.y))
	if n.x < 0:
		return Vector2(float(r.position.x), at.y)
	return Vector2(float(r.end.x), at.y)


static func _ground_point(fin: CityIsoCamera) -> Vector3:
	return fin.target


static func _smoother(k: float) -> float:
	return k * k * k * (k * (k * 6.0 - 15.0) + 10.0)
