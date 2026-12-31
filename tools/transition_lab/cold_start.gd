class_name ColdStart
extends Node
## What the player waits for from the program's start to the first picture of the city, and what comes after it: the game's own main scene, watched from
## outside. Numbers go to the log, in milliseconds since the engine started.
## Command (without the import before it; twice, the second time with what the first one put into user://):
##   python tools/run_windowed.py --allow-main-checkout --log cold.log -- --resolution 1280x720 res://tools/transition_lab/cold_start.tscn
## `-- --seen` brings the window back onto the screen, for whoever films a virtual one from outside (a quiet run lies beside it).

const GAME := "res://scenes/b/b_game.tscn"
const FRAMES := 40
## `-- --save`: puts a campaign that stands on the map (`BJumpDriver`) into slot 1 and ends. `--continue`: presses CONTINUE after `EARLY` pictures, stands
## in the city for `STAY` seconds, opens NETWORK and waits for its city. `--network`: NETWORK as soon as it stands there.
const EARLY := 3
const STAY := 25.0
const WORST := 1500  # ms: pictures that take longer are said

var _last := 0


func _ready() -> void:
	_say("the engine and the autoloads")
	if "--seen" in OS.get_cmdline_user_args():
		get_window().position = Vector2i.ZERO
	var scene := load(GAME) as PackedScene
	_say("the game's scripts and scene read")
	var game := scene.instantiate()
	_say("made")
	CityMeshes.of_session().far_ready.connect(_say.bind("far stands"))
	CityMeshes.of_session().home_ready.connect(func(_at: Vector2) -> void: _say("home stands"))
	if "--continue" in OS.get_cmdline_user_args() or "--network" in OS.get_cmdline_user_args():
		BJumpDriver.enable()  # the campaign that was saved is one of its own
	add_child.call_deferred(game)
	await get_tree().process_frame
	_say("in the tree: the title is set up")
	var args := OS.get_cmdline_user_args()
	if "--save" in args:
		(game as BGame).start_jump(BJumpDriver.HQ_READY)
		DirAccess.copy_absolute((game as BGame).save_path, (game as BGame).slots.path_of(1))
		get_tree().quit()
		return
	var goes_on := "--continue" in args or "--network" in args
	for i in EARLY if goes_on else FRAMES:
		await RenderingServer.frame_post_draw
		if i < 6 or Time.get_ticks_msec() - _last > 700:
			_say("picture %d, city open: %s" % [i + 1, World.of_session().is_open()])
		_last = Time.get_ticks_msec()
	var img := get_viewport().get_texture().get_image()
	img.save_png("user://cold_start.png")
	if goes_on:
		await _go_on(game as BGame, "--network" in args)
	get_tree().quit()


func _go_on(game: BGame, network: bool) -> void:
	_say("CONTINUE is pressed")
	if not (game.view as BTitleView).load_slot(1):
		_say("no campaign is saved: --save first")
		return
	await _until(func() -> bool: return game.gs != null or not game._msg.text.is_empty())
	if game.gs == null:
		_say("refused: " + game._msg.text)
		return
	_say("the campaign is there: the camera leaves")
	await _until(func() -> bool: return game.view is BCityPage and RunBridge.under_way() == null)
	_say("it stands in the city")
	if not network:
		var from := Time.get_ticks_msec()
		await _until(func() -> bool: return Time.get_ticks_msec() - from > STAY * 1000.0)
		_say("stood there; the old map's model is made: %s" % (CityModel.shared_if_built(CityView3D.CONFIG, BGame.city_seed_of(game.gs.c.seed)) != null))
	game.open_network()
	_say("NETWORK is open")
	var map := game.view.find_children("*", "CityView3D", true, false)
	await _until(func() -> bool: return map.is_empty() or (map[0] as CityView3D).model != null)
	_say("its city's model stands")
	for i in 5:
		await RenderingServer.frame_post_draw
	_say("5 pictures later")
	get_viewport().get_texture().get_image().save_png("user://cold_network.png")


func _until(done: Callable) -> void:
	while not done.call():
		var at := Time.get_ticks_msec()
		await get_tree().process_frame
		if Time.get_ticks_msec() - at > WORST:
			printerr("COLD         a picture of %d ms" % (Time.get_ticks_msec() - at))


func _say(what: String) -> void:
	printerr("COLD %6d  +%5d  %s" % [Time.get_ticks_msec(), Time.get_ticks_msec() - _last, what])
	_last = Time.get_ticks_msec()
