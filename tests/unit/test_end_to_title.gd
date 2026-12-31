extends GutTest
## H7 in the game: the campaign is over on the city (`CampaignEndView`), its file goes home with the camera, and the title keeps the light the end has left
## until another campaign is played. Tier fast.

const HQ := "res://scenes/hq/hq_scene.tscn"
const TITLE := "res://scenes/menu/title_scene.tscn"
const SLOT := "gut_end_to_title"
const SCREEN := Vector2(1280, 720)

var _holder: Control


func before_each() -> void:
	AudioDirector.muted = true
	TitleCity.forced = true
	CityCampaignMap.forced = true
	RunManager.scene_switching_enabled = false
	RunManager.save_slot = SLOT
	RunManager.delete_slot(SLOT)
	RunManager.reset()
	RunManager.new_campaign(7)
	CityRunMemory.forget()
	_holder = add_child_autofree(Control.new())
	_holder.size = SCREEN


func after_each() -> void:
	TitleCity.forced = false
	CityCampaignMap.forced = false
	CityRunMemory.forget()
	AudioDirector.muted = false
	RunManager.delete_slot(SLOT)
	RunManager.reset()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.scene_switching_enabled = true
	Fx.hold_saved(false)
	World.of_session().drop_street()


func after_all() -> void:
	World.of_session().get_parent().free()  # it must not stay open without its meshes: the next script gets a new one
	CityMeshes.of_session().close()


func _page(path: String) -> Control:
	var page: Control = load(path).instantiate()
	_holder.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await wait_process_frames(3)
	return page


func _ended(outcome: CampaignState.Outcome) -> Control:
	DemoSetup.end_campaign(RunManager.campaign, outcome)
	RunManager.autosave()
	var hq := await _page(HQ)
	await BoundedWait.until(get_tree(), func() -> bool: return hq.city_end != null and hq.city_end.file != null and not hq.city_end.file.motion_running(), 10.0)
	return hq


func _burns(id: int) -> bool:
	return World.of_session()._fronts[id].z > 0.0


func test_each_end_opens_its_own_file_over_the_city() -> void:
	var ends := {CampaignState.Outcome.WON: HqCaseFile.End.WON, CampaignState.Outcome.LOST: HqCaseFile.End.LOST, CampaignState.Outcome.ABANDONED: HqCaseFile.End.STOPPED}
	for outcome: CampaignState.Outcome in ends:
		var hq := await _ended(outcome)
		assert_eq(hq.panel_name, hq.END_CITY_PAGE)
		assert_eq(hq.city_end.file.end, ends[outcome])
		assert_true(World.of_session().shown().same_as(hq.city_end.city.far()), "the camera is up there")
		hq.free()


func test_after_a_loss_only_our_light_is_left_for_the_way_home() -> void:
	var hq := await _ended(CampaignState.Outcome.LOST)
	assert_true(_burns(CityViewModel.HOME))
	for id: int in hq.city_end.city.model().sites:
		if id != CityViewModel.HOME:
			assert_false(_burns(id), "district %d" % id)


func test_the_file_goes_home_and_the_light_with_it() -> void:
	var hq := await _ended(CampaignState.Outcome.LOST)
	var file: HqCaseFile = hq.city_end.file
	assert_true(hq._home_from_end())
	var b := file.get_parent() as RunBridge
	assert_not_null(b, "the paper outlives the page")
	assert_eq(b.ending, TitleCity.Ending.LOST)
	var city := TitleCity.new()
	city.ending = b.ending
	city.home_light = b.last_light
	city.open(_holder, b.model, true)
	assert_true(_burns(CityViewModel.HOME), "it still burns when the title takes over")
	file.reparent(_holder)  # no scene changes here, and without one the bridge is gone at once
	var home := [false]
	FileLeaves.start(file, city).landed.connect(func() -> void: home[0] = true)
	await BoundedWait.until(get_tree(), func() -> bool: return home[0], 10.0)
	assert_false(_burns(CityViewModel.HOME), "and is out at home")
	assert_true(World.of_session().shown().same_as(city.title))


func test_the_title_keeps_the_light_of_the_last_campaign() -> void:
	RunManager.autosave()
	assert_eq(load("res://scripts/ui/title_scene.gd").ending_now(), TitleCity.Ending.NONE)
	var want := {CampaignState.Outcome.WON: TitleCity.Ending.WON, CampaignState.Outcome.LOST: TitleCity.Ending.LOST, CampaignState.Outcome.ABANDONED: TitleCity.Ending.LOST}
	for outcome: CampaignState.Outcome in want:
		DemoSetup.end_campaign(RunManager.campaign, outcome)
		RunManager.autosave()
		RunManager.save_slot = SLOT
		var t := await _page(TITLE)
		assert_eq(t.city.ending, want[outcome])
		assert_eq(_burns(CityViewModel.HOME), want[outcome] == TitleCity.Ending.WON)
		t.city.show_from(t.city.core)
		assert_eq(_burns(CityViewModel.HOME), want[outcome] == TitleCity.Ending.WON, "wherever the camera goes")
		assert_true(t.verbs[0].disabled, "a campaign that is over is not gone on with")
		t.free()


func test_a_new_campaign_brings_its_own_light() -> void:
	for ending in [TitleCity.Ending.LOST, TitleCity.Ending.WON]:
		var city := TitleCity.new()
		city.ending = ending
		city.home_light = 0.0
		city.open(_holder)
		city.begins = true
		city.show_from(city.core)
		assert_eq(_burns(CityViewModel.HOME), ending == TitleCity.Ending.WON, "nothing changes on the first picture")
		city.show_from(city.rest)
		assert_true(_burns(CityViewModel.HOME))
		assert_false(_burns(5), "their ground is dark on the map")
		assert_eq(World.of_session().core.ours(), Vector2.ZERO, "the Core is theirs")
		assert_eq(World.of_session()._mats[0].get_shader_parameter(&"front_rest").z, 0.0)


func test_only_a_running_campaign_can_be_gone_on_with() -> void:
	RunManager.autosave()
	assert_eq(RunManager.latest_slot(true), RunManager.latest_slot())
	DemoSetup.end_campaign(RunManager.campaign, CampaignState.Outcome.LOST)
	RunManager.autosave()
	assert_eq(RunManager.latest_slot(), SLOT)
	assert_ne(RunManager.latest_slot(true), SLOT)
