class_name StartTimes
extends Node
## How long the start takes, for `tools/start_minute.py`: with `-- --start-times=<file>` the program notes when its first line ran, when the city and the
## title's words were seen and the longest time without a new picture after the city, writes that into the file and ends. Without it, nothing happens.

const ARG := "--start-times="
const CITY := &"city"
const WORDS := &"words"
## Seconds it goes on looking for freezes once the words stand.
const AFTER := 1.0

static var _said := {}  # what was seen -> milliseconds after the program began
static var _watch: StartTimes = null

var _file := ""
var _last := 0  # microseconds
var _longest := 0


## `what` is seen from now on; the first time counts.
static func seen(what: StringName) -> void:
	var file := file_of(OS.get_cmdline_user_args())
	if file == "" or _said.has(what):
		return
	_said[what] = Time.get_ticks_msec()
	if _watch == null:
		_watch = StartTimes.new()
		_watch._file = file
		_watch._last = Time.get_ticks_usec()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_watch)


static func file_of(args: PackedStringArray) -> String:
	for a in args:
		if a.begins_with(ARG):
			return a.substr(ARG.length())
	return ""


func _init() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	RenderingServer.frame_post_draw.connect(_drawn)


func _drawn() -> void:
	var now := Time.get_ticks_usec()
	_longest = maxi(_longest, now - _last)
	_last = now
	if not _said.has(WORDS) or Time.get_ticks_msec() - int(_said[WORDS]) < AFTER * 1000.0:
		return
	RenderingServer.frame_post_draw.disconnect(_drawn)
	var f := FileAccess.open(_file, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"first": SignalBus.began, "city": _said.get(CITY, _said[WORDS]), "words": _said[WORDS], "freeze": roundi(_longest / 1000.0),
			"card": RenderingServer.get_video_adapter_name(), "way": RenderingServer.get_current_rendering_method(), "processor": OS.get_processor_name()}))
		f.close()
	get_tree().quit()
