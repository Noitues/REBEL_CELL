extends GutTest
## The flight between the title and an open run (A5, P2): it ends exactly where the run's page has its camera, takes only what stands in the World, and
## gives everything back when it is over.

const SCREEN := Vector2(1280, 720)

var _holder: Control
var _driver: BJumpDriver


func before_each() -> void:
	RunWorld.forced = true
	AudioDirector.muted = true
	BJumpDriver.enable()
	_driver = BJumpDriver.new()
	_driver.gs = BCampaignSession.new_campaign(2, null, null, Callable(), true)
	_play_to(BCampaignState.SCREEN_NETRUN)
	_holder = add_child_autofree(Control.new())
	_holder.size = SCREEN


func after_each() -> void:
	RunWorld.forced = false
	AudioDirector.muted = false
	World.of_session().drop_street()


func after_all() -> void:
	World.of_session().get_parent().free()  # it must not stay open without its meshes: the next script gets a new one
	CityMeshes.of_session().close()


## The pilot plays until the campaign is at `screen`.
func _play_to(screen: String) -> void:
	for i in 400:
		if _driver.gs.c.screen == screen:
			return
		_driver.gs.move(_driver.next_move(BJumpDriver.NETRUN_BOSS))
	fail_test("the pilot never came to " + screen)


func _run() -> RunOnStreet:
	return RunOnStreet.of(_driver.gs)


func _city() -> TitleCity:
	var c := TitleCity.new()
	c.open(_holder)
	return c


func test_the_flight_ends_where_the_runs_page_has_its_camera() -> void:
	var city := _city()
	var run := _run()
	var before := BCampaignSave.to_text(BCampaignSave.save(_driver.gs))
	var pages := [0]
	assert_true(RunBridge.down(_holder, city, Vector2(200, 200), run, func() -> void: pages[0] += 1))
	await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, 10.0)
	assert_null(RunBridge.under_way(), "it is gone when it is over")
	assert_eq(pages[0], 1, "the page was asked for once")
	assert_true(city.world.street.is_done(), "nobody arrives before the street stands")
	var there := RunBridge.stand_of(RunWorld.route(run, SCREEN), run, SCREEN)
	assert_true(city.world.shown().same_as(there), "no jump between the flight and the page")
	assert_eq(BCampaignSave.to_text(BCampaignSave.save(_driver.gs)), before, "and the run is as it was")


func test_only_a_run_in_a_street_is_flown_to() -> void:
	var run := _run()
	assert_true(RunBridge.takes(run))
	assert_false(RunBridge.takes(null))
	RunWorld.forced = false
	assert_eq(RunBridge.takes(run), RunWorld.is_on(), "switched off: the old way")
	RunWorld.forced = true
	_play_to(BCampaignState.SCREEN_FIGHT)
	assert_true(RunBridge.takes(_run()), "in a room of the street")
	run.at_their_hq = true
	assert_true(RunBridge.takes(run), "their HQ has the street at its gate")


func test_home_the_camera_stands_at_the_title() -> void:
	var city := _city()
	var run := _run()
	var route := RunWorld.route(run, SCREEN)
	city.world.finish_street()
	city.show_from(RunBridge.stand_of(route, run, SCREEN))
	var path := city.from_run(route.site)
	assert_true((path.last() as WorldPose).same_as(city.title))
	var there := WorldPose.from(city.world.shown())
	var again := TitleCity.new()
	again.open(_holder, null, true)
	assert_true(again.world.shown().same_as(there), "on the way home the title leaves the camera where it is")


func test_a_press_puts_the_slapped_stickers_in_their_places() -> void:
	Motion.force_live = true
	var row: Array[VerbSticker] = []
	for word: String in ["BREACH", "SIMULATE", "OVERTHROW"]:
		var v := VerbSticker.new(word, VerbSticker.Fill.PINK, 48, 0.0)
		_holder.add_child(v)
		row.append(v)
	SlappedOn.play(row)
	Motion.force_live = false
	var s: SlappedOn = row[0].find_children("*", "SlappedOn", true, false)[0]
	assert_true(s.motion_running())
	assert_eq(row[2].modulate.a, 0.0, "not yet seen")
	s.complete_motion()
	assert_false(s.motion_running())
	for v in row:
		assert_eq(v.scale, Vector2.ONE)
		assert_eq(v.modulate.a, 1.0)
