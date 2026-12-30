extends GutTest
## The flight between the title and an open run (A5, P2): it ends exactly where the run's page has its camera, takes only what stands in the World, and
## gives everything back when it is over.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const SLOT := "gut_run_bridge"
const SCREEN := Vector2(1280, 720)

var _holder: Control


func before_each() -> void:
	RunWorld.forced = true
	AudioDirector.muted = true
	RunManager.scene_switching_enabled = false
	RunManager.save_slot = SLOT
	RunManager.delete_slot(SLOT)
	RunManager.reset()
	RunManager.new_campaign(7)
	RunManager.start_run()
	_holder = add_child_autofree(Control.new())
	_holder.size = SCREEN


func after_each() -> void:
	RunWorld.forced = false
	TitleCity.forced = false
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


func _city() -> TitleCity:
	var c := TitleCity.new()
	c.open(_holder)
	return c


func test_the_flight_ends_where_the_runs_page_has_its_camera() -> void:
	var city := _city()
	assert_true(RunBridge.down(_holder, city, Vector2(200, 200)))
	await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, 10.0)
	assert_null(RunBridge.under_way(), "it is gone when it is over")
	var ended := WorldPose.from(city.world.shown())
	assert_true(city.world.street.is_done(), "nobody arrives before the street stands")
	var street := city.world.street
	var page: Control = load(NETRUN).instantiate()
	_holder.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await BoundedWait.until(get_tree(), func() -> bool: return page.street_view != null and page.street_view.rig.is_prepared(), 20.0)
	assert_true(page.street_view is WorldRouteView)
	assert_eq(city.world.street, street, "the page takes the street the flight has built")
	assert_true(city.world.shown().same_as(ended), "no jump between the flight and the page")


func test_only_a_choice_in_the_street_is_flown_to() -> void:
	var s := RunManager.netrun
	assert_true(RunBridge.takes(s))
	assert_false(RunBridge.takes(null))
	RunWorld.forced = false
	assert_eq(RunBridge.takes(s), RunWorld.is_on(), "the old street has its old way")
	RunWorld.forced = true
	s.enter_node(s.available_nodes()[0])
	assert_true(RunBridge.takes(s), "in a room of the street")
	s.run.kind = "boss"
	assert_false(RunBridge.takes(s), "the compound has no street")


func test_home_the_camera_stands_at_the_title() -> void:
	var city := _city()
	var route := RunWorld.route(RunManager.netrun, RunManager.corporation, SCREEN)
	city.world.finish_street()
	city.show_from(RunBridge.stand_of(route, RunManager.netrun, SCREEN))
	var path := city.from_run(route.site)
	assert_true((path.last() as WorldPose).same_as(city.title))
	var there := WorldPose.from(city.world.shown())
	var again := TitleCity.new()
	again.open(_holder, null, true)
	assert_true(again.world.shown().same_as(there), "on the way home the title leaves the camera where it is")



func test_resuming_that_way_changes_nothing_in_the_run() -> void:
	RunManager.autosave()
	var before := var_to_str(RunManager.netrun.run.to_dict())
	assert_true(RunManager.resume())
	assert_true(RunBridge.down(_holder, _city(), Vector2.ZERO))
	await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, 10.0)
	assert_eq(var_to_str(RunManager.netrun.run.to_dict()), before)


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


## P3: the run is left in a room of `type` and taken up again; returns its page.
func _left_in(type: int) -> Control:
	var s := RunManager.netrun
	var id: StringName = s.available_nodes()[0]
	s.run.map.get_node(id)["type"] = type
	s.enter_node(id)
	RunManager.autosave()
	RunManager.reset()
	assert_true(RunManager.resume())
	var page: Control = load(NETRUN).instantiate()
	_holder.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await BoundedWait.until(get_tree(), func() -> bool: return page._panel != null and page.passage == null, 20.0)
	return page


func test_a_fight_is_taken_up_again_in_its_own_room() -> void:
	var page := await _left_in(RC.InfilNodeType.ROUTER)
	assert_not_null(page.combat_scene)
	assert_true(page.room_behind(), "its hall stands behind it, no second picture of a room")
	assert_not_null((page.street_alive() as WorldRouteView).room_now())
	assert_false(page.combat_scene._opening_held, "the hand lies there: nothing is dealt again")


func test_a_rest_is_taken_up_again_in_its_own_room() -> void:
	var page := await _left_in(RC.InfilNodeType.REST)
	assert_true(page.room_behind())
	assert_false(page.entering, "the page stands, it does not come in again")
	page._node_step(RunManager.netrun.leave_rest())
	await get_tree().process_frame
	assert_true(page.street_view is WorldRouteView, "and the way out leads to the street")


func test_the_shops_notes_are_not_written_again() -> void:
	Motion.force_live = true
	var page := await _left_in(RC.InfilNodeType.MAINFRAME)
	Motion.force_live = false
	assert_true(page.room_behind())
	var words: Array[Node] = page._panel.find_children("*", "GreasePencilWord", true, false)
	assert_gt(words.size(), 1)
	for w: GreasePencilWord in words:
		if w.is_visible_in_tree():
			assert_false(w.motion_running())
			assert_eq(w.shown_to, float(w.text.length()), w.text)


func test_a_workshop_and_a_reward_are_taken_up_again_in_their_own_rooms() -> void:
	for type: int in [RC.InfilNodeType.WORKSHOP, RC.InfilNodeType.CACHE]:
		RunManager.new_campaign(7)
		RunManager.start_run()
		var page := await _left_in(type)
		assert_eq(RunManager.netrun.run.phase, RunState.Phase.WORKSHOP if type == RC.InfilNodeType.WORKSHOP else RunState.Phase.REWARD)
		assert_true(page.room_behind(), "its own room")
		assert_false(page.entering)
		page.free()


func test_a_terminals_event_is_taken_up_again() -> void:
	var page := await _left_in(RC.InfilNodeType.TERMINAL)
	assert_eq(RunManager.netrun.run.phase, RunState.Phase.EVENT)
	assert_not_null(page._panel)
	assert_true(page.hud.visible, "the bar is back")
	assert_false(page.words_typing(), "its story is not typed again")


func test_quit_and_resume_twice_writes_the_same_run() -> void:
	var s := RunManager.netrun
	s.enter_node(s.available_nodes()[0])
	RunManager.autosave()
	var before := var_to_str(RunManager.netrun.run.to_dict())
	for i in 2:
		RunManager.reset()
		assert_true(RunManager.resume())
		var page: Control = load(NETRUN).instantiate()
		_holder.add_child(page)
		await BoundedWait.until(get_tree(), func() -> bool: return page._panel != null and page.passage == null, 20.0)
		assert_eq(var_to_str(RunManager.netrun.run.to_dict()), before)
		page.free()
		RunManager.autosave()


## The run's page with its street, in a room of `type`, as a run that was left there opens.
func _in_room(type: int) -> Control:
	var s := RunManager.netrun
	var id: StringName = s.available_nodes()[0]
	s.run.map.get_node(id)["type"] = type
	s.enter_node(id)
	RunManager.autosave()
	var page: Control = load(NETRUN).instantiate()
	_holder.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await BoundedWait.until(get_tree(), func() -> bool: return page.room_behind() and page.passage == null, 20.0)
	return page


func test_out_of_a_room_the_camera_leaves_by_the_window_and_the_run_stays_as_saved() -> void:
	TitleCity.forced = true
	for type: int in [RC.InfilNodeType.ROUTER, RC.InfilNodeType.MAINFRAME]:
		var page := await _in_room(type)
		assert_true(page.room_behind(), "the room stands behind its page")
		var view: WorldRouteView = page.street_alive()
		var inside := WorldPose.from(World.of_session().shown())
		var before := var_to_str(RunManager.netrun.run.to_dict())
		Motion.force_live = true
		assert_true(RunBridge.home(page, view), "a room is no reason to cut")
		var b := RunBridge.under_way()
		assert_true(World.of_session().shown().same_as(inside), "it starts where the camera is")
		assert_false(page.can_process(), "nothing goes on behind the picture")
		b._show_leaving(0.4)
		assert_false(World.of_session().shown().same_as(inside), "and it moves")
		assert_between(view.passage_at(), 0.001, 0.999)
		Motion.force_live = false
		b.complete_motion()
		assert_null(view.room_now(), "the page has let go of the hall")
		assert_true(World.of_session().shown().same_as(view._street_stand), "the camera is in the street")
		assert_eq(view.passage_power_now(), 0.0)
		assert_eq(var_to_str(RunManager.netrun.run.to_dict()), before, "leaving changes nothing in the run")
		await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, 10.0)
		page.free()
		await get_tree().process_frame
		assert_eq(World.of_session().street.find_children("Hall_*", "", true, false).size(), 0, "the hall is gone when the bridge is")
		World.of_session().drop_street()
		RunManager.reset()
		RunManager.new_campaign(7)
		RunManager.start_run()


func test_out_of_an_event_the_street_has_its_light_back_before_the_camera_goes_up() -> void:
	TitleCity.forced = true
	var page := await _in_room(RC.InfilNodeType.TERMINAL)
	var view: WorldRouteView = page.street_alive()
	assert_not_null(view)
	assert_null(view.room_now(), "the event lies over the street")
	assert_gt(view.passage_power_now(), 0.0, "which is dimmed")
	var at := WorldPose.from(World.of_session().shown())
	assert_true(RunBridge.home(page, view))
	RunBridge.under_way().complete_motion()
	assert_eq(view.passage_power_now(), 0.0)
	assert_true(World.of_session().shown().same_as(at), "the camera has not moved for it")
	await BoundedWait.until(get_tree(), func() -> bool: return RunBridge.under_way() == null, 10.0)
