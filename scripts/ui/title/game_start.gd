class_name GameStart
extends Control
## The program's first scene: the living city from the title's stand, while the game (`BGame`, 250,000 lines) is read on a thread. As soon as it is
## there it takes over; the World stays as it is, so nothing is seen of the change but the title's words. What this scene names is read before the
## first picture: `tests/unit/test_start_is_small.gd` watches it (docs/TECH_SPEC.md, "The start").

const GAME := "res://scenes/b/b_game.tscn"
## The game is wanted for something else than its title: it is read at once, without a city before it.
const STRAIGHT: Array[String] = ["--jump=", "--boss1="]
## Pictures of the city before the reading begins: what the main thread itself still has to load would wait for the whole of it.
const FIRST := 2

var city: TitleCity
var _reads := false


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
	_reads = ResourceLoader.load_threaded_request(GAME) == OK
	if _reads:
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
	if ResourceLoader.load_threaded_get_status(GAME) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		set_process(false)
		_go_on()


func _go_on() -> void:
	var game := (ResourceLoader.load_threaded_get(GAME) if _reads else load(GAME)) as PackedScene
	_reads = false
	get_tree().change_scene_to_packed(game)


## The window is closed before the game is there: the reading has to end first, or the engine goes down under its own thread.
func _exit_tree() -> void:
	if _reads:
		_reads = false
		ResourceLoader.load_threaded_get(GAME)
