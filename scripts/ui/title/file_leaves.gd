class_name FileLeaves
extends Node
## H7: what the campaign ended with leaves the city, and the camera goes home to the title. Lost: their folder shuts, CASE CLOSED hits its cover, and they take it away to the
## right; at home our last light goes out. Won: our own sheets slide down, and the city behind them stays ours. The picture is a function of one clock; a press goes to
## the last picture and does nothing else.

## The camera stands at the title: the sign and the stickers may come.
signal landed

const STEP_MOST := 0.1
const TURN := 5.0  # degrees the folder turns as it is pulled away
const PAST := 1.12  # so far it goes, in widths of the screen

var _end: HqCaseFile
var _city: TitleCity
var _from: HqPose
var _to: HqPose
var _t := 0.0
var _playing := false
var _at := Vector2.ZERO
var _dark: Color
var _last := 1.0  # our light as it was found
var _stamp: RubberStamp  # on the cover; null after a win


## Takes `end`, which has come to rest over the World, off the city of `city`; `end` is freed when it is out of the picture.
static func start(end: HqCaseFile, city: TitleCity) -> FileLeaves:
	var f := FileLeaves.new()
	f._end = end
	f._city = city
	f._from = HqPose.far()
	f._to = city.stand()
	f._dark = city.world.modulate
	f._last = city.home_light
	f._at = end.file.position
	end.get_parent().add_child(f)
	end.propagate_call(&"set_mouse_filter", [Control.MOUSE_FILTER_IGNORE])
	WorldPanels.left(end)  # the way to the title has no tabs and no keys
	if is_instance_valid(end.leaving):
		end.leaving.queue_free()
	if end.end != HqCaseFile.End.WON:
		end.file.stamped = true
		f._stamp = RubberStamp.new(end.file.stamp_word(), Palette.END_STAMP_RED, UiTheme.DISPLAY, AuditDossier.STAMP_TILT)
		f._stamp.visible = false
		end.file.add_child(f._stamp)
		city.world.end_of_lights()
	MotionSkip.register(f)
	f._playing = true
	if not Motion.animating() or not Motion.camera_moves_allowed():
		f._finish.call_deferred()
	return f


## Its length in seconds: until the camera has landed, and after a loss until our light is out.
func length() -> float:
	return _city.look.end_flies.y if _end_won else _city.look.last_light.y


@onready var _end_won := _end.end == HqCaseFile.End.WON


## Shows the picture of second `t`.
func seek(t: float) -> void:
	_t = t
	var look := _city.look
	if is_instance_valid(_end):
		if _end_won:
			_slide(HqEdge.part(t, look.sheets_go))
		else:
			_take_away(HqEdge.part(t, look.file_shuts), HqEdge.part(t, look.file_goes))
	var u := CameraPath.eased(&"travel", HqEdge.part(t, look.end_flies))
	var world := _city.world
	if is_instance_valid(_end):
		_end.cars.seek(1.0 - u)
	world.show_from(_from.mix(_to, u).world_pose(world.look.metre) if u < 1.0 else _city.title)
	if not _end_won:
		_city.home_light = minf(_last, 1.0 - HqEdge.part(t, look.last_light))
		world.set_front(CityViewModel.HOME, world.at(CityViewModel.HOME), _city.home_light)


## Won: down with the sheets and our sticker, faster and faster; nobody takes them.
func _slide(k: float) -> void:
	_end.position.y = _end.size.y * PAST * k * k
	_end.visible = k < 1.0
	_city.world.modulate = _dark.lerp(Palette.NO_TINT, k)


## Lost: the cover falls shut, then the folder is pulled off to the right.
func _take_away(shut: float, gone: float) -> void:
	_end.file.seek(1.0 - shut)
	if _end.file.story_hint != null:
		_end.file.story_hint.modulate.a = 1.0 - minf(1.0, shut * 4.0)
	for b: Control in [_end.file.main_menu_button, _end.file.new_campaign_button]:
		b.modulate.a = 1.0 - minf(1.0, shut * 4.0)
	var hit := HqEdge.part(_t, _city.look.stamp_hits)
	_stamp.visible = hit > 0.0
	_stamp.pivot_offset = _stamp.size * 0.5
	_stamp.position = _end.file.cover.position + _end.file.cover.size * _city.look.stamp_on - _stamp.size * 0.5
	_stamp.scale = Vector2.ONE * lerpf(_city.look.stamp_from, 1.0, hit * hit)
	_stamp.modulate.a = hit
	_end.file.position = _at + Vector2(_end.size.x * PAST * gone * gone, 0.0)
	_end.file.rotation_degrees = TURN * gone
	_end.visible = gone < 1.0


## MotionSkip: it plays.
func motion_running() -> bool:
	return _playing


## MotionSkip: home at once.
func complete_motion() -> void:
	_finish()


func _process(delta: float) -> void:
	if not _playing or MotionSkip.pause_open(self):
		return
	seek(minf(_t + minf(delta, STEP_MOST), length()))
	if _t >= length():
		_finish()


func _input(event: InputEvent) -> void:
	if _playing:
		MotionSkip.handle(event, self)


func _finish() -> void:
	if not _playing:
		return
	_playing = false
	seek(length())
	if is_instance_valid(_end):
		_end.queue_free()
	landed.emit()
	queue_free()
