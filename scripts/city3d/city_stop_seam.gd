class_name CityStopSeam
extends RefCounted
## B-108 (art lane B; morning item 12.2's default: the city provides the stop positions, the raid view draws them):
## where a city shows a lot point on its host's screen. It carries the camera the city is shown with (CityView3D.iso,
## in the city's viewport px), the city's ground, and the rect the host draws the city's picture at (the raid view's
## board rect, host px), so a screen mark laid from it sits on the city picture exactly. The stops float as the B-106
## map's do (`stop_lift`: CityMapMarks' stop rings' height over the roofs' ground). Pure, no nodes; reads only.

var cfg: CityConfig = null
var cam: CityIsoCamera = null
## Lot -> ground height (BU); invalid = sea level (no model yet, or no rendering city).
var ground: Callable = Callable()
## Where the host draws the city's picture (host px).
var picture: Rect2 = Rect2()


## A seam for camera `p_cam` (its viewport is the city's) over ground `p_ground`, the picture drawn at `p_picture`.
static func make(p_cfg: CityConfig, p_cam: CityIsoCamera, p_ground: Callable, p_picture: Rect2) -> CityStopSeam:
	var s := CityStopSeam.new()
	s.cfg = p_cfg
	s.cam = p_cam
	s.ground = p_ground
	s.picture = p_picture
	return s


## The stop rings' float over the ground (BU): the B-106 map's (CityMapMarks' stop rings, `zr_mm_stop_float_bu`).
static func stop_lift(p_cfg: CityConfig) -> float:
	return p_cfg.zr_mm_lift_bu + p_cfg.zr_mm_stop_float_bu + p_cfg.zr_mm_over_lift_bu


## Host px per city viewport px (the picture's stretch; ONE when the city renders at the picture's size).
func px_scale() -> Vector2:
	var vp: Vector2 = cam.viewport
	return Vector2(picture.size.x / vp.x if vp.x > 0.0 else 1.0, picture.size.y / vp.y if vp.y > 0.0 else 1.0)


## World BU per host px across the picture (a mark's px size as a world length).
func bpp() -> float:
	return cam.ortho / maxf(picture.size.x, 1.0)


## City viewport px `q` in host px (INF stays INF).
func to_host(q: Vector2) -> Vector2:
	return picture.position + q * px_scale() if q != Vector2.INF else Vector2.INF


## Every city viewport px point of `pts` in host px (INF points dropped).
func host_points(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		if q != Vector2.INF:
			out.append(to_host(q))
	return out


## World point `w` in host px (INF when the camera cannot see it).
func project(w: Vector3) -> Vector2:
	return to_host(cam.project(w))


## The world point of lot point `lot` at `lift` BU over the city's ground.
func lot_point(lot: Vector2, lift: float) -> Vector3:
	return CityIsoCamera.lot_to_world(cfg, lot, (float(ground.call(lot)) if ground.is_valid() else 0.0) + lift)


## The screen position (host px) of a stop on building cell `cell` (lots): its centre at the stop rings' float.
func stop_pos(cell: Rect2i) -> Vector2:
	return project(lot_point(Vector2(cell.position) + Vector2(cell.size) * 0.5, stop_lift(cfg)))


## Route `lots` (lot centres) at the stop rings' float, in host px (points the camera cannot see dropped).
func route(lots: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var lift: float = stop_lift(cfg)
	for lp in lots:
		var q: Vector2 = project(lot_point(lp, lift))
		if q != Vector2.INF:
			out.append(q)
	return out
