extends GutTest
## How a campaign ends in the game as it is played (`BCampaignEnd`): the boss beaten in the last room, or nobody left, then its file over the city. One camera
## all the way, and the rules are over before the first picture. Headless: the end states.

const GAME := preload("res://scenes/b/b_game.tscn")
const LONG := 20.0
const LONGER := 90.0

var _game: BGame


func before_each() -> void:
	RunWorld.forced = true
	BCityPage.forced = true
	TitleCity.forced = true
	AudioDirector.muted = true
	BJumpDriver.enable()
	_game = GAME.instantiate()
	_game.autosave = false
	add_child_autofree(_game)


func after_each() -> void:
	RunWorld.forced = false
	BCityPage.forced = false
	TitleCity.forced = false
	AudioDirector.muted = false
	World.of_session().drop_street()


func after_all() -> void:
	World.of_session().get_parent().free()  # it must not stay open without its meshes: the next script gets a new one
	CityMeshes.of_session().close()


## The campaign stands in the last fight.
func _last_fight() -> void:
	var pilot := BJumpDriver.new()
	pilot.gs = ClimbStand.campaign()
	while pilot.gs.c.screen != BCampaignState.SCREEN_FIGHT or pilot.gs.c.street.node(pilot.gs.c.street.cur).type != StreetNodeState.T_BOSS:
		pilot.gs.move(pilot.next_move(BJumpDriver.CAMPAIGN_BOSS))
	for cls in ["gunner", "sapper"]:
		if pilot.gs.c.crew.size() < 3:
			pilot.gs.add_op(pilot.gs.c.crew[0].cls, pilot.gs.c.crew[0].copy()).cs = cls.to_upper()
	pilot.gs.crew_book.sweep(pilot.gs)
	_game.gs = pilot.gs
	_game.refresh()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.view is FwFightScreen, LONG), "in the last room")


func _file() -> CampaignEndView:
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.view is BEndPage and (_game.view as BEndPage).view.file != null, LONG), "the file lies there")
	assert_null(_game.last.showing())
	return (_game.view as BEndPage).view


func test_the_boss_beaten_in_the_last_room_then_their_file() -> void:
	await _last_fight()
	_game.apply_intent(BJumpDriver.DEV_WIN)
	assert_null(_game.last.won, "the player reads the won fight on its own page")
	var wheel := (_game.view as FwFightScreen).view.wheel
	wheel.state = wheel.state.merged({"ours_owned": 7, "corp_owned": 5}, true)  # the last turn was played since the page was laid
	_game.apply_intent(BJumpDriver.MOVE_CONTINUE)
	var won := _game.last.won
	assert_not_null(won)
	var rings := won.find_children("*", "SubViewport", true, false).filter(func(n: Node) -> bool: return n is RingPicture)
	assert_eq(rings.size(), 1)
	assert_eq((rings[0] as RingPicture)._ring.state["ours_owned"], 7, "the door opens with the ring the player left")
	assert_null(_game.view, "the fight is a picture now")
	assert_true(World.of_session()._borrowers.has(won), "the World is drawn for it")
	assert_false(_game._ground.visible, "and nothing lies over it")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return not won.motion_running(), LONG))
	assert_true(World.of_session().shown().same_as(HqPose.far().world_pose(World.of_session().look.metre)))
	assert_null(_game.stage.view, "the climb is gone")
	assert_eq(_game.last.showing(), won, "it waits for the player")
	won.button.pressed.emit()
	var end := await _file()
	assert_eq(end.file.end, HqCaseFile.End.WON)
	assert_eq(end.file.leaving, won, "its words go down under the file")
	assert_eq(end.city.ending, TitleCity.Ending.WON)
	assert_true(World.of_session().shown().same_as(end.city.far()))


## Two lost before, one more now: all three hang there, in the order they went.
func _lose_all() -> void:
	var g := _game.gs
	var last := g.c.street.op
	for o: BOperativeState in g.c.crew.duplicate():
		if o.id != last:
			g.c.crew.erase(o)
			g.c.lost_ops.append(o.cs)
			g.crew_book.person(o.id)["fate"] = BCrewBook.LOST
			g.crew_book._lost += 1
	g.c.safety_net = false
	_game.apply_intent(BJumpDriver.DEV_LOSE)
	for i in 400:
		if g.c.screen != BCampaignState.SCREEN_FIGHT:
			break
		_game.apply_intent(BJumpDriver.MOVE_CONTINUE)


func test_nobody_left_then_their_file() -> void:
	await _last_fight()
	var crew := _game.gs.c.crew.map(func(o: BOperativeState) -> String: return o.cs)
	_lose_all()
	assert_eq(_game.gs.c.end_kind, "cell")
	assert_eq(EndCampaign.lost(_game.gs).size(), crew.size())
	assert_eq(EndCampaign.lost(_game.gs).back()["name"], _game.gs.c.lost_ops[-1])
	assert_not_null(_game.ending.stage, "the run is told first")
	assert_true(_game.ending.stage.place is EndCore, "where they fell: at the head of the Core")
	assert_null(_game.last.showing())
	_game.ending.stage.verb.pressed.emit()
	assert_null(_game.ending.stage)
	assert_not_null(_game.last.lights, "then who is gone")
	var end := await _file()
	assert_eq(end.file.end, HqCaseFile.End.LOST)
	assert_eq(end.city.home_light, 0.0, "our last window went out before")
	assert_eq(end.city.ending, TitleCity.Ending.LOST)


## The raid that waits comes, and nobody lays anything in its way.
func _let_them_come() -> BCityPage:
	_game.gs = FallenStand.campaign()
	_game.refresh()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.view is BCityPage and (_game.view as BCityPage).sign_of(&"raid") != null, LONG), "it waits")
	var page := _game.view as BCityPage
	page.play_raid()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return page.raid.trip != null and page.raid.trip.coming != null, LONGER), "it is announced")
	page.raid.trip.coming.to_the_posts.emit()
	return page


func test_our_hq_falls_in_a_raid_then_their_file() -> void:
	var page := await _let_them_come()
	var stood: Array[Node] = []
	page.round.hq_fell.connect(func(_r: RaidOverRecord) -> void: (func() -> void: assert_false(_game._ground.visible, "nothing lies over the World")).call_deferred())
	var over := func() -> bool:
		if is_instance_valid(page) and _game.gs.c.screen != BCampaignState.SCREEN_END:
			FallenStand.watch(page)
		if is_instance_valid(page) and page.raid.trip.board != null:
			page.raid.trip.board.finish()
			if stood.is_empty():
				stood.append(page.raid.trip.board)
		return _game.view is BEndPage
	assert_true(await BoundedWait.until(get_tree(), over, LONGER), "the campaign is over")
	assert_eq(_game.gs.c.end_kind, "hq")
	var end := await _file()
	assert_eq(end.file.end, HqCaseFile.End.LOST)
	assert_eq(end.told.closed_by, EndCampaign.CLOSED_BY[EndCampaign.At.HQ_FELL])
	assert_eq(end.told.home_now, 0)
	assert_eq(end.city.ending, TitleCity.Ending.LOST)
	assert_true(end._was_over, "its light went out on the way up")
	assert_null(World.of_session().raid)
	await wait_process_frames(2)
	assert_false(is_instance_valid(stood[0]), "the board is gone")


func test_the_last_one_lost_in_a_raid_then_who_is_gone_and_their_file() -> void:
	_game.gs = FallenStand.campaign()
	_game.refresh()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.view is BCityPage, LONG))
	var c := _game.gs.c
	for o: BOperativeState in c.crew.duplicate():  # as `RaidBCampaign.take` leaves it
		RaidBCampaign.in_the_city()._lose(_game.gs, o.cs)
	_game.gs.crew_book.sweep(_game.gs)
	c.result = "lost"
	c.end_kind = "cell"
	c.screen = BCampaignState.SCREEN_END
	(_game.view as BCityPage).raid_done.emit()
	assert_not_null(_game.last.lights, "from the map, not at once to the file")
	assert_eq(_game.last.lights.row.get_child_count(), c.lost_ops.size())
	assert_null(_game.view)
	var end := await _file()
	assert_eq(end.told.closed_by, EndCampaign.CLOSED_BY[EndCampaign.At.NOBODY_LEFT])
	assert_eq(end.city.home_light, 0.0)


func test_an_ended_campaign_that_is_loaded_shows_its_file_at_once() -> void:
	await _last_fight()
	var gs := _game.gs
	gs.move(BJumpDriver.DEV_WIN)
	gs.move(BJumpDriver.MOVE_CONTINUE)
	_game.show_title()
	_game.gs = gs
	_game.refresh()
	assert_null(_game.last.showing())
	assert_true(_game.view is BEndPage)


func test_the_title_takes_the_end_away_with_it() -> void:
	await _last_fight()
	_game.apply_intent(BJumpDriver.DEV_WIN)
	_game.apply_intent(BJumpDriver.MOVE_CONTINUE)
	assert_not_null(_game.last.won)
	_game.show_title()
	assert_null(_game.last.showing())
	assert_true(_game.view is BTitleView)


func test_a_new_campaign_over_a_running_one_puts_our_lights_out_first() -> void:
	_game.gs = BJumpDriver.reach(BJumpDriver.HQ_READY)
	_game.refresh()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.view is BCityPage and World.of_session().shown() != null, LONG), "the city stands")
	var before := _game.gs
	var living: int = before.c.crew.size()
	assert_eq(EndCampaign.living(before).size(), living)
	var seats := (_game.view as BCityPage).round.view.hand.seats()
	assert_eq(seats.size(), living, "all of them lie in the hand")
	(WorldPanels.first_of(&"restart_campaign") as Callable).call()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() != null, LONG))
	assert_eq((RunBridge.under_way()._stopped["people"] as Array).size(), living, "everybody who is left goes")
	assert_eq(RunBridge.under_way()._stopped["hand"], seats, "from where they lay")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, LONG), "and it goes on by itself")
	assert_ne(_game.gs, before)
	assert_eq(_game.gs.c.seed, before.c.seed)
	assert_ne(_game.gs.c.screen, BCampaignState.SCREEN_END, "no file for it: another campaign begins")
