class_name EyePose
extends WorldPose
## A stand of the World's camera on a way that is the eye's own: between two of these the eye goes straight from place to place and turns as it goes, however
## far off what each looks at is said to be. (A `WorldPose` moves the point looked at; with a horizon behind the picture that point is kilometres away.)

var eye := Vector3.ZERO
var way := Vector3.FORWARD
## From the eye to what it looks at, world units.
var reach := 1.0


## The stand of an eye at `p_eye` that looks along `p_way`, `p_lens` degrees from side to side.
static func at(p_eye: Vector3, p_way: Vector3, p_lens: float, p_reach: float) -> EyePose:
	var w := p_way.normalized()
	var out := EyePose.new(p_eye + w * p_reach, rad_to_deg(atan2(-w.z, w.x)), -rad_to_deg(asin(w.y)), 2.0 * p_reach * tan(deg_to_rad(p_lens) * 0.5), p_lens)
	out.eye = p_eye
	out.way = w
	out.reach = p_reach
	return out


## `pose` as one of these: the same picture. It needs a lens.
static func seeing(pose: CityPose) -> EyePose:
	if pose is EyePose:
		return pose
	var y := deg_to_rad(pose.yaw)
	var down := deg_to_rad(pose.pitch)
	var w := Vector3(cos(y) * cos(down), -sin(down), -sin(y) * cos(down))
	var far := pose.wide / (2.0 * tan(deg_to_rad(pose.lens) * 0.5))
	return at(pose.target - w * far, w, pose.lens, far)


func mix(other: CityPose, share: float) -> CityPose:
	if share <= 0.0:
		return self
	if share >= 1.0:
		return other
	if other.lens <= 0.0:
		return super(other, share)
	var b := seeing(other)
	return at(eye.lerp(b.eye, share), way.slerp(b.way, share), lerpf(lens, b.lens, share), reach * pow(b.reach / reach, share))
