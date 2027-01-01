class_name LodLabMath
extends RefCounted
## Pure helpers of the LOD lab: the camera that forces a band, the pixel box of a world box, crop boxes for the sheet cells.


## The camera that shows `focus` at `ppb` px per BU (1080 p): ortho iso for City and District, perspective (fov zr_fov) for Near-street and Street.
static func camera(cfg: CityConfig, band: int, ppb: float, focus: Vector3, look: Vector2, viewport: Vector2 = Vector2(1920, 1080), low: bool = false) -> CityIsoCamera:
	var c := CityIsoCamera.new()
	c.viewport = viewport
	var s := viewport.y / 1080.0
	if band <= CityZoomRules.Band.DISTRICT:
		c.yaw_deg = 135.0
		c.pitch_deg = 40.0
		c.ortho = viewport.x / (ppb * s)
		c.target = focus
		return c
	var l := look.normalized()
	var d := CityZoomRules.dist_for(cfg.zr_fov, ppb * s, viewport.y)
	c.yaw_deg = rad_to_deg(atan2(-l.y, l.x))
	c.pitch_deg = (22.0 if low else 14.0) if band == CityZoomRules.Band.NEAR else (10.0 if low else 0.0)  # a ground-level subject is seen from above
	c.fov_deg = CityZoomRules.fov_h_of(cfg.zr_fov, viewport.x / viewport.y)
	c.near_bu = cfg.zr_near
	c.ortho = 2.0 * d * tan(deg_to_rad(c.fov_deg) * 0.5)
	c.target = focus
	return c


## The screen rect (px) of the world box centred `c` with size `ext` (BU) seen by `cam`; points behind the eye are ignored.
static func project_box(cam: CityIsoCamera, c: Vector3, ext: Vector3) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in 8:
		var o := Vector3(ext.x * (0.5 if i & 1 else -0.5), ext.y * (0.5 if i & 2 else -0.5), ext.z * (0.5 if i & 4 else -0.5))
		var p := cam.project(c + o)
		if p == Vector2.INF:
			continue
		lo = lo.min(p)
		hi = hi.max(p)
	if lo.x == INF:
		return Rect2(cam.viewport * 0.25, cam.viewport * 0.5)
	return Rect2(lo, hi - lo)


## `r` grown about its centre by factor `k` (at least 60 px each way).
static func grow(r: Rect2, k: float) -> Rect2:
	var s := Vector2(maxf(r.size.x * k, 60.0), maxf(r.size.y * k, 60.0))
	return Rect2(r.get_center() - s * 0.5, s)


## The crop (px) for a cell of aspect `aspect` (w / h): `r` padded by `margin`, widened to the aspect, shifted inside the frame, shrunk to fit it.
static func crop_box(r: Rect2, aspect: float, margin: float, frame: Vector2) -> Rect2:
	var w := maxf(r.size.x * margin, 8.0)
	var h := maxf(r.size.y * margin, 8.0)
	if w / h < aspect:
		w = h * aspect
	else:
		h = w / aspect
	var k := minf(1.0, minf(frame.x / w, frame.y / h))
	w *= k
	h *= k
	var c := r.get_center()
	var x := clampf(c.x - w * 0.5, 0.0, frame.x - w)
	var y := clampf(c.y - h * 0.5, 0.0, frame.y - h)
	return Rect2(x, y, w, h)


## The world box (centre, size) a `focus` of an element looks at: "" the whole target, "ground" the ground floor band, "fascia" the sign line, "podium" floors 2-8, "roof" the top, "tree" / "lawn" the planting.
static func focus_box(c: Vector3, ext: Vector3, focus: String, lab: bool) -> Dictionary:
	var base_y := c.y - ext.y * 0.5
	match focus:
		"ground":
			return {"c": Vector3(c.x, base_y + 3.0, c.z), "ext": Vector3(ext.x, 6.0, 2.0)}
		"fascia":
			return {"c": Vector3(c.x, base_y + 2.6, c.z), "ext": Vector3(minf(ext.x, 5.0), 1.6, 1.0)}
		"podium":
			return {"c": Vector3(c.x, base_y + 12.0, c.z), "ext": Vector3(ext.x, 14.0, 2.0)}
		"blade":
			return {"c": Vector3(c.x, base_y + 7.0, c.z), "ext": Vector3(ext.x, 10.0, 2.0)}
		"roof":
			return {"c": Vector3(c.x, base_y + ext.y, c.z), "ext": Vector3(ext.x, 6.0, ext.z)}
		"hero":
			return {"c": Vector3(c.x, base_y + ext.y * 0.8, c.z), "ext": Vector3(ext.x, 12.0, 2.0)}
		"lamp":
			return {"c": Vector3(c.x, base_y + 3.5, c.z), "ext": Vector3(ext.x, 8.0, 4.0)}
		"tree":
			return {"c": c, "ext": Vector3(3.0, 3.0, 3.0)}
		"lawn":
			return {"c": c, "ext": Vector3(ext.x * 2.0, 2.0, ext.z * 2.0)}
	return {"c": c, "ext": ext}
