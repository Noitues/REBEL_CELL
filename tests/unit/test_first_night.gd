extends GutTest
## The first night (docs/storyboards/transitions/A3_first_night.md), tier fast: one flow test, headless with all at its end at once, and what a
## press does while it plays.

const FREE: Array[int] = [3, 11]

var _view: CityView
var _night: FirstNight


func before_all() -> void:
	if World.of_session().is_open():  # another script may have closed the meshes under it
		World.of_session().free()


func after_all() -> void:
	World.of_session().free()
	CityMeshes.of_session().close()


func after_each() -> void:
	Motion.force_live = false
	FirstNight.forced = false
	FirstNight.waits = false


func _city() -> void:
	var campaign := CityLabCampaign.new()
	campaign.ours.assign([0, 2, 8, 12])
	campaign.tier_open = 1
	campaign.free.assign(FREE)
	campaign.heat = 0
	for p in campaign.crew:
		p["site"] = CityViewModel.NOWHERE
	_view = CityView.new(World.of_session())
	add_child_autofree(_view)
	_view.size = Vector2(1280, 720)
	_view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, campaign.model())


func _begin(first: bool = true) -> void:
	_city()
	_night = FirstNight.new()
	add_child_autofree(_night)
	watch_signals(_night)
	_night.begin(_view, WorldPose.new(Vector3(-300, 0, -90), 170, 3, 600, 50), first)


func test_from_start_to_the_open_city() -> void:
	_begin()
	assert_eq(_view.process_mode, Node.PROCESS_MODE_DISABLED, "nobody plays the city meanwhile")
	await wait_process_frames(2)
	assert_signal_emit_count(_night, "asks", 1)
	assert_eq(_view.marks.veiled, FREE, "no way out before the first upgrade")
	assert_false(_view.hand.visible)
	var now := World.of_session().shown()
	var rest := World.of_session().on_slant(_view.stage.rest(_view.model))
	assert_almost_eq(now.target, rest.target, Vector3.ONE * 0.01, "it stands at REST")
	assert_almost_eq(now.wide, rest.wide, 0.01)
	assert_eq([now.yaw, now.pitch, now.lens], [rest.yaw, rest.pitch, 0.0])
	_night.chosen({"of": "upgrade", "id": "WIRES"}, Vector2(400, 400))
	await wait_process_frames(2)
	assert_signal_emitted_with_parameters(_night, "ended", [false])
	assert_eq(_view.marks.veiled, [] as Array[int])
	assert_true(_view.hand.visible and _view.line.visible)
	assert_false(_view.news)
	assert_eq(_night.part, FirstNight.Part.WORDS, "its words stay")
	assert_true(_view.pick_site(11), "the city is the player's")
	await wait_process_frames(2)
	assert_eq(_night.part, FirstNight.Part.NONE, "until a place is picked")


func test_a_press_ends_one_part_and_the_choice_is_never_skipped() -> void:
	Motion.force_live = true
	_begin()
	_night._process(0.1)
	assert_true(_night.motion_running())
	assert_eq(_night._stage.camera.fov_deg, TitleCity.new().look.lens, "low, with a horizon")
	_night.complete_motion()
	assert_signal_emit_count(_night, "asks", 1)
	_night.complete_motion()
	assert_eq(_night.part, FirstNight.Part.CHOICE)
	_night.chosen({}, Vector2.ZERO)
	_night.complete_motion()
	assert_signal_emitted_with_parameters(_night, "ended", [true])


func test_later_campaigns_are_short() -> void:
	Motion.force_live = true
	_begin(false)
	assert_lt(_night._length(), 2.0)


func test_start_leads_into_it_only_for_a_campaign_that_waits() -> void:
	FirstNight.forget()
	_city()
	assert_null(FirstNight.under_way(_view.get_parent()), "no new campaign: the map opens as ever")
	FirstNight.forced = true
	FirstNight.expect(true)
	_city()
	_night = FirstNight.under_way(_view.get_parent())
	assert_not_null(_night, "the map of a new campaign begins with it")
	autofree(_night)
	await wait_process_frames(3)
	assert_eq(_night.part, FirstNight.Part.WORDS, "no choice waits: it goes on by itself")
	assert_true(_view.pick_site(11), "the city is the player's")
	_city()
	assert_false(FirstNight.waits, "once")


func test_an_arrow_to_a_place_runs_over_no_name() -> void:
	_night = autofree(FirstNight.new())
	var home := Vector2(658, 552)
	for to: Vector2 in [Vector2(495, 455), Vector2(448, 583), Vector2(720, 640), Vector2(745, 440)]:
		var name_box := Rect2(to + Vector2(24, -20), Vector2(90, 44))
		var way := _night._way(home, to, [name_box] as Array[Rect2])
		assert_false(Array(way).any(func(p: Vector2) -> bool: return name_box.has_point(p)), "to %s" % to)
		assert_lt(way[12].distance_to(to), 40.0, "and ends at the coin")


func test_start_here_ends_on_our_house() -> void:
	_begin()
	await wait_process_frames(2)
	_night.chosen({"of": "upgrade", "id": "WIRES"}, Vector2(400, 400))
	await wait_process_frames(2)
	assert_has(_night._pencil._marks, "begins")
	var look := _night.look
	assert_lt(look.start_line_to.length(), look.line_off + 4.0, "at the coin")
	assert_gt(look.start_word_at.x - PencilSet.word_size(FirstNight.BEGIN, UiTheme.DISPLAY).x * 0.5 - look.start_line_gap, look.start_line_to.x, "from the word to it")
