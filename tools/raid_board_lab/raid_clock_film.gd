extends Control
## Film scene of the raid's opening (board raid_open): the first frame of a recorded raid, as the board arrives.
##   bash tools/cloud/render.sh <x.avi> 24 res://tools/raid_board_lab/raid_clock_film.tscn -- --raid=hand --mode=first
## mode: first, later; `--old` without RaidBoardOpening; `--city` as after the way here from the city; `--press=<s>` somebody presses then;
## `--from=17 --to=17`: those frames instead of the opening, until the end of a round is told too (a camera that comes back from an event included).
## `--hold=<s>` a panel is open for half a second from then.

const DIR := "res://tools/raid_board_lab/fixtures/"
const MODES := {"first": RaidBoardEvent.Length.FIRST, "later": RaidBoardEvent.Length.LATER}
const AFTER := 1.0
const OLD := 2.5
const HELD := 0.5

var _t := 0.0
var _out := false


func _ready() -> void:
	var args := {"raid": "hand", "mode": "first", "press": "0", "hold": "0", "from": "0", "to": "0"}
	for a in OS.get_cmdline_user_args():
		args[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	var view := RaidBoardView.new()
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	var part := RaidBoardOpening.new()
	var clock := RaidBoardRound.new()
	view.join(clock)
	if not args.has("old"):
		view.join(part)
	view.event.force = MODES.get(args["mode"], -1)
	view.played_out.connect(func() -> void: _out = true)
	part.from_city = args.has("city")
	var from := int(args["from"])
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % args["raid"], RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json")), maxi(0, from - 1), from == 0 and not args.has("city"))
	if from > 0:
		await _wait(AFTER)
		for i in range(from, int(args["to"]) + 1):
			var began := _t
			view.show_frame(i)
			await get_tree().process_frame
			while view.cues.running() or clock._turning or i == int(args["to"]) and view.at_event():  # STEP is pressed down there
				await get_tree().process_frame
			print("FRAME %d: %.2f to %.2f s" % [i, began, _t])
		await _wait(AFTER)
		get_tree().quit()
		return
	_t = 0.0
	var pressed := false
	var held := false
	while not _out and _t < (OLD if args.has("old") else 12.0):
		await get_tree().process_frame
		if float(args["press"]) > 0.0 and _t >= float(args["press"]) and not pressed:
			pressed = true
			part.pressed()
		if float(args["hold"]) > 0.0 and _t >= float(args["hold"]) and not held:
			held = true
			view.hold(true)
			await _wait(HELD)
			view.hold(false)
	print("FRAME 0 opening: 0.00 to %.2f s" % _t)
	await _wait(AFTER)
	print("FILM DONE")
	get_tree().quit()


func _wait(seconds: float) -> void:
	var until := _t + seconds
	while _t < until:
		await get_tree().process_frame


func _process(delta: float) -> void:
	_t += delta
