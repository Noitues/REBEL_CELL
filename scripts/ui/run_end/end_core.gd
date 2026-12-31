class_name EndCore
extends EndPlace
## A run at their HQ is lost: the room behind its window in THE GENOME CORE goes dark, the one camera goes back out of that window, tips over and falls along
## the Core towards the lit city. The last room has a door and the night behind it: that opens, and the camera goes out there. A runner the safety net catches does not fall.

var world: World = null
## The hall the run ended in; null in the last room.
var room: WorldRoom = null
## What the fight left lying over the room (`EndWorld.fight_lifts`); empty: nothing.
var lift := Callable()
var _last: HqLastRoom = null
var _lit := 0.0
var _from: EyePose = null
var _out: EyePose = null
var _low: EyePose = null


## The camera of `p_world` stands where the run ended: in hall `p_room`, or in `last`, the room of the last fight.
func _init(p_world: World, p_room: WorldRoom, last: HqLastRoom = null) -> void:
	world = p_world
	room = p_room
	_last = last


func row() -> StringName:
	return StringName("%s_core" % edge)


func build() -> void:
	var metre := world.look.metre
	_from = EyePose.seeing(world.shown())
	_out = _from
	if room != null:
		_lit = room.light()
		_out = EyePose.seeing(room.window_pose(board.size.x / maxf(1.0, board.size.y), _look.core_air))
	elif _last != null:
		_lit = _last.hall.light()
		_out = EyePose.at(_from.eye + _from.way * _look.core_through * HqLastRoom.LOOK.room_before * metre, _from.way, _from.lens, _from.reach)
	var back := -Vector3(_out.way.x, 0.0, _out.way.z).normalized()
	var high := maxf(_out.eye.y * _look.core_low.x, _look.core_low.y * metre)
	var axis := Vector3(GenomeCore.SITE.x, 0.0, GenomeCore.SITE.y) * metre
	var side := (_out.eye + back * _look.core_off * metre - axis) * Vector3(1, 0, 1)
	var clear := (GenomeCore.STRAND + GenomeCore.TUBE) * world.core.unit() + _look.core_off
	var eye := axis + side.normalized() * clear * metre + Vector3.UP * minf(high, _out.eye.y)
	var ahead := (-side.normalized()).rotated(Vector3.UP, deg_to_rad(_look.core_aside))
	var way := ahead.rotated(ahead.cross(Vector3.UP).normalized(), -deg_to_rad(_look.core_down))
	_low = EyePose.at(eye, way, _look.core_lens, eye.y / maxf(0.1, -way.y))


func _show() -> void:
	if _low == null:
		return
	if lift.is_valid():
		lift.call(_k(&"out"))
	if is_instance_valid(room):
		room.dark(_k(&"room"), _lit)
	var fallen := _k(&"plunge")
	if is_instance_valid(_last):
		_last.hall.dark(_k(&"room"), _lit)
		var opens := _k(&"door")
		if opens > 0.0 and is_instance_valid(_last.lock):
			_last.put(smoothstep(0.0, 1.0, opens), 0.0)
	var pose := _from.mix(_out, smoothstep(0.0, 1.0, _k(&"out"))) as EyePose
	if fallen > 0.0:
		# It tips over first, then it goes down faster and faster, and is caught in the end.
		var tips := smoothstep(0.0, _look.core_tips, fallen)
		var down := smoothstep(0.0, 1.0, pow(fallen, _look.core_heavy))
		var eye := _out.eye.lerp(_low.eye, tips)
		eye.y = lerpf(_out.eye.y, _low.eye.y, down)
		pose = EyePose.at(eye, _out.way.slerp(_low.way, tips), lerpf(_out.lens, _low.lens, tips), _out.reach * pow(_low.reach / _out.reach, tips))
	world.show_from(pose)


func shift(by: Vector2) -> void:
	world.position = by


func leave(k: float) -> void:
	if k >= 1.0 and is_instance_valid(world):
		world.position = Vector2.ZERO
