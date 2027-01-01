extends GutTest
## The campaign's round as one place (`CityRound`): somebody goes from the city into the street of a run and the city tells what it brought; a raid's
## board is left and the city is there. One flow each way. Tier fast.

const FIX := "res://tools/raid_board_lab/fixtures/"
const PLACE := 4
const RUNNER := 2
const RAIDED := 6

var _campaign: CityLabCampaign
var _round: CityRound


func before_each() -> void:
	_campaign = CityLabCampaign.new()
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)


func _open() -> void:
	_round = CityRound.new(func(_site: int) -> int: return 7)
	add_child_autofree(_round)
	_round.size = Vector2(1280, 720)
	_round.view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, _campaign.from, _campaign.to, _campaign.model())
	watch_signals(_round)


func _send() -> CityViewModel:
	_open()
	var before := _round.view.model
	assert_true(_round.view.pick_site(PLACE))
	assert_true(_round.view.send_person(RUNNER))
	assert_true(_round.view.go())
	assert_signal_emitted_with_parameters(_round, "sent", [PLACE, RUNNER])
	await get_tree().process_frame
	assert_signal_emitted_with_parameters(_round, "in_street", [PLACE, RUNNER])
	assert_true(_round.view.world().has_street(PLACE))
	assert_false(_round.view.visible, "the street is the run's")
	assert_eq(_round.view.lamp_share, 0.0, "no lamp of the map lies on the street")
	return before


func _come_back(turn: CityTurn) -> void:
	var end := RunEndStage.new()
	add_child(end)
	end.setup(RunEndStage.NET if turn.caught else RunEndStage.DOWN_STREET if turn.lost else RunEndStage.TAKEN, EndWorld.new(_round.view.world(), "r2_1"), {"class_id": &"breaker", "name": "ROOK"},
		{"from": turn.before.heat, "to": turn.after.heat, "max": 100, "marks": turn.before.lines}, "SOLACE")
	_round.run_over(turn, end)
	assert_signal_not_emitted(_round, "free")
	end.play()
	end.verb.pressed.emit()
	assert_signal_emit_count(_round, "free", 1, "headless: all is told at once")
	assert_true(_round.view.visible)
	assert_eq(_round.view.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_eq(_round.view.model, turn.after)
	assert_eq(_round.view.choice.site, CityViewModel.NOWHERE)
	assert_null(_round.view.verb, "nobody is about to go")
	assert_eq(_round.view.lamp_share, 1.0)
	assert_null(_round.view.world().street, "the street is gone")
	await get_tree().process_frame


func test_a_run_goes_down_and_comes_back_onto_the_map_and_the_next_can_go() -> void:
	var before: CityViewModel = await _send()
	_campaign.win(PLACE, RUNNER)
	await _come_back(CityTurn.of(PLACE, RUNNER, false, before, _campaign.model()))
	assert_true(PLACE in _round.view.marks.model.ours)
	assert_true(_round.view.hand.photos[RUNNER].posted, "locked where they won")
	var next: int = _round.view.model.places()[0]
	assert_true(_round.view.pick_site(next))
	assert_true(_round.view.send_person(3))
	assert_true(_round.view.go(), "and round again")
	await get_tree().process_frame
	assert_signal_emit_count(_round, "in_street", 2)
	assert_true(_round.view.world().has_street(next))


func test_who_does_not_come_back_is_crossed_and_the_place_stays_theirs() -> void:
	var before: CityViewModel = await _send()
	_campaign.crew[RUNNER]["lost"] = true
	await _come_back(CityTurn.of(PLACE, RUNNER, true, before, _campaign.model()))
	assert_false(PLACE in _round.view.marks.model.ours)
	assert_true(_round.view.model.crew[RUNNER]["lost"])
	assert_false(_round.view.send_person(RUNNER))


func test_who_the_safety_net_caught_is_back_in_the_hand_and_the_place_stays_theirs() -> void:
	var before: CityViewModel = await _send()
	await _come_back(CityTurn.of(PLACE, RUNNER, false, before, _campaign.model(), true))
	assert_false(PLACE in _round.view.marks.model.ours, "nothing was won")
	assert_false(bool(_round.view.model.crew[RUNNER].get("lost", false)))
	assert_false(_round.view.hand.photos[RUNNER].posted, "not locked anywhere")
	assert_true(_round.view.pick_site(PLACE))
	assert_true(_round.view.send_person(RUNNER), "and can go again")


func test_a_deeper_site_won_at_a_place_of_ours_never_turns_it_dark() -> void:
	_open()
	var before := _round.view.model
	before.ours.append(PLACE)
	_campaign.win(PLACE, RUNNER)
	var after := _campaign.model()
	after.free[PLACE] = (before.free[PLACE] as Dictionary).duplicate(true)
	after.free[PLACE]["tier"] = 3
	var view: AnswerView = _round.view
	view.answer(CityTurn.of(PLACE, RUNNER, false, before, after))
	for i in 12:
		view.show_at(view.seconds() * float(i) / 11.0)
		assert_has(view.model.ours, PLACE)
		assert_eq(view.model.ours.count(PLACE), 1)
		assert_gt((view.stage._fronts[PLACE] as Vector4).z, 1e5, "lime all the time")
	assert_eq(int(view.model.free[PLACE]["tier"]), 3, "and what lies deeper there is offered")


func test_a_later_run_is_told_sooner_and_the_camera_never_jumps() -> void:
	_open()
	var view: AnswerView = _round.view
	var before := view.model
	_campaign.win(PLACE, RUNNER)
	var after := _campaign.model()
	after.heat += 9
	var turn := CityTurn.of(PLACE, RUNNER, false, before, after)
	var took: Array[float] = []
	for later: bool in [false, true]:
		view.again = later
		view.world().show_from(view.world().on_slant(Vector3(0.0, 0.0, 400.0)))
		view.answer(turn)
		view.world().show_from(view.world().on_slant(Vector3(0.0, 0.0, 400.0)))
		view.take_over(null)
		took.append(view.seconds())
		if later:
			view.show_at(view.way_seconds() - view.tell.breath - 0.1)
			assert_has(view.model.ours, PLACE, "the ground lights up while the camera still comes to rest")
			assert_false(view.stands())
		var was := 0.0
		for i in ceili(view.seconds() * 60.0):
			view.show_at(i / 60.0)
			var wide := view.world().shown().wide
			if was > 0.0:
				assert_between(wide / was, 0.8, 1.25, "no jump at %.2f s" % (i / 60.0))
			was = wide
	assert_lt(took[1], took[0])
	assert_lt(took[1] + RunEndLookData.shipped().aside_again_s, 3.5, "with the papers' way out")


func test_credits_lost_with_a_run_are_counted_down_before_everybodys_eyes() -> void:
	_open()
	var view := _round.view
	var before := _campaign.model()
	var after := _campaign.model()
	before.money = 40
	after.money = 10
	view.answer(CityTurn.of(CityViewModel.NOWHERE, RUNNER, false, before, after))
	view.take_over(null)
	view.show_at(view.way_seconds() - 0.01)
	assert_eq([roundi(view.moves.at("money")), view.hand.earned], [40, 0], "nothing before the camera is up")
	view.show_at(view.way_seconds() + view.tell.money_seconds)
	assert_eq([roundi(view.moves.at("money")), view.hand.earned], [10, -30])
	assert_almost_eq(view.seconds() - view.way_seconds(), view.tell.money_seconds + view.tell.money_stays, 0.001, "and it can be read")
	view.play()
	assert_eq([view.hand.money, view.hand.earned], [10, 0])


func test_the_news_are_what_differs_between_the_two_models() -> void:
	var before := _campaign.model()
	_campaign.win(PLACE, RUNNER)
	_campaign.crew[RUNNER]["level"] = true
	var turn := CityTurn.of(PLACE, RUNNER, false, before, _campaign.model())
	turn.after.powers[1] = false
	turn.after.choices = 1
	var kinds := turn.news(load(CityNewsLookData.CONFIG_PATH)).map(func(n: CityNewsItem) -> CityNewsItem.Kind: return n.kind)
	const K := CityNewsItem.Kind
	assert_eq(kinds, [K.GROUND, K.PERSON, K.POWER, K.CHOICE, K.HEAT, K.LAMPS])
	assert_eq(turn.power_taken(), 1)
	assert_true(turn.brings_choice())


func _board(raid: String) -> RaidBoardView:
	var board := RaidBoardView.new()
	add_child(board)
	board.size = Vector2(1280, 720)
	var model := RaidBoardModel.read(FIX + "raid_%s.json" % raid, RaidBoardCity.read(FIX + "city.json"), RaidBoardBook.read(FIX + "book.json"))
	CityMeshes.of_session().prepare_near(raid, model)
	board.open(model, model.frames.size() - 1)
	return board


func test_a_raid_that_is_left_gives_the_city_back() -> void:
	_campaign.ours.assign([0, 2, 3, 4, RAIDED])
	_campaign.free.assign([1])
	_campaign.crew[0]["site"] = RAIDED
	_open()
	var board := _board("found")
	var told: Array[RaidOverRecord] = []
	_round.raid_on(board, "found", func(record: RaidOverRecord) -> CityViewModel:
		told.append(record)
		_campaign.ours.erase(RAIDED)
		_campaign.gone.append(RAIDED)
		_campaign.crew[0]["site"] = CityViewModel.NOWHERE
		return _campaign.model())
	board.go_pressed.emit()
	await wait_for_signal(_round.free, 6.0)
	assert_signal_emit_count(_round, "free", 1)
	assert_eq(told.size(), 1)
	assert_true(RAIDED in _round.view.model.gone)
	assert_null(_round.view.world().raid)
	assert_eq(_round.view.process_mode, Node.PROCESS_MODE_INHERIT)
	await get_tree().process_frame
	assert_false(is_instance_valid(board), "the board is gone")


func test_a_fallen_hq_belongs_to_the_campaigns_end() -> void:
	var record := RaidOverRecord.new()
	assert_false(CityRound.fallen(record), "the raid does not know")
	record.hq = {"before": 5, "after": 1}
	assert_false(CityRound.fallen(record))
	record.hq = {"before": 5, "after": 0}
	assert_true(CityRound.fallen(record))
	_open()
	var board := _board("hq0")
	_round.raid_on(board, "hq0", func(_r: RaidOverRecord) -> CityViewModel: return _campaign.model())
	board.leave_board()
	await wait_for_signal(_round.hq_fell, 6.0)
	assert_signal_emit_count(_round, "hq_fell", 1)
	assert_signal_not_emitted(_round, "free")
	assert_true(is_instance_valid(board), "it stays for the end")
	board.queue_free()
	await get_tree().process_frame


func test_from_the_fallen_hq_to_the_case_file() -> void:
	_open()
	var board := _board("hqfalls")
	_round.raid_on(board, "hqfalls", func(_r: RaidOverRecord) -> CityViewModel: return _campaign.model())
	board.go_pressed.emit()
	board.go_pressed.emit()
	assert_signal_emit_count(_round, "hq_fell", 1)
	assert_false(board.leaving(), "the camera stays at the door")
	var facts := HqFacts.new()
	facts.ours.assign([0, 1])
	var told := DossierFacts.new()
	told.corporation_id = &"solace"
	told.home_max = 50
	told.heat_max = 100
	var file := HqCaseFile.new()
	file.with_file(HqCaseFile.End.LOST, told, [] as Array[Dictionary])
	watch_signals(file)
	_round.close_file(facts, file)
	await wait_process_frames(4)
	assert_signal_emit_count(file, "rested", 1)
	var world := _round.view.world()
	assert_true(world.shown().same_as(HqPose.far().world_pose(world.look.metre)), "where H6 stands")
	assert_null(world.raid)
	assert_true(world.visible)
	assert_false(is_instance_valid(board), "the board is gone")
	assert_false(_round.view.visible, "nothing of the map comes back")
	assert_false(file.file.new_campaign_button.disabled)
	assert_signal_not_emitted(_round, "free")
	assert_null(_round.find_child("HqLost", false, false))
	assert_eq(WorldPanels.place().mode, &"over", "only PAUSE is within reach over the file: the campaign is over")
	WorldPanels.left(file)
	assert_null(WorldPanels.place(), "and go with it: the title has none")


func _move_to(at: Vector2) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.position = at
	return e


func test_a_level_that_can_go_to_anybody_waits_on_every_photo_and_only_its_sign_is_pressed() -> void:
	_open()
	var view := _round.view
	var case := AnswerCases.named("port")
	case.open_in(view)
	assert_eq(view.signs.face_at(view.hand.photos[0].area().position + AnswerNews.AT_FACE), CityViewChoice.NOBODY, "not won yet")
	view.end_news()
	await get_tree().process_frame
	watch_signals(view)
	var photo := view.hand.photos[0].area()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = photo.position + AnswerNews.AT_FACE
	view._gui_input(press)
	assert_signal_emitted_with_parameters(view, "level_pressed", [0])
	assert_eq(view.hand.held, CityViewChoice.NOBODY)
	view._point(_move_to(photo.get_center()))
	view.hand.arrange()
	assert_lt(view.hand.photos[0].area().position.y, photo.position.y - 1.0, "the photo rises under the pointer")
	assert_eq(view.signs.face_at(press.position), 0, "its sign stays where it was")
	assert_eq(view.signs.face_at(photo.get_center()), CityViewChoice.NOBODY, "the photo is there to be sent")
	var given := _campaign.model()
	for p in given.crew:
		p["level"] = false
	view.show_model(given)
	assert_eq(view.signs.face_at(press.position), CityViewChoice.NOBODY, "given: no sign is left")
