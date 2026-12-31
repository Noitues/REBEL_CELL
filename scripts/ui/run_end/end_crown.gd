class_name EndCrown
extends EndPlace
## A run at their HQ that ended in the last room, at the head of THE GENOME CORE (storyboards D3, H1b): the room goes dark, its door stays shut, and the camera
## goes back from it until the Core stands behind it, burning as before. No house and no name of theirs: the Core is both.

var world: World = null
var room: HqLastRoom = null
## What the fight left lying over the room, as something that lifts (`EndWorld.fight_lifts`).
var lift := Callable()
var _lit := 0.0
var _from: WorldPose = null
var _to: WorldPose = null


## `p_room` hangs in `p_world` and belongs to this place from now on.
func _init(p_world: World, p_room: HqLastRoom) -> void:
	world = p_world
	room = p_room


func row() -> StringName:
	return StringName("%s_room" % edge)


func build() -> void:
	_from = world.shown()
	_lit = room.hall.light()
	var last := HqPose.last(HqEdge.LOOK.room_before)
	var eye := last.eye - last.way * _look.crown_back.x + Vector3.UP * _look.crown_back.y
	_to = HqPose.seen(eye, last.eye + last.way * HqEdge.LOOK.room_before, _look.crown_lens).world_pose(world.look.metre)
	board.tree_exited.connect(func() -> void:
		if board.is_queued_for_deletion():  # else it is only carried to another screen
			_clear())


func shift(by: Vector2) -> void:
	world.position = by


func leave(k: float) -> void:
	if k >= 1.0:
		_clear()


func _show() -> void:
	if not is_instance_valid(room) or _to == null:
		return
	if lift.is_valid():
		lift.call(_k(&"out"))
	room.hall.dark(_k(&"room"), _lit)
	world.show_from(_from.mix(_to, CameraPath.eased(&"travel", _k(&"out"))))


func _clear() -> void:
	if is_instance_valid(world):
		world.position = Vector2.ZERO
	if is_instance_valid(room):
		room.queue_free()
	room = null
