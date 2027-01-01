extends GutTest
## The city view, tier fast: one flow test for each edge of docs/storyboards/transitions (B1, B2, G5) on the lab's campaign. Headless all
## motion is at its end at once; the one test of motion turns it on.

const SCREEN := Vector2(1280, 720)
const GARAGE := 6

var _campaign: CityLabCampaign


func after_all() -> void:
	World.of_session().free()  # it stands on the meshes that go
	CityMeshes.of_session().close()


func after_each() -> void:
	Motion.force_live = false


func _open(heat: int = 14) -> CityView:
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	_campaign = CityLabCampaign.new()
	_campaign.heat = heat
	var view := CityView.new()
	add_child_autofree(view)
	view.size = SCREEN
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, _campaign.from, _campaign.to, _campaign.model())
	watch_signals(view)
	return view


func _mouse(view: CityView, at: Vector2, down: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	e.position = at
	view._gui_input(e)


func _click(view: CityView, at: Vector2) -> void:
	_mouse(view, at, true)
	_mouse(view, at, false)
	view._process(0.0)


func _move(view: CityView, at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	view._gui_input(e)
	view._process(0.0)


func _key(view: CityView, code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	view._unhandled_key_input(e)
	view._process(0.0)


func _card(view: CityView, slot: int) -> Vector2:
	return view.look.hand_at + Vector2(slot * view.look.hand_step, 0) + view.look.card_size * 0.5


func test_every_place_that_counts_is_on_the_free_part_of_the_screen_at_rest() -> void:
	var view := _open()
	for id in view.model.in_sight():
		assert_true(view.look.room.grow(1.0).has_point(view.marks.px(id)), "%s in the room" % view.model.sites[id]["name"])


func test_a_picked_place_shows_what_it_costs_and_the_way_back() -> void:
	var view := _open()
	var before := view.marks.px(GARAGE)
	_click(view, before)
	assert_eq(view.choice.site, GARAGE)
	assert_eq(view.line.add, 8, "Heat of a tier 2 run")
	assert_eq(view.line.of, view.model.sites[GARAGE]["kind"], "and whose it is")
	assert_eq(view.line.beat, 1.0, "it has beaten")
	assert_false(view.line.over, "22 brings no raid")
	assert_ne(view.marks.px(GARAGE), before, "the city leaned")
	assert_null(view.verb, "nobody goes yet")
	_mouse(view, Vector2(5, 300), true, MOUSE_BUTTON_RIGHT)
	view._process(0.0)
	assert_eq(view.choice.site, CityViewModel.NOWHERE)
	assert_almost_eq(view.marks.px(GARAGE), before, Vector2.ONE, "back at rest")


func test_a_run_over_a_raid_line_shows_the_raid_it_brings() -> void:
	var view := _open(22)
	var before := view.marks.px(GARAGE)
	view.pick_site(GARAGE)
	view._process(0.0)
	assert_true(view.line.over)
	assert_eq(view.marks.hit, _campaign.target, "the place they come for is named")
	assert_almost_eq(view.marks.px(GARAGE), before, Vector2.ONE, "all of it stays in sight: no lean")
	assert_gt(view._dashes.size(), 5, "their way is drawn")


func test_somebody_is_sent_by_drag_by_click_and_by_key() -> void:
	for how: String in ["drag", "click", "key"]:
		var view := _open()
		view.pick_site(GARAGE)
		view._process(0.0)
		match how:
			"drag":
				_mouse(view, _card(view, 0), true)
				_move(view, view.marks.px(GARAGE) + Vector2(40, 0))
				_mouse(view, view.marks.px(GARAGE) + Vector2(40, 0), false)
				view._process(0.0)
			"click":
				_click(view, _card(view, 0))
			"key":
				_key(view, KEY_1)
		assert_eq(view.choice.person, 2, "%s: ROOK goes, the first who is free" % how)
		assert_not_null(view.verb, "%s: JACK IN is there" % how)
		_key(view, KEY_ENTER)
		assert_signal_emit_count(view, "jack_in", 1, how)
		assert_eq((get_signal_parameters(view, "jack_in") as Array).slice(0, 2), [GARAGE, 2], how)


func test_a_photo_put_down_on_a_place_chooses_both_and_elsewhere_goes_home() -> void:
	var view := _open()
	_mouse(view, _card(view, 1), true)
	_move(view, view.marks.px(3))
	_mouse(view, view.marks.px(3), false)
	assert_eq(view.choice.person, CityViewChoice.NOBODY, "nobody is sent to our own ground")
	_mouse(view, _card(view, 1), true)
	_move(view, view.marks.px(GARAGE))
	_mouse(view, view.marks.px(GARAGE), false)
	assert_true(view.choice.ready())
	_key(view, KEY_BACKSPACE)
	assert_eq([view.choice.site, view.choice.person], [GARAGE, CityViewChoice.NOBODY], "back: first the person")


func test_who_is_locked_can_only_be_pulled_out() -> void:
	var view := _open()
	_click(view, view.hand.photos[0].area().get_center())
	assert_eq(view.pulling, 0)
	assert_eq(view.line.add, 16, "what it costs is on the Heat line")
	assert_eq(view.line.of, "", "no place costs that")
	view._pull.pressed.emit()
	assert_signal_emitted_with_parameters(view, "pulled_out", [0])
	_key(view, KEY_BACKSPACE)
	assert_eq(view.line.add, 0)


func test_what_is_bought_arrives_and_what_cannot_be_paid_is_refused() -> void:
	var view := _open()
	view.bought.connect(func(kind: String) -> void:
		_campaign.buy(kind)
		view.show_model(_campaign.model(), kind))
	_key(view, KEY_TAB)
	assert_true(view.choice.market)
	_key(view, KEY_1)
	assert_eq([view.marks.health, view.hand.money], [8, 45], "repaired and paid")
	_key(view, KEY_2)
	assert_eq(view.model.crew.size(), 5)
	assert_false(view.choice.market, "the new one is in the hand")
	_key(view, KEY_TAB)
	_key(view, KEY_1)
	assert_signal_emit_count(view, "bought", 2, "no money, no deal")


func test_a_press_never_waits_and_never_makes_the_picture_jump() -> void:
	Motion.force_live = true
	var view := _open()
	view.pick_site(GARAGE)
	view._process(0.15)
	var there := view.marks.px(CityViewModel.HOME)
	assert_true(view.moves.running())
	view.pick_site(1)
	view._process(0.0)
	assert_almost_eq(view.marks.px(CityViewModel.HOME), there, Vector2.ONE, "it goes on from where it was")
	view.send_person(2)
	assert_true(view.go(), "the way there is only seen")
	assert_false(view.moves.running(), "and at its end when the run starts")
	view.undo()
	view.undo()
	view._process(0.1)
	_click(view, Vector2(900, 300))
	assert_false(view.moves.running(), "a press on nothing ends what moves")


func test_a_panel_holds_what_moves_and_it_goes_on_afterwards() -> void:
	Motion.force_live = true
	var view := _open()
	view.pick_site(GARAGE)
	view._process(0.1)
	var there := view.marks.px(GARAGE)
	view.hold(true)
	assert_false(view.can_process(), "nothing moves under a panel")
	view.hold(false)
	assert_true(view.moves.running(), "it was not skipped")
	assert_eq(view.marks.px(GARAGE), there, "and goes on from there")
	view._process(1.0)
	assert_ne(view.marks.px(GARAGE), there)


func test_a_front_runs_from_its_place_to_the_far_edge_of_its_district() -> void:
	var view := _open()
	var at := view.stage.at(GARAGE)
	assert_gt(view.stage.reach(GARAGE, at), 300.0)
	view.stage.set_front(GARAGE, at, 0.0)
	assert_eq(view.stage._fronts[GARAGE].z, 0.0, "none of it")
	view.stage.set_front(GARAGE, at, 0.5)
	var half := view.stage._fronts[GARAGE].z
	view.stage.set_front(GARAGE, at, 0.25)
	assert_between(view.stage._fronts[GARAGE].z, 0.1, half - 0.1, "it runs back the same way")
	var built := view.stage.reach(GARAGE, at, 0.5)
	assert_lt(built, view.stage.reach(GARAGE, at), "half the ground lies nearer than its last block")


func test_with_a_raid_at_hand_no_place_can_be_taken_and_what_they_want_is_marked() -> void:
	var view := _open(27)
	view.pick_site(GARAGE)
	_campaign.raid_due = true
	view.show_model(_campaign.model())
	view._process(0.0)
	assert_eq(view.choice.site, CityViewModel.NOWHERE, "the choice falls")
	assert_false(view.pick_site(GARAGE))
	assert_eq(view.marks.hit, _campaign.target)
	assert_eq(view.line.next, 25, "the line that was crossed, not the next one")
	assert_almost_eq(view.moves.at("dark"), view.look.raid_dark, 0.001)
	view.show_market(true)
	assert_true(view.choice.market, "the market stays open")


func test_the_view_leaves_front_and_tower_alone_while_another_plays_the_news() -> void:
	var view := _open()
	view.news = true
	view.stage.set_front(GARAGE, view.stage.at(GARAGE), 0.5)
	var half := view.stage._fronts[GARAGE].z
	view.show_model(_campaign.model())
	view.end_motion()
	assert_eq(view.stage._fronts[GARAGE].z, half)
	view.news = false
	view.end_motion()
	assert_ne(view.stage._fronts[GARAGE].z, half, "and it takes them back")


func test_a_locked_photo_says_until_when_and_leaves_its_place_free() -> void:
	var view := _open()
	var photo := view.hand.photos[1].area()
	var coin := view.marks.px(11)
	assert_false(photo.grow(view.look.coin_ours).has_point(coin), "the photo stands beside its place's sign")
	var e := InputEventMouseMotion.new()
	e.position = photo.get_center()
	view._gui_input(e)
	assert_eq(view._tip, String(CityView.LOCKED))
	view.model.free[11] = (view.model.free[view.model.places()[0]] as Dictionary).duplicate(true)  # a deeper site there
	view.hand.arrange()
	assert_lt(view.hand.photos[1].area().end.x, view.marks.px(11).x + view.look.coin, "a name beside the sign wins: the photo is on the other side")


func test_only_a_tier_3_place_takes_a_power_and_says_which() -> void:
	_open()
	_campaign.free.assign([4, 7])
	var m := _campaign.model()
	assert_false((m.free[4]["gives"] as Array).has("boss"), "tier 2 takes none")
	assert_eq(int(m.free[7]["power"]), 0)
	_campaign.win(7, 2)
	assert_eq(_campaign.model().powers, [false, true, true, true, true] as Array[bool])


func test_the_ring_of_a_raid_at_hand_stays_while_its_way_is_found_and_drawn() -> void:
	var view := _open()
	Motion.force_live = true
	_campaign.raid_due = true
	var m := _campaign.model()
	var way: PackedVector2Array = m.raid["way"]
	m.raid["way"] = PackedVector2Array()  # the rules have still to find it
	view.show_model(m)
	for i in 80:
		view._process(0.05)
	var to := int(m.raid["to"])
	assert_eq(view.marks.hit, to)
	view.show_model(m)
	var gone := 0
	for i in 40:
		gone += int(view.marks.hit != to)
		view._process(0.05)
	m.raid["way"] = way
	view.draw_way_again()
	for i in 40:
		gone += int(view.marks.hit != to)
		view._process(0.05)
		if view.moves.at("raid") < 1.0:
			assert_eq(view.moves.at("alarm"), 0.0, "the flare waits for their way")
	assert_eq(gone, 0, "it never goes off again")
	assert_gt(view._dashes.size(), 5, "the way is drawn")
	_campaign.raid_due = false
	view.show_model(_campaign.model())
	view._process(0.0)
	assert_eq(view.marks.hit, CityViewModel.NOWHERE, "and goes with the raid")


func test_an_announced_raid_flares_red_on_the_place_they_want_once() -> void:
	var view := _open()
	_campaign.raid_due = true
	view.show_model(_campaign.model())
	view._process(0.0)
	assert_eq(view.moves.at("alarm"), 0.0, "headless: only the end picture")
	_campaign.raid_due = false
	view.show_model(_campaign.model())
	view._process(0.0)
	Motion.force_live = true
	_campaign.raid_due = true
	view.show_model(_campaign.model())
	var most := 0.0
	for i in 80:
		view._process(0.05)
		most = maxf(most, view.moves.at("alarm"))
		if view.marks.hit == CityViewModel.NOWHERE:
			assert_eq(view.moves.at("alarm"), 0.0, "not before their way is drawn")
	assert_almost_eq(most, 1.0, 0.1)
	assert_eq(view.moves.at("alarm"), 0.0)
	view.show_model(_campaign.model())
	for i in 40:
		view._process(0.05)
		assert_eq(view.moves.at("alarm"), 0.0, "the same raid is announced once")


func test_their_way_ends_outside_the_ring_even_when_the_streets_lead_round_the_place() -> void:
	var view := _open()
	_campaign.raid_due = true
	var m := _campaign.model()
	var way: PackedVector2Array = m.raid["way"]
	var on := view.stage.at(int(m.raid["to"]))
	way.append_array([on, on + Vector2(120, 60)])
	m.raid["way"] = way
	view.show_model(m)
	view._process(0.0)
	var sign_at := view.marks.px(int(m.raid["to"]))
	assert_eq(view._cut_at, view._pose)
	for dash in view._dashes:
		for p in dash:
			assert_gt(p.distance_to(sign_at), 36.0)


func test_the_light_of_the_city_tells_how_the_campaign_stands() -> void:
	var view := _open()
	var ground := view.stage
	var told := func(key: StringName) -> float: return (ground._mats[0].get_shader_parameter(key) as Vector4).w
	var m := _campaign.model()
	m.ours.assign([CityViewModel.HOME])
	ground.set_places(m)
	assert_almost_eq(told.call(&"our_glow"), view.look.our_glow.y, 0.001, "the first evening is the warmest")
	assert_eq(ground._smoke.multimesh.instance_count, m.fires.size() * 3 + m.scars.size() + 2, "and not hidden by smoke")
	m.ours.assign(range(view.look.our_glow_until))
	ground.set_places(m)
	assert_eq(told.call(&"our_glow"), 0.0)
	var strong := []
	for burning in [5, 2, 0]:
		var bars: Array[bool] = []
		for i in 5:
			bars.append(i < burning)
		ground.set_tower(bars, 0.0)
		strong.append(told.call(&"core_quarter"))
	assert_almost_eq(strong[0], view.look.core_quarter.y, 0.001)
	assert_between(strong[1], view.look.core_quarter.y * view.look.core_least, strong[0] - 0.1, "it sinks with their powers")
	assert_eq(strong[2], 0.0)


func test_a_raid_that_another_tells_is_not_drawn_twice_and_its_start_is_in_the_picture() -> void:
	var view := _open(27)
	_campaign.raid_due = true
	var m := _campaign.model()
	m.raid["told"] = true
	view.show_model(m)
	view._process(0.0)
	assert_eq(view.marks.hit, CityViewModel.NOWHERE, "no ring, no name")
	assert_false(view.pick_site(GARAGE))
	assert_true(view.line.due)
	var start := view.stage.pixel((m.raid["way"] as PackedVector2Array)[0])
	assert_true(view.look.room.grow(1.0).has_point(start), "where they start is seen")


func test_who_stands_at_our_hq_is_tied_to_it_and_who_is_free_to_nothing() -> void:
	var view := _open()
	_campaign.crew[0]["site"] = CityViewModel.HOME
	view.show_model(_campaign.model())
	view._process(0.0)
	assert_true(view.marks.posts.has(CityViewModel.HOME))
	assert_false(view.marks.posts.has(CityViewModel.NOWHERE))


func test_a_view_without_a_model_yet_waits_quietly() -> void:
	var view: CityView = add_child_autofree(CityView.new())
	view.size = Vector2(1280, 720)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_null(view.model)
	assert_false(view._told())


## The next site at a place that is ours: the place stays ours, and can be chosen.
func test_a_place_of_ours_with_a_deeper_site_stays_ours_and_can_be_taken() -> void:
	var view := _open()
	var id: int = view.model.ours.filter(func(n: int) -> bool: return n != CityViewModel.HOME)[0]
	view.model.free[id] = (view.model.free[view.model.places()[0]] as Dictionary).duplicate(true)
	view.marks.queue_redraw()
	await get_tree().process_frame
	assert_has(view.marks.model.ours, id)
	assert_eq(view.marks.free_at(view.marks.px(id), 20.0), id)
	assert_true(view.pick_site(id))


func test_a_number_goes_there_and_back_and_a_finish_ends_both_ways() -> void:
	var m := CityMoves.new()
	m.go("call", 1.0, 0.2)
	m.then("call", 0.0, 0.4)
	m.step(0.2)
	assert_eq(m.at("call"), 1.0)
	m.step(0.4)
	assert_eq(m.at("call"), 0.0)
	assert_false(m.running())
	m.go("call", 1.0, 0.2)
	m.then("call", 0.0, 0.4)
	m.finish()
	assert_eq(m.at("call"), 0.0)
	assert_false(m.running())


## Neon keeps to a few groups on nobody's ground, off every place and far from their tower; a sign over ground that is ours is gone.
func test_neon_keeps_to_a_few_groups_off_every_place() -> void:
	var view := _open()
	var neon := view.stage.neon
	var look := view.look
	assert_between(neon.groups.size(), 6, CityNeon.MOST)
	for g in neon.groups:
		var at := Vector2(g.x, g.y)
		assert_gte(at.distance_to(view.stage.at(CityViewModel.THEIRS)), look.core_quarter.x)
		assert_true(g.w < 0.5 or at.distance_to(view.stage.at(CityViewModel.HOME)) > look.neon_violet_off, "no violet beside our pink")
		for id: int in view.model.sites:
			assert_gte(at.distance_to(view.stage.at(id)), look.neon_off)
		for other in neon.groups:
			if other != g:
				assert_gte(at.distance_to(Vector2(other.x, other.y)), look.neon_apart)
	assert_gt(neon._signs.size(), 1)
	for i in neon._of:
		for id: int in view.model.sites:
			assert_gte(Vector2(neon.groups[i].x, neon.groups[i].y).distance_to(view.stage.at(id)), look.neon_word_off, "not read with a place's name")
	neon.show_signs(1.0, func(_p: Vector2) -> bool: return false, 0.0)
	assert_true(neon._signs[0].visible)
	neon.show_signs(1.0, func(_p: Vector2) -> bool: return true, 0.0)
	assert_false(neon._signs[0].visible, "no word over our ground")
	neon.show_signs(0.5, func(_p: Vector2) -> bool: return false, 0.0)
	assert_false(neon._signs[0].visible, "on the map only")


## The main roads that lead the eye are the same every time, run through the houses, and light what stands beside them and nothing far off.
func test_the_main_roads_lead_the_eye() -> void:
	var city := RaidBoardCity.read(RaidBFought.CITY)
	var guides := CityGuides.of(city)
	assert_eq(guides.streets.keys(), CityGuides.of(city).streets.keys(), "the same roads every time")
	assert_gt(guides.streets.size(), CityGuides.MANY, "each is a run of several streets")
	var dark := 0
	for i in city.courses.size():
		var mid := city.courses[i][0]
		if guides.streets.has(i):
			assert_gt(guides.light_at(mid), 0.5, "street %d is lit" % i)
		elif guides.light_at(mid) == 0.0:
			dark += 1
	assert_gt(dark, city.courses.size() / 2, "most of the city lies out of their light")


func test_one_closed_line_runs_round_our_ground_and_stays_on_land() -> void:
	var view := _open()
	var ids: Array[int] = [CityViewModel.HOME]
	var lines := view.stage.outline.around(ids)
	assert_eq(lines.size(), 1)
	assert_eq(lines[0][0], lines[0][-1], "closed")
	assert_true(Geometry2D.is_point_in_polygon(view.stage.at(CityViewModel.HOME) + Vector2(-300, 0), lines[0]))
	var sea := 0
	var all := 0
	ids.assign(view.model.sites.keys().filter(func(id: int) -> bool: return id != CityViewModel.THEIRS))
	for line in view.stage.outline.around(ids):
		all += line.size()
		for p in line:
			if Geometry2D.is_point_in_polygon(p, CityMeshes.of_session().borrow_far().city.river):
				sea += 1
	assert_lt(sea, all / 50, "along the bank: it crosses only the narrow river inside our ground")


func test_quarters_beside_each_other_differ_and_a_scar_lies_on_what_was_just_lost() -> void:
	var view := _open()
	var ground := view.stage
	var beside := CityHues.borders(ground._map)
	var all := 0
	var pairs := 0
	for pair in beside:
		if pair.x > CityViewModel.THEIRS or pair.y > CityViewModel.THEIRS or pair.x >= 15:
			continue
		all += beside[pair]
		if ground._quarters[pair.x] == ground._quarters[pair.y]:
			pairs += 1
	for id in range(1, 15):
		assert_ne(ground._quarters[id], ground._quarters[CityViewModel.HOME], "the pink is our home's alone: %d" % id)
	assert_gt(all, 0)
	assert_eq(pairs, 0, "no two side by side are equally bright")
	for id in range(1, 15):
		var c := Color(ground._quarters[id].x, ground._quarters[id].y, ground._quarters[id].z).linear_to_srgb()
		assert_almost_eq(c.h, ground.look.our_hues[1].h, 0.01, "ours is one gold: %d" % id)
	var picture := CityHues.picture(ground.look.our_hues, CityViewGround.MOST).get_image()
	assert_eq(CityHues.at(1.0), Vector2(ground._map_from, ground._map_wide), "it lies over the same square")
	for y in range(6, CityHues.WIDE, 12):  # the street and the raid's board read the same hue there
		for x in range(6, CityHues.WIDE, 12):
			var id := CityHues.district(ground._map, x * 4 + 2, y * 4 + 2)
			var c := picture.get_pixel(x, y).srgb_to_linear()
			if id >= 0 and id < 15 and Vector3(c.r, c.g, c.b).distance_to(Vector3(ground._quarters[id].x, ground._quarters[id].y, ground._quarters[id].z)) > 0.02:
				fail_test("district %d has another hue in the street" % id)
				return
	var m := _campaign.model()
	m.scars.assign([GARAGE])
	ground.set_places(m)
	assert_eq(ground._quarters[GARAGE].w, 1.0)
	m.scars.clear()
	ground.set_places(m)
	assert_eq(ground._quarters[GARAGE].w, 0.0)


func test_a_raid_is_seen_to_come_from_their_hq_round_our_ground() -> void:
	var view := _open()
	_campaign.raid_due = true
	var m := _campaign.model()
	assert_eq(view._lead(PackedVector2Array()), [] as Array[PackedVector2Array], "nothing is known yet")
	view.show_model(m)
	assert_eq(view._lead(PackedVector2Array([view.stage.at(CityViewModel.THEIRS), view.stage.at(GARAGE)])), [] as Array[PackedVector2Array], "it starts there: no other line")
	var start := view.stage.at(GARAGE) + Vector2(900, -900)
	assert_gt(view._lead(PackedVector2Array([start, view.stage.at(GARAGE)])).size(), 5)
	var ours := 0
	for p in view._lead_way:
		ours += 1 if view.stage.whose(p) in m.ours else 0
	assert_lt(ours, view._lead_way.size() / 10, "it keeps off our ground")
	var long := 0.0
	for i in range(1, view._lead_way.size()):
		long += view._lead_way[i].distance_to(view._lead_way[i - 1])
	assert_lt(long, view._lead_way[0].distance_to(start) * 1.5, "and makes no detour")
	assert_eq(view._lead_way[-1], start)


func test_the_place_won_last_keeps_a_warm_edge_until_something_is_lost() -> void:
	var view := _open()
	var ground := view.stage
	var m := _campaign.model()
	m.fresh = GARAGE
	ground.set_places(m)
	assert_eq((ground._mats[0].get_shader_parameter(&"fresh") as Vector4).x, float(GARAGE))
	m.raid = {"to": GARAGE, "way": PackedVector2Array()}
	assert_eq(m.newest(), CityViewModel.NOWHERE, "a raid at hand is what counts then")
	m.raid = {}
	m.fresh = CityViewModel.NOWHERE
	ground.set_places(m)
	assert_lt((ground._mats[0].get_shader_parameter(&"fresh") as Vector4).x, 0.0)


func test_a_raid_a_place_would_bring_is_ringed_without_a_way_nobody_knows_and_the_camera_still_leans_in() -> void:
	var view := _open()
	var m := _campaign.model()
	var id: int = m.places()[0]
	m.free[id]["raid"] = {"to": id, "way": PackedVector2Array()}
	view.show_model(m)
	view.pick_site(id)
	view.end_motion()
	view._process(0.0)
	assert_eq(view.marks.hit, id, "the ring")
	assert_eq(view._dashes, [] as Array[PackedVector2Array])
	assert_lt(view._pose.z, view._rest.z, "nothing else has to be seen")


## Their HQ can be taken: its disc is the largest, can be pressed, and all else is darker.
func test_the_way_to_their_hq_leads_the_picture() -> void:
	var view := _open()
	var m := _campaign.model()
	m.open = true
	m.free[CityViewModel.THEIRS] = {"tier": 4, "heat": 0, "gives": [], "raid": {}}
	view.show_model(m)
	view.end_motion()
	assert_almost_eq(view.moves.at("outside"), view.look.finale_outside, 0.001, "what is not ours is darker")
	assert_gt(view.look.finale_outside, 0.0)
	assert_gt(view.look.finale_coin, view.look.coin)
	assert_eq(view.marks.free_at(view.marks.spot(CityViewModel.THEIRS), 5.0), CityViewModel.THEIRS)
	m.free.erase(CityViewModel.THEIRS)
	view.show_model(m)
	view.end_motion()
	assert_eq(view.moves.at("outside"), 0.0)


func test_our_hq_nearly_down_flickers_red_below_the_flash_limit_and_is_steady_with_reduced_motion() -> void:
	var view := _open()
	view.marks.health = view.look.home_low + 1
	view._process(0.1)
	assert_false(view.marks.home_red)
	view.marks.health = view.look.home_low
	for i in 30:
		view._process(0.1)
		assert_true(view.marks.home_red, "steady")
	Motion.force_live = true
	view.moves.instant = false
	var times: Array[float] = []
	var was := true
	for i in 600:
		view._process(0.01)
		if view.marks.home_red and not was:
			times.append(i * 0.01)
		was = view.marks.home_red
	assert_gt(times.size(), 3)
	assert_true(FlashLimiter.stream_is_safe(times))
	assert_eq(view.look.validate(), [] as Array[String])


## What a place brings is said in a line under its signs; at the lower left the stickers over the hand lie there.
func test_the_line_under_a_places_signs_never_lies_under_the_stickers_over_the_hand() -> void:
	var signs := _open().marks
	signs.doors = Rect2(50, 536, 215, 40)
	var free := signs.note_room("3 hacks open their HQ", Vector2(700, 300))
	assert_almost_eq(free.get_center().x, 700.0, 0.5, "in the middle of the signs")
	var low := signs.note_room("3 hacks open their HQ", Vector2(300, 488))
	assert_false(low.intersects(signs.doors))
	assert_gt(low.position.x, signs.doors.end.x)


func test_the_hint_points_at_a_place_and_crosses_no_coin() -> void:
	var view := _open()
	var look := view.look
	for site: int in [CityViewModel.NOWHERE] + view.model.places():
		view.pick_site(site)
		var line := view.hand.hint_line(look.hand_at + Vector2((view.model.in_hand().size() - 1) * look.hand_step + look.card_size.x, 0) + look.hint_at)
		assert_false(line.is_empty(), "site %d: there is always a way" % site)
		if line.is_empty():
			continue
		var near := view.model.places().map(func(id: int) -> float: return view.marks.spot(id).distance_to(line[-1]))
		assert_almost_eq(float(near.min()), look.coin + 12.0, 0.5)
		for c in view.marks.coins():
			for i in range(1, line.size() - 1):
				assert_gt(c.distance_to(Geometry2D.get_closest_point_to_segment(c, line[i], line[i + 1])), look.coin, "site %d" % site)
		for r in view.marks.never_crossed():
			for q in line:
				assert_false(r.has_point(q), "site %d: a sign lies under it" % site)


func test_a_coin_in_the_way_of_the_hint_is_gone_round() -> void:
	var goal := Vector2(700, 600)
	var goals: Array[Vector2] = [goal]
	for on: Vector2 in [Vector2(450, 604), Vector2(200, 590), Vector2(320, 610)]:  # on the arrow, on the writing, where the one goes over into the other
		var coins: Array[Vector2] = [goal, on]
		var line := CityHintLine.lay(Vector2(100, 600), 220.0, goals, coins, 23.0)
		assert_gt(line.size(), 3, str(on))
		for i in range(1, line.size() - 1):
			assert_gt(on.distance_to(Geometry2D.get_closest_point_to_segment(on, line[i], line[i + 1])), 23.0, str(on))
		assert_gt(on.distance_to(on.clamp(line[0] + Vector2(0, -20), line[0] + Vector2(220, 6))), 23.0, str(on))
	for coin: Vector2 in [Vector2(681, 516), Vector2(697, 395)]:  # NORTH MAST and PEPPER MARKET as they are chosen on the first evening: their signs hang under them
		var gives := Rect2(coin + Vector2(-74, 36), Vector2(148, 60))
		var line := CityHintLine.lay(Vector2(278, 617), 360.0, [coin] as Array[Vector2], [coin] as Array[Vector2], 20.0, [] as Array[Rect2], [gives] as Array[Rect2])
		assert_gt(line.size(), 3, str(coin))
		for q in line:
			assert_false(gives.has_point(q), str(coin))
	assert_eq(CityHintLine.lay(Vector2(100, 600), 220.0, [] as Array[Vector2], [] as Array[Vector2], 23.0).size(), 0, "nothing to point at")


func test_the_raids_board_shows_the_same_quarters_as_the_city() -> void:
	var stage: RaidBoardStage = autofree(RaidBoardStage.new(RaidBoardView.LOOK))
	var view := _open()
	for key: String in ["building", "road", "plan"]:
		var there: Texture2D = stage._mats[key].get_shader_parameter(&"quarter_map")
		assert_not_null(there, key)
		assert_eq(there.get_size(), (view.stage._mats[0].get_shader_parameter(&"quarter_map") as Texture2D).get_size())
		assert_eq(stage._mats[key].get_shader_parameter(&"quarter_at"), view.stage._mats[0].get_shader_parameter(&"quarter_at"))
	assert_same(CityQuarters.build(), CityMeshes.of_session().borrow_far().quarters)


func test_our_hq_burns_when_it_is_nearly_down_and_asks_for_nothing() -> void:
	var view := _open()
	var marks := view.marks
	assert_false(marks.hurt())
	assert_eq(marks.spot(CityViewModel.HOME), marks.px(CityViewModel.HOME), "whole: its disc hangs on it")
	assert_eq((view.stage._mats[0].get_shader_parameter(&"home_hurt") as Vector4).w, 0.0)
	var columns := view.stage._smoke.multimesh.instance_count
	view.model.health = view.look.home_low
	marks.health = view.look.home_low
	view.stage.set_places(view.model)
	assert_eq((view.stage._mats[0].get_shader_parameter(&"home_hurt") as Vector4).w, 1.0)
	assert_eq(view.stage._smoke.multimesh.instance_count, columns + 1, "one more column of smoke")
	assert_eq(marks.spot(CityViewModel.HOME), marks.px(CityViewModel.HOME) + view.look.home_lift, "off the fire")
	assert_gt(view.look.home_lift.length(), view.look.coin_home * 2.0)
