class_name HqPose
extends RefCounted
## A stand before their HQ in the `World`: where the eye is, which way it looks, its lens. `CameraPath` moves between them as an eye would: out of a street
## straight up before it goes anywhere, and down into one the same way. `world_pose` is what the World's camera takes. A stand is never changed after it is made.
##
## They stand in the real street that runs at THE GENOME CORE from the south; the run at their HQ takes place in it. Points are metres of the city:
## x east, y up, z south.

## Where the street is looked from; a near stand is told to look at a point so close before the eye, for the World lights a street by how wide the picture is.
const EYE := Vector3(-3149, 6, -492)
const NEAR := 90.0
## The same for the stand with a horizon: the farther, the thinner the World's haze.
const FAR := 11000.0
## How much later than its height the eye's place on the map moves when it rises.
const LATE := 3.4
const EARLY := 3.0
## On a way the eye holds the Core at this height (metres).
const HELD := 370.0

var eye := Vector3.ZERO
var way := Vector3.FORWARD
## Degrees from side to side.
var lens := 60.0
## Metres from the eye to what it is told to look at.
var reach := NEAR


func _init(p_eye := Vector3.ZERO, p_way := Vector3.FORWARD, p_lens := 60.0, p_reach := NEAR) -> void:
	eye = p_eye
	way = p_way
	lens = p_lens
	reach = p_reach


## The stand of an eye at `from` that looks at `at`; with `p_reach` 0 what it looks at is `at` itself.
static func seen(from: Vector3, at: Vector3, p_lens: float, p_reach := 0.0) -> HqPose:
	return HqPose.new(from, (at - from).normalized(), p_lens, p_reach if p_reach > 0.0 else from.distance_to(at))


## In the street: shops, traffic, and the Core's foot at its end.
static func street() -> HqPose:
	return seen(EYE, _core(48), 80.0, NEAR)


## High over the roofs of their street, on the way down into it.
static func over() -> HqPose:
	return seen(Vector3(-3080, 300, -150), _core(110), 66.0)


## The same place, the whole Core over the roofs.
static func face() -> HqPose:
	return seen(EYE, _core(325), 100.0, NEAR)


## From the street up at power `i` of `core`.
static func length(core: GenomeCore, i: int) -> HqPose:
	var l := core.length_of(i)
	return seen(EYE, _core((l.x + l.y) * 0.5 / GenomeCore.grown()), 52.0, NEAR)


## Before the gate in the plinth.
static func gate() -> HqPose:
	return seen(Vector3(-3149, 5, -700), _core(40), 80.0, NEAR)


## Level with its head: where the last fight was.
static func crown() -> HqPose:
	return seen(_before(Vector3(-3080, 600, -480)), _core(640), 64.0)


## In the room of the last fight, whose door stands between it and `crown`; level, as a fight is looked at.
static func last(before: float) -> HqPose:
	var out := crown()
	var ahead := Vector3(out.way.x, 0, out.way.z).normalized()
	return HqPose.new(out.eye - ahead * before * 2.0, ahead, 64.0, before * 5.0)


## Over the roofs between the gate and `first`, where the run begins; it still looks back at the gate.
static func back(first: HqPose, high: float) -> HqPose:
	var at := gate().eye.lerp(first.eye, 0.4)
	return seen(Vector3(at.x, high, at.z), _core(60), 72.0, NEAR)


## The World's own stand `pose` (with a lens) as one of these.
static func of(pose: WorldPose, metre := 0.1) -> HqPose:
	var yaw := deg_to_rad(pose.yaw)
	var down := deg_to_rad(pose.pitch)
	var ahead := Vector3(cos(yaw) * cos(down), -sin(down), -sin(yaw) * cos(down))
	var far_off := pose.wide / (2.0 * tan(deg_to_rad(pose.lens) * 0.5)) / metre
	return HqPose.new(pose.target / metre - ahead * far_off, ahead, pose.lens, far_off)


## The whole city with a horizon, the Core left in it and our HQ's quarter free in the lower middle right.
static func far() -> HqPose:
	return seen(Vector3(2500, 1000, 2200), Vector3(1715, 826, 1605), 55.0, FAR)


## The same for the World's camera; `metre` = world units a metre.
func world_pose(metre := 0.1) -> WorldPose:
	return WorldPose.new((eye + way * reach) * metre, rad_to_deg(atan2(-way.z, way.x)), -rad_to_deg(asin(way.y)), 2.0 * reach * tan(deg_to_rad(lens) * 0.5) * metre, lens)


## The stand `share` (0 to 1) of the way to `other`.
func mix(other: HqPose, share: float) -> HqPose:
	if share <= 0.0:
		return self
	if share >= 1.0:
		return other
	if other.eye.y < eye.y:
		return other.mix(self, 1.0 - share)
	var over := pow(share, LATE) if other.eye.y > eye.y else share
	var high := 1.0 - pow(1.0 - share, EARLY) if other.eye.y > eye.y else share
	var at := eye.lerp(other.eye, over)
	at.y = eye.y * pow(other.eye.y / eye.y, high)
	var off := _off().lerp(other._off(), share)
	var held := _bearing(at) + off
	var ahead := Vector3(cos(held.x) * cos(held.y), sin(held.y), sin(held.x) * cos(held.y))
	return HqPose.new(at, ahead, lens * pow(other.lens / lens, share), reach * pow(other.reach / reach, share))


## Which way the Core lies from `p`: round (radians) and up.
static func _bearing(p: Vector3) -> Vector2:
	var to := _core(HELD) - p
	return Vector2(atan2(to.z, to.x), atan2(to.y, Vector2(to.x, to.z).length()))


## How far it looks past the Core: this is what changes evenly on a way, so that the Core never leaves the picture.
func _off() -> Vector2:
	var to := _bearing(eye)
	return Vector2(wrapf(atan2(way.z, way.x) - to.x, -PI, PI), asin(way.y) - to.y)


## How straight it looks at the Core, seen from above: 1 at it, 0 past it.
func at_core() -> float:
	return cos(_off().x)


## An eye before it, as far off and as high as the size of the Core asks for.
static func _before(eye_at: Vector3) -> Vector3:
	return _core(0.0) + (eye_at - _core(0.0)) * GenomeCore.grown()


## `high` metres up the Core, of its size as it was measured (`GenomeCore.COMPOSED`).
static func _core(high: float) -> Vector3:
	return Vector3(GenomeCore.SITE.x, high * GenomeCore.grown(), GenomeCore.SITE.y)
