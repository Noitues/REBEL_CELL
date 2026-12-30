extends GutTest
## Storyboard group "rooms" (docs/storyboards/transitions/group_rooms.md): the ways into a room and out of it on the real netrun
## scene. Rules checked: the run's street view is built once and kept; a number key on the way out picks that room at once; a press on
## the way in is used up; an open pause menu holds a way out and never skips it; headless and reduce effects show the end state.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const FRAME := 1.0 / 60.0

var _scene: Control = null


func before_each() -> void:
	Motion.force_live = false
	AudioDirector.muted = true
	RunManager.save_slot = "gut_rooms"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	CityBakeCache.shutdown()
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	_scene = load(NETRUN).instantiate()
	holder.add_child(_scene)
	_scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RunManager.new_campaign(1)
	_scene.start_run(1)
	await get_tree().process_frame
	await get_tree().process_frame


func after_each() -> void:
	Motion.force_live = false
	CityBakeCache.shutdown()
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e


## The run enters its first open room, whose type becomes `type` first; returns the room's id.
func _enter(type: int) -> String:
	var id: StringName = RunManager.netrun.available_nodes()[0]
	RunManager.netrun.run.map.get_node(id)["type"] = type
	_scene.street_view.data.rooms()[String(id)]["kind"] = "rest" if type == RC.InfilNodeType.REST else "cache"
	_scene.enter_node(id)
	return String(id)


func _play(seconds: float) -> void:
	var t := 0.0
	while t < seconds and _scene.passage != null:
		_scene.passage._process(FRAME)
		t += FRAME


func test_the_street_is_built_once_and_kept_behind_a_room() -> void:
	var v: StreetRouteView = _scene.street_view
	assert_eq(_scene.street_alive(), v, "on the street page the kept view is the page's")
	_enter(RC.InfilNodeType.REST)
	assert_null(_scene.passage, "headless: no way in is played")
	assert_null(_scene.street_view, "the street page is left")
	assert_eq(_scene.street_alive(), v, "and its view is kept")
	assert_false(v.visible)
	assert_true(v.rig.view.covered, "a sleeping street draws nothing")
	_scene._node_step(RunManager.netrun.leave_rest())
	assert_eq(_scene.street_view, v, "back on the street: the same view, nothing built again")
	assert_true(v.visible)
	assert_false(v.rig.view.covered)
	assert_eq(v.run_state()["current"], String(RunManager.netrun.run.current_node_id), "on the room just left")
	assert_eq(v.current_view(), StreetRouteRules.View.DECISION)


func test_a_number_key_on_the_way_out_picks_that_room_at_once() -> void:
	_enter(RC.InfilNodeType.REST)
	Motion.force_live = true
	_scene._node_step(RunManager.netrun.leave_rest())
	assert_not_null(_scene.passage, "the way out plays")
	assert_eq(_scene.passage.id, "out")
	_play(0.1)
	get_viewport().push_input(_key(KEY_1))
	assert_null(_scene.passage, "the key ends it in the same frame")
	assert_eq(_scene.street_view.selected_id, String(RunManager.netrun.available_nodes()[0]), "and picks the room")


func test_a_number_key_while_the_door_still_closes_over_the_loot_works_too() -> void:
	_enter(RC.InfilNodeType.CACHE)
	assert_eq(_scene._shown_screen, "loot")
	Motion.force_live = true
	_scene.proceed_rewards(true)
	assert_eq(_scene.passage.id, "out_won")
	assert_null(_scene.street_view, "the loot page is still there")
	get_viewport().push_input(_key(KEY_1))
	assert_null(_scene.passage)
	assert_eq(_scene.street_view.selected_id, String(RunManager.netrun.available_nodes()[0]))


func test_the_way_out_ends_on_the_same_street_as_no_way_out() -> void:
	_enter(RC.InfilNodeType.CACHE)
	Motion.force_live = true
	_scene.proceed_rewards(true)
	_play(3.0)
	var v: StreetRouteView = _scene.street_view
	assert_null(_scene.passage, "it ends by itself")
	var want: NetrunPose = v.data.decision_state(v.run_state()["current"], v.run_state()["options"])["pose"]
	assert_almost_eq(v.rig.pose.dist, want.dist, 0.001)
	assert_almost_eq(float(v.rig.pose.F[0]), float(want.F[0]), 0.001)
	assert_eq([v.overlay.next_k, v.overlay.next_pop, v.overlay.modulate.a, v.modulate], [1.0, 1.0, 1.0, Color.WHITE], "nothing of the way is left on the page")
	assert_eq(_scene._panel_host.modulate.a, 1.0)
	assert_false(v.entry_active, "the mouse works")
	assert_gt(v.rig.room_walked_of(v.run_state()["current"]), 0.0, "the room behind us keeps the lime light")
	assert_eq(v.rig.room_walked_of(v.run_state()["options"][0]), 0.0, "the next one has its own")


func test_a_press_on_the_way_in_only_ends_it() -> void:
	Motion.force_live = true
	_enter(RC.InfilNodeType.REST)
	assert_not_null(_scene.passage, "the way in plays")
	assert_eq(_scene.passage.id, "in_still")
	assert_eq(_scene._shown_screen, "route", "the page waits for the camera")
	get_viewport().push_input(_key(KEY_1))
	assert_null(_scene.passage)
	assert_eq(_scene._shown_screen, "rest", "the room is there")
	assert_eq(RunManager.netrun.run.phase, RunState.Phase.REST, "and the press did nothing else")


func test_an_open_pause_menu_holds_the_way_out() -> void:
	_enter(RC.InfilNodeType.REST)
	Motion.force_live = true
	_scene._node_step(RunManager.netrun.leave_rest())
	_play(0.2)
	var at: float = _scene.passage.elapsed()
	for e in InputMap.action_get_events(&"open_settings"):
		if e is InputEventKey:
			var esc := e.duplicate() as InputEventKey
			esc.pressed = true
			get_viewport().push_input(esc)
			break
	assert_not_null(_scene._settings_panel, "the menu opens")
	_play(1.0)
	assert_almost_eq(_scene.passage.elapsed(), at, 0.0001, "the camera stands")
	_scene.open_settings()
	await get_tree().process_frame
	_play(0.1)
	assert_gt(_scene.passage.elapsed(), at, "and goes on after it: it was not skipped")


func test_the_camera_path_is_pure_and_ends_square_to_the_wall() -> void:
	var v: StreetRouteView = _scene.street_view
	var id := String(v.run_state()["options"][0])
	var room: Dictionary = v.data.rooms()[id]
	var inside := RoomPath.inside(room, v.rig.pose, 1280.0 / 720.0, 0.97, 0.8)
	assert_eq(RoomPath.at(v.rig.pose, inside, 0.4, 1.7).to_json(), RoomPath.at(v.rig.pose, inside, 0.4, 1.7).to_json())
	assert_almost_eq(RoomPath.at(v.rig.pose, inside, 0.0, 1.7).dist, v.rig.pose.dist, 0.001)
	var wall := Rect2(Vector2.INF, Vector2.ZERO)
	for q: Array in room["back"]:
		var p := v.rig.to_screen([q[0], q[1], float(q[2]) + float(room.get("ground_z", 0.0))], inside)
		wall = Rect2(p, Vector2.ZERO) if not wall.position.is_finite() else wall.expand(p)
	assert_true(wall.encloses(Rect2(Vector2.ZERO, v.rig.size)), "the back wall fills the picture: %s" % wall)
