extends GutTest
## The two pages the city's answer leads to, in the game itself: a level given on CREW's page (`LevelWay`, G1) and a doctrine on /root (`RootWay`, G2).

const FREE := 4
## Frames.
const LONGEST := 2000

var _game: BGame


func before_each() -> void:
	BCityPage.forced = true
	_game = BGame.new()
	_game.autosave = false
	_game.session_log_on = false
	_game.save_path = "user://test_level_way.json"
	add_child_autofree(_game)
	_game.size = Vector2(1280, 720)
	_game.gs = BCampaignSession.new_campaign(2)
	_game.gs.guided_first = false
	for i in _game.gs.pick_n():
		_game.apply_intent("op:%s" % _game.gs.c.cand[0].cls)
	_game.apply_intent("start")


func after_each() -> void:
	Motion.force_live = false
	WorldPanels.layer().close_now()
	BCityPage.forced = false


func after_all() -> void:
	World.of_session().free()  # it stands on the meshes that go
	CityMeshes.of_session().close()


func _view() -> AnswerView:
	return (_game.view as BCityPage).round.view


func _way() -> LevelWay:
	for c in WorldPanels.layer().get_children():
		if c is LevelWay and not c.is_queued_for_deletion():
			return c
	return null


func _page() -> PanelRosterPage:
	return WorldPanels.layer().page() as PanelRosterPage


func _pick() -> TalentPickPanel:
	return _page().book.get_node_or_null("TalentPickPanel") as TalentPickPanel


func _until(there: Callable) -> void:
	for i in LONGEST:  # GUT's own wait stands still with the game under a panel
		if there.call():
			break
		await get_tree().process_frame
	assert_true(there.call(), "in time")


func test_a_level_is_given_on_the_page_the_photo_goes_to() -> void:
	_game.gs.levels.won()
	_game.refresh()
	Motion.force_live = true
	var o := _game.gs.c.crew[0]
	var place := _view().photo_place(_view().model.crew[0]["sign"])
	_view().level_pressed.emit(0)
	assert_eq(_way().phase, &"grow")
	assert_eq(_view().hand.photos[0].modulate.a, 0.0, "the map does not show it twice")
	assert_almost_eq(_way()._card.scale.y, place.z, 0.01, "it sets out from the map")
	await _until(func() -> bool: return _pick() != null)
	assert_eq(_page().book.op_id, o.id)
	var pick := _pick()
	pick.wheel.place_in_order()
	assert_ne(pick.move_text(), "")
	pick.intent.emit(pick.move_text())
	assert_eq(o.lv, 2, "given")
	assert_eq(_game.gs.c.levels, 0)
	assert_eq(_way().phase, &"read")
	await _until(func() -> bool: return _way() == null and not WorldPanels.layer().standing())
	assert_eq(_view().hand.photos[0].modulate.a, 1.0, "the photo is back")
	assert_false(_view().model.crew[0]["level"], "nothing waits any more")


## HQ and MARKET stand right over the photos: a press on the sign of a photo's level is not theirs.
func test_the_signs_over_the_hand_leave_the_photos_their_levels() -> void:
	_game.gs.levels.won()
	_game.refresh()
	await wait_process_frames(3)
	var news := _view().signs as AnswerNews
	for i in _view().hand.photos.size():
		var at := news._corner(i)
		assert_eq(news.face_at(at), i, "the level of photo %d is pressed there" % i)
		for id: StringName in [&"hq", &"market"]:
			var s := (_game.view as BCityPage).sign_of(id)
			assert_false(s._has_point(s.get_transform().affine_inverse() * at), "not %s over photo %d" % [id, i])
	for id: StringName in [&"hq", &"market"]:
		var s := (_game.view as BCityPage).sign_of(id)
		assert_true(s._has_point(s.size * 0.5), "%s itself is pressed" % id)


## All four raids have been: Heat brings none any more, and the map announces none.
func test_after_the_last_line_no_raid_is_announced() -> void:
	var model := _view().model
	model.heat = model.lines[-1] - 1
	_view()._preview(8)
	assert_eq(_view().line.next, model.lines[-1])
	assert_true(_view().line.over, "the last one is brought")
	model.heat = model.lines[-1]
	_view()._preview(8)
	assert_eq(_view().line.next, CityViewModel.NO_LINE)
	assert_false(_view().line.over, "none is left to bring")


func test_closed_without_giving_the_level_waits() -> void:
	_game.gs.levels.won()
	_game.refresh()
	Motion.force_live = true
	_view().level_pressed.emit(0)
	await _until(func() -> bool: return _pick() != null)
	_pick().closed.emit()
	WorldPanels.layer().close()
	await _until(func() -> bool: return _way() == null and not WorldPanels.layer().standing())
	assert_eq(_game.gs.c.levels, 1)
	assert_true(_view().model.crew[0]["level"])
	assert_eq(_view().hand.photos[0].modulate.a, 1.0)


func test_a_person_is_looked_at_without_a_level() -> void:
	_view().person_opened.emit(0)
	await _until(func() -> bool: return _way() == null or _way().phase == &"")
	assert_eq(_page().book.op_id, _game.gs.c.crew[0].id)
	assert_null(_pick())


func test_another_panel_over_it_brings_the_photo_back_at_once() -> void:
	Motion.force_live = true
	_view().person_opened.emit(0)
	WorldPanels.layer().open(&"hq")
	await _until(func() -> bool: return _way() == null)
	assert_eq(_view().hand.photos[0].modulate.a, 1.0)


func test_a_doctrine_is_put_on_root_and_the_city_is_back() -> void:
	_game.gs.c.doc_runs = 5
	_game.gs.cell_step()
	_game.refresh()
	Motion.force_live = true
	_view().signs.hot = CityViewModel.HOME
	assert_eq(_view().signs.word_at().size(), 1, "CHOOSE stands beside the sign under the pointer")
	_view().waiting_pressed.emit(CityViewModel.HOME)
	var hq := _game.overlay as HqTable
	assert_not_null(hq)
	await _until(func() -> bool: return hq.picked_place == HqTable.ROOT)
	Motion.force_live = false  # the opening book takes a picture of its page: there is none without a screen
	hq.finish()
	await _until(func() -> bool: return not hq.moving())
	Motion.force_live = true
	(hq.page as HqRootPage)._take(0)
	(hq.page as HqRootPage)._on_wedge(FREE)
	assert_true(_game.gs.c.doc.has(FREE))
	await _until(func() -> bool: return _game.overlay == null)
	assert_eq(_view().model.choices, 0)
	_view().signs.hot = CityViewModel.HOME  # the pointer rests where it was
	assert_eq(_view().signs.word_at().size(), 0, "nothing is to be chosen there any more")
	await _until(func() -> bool: return not _view().marks.hq_away)
