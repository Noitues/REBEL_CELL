class_name GameStart
extends Control
## The program's first scene: the living city from the title's stand, while the game (`BGame`, 250,000 lines) is read on a thread. As soon as it is
## there it takes over; the World stays as it is, so nothing is seen of the change but the title's words. What this scene names is read before the
## first picture: `tests/unit/test_start_is_small.gd` watches it (docs/TECH_SPEC.md, "The start").

const GAME := "res://scenes/b/b_game.tscn"
## The game is wanted for something else than its title: it is read at once, without a city before it. `-- --at-once` does the same for the title, to
## compare the two (`TIMES`).
const STRAIGHT: Array[String] = ["--jump=", "--boss1=", "--at-once"]
## Pictures of the city before the reading begins: what the main thread itself still has to load would wait for the whole of it.
const FIRST := 2
## The reading hands textures and shaders to this thread, which takes them once a picture: where pictures are slow, that is most of the time it
## needs. So much of each picture's time goes into taking them more often (at 60 pictures a second 4 ms).
const SHARE := 0.25
## One line for each start: what was there after how long.
const TIMES := "user://start_times.txt"
const WORDS := "title's words"

var city: TitleCity
var _reads := false
var _leaves := false  # the window was closed
var _last := 0  # microseconds: when the last picture was begun
static var _said := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	if goes_straight(OS.get_cmdline_user_args(), OS.get_environment(Settings.BRIDGE_ENV)) or not TitleCity.takes():
		_go_on.call_deferred()
		return
	city = TitleCity.new()
	city.ending = TitleCity.ending_after(BSlotFiles.last_result())
	city.home_light = 0.0
	city.open(self)
	for i in FIRST:
		await RenderingServer.frame_post_draw
	_say("city")
	_last = Time.get_ticks_usec()
	_reads = ResourceLoader.load_threaded_request(GAME) == OK
	if _reads:
		get_tree().auto_accept_quit = false
		set_process(true)
	else:
		_go_on()


## True when the command line or the playtest bridge wants the game itself, not its title.
static func goes_straight(args: PackedStringArray, bridge: String) -> bool:
	for a in args:
		for s in STRAIGHT:
			if a.begins_with(s):
				return true
	return bridge != ""


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var until := now + int((now - _last) * SHARE)
	_last = now
	while ResourceLoader.load_threaded_get_status(GAME) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if Time.get_ticks_usec() >= until:
			return
		RenderingServer.force_sync()
		OS.delay_usec(100)
	set_process(false)
	_say("game read")
	_go_on()


## The title's words stand (`BTitleView`): the start is over, its times go into `TIMES`.
static func words_stand() -> void:
	if _said.has(WORDS) or DisplayServer.get_name() == "headless":
		return
	_say(WORDS)
	var f := FileAccess.open(TIMES, FileAccess.READ_WRITE if FileAccess.file_exists(TIMES) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line("%s  %s, %s: %s" % [Time.get_datetime_string_from_system(false, true), RenderingServer.get_video_adapter_name(),
		RenderingServer.get_current_rendering_method(), ", ".join(_said.keys().map(func(what: String) -> String: return "%s after %d ms" % [what, _said[what]]))])


## How long after the program began.
static func _say(what: String) -> void:
	_said[what] = Time.get_ticks_msec()


func _go_on() -> void:
	var game := (ResourceLoader.load_threaded_get(GAME) if _reads else load(GAME)) as PackedScene
	if _reads:
		get_tree().auto_accept_quit = true
	_reads = false
	if _leaves:
		get_tree().quit()
		return
	get_tree().change_scene_to_packed(game)
	ContentRegistry.ahead()  # the title does without it, a campaign does not


## The window is closed before the game is there: it goes at once, the program ends when the reading does. Ended under it, the engine reports every
## file that was still open as broken; waited for while it closes, the reading never ends.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _reads:
		_leaves = true
		get_window().mode = Window.MODE_MINIMIZED
