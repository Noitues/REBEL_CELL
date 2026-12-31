class_name LockMove
extends Control
## A move of the lock after its fight (`LockTake`): the ring of the fight screen, now a picture, lies under the fight's page at the same place, so that the page
## can fade off it. A press puts the move at its end. `LockOpening`: won, `LockLosing`: lost.

## What the fight's page still has: 1 all of it, 0 nothing.
signal page_fades(k: float)

## The entry of `ui_motion.tres` that says whether it is seen to move.
const MOTION := &"room_won"
const FACE_PX := 750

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


## A picture of the ring alone, as large as its square. `named`: what its layers are kept under (`FwKit`); two different rings under one name take each other's away.
func ring_of(wheel: Dictionary, named: String = "live") -> Texture2D:
	var port := SubViewport.new()
	port.size = Vector2i(FACE_PX, FACE_PX)
	port.transparent_bg = true
	port.disable_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var ring := FwWheelView.new()
	ring.clear = true
	port.add_child(ring)
	ring.build_model(wheel, named)
	var g: Dictionary = wheel["geometry"]
	var k := FACE_PX * 0.5 / float(g["R1"])
	ring.scale = Vector2(k, k)
	ring.position = Vector2(FACE_PX, FACE_PX) * 0.5 - Vector2(float(g["cx"]), float(g["cy"])) * k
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
