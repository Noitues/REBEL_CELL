class_name CardMinute
extends "res://tools/transition_lab/b_city_lab.gd"
## How fast the game runs on this computer: the city, a street, a fight and the raid board, a minute each, played by itself, with the numbers in one text
## file to send (`FILE`, in the project's folder). The command is in docs/handoff/raid_reintegration/CARD_MINUTE.md.
##   --seconds=60: how long each is watched     --edges=4x|2x|off --picture=100|85|70: as in the graphics settings
##   --window=1920x1080: how large, whatever the settings say     --only=city: so far and no further     --out=<dir>: a picture of each, too

const FILE := "res://card_minute.txt"
const FIXTURES := "res://tools/raid_board_lab/fixtures/"
const RAID := "raid_moved"
## Pictures at the start of a stand that are not counted: it has only just come.
const COMES := 10
## A picture over so many ms is one the eye sees as a jerk (under 30 a second).
const JERK := 33.4


var _seconds := 60.0
var _edges := "4x"
var _picture := "100"
var _out := ""
var _only := ""
var _window := Vector2i(1920, 1080)
var _told := PackedStringArray()  # the jerks, under the table
var _lines := PackedStringArray()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seconds="):
			_seconds = float(a.get_slice("=", 1))
		elif a.begins_with("--edges="):
			_edges = a.get_slice("=", 1)
		elif a.begins_with("--picture="):
			_picture = a.get_slice("=", 1)
		elif a.begins_with("--out="):
			_out = a.get_slice("=", 1)
		elif a.begins_with("--only="):
			_only = a.get_slice("=", 1)
		elif a.begins_with("--window="):
			_window = Vector2i(int(a.get_slice("=", 1).get_slice("x", 0)), int(a.get_slice("x", 1)))
	AudioDirector.muted = true
	var chosen: Vector2i = Settings.resolution
	Settings.resolution = _window  # for this run only: nothing is saved
	Settings.apply_display()
	Settings.resolution = chosen
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	super()


## All four stands; then the program ends.
func _round(_moves_in: bool) -> void:
	if not _lines.is_empty():
		return  # once is enough
	await _until(func() -> bool: return _page() != null)
	var world := World.of_session()
	PictureQuality.put(world._view, StringName(_edges), StringName(_picture))
	var to := world._view.size
	_lines = PackedStringArray(["REBEL_CELL: how fast it runs on this computer", "graphics: %s (%s), %s" % [RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_api_version(), ProjectSettings.get_setting("rendering/renderer/rendering_method")],
		"processor: %s, %s" % [OS.get_processor_name(), OS.get_name()],
		"window: %d x %d, 3D picture: %d x %d, smooth edges %s, %s %%" % [get_window().size.x, get_window().size.y, to.x, to.y, _edges, _picture], "",
		"Milliseconds for one picture: 16.6 is 60 a second, 33.3 is 30. Each was watched for %d seconds." % int(_seconds),
		"usual: half are faster. slow: one in a hundred is slower. jerks: pictures over %.0f ms." % JERK, "",
		"%-8s %8s %8s %8s %8s %8s %8s %8s %8s" % ["", "a second", "usual", "slow", "longest", "jerks", "card, 3D", "draws", "video MB"]])
	await _wait(LOOK * 2.0)
	await _watch("city")
	if _only == "city":
		return _end()
	var view := _page().round.view
	view.pick_site(view.model.places()[0])
	await _wait(LOOK)
	view.send_person(view.model.at_hand()[0])
	await _wait(LOOK)
	view.go()
	await _until(func() -> bool: return _page() == null)
	await _until(func() -> bool: return not game.stage.moving())
	await _wait(LOOK * 2.0)
	await _watch("street")
	if _only == "street":
		return _end()
	game.apply_intent("go:" + String(game.stage.run.options[0]))
	await _until(func() -> bool: return game.view is FwFightScreen and not game.stage.moving())
	await _wait(LOOK * 2.0)
	await _watch("fight")
	await _watch_raid()
	_end()


func _end() -> void:
	_write()
	get_tree().quit()


func _watch_raid() -> void:
	game.queue_free()
	await get_tree().process_frame
	var model := RaidBoardModel.read(FIXTURES + RAID + ".json", RaidBoardCity.read(FIXTURES + "city.json"), RaidBoardBook.read(FIXTURES + "book.json"))
	CityMeshes.of_session().prepare_near(RAID, model)
	var near := CityMeshes.of_session().borrow_near(RAID)
	var board := RaidBoardView.new()
	add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.open(model, 0, false, [], near)
	var world := World.of_session()
	world.lend(board)
	var raid := world.open_raid(board.stage, near)
	raid.front(Vector2.ZERO, 100000.0)
	raid.things(1.0)
	await _wait(LOOK)
	board.stage.look_from(CityPose.of(board.stage.camera))  # out of the room the fight was in, over the raid
	await _wait(LOOK)
	await _watch("raid")
	var plays := [true]
	_play(board, model, plays)
	await _watch("its turn")
	plays[0] = false


## The turn of the raid, one frame after another, and again from the start, as long as the first of `plays` says so.
func _play(board: RaidBoardView, model: RaidBoardModel, plays: Array) -> void:
	while plays[0]:
		for i in range(1, model.frames.size()):
			var over := [false]
			board.played_out.connect(func() -> void: over[0] = true, CONNECT_ONE_SHOT)
			board.show_frame(i)
			while plays[0] and not over[0]:
				await get_tree().process_frame
		board.show_frame(0, true)
		await _wait(LOOK)


## Counts every picture of what is on the screen now.
func _watch(what: String) -> void:
	for i in COMES:
		await get_tree().process_frame
	var rid := World.of_session()._view.get_viewport_rid()
	var list := JerkList.new(JERK)
	var card := 0.0
	var end := Time.get_ticks_msec() + int(_seconds * 1000.0)
	list.start(rid)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		card += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		list.next()
	list.stop()
	var took := list.took
	_told.append_array(list.tell(what))
	_lines.append(line_of(what, took, card / took.size(), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576))
	print(_lines[-1])
	if _out != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out.path_join("%s.png" % what))


## One line of the table from the milliseconds of its pictures.
static func line_of(what: String, took: Array[float], card: float, draws: int, video: int) -> String:
	var sorted := took.duplicate()
	sorted.sort()
	var whole := 0.0
	for ms in took:
		whole += ms
	var n := sorted.size()
	return "%-8s %8.1f %8.1f %8.1f %8.1f %8d %8.1f %8d %8d" % [what, n * 1000.0 / whole, sorted[n / 2], sorted[mini(n - 1, n * 99 / 100)], sorted[-1],
			sorted.filter(func(ms: float) -> bool: return ms > JERK).size(), card, draws, video]


func _write() -> void:
	if not _told.is_empty():
		_lines.append_array(["", "The jerks. game: our scripts. draw: drawing, waiting for the card and for its driver included. rest: showing it, the window system."])
		_lines.append_array(_told)
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	print("\n".join(_lines))
