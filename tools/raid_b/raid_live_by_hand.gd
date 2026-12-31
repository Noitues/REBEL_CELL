extends "res://tools/raid_board_lab/raid_by_hand.gd"
## A live raid played with the mouse from the first click to the report: the pointer goes to what a plain player (RaidLivePlayer)
## would do and clicks there, the rules answer. It says what they refuse and how long the player waits.
##   godot --path . res://tools/raid_b/raid_live_by_hand.tscn -- --raid=late [--steps]
##   --raid=late: the order of the recorded late raid (order_late.json), else a raid of tests/fixtures/raid_b/raids.
##   --steps: with STEP instead of RUN.

const RAIDS := "res://tests/fixtures/raid_b/raids/"
const RULES := preload("res://content/config/raid_b.tres")

var _live := RaidLive.new()
var _judge := RaidBJudge.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var raid := "late"
	var walks := "RUN"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--raid="):
			raid = a.trim_prefix("--raid=")
		elif a == "--steps":
			walks = "STEP"
	_view = RaidBoardView.new()
	_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_view)
	_pointer = Control.new()
	_pointer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_pointer)
	_pointer.z_index = 100
	_pointer.draw.connect(_draw_pointer)
	add_child(_live)
	await get_tree().process_frame
	var path := DIR + "order_late.json" if raid == "late" else RAIDS + raid + ".json"
	_live.refused.connect(func(why: String) -> void: _say("REFUSED: " + why))
	_live.stopped.connect(func(l: Array[RaidBStop]) -> void: _say("STOP: " + l[0].text))
	_live.reported.connect(func(r: RaidBReport) -> void: _say("REPORT: " + r.line))
	_live.open(RaidB.open(_judge.order_of(JSON.parse_string(FileAccess.get_file_as_string(path))), _judge.ground, RULES), _view, RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json"))
	_say("open %s" % raid)
	var stuck := 0
	while _live.raid.state.phase != RaidBState.Phase.DONE and stuck < 3:
		while _live.is_busy() or _live.is_running():
			await get_tree().process_frame
		_frame = _live.model.frames.size() - 1
		var move := RaidLivePlayer.next(_live)
		if move.is_empty():
			break
		var was := _frame
		await _wait(THINKS)
		_say("%s" % move)
		await _do(move, walks, func() -> bool: return _live.is_running() or _live.is_busy() or _live.model.frames.size() - 1 != was)
		await get_tree().process_frame
		while _live.is_busy():
			await get_tree().process_frame
		stuck = stuck + 1 if _live.model.frames.size() - 1 == was and not _live.is_running() else 0
	_say("STUCK" if stuck > 0 else "OVER: %d of %d left" % [_live.raid.state.evidence, _live.raid.state.start])
	await _wait(12.0)
	print("BY HAND DONE %.1f" % _t)
	get_tree().quit()


func _do(move: Dictionary, walks: String, moved: Callable) -> void:
	match move["do"]:
		"post":
			var row := func() -> Control: return _view.crew.rows.get(move["sign"])
			if await _until_ready("crew row", row) and await _hit("row of %s" % move["sign"], _middle.bind(row), func() -> bool: return _view.marks.hands.person == move["sign"]):
				await _hit("site %d" % move["site"], func() -> Vector2: return _view.marks.site_pixel(move["site"]), moved)
		"wall":
			await _place(RaidBoardHands.WALL, func() -> Control: return _view.cards.get("WALL"), _street.bind(move["street"]), moved)
		"trap":
			await _place(move["kind"], func() -> Control: return _view.cards.get(move["kind"]), _corner.bind(move["corner"]), moved)
		"spring":
			var what := "corner" if move.has("trap") else "feature"
			await _hit("%s" % move, func() -> Vector2: return _view.marks.spot_of(RaidBoardHands.target(what, move.get("trap", move.get("feature")))), moved)
		"stay":
			var sticker := func() -> Control: return _view.choice.stay if move["yes"] else _view.choice.leave
			if await _until_ready("the choice", sticker):
				await _wait(1.0)
				await _hit("the choice", _middle.bind(sticker), moved)
		"go":
			var plan := _live.raid.state.phase == RaidBState.Phase.PLAN
			var on := func() -> Control: return _live.hud.run if walks == "RUN" and not plan and _live.hud.run.visible else _view.go
			if await _until_ready("START" if plan else walks, on):
				await _hit("START" if plan else walks, _middle.bind(on), moved)
