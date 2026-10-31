class_name CityZoomTarget
extends RefCounted
## ART zoom rules round 4 (fix): ONE target street segment, defined first, in lot coordinates; every pose of the zoom derives from it. Rounds 1-3 built the dolly for the prototype block
## (lot -37,-24.5) and ended it on a street chosen by eye (34.5,-9 N), so the camera swung away. The segment is the widened staged road (CityZoomStage): `centre` is the middle of its rows,
## `look` the axis look of the final camera ACROSS the street (the camera sits on the perpendicular through the centre), `rows` its width in lots, `half_len` half its length along the street.
## Pure; deterministic. The plan, district, near-street and street cameras, the dolly and the markers of the track strip all call this one definition.

var centre: Vector2 = Vector2(34.5, -7.5)
var look: Vector2i = Vector2i(0, -1)
var rows: int = 3
var half_len_lots: float = 6.0


## The default target street of the netrun view: lot (34.5, -7.5) with the camera looking N across it (its frontage line is lot y -9).
static func make(cfg: CityConfig, p_centre: Vector2 = Vector2(34.5, -7.5), p_look: Vector2i = Vector2i(0, -1)) -> CityZoomTarget:
	var t := CityZoomTarget.new()
	t.centre = p_centre
	t.look = p_look
	t.rows = cfg.zr_stage_rows
	return t


## The street heading (along the street), a unit lot vector perpendicular to the look.
func heading() -> Vector2i:
	return Vector2i(-look.y, look.x)


## The frontage point (lot coordinates) the final street camera looks at: the far edge of the staged rows.
func frontage_lot() -> Vector2:
	return centre + Vector2(look) * float(rows) * 0.5


## The two end lots (lot coordinates) of the segment along its heading.
func end_lots() -> Array[Vector2]:
	var h := Vector2(heading())
	return [centre - h * half_len_lots, centre + h * half_len_lots]


## The world point of the centre on the ground `g` (BU).
func centre_world(cfg: CityConfig, g: float = 0.0) -> Vector3:
	return CityIsoCamera.lot_to_world(cfg, centre, g)


## The angle (degrees) between the camera's forward and the direction from its eye to world point `p`.
static func angle_to(cam: CityIsoCamera, p: Vector3) -> float:
	var d := (p - cam.eye()).normalized()
	return rad_to_deg(acos(clampf(d.dot(cam.forward().normalized()), -1.0, 1.0)))


## The shortest signed yaw change (degrees) from `a` to `b`.
static func yaw_step(a: float, b: float) -> float:
	return wrapf(b - a, -180.0, 180.0)
