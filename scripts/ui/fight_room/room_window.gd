class_name RoomWindow
extends RefCounted
## A fight room as its window in the street shows it: the one large thing that stands in it (`RoomStory.show_in_window`), added to the room's own mesh.

## So far behind its shutter everything stays, BU: a shut room shows nothing.
const BEHIND := 0.03


## Adds the thing of `what` to `mesh`, the room between the quads of `room` ({front, back} as `StreetRoomKit` has them); `prop` the metal of the rooms.
static func add(mesh: ArrayMesh, room: Dictionary, what: RoomWhat, prop: Color) -> void:
	var f := StreetRoomKit.frame_of(room)
	var size := Vector3(float(f["width"]), float(f["z1"]) - float(f["z0"]), float(f["depth"]))
	var kit := LockKit.new()
	RoomStory.show_in_window(kit, what, Vector2(size.x, size.y), size.z, prop)
	_add(mesh, f, kit)


## Adds what a room that nobody fights in is known by (`RoomFoe`, `form`), in the light of its `colour`.
static func add_thing(mesh: ArrayMesh, room: Dictionary, form: StringName, colour: Color) -> void:
	var f := StreetRoomKit.frame_of(room)
	var high := float(f["z1"]) - float(f["z0"])
	var kit := LockKit.new()
	RoomFoe.draw(kit, form, Vector3(0.0, high * 0.04, float(f["depth"]) * 0.42), float(f["width"]) * 0.9, high * RoomStory.PANE_HIGH, colour, RoomStory.HERO)
	kit.lay_over(0, RoomStory.HERO, Vector3(0.0, high * 0.04, 0.0), float(f["width"]) * 0.9, high * RoomStory.PANE_HIGH)
	_add(mesh, f, kit)


static func _add(mesh: ArrayMesh, f: Dictionary, kit: LockKit) -> void:
	var t: Vector2 = f["t"]
	var s: Vector2 = f["s"]
	var foot := Vector2(f["origin"]) + t * float(f["depth"])
	var size := Vector3(float(f["width"]), float(f["z1"]) - float(f["z0"]), float(f["depth"]))
	kit.keep_in(AABB(Vector3(-size.x * 0.5, 0.0, 0.01), Vector3(size.x, size.y, size.z - float(StreetRouteConfigData.shipped().world["shutter_in"]) - BEHIND)))  # the bay is as large as before: its hall is measured by it
	kit.add_to(mesh, Transform3D(Basis(Vector3(s.x, 0.0, -s.y), Vector3.UP, Vector3(-t.x, 0.0, t.y)), Vector3(foot.x, float(f["z0"]), -foot.y)))
