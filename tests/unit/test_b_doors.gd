extends GutTest
## The doors of the game (`BGame`): the title in our city, a new campaign, going on with one in the city or in its run, home again, and the end of a
## campaign with its way home. The cameras move, nothing is drawn. Tier fast.

const SCREEN := Vector2(1280, 720)
const DIR := "user://gut_doors"
const SEED := 2

static var _saves: Dictionary = {}  # what was played for a save is played once

var game: BGame
var _holder: Control


func before_each() -> void:
	AudioDirector.muted = true
	TitleCity.forced = true
	RunWorld.forced = true
	BCityPage.forced = true
	BJumpDriver.enable()
	_holder = add_child_autofree(Control.new())
	_holder.size = SCREEN
	_wipe()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_start()


func after_each() -> void:
	await _landed()
	game.free()
	TitleCity.forced = false
	RunWorld.forced = false
	BCityPage.forced = false
	AudioDirector.muted = false
	Fx.hold_saved(false)
	World.of_session().drop_street()
	_wipe()


func after_all() -> void:
	World.of_session().get_parent().free()  # it must not stay open without its meshes: the next script gets a new one
	CityMeshes.of_session().close()


func _wipe() -> void:
	var at := ProjectSettings.globalize_path(DIR)
	if DirAccess.dir_exists_absolute(at):
		for f in DirAccess.get_files_at(at):
			DirAccess.remove_absolute(at.path_join(f))
		DirAccess.remove_absolute(at)


## The game is started with the saves there are.
func _start() -> void:
	if game != null and is_instance_valid(game):
		game.free()
	game = BGame.new()
	game.slots = BSaveSlots.new(DIR)
	game.save_path = game.slots.path_of(1)
	game.session_log_on = false
	_holder.add_child(game)


func _title() -> BTitleView:
	return game.view as BTitleView


func _world() -> World:
	return World.of_session()


func _landed() -> void:
	await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, 20.0)
	assert_null(RunBridge.under_way(), "the flight is over")
	await get_tree().process_frame


func _new_page() -> void:
	await BoundedWait.until(get_tree(), func() -> bool: return _title().page_name == BTitleView.NEW, 10.0)
	assert_eq(_title().page_name, BTitleView.NEW)


func _file(end: BEndPage) -> void:
	await BoundedWait.until(get_tree(), func() -> bool: return end.view.file != null, 20.0)
	assert_not_null(end.view.file)


func _put(slot: int, text: String) -> void:
	var f := FileAccess.open(game.slots.path_of(slot), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _read(slot: int) -> String:
	return FileAccess.get_file_as_string(game.slots.path_of(slot))


func _text(gs: BCampaignSession) -> String:
	return BCampaignSave.to_text(BCampaignSave.save(gs))


## The save of a campaign that is played until its screen is `screen`; `lose_boss`: how often the boss wins.
func _at(screen: String, lose_boss: int = 0) -> String:
	if not _saves.has(screen):
		var bot := BCampaignBot.new()
		bot.enable()
		bot.lose_boss = lose_boss
		bot.gs = BCampaignSession.new_campaign(SEED)
		for i in BJumpDriver.MAX_MOVES:
			if bot.gs.c.screen == screen:
				break
			bot.gs.move(bot.next_move(""))
		assert_eq(bot.gs.c.screen, screen)
		_saves[screen] = _text(bot.gs)
	return _saves[screen]


func _over() -> String:
	return _at(BCampaignState.SCREEN_END, 99)


func _burns(id: int) -> bool:
	return _world()._fronts[id].z > 0.0


func test_a_new_campaign_goes_into_the_first_free_slot() -> void:
	_put(1, _at(BCampaignState.SCREEN_NETRUN))
	var before := _read(1)
	_start()
	_title().press_new()
	await _new_page()
	assert_true(_world().shown().same_as(_title().city.core), "beside the one it is about")
	_title().start_campaign(SEED)
	await _landed()
	assert_true(_world().shown().target.is_finite() and _world().shown().wide > 0.0, "the camera stands over the city")
	assert_false(game._ground.visible, "and the city is under the page that asks who goes first")
	assert_eq(game.gs.c.seed, SEED)
	assert_eq(int(game.slots.summary(2)["seed"]), SEED, "saved at once")
	assert_eq(_read(1), before, "the other one is as it was")


func test_a_new_campaign_clears_the_last_light_of_the_one_before() -> void:
	_title().press_new()
	await _new_page()
	var dead := Vector2(12345.0, 0.0)
	_world().set_wide_front(HqFacts.everywhere(), dead, 0.0)  # an ended campaign's: nothing burns
	_title().start_campaign(SEED)
	assert_false(Array(_world()._fronts).any(func(f: Vector4) -> bool: return is_equal_approx(f.x, dead.x * _world().look.metre)), "no front of the ended campaign is left")
	assert_eq(_world()._mats[0].get_shader_parameter(&"front_rest"), Vector4.ZERO, "nor over nobody's ground")


func test_with_every_slot_taken_the_slots_are_shown_and_say_that_the_old_save_waits() -> void:
	for slot in 3:
		_put(slot + 1, _at(BCampaignState.SCREEN_NETRUN))
	var f := FileAccess.open(DIR.path_join(BSaveSlots.OLD_FILE), FileAccess.WRITE)
	f.store_string(_over())
	f.close()
	_start()
	_title().press_new()
	assert_eq(_title().page_name, BTitleView.SLOTS)
	assert_not_null(_title().page.find_child("OldSave", true, false))
	_title().confirm_delete(2)
	_title()._confirm.accept()
	assert_eq(String(game.slots.summary(2)["result"]), "lost", "it has the slot that came free")
	assert_null(_title().page.find_child("OldSave", true, false))


func test_breach_goes_down_into_the_run_that_is_open_and_the_way_home_ends_at_the_title() -> void:
	_put(3, _at(BCampaignState.SCREEN_NETRUN))
	var text := _read(3)
	_start()
	assert_true(_title().press_continue())
	await _landed()
	assert_eq(_text(game.gs), text, "exactly as it was saved")
	assert_not_null(game.stage.view, "in its street")
	assert_eq(game.save_path, game.slots.path_of(3))
	var street := _world().street
	game._to_title()
	assert_not_null(RunBridge.under_way(), "by a flight, not by a cut")
	await _landed()
	assert_true(_world().shown().same_as(_title().city.title))
	assert_false(is_instance_valid(street), "the street it came from is gone")
	assert_null(game.gs)
	assert_eq(_read(3), text)


func test_breach_goes_up_to_the_city_and_home_from_it() -> void:
	_put(1, _at(BCampaignState.SCREEN_MAP))
	_start()
	_title().press_continue()
	await _landed()
	assert_true(game.view is BCityPage)
	game._to_title()
	await _landed()
	assert_true(_world().shown().same_as(_title().city.title))


func test_a_file_that_cannot_be_loaded_leaves_the_title_and_the_file() -> void:
	var bad: Dictionary = BCampaignSave.from_text(_at(BCampaignState.SCREEN_NETRUN))
	bad["digest"]["credits"] = 99999
	_put(1, BCampaignSave.to_text(bad))
	var before := _read(1)
	_start()
	_title().press_continue()
	assert_eq(_title().page_name, BTitleView.SLOTS, "its paper says why")
	var paper := (_title().find_child("SlotsPage", true, false) as SlotsPage).files[0]
	assert_eq((paper.find_child("Says", true, false) as Label).text, String(_title().refused[1]))
	assert_ne(String(_title().refused[1]), "")
	assert_null(paper.load_button)
	assert_null(game.gs)
	assert_eq(_read(1), before)


func test_after_a_loss_only_our_light_is_left_and_breach_is_not_for_it() -> void:
	_put(1, _over())
	_start()
	assert_eq(_title().city.ending, TitleCity.Ending.LOST)
	assert_false(_burns(CityViewModel.HOME), "ours went out when the file was taken away")
	assert_true((_title().verbs[BTitleView.VERB_BREACH] as VerbSticker).disabled)
	assert_false(_title().press_continue())


func test_an_ended_campaign_opens_its_file_over_the_city_and_goes_home_with_the_light() -> void:
	_put(1, _over())
	_start()
	_title().load_slot(1)
	var end := game.view as BEndPage
	assert_not_null(end)
	assert_eq(end.view.city.ending, TitleCity.Ending.LOST, "it opens in the light it left")
	assert_false(_burns(5), "nothing burns again for it")
	await _file(end)
	assert_true(_world().shown().same_as(end.view.city.far()), "the camera is over the whole city")
	await _landed()
	end.title_pressed.emit()
	await _landed()
	assert_true(_world().shown().same_as(_title().city.title))
	assert_eq(_title().city.ending, TitleCity.Ending.LOST)
	assert_false(_burns(CityViewModel.HOME))


func test_the_next_campaign_is_chosen_right_after_the_file() -> void:
	_put(1, _over())
	_start()
	_title().load_slot(1)
	var end := game.view as BEndPage
	await _file(end)
	await _landed()
	end.new_pressed.emit()
	await _landed()
	await _new_page()
	assert_eq(_title()._for, 2, "in the next free slot")


func test_the_photos_are_of_the_picture() -> void:
	_put(1, _over())
	_start()
	_title().load_slot(1)
	var end := game.view as BEndPage
	await _file(end)
	var shot := Image.create(int(SCREEN.x), int(SCREEN.y), false, Image.FORMAT_RGB8)
	for p: Dictionary in end.view.points():
		assert_true(Rect2(Vector2.ZERO, SCREEN).has_point(p["at"]))
	var out := end.photos(shot, end.view.points())
	assert_not_null(out[0].get("texture"))
	assert_not_null(out[1].get("texture"))
	assert_true(end.photos(null, [])[0].has("caption"), "without a picture there are the words")


func test_the_campaign_can_be_started_again_out_of_a_fight() -> void:
	_put(1, _at(BCampaignState.SCREEN_FIGHT))
	_start()
	_title().press_continue()
	await _landed()
	WorldPanels.first_of(&"restart_campaign").call()
	await _landed()
	assert_eq(game.gs.c.seed, SEED)
	assert_eq(game.gs.inputs.size(), 0)
	assert_eq(game.save_path, game.slots.path_of(1), "in its own slot")
	assert_null(_world().street)
	assert_almost_eq(_world().shown().pitch, _world().look.pitch_deg, 0.01, "the camera went up to the city with it")


func test_the_street_breach_goes_down_to_is_built_under_the_title() -> void:
	_put(1, _at(BCampaignState.SCREEN_NETRUN))
	_start()
	assert_not_null(_world().street, "it is on its way before anybody presses")
	assert_true(_world().shown().same_as(_title().city.title), "the camera does not move for it")
	var street := _world().street
	_title().press_continue()
	await _landed()
	assert_same(_world().street, street, "the same one is gone down to")


func test_every_sticker_says_in_plain_words_what_it_does() -> void:
	var says: Array = _title().page.find_children("Word", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_eq(says, ["CONTINUE", "NEW CAMPAIGN"])
	_put(1, _at(BCampaignState.SCREEN_MAP))
	game.show_title()
	assert_eq((_title().page.find_child("SaveLine", true, false) as Label).text.strip_edges(), "slot 1", "the cell's page says the rest")
	assert_eq(_title().find_children("*", "CrtWindow", true, false).size(), 0, "no frame is left on the title")


func test_the_new_page_offers_the_same_city_until_a_campaign_has_begun() -> void:
	var first := game.fresh_seed()
	assert_eq(game.fresh_seed(), first)
	_title().press_new()
	await _new_page()
	assert_eq(int(_title().choices.plan()["seed"]), first, "leafing through the menu builds no city after city")


func test_the_options_of_the_title_are_the_page_pause_opens() -> void:
	_title().show_options()
	var pages := _title().find_children("*", "OptionsSpread", true, false)
	assert_eq(pages.size(), 1)
	(pages[0] as OptionsSpread).back_button.pressed.emit()
	assert_null(_title()._overlay)
	_title().confirm_quit()
	assert_true(_title()._confirm is NoteConfirm, "a question is a note, too")
	_title()._confirm.cancelled.emit()
