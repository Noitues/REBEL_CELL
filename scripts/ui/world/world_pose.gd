class_name WorldPose
extends CityPose
## A stand of the World's camera. Between the slant (no lens) and a stand with depth the lens opens by ratio from almost nothing, so that no frame jumps,
## and the eye lies down only when it is near; both ways are the same way.

## The narrowest lens the slant opens from (degrees): the slant's own picture, to the pixel.
const LEAST := 0.1
## From this share of the way on the eye lies down: early enough to see walls, signs and streets on the way and not roofs only.
const LIES := 0.18


## `pose` as one of these.
static func from(pose: CityPose) -> WorldPose:
	return WorldPose.new(pose.target, pose.yaw, pose.pitch, pose.wide, pose.lens)


## The pose `share` (0 to 1) of the way to `other`.
func mix(other: CityPose, share: float) -> CityPose:
	if share <= 0.0:
		return self
	if share >= 1.0:
		return other
	if (lens > 0.0) == (other.lens > 0.0):
		return from(CameraPath.between(self, other, share))
	if lens > 0.0:
		return from(other).mix(self, 1.0 - share)
	var p := from(CameraPath.between(self, other, share))
	p.pitch = lerpf(pitch, other.pitch, smoothstep(LIES, 1.0, share))
	p.lens = LEAST * pow(other.lens / LEAST, smoothstep(0.0, 0.9, share))
	return p
