extends Control
## All twelve named combos one after another in one run, each as the player sees it, so that their pace, loop, name and camera can be set side by
## side. Prints one line of measures a combo (seconds since the press).
##   godot --headless --fixed-fps 30 --path . res://tools/raid_board_lab/raid_combos_film.tscn -- --mode=first|later
##   bash tools/cloud/render.sh <x.avi> 12 res://tools/raid_board_lab/raid_combos_film.tscn -- --mode=first [--only=CRUSH,SPILL]

const DIR := "res://tools/raid_board_lab/fixtures/"
## Combo -> the recording and the frame it is in.
const WHERE: Dictionary[String, Array] = {
	"CRUSH": ["crush", 8], "ROADBLOCK FOR GOOD": ["good", 3], "WIPEOUT": ["first", 33], "SPILL": ["spill", 8], "BACKFIRE": ["backfire", 8],
	"STAMPEDE": ["stampede", 8], "BOOMERANG": ["boomerang", 8], "BLIND PANIC": ["panic", 5], "MUTINY": ["mutiny", 8], "BUSY HANDS": ["busy", 5],
	"MARKET DAY": ["marketday", 5], "FLASHOVER": ["turn", 13],
}
const MODES := {"first": RaidBoardEvent.Length.FIRST, "later": RaidBoardEvent.Length.LATER}
const BEFORE := 0.4
const AFTER := 0.9
const MOST := 14.0
const HEAD := "%-19s %5s %5s %5s %5s %5s %5s %5s | %5s %5s %5s | %5s %5s %5s %5s %s"

var _t := 0.0
var _out := false


func _ready() -> void:
	var args := {"mode": "first", "only": ""}
	for a in OS.get_cmdline_user_args():
		args[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	print(HEAD % ["combo", "down", "hit", "name", "loop", "leave", "out", "map", "wide", "at nm", "fast", "lp.x", "lp.y", "lp.w", "lp.h", "name lies"])
	var city := RaidBoardCity.read(DIR + "city.json")
	var book := RaidBoardBook.read(DIR + "book.json")
	for word: String in WHERE:
		if args["only"] != "" and not String(args["only"]).split(",").has(word):
			continue
		var view := RaidBoardView.new()
		add_child(view)
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await get_tree().process_frame
		view.event.force = MODES[args["mode"]]
		var at: int = WHERE[word][1]
		view.open(RaidBoardModel.read(DIR + "raid_%s.json" % WHERE[word][0], city, book), at - 1)
		await _play(view, word, at)
		view.queue_free()
		await get_tree().process_frame
	print("FILM DONE")
	get_tree().quit()


## Plays frame `at` and prints its line.
func _play(view: RaidBoardView, word: String, at: int) -> void:
	_out = false
	view.played_out.connect(func() -> void: _out = true)
	await _wait(BEFORE)
	var began := _t
	var q := {}
	var was := Rect2()
	var fast := 0.0
	view.show_frame(at)
	while _t - began < MOST and not (q.has("map") or (_out and _t - began > MOST * 0.6)):
		await get_tree().process_frame
		var now := _t - began
		var near := view.stage.near()
		var seen := view._seen()
		if near >= 1.0:
			_once(q, "down", now)
			_once(q, "wide", seen.size.x)
			if was.size.x > 0.0 and get_process_delta_time() > 0.0:  # pictures a second
				fast = maxf(fast, was.get_center().distance_to(seen.get_center()) / seen.size.x / get_process_delta_time())
			was = seen
		if is_same(view.marks.frame(), view.model.frames[at]):
			_once(q, "hit", now)
		if view.marks.named() and view.marks._named.visible:
			if not q.has("name"):
				q["name"] = now
				q["at name"] = seen.size.x
			if view.marks._loops_due() > 0:
				_once(q, "loop", now)
			if now - float(q["name"]) > 0.7 and not q.has("lies"):
				_measure(view, q)
		if q.has("down") and view._goal <= 0.0:
			_once(q, "leave", now)
		if _out:
			_once(q, "out", now)
		if q.has("leave") and near <= 0.0:
			q["map"] = now
	print(HEAD % ([word] + ["down", "hit", "name", "loop", "leave", "out", "map"].map(func(k: String) -> String: return "%.2f" % q[k] if q.has(k) else "-")
		+ ["wide", "at name"].map(func(k: String) -> String: return "%.0f" % q[k] if q.has(k) else "-") + ["%.2f" % fast]
		+ ["x", "y", "w", "h"].map(func(k: String) -> String: return "%.2f" % q[k] if q.has(k) else "-") + [q.get("lies", "never")]))
	await _wait(AFTER)


## Where the loop (shares of the picture: its middle, its size) and the name are.
func _measure(view: RaidBoardView, q: Dictionary) -> void:
	var loops := view.marks._loops_of(view.marks._circled())
	var loop := loops[0]
	var name := Rect2(view.marks._named.position, view.marks._named.size)
	q["x"] = loop.get_center().x / view.size.x
	q["y"] = loop.get_center().y / view.size.y
	q["w"] = loop.size.x / view.size.x
	q["h"] = loop.size.y / view.size.y
	var side := "above" if name.end.y <= loop.position.y + name.size.y * 0.35 else ("below" if name.position.y >= loop.end.y - name.size.y * 0.35 else ("beside" if not loop.grow(-2.0).intersects(name) else "ON THE LOOP"))
	q["lies"] = "%s, %.2f of its width off the middle, %d loops" % [side, (name.get_center().x - loop.get_center().x) / name.size.x, loops.size()]


func _once(q: Dictionary, key: String, value: float) -> void:
	if not q.has(key):
		q[key] = value


func _wait(seconds: float) -> void:
	var until := _t + seconds
	while _t < until:
		await get_tree().process_frame


func _process(delta: float) -> void:
	_t += delta
