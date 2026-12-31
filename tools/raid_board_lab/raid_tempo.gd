extends Control
## How long the player waits: plays recorded raids from the start to the report, presses as soon as the board lets the player, and writes for each round
## how many seconds that took, and which frames took the longest.
##   godot --headless --fixed-fps 30 --path . res://tools/raid_board_lab/raid_tempo.tscn -- [--raids=first,middle,late] [--slow=1.5] [--all=1] [--until=12]
## `until`: only the first so many frames of each, to film a round.

const DIR := "res://tools/raid_board_lab/fixtures/"
const MOST := 20.0
const LINE := "%-8s %5s %5s %7s %7s %7s  %s"

var _t := 0.0
var _goes_on := false  # the board itself asks for the next frame: after START the first step comes by itself


func _ready() -> void:
	var args := {"raids": "first,middle,late", "slow": "1.5", "all": "0", "until": "0"}
	for a in OS.get_cmdline_user_args():
		args[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	var city := RaidBoardCity.read(DIR + "city.json")
	var book := RaidBoardBook.read(DIR + "book.json")
	var seen: Array = []  # one campaign: what a raid has shown the next one shows shorter
	for raid: String in String(args["raids"]).split(","):
		var view := RaidBoardView.new()
		add_child(view)
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await get_tree().process_frame
		view.go_pressed.connect(func() -> void: _goes_on = true)
		view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, city, book), 0, true, seen)
		await _play(view, raid, float(args["slow"]), args["all"] == "1", int(args["until"]))
		seen = view.event.seen.duplicate()
		view.queue_free()
		await get_tree().process_frame
	print("TEMPO DONE")
	get_tree().quit()


func _process(delta: float) -> void:
	_t += delta


## Plays all of raid `raid` and prints its rounds; a frame longer than `slow` seconds (every one with `all`) has a line of its own.
func _play(view: RaidBoardView, raid: String, slow: float, all: bool, until: int) -> void:
	print(LINE % ["raid", "round", "steps", "waits", "longest", "a step", "what the longest was"])
	var rounds := {}  # round -> {steps, waits, longest, what}
	var order: Array[int] = []
	var total := 0.0
	var opens := await _until_free(view)
	print("%s: %.2f s until the first press" % [raid, opens])
	for i in range(1, mini(view.model.frames.size(), until) if until > 0 else view.model.frames.size()):
		view.show_frame(i)
		var f: Dictionary = view.model.frames[i]
		var what := "%d %s/%s %s" % [i, f["phase"], f["did"], view.what().get("list", "-")]
		var took := await _until_free(view)
		total += took
		if all or took >= slow:
			print("  %6.2f  %s" % [took, what])
		var r := int(f["round"])
		if not rounds.has(r):
			rounds[r] = {"steps": 0, "waits": 0.0, "longest": 0.0, "what": ""}
			order.append(r)
		var q: Dictionary = rounds[r]
		if f["phase"] != "plan":
			q["steps"] += 1
		q["waits"] += took
		if took > float(q["longest"]):
			q["longest"] = took
			q["what"] = what
	for r in order:
		var q: Dictionary = rounds[r]
		print(LINE % [raid, r, q["steps"], "%.1f" % q["waits"], "%.2f" % q["longest"], "%.2f" % (float(q["waits"]) / maxf(1.0, q["steps"])), q["what"]])
	print("%s: %.1f s of waiting in all, %d frames" % [raid, total + opens, view.model.frames.size()])


## Seconds until a press goes on without cutting anything short: the button is there, and it is not resting.
func _until_free(view: RaidBoardView) -> float:
	var from := _t
	_goes_on = false
	await get_tree().process_frame
	while _t - from < MOST and not _free_now(view):
		await get_tree().process_frame
	return _t - from


func _free_now(view: RaidBoardView) -> bool:
	if _goes_on:
		return true
	if view._arrived < 1.0 or view._waits or view.is_down() and not view._door:
		return false
	if view.phase == RaidBoardPart.CHOICE or view.leaving():  # to be answered; and at the very end the board leaves by itself
		return true
	if view._frame["phase"] in ["crew", "gain", "gained", "keep", "kept"]:  # a press on the map or on a card, not on the button
		return not view.marks.walking()
	return view.go.visible and not view._go_dim and view.go.mouse_filter == Control.MOUSE_FILTER_STOP
