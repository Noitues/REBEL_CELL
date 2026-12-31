class_name HqLastRoom
extends Node3D
## The room of the last fight, at the head of THE GENOME CORE (storyboard H3): a fight's own hall and its lock (`WorldRoom`, `RoomLock`), placed so that
## the camera at `HqPose.last` sees it as a fight is seen. Behind its door is the night, not a store. View only.

const LOOK: HqEdgeLookData = preload("res://content/config/hq_edge_look.tres")

var hall: WorldRoom
var lock: RoomLock


## The room before `stand` in a picture `aspect` wide for its height; `ring`: the ring's square picture, or null.
func _init(stand: HqPose, ring: Texture2D, metre: float, aspect: float) -> void:
	name = "LastRoom"
	hall = WorldRoom.alone(RoomMaterial.FIGHT_KIND, true, "solace")
	add_child(hall)
	var seen := StreetRouteConfigData.shipped().passages["common"]["ring"] as Dictionary
	var across := float(hall.look["wide"]) / float(seen["wall"])  # BU of the picture at the door
	var size := 2.0 * LOOK.room_before * tan(deg_to_rad(stand.lens) * 0.5) / across
	var up := (0.5 - float(seen["mid_y"])) * across / aspect * size
	hall.position = -hall.wall_middle()
	transform = Transform3D(Basis.looking_at(stand.way, Vector3.UP).scaled(Vector3.ONE * size * metre), (stand.eye + stand.way * LOOK.room_before + Vector3.UP * up) * metre)
	lock = RoomLock.hang_in(hall, aspect, true)
	lock.face = ring
	lock.stays = true
	lock.hold_light()
	put(0.0, 0.0)


## The door stands open by `open` (0 to 1); its light is ours by `ours`.
func put(open: float, ours: float) -> void:
	var take: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]["take"]
	var s := LockTake.rest(take, 1.0 - ours)
	s["open"] = open
	s["lime"] = snappedf(ours, 0.5)
	s["run"] = ours
	s["level"] = lerpf(float(take["rest_level"]), float(take["won_level"]), float(s["lime"]))
	s["crack"] = 1.0 if ours > 0.0 else float(s["crack"])
	lock.put(s)
