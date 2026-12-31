extends GutTest
## A run's end in the campaign as it is played (`BRunEnd`): won, lost, caught by the safety net, nobody left. The picture comes over the room the run ended in,
## the rules go on only when the player does, and the city takes photo and Heat line over and tells what the run changed. Headless: the end states.

const GAME := preload("res://scenes/b/b_game.tscn")
const MOVES := 400

var _game: BGame
var _driver: BJumpDriver


func before_each() -> void:
	RunWorld.forced = true
	BCityPage.forced = true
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
	BCityPage.forced = false
	AudioDirector.muted = false
	World.of_session().drop_street()


func after_all() -> void:
	World.of_session().get_parent().free()  # it must not stay open without its meshes: the next script gets a new one
	CityMeshes.of_session().close()


func _step() -> void:
	_game.apply_intent(_driver.next_move(BJumpDriver.NETRUN_BOSS))
	if _game.stage.view != null and not _game.stage.view.rig.is_prepared():
		assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.stage.view.rig.is_prepared(), 20.0), "the street stands")


func _play_until(done: Callable, what: String) -> void:
	for i in MOVES:
		if done.call():
			return
		await _step()
	fail_test("never came to " + what)


## In the first fight; its runner loses it, with or without a net.
func _lose(net: bool, last: bool = false) -> int:
	await _play_until(func() -> bool: return _game.gs.c.screen == BCampaignState.SCREEN_FIGHT, "a fight")
	var g := _game.gs
	var op := g.c.op(g.c.street.op)
	if last:
		g.c.crew.assign([op])
	else:
		_second(g)
	g.c.safety_net = net
	_game.apply_intent(BJumpDriver.DEV_LOSE)
	for i in MOVES:
		if g.c.screen != BCampaignState.SCREEN_FIGHT:
			break
		assert_null(_game.ending.stage, "the player reads the lost fight on its own page")
		_game.apply_intent(BJumpDriver.MOVE_CONTINUE)
	_at_rest()
	return op.id


## Somebody is left when the first is lost.
func _second(g: BCampaignSession) -> void:
	if g.c.crew.size() < 2:
		g.add_op(g.c.crew[0].cls, g.c.crew[0].copy())
		g.c.crew.back().cs = "OTHER"


## It is told, and the player has not gone on.
func _at_rest() -> void:
	var stage := _game.ending.stage
	assert_not_null(stage, "the end is in the picture")
	assert_false(stage.waiting(), "nothing is asked twice")
	assert_true(stage.verb.visible)
	assert_false(_game.hud.visible)
	assert_same(WorldPanels.place().node, _game, "PAUSE, HQ and CREW are the game's, over the end too")
	assert_same(WorldPanels.session(), _game.gs, "and tell of this campaign")


## The testers' list has the one way on that is in the picture, and none of the rules' moves under it.
func _goes_on_as_a_tester() -> void:
	var list := MovesB.list(_game)
	var moves: Array = list.get("moves", [])
	assert_eq(moves.map(func(m: Dictionary) -> String: return m["id"]), ["to_the_city"])
	assert_eq(String((moves[0]["run"] as Callable).call({})), "")


## The city has the screen and has told all.
func _city() -> BCityPage:
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.view is BCityPage and _game.view.facts != null and not _game.view._telling, 20.0), "the city")
	assert_null(_game.ending.stage, "it took the picture over")
	assert_null(World.of_session().street, "the street is gone")
	return _game.view as BCityPage


func test_a_lost_fight_stands_then_falls_and_the_city_tells_it() -> void:
	var who := await _lose(false)
	var stage := _game.ending.stage
	assert_eq(stage.edge, RunEndStage.DOWN)
	assert_null(_game.view, "the fight is gone")
	assert_null(_game.stage.lock, "with its lock")
	assert_null(_game.stage.losing)
	assert_eq(stage.photo.crossed, 1.0)
	assert_eq(_game.gs.c.screen, BCampaignState.SCREEN_REWARD, "the rules wait")
	_goes_on_as_a_tester()
	var city := await _city()
	assert_false(who in city.facts.people, "who is DOWN is not at hand")


func test_the_net_brings_the_runner_home_and_nothing_is_won() -> void:
	var who := await _lose(true)
	var stage := _game.ending.stage
	assert_eq(stage.edge, RunEndStage.NET)
	var site := _game.stage.run.site
	assert_eq(stage.photo.crossed, 0.0)
	assert_true(stage.caught.visible, "the net is spent, and it says so")
	_goes_on_as_a_tester()
	var city := await _city()
	assert_true(who in city.facts.people, "home alive")
	assert_ne(String(_game.gs.c.site(site)["state"]), "claimed")
	assert_false(CityCampaign.place_of(site).x in city.facts.model.ours)


func test_nobody_left_goes_on_to_the_campaigns_end() -> void:
	await _lose(false, true)
	assert_eq(_game.gs.c.screen, BCampaignState.SCREEN_END)
	var stage := _game.ending.stage
	assert_eq(stage.edge, RunEndStage.DOWN)
	stage.verb.pressed.emit()
	await get_tree().process_frame
	assert_null(_game.ending.stage)
	assert_not_null(_game.view, "the campaign's own last page")
	assert_null(World.of_session().street)


func _offer_that_can_be_taken(page: BNetrunRewardView) -> int:
	for i in 9:
		var take := page.find_child("Move_nr_take_%d" % i, true, false) as BaseButton
		if take != null and not take.disabled:
			return i
	return -1


func test_a_won_run_is_taken_then_paid_then_told() -> void:
	var site := [""]
	await _play_until(func() -> bool:
		if _game.stage.run != null:
			site[0] = _game.stage.run.site
		return _game.ending.stage != null, "a won run")
	var stage := _game.ending.stage
	assert_eq(stage.edge, RunEndStage.TAKEN)
	if _game.gs.c.screen == BCampaignState.SCREEN_NRWARD:
		assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _game.view is BNetrunRewardView, 10.0), "its reward lies over it")
		assert_same(_game.ending.stage, stage)
		assert_false(stage.verb.visible, "the page's own way goes on")
		assert_lt(_game.ending.get_index(), _game._body.get_index())
		assert_not_null(World.of_session().street, "the street is still there")
		var page := _game.view as BNetrunRewardView
		assert_eq(MovesB.list(_game)["screen"], "netrun_complete", "a tester is offered the report's moves")
		assert_false((page.get_node("Dim") as Control).visible, "the street is behind it, not a picture of its own")
		assert_null(page.get_node_or_null("Backdrop"))
		assert_gt(stage.photo.position.x, stage.size.x - 1.0, "the photo has made room")
		assert_eq(_game.hud.heat_gauge.heat, stage.heat_before(), "the bar waits for the city to count")
		assert_gt(_game.gs.c.heat, stage.heat_before(), "the run made us hotter")
		var free := _offer_that_can_be_taken(page)
		assert_gte(free, 0, "something can be taken")
		var piece := page.piece_of(free)
		var left: WeakRef = weakref(piece)
		Motion.force_live = true
		page.intent.emit("nr:take:%d" % free)
		assert_ne(_game.view, page, "the papers are on their way out")
		await get_tree().process_frame
		assert_false(page.is_ancestor_of(piece), "what was taken does not go down with the papers")
		assert_true(await BoundedWait.until(get_tree(), func() -> bool: return left.get_ref() == null, 10.0), "it went behind the photo")
		Motion.force_live = false
	else:
		stage.verb.pressed.emit()
	var city := await _city()
	assert_true(CityCampaign.place_of(site[0]).x in city.facts.model.ours)
	assert_eq(_game.ending.find_children("*", "BNetrunRewardView", true, false).size(), 0, "nothing of the papers is left")
	assert_eq(_game.hud.modulate.a, 1.0, "the bar is whole again for the next page")


## Found by the mouse that plays: the picture of the run's end outlived the way home to the title, and the campaign that came back got it once more,
## without its street: a script error in every frame on the loot page.
func test_nothing_of_a_run_s_end_outlives_the_way_to_the_title() -> void:
	await _play_until(func() -> bool: return _game.ending.stage != null, "a won run")
	var held := BCampaignSave.to_text(BCampaignSave.save(_game.gs))
	_game.show_title()
	assert_null(_game.ending.stage, "left while the end had the screen")
	for on_the_page: bool in [false, true]:
		_game.gs = BCampaignSave.load_save(BCampaignSave.from_text(held))
		_game.refresh()
		assert_null(_game.ending.stage, "the campaign that comes back has no old picture")
		assert_true(_game.view is BNetrunRewardView, "its own page is there")
		assert_true(_game.view.is_visible_in_tree())
		if on_the_page:
			_game.apply_intent("nr:skip")
			assert_ne(_game.gs.c.screen, BCampaignState.SCREEN_NRWARD, "and it goes on")
		else:
			_game.show_title()
