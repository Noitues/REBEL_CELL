extends GutTest
## A run on the World in the real netrun scene (storyboard group "rooms"): street, into a fight, out of a rest, next choice; the World is opened once, the hall
## stands behind the page of its room, and nothing of the old city is built.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"

var _scene: Control = null


func before_each() -> void:
	RunWorld.forced = true
	AudioDirector.muted = true
	RunManager.save_slot = "gut_world_run"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	_scene = load(NETRUN).instantiate()
	holder.add_child(_scene)
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RunManager.new_campaign(1)
	_scene.start_run(1)
	await _stands()


func after_each() -> void:
	RunWorld.forced = false
	Motion.force_live = false
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	World.of_session().drop_street()


func _stands() -> void:
	await BoundedWait.until(get_tree(), func() -> bool: return _scene.street_view != null and _scene.street_view.rig.is_prepared(), 60.0)


func _enter(type: int) -> String:
	var id: StringName = RunManager.netrun.available_nodes()[0]
	RunManager.netrun.run.map.get_node(id)["type"] = type
	_scene.street_view.data.rooms()[String(id)]["kind"] = {RC.InfilNodeType.REST: "rest", RC.InfilNodeType.ROUTER: "router", RC.InfilNodeType.TERMINAL: "terminal"}[type]
	_scene.enter_node(id)
	return String(id)


func test_the_street_stands_and_a_fight_is_in_its_hall() -> void:
	assert_true(_scene.street_view is WorldRouteView)
	assert_true(_scene.street_view.rig.is_prepared())
	assert_null(_scene.street_view.rig.view, "no old city")
	var kept: StreetRouteView = _scene.street_view
	_enter(RC.InfilNodeType.ROUTER)
	await get_tree().process_frame
	assert_not_null(_scene.combat_scene)
	assert_true(_scene.room_behind(), "the hall is the fight's place")
	assert_eq(_scene.street_alive(), kept)
	assert_not_null((kept as WorldRouteView).room_now())


func test_out_of_a_room_the_next_choice_stands_on_the_same_street() -> void:
	var kept: StreetRouteView = _scene.street_view
	var id := _enter(RC.InfilNodeType.REST)
	assert_not_null((kept as WorldRouteView).room_now())
	_scene._node_step(RunManager.netrun.leave_rest())
	await get_tree().process_frame
	assert_eq(_scene.street_view, kept, "nothing is built again")
	assert_null((kept as WorldRouteView).room_now(), "the hall is gone, the bay is back")
	assert_eq(kept.run_state()["current"], id)
	assert_true(World.of_session().shown().same_as((kept.data as WorldRouteData).decision_state(id, kept.run_state()["options"])["stand"]))
	var opt := String(kept.run_state()["options"][0])
	kept.select(opt)
	assert_eq(String(_scene._route_selected), opt)


## The way home from a lost fight: the end starts in the hall of the fight, goes out to the front, and gives everything back.
func test_an_event_lies_over_the_street_and_no_other_city_comes() -> void:
	var before := World.of_session().shown()
	_enter(RC.InfilNodeType.TERMINAL)
	await get_tree().process_frame
	assert_eq(_scene._shown_screen, "event")
	var kept := _scene.street_alive() as WorldRouteView
	assert_true(kept.visible, "the street stands behind the page")
	assert_null(kept.room_now(), "the camera is still in the street")
	assert_true(World.of_session().shown().same_as(before), "and has not moved")
	assert_false(_scene.background.on_blurred_city() or _scene.site_backdrop.visible or _scene.site_dim.visible, "no second city")
	assert_true(_scene.node_backdrop == null or not _scene.node_backdrop.visible, "no picture of a room")
	assert_almost_eq(kept.passage_power_now(), float(StreetRouteConfigData.shipped().passages["in_page"]["cut"]), 0.001, "only the event's room keeps its light")
	RunManager.netrun.run.phase = RunState.Phase.MAP
	_scene._show_current()
	assert_eq(_scene.street_view, kept)
	assert_eq([kept.passage_power_now(), kept.modulate, kept.overlay.modulate.a], [0.0, Palette.NO_TINT, 1.0], "the street has its light and its pencil back")


func test_a_resumed_event_lies_over_the_street_too() -> void:
	_enter(RC.InfilNodeType.TERMINAL)
	await get_tree().process_frame
	_scene._panel.free()
	_scene._panel = null
	_scene._drop_kept_street()
	await get_tree().process_frame
	assert_true(await _scene._resume_in_room())
	assert_eq(_scene._shown_screen, "event")
	assert_true(_scene.room_behind())
	assert_null((_scene.street_alive() as WorldRouteView).room_now())
	assert_false(_scene.background.on_blurred_city() or _scene.site_backdrop.visible, "no second city")


func test_an_events_fight_goes_in_at_its_window() -> void:
	_enter(RC.InfilNodeType.TERMINAL)
	await get_tree().process_frame
	var fight := EventFightData.new()
	fight.enemy_id = &"collections_agent"
	RunManager.netrun._start_event_fight(fight)
	_scene._show_current()
	await get_tree().process_frame
	assert_not_null(_scene.combat_scene)
	var hall := (_scene.street_alive() as WorldRouteView).room_now()
	assert_not_null(hall, "the hall behind the terminal's window")
	assert_true(World.of_session().shown().same_as(hall.ring_pose(_scene.size.x / _scene.size.y)), "the camera stands where the ring hangs")


func test_a_lost_fight_ends_in_its_hall_then_before_its_house() -> void:
	var id := _enter(RC.InfilNodeType.ROUTER)
	await get_tree().process_frame
	var hall: WorldRoom = (_scene.street_alive() as WorldRouteView).room_now()
	var behind: StreetRouteView = _scene.street_alive()
	behind.passage_power(0.8)  # as the way in leaves it where it is played
	behind.passage_pool(1.0)
	assert_almost_eq(behind.passage_power_now(), 0.8, 0.001)
	_scene._demo_combat_end("lose")
	await BoundedWait.until(get_tree(), func() -> bool: return _scene.run_end != null, 8.0)
	var stage: RunEndStage = _scene.run_end
	var place := stage.place as EndWorld
	assert_not_null(place)
	if place == null:
		return
	assert_eq(place.room, hall, "the same hall, nothing is built again")
	assert_eq(place.room_id, hall.id)
	assert_eq(String(RunManager.netrun.run.current_node_id), id)
	assert_eq(place.row(), &"down_room")
	var ground := (_scene.street_view as WorldRouteView).ground()
	assert_eq([ground.room_walked_of(id), ground.room_door_of(id)], [0.0, 0.0], "a lost room is not ours, its door is shut")
	var world := World.of_session()
	stage.seek(0.0)
	assert_true(world.shown().same_as(hall.ring_pose(_scene.size.x / _scene.size.y)), "the camera is still in the room")
	stage.go_on()
	await get_tree().process_frame
	assert_true(is_instance_valid(hall), "the hall stands until the end is over")
	assert_almost_eq(stage.clock(), RunEndLookData.shipped().length(&"down_room"), 0.001)
	var front := world.shown()
	assert_gt(front.wide, hall.ring_pose(_scene.size.x / _scene.size.y).wide * 2.0, "out before the house")
	var view := _scene.street_view as WorldRouteView
	assert_eq([view.passage_power_now(), view.passage_pool_now(), view.modulate], [0.0, 0.0, Palette.NO_TINT], "nothing of the fight's dark lies over the street")
	stage.seek(stage.clock() - 0.001)
	stage.complete_motion()
	assert_true(world.shown().same_as(front), "played or skipped: one end")
	stage.verb.pressed.emit()
	await BoundedWait.until(get_tree(), func() -> bool: return _scene.run_end == null, 5.0)
	await get_tree().process_frame
	assert_false(is_instance_valid(hall), "the hall is gone")
	assert_gt(world.shown().wide, front.wide * 2.0, "the camera is over the city")


func test_a_won_run_ends_in_its_last_room() -> void:
	RunManager.netrun.run.phase = RunState.Phase.MAP
	var id := _enter(RC.InfilNodeType.ROUTER)
	await get_tree().process_frame
	var run := RunManager.netrun.run
	run.outcome = RunState.Outcome.COMPLETED
	run.phase = RunState.Phase.ENDED
	_scene._show_current()
	await BoundedWait.until(get_tree(), func() -> bool: return _scene.run_end != null, 8.0)
	var place := _scene.run_end.place as EndWorld
	assert_not_null(place)
	if place == null:
		return
	assert_eq(place.row(), &"taken_room")
	assert_eq(place.room_id, String(_scene.street_view.data.rooms()[id]["bay"]))
	assert_true(place.home_box().has_area(), "the house is on the screen")


func test_a_run_the_street_cannot_hold_keeps_the_old_street() -> void:
	assert_true(bool(StreetRouteConfigData.shipped().world["on"]), "runs are played in the World")
	var s := RunManager.netrun
	assert_true(_scene._route_of(s) is WorldRouteData)
	# More rooms in one step than any house has floors.
	var layer := s.run.map.nodes_in_layer(2)
	for i in 60:
		var n: Dictionary = (layer[0] as Dictionary).duplicate(true)
		n["index"] = layer.size()
		n["id"] = MapGraph.make_id(2, layer.size())
		layer.append(n)
	assert_ne(RunWorld.route(s, RunManager.corporation, Vector2(1280, 720)).error, "", "it says that it does not fit")
	assert_false(_scene._route_of(s) is WorldRouteData, "the run is played on the old street")


func test_grid_view_goes_up_to_the_city_and_back_to_the_same_choice() -> void:
	var kept: WorldRouteView = _scene.street_view
	var run := RunManager.netrun.state_hash()
	var campaign := RunManager.campaign.state_hash()
	var room := String(RunManager.netrun.available_nodes()[-1])
	kept.select(room)
	kept.rig.complete_move()
	var stood := World.of_session().shown()
	(_scene._panel.find_child("GridZoom", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var up: RunCityLook = _scene.city_look
	assert_not_null(up)
	assert_false(_scene._grid_zoomed, "no other city")
	assert_gt(World.of_session().shown().wide, stood.wide * 10.0, "over the city")
	assert_false(_scene._panel_host.visible)
	assert_false(kept.overlay.visible)
	assert_true(up.view.visible)
	assert_null(up.view.verb, "no JACK IN")
	assert_false(up.view.hand.visible, "nobody to send")
	assert_eq(up.view.choice.site, CityCampaign.place_of(RunManager.corporation, RunManager.netrun.run.site_id), "the run's own place")
	get_viewport().push_input(_key(KEY_1))
	await get_tree().process_frame
	assert_eq(_scene.city_look, up, "a number picks no room from up here")
	assert_eq(RunManager.netrun.state_hash(), run)
	get_viewport().push_input(_key(KEY_ESCAPE))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_null(_scene.city_look)
	assert_false(_scene.panels.standing(), "Esc only dives back")
	assert_eq(_scene.street_view, kept, "the same street")
	assert_eq(kept.selected_id, room, "the same choice")
	assert_almost_eq(World.of_session().shown().wide, stood.wide, 0.01)
	assert_true(_scene._panel_host.visible)
	assert_true(kept.overlay.visible)
	assert_eq(RunManager.netrun.state_hash(), run, "only looked at")
	assert_eq(RunManager.campaign.state_hash(), campaign)


func test_a_click_over_the_city_dives_back() -> void:
	_scene.look_at_city()
	await get_tree().process_frame
	await get_tree().process_frame
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(640, 400)
	press.global_position = press.position
	get_viewport().push_input(press, true)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_null(_scene.city_look)


func test_another_window_size_over_the_city_gives_the_street_back() -> void:
	var stood := World.of_session().shown()
	_scene.look_at_city()
	await get_tree().process_frame
	await get_tree().process_frame
	(_scene.get_parent() as Control).size = Vector2(1600, 900)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_null(_scene.city_look)
	assert_true(_scene.street_view.overlay.visible)
	assert_lt(World.of_session().shown().wide, stood.wide * 3.0, "in the street")


func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e


func test_a_press_on_the_way_in_only_ends_it() -> void:
	Motion.force_live = true
	_enter(RC.InfilNodeType.REST)
	assert_not_null(_scene.passage, "the way in plays")
	get_viewport().push_input(_key(KEY_1))
	assert_null(_scene.passage)
	assert_eq(_scene._shown_screen, "rest", "the room is there")
	assert_eq(RunManager.netrun.run.phase, RunState.Phase.REST, "and the press did nothing else")
	assert_eq((_scene.street_alive() as WorldRouteView).passage_power_now(), 0.0, "the room stands in all of its light, as after the whole way")


func test_a_number_key_on_the_way_out_picks_that_room_at_once() -> void:
	_enter(RC.InfilNodeType.REST)
	Motion.force_live = true
	_scene._node_step(RunManager.netrun.leave_rest())
	assert_not_null(_scene.passage, "the way out plays")
	_scene.passage._process(0.1)
	get_viewport().push_input(_key(KEY_1))
	assert_null(_scene.passage, "the key ends it in the same frame")
	assert_eq(_scene.street_view.selected_id, String(RunManager.netrun.available_nodes()[0]), "and picks the room")


func test_an_open_pause_menu_holds_the_way_out() -> void:
	_enter(RC.InfilNodeType.REST)
	Motion.force_live = true
	_scene._node_step(RunManager.netrun.leave_rest())
	_scene.passage._process(0.2)
	var at: float = _scene.passage.elapsed()
	_scene.open_settings()
	assert_not_null(_scene._settings_panel, "the menu opens")
	_scene.passage._process(1.0)
	assert_almost_eq(_scene.passage.elapsed(), at, 0.0001, "the camera stands")
	_scene.open_settings()


func test_nothing_lies_on_a_street_that_is_not_built_yet() -> void:
	_scene.street_view.free()
	_scene.street_view = null
	_scene._street_data = null
	World.of_session().drop_street()
	_scene._show_current()
	assert_false(_scene.street_view.rig.is_prepared())
	assert_false(_scene.street_view.overlay.visible, "no frames and no pencil on bare walls")
	assert_eq(_scene._panel_host.modulate.a, 0.0, "nor the page beside them")
	await _stands()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(_scene.street_view.overlay.visible)
	assert_eq(_scene._panel_host.modulate.a, 1.0)
