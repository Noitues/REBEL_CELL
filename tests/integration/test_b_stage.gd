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
	_game.gs = BCampaignSession.new_campaign(2, null, null, Callable(), true)
	_driver = BJumpDriver.new()
	_driver.gs = _game.gs
	_game.refresh()


func after_each() -> void:
	RunWorld.forced = false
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
			assert_true(_game.hud.visible)
		else:
			assert_not_null(_game.view, "a page for " + c.screen)
			assert_eq(_game.view is FwFightScreen, c.screen == BCampaignState.SCREEN_FIGHT)
			assert_eq(_game.hud.visible, c.screen != BCampaignState.SCREEN_FIGHT, "a fight has the whole picture")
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
