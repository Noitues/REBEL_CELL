class_name RoomPath
extends RefCounted
## The camera's way between a street DECISION and the back wall of one of its rooms (storyboard group "rooms",
## docs/storyboards/transitions/group_rooms.md). Pure: the same pose, room and share give the same pose. No node, no clock.

## The way in never ends nearer the wall than this (BU).
const NEAREST := 0.6


## The pose inside `room` (a derive room) looking square at its back wall, near enough that the wall fills a picture of `aspect`
## (width / height) with `margin` (under 1) of it to spare, and in any case past the window: at most `deep` of the room's depth
## from the wall (the window's frame and the shop front under it are behind the camera then). `from` gives the lens and the nearest turn of the yaw.
static func inside(room: Dictionary, from: NetrunPose, aspect: float, margin: float, deep: float) -> NetrunPose:
	var f := StreetRoomKit.frame_of(room)
	if f.is_empty():
		return from
	var into: Vector2 = f["t"]
	var wall: Vector2 = Vector2(f["origin"]) + into * float(f["depth"])
	var z0 := float(f["z0"])
	var z1 := float(f["z1"])
	var yaw := NetrunCameraRig.unwrap_yaw(NetrunCameraRig.yaw_of_nrm([into.x, into.y]), from.yaw)
	var sensor := float(NetrunArtConfigData.shipped().rig["sensor_mm"])
	# Square to the wall the picture is `dist * sensor / lens` wide there.
	var wide := minf(float(f["width"]), (z1 - z0) * aspect) * margin
	var dist := maxf(minf(wide * from.lens / sensor, float(f["depth"]) * deep), NEAREST)
	return NetrunPose.make([wall.x, wall.y, (z0 + z1) * 0.5], yaw, 0.0, dist, from.lens)


## The pose at share `u` (0..1) of the way from `street` to `inside`. The look turns to the room `lead` times sooner than the
## camera comes near, so the room stands in the middle long before it fills the picture.
static func at(street: NetrunPose, inside_pose: NetrunPose, u: float, lead: float) -> NetrunPose:
	var near := clampf(u, 0.0, 1.0)
	var turn := NetrunCameraRig.ease_out(minf(1.0, near * lead)) if near < 1.0 else 1.0
	var p := street.mix(inside_pose, turn)
	p.dist = exp(NetrunArtUnits.lerp_f(log(street.dist), log(inside_pose.dist), near))
	return p


## Share of a way in at time share `t`: it starts at once, is fastest in the middle and slows a little at the wall.
static func go_in(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return lerpf(NetrunCameraRig.ease(x), x, 0.25)


## Share of the way still to go on a way out at time share `t` (1 = at the wall): off at once, a long soft end.
static func go_out(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return pow(1.0 - x, 2.4) * (1.0 + 1.1 * x)


## True when a house of `buildings` (the street's own list) stands in front of `room`'s window, within `reach` BU of it and over the
## middle of its height: a camera on its way in would fly through it. Pure.
static func is_hidden(room: Dictionary, buildings: Array, reach: float) -> bool:
	var f := StreetRoomKit.frame_of(room)
	if f.is_empty():
		return false
	var o: Vector2 = f["origin"]
	var s: Vector2 = f["s"]
	var t: Vector2 = f["t"]
	var half := float(f["width"]) * 0.5
	var mid := (float(f["z0"]) + float(f["z1"])) * 0.5
	for b: Dictionary in buildings:
		if b["bid"] == room["bld"]:
			continue
		for part: Dictionary in b["parts"]:
			if float(b.get("ground", 0.0)) + float(part["z0"]) + float(part["h"]) < mid:
				continue
			var near := INF
			var far := -INF
			var lo := INF
			var hi := -INF
			for q: Array in part["poly"]:
				var v := Vector2(float(q[0]), float(q[1])) - o
				near = minf(near, -v.dot(t))
				far = maxf(far, -v.dot(t))
				lo = minf(lo, v.dot(s))
				hi = maxf(hi, v.dot(s))
			if far > 0.0 and near < reach and hi > -half and lo < half:
				return true
	return false
