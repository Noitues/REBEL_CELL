extends GutTest
## The raid board plays a live raid: every move goes to the rules, and the board shows what they say.

const RAID := "res://tests/fixtures/raid_b/raids/alone_96_0.json"
## FUSE is free, the other four are bound to posts by the raid before; somebody has to hold the site.
const BOUND := "res://tests/fixtures/raid_b/raids/campaign_32_0.json"
const BOARD := "res://tools/raid_board_lab/fixtures/"
const RULES := preload("res://content/config/raid_b.tres")
const MOST_MOVES := 400
## Seconds of game time a wait for the rules may take: they are asked beside the picture, and a busy machine is slow. It costs nothing when they are there.
const PATIENCE := 120.0

var _view: RaidBoardView
var _live: RaidLive
var _refused: PackedStringArray = []


func before_each() -> void:
	_open(RAID)


func _open(raid: String) -> void:
	var judge := RaidBJudge.new()
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(raid))
	_view = add_child_autofree(RaidBoardView.new())
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_live = add_child_autofree(RaidLive.new())
	_refused = []
	_live.refused.connect(func(why: String) -> void: _refused.append(why))
	_live.open(RaidB.open(judge.order_of(f), judge.ground, RULES), _view, RaidBoardCity.read(BOARD + "city.json"), RaidBoardBook.read(BOARD + "book.json"))


## Until the board shows how the raid stands; while they walk by themselves each frame is over at once.
func _settled() -> void:
	await BoundedWait.until(get_tree(), func() -> bool:
		if not _live.is_busy() and not _live.is_running():
			return true
		if not _live.is_busy():
			_view.finish()
		return false, PATIENCE)


func test_a_whole_raid_is_played_on_the_board() -> void:
	var did: Dictionary[String, bool] = {}
	for i in MOST_MOVES:
		var move := RaidLivePlayer.next(_live)
		if move.is_empty():
			break
		_live.play(move)
		await _settled()
		var f: Dictionary = _live.model.frames[-1]
		did[f["did"]] = true
		if f["did"] == "step":
			var now := RaidLive.as_read(RaidBPicture.new().frame(_live.raid.state, [], "step"))
			for k in ["units", "traps", "roadblocks", "evidence", "routes", "reaches"]:
				assert_eq(JSON.stringify(f[k]), JSON.stringify(now[k]), "a step worked out early is the step they took: %s" % k)
		assert_eq(int(f["step"]), _live.raid.state.steps, "the board shows the step the raid is at")
		if f["phase"] != RaidBPicture.PHASES[_live.raid.state.phase]:
			fail_test("the board shows %s, the raid is at %s" % [f["phase"], RaidBPicture.PHASES[_live.raid.state.phase]])
			return
	assert_eq(_live.raid.state.phase, RaidBState.Phase.DONE, "it is played to its end")
	assert_eq(_refused, PackedStringArray(), "nothing the board offers is refused")
	for k in ["post", "trap", "roadblock", "start", "step", "trap_sprung"]:
		assert_true(did.has(k), "it came to: %s" % k)


func test_what_the_rules_refuse_changes_nothing_on_the_board() -> void:
	var frames := _live.model.frames.size()
	_live.play({"do": "wall", "street": 0})
	await _settled()
	assert_eq(_refused.size(), 1, "it says why")
	assert_eq(_live.model.frames.size(), frames, "no new frame")


func test_go_again_stops_them_and_nothing_starts_them_by_itself() -> void:
	for i in MOST_MOVES:
		if _live.raid.state.phase == RaidBState.Phase.RUN:
			break
		_live.play(RaidLivePlayer.next(_live))
		await _settled()
	_live.play({"do": "go"})
	assert_true(_live.is_running(), "GO: they walk")
	_live.play({"do": "go"})
	assert_false(_live.is_running(), "GO again: they stop")
	await _settled()
	var at := _live.raid.state.steps
	for i in 30:
		_view.finish()
		await get_tree().process_frame
	assert_false(_live.is_running())
	assert_eq(_live.raid.state.steps, at, "they stand")


## Sent off, with the first piece they could reach: the raid is at its first step.
func _walk() -> void:
	for i in MOST_MOVES:
		if _live.raid.state.phase == RaidBState.Phase.RUN:
			return
		_live.play(RaidLivePlayer.next(_live))
		await _settled()


func test_step_takes_one_step() -> void:
	await _walk()
	var at := _live.raid.state.steps
	_live.play({"do": "step"})
	assert_false(_live.is_running())
	await _settled()
	for i in 30:
		_view.finish()
		await get_tree().process_frame
	assert_eq(_live.raid.state.steps, at + 1, "one, and they stand")


func test_the_first_step_waits_when_there_is_something_to_do_before_it() -> void:
	for i in MOST_MOVES:
		var move := RaidLivePlayer.next(_live)
		if move["do"] == "go":
			break
		_live.play(move)
		await _settled()
	_live.play({"do": "step"})
	await BoundedWait.until(get_tree(), func() -> bool:
		_view._process(0.1)
		return not _live.is_busy() and _view.go.visible, PATIENCE)
	assert_eq(_live.model.frames[-1]["did"], "start")
	assert_eq(_live.raid.state.steps, 0, "ONYX's BLACKOUT reaches them already: nobody walks before the player says so")
	assert_true(_view.go.visible)


func test_why_they_stopped_and_why_not_is_told_until_the_next_move() -> void:
	_live.play({"do": "wall", "street": 0})
	assert_true(_live.hud.words.visible, "why not")
	assert_ne(_live.hud.words.text, "")
	await _walk()
	assert_false(_live.hud.words.visible, "the next move wipes it")
	for i in MOST_MOVES:
		_live.play({"do": "go"})
		await _settled()
		if not _view.marks.hinted.is_empty() or _live.hud._stop != null and _live.hud._stop.use != null:
			break
	await BoundedWait.until(get_tree(), func() -> bool:
		_view.finish()
		return _live.hud._stop == null, PATIENCE)
	assert_false(_view.marks.hinted.is_empty(), "a piece is worth a look: it pulses")
	assert_false((_view.marks.hinted["us"] as Array).is_empty(), "with those in its reach")
	assert_false(_live.hud.words.visible, "and nothing is written about it")


func test_the_card_stays_while_the_radio_mast_gives_what_the_hand_has_not() -> void:
	var f: Dictionary = _live.model.frames[0].duplicate(true)
	f["phase"] = "plan"
	f["used_up"] = {"roadblock": false, "trap": true}
	assert_false(RaidBoardHands.may_take(f, "FIRE"))
	f["trap_corners"] = {"FIRE": [3.0], "JAM": []}
	assert_true(RaidBoardHands.may_take(f, "FIRE"), "the mast gives one")
	assert_false(RaidBoardHands.may_take(f, "JAM"), "but not where nothing takes it")


func test_who_is_bound_cannot_be_picked_up_and_whom_a_post_refuses_falls_back() -> void:
	_view.free()
	_live.free()
	_open(BOUND)
	var hud := _live.hud
	var hands := _view.marks.hands
	var s := _live.raid.state
	for sign: String in s.locks:
		(_view.crew.rows[sign] as Button).pressed.emit()
		assert_eq(hands.held, "", "%s stays where they are" % sign)
		assert_true(hud.words.visible and hud.words.text.begins_with(sign + " stays at the "), "it says so")
		assert_eq(hud.words.text + ".", RaidBCrew.post(s, s.posts[0].district, sign), "in the rules' words")
	var free: Button = _view.crew.rows["FUSE"]
	free.pressed.emit()
	assert_eq(hands.person, "FUSE")
	assert_eq(_view.press(Vector2(-900, -900)), true)
	assert_eq(hands.held, "", "a press on empty ground puts them back")
	free.pressed.emit()
	var taken := int((_live.model.frames[-1]["posts"] as Array)[0][1])
	_view.played.emit({"do": "post", "sign": "FUSE", "site": taken})
	await _settled()
	assert_eq(_refused.size(), 1, "somebody is bound to that post")
	assert_eq(hands.held, "", "they fall back")
	_live.play(RaidLivePlayer.next(_live))
	await _settled()
	assert_eq(_live.model.frames[-1]["phase"], "plan")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _view.go.visible, PATIENCE), "START comes when they are at their posts")
	for b: Button in _view.crew.rows.values():
		if not b.disabled:
			b.pressed.emit()
	assert_eq(hands.held, "")
	assert_true(_view.go.visible, "START stays")
