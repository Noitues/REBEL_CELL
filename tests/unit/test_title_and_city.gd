extends GutTest
## The way between the title and the city that is the campaign's map (`RunBridge.to_city`, `home_from_city`): the camera ends where the next screen has it,
## and a campaign that is left and taken up that way is the same to the last value. Tier fast.

const HQ := "res://scenes/hq/hq_scene.tscn"
const SLOT := "gut_title_city_map"
const SCREEN := Vector2(1280, 720)

var _holder: Control


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.scene_switching_enabled = false
	RunManager.save_slot = SLOT
	RunManager.delete_slot(SLOT)
	RunManager.reset()
	RunManager.new_campaign(7)
	CityRunMemory.forget()
	CityCampaignMap.forced = true
	_holder = add_child_autofree(Control.new())
	_holder.size = SCREEN


func after_each() -> void:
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


func _page() -> Control:
	var page: Control = load(HQ).instantiate()
	_holder.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await wait_process_frames(3)
	return page


func test_the_flight_ends_where_the_city_page_has_its_camera() -> void:
	var city := TitleCity.new()
	city.open(_holder)
	assert_true(RunBridge.to_city(_holder, city, CityCampaignMap.now().model))
	assert_false(RunBridge.to_city(_holder, city, CityCampaignMap.now().model), "one flight at a time")
	await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, 10.0)
	assert_null(RunBridge.under_way())
	var ended := WorldPose.from(World.of_session().shown())
	var page := await _page()
	assert_eq(page.panel_name, page.CITY_PAGE)
	assert_true(WorldPose.from(World.of_session().shown()).same_as(ended), "no jump between the flight and the page")


func test_it_starts_where_the_title_stands() -> void:
	Motion.force_live = true
	var city := TitleCity.new()
	city.open(_holder)
	var at := WorldPose.from(World.of_session().shown())
	var facts := CityCampaignMap.now().model
	assert_true(WorldPose.from(World.of_session().shown()).same_as(at), "asking for the city moves nothing")
	assert_true(RunBridge.to_city(_holder, city, facts))
	assert_true(WorldPose.from(World.of_session().shown()).same_as(at), "the flight begins at the title")
	Motion.force_live = false
	RunBridge.under_way()._run.complete_motion()
	await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, 10.0)


func test_leaving_and_coming_back_three_times_changes_nothing() -> void:
	RunManager.autosave()
	var before := var_to_str(RunManager.campaign.to_dict())
	for i in 3:
		RunManager.reset()
		assert_true(RunManager.resume())
		var page := await _page()
		assert_eq(var_to_str(RunManager.campaign.to_dict()), before, "the city only looks")
		page.free()
		RunManager.autosave()
	assert_eq(var_to_str(RunManager.campaign.to_dict()), before)


func test_what_was_bought_and_who_is_hurt_come_back() -> void:
	RunManager.campaign.schematics = 500
	var page := await _page()
	page.city_map.round.view.bought.emit("recruit")
	var before := var_to_str(RunManager.campaign.to_dict())
	page.free()
	RunManager.reset()  # the game is closed without another word: what was bought is on the disk
	assert_true(RunManager.resume())
	assert_eq(var_to_str(RunManager.campaign.to_dict()), before)
