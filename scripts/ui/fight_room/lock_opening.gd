class_name LockOpening
extends Control
## The end of a won fight: the ring of the fight screen, now a picture on the lock, breaks at the door's seam and both halves go with the leaves (`LockTake.won`).
## It lies under the fight's page and shows the same ring at the same place, so that the page can fade off it. A press puts it at its end.

## What the fight's page still has: 1 all of it, 0 nothing.
signal page_fades(k: float)
## The store stands open.
signal opened

## The entry of `ui_motion.tres` that says whether it is seen to move.
const MOTION := &"room_won"
const FACE_PX := 750

var lock: RoomLock = null
var playing := false

var _take: Dictionary = {}
var _t := 0.0
var _glass := LockGlass.new()


func _init() -> void:
	name = "LockOpening"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_glass)
	MotionSkip.register(self)


## Opens `p_lock`, whose ring is `wheel` as it stands (a `FwWheelView` model).
func start(p_lock: RoomLock, wheel: Dictionary) -> void:
	lock = p_lock
	_take = StreetRouteConfigData.shipped().rooms["lock"]["take"]
	_glass.lock = lock
	lock.hold_light()
	lock.face = _ring_of(wheel)
	lock.on_glass = true
	playing = true
	if Motion.live(MOTION):
		_apply()
	else:
		_finish()


## The ring alone, as large as its square.
func _ring_of(wheel: Dictionary) -> Texture2D:
	var port := SubViewport.new()
	port.size = Vector2i(FACE_PX, FACE_PX)
	port.transparent_bg = true
	port.disable_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var ring := FwWheelView.new()
	ring.clear = true
	port.add_child(ring)
	ring.build_model(wheel, "live")
	var g: Dictionary = wheel["geometry"]
	var k := FACE_PX * 0.5 / float(g["R1"])
	ring.scale = Vector2(k, k)
	ring.position = Vector2(FACE_PX, FACE_PX) * 0.5 - Vector2(float(g["cx"]), float(g["cy"])) * k
	return port.get_texture()


func _process(delta: float) -> void:
	if not playing or MotionSkip.pause_open(self):
		return
	_t += delta
	if _t >= LockTake.won_seconds(_take):
		_finish()
	else:
		_apply()


func _input(event: InputEvent) -> void:
	if playing and MotionSkip.is_press(event) and not MotionSkip.pause_open(self):
		MotionSkip.consume(self, event)


## MotionSkip: the helper contract.
func motion_running() -> bool:
	return playing


func complete_motion() -> void:
	if playing:
		_finish()


func _apply() -> void:
	if not is_instance_valid(lock):
		playing = false
		return
	var s := LockTake.won(_take, _t)
	lock.put(s)
	page_fades.emit(float(s["glass"]))


func _finish() -> void:
	_t = LockTake.won_seconds(_take)
	_apply()
	playing = false
	opened.emit()
