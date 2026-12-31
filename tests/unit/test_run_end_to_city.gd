extends GutTest
## A run's end joined to the city that is the campaign's map, with the real scenes and the real change between them: won and lost, the
## city takes the last picture over and tells it, the save is safe from the press on, and what waits at our HQ comes after the news.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const SLOT := "gut_run_end_city"
const SCREEN := Vector2(1280, 720)

var _scene: Control = null


func before_each() -> void:
	AudioDirector.muted = true
	CityCampaignMap.forced = true
	CityRunMemory.forget()
	RunManager.scene_switching_enabled = false
	RunManager.save_slot = SLOT
	RunManager.delete_slot(SLOT)
	RunManager.reset()
	RunManager.new_campaign(1)
	var before := CityCampaignMap.now()
	RunManager.start_run()
	CityRunMemory.keep(RunManager.netrun, before)
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	_scene = load(NETRUN).instantiate()
	holder.add_child(_scene)
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await BoundedWait.until(get_tree(), func() -> bool: return _scene.street_view != null and _scene.street_view.rig.is_prepared(), 60.0)


func after_each() -> void:
	if get_tree().current_scene != null:
		get_tree().unload_current_scene()
	if RunBridge.under_way() != null:
		RunBridge.under_way().free()
	CityCampaignMap.forced = false
	CityRunMemory.forget()
	AudioDirector.muted = false
	RunManager.delete_slot(SLOT)
	RunManager.reset()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.scene_switching_enabled = true
	Dialogue.say_awards()
	Fx.hold_saved(false)
	World.of_session().drop_street()


## Ends the run in its next room and waits for the last picture's verb.
func _end(kind: String) -> void:
	var s := RunManager.netrun
	DemoSetup.walk(s, 1)
	DemoSetup.end_run(s, kind)
	RunManager.after_step()
	_scene._show_current()
	await BoundedWait.until(get_tree(), func() -> bool: return _scene.run_end != null and not _scene.run_end.verb.disabled, 20.0)
	assert_true(_scene.run_end.place is EndWorld, "the end stands in the World")


func _press() -> void:
	RunManager.scene_switching_enabled = true
	_scene.run_end.verb.pressed.emit()


## The scene that is there once no bridge is left, or null.
func _next(path: String) -> Node:
	await BoundedWait.until(get_tree(), func() -> bool:
		var now := get_tree().current_scene
		return now != null and now.scene_file_path == path and RunBridge.under_way() == null, 30.0)
	assert_null(RunBridge.under_way(), "nothing of the change is left over the screen")
	var now := get_tree().current_scene
	return now if now != null and now.scene_file_path == path else null


## What a player finds who closes the game now.
func _saved() -> Dictionary:
	return SaveService.load_dict(RunManager.save_path())


func test_a_won_run_goes_up_to_the_city_that_tells_it() -> void:
	var place := CityCampaign.place_of(RunManager.corporation, RunManager.netrun.run.site_id)
	await _end("completed")
	var done := RunManager.campaign.runs_completed
	var stage: RunEndStage = _scene.run_end
	_press()
	assert_true((_saved()["run"] as Dictionary).is_empty(), "the run is over in the save, before the climb")
	assert_eq(int(_saved()["campaign"]["runs_completed"]), done)
	var hq := await _next(RunManager.HQ_SCENE)
	assert_not_null(hq)
	if hq == null:
		return
	assert_eq(hq.panel_name, hq.CITY_PAGE)
	var view: AnswerView = hq.city_map.round.view
	assert_false(CityRunMemory.knows(RunManager.netrun) or CityRunMemory.take(hq.city_map.facts, RunManager.corporation) != null, "what the run changed has been told")
	assert_eq(view.model.heat, RunManager.campaign.heat)
	assert_has(view.model.ours, place)
	assert_true(not is_instance_valid(stage) or not stage.photo.visible, "the photo is the city's")
	assert_null(World.of_session().street, "the street is gone")
	assert_eq(var_to_str(_saved()["campaign"]), var_to_str(JSON.parse_string(JSON.stringify(RunManager.campaign.to_dict()))), "telling it changes nothing")


func test_a_lost_run_goes_up_to_the_city_that_tells_it() -> void:
	var who := RunManager.netrun.run.operative.id
	await _end("died")
	_press()
	assert_true((_saved()["run"] as Dictionary).is_empty())
	var hq := await _next(RunManager.HQ_SCENE)
	assert_not_null(hq)
	if hq == null:
		return
	assert_eq(hq.panel_name, hq.CITY_PAGE)
	assert_null(CityRunMemory.take(hq.city_map.facts, RunManager.corporation), "what the run changed has been told")
	assert_does_not_have(hq.city_map.facts.people, who, "who is DOWN is not at hand any more")


func test_what_the_run_earned_is_said_after_the_news() -> void:
	RunManager.profile.achievements.clear()
	var said: Array[String] = []
	var hear := func(_who: int, text: String) -> void: said.append(text)
	Dialogue.line_spoken.connect(hear)
	await _end("completed")
	Dialogue.say_award("Achievement: earned with it", true)
	Dialogue.say_award("Achievement: earned on the way", false)
	assert_does_not_have(said, "Achievement: earned with it", "Heat is about to be told there")
	assert_has(said, "Achievement: earned on the way")
	_press()
	assert_not_null(await _next(RunManager.HQ_SCENE))
	Dialogue.line_spoken.disconnect(hear)
	assert_has(said, "Achievement: earned with it")
	assert_false(Dialogue.awards_wait)


func test_an_event_our_hq_owes_comes_after_the_news() -> void:
	RunManager.campaign.runs_completed = RunManager.config().hq_event_every_runs - 1
	await _end("completed")
	assert_gt(RunManager.campaign.venue_event_due, -1, "every so many runs our HQ has an event")
	var told := [false]
	_press()
	await BoundedWait.until(get_tree(), func() -> bool:
		var now := get_tree().current_scene
		told[0] = told[0] or now != null and now.scene_file_path == RunManager.HQ_SCENE and now.city_map != null
		return now != null and now.scene_file_path == RunManager.NETRUN_SCENE and RunBridge.under_way() == null, 30.0)
	assert_true(told[0], "the city was there first")
	assert_null(RunBridge.under_way(), "no bridge hangs over the event")
	assert_eq(get_tree().current_scene.scene_file_path, RunManager.NETRUN_SCENE)
	assert_eq(RunManager.netrun.run.kind, NetrunSession.EVENT_KIND)


func test_the_end_of_the_campaign_after_a_run_has_its_page() -> void:
	await _end("died")
	DemoSetup.end_campaign(RunManager.campaign, CampaignState.Outcome.LOST)
	_press()
	var hq := await _next(RunManager.HQ_SCENE)
	assert_not_null(hq)
	if hq != null:
		assert_ne(hq.panel_name, hq.CITY_PAGE, "the campaign's own last page")


func test_an_owed_event_waits_for_the_flight_from_the_title() -> void:
	RunManager.clear_run()
	RunManager.campaign.venue_event_due = TerminalEventData.Venue.HQ_VIEW
	var city := TitleCity.new()
	city.open(_scene.get_parent())
	RunManager.scene_switching_enabled = true
	assert_true(RunBridge.to_city(_scene, city, CityCampaignMap.now().model))
	assert_not_null(await _next(RunManager.NETRUN_SCENE), "CONTINUE never ends on a picture nobody takes away")
