class_name HqPose
extends RefCounted
## A stand of the camera before their tower, in the tower's own frame: where the eye is and what it looks at, in metres (right, up, down the
## avenue), and the lens. `CameraPath` moves between them: distance, height and lens change by ratio, so one move goes from the city's
## slant (a very long lens far away) down to the street without a break. A pose is never changed after it is made.

## The lens (degrees up and down) that stands for the slant, which has none.
const SLANT_LENS := 1.6
## How the height falls against the distance: over 1 it stays up over the roofs and comes down late.
const DIP := 2.0
## In which share of the way in the eye comes over the avenue's middle, and how early it turns to the tower (1: evenly).
const OVER := Vector2(0.3, 0.76)
const DRAWN := 1.5
const LEAST := 1.0

var eye := Vector3.ZERO
var target := Vector3.ZERO
## Degrees up and down.
var lens := 50.0


func _init(p_eye := Vector3.ZERO, p_target := Vector3.ZERO, p_lens := 50.0) -> void:
	eye = p_eye
	target = p_target
	lens = p_lens


## The street before the gate, the whole tower in the picture.
static func face() -> HqPose:
	return HqPose.new(Vector3(20, 6, 980), Vector3(-8, 425, 0), 62.0)


## Before the top of the helix, level with it: where the last fight was.
static func crown() -> HqPose:
	return HqPose.new(Vector3(26, 700, 330), Vector3(-4, 690, 0), 62.0)


## Close to the gate.
static func gate() -> HqPose:
	return HqPose.new(Vector3(28, 5, 430), Vector3(-20, 110, 0), 62.0)


## From the street up at the board of power `i`, with a longer lens.
static func board(i: int) -> HqPose:
	return HqPose.new(face().eye, GenomeCoreMesher.board(i), 12.0)


## The whole city with a horizon, the tower in it.
static func far() -> HqPose:
	return HqPose.new(Vector3(250, 1250, 4700), Vector3(560, 60, 0), 40.0)


## The pose that shows what `cam` (a slant without a lens) shows; `metre` = world units a metre.
static func of_slant(cam: CityIsoCamera, metre: float) -> HqPose:
	var high := cam.ortho * cam.viewport.y / cam.viewport.x
	var back := high * 0.5 / tan(deg_to_rad(SLANT_LENS) * 0.5)
	return HqPose.new(_mine((cam.target - cam.forward() * back) / metre), _mine(cam.target / metre), SLANT_LENS)


## The same as a `CityPose` for a picture `wide_to_high` as wide as high.
func city_pose(metre: float, wide_to_high: float) -> CityPose:
	var from := _world(eye) * metre
	var to := _world(target) * metre
	var way := (to - from).normalized()
	var flat := rad_to_deg(2.0 * atan(tan(deg_to_rad(lens) * 0.5) * wide_to_high))
	return CityPose.new(to, rad_to_deg(atan2(-way.z, way.x)), -rad_to_deg(asin(way.y)), 2.0 * from.distance_to(to) * tan(deg_to_rad(flat) * 0.5), flat)


## The pose `share` (0 to 1) of the way to `other`.
func mix(other: HqPose, share: float) -> HqPose:
	if share <= 0.0:
		return self
	if share >= 1.0:
		return other
	var out := HqPose.new()
	var dip := pow(share, DIP) if other.eye.y < eye.y else 1.0 - pow(1.0 - share, DIP)
	out.eye.y = _by_ratio(eye.y, other.eye.y, dip)
	out.eye.z = _by_ratio(eye.z, other.eye.z, share)
	out.lens = _by_ratio(lens, other.lens, share)
	# over the middle of the avenue before the roofs are reached, the tower drawn in early; on the way back the same path
	var in_way := other.eye.z < eye.z
	var near := share if in_way else 1.0 - share
	var gone := absf(out.eye.z - eye.z) / maxf(absf(other.eye.z - eye.z), LEAST)
	var off := (1.0 - gone if in_way else gone) * (1.0 - smoothstep(OVER.x, OVER.y, near))
	var turned := 1.0 - pow(1.0 - near, DRAWN)
	if absf(other.eye.z - eye.z) < LEAST:
		off = 1.0 - share
		turned = share
	out.eye.x = lerpf(other.eye.x, eye.x, off) if in_way else lerpf(eye.x, other.eye.x, off)
	out.target = target.lerp(other.target, turned if in_way else 1.0 - turned)
	return out


## How far the eye is from what it looks at (metres).
func reach() -> float:
	return eye.distance_to(target)


static func _by_ratio(a: float, b: float, share: float) -> float:
	return maxf(a, LEAST) * pow(maxf(b, LEAST) / maxf(a, LEAST), share)


## City metres (x, up, y) in the tower's frame, and back.
static func _mine(p: Vector3) -> Vector3:
	var q := (Vector2(p.x, p.z) - TheirHq.FOOT).rotated(TheirHq.TURN)
	return Vector3(q.x, p.y, q.y)


static func _world(p: Vector3) -> Vector3:
	var q := TheirHq.spot(p.z, p.x)
	return Vector3(q.x, p.y, q.y)
