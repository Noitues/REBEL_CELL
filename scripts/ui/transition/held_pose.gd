class_name HeldPose
extends RefCounted
## A stand of a city camera that knows one ground point and the screen pixel it is on. Between two of them that pixel goes in a straight line, so the eye never
## loses the place (docs/storyboards/transitions/F2_city_to_posts.md): the width changes by ratio, yaw and pitch evenly, and the camera's
## target follows from the rest. A pose for `CameraPath` (it has `mix`); never changed after it is made. Orthographic cameras only.

var held := Vector3.ZERO  # the ground point, world units
var px := Vector2.ZERO  # the pixel it is on
var yaw := 0.0
var pitch := 0.0
var wide := 1.0  # the picture's width, world units


func _init(p_held := Vector3.ZERO, p_px := Vector2.ZERO, p_yaw := 0.0, p_pitch := 0.0, p_wide := 1.0) -> void:
	held = p_held
	px = p_px
	yaw = p_yaw
	pitch = p_pitch
	wide = p_wide


## What `cam` shows now, held at ground point `p_held`.
static func of(cam: CityIsoCamera, p_held: Vector3) -> HeldPose:
	return HeldPose.new(p_held, cam.project(p_held), cam.yaw_deg, cam.pitch_deg, cam.ortho)


## The pose `share` (0 to 1) of the way to `other`, which holds the same point.
func mix(other: HeldPose, share: float) -> HeldPose:
	return HeldPose.new(held.lerp(other.held, share), px.lerp(other.px, share), yaw + wrapf(other.yaw - yaw, -180.0, 180.0) * share,
		lerpf(pitch, other.pitch, share), wide * pow(other.wide / wide, share))


## Puts `cam` there; its screen size stays.
func put(cam: CityIsoCamera) -> void:
	cam.yaw_deg = yaw
	cam.pitch_deg = pitch
	cam.ortho = wide
	cam.fov_deg = 0.0
	cam.target = held
	cam.target += held - cam.unproject(px, held.y)
