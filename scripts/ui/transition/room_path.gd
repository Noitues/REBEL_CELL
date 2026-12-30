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


## The pose square before `room`'s back wall where a fight's ring stands: in every room the wall is `share` of the picture's width, and
## its middle lies at `mid_y` (share of the picture's height, from the top).
static func before_ring(room: Dictionary, from: NetrunPose, aspect: float, share: float, mid_y: float) -> NetrunPose:
	var out := inside(room, from, aspect, 1.0, 1.0)
	var f := StreetRoomKit.frame_of(room)
	if f.is_empty():
		return out
	out.dist = float(f["width"]) / share * from.lens / float(NetrunArtConfigData.shipped().rig["sensor_mm"])
	out.sy = (mid_y - 0.5) / aspect  # the lens shift is counted in picture widths
	return out


## The pose at share `u` (0..1) of the way from `street` to `inside`. The look turns to the room `lead` times sooner than the
## camera comes near, so the room stands in the middle long before it fills the picture.
static func at(street: NetrunPose, inside_pose: NetrunPose, u: float, lead: float) -> NetrunPose:
	var near := clampf(u, 0.0, 1.0)
	var turn := NetrunCameraRig.ease_out(minf(1.0, near * lead)) if near < 1.0 else 1.0
	var p := street.mix(inside_pose, turn)
	p.dist = exp(NetrunArtUnits.lerp_f(log(street.dist), log(inside_pose.dist), near))
	return p


## The World's way in at share `u`: from `street` to before the `window` until `window_at` of the way, then straight on to `inside_pose`. How near one is
## goes by ratio all the way, so the speed is one.
static func through(street: WorldPose, window: WorldPose, inside_pose: WorldPose, u: float, window_at: float) -> WorldPose:
	if u <= 0.0:
		return street
	if u >= 1.0:
		return inside_pose
	var turn := smoothstep(0.0, window_at, u)
	var p := WorldPose.from(CameraPath.between(street, window, turn)) if u < window_at else WorldPose.from(CameraPath.between(window, inside_pose, (u - window_at) / (1.0 - window_at)))
	return p


## Share of a way in at time share `t`: it starts at once, is fastest in the middle and slows a little at the wall.
static func go_in(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return lerpf(NetrunCameraRig.ease(x), x, 0.25)


## Share of the way still to go on a way out at time share `t` (1 = at the wall): off at once, a long soft end.
static func go_out(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return pow(1.0 - x, 2.4) * (1.0 + 1.1 * x)


## How many places of the way in `is_hidden` looks from, and the first of them: what stands before the street page's own camera is
## cleared by the page itself.
const LOOKS := 8
const LOOKS_FROM := 3


## True when a house of `buildings` (the street's own list) blocks the view of the middle of `room`'s window from the later part of the
## camera's way from `street` to `inside_pose`: it would fly through a wall. Pure.
static func is_hidden(room: Dictionary, buildings: Array, street: NetrunPose, inside_pose: NetrunPose, lead: float) -> bool:
	var f := StreetRoomKit.frame_of(room)
	if f.is_empty():
		return false
	# Just before the window: the room's own front is no obstacle.
	var to: Vector2 = Vector2(f["origin"]) - Vector2(f["t"]) * WINDOW_AIR
	var to_z := (float(f["z0"]) + float(f["z1"])) * 0.5
	for k in range(LOOKS_FROM, LOOKS):
		var eye := at(street, inside_pose, float(k) / LOOKS, lead).loc()
		var line := PackedVector2Array([Vector2(float(eye[0]), float(eye[1])), to])
		if (line[0] - to).dot(f["t"]) >= 0.0:
			break  # the camera is through the window
		for b: Dictionary in buildings:
			if b["bid"] != room["bld"] and _blocks(b, line, float(eye[2]), to_z):
				return true
	return false


const WINDOW_AIR := 0.05


## Whether house `b` stands in sight line `line` (plan), which runs from height `z_from` to `z_to`.
static func _blocks(b: Dictionary, line: PackedVector2Array, z_from: float, z_to: float) -> bool:
	for part: Dictionary in b["parts"]:
		var poly := PackedVector2Array()
		for q: Array in part["poly"]:
			poly.append(Vector2(float(q[0]), float(q[1])))
		var top := float(b.get("ground", 0.0)) + float(part["z0"]) + float(part["h"])
		for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(line, poly):
			for q: Vector2 in piece:
				if lerpf(z_from, z_to, line[0].distance_to(q) / maxf(line[0].distance_to(line[1]), 0.001)) < top:
					return true
	return false
