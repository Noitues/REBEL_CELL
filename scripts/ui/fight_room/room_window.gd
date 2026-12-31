class_name RoomWindow
extends RefCounted
## A fight room as its window in the street shows it: the one large thing that stands in it (`RoomStory.show_in_window`), added to the room's own mesh.


## Adds the thing of `what` to `mesh`, the room between the quads of `room` ({front, back} as `StreetRoomKit` has them); `prop` the metal of the rooms.
static func add(mesh: ArrayMesh, room: Dictionary, what: RoomWhat, prop: Color) -> void:
	var f := StreetRoomKit.frame_of(room)
	var t: Vector2 = f["t"]
	var s: Vector2 = f["s"]
	var foot := Vector2(f["origin"]) + t * float(f["depth"])
	var size := Vector3(float(f["width"]), float(f["z1"]) - float(f["z0"]), float(f["depth"]))
	var kit := LockKit.new()
	RoomStory.show_in_window(kit, what, Vector2(size.x, size.y), size.z, prop)
	kit.keep_in(AABB(Vector3(-size.x * 0.5, 0.0, 0.01), Vector3(size.x, size.y, size.z * 0.95)))  # the bay is as large as before: its hall is measured by it
	kit.add_to(mesh, Transform3D(Basis(Vector3(s.x, 0.0, -s.y), Vector3.UP, Vector3(-t.x, 0.0, t.y)), Vector3(foot.x, float(f["z0"]), -foot.y)))
