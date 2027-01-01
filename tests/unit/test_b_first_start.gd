extends GutTest
## The start of the joined game (`BGame`): START leads through the first night to the first operative, and from there to the morning on the map; practice is
## a flight home and back that leaves no trace. The cameras move, nothing is drawn. Tier fast.

const SCREEN := Vector2(1280, 720)
const DIR := "user://gut_first_start"
const SEED := 2
const WAIT := 20.0

var game: BGame


func before_each() -> void:
	AudioDirector.muted = true
	TitleCity.forced = true
	RunWorld.forced = true
	BCityPage.forced = true
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	_wipe()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	game = BGame.new()
	game.slots = BSaveSlots.new(DIR)
	game.save_path = game.slots.path_of(1)
	game.session_log_on = false
	holder.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func after_each() -> void:
	await _landed()
	game.free()
	FirstNight.forget()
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


func _title() -> BTitleView:
	return game.view as BTitleView


func _landed() -> void:
	await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, WAIT)
	assert_null(RunBridge.under_way(), "the flight is over")
	await get_tree().process_frame


func _start() -> void:
	_title().press_new()
	await BoundedWait.until(get_tree(), func() -> bool: return _title().page_name == BTitleView.NEW, WAIT)
	_title().start_campaign(SEED)


func _pick_first() -> void:
	for i in game.gs.pick_n():
		game.apply_intent("op:%s" % game.gs.c.cand[i].cls)
	game.apply_intent("start")


func test_start_leads_through_the_night_to_the_morning_on_the_map() -> void:
	await _start()
	assert_not_null(FirstNight.under_way(RunBridge.under_way()), "the lights go out on the way up")
	await _landed()
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_OPS, "who goes first is chosen in the night")
	assert_true(FirstNight.waits)
	assert_eq(WorldPanels.layer().tabs.shown, PanelTabs.of_mode(&"first"), "no HQ and no CREW before there is anybody")
	_pick_first()
	var page := game.view as BCityPage
	assert_not_null(page)
	var night := FirstNight.under_way(page.round)
	assert_not_null(night, "the map opens with the morning")
	assert_null(page.sign_of(&"hq"), "nothing to press before it is over")
	await wait_process_frames(3)
	assert_eq(night.part, FirstNight.Part.WORDS)
	assert_not_null(page.sign_of(&"hq"))
	assert_true(page.round.view.hand.visible)
	assert_false(FirstNight.waits, "once")
	assert_true(page.round.view.pick_site(page.facts.model.places()[0]), "the city is the player's")


func test_going_on_with_the_campaign_later_has_no_morning() -> void:
	await _start()
	await _landed()
	game._to_title()
	await _landed()
	assert_true(_title().press_continue())
	await _landed()
	_pick_first()
	assert_null(FirstNight.under_way((game.view as BCityPage).round))


func test_practice_is_a_fight_at_home_that_leaves_no_trace() -> void:
	assert_true(_title().more_rows.has(&"practice"))
	_title().press_practice()
	assert_true(_title()._busy(), "nothing else can be pressed on the way")
	var page := _title().get_node(^"Practice") as BPracticePage
	await wait_process_frames(3)
	assert_eq(page.flight.part, PracticeFlight.Part.INSIDE)
	assert_true(page.fight.state.guide, "the guided one")
	var step := FwGuide.step(page.fight.state, page.fight.content)
	page.screen.intent.emit(FwStreetAdapter.play_move(page.fight.state.hand.find(String(step["k"])), int(step["i"])))
	page.screen.intent.emit(FwStreetAdapter.MOVE_SEND)
	assert_eq(page.fight.state.turn, 2, "it is played")
	page.leave()
	await wait_process_frames(4)
	assert_eq(_title().page_name, BTitleView.MAIN)
	assert_false(is_instance_valid(page))
	assert_true(World.of_session().shown().same_as(_title().city.title), "where it set off")
	assert_null(game.gs)
	assert_eq(DirAccess.get_files_at(DIR).size(), 0, "nothing saved")


func test_every_practice_is_the_same_fight() -> void:
	assert_eq(FwFight.digest(BPracticePage.guided().state), FwFight.digest(BPracticePage.guided().state))


## A newcomer is not asked for a number; START is there from the first frame on, and the file is out of the picture when the page is.
func test_the_file_of_a_new_campaign() -> void:
	var first := CampaignPage.new(7, true)
	var later := CampaignPage.new(7)
	for p: CampaignPage in [first, later]:
		add_child_autofree(p)
		p.size = Vector2(1200, 680)
		assert_eq(p.plan(), {"seed": 7})
		assert_true(Rect2(Vector2.ZERO, p.size).encloses(p.start.get_rect()), "all of START can be seen")
		p.enter()
		assert_true(p.start.visible and not p.start.disabled)
		p.complete_motion()
		assert_eq([p.file.laid, p.file.drawn], [1.0, 1.0])
		assert_eq(p.file.stamped, 0.0)
	assert_false(first.city_seed.visible)
	assert_true(later.city_seed.visible)
	watch_signals(later)
	later.start.pressed.emit()
	assert_signal_emitted_with_parameters(later, "start_pressed", [{"seed": 7}])
	later.leave()
	assert_eq(later.file.stamped, 1.0)
	later.complete_motion()
	assert_false(later.visible)
	assert_eq(later.start.mouse_filter, Control.MOUSE_FILTER_IGNORE, "it cannot be pressed twice")
