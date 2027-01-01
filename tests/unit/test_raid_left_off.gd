extends GutTest
## A raid left in the middle goes on where it was left (`RaidLive.left_off`, `take_up`): the campaign keeps what was done after every accepted move, and
## CONTINUE stands at the same picture, comes to the same end, and never at a crash.

const HEAT_MARK := 0
const PATIENCE := 60.0

var _game: BGame


func before_each() -> void:
	BCityPage.forced = true


func after_each() -> void:
	BCityPage.forced = false


func after_all() -> void:
	World.of_session().free()  # it stands on the meshes that go
	CityMeshes.of_session().close()


## The game with a raid called; `left`: as its save had it.
func _open(left: Dictionary = {}, seen: Array = []) -> void:
	if is_instance_valid(_game):
		_game.free()
	_game = BGame.new()
	_game.autosave = false
	_game.session_log_on = false
	_game.save_path = "user://test_raid_left_off.json"
	add_child_autofree(_game)
	await get_tree().process_frame
	_game.size = Vector2(1280, 720)
	_game.gs = BCampaignSession.new_campaign(2)
	var g := _game.gs
	g.guided_first = false
	for i in g.pick_n():
		_game.apply_intent("op:%s" % g.c.cand[0].cls)
	_game.apply_intent("start")
	for id: String in ["C1", "D1"]:
		g.c.claim_seq += 1
		g.c.site(id)["state"] = "claimed"
		g.c.site(id)["claimedAt"] = g.c.claim_seq
	while g.c.crew.size() < 3:
		var rest := Array(g.cr.op_classes).filter(func(k: String) -> bool: return not g.c.ops.has(k))
		g.add_op(rest[0], g.roll_set(PackedStringArray([rest[0]]))[0])
	g.heat_add(g.K.lv(g.cr.heat_mark_levers[HEAT_MARK]))
	g.maybe_raid()
	g.raid_left = left
	g.raid_seen.assign(seen)
	_game.refresh()


func _page() -> BCityPage:
	return _game.view as BCityPage


func _live() -> RaidLive:
	return _page().raid.trip.live


func _on_the_board() -> bool:
	return _page().raid != null and _page().raid.trip != null and _page().raid.trip.board != null


## Leaves for the title where the raid stands now and comes back: the save is a text in between.
func _leave_and_continue() -> void:
	var was: Dictionary = _live().model.frames[-1]
	var moves := _live().moves.duplicate(true)
	var left: Dictionary = JSON.parse_string(JSON.stringify(_game.gs.raid_left))
	await _open(left)
	assert_true(_page().holds(), "no DEFEND and no MARKET: the raid has the city")
	assert_true(await BoundedWait.until(get_tree(), _on_the_board, 20.0), "the board stands")
	assert_eq(_live().moves, moves)
	assert_eq(_live().model.frames[-1], was, "the same picture")
	assert_eq(_page().raid.trip.board._index, _live().model.frames.size() - 1, "it is shown")
	assert_false(_page().raid.trip.posts.motion_running() or _page().raid.trip.coming.hand.motion_running(), "no scene again")
	assert_eq(_game.gs.raid_left["moves"], left["moves"])


## Plays the raid to its end and home; `leaves`: {name: func() -> bool}, each once, where the player leaves in between. Returns the campaign after it.
func _play(leaves: Dictionary = {}) -> String:
	await _open()
	await BoundedWait.until(get_tree(), func() -> bool: return _page().raid.trip != null, PATIENCE)
	_page().sign_of(&"raid").pressed.emit()
	_page().raid.trip.coming.to_the_posts.emit()
	var todo := leaves.duplicate()
	var at := [""]
	var over := func() -> bool:
		if _game.gs.c.screen != BCampaignState.SCREEN_BRIEF:
			return true
		if _page().raid == null or not _on_the_board() or _live()._has_left or _live().is_busy():
			return false
		for name_: String in todo:
			if (todo[name_] as Callable).call():
				at[0] = name_
				return true
		var now := _live()
		if now.after.is_ready() and not now._asks_on:
			now.play(_next(now))
		_page().raid.trip.board.finish()
		return false
	for i in leaves.size() + 1:
		at[0] = ""
		assert_true(await BoundedWait.until(get_tree(), over, PATIENCE), "it goes on")
		if at[0] == "":
			break
		todo.erase(at[0])
		await _leave_and_continue()
	assert_eq(todo, {}, "it was left everywhere")
	assert_eq(_game.gs.raid_left, {}, "it is over: nothing of it is kept")
	return var_to_str([_game.gs.digest(), RaidBScout._values(_game.gs.c.raid_b)])


func _next(now: RaidLive) -> Dictionary:
	if now.raid.state.phase != RaidBState.Phase.DONE:
		return RaidLivePlayer.next(now)
	return {"do": "keep", "play": 0} if now.model.frames[-1]["phase"] == "keep" and not now.moves.any(func(m: Dictionary) -> bool: return m["do"] == "keep") else {"do": "step"}


func test_a_raid_left_three_times_comes_to_the_same_end() -> void:
	var straight := await _play()
	var in_plan := func() -> bool: return _live().raid.state.phase == RaidBState.Phase.PLAN and _live().moves.size() == 3
	var walking := func() -> bool: return _live().raid.state.phase == RaidBState.Phase.RUN and _live().raid.state.steps == 3
	var keeping := func() -> bool: return _live().model.frames[-1]["phase"] == "keep"
	assert_eq(await _play({"in plan": in_plan, "between two steps": walking, "at keep": keeping}), straight)


func test_a_damaged_list_begins_the_raid_anew() -> void:
	for moves: String in ["not a list", "[{\"do\":\"fly\"}]", "[{\"do\":\"step\"}]", "[{\"do\":\"trap\",\"corner\":-7,\"kind\":\"NONE\"}]", "[{\"do\":\"keep\",\"work\":{}}]", "[{\"do\":\"trap\"}]",
			"[{\"do\":\"start\"},{\"do\":\"wall\",\"street\":99999}]"]:
		await _open({"moves": moves, "asked": true})
		assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _page().raid != null and _page().raid.trip != null and (_page().raid.trip.coming != null), PATIENCE), moves)
		assert_eq(_live().moves.size(), 0, moves)
		assert_eq(_live().model.frames.size(), 1, moves)
		assert_eq(_live().raid.state.steps, 0, moves)


func test_the_panels_say_what_the_raid_says() -> void:
	await _open()
	_game.gs.c.bench.append(_game.gs.c.crew[0].id)
	await BoundedWait.until(get_tree(), func() -> bool: return _page().raid.trip != null, PATIENCE)
	_page().sign_of(&"raid").pressed.emit()
	_page().raid.trip.coming.to_the_posts.emit()
	await wait_process_frames(2)
	assert_eq(WorldPanels.place().mode, &"raid")
	var live := _live()
	while live.raid.state.phase != RaidBState.Phase.RUN and not live.moves.any(func(m: Dictionary) -> bool: return m["do"] == "post"):
		if not live.is_busy():
			live.play(RaidLivePlayer.next(live))
		await get_tree().process_frame
	await wait_until(func() -> bool: return not live.is_busy(), 20.0)
	_page().raid.trip.board.finish()
	var f := WorldPanels.read(&"raid")
	assert_eq(f.people.size(), _game.gs.c.crew.size())
	assert_eq(f.people[0]["out"], RaidPanelFacts.HURT)
	assert_true(f.people.any(func(p: Dictionary) -> bool: return not (p["post"] as Dictionary).is_empty()), "who stands where")
	assert_eq(int(f.traps[0]["left"]), live.model.frames[-1]["stock"]["roadblocks"] as int, "roadblocks left")
	for id: StringName in [&"hq", &"crew"]:
		WorldPanels.layer().open(id)
		await wait_process_frames(2)
		assert_true(WorldPanels.layer()._page is HqPage if id == &"hq" else WorldPanels.layer()._page is CrewPage, "%s has the raid's page" % id)
	WorldPanels.layer().close_now()


func test_the_save_brings_the_raid_that_was_left() -> void:
	var may := BCampaignSession.dev_allowed
	BCampaignSession.dev_allowed = true
	var g := BCampaignSession.new_campaign(2)
	for i in g.pick_n():
		g.move("op:%s" % g.c.cand[0].cls)
	g.move("start")
	assert_false(BCampaignSave.save(g).has("raid_left"), "nothing is said of a raid that was not begun")
	g.move("dev:heat:%d" % g.K.lv(g.cr.heat_mark_levers[HEAT_MARK]))
	assert_eq(g.c.screen, BCampaignState.SCREEN_BRIEF)
	g.raid_left = {"moves": "[{\"do\":\"start\"},{\"do\":\"step\"}]", "asked": false}
	var again: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(BCampaignSave.save(g))), null, null, BCitySource.map_for)
	assert_true(again is BCampaignSession, str(again))
	if again is BCampaignSession:
		assert_eq((again as BCampaignSession).raid_left, g.raid_left)
		assert_eq((again as BCampaignSession).digest(), g.digest())
	BCampaignSession.dev_allowed = may


## The board of the raid at hand, from the posts on.
func _to_the_posts() -> RaidBoardView:
	await BoundedWait.until(get_tree(), func() -> bool: return _page().raid != null and _page().raid.trip != null, PATIENCE)
	if not _page().holds():
		_page().sign_of(&"raid").pressed.emit()
		_page().raid.trip.coming.to_the_posts.emit()
	await BoundedWait.until(get_tree(), _on_the_board, PATIENCE)
	return _page().raid.trip.board


func test_the_campaign_keeps_what_a_raid_has_shown() -> void:
	await _open()
	var digest := _game.gs.digest()
	var board := await _to_the_posts()
	assert_false(board.event.seen.has("FLASHOVER"), "a new campaign has seen nothing")
	board.event.took({"what": RaidBoardEvent.NAME, "name": &"FLASHOVER", "dives": true}, board._frame)
	board.event.took({"what": RaidBoardEvent.TRAP, "name": &"FOAM", "dives": true}, board._frame)
	var seen := _game.gs.raid_seen.duplicate()
	assert_true(seen.has("FLASHOVER") and seen.has("FOAM"), "at once, not when the raid is over")
	assert_eq(_game.gs.digest(), digest, "no rule knows of it")
	await _open(JSON.parse_string(JSON.stringify(_live().left_off())), JSON.parse_string(JSON.stringify(seen)))  # left in the middle, and back
	board = await _to_the_posts()
	assert_true(board.event.seen.has("FLASHOVER") and board.event.seen.has("FOAM"), "the board is told")
	assert_eq(_game.gs.raid_seen, seen, "and nothing is lost")
	_game.new_campaign(3)
	assert_eq(_game.gs.raid_seen, [] as Array[String], "another campaign has its own")


func test_a_save_keeps_what_was_seen_and_an_older_one_has_seen_nothing() -> void:
	var g := BCampaignSession.new_campaign(2)
	assert_false(BCampaignSave.save(g).has("raid_seen"))
	var digest := g.digest()
	g.raid_seen.assign(["FLASHOVER", "JAM"])
	assert_eq(g.digest(), digest)
	var d := BCampaignSave.save(g)
	for told: Array in [[d["raid_seen"], ["FLASHOVER", "JAM"]], [null, []], ["broken", []], [["JAM", 7, null], ["JAM"]]]:
		var one := d.duplicate(true)
		one["raid_seen"] = told[0]
		if told[0] == null:
			one.erase("raid_seen")
		var again: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(one)), null, null, BCitySource.map_for)
		assert_true(again is BCampaignSession, str(again))
		if again is BCampaignSession:
			assert_eq(Array((again as BCampaignSession).raid_seen), told[1])
			assert_eq((again as BCampaignSession).digest(), digest)


func test_a_board_of_no_campaign_leaves_no_trace_in_one() -> void:
	await _open({}, ["JAM"])
	var practice := RaidBoardEvent.new(RaidBoardView.LOOK)
	practice.learn("FLASHOVER")
	assert_eq(_game.gs.raid_seen, ["JAM"] as Array[String])
	assert_false(BCampaignSave.save(_game.gs).get("raid_seen", []).has("FLASHOVER"))
