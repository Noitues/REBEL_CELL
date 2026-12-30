extends Control
## The one film scene of the raid board: frames `from` to `to` of a recorded raid as the player sees them, each once the one before has played
## out. Prints when each began and ended.
##   python tools/run_windowed.py --log <f> -- --resolution 1280x720 --fixed-fps 30 --write-movie <x.avi> res://tools/raid_board_lab/raid_shot_film.tscn -- --raid=turn --from=11 --to=14 --mode=later
## mode: first, later, again (as the first time in a campaign, a later one, the second time in a raid), map (nothing has the camera); without it as
## the rules say. `--parts=ClassName,...` joins parts (RaidBoardPart) that the board does not have by itself yet.

const DIR := "res://tools/raid_board_lab/fixtures/"
const MODES := {"first": RaidBoardEvent.Length.FIRST, "later": RaidBoardEvent.Length.LATER, "again": RaidBoardEvent.Length.AGAIN}
## Seconds before the first frame, after the last, and at most on one that never says it has played out (the end of a raid).
const BEFORE := 0.5
const AFTER := 1.0
const MOST := 14.0
## The camera may wait for the second half of a combo as long as nobody does anything: so long the film waits with it.
const STAYS := 1.5

var _t := 0.0
var _out := false


func _ready() -> void:
	var args := {"raid": "turn", "from": "1", "to": "1", "mode": "", "parts": ""}
	for a in OS.get_cmdline_user_args():
		args[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	var view := RaidBoardView.new()
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	for q in ProjectSettings.get_global_class_list():
		if String(args["parts"]).split(",").has(String(q["class"])):
			view.join((load(q["path"]) as GDScript).new())
	view.event.force = MODES.get(args["mode"], -1)
	view.event.off = args["mode"] == "map"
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
	print("FILM DONE")
	get_tree().quit()


func _wait(seconds: float) -> void:
	var until := _t + seconds
	while _t < until:
		await get_tree().process_frame


func _process(delta: float) -> void:
	_t += delta
