class_name CameraPath
extends RefCounted
## A camera move from pose to pose as pure maths: the same second gives the same pose. No node, no clock
## (docs/storyboards/SHARED.md 1). `CameraRun` plays one.
##
## A pose is any value with `mix(other, share) -> pose`: `CityPose` over the city, `NetrunPose` in the street. One path, one kind.
## Between two city poses the width changes by ratio (halving looks the same at any height), the target in step with the width
## (so a place slides to the middle in a straight line on the screen), the yaw the short way round, the pitch evenly.

## The shapes of a move. TRAVEL: slow, fast, slow. ANSWER: fast at once, long settle. FALL: ends at speed, for a cover to cut into.
## LAND: enters at speed, settles. DRIFT: even.
const EASES: Array[StringName] = [&"travel", &"answer", &"fall", &"land", &"drift"]
## The narrowest lens between an orthographic and a perspective pose (below it the eye would stand out of reach).
const LEAST_LENS := 3.0
## Below this change of width (natural log) the target follows the ease itself.
const STILL_WIDE := 0.0001
## The speed of FALL at its end and of LAND at its start, times the even speed.
const JOIN_SPEED := 2.0

var _from: RefCounted
var _steps: Array[Dictionary] = []


func _init(from: RefCounted) -> void:
	assert(from.has_method(&"mix"), "CameraPath: a pose needs mix(other, share)")
	_from = from


## Adds a move to `pose` over `seconds`. Returns the path.
func to(pose: RefCounted, seconds: float, ease: StringName = &"travel") -> CameraPath:
	assert(_kin(pose, _from) or _kin(_from, pose), "CameraPath: one kind of pose in a path")
	assert(ease in EASES, "CameraPath: no ease called %s" % ease)
	_steps.append({"pose": pose, "seconds": maxf(0.0, seconds), "ease": ease})
	return self


## True when `a` is of `b`'s kind or of one made from it (an `EyePose` is a `WorldPose`): the two can be mixed.
static func _kin(a: RefCounted, b: RefCounted) -> bool:
	var kind: Script = a.get_script()
	while kind != null and kind != b.get_script():
		kind = kind.get_base_script()
	return kind != null


## Adds a stop of `seconds`. Returns the path.
func rest(seconds: float) -> CameraPath:
	return to(last(), seconds, &"drift")


## The whole path's length.
func seconds() -> float:
	var sum := 0.0
	for s in _steps:
		sum += float(s["seconds"])
	return sum


## The pose the path starts from.
func first() -> RefCounted:
	return _from


## The pose the path ends at.
func last() -> RefCounted:
	return _from if _steps.is_empty() else _steps[-1]["pose"]


## The pose `t` seconds in (before the start: the first pose; after the end: the last).
func at(t: float) -> RefCounted:
	var a := _from
	for s in _steps:
		var b: RefCounted = s["pose"]
		var long: float = s["seconds"]
		if t < long:
			return a.call(&"mix", b, eased(s["ease"], t / long))
		t -= long
		a = b
	return a


## The city pose `share` (0 to 1) of the way from `a` to `b`.
static func between(a: CityPose, b: CityPose, share: float) -> CityPose:
	if share <= 0.0:
		return a
	if share >= 1.0:
		return b
	var grown := log(b.wide / a.wide)
	var wide := a.wide * exp(grown * share)
	var slid := share if absf(grown) < STILL_WIDE else (wide - a.wide) / (b.wide - a.wide)
	var lens := lerpf(a.lens, b.lens, share)
	if a.lens > 0.0 or b.lens > 0.0:
		lens = maxf(lens, LEAST_LENS)
	return CityPose.new(a.target.lerp(b.target, slid), a.yaw + wrapf(b.yaw - a.yaw, -180.0, 180.0) * share, lerpf(a.pitch, b.pitch, share), wide, lens)


## The share of the way at `u` (0 to 1) of the time.
static func eased(ease: StringName, u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	match ease:
		&"travel":
			return smoothstep(0.0, 1.0, u)
		&"answer":
			return 1.0 - pow(1.0 - u, 3.0)
		&"fall":
			return pow(u, JOIN_SPEED)
		&"land":
			return 1.0 - pow(1.0 - u, JOIN_SPEED)
	return u


## The seconds a LAND from `c` to `d` must take to enter at the speed at which a FALL from `a` to `b` in `fall_seconds` ended,
## both measured by the ratio of their widths; `fall_seconds` when either keeps its width.
static func land_seconds(a: CityPose, b: CityPose, fall_seconds: float, c: CityPose, d: CityPose) -> float:
	var fell := absf(log(b.wide / a.wide))
	var lands := absf(log(d.wide / c.wide))
	return fall_seconds if fell < STILL_WIDE or lands < STILL_WIDE else fall_seconds * lands / fell
