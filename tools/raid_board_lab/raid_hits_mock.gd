extends Control
## Mock of the hits: every piece strikes once, in recorded turns of the browser build. With --slow each one is shown again at a quarter
## of the speed.
##   godot --path . res://tools/raid_board_lab/raid_hits_mock.tscn -- [--only=<part of a turn's name>] [--slow] [--afar]

const DIR := "res://tools/raid_board_lab/fixtures/"
const LEAD := 0.5
const STAY := 1.7
const SLOW := 0.25
## What strikes, in which raid.
const TURNS := [["FOAM", "turn"], ["FIRE", "turn"], ["JAM", "orders"], ["ORDERS", "orders"], ["DARK", "dark"], ["BOX", "drop"], ["WALL", "wall"]]

var _view := RaidBoardView.new()


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	var city := RaidBoardCity.read(DIR + "city.json")
	var book := RaidBoardBook.read(DIR + "book.json")
	for q: Array in TURNS:
		if args.any(func(a: String) -> bool: return a.begins_with("--only=") and not String(q[0]).contains(a.trim_prefix("--only="))):
			continue
		var m := RaidBoardModel.read(DIR + "raid_%s.json" % q[1], city, book)
		for i in range(1, m.frames.size()):
			var l := RaidBoardHits.between(m.frames[i - 1], m.frames[i]).filter(func(h: Dictionary) -> bool: return h["kind"] == q[0])
			if l.is_empty():
				continue
			for speed: float in ([1.0, SLOW] if args.has("--slow") else [1.0]):
				_view.open(m, i - 1)
				if args.has("--afar"):
					_view._seen_round = int(m.frames[i]["round"])  # as if it had its close look: only a combo goes in
				else:
					var at: Vector2 = m.corners[int(l[0]["corner"])] if int(l[0]["corner"]) >= 0 else m.middle(int(l[0]["street"]))[0]
					for step in 3:
						_view.look_closer(_view.stage.pixel(at), true)
						_view._process(1.0)
				await get_tree().create_timer(LEAD).timeout
				_view.show_frame(i)
				_view.settle()
				Engine.time_scale = speed
				await get_tree().create_timer(STAY if speed == 1.0 else STAY * 0.35).timeout
				Engine.time_scale = 1.0
			break
	print("MOCK DONE")
	get_tree().quit()
