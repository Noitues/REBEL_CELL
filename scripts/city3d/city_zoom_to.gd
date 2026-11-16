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


## The final street camera for `lot`: the street camera (CityZoomRules.street_cam's lens, eye height and look) on the
## lot's frontage (the face line in front of it, on the real ground), looking across the real street at the face, framed
## for the real building: the distance makes its height fill `zr_to_fill_h` of the frame (never nearer than
## `zr_to_d_min_bu`, never farther than the street camera's own distance), the horizon (lens shift) puts its roof
## `zr_to_top_share` from the frame top (between mid-frame and zr_horizon). The eye stands `zr_eye_bu` over the ground
## under it or the frontage's ground, the higher (a camera behind a rise would look into the slope). Null when the lot has
## no street face.
static func street_pose_for_lot(cfg: CityConfig, m: CityModel, lot: Vector2i, viewport: Vector2 = Vector2(1920, 1080)) -> CityIsoCamera:
	var f := frontage(m, lot)
	if not bool(f["ok"]):
		return null
	var front: Vector2 = f["front"]
	var look: Vector2i = f["look"]
	var g_front := m.ground_at(front)
	var cam := CityZoomRules.street_cam(cfg, CityIsoCamera.lot_to_world(cfg, front, g_front), Vector2(look), viewport)
	var tan_v := tan(deg_to_rad(cfg.zr_fov * 0.5))
	var d_street := cam.eye_distance()
	var rise := maxf(building_top(m, lot) - g_front, cfg.zr_eye_bu)
	var d := clampf(rise / (maxf(cfg.zr_to_fill_h, 0.05) * 2.0 * tan_v), minf(cfg.zr_to_d_min_bu, d_street), d_street)
	var fw := cam.forward()
	var face_w := CityIsoCamera.lot_to_world(cfg, front, g_front)
	cam.ortho = 2.0 * d * tan(deg_to_rad(cam.fov_deg) * 0.5)
	var eye := Vector3(face_w.x - fw.x * d, 0.0, face_w.z - fw.z * d)
	var ge := maxf(m.ground_at(CityIsoCamera.world_to_lot(cfg, eye)), g_front)  # on the street: never under the frontage's ground
	eye.y = ge + cfg.zr_eye_bu
	cam.target = eye + fw * d
	var above := (building_top(m, lot) - eye.y) / d
	cam.shift_y = clampf(cfg.zr_to_top_share + above / (2.0 * tan_v), 0.5, cfg.zr_horizon) - 0.5
	return cam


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


## The camera at `w` (0..1) of the zoom from `start` (city_pose) to `fin` (street_pose_for_lot): over zr_to_push_share a
## straight push on the lot (log ppb, smootherstep) to the dolly's start (zr_dolly_ppb.x), then CityZoomRules.dolly_cam.
static func cam_at(cfg: CityConfig, start: CityIsoCamera, fin: CityIsoCamera, w: float) -> CityIsoCamera:
	var k := clampf(w, 0.0, 1.0)
	var share := clampf(cfg.zr_to_push_share, 0.0, 1.0)
	var mid := start.copy()
	mid.ortho = start.viewport.x / cfg.zr_dolly_ppb.x
	if share > 0.0 and k < share:
		var u := _smoother(k / share)
		var c := start.copy()
		c.ortho = exp(lerpf(log(start.ortho), log(mid.ortho), u))
		return c
	var dw := 1.0 if share >= 1.0 else (k - share) / (1.0 - share)
	return CityZoomRules.dolly_cam(cfg, mid, fin, dw)


## The zoom band (CityZoomRules.band_of the focus ppb) at `n` evenly spaced steps of the path, start and end included.
static func bands(cfg: CityConfig, start: CityIsoCamera, fin: CityIsoCamera, n: int) -> Array[int]:
	var out: Array[int] = []
	for i in n:
		var c := cam_at(cfg, start, fin, float(i) / float(maxi(n - 1, 1)))
		out.append(CityZoomRules.band_of(cfg, CityZoomLayers.focus_ppb(c)))
	return out


## A building lot next to HQ `corp` (tests and captures until the rules hand over real lot ids): the first of lots_by_hq,
## or `fallback` when there is none.
static func lot_by_hq(cfg: CityConfig, m: CityModel, corp: StringName, fallback: Vector2i = Vector2i.ZERO) -> Vector2i:
	var ls := lots_by_hq(cfg, m, corp, 1)
	return ls[0] if not ls.is_empty() else fallback


## The building lots near HQ `corp`, one per building, up to `count`: the lots in the rings zr_to_hq_rings.x .. y
## round the HQ rect that hold a non-HQ building (more than one lot, at least zr_to_min_h_bu tall) with a street face,
## nearest ring first, then lot y, then x.
static func lots_by_hq(cfg: CityConfig, m: CityModel, corp: StringName, count: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not m.hqs.has(corp) and not m.hqs.has(String(corp)):
		return out
	var hq: Rect2i = m.hqs[corp] if m.hqs.has(corp) else m.hqs[String(corp)]
	var seen := {}
	for ring in range(maxi(cfg.zr_to_hq_rings.x, 1), maxi(cfg.zr_to_hq_rings.y, cfg.zr_to_hq_rings.x) + 1):
		var r := hq.grow(ring)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var l := Vector2i(x, y)
				if hq.grow(ring - 1).has_point(l):
					continue
				var n := prism_at(m, l)
				if n < 0 or (m.prisms[n]["cell"] as Rect2i) == hq:
					continue
				var fp := footprint(m, l)
				if fp.get_area() < 2 or float(m.prisms[n]["h"]) < cfg.zr_to_min_h_bu:
					continue
				if seen.has(fp) or not bool(frontage(m, l)["ok"]):
					continue
				seen[fp] = true
				out.append(l)
				if out.size() >= count:
					return out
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
