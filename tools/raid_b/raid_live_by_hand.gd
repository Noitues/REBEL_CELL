extends "res://tools/raid_board_lab/raid_by_hand.gd"
## A live raid played with the mouse from the first click to the report: the pointer goes to what a plain player (RaidLivePlayer)
## would do and clicks there, the rules answer. It says what they refuse and how long the player waits.
##   godot --path . res://tools/raid_b/raid_live_by_hand.tscn -- --raid=late
##   --raid=late: the order of the recorded late raid (order_late.json), else a raid of tests/fixtures/raid_b/raids.

const RAIDS := "res://tests/fixtures/raid_b/raids/"
const RULES := preload("res://content/config/raid_b.tres")

const HURRY := 12.0
var _live := RaidLive.new()
var _judge := RaidBJudge.new()
## The moves it is to play (RaidWinner); empty: those of the plain player.
var _script: Array[Dictionary] = []
## The first so many moves go by quickly (`--hurry=57`), for a film of what comes then.
var _hurry := 0
## How often the rules said no.
var _nos := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var raid := "late"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--raid="):
			raid = a.trim_prefix("--raid=")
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
	_live.refused.connect(_on_refused)
	_live.stopped.connect(func(l: Array[RaidBStop]) -> void: _say("STOP: " + l[0].text))
	_live.reported.connect(func(r: RaidBReport) -> void: _say("REPORT: " + r.line))
	_live.open(RaidB.open(_judge.order_of(JSON.parse_string(FileAccess.get_file_as_string(path))), _judge.ground, RULES), _view, RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json"))
	_say("open %s" % raid)
	await _play()
	await _wait(12.0)
	print("BY HAND DONE %.1f" % _t)
	get_tree().quit()


func _on_refused(why: String) -> void:
	_nos += 1
	_say("REFUSED: " + why)


## The raid on the board, from the first post until nothing more can happen.
func _play() -> void:
	var refused: Array[Dictionary] = []
	var stuck := 0
	while _live.raid.state.phase != RaidBState.Phase.DONE and stuck < 3:
		while _live.is_busy() or _live.is_running():
			await get_tree().process_frame
		_frame = _live.model.frames.size() - 1
		var move := _wish(refused)
		if move.is_empty():
			break
		var was := _frame
		var nos: int = _nos
		await _wait(THINKS)
		_say("%s" % move)
		await _do(move, func() -> bool: return _nos != nos or _live.is_running() or _live.is_busy() or _live.model.frames.size() - 1 != was)
		await get_tree().process_frame
		while _live.is_busy():
			await get_tree().process_frame
		if _nos != nos:
			refused.append(move)
			await _wait(1.5)  # it reads why not
			_view._hold("")
			continue
		stuck = stuck + 1 if _live.model.frames.size() - 1 == was and not _live.is_running() else 0
	_say("STUCK" if stuck > 0 else "OVER: %d of %d left" % [_live.raid.state.evidence, _live.raid.state.start])


func _wish(refused: Array[Dictionary]) -> Dictionary:
	Engine.time_scale = HURRY if _live.moves.size() < _hurry else 1.0
	if _live.moves.size() >= _script.size() or not refused.is_empty():
		return RaidLivePlayer.next(_live, refused)
	var move := _script[_live.moves.size()]
	return {"do": "go"} if move["do"] in ["start", "step"] else move


## STEP says that it can be held.
func _may_hold() -> bool:
	var arrow: Control = _view.go.get_node_or_null(^"RunOn") if _view.go != null else null
	return arrow != null and arrow.is_visible_in_tree()


## Holds STEP down until there is something to decide, as a player would.
func _hold_step() -> void:
	var from := _t
	var first := _live.model.frames.size()
	await _go(_view.go.get_global_rect().get_center())
	_press(true)
	while _live.raid.state.phase == RaidBState.Phase.RUN and _t - from < 60.0 and (_live.is_busy() or _view.at_event() or _may_hold() or _view.marks.walking() or _view.cues.running()):
		await get_tree().process_frame
	_press(false)
	await get_tree().process_frame
	_say("HELD STEP: %d steps in %.1f s" % [_live.model.frames.size() - first, _t - from])


func _press(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = _at
	e.global_position = _at
	get_viewport().push_input(e, true)


func _do(move: Dictionary, moved: Callable) -> void:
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
			var spot := func() -> Vector2: return _view.marks.spot_of(RaidBoardHands.target(what, move.get("trap", move.get("feature"))))
			await _wait(0.3)
			if _view.at_event() and not Rect2(Vector2.ZERO, size).has_point(spot.call()):
				_say("it is not in this picture: back to the map")
				await _hit("the street", func() -> Vector2: return size * Vector2(0.5, 0.35), func() -> bool: return not _view.at_event())
			await _hit("%s" % move, spot, moved)
		"stay":
			var sticker := func() -> Control: return _view.choice.stay if move["yes"] else _view.choice.leave
			if await _until_ready("the choice", sticker):
				await _wait(1.0)
				await _hit("the choice", _middle.bind(sticker), moved)
		"go":
			var word: String = _view.go.text if _view.go != null else "START"
			if _may_hold() and OS.get_cmdline_user_args().has("--hold"):
				await _hold_step()
				return
			if await _until_ready(word, func() -> Control: return _view.go):
				await _hit(word, _middle.bind(func() -> Control: return _view.go), moved)
