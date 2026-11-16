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
## Campaign B depth: the number of street layers the segment holds (0 = the round-4 fixed segment of `make`) and their pitch along the street in lots.
var layers: int = 0
var pitch_lots: float = 0.0


## The default target street of the netrun view: lot (34.5, -7.5) with the camera looking N across it (its frontage line is lot y -9).
static func make(cfg: CityConfig, p_centre: Vector2 = Vector2(34.5, -7.5), p_look: Vector2i = Vector2i(0, -1)) -> CityZoomTarget:
	var t := CityZoomTarget.new()
	t.centre = p_centre
	t.look = p_look
	t.rows = cfg.zr_stage_rows
	return t


## Half the segment length (lots) for a street of `p_layers` layers: layers x zr_layer_pitch_lots / 2 + zr_segment_margin_lots.
static func half_len_for(cfg: CityConfig, p_layers: int) -> float:
	return float(maxi(p_layers, 1)) * cfg.zr_layer_pitch_lots * 0.5 + cfg.zr_segment_margin_lots


## A depth-aware target: the segment at `p_centre` looking `p_look`, long enough for `p_layers` layers at zr_layer_pitch_lots (8 layers: 18 lots, 10 layers: 22 lots with the shipped config).
static func for_layers(cfg: CityConfig, p_layers: int, p_centre: Vector2 = Vector2(34.5, -7.5), p_look: Vector2i = Vector2i(0, -1)) -> CityZoomTarget:
	var t := make(cfg, p_centre, p_look)
	t.layers = maxi(p_layers, 1)
	t.pitch_lots = cfg.zr_layer_pitch_lots
	t.half_len_lots = half_len_for(cfg, t.layers)
	return t


## The along-street offset (lots from the centre, along `heading()`) of the middle of layer `k` (0 = the first layer, at the negative end). Clamped to the layer range.
func layer_along(k: int) -> float:
	var n := maxi(layers, 1)
	return (float(clampi(k, 0, n - 1)) + 0.5 - float(n) * 0.5) * pitch_lots


## The along-street offset (lots) the street camera takes to show `along`: clamped so the frame (CityZoomFrame.half_width_lots at the facade) never leaves the segment.
func camera_along(cfg: CityConfig, along: float) -> float:
	var lim := maxf(half_len_lots - CityZoomFrame.half_width_lots(cfg), 0.0)
	return clampf(along, -lim, lim)


## The camera's along-street offset (lots) for layer `k`: the layer middle, clamped to the segment (the end layers share the end pose and sit inside its edge margin).
func layer_camera_along(cfg: CityConfig, k: int) -> float:
	return camera_along(cfg, layer_along(k))


## The frontage point (lot coordinates) `along` lots from the centre along the street.
func frontage_at(along: float) -> Vector2:
	return frontage_lot() + Vector2(heading()) * along


## The street camera (CityZoomRules.street_cam) at `along` lots from the centre, the frontage on ground `g` (BU). Slide it with `layer_camera_along`.
func street_cam_at(cfg: CityConfig, along: float, g: float = 0.0) -> CityIsoCamera:
	return CityZoomRules.street_cam(cfg, CityIsoCamera.lot_to_world(cfg, frontage_at(along), g), Vector2(float(look.x), float(look.y)))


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
