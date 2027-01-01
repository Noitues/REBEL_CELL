extends GutTest
## The city's map late in a campaign: what it says of ground that was lost, of places nobody reaches, of a place just won while a raid is due, of the last
## raid and of what the crew will have in it. The campaign is set up here; who reaches what, and every raid, are the rules' own.

const SAVE := "user://test_city_later.json"
const OURS: Array[String] = ["A1", "B1", "D1", "C1", "D2", "C2"]
const LOST: Array[String] = ["E1", "B2"]
const POSTS: Array[String] = ["A1", "D1", "C1", "HQ"]
const PATIENCE := 90.0

var _game: BGame


func before_each() -> void:
	BCityPage.forced = true
	_game = BGame.new()
	_game.autosave = false
	_game.session_log_on = false
	_game.save_path = SAVE
	add_child_autofree(_game)
	_game.size = Vector2(1280, 720)


func after_each() -> void:
	BCityPage.forced = false


func after_all() -> void:
	World.of_session().free()  # it stands on the meshes that go
	CityMeshes.of_session().close()


func _open(ours: Array[String] = OURS, lost: Array[String] = LOST, posts: Array[String] = POSTS, heat: int = 70) -> void:
	var g := BCampaignSession.new_campaign(2, null, null, BCitySource.maker())
	_game.gs = g
	g.guided_first = false
	for i in g.pick_n():
		g.move("op:%s" % g.c.cand[0].cls)
	g.move("start")
	for cls: String in g.cr.op_classes:
		if g.c.crew.size() < posts.size() and not g.c.ops.has(cls):
			g.add_op(cls, g.roll_set(PackedStringArray([cls]))[0])
	g.streets_started = ours.size()
	for id in ours + lost:
		g.claim_site(g.c.site(id), StreetState.new())
	for id in lost:
		g.raid._take(g.c.site(id), false)
	for i in posts.size():
		g.c.stn_at[g.c.crew[i].id] = posts[i]
	g.c.heat = heat
	for l in g.cr.heat_mark_levers:
		if g.K.lv(l) <= heat:
			g.c.fired.append(g.K.lv(l))
	g.c.credits = 300
	g.c.raid_b = RaidBStand.new()
	g.c.raid_b.raids = g.c.fired.size()
	_gains()
	_game.refresh()


func _gains() -> void:
	while not RaidBGains.offer(_game.gs).is_empty():
		_game.gs.move(RaidBGains.move_of("", ""))


func _call_raid(heat: int) -> void:
	_game.gs.heat_add(heat - _game.gs.c.heat)
	_game.gs.maybe_raid()
	_gains()
	_game.refresh()
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return _page().raid != null and _page().raid.trip != null, PATIENCE), "their streets are found")
	_view()._process(0.0)


func _page() -> BCityPage:
	return _game.view as BCityPage


func _view() -> CityView:
	return _page().round.view


func _at(id: String) -> int:
	return CityCampaign.place_of(id).x


func _point(at: Vector2, press: bool = false) -> void:
	var e: InputEventMouse = InputEventMouseButton.new() if press else InputEventMouseMotion.new()
	if press:
		(e as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
		(e as InputEventMouseButton).pressed = true
	e.position = at
	_view()._gui_input(e)
	_view()._process(0.0)


func _drawn(key: String) -> bool:
	return _view()._pencil._used.has(key)


func test_only_what_is_lost_for_now_is_crossed_out() -> void:
	_open()
	var view := _view()
	view._process(0.0)
	assert_true(view.model.was_ours(_at("E1")), "it can be won back")
	assert_false(_drawn("gone%d" % _at("E1")), "so it is an open place like any other")
	assert_true(_at("E1") in view.model.places())
	assert_false(view.model.was_ours(_at("B2")), "nobody gets there from where they stand")
	assert_true(_drawn("gone%d" % _at("B2")))


func test_an_open_place_nobody_reaches_says_from_where_and_starts_no_run() -> void:
	_open()
	var view := _view()
	var model := view.model
	var all := model.out_of_reach()
	assert_gt(all.size(), 2)
	for id in all:
		var via := int(model.beyond[id]["via"])
		assert_eq(model.far[id], "FROM %s" % _page().facts.name_of(via))
		assert_true(via in model.ours or via in model.gone)
		if via in model.gone:
			assert_eq(id, _at("B3"), "the only one with no place of ours beside it: the lost one beside it comes first")
		if id in model.ours or view.hand.photo_at(view.marks.spot(id)) >= 0:
			continue
		_point(view.marks.spot(id))
		assert_eq(view.marks.hot_far, id)
		assert_eq(_drawn("from"), true, "a line from there to %s" % model.sites[id]["name"])
		var way := view.marks.far_way()
		for c in view.marks.coins():
			if c != view.marks.spot(id) and c != view.marks.spot(via):
				for p in way:
					assert_gt(p.distance_to(c), view.look.coin, "over no coin")
		_point(view.marks.spot(id), true)
		assert_eq(view.choice.site, CityViewModel.NOWHERE, "no run")
		assert_eq(view.marks.hot_far, id, "and it still says why")
	assert_eq(model.beyond[_at("D3")], {"tier": 3, "via": _at("D2")})
	_point(Vector2(640, 90))
	assert_false(_drawn("from"))


func test_no_place_lies_under_the_photos_or_the_raids_verb() -> void:
	_open()
	_clear_of_the_photos()
	await _call_raid(78)
	_clear_of_the_photos()
	_page().sign_of(&"raid").pressed.emit()
	var verb := _page().raid.trip.coming.hand.verb
	assert_true(verb.visible)
	for id in _view().model.ours + _view().model.gone:
		assert_false(verb.get_global_rect().has_point(_view().marks.px(id)), _view().model.sites[id]["name"])
	assert_false(verb.get_global_rect().intersects(_view().marks.name_under(int(_view().model.raid["to"]))))


func _clear_of_the_photos() -> void:
	var view := _view()
	view._process(0.0)
	for id in view.model.in_sight():
		var at := view.marks.px(id)
		assert_true(Rect2(Vector2.ZERO, view.size).has_point(at))
		for p in view.hand.photos:
			assert_false(p.area().grow(view.look.coin_ours).has_point(at), "%s under a photo" % view.model.sites[id]["name"])


func test_the_question_hangs_at_the_place_just_won_with_its_name_and_the_raid_waits_for_the_answer() -> void:
	_open()
	var g := _game.gs
	g.c.adv = {"op": g.c.crew[1].id, "site": "D3"}
	g.claim_site(g.c.site("D3"), StreetState.new())
	g.heat_add(12)
	_gains()
	_game.refresh()
	var page := _page()
	var marks := _view().marks
	_view()._process(0.0)
	page._process(0.0)
	assert_eq(marks.asked, _at("D3"))
	assert_false(_view().model.raid.is_empty(), "a raid is due")
	assert_eq(marks.hit, CityViewModel.NOWHERE, "but no ring before the answer")
	assert_false(_drawn("hit"))
	var name_at := marks.name_under(_at("D3"))
	var all: Array[Rect2] = [page._says.get_rect(), page.sign_of(&"move_in").get_rect(), page.sign_of(&"back").get_rect()]
	for r in all:
		assert_false(r.intersects(name_at), "its name is free")
		for c in marks.coins():
			assert_false(r.has_point(c), "and every sign")
		assert_lt(r.get_center().distance_to(marks.px(_at("D3"))), 300.0, "beside the place")
	page.sign_of(&"back").pressed.emit()
	_view()._process(0.0)
	assert_eq(_page().round.view.marks.asked, CityViewModel.NOWHERE)
	assert_eq(marks.hit, int(_view().model.raid["to"]), "now they are seen to come")


func test_the_last_raid_rings_and_names_all_it_wants_by_ways_of_their_own() -> void:
	_open(OURS, LOST, POSTS, 96)
	await _call_raid(100)
	var view := _view()
	var wants := CityViewModel.wanted(view.model.raid)
	assert_eq(wants.size(), 3)
	assert_eq(int(wants[-1]["to"]), CityViewModel.HOME, "our HQ last")
	assert_eq(view.marks.wanted(), wants.map(func(r: Dictionary) -> int: return int(r["to"])))
	assert_true(_drawn("hit") and _drawn("hit_0") and _drawn("hit_1"))
	var home := view.stage.at(CityViewModel.HOME)
	var start: Vector2 = wants[0]["way"][0]
	for k in 3:
		for p: Vector2 in wants[k]["way"]:
			assert_true(k == 2 or p.distance_to(home) > view.look.ways_clear * 0.5, "none over our HQ but its own")
			for j in k:
				for q: Vector2 in wants[j]["way"]:
					assert_true(p.distance_to(q) > 60.0 or p.distance_to(start) < view.look.ways_clear * 1.5, "apart")
	var trip := _page().raid.trip
	var paper := trip._paper(trip.live.model)
	var says := paper.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(says.has("RAID ORDER"))
	for r in wants:
		var name_ := "HQ" if int(r["to"]) == CityViewModel.HOME else String(view.model.sites[int(r["to"])]["name"])
		assert_true(says.has(name_), name_)
	paper.free()
	_page().sign_of(&"raid").pressed.emit()
	var pencil := trip.coming.hand._pencil
	assert_false(pencil._used.has("come_0"), "no broad arrow")
	assert_true(pencil._used.has("thin0_0") and pencil._used.has("thin0_1") and pencil._used.has("thin0_2"))


func test_the_pile_says_what_the_board_will_give() -> void:
	_open()
	_game.gs.c.raid_b.bag_blocks = 1
	await _call_raid(78)
	var pile := _page()._pieces
	_page().sign_of(&"pieces").pressed.emit()
	_view()._buy(1)
	assert_eq(RaidBBag.count(_game.gs, "JAM"), 1)
	assert_gt(pile.card_of(RaidBShop.ROADBLOCK)._count, 1, "more than what was bought")
	_same_as_the_board()


func test_and_before_the_last_raid() -> void:
	_open(OURS, LOST, POSTS, 96)
	await _call_raid(100)
	var jam := _page()._pieces.card_of("JAM")
	assert_eq(jam._count, 1, "the free trap of our RADIO MAST")
	assert_eq(jam.mouse_filter, Control.MOUSE_FILTER_IGNORE, "nobody can give it back")
	_same_as_the_board()


func _same_as_the_board() -> void:
	var pile := _page()._pieces
	var seen := {}
	for kind: String in pile._pile:
		seen[kind] = pile.card_of(kind)._count if pile.card_of(kind).visible else 0
	_page().sign_of(&"raid").pressed.emit()
	var first: Dictionary = _page().raid.trip.live.model.frames[0]
	for kind: String in seen:
		assert_eq(int(seen[kind]), RaidBoardHands.count(first, kind), kind)


func test_a_price_is_red_grease_pencil() -> void:
	assert_eq(CityGood.PRICE, Palette.PENCIL_THREAT)


func test_the_answers_take_the_side_that_hides_least_and_stay_there() -> void:
	var sides: Array[Vector4] = [Vector4(0, 60, 0.5, 0), Vector4(0, -60, 0.5, 1)]
	var room := Rect2(0, 0, 1000, 600)
	var at := Vector2(500, 300)
	var size_ := Vector2(200, 100)
	assert_eq(CityAnswerSpot.find(at, size_, sides, [], 10.0, [], [], room), [Vector2(400, 360), 0])
	var coins: Array[Vector2] = [Vector2(450, 400)]
	assert_eq(CityAnswerSpot.find(at, size_, sides, coins, 10.0, [], [], room), [Vector2(400, 140), 1], "a coin is there")
	assert_eq(CityAnswerSpot.find(at, size_, sides, [], 10.0, [], [], room, 1)[1], 1, "they do not jump back for nothing")
