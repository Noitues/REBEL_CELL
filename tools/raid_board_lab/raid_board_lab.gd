extends Control
## Lab for the slow-burn raid's new look: plays the recorded raids of the browser build on the Godot raid board.
##   godot --path . res://tools/raid_board_lab/raid_board_lab.tscn
## Keys: 1 to 8 raid, Left / Right one frame, Space plays, C the other camera.
## Captures: python tools/run_windowed.py --log <f> -- --resolution 1920x1080 res://tools/raid_board_lab/raid_board_lab.tscn -- --out=<dir> [--shots=first:7,middle:34]

const DIR := "res://tools/raid_board_lab/fixtures/"
const RAIDS := ["first", "middle", "last", "hand", "works", "stay", "spoils", "extras"]
const ISO := Vector2(135, 40)
const SHOTS := "first:0,first:7,first:14,first:34,middle:34,middle:44,last:4,last:44"
const SETTLE := 20
const PLAY_SECONDS := 0.6

var _city: RaidBoardCity
var _view: RaidBoardView
var _look: RaidBoardLookData
var _raid := 0
var _frame := 0
var _iso := false
var _playing := false
var _wait := 0.0
var _stills := false


func _ready() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")
	_look = RaidBoardView.LOOK
	var out := ""
	var shots := SHOTS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
		elif a == "--iso":
			_iso = true
	await get_tree().process_frame
	if out == "":
		_open()
		return
	_stills = true
	DirAccess.make_dir_recursive_absolute(out)
	for s in shots.split(","):
		var q := s.split(":")
		_raid = RAIDS.find(q[0])
		_frame = int(q[1])
		var t := Time.get_ticks_msec()
		_open()
		print("OPEN ", s, " ", Time.get_ticks_msec() - t, " ms")
		for i in SETTLE:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_%02d%s.png" % [q[0], _frame, "_iso" if _iso else ""]))
	print("CAPTURE DONE")
	get_tree().quit()


func _open() -> void:
	if _view != null:
		_view.queue_free()
	var look: RaidBoardLookData = _look
	if _iso:
		look = _look.duplicate()
		look.yaw_deg = ISO.x
		look.pitch_deg = ISO.y
	_view = RaidBoardView.new(look)
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.marks.hold_words = _stills
	_view.open(RaidBoardModel.read(DIR + "raid_%s.json" % RAIDS[_raid], _city, RaidBoardBook.read(DIR + "book.json")), _frame)
	_view.played.connect(func(_move: Dictionary) -> void: _step(1))
	_view.go_pressed.connect(_step.bind(1))


func _step(by: int) -> void:
	_frame = clampi(_frame + by, 0, _view.model.frames.size() - 1)
	_view.show_frame(_frame, by < 0)


func _process(delta: float) -> void:
	if _playing and _view != null:
		_wait -= delta
		if _wait <= 0.0:
			_wait = PLAY_SECONDS
			_step(1)


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed():
		return
	match (e as InputEventKey).keycode:
		KEY_LEFT:
			_step(-1)
		KEY_RIGHT:
			_step(1)
		KEY_SPACE:
			_playing = not _playing
		KEY_C:
			_iso = not _iso
			_open()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
			_raid = (e as InputEventKey).keycode - KEY_1
			_frame = 0
			_open()
