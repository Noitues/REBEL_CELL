extends GutTest
## A run played on the World (`BStage`, slice 1 of the join): one street from the first choice to the last room, every page over the room it belongs to, a won
## fight's door open, and the street gone with the run. Headless: the end states.

const GAME := preload("res://scenes/b/b_game.tscn")
const MOVES := 400

var _game: BGame
var _driver: BJumpDriver


func before_each() -> void:
	RunWorld.forced = true
	AudioDirector.muted = true
	BJumpDriver.enable()
	_game = GAME.instantiate()
	_game.autosave = false
	add_child_autofree(_game)
	_game.ending.on = false  # the street, its rooms and the lost fight alone; how a run ends over them: `test_b_run_end.gd`
	_game.gs = BCampaignSession.new_campaign(2, null, null, Callable(), true)
	_driver = BJumpDriver.new()
	_driver.gs = _game.gs
	_game.refresh()


func after_each() -> void:
	RunWorld.forced = false
	BCityPage.forced = false
	AudioDirector.muted = false
	World.of_session().drop_street()


func after_all() -> void:
	World.of_session().get_parent().free()  # it must not stay open without its meshes: the next script gets a new one
	CityMeshes.of_session().close()


## The pilot's next move, through the game; the street of a run stands before the next.
func _step() -> void:
	_game.apply_intent(_driver.next_move(BJumpDriver.NETRUN_BOSS))
	if _game.stage.view != null and not _game.stage.view.rig.is_prepared():
		assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.stage.view.rig.is_prepared(), 20.0), "the street stands")


func _play_to(screen: String) -> void:
	for i in MOVES:
		if _game.gs.c.screen == screen:
			return
		await _step()
	fail_test("never came to " + screen)


func test_a_whole_run_is_played_on_one_street() -> void:
	await _play_to(BCampaignState.SCREEN_NETRUN)
	var stage := _game.stage
	var street := stage.view
	assert_not_null(street)
	assert_null(_game.view, "nothing lies over the street")
	var seen := {}
	for i in MOVES:
		var c := _game.gs.c
		if c.street == null or not c.screen in BCampaignSession.STREET_SCREENS:
			break
		seen[c.screen] = true
		assert_same(stage.view, street, "the same street all the way")
		assert_true(WorldPanels.place().node in [_game, stage.passage], "PAUSE, HQ and CREW know where they are")
		assert_true(stage.visible)
		if c.screen == BCampaignState.SCREEN_NETRUN:
			assert_null(_game.view, "the page is gone in the street")
			assert_null(street.room_now(), "and so is the hall")
			assert_null(stage.lock)
			assert_eq(street.run_state()["options"], stage.run.options)
			assert_true(_game.card.visible)
		else:
			assert_not_null(_game.view, "a page for " + c.screen)
			assert_eq(_game.view is FwFightScreen, c.screen == BCampaignState.SCREEN_FIGHT)
			assert_eq(_game.card.visible, c.screen != BCampaignState.SCREEN_FIGHT, "a fight shows its own")
			var kind := String(street.data.rooms()[stage.run.current]["kind"])
			assert_eq(street.room_now() != null, kind != "terminal" or c.screen == BCampaignState.SCREEN_FIGHT, "%s in its room" % kind)
			if c.screen == BCampaignState.SCREEN_FIGHT:
				assert_false(stage.is_open(), "its door is shut")
				assert_not_null(stage.lock, "with a lock on it")
			if c.screen == BCampaignState.SCREEN_EVENT:
				assert_null(_game.view.find_child("StashFloor", true, false), "the World is its ground")
			if c.screen == BCampaignState.SCREEN_REWARD:
				assert_true(stage.is_open(), "it was won: its door is open")
				assert_eq(float(stage.lock.state["open"]), 1.0)
		await _step()
	assert_true(seen.has(BCampaignState.SCREEN_FIGHT) and seen.has(BCampaignState.SCREEN_REWARD) and seen.has(BCampaignState.SCREEN_NETRUN), str(seen.keys()))
	assert_null(stage.view, "the street goes with the run")
	assert_not_null(_game.view, "and the next screen is there")


func test_the_street_sends_the_chosen_room() -> void:
	await _play_to(BCampaignState.SCREEN_NETRUN)
	var id := String(_game.stage.run.options[0])
	_game.stage.view.select(id)
	assert_eq(_game.gs.c.screen, BCampaignState.SCREEN_NETRUN, "chosen, not gone")
	_game.stage.view.select(id)
	assert_eq(str(_game.gs.c.street.pos), id, "the second press goes")


## Found by the mouse that plays: the empty page frame lay over the street, and only the keys could choose a room.
func test_a_room_is_chosen_with_the_mouse() -> void:
	await _play_to(BCampaignState.SCREEN_NETRUN)
	var street := _game.stage.view
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return not street.entry_active, 10.0), "the street is entered")
	var id := String(_game.stage.run.options[0])
	var at := Vector2.INF
	for y in range(40, 700, 12):
		for x in range(10, 1270, 12):
			if at == Vector2.INF and street.overlay.node_at(Vector2(x, y)) == id:
				at = Vector2(x + 6, y + 6)
	assert_ne(at, Vector2.INF, "the room is in the picture")
	var own := gut.get_parent()  # the test's own window lies over the game
	while own != null and not own is CanvasLayer:
		own = own.get_parent()
	if own != null:
		(own as CanvasLayer).hide()
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = at
		b.global_position = at
		get_viewport().push_input(b, true)
	if own != null:
		(own as CanvasLayer).show()
	assert_eq(String(street.selected_id), id, "the press reaches the house")


## Found by the mouse that plays: opened from the NETWORK map, the table could only be left with Esc.
func test_the_hq_tab_leaves_the_table_from_the_network_map_too() -> void:
	BCityPage.forced = true
	await _play_to(BCampaignState.SCREEN_MAP)
	assert_true(WorldPanels.place().hq.is_valid(), "the tab is the table's as soon as the city stands")
	for network: bool in [false, true]:
		_game.open_network(network)
		assert_eq(_game._to_city != null and _game._to_city.visible, network)
		_game.open_hq()
		assert_not_null(_game.overlay, "the table stands")
		assert_false(_game._to_city != null and _game._to_city.visible, "TO THE CITY does not lie over it")
		WorldPanels.layer().toggle(&"hq")
		assert_null(_game.overlay, "its tab puts it away (network map: %s)" % network)
		assert_false(WorldPanels.layer().standing(), "and no notebook comes instead")
	_game.open_network(false)


## Found by the mouse that plays: it hung over the title, and a press on it broke the way into the campaign.
func test_to_the_city_does_not_hang_over_the_title() -> void:
	BCityPage.forced = true
	await _play_to(BCampaignState.SCREEN_MAP)
	_game.open_network()
	assert_true(_game._to_city.visible)
	_game._to_title()
	assert_false(_game._to_city.visible, "not on the way home")
	_game.show_title()
	assert_false(_game._to_city.visible, "nor there")
	assert_false(_game.network_open, "the city comes back as the city")


## Found by the mouse that plays: the box of parts heard the mouse too far up and left, right over PATCH.
func test_nothing_lies_over_what_a_store_sells() -> void:
	await _play_to("safe")
	var v := _game.view as BOfferView
	await get_tree().process_frame
	var hit := (v.find_child("BoxHit", true, false) as Control).get_global_rect()
	for b: Button in v.find_children("Move_*", "Button", true, false):
		if b.is_visible_in_tree() and not v.get_node("SeamCounter").is_ancestor_of(b):
			assert_false(hit.intersects(b.get_global_rect()), "%s can be pressed" % b.name)


## Found by the mouse that plays: CONTINUE on a reward with cards and implant skipped sends two moves, and the second freed the pressed button: the game crashed.
func test_a_button_outlives_its_own_press() -> void:
	await get_tree().process_frame
	BView.free_buried()
	var b := Button.new()
	add_child(b)
	BView.bury(b)
	_game.apply_intent("no move at all")
	assert_true(is_instance_valid(b), "a second move of the same press lets it be")
	await get_tree().process_frame
	_game.apply_intent("no move at all")
	assert_false(is_instance_valid(b), "the next press frees it")
	var many := Node.new()
	BView.bury(many)
	for i in BView.MOVES_OF_A_PRESS + 1:
		_game.apply_intent("no move at all")
	assert_false(is_instance_valid(many), "moves without a frame between them pile nothing up")


func test_a_run_is_taken_up_again_in_its_room() -> void:
	await _play_to(BCampaignState.SCREEN_FIGHT)
	_game.stage.leave()
	_game.refresh()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.stage.view.room_now() != null, 10.0), "the camera is in the room again")
	assert_true(_game.view is FwFightScreen)
	assert_eq(_game.stage.view.rig.room_door_of(_game.stage.run.current), 0.0, "and its door is shut")


func _esc() -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = down
		get_viewport().push_input(e, true)


## The street lies under the pages of the game: a press on a room has to get down to it.
func test_a_room_is_pressed_with_the_mouse_and_a_second_press_goes_in() -> void:
	await _play_to(BCampaignState.SCREEN_NETRUN)
	var gut := get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	var shown := gut != null and gut.visible
	if gut != null:
		gut.visible = false  # the test's own window is over the game
	var street := _game.stage.view
	var id: String = _game.stage.run.options[0]
	var at := Vector2.ZERO
	var frame := street.rig.room_outline_px(id)
	for p in frame:
		at += p / frame.size()
	_press_at(at)
	assert_eq(street.selected_id, id, "the first press chooses")
	assert_eq(((street as WorldRouteView)._words as RoomWords).says(id), RoomWords.GO, "and its sign says what the next one does")
	assert_eq(_game.gs.c.screen, BCampaignState.SCREEN_NETRUN)
	_press_at(at)
	assert_ne(_game.gs.c.screen, BCampaignState.SCREEN_NETRUN, "the second goes in")
	if gut != null:
		gut.visible = shown


func _press_at(at: Vector2) -> void:
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = at
		b.global_position = at
		get_viewport().push_input(b, true)


func test_esc_opens_the_menu_from_the_street_and_from_a_fight_without_a_bar() -> void:
	for screen: String in [BCampaignState.SCREEN_NETRUN, BCampaignState.SCREEN_FIGHT]:
		await _play_to(screen)
		_esc()
		assert_eq(WorldPanels.layer().current, &"pause", screen)
		assert_null(_game.overlay, "and nothing else")
		_esc()
		assert_true(await BoundedWait.until(get_tree(), func() -> bool: return not WorldPanels.layer().standing(), 5.0), "and closes it: " + screen)
		assert_eq(_game.view is FwFightScreen, screen == BCampaignState.SCREEN_FIGHT, "the page is there as before")


func test_esc_lets_go_of_a_card_before_it_opens_the_menu() -> void:
	await _play_to(BCampaignState.SCREEN_FIGHT)
	var fight := _game.view as FwFightScreen
	fight.controller.pick(0)
	assert_eq(fight.controller.picked, 0)
	_esc()
	assert_eq(fight.controller.picked, FwFightController.NO_SLOT, "the card is let go")
	assert_false(WorldPanels.layer().standing(), "and nothing else happens")
	_esc()
	assert_eq(WorldPanels.layer().current, &"pause", "with an empty hand it is the menu")


## Loses the fight on show by the game's own rules (the dev move).
func _lose_the_fight() -> void:
	_game.apply_intent(BJumpDriver.DEV_LOSE)
	for i in MOVES:
		if _game.gs.c.screen != BCampaignState.SCREEN_FIGHT:
			return
		_game.apply_intent(BJumpDriver.MOVE_CONTINUE)


func test_a_lost_fight_is_all_theirs_behind_a_shut_door() -> void:
	await _play_to(BCampaignState.SCREEN_FIGHT)
	var ring: FwWheelView = (_game.view as FwFightScreen).view.wheel
	var kept := FwKit.layer(ring.still_name, "wedge_ink")
	_lose_the_fight()
	var stage := _game.stage
	assert_same(FwKit.layer("live", "wedge_ink"), kept, "the picture of theirs takes nothing away from the ring on show")
	assert_eq(_game.gs.c.screen, BCampaignState.SCREEN_REWARD)
	assert_eq(_game.gs.c.offer.kind, StreetOfferState.K_LOST)
	assert_not_null(stage.losing)
	assert_null(stage.opening, "nothing opens")
	assert_eq(float(stage.lock.state["open"]), 0.0)
	assert_eq(float(stage.lock.state["drain"]), 1.0)
	assert_true(_game.view is BRewardScreen, "the page of the loss lies over it")
	_game.apply_intent(BJumpDriver.MOVE_CONTINUE)
	assert_null(stage.losing, "gone with the street")


func test_the_end_of_a_run_gets_the_lost_fight_and_its_hub() -> void:
	await _play_to(BCampaignState.SCREEN_FIGHT)
	var stage := _game.stage
	var ends: Array[RunEndStage] = []
	stage.end_of_run = func(gs: BCampaignSession) -> RunEndStage:
		var end := RunEndStage.new()
		_game.add_child(end)
		end.setup(RunEndStage.DOWN, null, stage.run.who.merged({"id": gs.c.street.op}), {"from": 0, "to": 0, "max": 100, "marks": []})
		ends.append(end)
		return end
	_lose_the_fight()
	assert_eq(ends.size(), 1)
	assert_true(_game.view is FwFightScreen, "no page comes over it")
	var losing := stage.losing
	ends[0].photo_due.emit()
	assert_same(ends[0].fight_page, losing)
	var ring := stage.lock.ring_px()
	assert_true(ends[0].hub.has_point(ring["center"]), "the photo comes out of the ring's hub")
	assert_lt(ends[0].hub.size.x, float(ring["radius"]))
	assert_not_null(stage.lock, "room and door stay until the fight has fallen")
	ends[0].fell.emit()
	assert_null(stage.lock)
	assert_null(stage.losing)


func test_a_ring_that_is_all_theirs() -> void:
	await _play_to(BCampaignState.SCREEN_FIGHT)
	var wheel: Dictionary = (_game.view as FwFightScreen).view.wheel.state
	var before := var_to_str(wheel)
	var theirs := LockLosing.all_theirs(wheel)
	assert_eq(theirs["corp_owned"], 12)
	assert_true((theirs["wedges"] as Array).all(func(w: Dictionary) -> bool: return w["side"] == "corp"))
	assert_eq(var_to_str(wheel), before, "the fight's own board is not touched")


func test_the_run_at_their_hq_goes_up_the_core() -> void:
	var gs := BJumpDriver.reach(BJumpDriver.HQ_READY)
	_driver.gs = gs
	while gs.c.screen != BCampaignState.SCREEN_NETRUN:
		gs.move(_driver.next_move(BJumpDriver.CAMPAIGN_BOSS))
	_game.gs = gs
	_game.refresh()
	var stage := _game.stage
	assert_true(stage.run.at_their_hq)
	assert_eq(stage.run.place.x, CityViewModel.THEIRS)
	assert_not_null(stage.view)
	assert_null(_game.view, "no page of the old street")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return stage.view.rig.is_prepared(), 20.0), "the street stands")
	assert_true(stage.view is HelixRouteView)
	assert_eq(stage.view.data.rooms().size(), gs.c.street.nodes().size(), "a window for every room of the longer run")
	assert_true(stage.view.overlay.visible, "the frames came with the street")


## The guided first fight has a house of its own before the run's first rooms, and leads into the street like every other.
func test_the_guided_fight_stands_in_the_first_house_of_the_street() -> void:
	for won: bool in [false, true]:
		_game.stage.leave()
		_game.gs = BCampaignSession.new_campaign(2, null, null, Callable(), true)
		_game.gs.guided_first = true
		_driver.gs = _game.gs
		_game.refresh()
		await _play_to(BCampaignState.SCREEN_FIGHT)
		assert_true(_game.gs.ss.guided)
		var stage := _game.stage
		await BoundedWait.until(get_tree(), func() -> bool: return _game.view is FwFightScreen, 20.0)
		assert_true(_game.view is FwFightScreen, "its page")
		assert_eq(stage.run.current, RunOnStreet.DOOR)
		assert_not_null(stage.view.room_now(), "in a room")
		assert_not_null(stage.lock, "the ring hangs on its door")
		assert_same(stage.view.data.rooms()[RunOnStreet.DOOR]["bay"], "r0_1", "a house of its own")
		if won:
			_game.gs.ss.fw.state.outcome = "win"
		var street := stage.view
		_game.apply_intent(FwStreetAdapter.MOVE_CONTINUE if won else StreetSession.MOVE_SKIP)
		assert_eq(_game.gs.c.screen, BCampaignState.SCREEN_NETRUN)
		assert_same(stage.view, street, "the same street")
		assert_null(_game.view, "the page is gone")
		assert_null(street.room_now(), "and the hall")
		assert_null(stage.lock)
		assert_eq(street.run_state()["options"].size(), _game.gs.c.street.next_nodes().size())
		assert_true(street.is_walked(RunOnStreet.DOOR))
		await _step()
		assert_ne(stage.run.current, RunOnStreet.DOOR, "on to the run's own rooms")
		assert_not_null(stage.view.room_now())
