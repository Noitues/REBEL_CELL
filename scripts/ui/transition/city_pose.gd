class_name CityPose
extends RefCounted
## One stand of a city camera as a value: what `CityIsoCamera` holds, without the screen size. The transitions move
## between these (docs/storyboards/SHARED.md 1). A pose is never changed after it is made: every call gives a new one.

## The ground point looked at, world units.
var target := Vector3.ZERO
## Degrees; 90 looks straight down.
var yaw := 0.0
var pitch := 0.0
## The picture's width at the target, world units: the height of the eye.
var wide := 1.0
## Horizontal field of view, degrees; 0 = orthographic.
var lens := 0.0


func _init(p_target := Vector3.ZERO, p_yaw := 0.0, p_pitch := 0.0, p_wide := 1.0, p_lens := 0.0) -> void:
	target = p_target
	yaw = p_yaw
	pitch = p_pitch
	wide = p_wide
	lens = p_lens


## What `cam` shows now.
static func of(cam: CityIsoCamera) -> CityPose:
	return CityPose.new(cam.target, cam.yaw_deg, cam.pitch_deg, cam.ortho, cam.fov_deg)


## Writes the five fields into `cam`, nothing else.
func put(cam: CityIsoCamera) -> void:
	cam.target = target
	cam.yaw_deg = yaw
	cam.pitch_deg = pitch
	cam.ortho = wide
	cam.fov_deg = lens


## The same place, the picture `share_wide` as wide, turned by `d_yaw` and tilted by `d_pitch` degrees.
func leaned(share_wide: float, d_yaw := 0.0, d_pitch := 0.0) -> CityPose:
	return CityPose.new(target, yaw + d_yaw, pitch + d_pitch, wide * share_wide, lens)


## The pose `share` (0 to 1) of the way to `other` (`CameraPath` asks this of every kind of pose).
func mix(other: CityPose, share: float) -> CityPose:
	return CameraPath.between(self, other, share)


## True when `other` shows the same picture.
func same_as(other: CityPose) -> bool:
	return target.is_equal_approx(other.target) and is_equal_approx(wrapf(yaw - other.yaw, -180.0, 180.0), 0.0) \
		and is_equal_approx(pitch, other.pitch) and is_equal_approx(wide, other.wide) and is_equal_approx(lens, other.lens)
