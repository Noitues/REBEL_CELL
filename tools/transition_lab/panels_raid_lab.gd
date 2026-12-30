extends Control
## Lab for the panels always within reach over the raid board, on a recorded raid of the browser build.
## Stills: -- --out=<dir> [--shots=middle:20,extras:0] [--panels=none,pause,hq,crew]
## Film: one step is walked, the panel opens in the middle of it, rests, turns over, closes, and the step ends (prints where to cut):
##   bash tools/cloud/render.sh out.avi 30 res://tools/transition_lab/panels_raid_lab.tscn -- --shots=middle:20 --film

const DIR := "res://tools/raid_board_lab/fixtures/"
const FIXTURE := preload("res://tools/transition_lab/panels_fixture.gd")
const SETTLE := 20
const REST := 0.9
## So long after a step begins the key is pressed (seconds).
const INTO := 0.2

var _board: RaidBoardView
var _raid: RaidPanels
var _city: RaidBoardCity


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var out := ""
	var shots := "middle:20"
	var show := "none,pause,hq,crew"
	var film := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		elif a.begins_with("--panels="):
			show = a.trim_prefix("--panels=")
		film = film or a == "--film"
	_city = RaidBoardCity.read(DIR + "city.json")
	await get_tree().process_frame
	for s in shots.split(","):
		await _open(s.get_slice(":", 0), int(s.get_slice(":", 1)))
		if film:
			await _film(int(s.get_slice(":", 1)))
			break
		for p in show.split(","):
			await _still(p, out.path_join("raid_%s_%s.png" % [s.replace(":", "_"), p]))
	print("CAPTURE DONE")
	get_tree().quit()


func _open(raid: String, at: int) -> void:
	if _board != null:
		_raid.panels.queue_free()
		_raid.queue_free()
		_board.queue_free()
	_board = RaidBoardView.new()
	_board.process_mode = PROCESS_MODE_PAUSABLE
	add_child(_board)
	_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json")), at)
	_raid = RaidPanels.mount(self, _board, FIXTURE.read)
	for i in SETTLE:
		await get_tree().process_frame


func _still(what: String, path: String) -> void:
	_raid.panels.close_now()
	await get_tree().process_frame
	await get_tree().process_frame
	if what != "none":
		_raid.panels.open(StringName(what))
		_raid.panels.finish()
		await get_tree().process_frame
		MotionSkip.complete_all(_raid.panels, null)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _film(at: int) -> void:
	Settings.reduce_motion = false
	await _rest(REST)
	print("CUT FROM frame %d" % Engine.get_process_frames())
	_board.show_frame(at + 1)
	await _rest(INTO)
	for id: StringName in [&"crew", &"hq"]:
		_raid.panels.open(id)
		await _rest(REST)
	_raid.panels.close()
	await _rest(REST * 2.0)
	print("CUT TO frame %d" % Engine.get_process_frames())


func _rest(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
