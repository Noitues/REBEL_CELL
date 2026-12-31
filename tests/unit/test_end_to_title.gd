extends GutTest
## H7 in the game: the campaign is over on the city (`CampaignEndView`), its file goes home with the camera, and the title keeps the light the end has left
## until another campaign is played. Tier fast.

const SCREEN := Vector2(1280, 720)

var _holder: Control


func before_each() -> void:
	AudioDirector.muted = true
	TitleCity.forced = true
	_holder = add_child_autofree(Control.new())
	_holder.size = SCREEN


func after_each() -> void:
	TitleCity.forced = false
	AudioDirector.muted = false
	Fx.hold_saved(false)
	World.of_session().drop_street()


func after_all() -> void:
	World.of_session().get_parent().free()  # it must not stay open without its meshes: the next script gets a new one
	CityMeshes.of_session().close()


func _burns(id: int) -> bool:
	return World.of_session()._fronts[id].z > 0.0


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


func test_a_run_taken_up_from_that_title_ends_in_the_usual_light() -> void:
	var world := World.of_session()
	for ending in [TitleCity.Ending.LOST, TitleCity.Ending.WON]:
		var city := TitleCity.new()
		city.ending = ending
		city.home_light = 0.0
		city.open(_holder)
		city.begins = true
		var goal := WorldPose.new(Vector3(20.0, 1.5, 30.0), 90.0, 2.0, 4.0, 50.0)
		var way := city.to_run(4, goal)
		for i in 61:
			city.show_from(way.at(way.seconds() * i / 60.0))
		var had := world._fronts.duplicate()
		var rest: Vector4 = world._mats[0].get_shader_parameter(&"front_rest")
		var next := TitleCity.new()
		next.open(_holder, null, true)
		next.show_from(goal)
		assert_eq(rest, world._mats[0].get_shader_parameter(&"front_rest"), "nobody's ground too")
		assert_eq(rest.w, 0.0)
		for id: int in next.model().sites:
			assert_almost_eq(had[id].z, world._fronts[id].z, 0.01, "district %d is as the title has it when the run is left" % id)


func test_a_runs_end_keeps_its_light_until_the_camera_is_up() -> void:
	var view := CampaignEndView.new()
	_holder.add_child(view)
	var end := RunEndStage.new()
	view._run = CameraRun.new()
	_holder.add_child(end)
	view.add_child(view._run)
	view._keep(end)
	assert_true(end.is_queued_for_deletion(), "nothing flies any more: it is gone at once")
	var bridge := RunBridge._begin(_holder, TitleCity.new())
	var told := [null]
	bridge.brings = RunEndStage.new()
	bridge.add_child(bridge.brings)
	bridge.keeper = func(e: RunEndStage) -> void: told[0] = e
	bridge._cleared()
	assert_eq(told[0], bridge.brings, "who asked for it has it, not the bridge")
	assert_eq(bridge.brings.modulate.a, 0.0)


func test_the_way_up_from_the_title_goes_over_the_roofs() -> void:
	var city := TitleCity.new()
	city.open(_holder)
	var path := city.to_far()
	assert_true((path.at(city.look.to_over) as WorldPose).same_as(city.over))
	assert_true((path.last() as WorldPose).same_as(city.far()))
