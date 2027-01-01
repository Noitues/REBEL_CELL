extends GutTest
## The city as the map of the game (`BCityPage` in `BGame`): a place, a person, JACK IN is the rules' own move; the city tells the run that was won, asks
## where its runner stays, and hands a raid that was called to the raid's page.

const SAVE := "user://test_b_city_page.json"

var _game: BGame


func before_each() -> void:
	BCityPage.forced = true
	_game = BGame.new()
	_game.autosave = false
	_game.session_log_on = false
	_game.save_path = SAVE
	add_child_autofree(_game)
	_game.size = Vector2(1280, 720)
	_game.gs = BCampaignSession.new_campaign(2)
	_game.gs.guided_first = false
	for i in _game.gs.pick_n():
		_game.apply_intent("op:%s" % _game.gs.c.cand[0].cls)
	_game.apply_intent("start")


func after_each() -> void:
	BCityPage.forced = false
	Motion.force_live = false


func after_all() -> void:
	World.of_session().free()  # it stands on the meshes that go
	CityMeshes.of_session().close()


func _page() -> BCityPage:
	return _game.view as BCityPage


## The port's own page of `screen` is on.
func _shows(screen: String) -> bool:
	return _game.view.get_script() == BGame.view_of(screen)


func _send() -> void:
	var view := _page().round.view
	assert_true(view.pick_site(view.model.places()[0]))
	assert_true(view.send_person(view.model.at_hand()[0]))
	view.go()


## The run that is open is won as the street does it at its end.
func _win() -> void:
	var g := _game.gs
	var s := g.c.site(String(g.c.district["site"]))
	g.heat_add(g.clear_heat(s))
	g.claim_site(s, g.c.street)
	var op := g.c.street.op
	g.to_city(true)
	g.c.adv = {"op": op, "site": s["id"]}
	_game.refresh()


func _told() -> void:
	_page().round.view.end_motion()
	for i in 600:
		if _page().sign_of(&"hq") != null or _page().sign_of(&"back") != null:
			return
		await get_tree().process_frame


func test_jack_in_is_the_rules_own_move_and_the_run_comes_when_the_camera_stands() -> void:
	assert_not_null(_page(), "the campaign opens on the city")
	assert_same(WorldPanels.place().node, _game, "the panels hear of this campaign from the game, not from the page")
	assert_same(WorldPanels.session(), _game.gs)
	var site: String = _page().facts.runs[_page().round.view.model.places()[0]]
	_send()
	assert_not_null(_game.gs.c.street, "the run is open")
	assert_eq(String(_game.gs.c.district["site"]), site)
	for i in 600:
		if _page() == null:
			break
		await get_tree().process_frame
	assert_null(_page(), "the run's own page")


func test_a_won_run_is_told_and_then_it_is_asked_where_the_runner_stays() -> void:
	_send()
	for i in 600:
		if _page() == null:
			break
		await get_tree().process_frame
	_win()
	assert_not_null(_page())
	await _told()
	var won := CityCampaign.place_of(String(_game.gs.c.adv["site"])).x
	assert_true(won in _page().round.view.model.ours)
	assert_true(_page().asking(), "the city waits for the answer")
	assert_null(_page().sign_of(&"hq"))
	assert_not_null(_page().sign_of(&"back"))
	var out := _page().facts.lost_by_moving()
	assert_gt(out.size(), 0, "who moves in starts from there")
	_page().sign_of(&"move_in").mouse_entered.emit()
	assert_true(_page()._says.visible)
	assert_eq(_page().round.view.marks.loses, out, "their lamps are out while MOVE IN is pointed at")
	_page().sign_of(&"move_in").mouse_exited.emit()
	assert_eq(_page().round.view.marks.loses, [] as Array[int])
	_page().sign_of(&"move_in").pressed.emit()
	assert_eq(_game.gs.c.adv, {})
	assert_false(_page().asking())
	assert_eq(CityCampaign.post_of(_game.gs.c.station_of(_game.gs.c.crew[0].id)), won)
	assert_not_null(_page().sign_of(&"hq"))
	var model := _page().round.view.model
	for place in out:
		assert_false(place in model.places())
		assert_eq(model.far[place], "FROM HQ", "from there it is reached")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(_page().round.view.hand.pins[0].visible, "pinned at their post")
	var hand := _page().round.view.hand
	assert_ne(hand.photos[0].post, "", "with its sign on their photo")
	hand.model.crew[0]["lost"] = true
	hand.arrange()
	assert_false(hand.pins[0].visible, "who is down has no post")
	assert_eq(hand.photos[0].post, "")
	hand.model.crew[0]["lost"] = false
	hand.arrange()
	assert_gt(_page().round.view.model.places().size(), 0)
	assert_eq(_page().round.view.model.at_hand().size(), 1, "who moved in can be sent from there")
	assert_true(_page().round.view.hand.photos.size() > 0)
	_send()
	assert_not_null(_game.gs.c.street, "the next run")


## HQ and MARKET are stickers over the hand; the table of notebooks has the keys while it is open. The HQ tab and its key lead to the same table.
func test_hq_and_market_are_doors_of_the_city() -> void:
	var view := _page().round.view
	assert_eq(view.hand.tab_at(view.hand._tab(1).get_center()), -1)
	for door: StringName in [&"hq", &"market"]:
		_page().sign_of(door).pressed.emit()
		assert_not_null(_game.overlay, "HQ, the table of notebooks")
		assert_false(view.choice.market, "the hand stays the people")
		assert_false(view.is_processing_unhandled_key_input())
		_game._close_overlay()
		assert_true(view.is_processing_unhandled_key_input())
	WorldPanels.layer().toggle(&"hq")
	assert_false(WorldPanels.layer().standing(), "not the ARCHIVE")
	assert_not_null(_game.overlay)
	WorldPanels.layer().toggle(&"hq")
	assert_null(_game.overlay, "the same key closes it")


## PAUSE, HQ and CREW wait until the city has told what the run brought.
func test_the_tabs_wait_for_the_news() -> void:
	_send()
	await wait_until(func() -> bool: return not _game.view is BCityPage, 10.0)
	assert_eq(WorldPanels.place().node, _game)
	Motion.force_live = true
	_win()
	assert_true(_page()._telling)
	assert_null(WorldPanels.place())
	Motion.force_live = false
	await _told()
	_page().sign_of(&"back").pressed.emit()
	await get_tree().process_frame
	assert_false(_page()._telling)
	assert_eq(WorldPanels.place().node, _game)


func test_nothing_leads_from_the_city_to_the_old_map() -> void:
	assert_null(_page().sign_of(&"network"))
	for word in _page().find_children("*", "RaidSticker", true, false):
		assert_ne((word as RaidSticker).text, "NETWORK")


func test_the_news_of_a_raid_draw_no_way_before_the_rules_have_found_one() -> void:
	_send()
	await wait_until(func() -> bool: return not _game.view is BCityPage, 10.0)
	_game.gs.c.heat = _game.gs.K.lv(_game.gs.cr.heat_mark_levers[0]) - 1
	Motion.force_live = true
	_win()
	var turn := _page().round.view.case
	assert_not_null(turn, "the city tells the run")
	assert_ne(int(turn.after.raid.get("to", CityViewModel.NOWHERE)), CityViewModel.NOWHERE, "and the raid it brings")
	assert_eq(turn.after.raid["way"], PackedVector2Array(), "but not how they come")


func test_a_raid_that_was_called_is_played_from_the_city_and_back() -> void:
	_game.gs.heat_add(_game.gs.K.lv(_game.gs.cr.heat_mark_levers[0]))
	_game.gs.maybe_raid()
	_game.refresh()
	assert_not_null(_page(), "the city, not the raid's page")
	assert_eq(_page().round.view.model.places(), [] as Array[int])
	assert_false(_page().round.view.model.raid.is_empty())
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _page().raid.trip != null, 60.0), "its streets are found")
	var way: PackedVector2Array = _page().round.view.model.raid["way"]
	assert_gt(way.size(), 2, "the map shows the way they really take")
	var page := _page()
	assert_true(WorldPanels.place().hq.is_valid(), "HQ is the table before it")
	page.sign_of(&"raid").pressed.emit()
	assert_true(page.holds(), "the raid has the city")
	assert_false(WorldPanels.place().hq.is_valid(), "no table and no MARKET over a raid")
	page.round.view.waiting_pressed.emit(CityViewModel.HOME)
	page.round.view.market_pressed.emit()
	assert_null(_game.overlay, "not from the map either")
	assert_null(page.sign_of(&"raid"), "and nothing else can be pressed")
	var raid := page.raid
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return raid.trip != null and raid.trip.coming != null, 60.0), "it is announced")
	assert_eq(page.round.view.model.raid["way"], way, "the same one as before DEFEND")
	assert_true(page.raid.trip.coming.hand.said, "the city has said it: its line goes solid, no other is drawn")
	assert_eq(page.raid.trip.coming.hand._lines[0].at(0.0), RaidLine.even(way), "and lies in the streets from the start")
	raid.trip.coming.to_the_posts.emit()
	var home := [false]
	page.raid_done.connect(func() -> void: home[0] = true)
	var over := func() -> bool:
		if home[0] or page.raid == null or page.raid.trip == null:
			return home[0]
		var trip := page.raid.trip
		var now := trip.live
		if not now.is_busy() and not now.is_running() and now.after.is_ready():
			now.play({"do": "step"} if now.raid.state.phase == RaidBState.Phase.DONE else RaidLivePlayer.next(now))
		if is_instance_valid(trip.board):
			trip.board.finish()
		return home[0]
	assert_true(await BoundedWait.until(get_tree(), over, 120.0), "the city is the player's again")
	assert_false(page.holds())
	assert_eq(_game.gs.c.screen, BCampaignState.SCREEN_MAP, "and the raid is over for the rules")
	assert_true(WorldPanels.place().hq.is_valid(), "the table is there again")
	assert_not_null(_game.gs.c.raid_b, "what still stands in the streets is kept")
	assert_eq(page.facts.model.raid, {}, "none waits")
	assert_not_null(page.sign_of(&"hq"))


func test_no_level_sign_stays_over_a_raid() -> void:
	_game.gs.heat_add(_game.gs.K.lv(_game.gs.cr.heat_mark_levers[0]))
	_game.gs.maybe_raid()
	_game.refresh()
	var look := _page().round.view.look
	assert_almost_eq(_page().sign_of(&"raid").get_rect().end, look.raid_at, Vector2.ONE, "clear of where they start")
	assert_true(_page().round.view.signs.visible)
	await wait_until(func() -> bool: return _page().raid != null and _page().raid.waits != null, 20.0)
	_page().play_raid()
	assert_false(_page().round.view.signs.visible)


func test_a_repair_is_bought_by_the_rules() -> void:
	_game.gs.c.hq_hp -= 5
	_game.gs.c.credits = 500
	_game.refresh()
	var hp := _game.gs.c.hq_hp
	assert_true(_game.apply_intent("ws:repair")["ok"])
	assert_gt(_game.gs.c.hq_hp, hp)
	assert_eq(_page().round.view.model.money, _game.gs.c.credits)


func test_the_question_comes_with_the_photo_and_an_answer_ends_the_news() -> void:
	_send()
	for i in 600:
		if _page() == null:
			break
		await get_tree().process_frame
	Motion.force_live = true
	_win()
	var view := _page().round.view
	assert_null(_page().sign_of(&"move_in"), "still on the way up")
	view.clock = view.way_seconds() + 0.01
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(_page()._telling, "the city has more to tell")
	assert_not_null(_page().sign_of(&"move_in"))
	_page().sign_of(&"back").pressed.emit()
	Motion.force_live = false
	assert_eq(_game.gs.c.adv, {})
	assert_false(_page()._telling)
	assert_false(_page().asking())


func test_the_run_at_their_hq_goes_to_the_core_and_on_to_its_first_rooms() -> void:
	RunWorld.forced = true
	var g := _game.gs
	g.deal_power_hack(true)  # all three of them have a hack: their HQ opens
	for s in g.c.sites:
		if int(s["tier"]) < 3 or String(s["id"]) in ["A3", "B3", "D3"]:
			g.claim_site(s, StreetState.new())
	g.c.stn_at[g.c.crew[0].id] = "A3"
	g.c.screen = BCampaignState.SCREEN_MAP
	_game.refresh()
	var facts := _page().facts.their_hq(g.c.crew[0].id)
	assert_eq(facts.burning(), [false, false, true, false, true] as Array[bool], "A3, B3 and D3 are ours")
	var view := _page().round.view
	assert_true(view.pick_site(CityViewModel.THEIRS))
	assert_true(view.send_person(0))
	view.go()
	assert_true(_page().holds(), "the page keeps the screen on the way")
	await wait_until(func() -> bool: return _game.stage.run != null, 10.0)
	assert_true(_game.stage.run.at_their_hq)
	assert_false(_game.view is BCityPage)
	var run := RunOnStreet.of(g)
	var there := RunBridge.stand_of(RunWorld.route(run, _game.size), run, _game.size)
	assert_true(World.of_session().shown().same_as(there), "no jump from the way to the street's page")
	RunWorld.forced = false
	_game.stage.leave()


func test_a_new_campaign_says_once_that_somebody_is_put_on_a_place() -> void:
	var hand := _page().round.view.hand
	assert_true(hand.hinting())
	_send()
	assert_false(hand.hinting(), "somebody is on their way")
	await wait_until(func() -> bool: return not _game.view is BCityPage, 10.0)
	_win()
	await wait_until(func() -> bool: return _page() != null and _page().asking(), 10.0)
	_page().sign_of(&"back").pressed.emit()
	assert_false(_page().round.view.hand.hinting(), "and it is known from then on")


func test_pieces_for_the_raid_are_bought_from_the_hand_and_given_back_from_the_pile() -> void:
	var g := _game.gs
	g.c.credits = 100
	g.heat_add(g.K.lv(g.cr.heat_mark_levers[0]))
	g.maybe_raid()
	_game.refresh()
	var view := _page().round.view
	var pile := _page()._pieces
	assert_false(view.choice.market, "first the people")
	_page().sign_of(&"pieces").pressed.emit()
	assert_true(view.choice.market)
	assert_eq(view.model.goods.size(), 1 + RaidBData.TRAPS.size())
	view.hand.hot = 0
	pile._explain()
	assert_eq([pile.tip.title, pile.tip.visible], ["ROADBLOCK", true], "what it does is told before it is paid for")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return not _page().raid.trap_words().is_empty(), 60.0), "their streets are found")
	view.hand.hot = 1
	pile._explain()
	assert_eq(pile.tip._words, _page().raid.trap_words()["JAM"], "in the raid's own words")
	view.hand.hot = -1
	pile._explain()
	assert_false(pile.tip.visible)
	var cost := RaidBBag.price(g, RaidBShop.ROADBLOCK)
	view._buy(0)
	assert_eq(RaidBBag.count(g, RaidBShop.ROADBLOCK), 1)
	assert_eq(g.c.credits, 100 - cost)
	assert_true(view.choice.market, "the hand stays open")
	assert_true(pile.card_of(RaidBShop.ROADBLOCK).visible)
	var held := pile.card_of(RaidBShop.ROADBLOCK)._count
	assert_eq(held, int(_page().raid.hand()[RaidBShop.ROADBLOCK]), "all the raid will have, with the one just bought")
	g.c.credits = 0
	_game.refresh()
	view._buy(1)
	assert_eq(RaidBBag.count(g, "JAM"), 0, "grey: not enough credits")
	var says := pile.lines()
	assert_eq(says[-1], "NOT ENOUGH CREDITS")
	for i in says.size():
		var at := pile.get_global_transform() * (pile.lines_at(says.size()) + Vector2(0.0, i * RaidPieces.LINE))
		var line := Rect2(at - Vector2(0.0, view.look.text_name), Vector2(Palette.display().get_string_size(says[i], HORIZONTAL_ALIGNMENT_LEFT, -1, view.look.text_name).x, view.look.text_name))
		for good in view.hand.goods:
			assert_false(line.intersects(good.get_global_rect()), says[i])
		for sign_name: StringName in [&"pieces", &"defend"]:
			if _page().sign_of(sign_name) != null:
				assert_false(line.intersects(_page().sign_of(sign_name).get_global_rect()), says[i])
	pile.card_of(RaidBShop.ROADBLOCK).pressed.emit()
	assert_eq(g.c.credits, cost)
	assert_eq(pile.card_of(RaidBShop.ROADBLOCK)._count, held - 1)
	assert_eq(pile.card_of(RaidBShop.ROADBLOCK).mouse_filter, Control.MOUSE_FILTER_IGNORE, "the crew's own cannot be given back")
	_page().sign_of(&"pieces").pressed.emit()
	assert_false(view.choice.market)


## What waits to be chosen has a sign over the photos: it goes while the sheet of the raid upgrades lies there, and is back after it.
func test_no_sign_of_the_city_lies_over_the_sheet_of_the_raid_upgrades() -> void:
	_game.gs.old_raid_out = true  # upgrades are won only there
	_game.gs.streets_started = 1
	RaidBGains.won_site(_game.gs, 3)
	var page := _page()
	page._deal()
	await wait_process_frames(3)
	assert_not_null(page.gains, "the sheet is there")
	assert_false(page.round.view.signs.visible)
	while page.gains != null and RaidGainSheet.due(_game.gs):
		var owed := _game.gs.c.raid_wins.owed
		page.gains.none.pressed.emit()
		await wait_process_frames(2)
		if _game.gs.c.raid_wins.owed == owed:
			break
	assert_null(page.gains)
	assert_true(page.round.view.signs.visible)
