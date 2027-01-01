extends Control
## The one film scene of the raid board: frames `from` to `to` of a recorded raid as the player sees them, each once the one before has played
## out. Prints when each began and ended.
##   python tools/run_windowed.py --log <f> -- --resolution 1280x720 --fixed-fps 30 --write-movie <x.avi> res://tools/raid_board_lab/raid_shot_film.tscn -- --raid=turn --from=11 --to=14 --mode=later
## mode: first, later, again (as the first time in a campaign, a later one, the second time in a raid), map (nothing has the camera); without it as
## the rules say. `--parts=ClassName,...` joins parts (RaidBoardPart) that the board does not have by itself yet.
## `--stills=2.15,2.4 --out=<path>`: single pictures at these seconds and one at the end, <path>_2.15.png and <path>_end.png, as large as the window
## (a film is always 1280 wide); `--tell=658,262` points at that pixel before the last one: with --resolution 1920x1080 --fixed-fps 12 and without --write-movie.
## `--hold=2.4`: from this second on the city's camera stands still and all else goes on, to tell a flash from detail that a moving camera drags by.

const DIR := "res://tools/raid_board_lab/fixtures/"
const MODES := {"first": RaidBoardEvent.Length.FIRST, "later": RaidBoardEvent.Length.LATER, "again": RaidBoardEvent.Length.AGAIN}
## Seconds before the first frame, after the last, and at most on one that never says it has played out (the end of a raid).
const BEFORE := 0.5
const AFTER := 1.6
const MOST := 14.0
## The camera may wait for the second half of a combo as long as nobody does anything: so long the film waits with it.
const STAYS := 1.5

var _t := 0.0
var _out := false
var _stills: Array[float] = []
var _to := ""
var _hold := INF
var _eye: Camera3D
var _held := Transform3D()
var _held_size := 0.0


func _ready() -> void:
	var args := {"raid": "turn", "from": "1", "to": "1", "mode": "", "parts": "", "stills": "", "out": "", "tell": "", "hold": ""}
	for a in OS.get_cmdline_user_args():
		args[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	_to = args["out"]
	for at in String(args["stills"]).split(",", false):
		_stills.append(float(at))
	var view := RaidBoardView.new()
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	for q in ProjectSettings.get_global_class_list():
		if String(args["parts"]).split(",").has(String(q["class"])):
			view.join((load(q["path"]) as GDScript).new())
	view.event.force = MODES.get(args["mode"], -1)
	view.event.off = args["mode"] == "map"
	if args["hold"] != "":
		_hold = float(args["hold"])
		_eye = view.stage._eye
		RenderingServer.frame_pre_draw.connect(_stand)
	var model := RaidBoardModel.read(DIR + "raid_%s.json" % args["raid"], RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json"))
	var from := clampi(int(args["from"]), 1, model.frames.size() - 1)
	view.open(model, from - 1)
	view.played_out.connect(func() -> void: _out = true)
	await _wait(BEFORE)
	for i in range(from, mini(int(args["to"]), model.frames.size() - 1) + 1):
		var began := _t
		_out = false
		view.show_frame(i)
		while not _out and _t - began < MOST:
			await get_tree().process_frame
		print("FRAME %d %s: %.2f to %.2f s (%s)" % [i, model.frames[i]["did"], began, _t, view.event.of(model.frames[i - 1], model.frames[i]).get("name", "")])
	var since := _t
	while view.at_event() and _t - since < STAYS:
		await get_tree().process_frame
	await _wait(AFTER)
	if args["tell"] != "":
		view._tell_map(Vector2(float(String(args["tell"]).get_slice(",", 0)), float(String(args["tell"]).get_slice(",", 1))) * view.size / Vector2(get_window().size))
		await _wait(RaidBoardTip.REST * 2.0)
	if _to != "":
		await _still("end")
	print("FILM DONE")
	get_tree().quit()


func _wait(seconds: float) -> void:
	var until := _t + seconds
	while _t < until:
		await get_tree().process_frame


## The camera stands where it stood at second `_hold`.
func _stand() -> void:
	if _t < _hold:
		return
	if _held_size <= 0.0:
		_held = _eye.transform
		_held_size = _eye.size
		print("HELD from %.2f s" % _t)
	_eye.transform = _held
	_eye.size = _held_size
	_eye.force_update_transform()  # else the picture gets it one frame late and jumps to and fro


func _still(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [_to, called])


func _process(delta: float) -> void:
	_t += delta
	while not _stills.is_empty() and _t >= _stills[0] - 0.001:
		_still("%.2f" % _stills.pop_front())
