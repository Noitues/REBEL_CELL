class_name LockMove
extends Control
## A move of the lock after its fight (`LockTake`): the ring of the fight screen, now a picture, lies under the fight's page at the same place, so that the page
## can fade off it. A press puts the move at its end. `LockOpening`: won, `LockLosing`: lost.

## What the fight's page still has: 1 all of it, 0 nothing.
signal page_fades(k: float)

## The entry of `ui_motion.tres` that says whether it is seen to move.
const MOTION := &"room_won"

var lock: RoomLock = null
var playing := false

var _take: Dictionary = {}
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	MotionSkip.register(self)


## Moves `p_lock`, whose ring is `wheel` as it stands (a `FwWheelView` model).
func start(p_lock: RoomLock, wheel: Dictionary) -> void:
	lock = p_lock
	_take = StreetRouteConfigData.shipped().rooms["lock"]["take"]
	lock.hold_light()
	lock.face = ring_of(wheel)
	lock.on_glass = true
	_begin(wheel)
	playing = true
	if Motion.live(MOTION):
		_apply()
	else:
		_finish()


## The picture of the ring `wheel` (`RingPicture`), for as long as this move is there.
func ring_of(wheel: Dictionary, named: String = "live") -> Texture2D:
	var port := RingPicture.of(wheel, named)
	add_child(port)
	return port.get_texture()


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return playing


func complete_motion() -> void:
	if playing:
		_finish()


## The move's own pieces, once the lock has its ring.
func _begin(_wheel: Dictionary) -> void:
	pass


## The state `t` seconds in.
func _state(_at: float) -> Dictionary:
	return LockTake.rest(_take)


func _seconds() -> float:
	return 0.0


## The move is at its end.
func _ended() -> void:
	pass


func _process(delta: float) -> void:
	if not playing or MotionSkip.pause_open(self):
		return
	_t += delta
	if _t >= _seconds():
		_finish()
	else:
		_apply()


func _input(event: InputEvent) -> void:
	if playing and MotionSkip.is_press(event) and not MotionSkip.pause_open(self):
		MotionSkip.consume(self, event)


func _apply() -> void:
	if not is_instance_valid(lock):
		playing = false
		return
	var s := _state(_t)
	lock.put(s)
	page_fades.emit(float(s["glass"]))


func _finish() -> void:
	_t = _seconds()
	_apply()
	playing = false
	_ended()
