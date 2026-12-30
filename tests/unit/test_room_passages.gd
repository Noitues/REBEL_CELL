extends GutTest
## Storyboard group "rooms" (docs/storyboards/transitions/group_rooms.md): the ways into a room and out of it on the real netrun
## scene. Rules checked: the run's street view is built once and kept; a number key on the way out picks that room at once; a press on
## the way in is used up; an open pause menu holds a way out and never skips it; headless and reduce effects show the end state.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const FRAME := 1.0 / 60.0

var _scene: Control = null


func before_each() -> void:
	RunWorld.refused = true  # this suite is about the old street, which stays for a run the World cannot hold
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
	RunWorld.refused = false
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


## The tint `c` is drawn with: its own and all its parents'.
func _light_on(c: CanvasItem) -> float:
	var k := 1.0
	var n: Node = c
	while n is CanvasItem:
		k *= (n as CanvasItem).modulate.r
		n = n.get_parent()
	return k


const KINDS := {RC.InfilNodeType.REST: "rest", RC.InfilNodeType.CACHE: "cache", RC.InfilNodeType.ROUTER: "router", RC.InfilNodeType.SERVER_RACK: "server_rack",
	RC.InfilNodeType.MAINFRAME: "mainframe"}


## The run enters its first open room, whose type becomes `type` first; returns the room's id.
func _enter(type: int) -> String:
	var id: StringName = RunManager.netrun.available_nodes()[0]
	RunManager.netrun.run.map.get_node(id)["type"] = type
	_scene.street_view.data.rooms()[String(id)]["kind"] = KINDS[type]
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


func test_a_number_key_works_from_the_first_frame_out_of_the_loot() -> void:
	_enter(RC.InfilNodeType.CACHE)
	assert_eq(_scene._shown_screen, "loot")
	Motion.force_live = true
	_scene.proceed_rewards(true)
	assert_eq(_scene.passage.id, "out")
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
	assert_same(WorldPanels.place().node, _scene.passage, "over the flight")
	_play(1.0)
	assert_almost_eq(_scene.passage.elapsed(), at, 0.0001, "the camera stands")
	_scene.open_settings()
	var left := 240  # the panel has a way out of its own; the camera waits for it
	while _scene.passage.held() and left > 0:
		left -= 1
		await get_tree().process_frame
	assert_false(_scene.passage.held(), "the menu is gone")
	_play(0.1)
	assert_gt(_scene.passage.elapsed(), at, "and goes on after it: it was not skipped")


func test_the_camera_path_is_pure_and_ends_square_to_the_wall() -> void:
	var v: StreetRouteView = _scene.street_view
	var id := String(v.run_state()["options"][0])
	var room: Dictionary = v.data.rooms()[id]
	var inside := RoomPath.inside(room, v.rig.pose, 1280.0 / 720.0, 0.97, 1.0)
	assert_eq(RoomPath.at(v.rig.pose, inside, 0.4, 1.7).to_json(), RoomPath.at(v.rig.pose, inside, 0.4, 1.7).to_json())
	assert_almost_eq(RoomPath.at(v.rig.pose, inside, 0.0, 1.7).dist, v.rig.pose.dist, 0.001)
	var wall := Rect2(Vector2.INF, Vector2.ZERO)
	for q: Array in room["back"]:
		var p := v.rig.to_screen([q[0], q[1], float(q[2]) + float(room.get("ground_z", 0.0))], inside)
		wall = Rect2(p, Vector2.ZERO) if not wall.position.is_finite() else wall.expand(p)
	assert_true(wall.encloses(Rect2(Vector2.ZERO, v.rig.size)), "the back wall fills the picture: %s" % wall)


## The room itself is on show behind the page, whole, and no other picture of the city.
func _assert_room_behind() -> void:
	var v: StreetRouteView = _scene.street_alive()
	assert_true(_scene.room_behind(), "the room is the page's place")
	assert_true(_scene.node_backdrop == null or not _scene.node_backdrop.visible, "no second picture of a room over it")
	assert_true(v.is_visible_in_tree())
	assert_false(v.rig.view.covered)
	assert_false(_scene.site_backdrop.visible)
	assert_null(_scene._shop_facade)
	assert_lt(v.rig.pose.dist, 5.0, "the camera stands in it")


func test_the_fight_stands_in_the_room_we_walked_into() -> void:
	Motion.force_live = true
	_enter(RC.InfilNodeType.ROUTER)
	assert_eq(_scene.passage.id, "in_fight")
	_play(0.65)
	var fight: Control = _scene.combat_scene
	var hand: Array = fight._hand_box.get_children().filter(func(c: Node) -> bool: return c is ZineCard)
	assert_gt(hand.size(), 0, "the fight is there before the camera stands")
	assert_eq(hand[0].modulate.a, 0.0, "its hand is not dealt yet")
	_play(3.0)
	assert_null(_scene.passage)
	assert_false(fight._opening_held, "it deals")
	_assert_room_behind()
	assert_false(fight.arena_backdrop.is_visible_in_tree(), "no other place behind the fight")
	assert_false(_scene._panel_glass.visible, "and no pane before the room")
	assert_eq(_scene.street_alive().passage_pool_now(), 1.0, "dark behind the ring")
	var wall: Rect2 = _scene.street_alive().passage_wall()
	assert_almost_eq(wall.size.x, 825.0, 1.0, "the wall is as wide in every room (agreed with group fight)")
	assert_almost_eq(wall.get_center(), Vector2(640, 312), Vector2(1, 1), "and the ring's middle is its middle")


func test_a_skipped_way_in_ends_as_a_played_one() -> void:
	Motion.force_live = true
	_enter(RC.InfilNodeType.ROUTER)
	get_viewport().push_input(_key(KEY_1))
	var v: StreetRouteView = _scene.street_alive()
	var skipped := [v.rig.pose.to_json(), v.modulate, v.passage_pool_now()]
	_scene.passage = RoomPassage.new()
	_scene.add_child(_scene.passage)
	var p: RoomPassage = _scene.passage
	p.ended.connect(func(_s: bool) -> void: _scene.passage = null)
	v.rig.set_pose(v.data.decision_state(v.run_state()["current"], v.run_state()["options"])["pose"])
	p.start(v, String(RunManager.netrun.run.current_node_id), "in_fight")
	_play(3.0)
	assert_eq([v.modulate, v.passage_pool_now()], [skipped[1], skipped[2]])
	assert_almost_eq(v.rig.pose.dist, float(skipped[0]["dist"]), 0.01)


func test_a_way_out_starts_where_the_fight_stood() -> void:
	Motion.force_live = true
	_enter(RC.InfilNodeType.ROUTER)
	_play(3.0)
	var v: StreetRouteView = _scene.street_alive()
	var stood := v.rig.pose.to_json()
	v.passage_begin(String(RunManager.netrun.run.current_node_id), false)
	var now := v.rig.pose.to_json()
	for key: String in ["dist", "yaw", "pitch", "lens", "shift_x", "shift_y"]:
		assert_almost_eq(float(now[key]), float(stood[key]), 0.0001, "no jump: " + key)


func test_a_press_on_the_way_into_a_fight_plays_no_card() -> void:
	Motion.force_live = true
	_enter(RC.InfilNodeType.ROUTER)
	get_viewport().push_input(_key(KEY_1))
	assert_null(_scene.passage)
	assert_not_null(_scene.combat_scene, "the fight is there")
	assert_eq(_scene.combat_scene.selecting, -1, "and no card was picked by that press")
	for c in _scene.combat_scene._hand_box.get_children():
		if c is ZineCard:
			assert_eq((c as ZineCard).modulate.a, 1.0, "the whole hand lies there")


func test_an_elite_stands_alone_in_its_door_and_leaves_no_trace_on_the_fight() -> void:
	Motion.force_live = true
	RunManager.netrun.run.map.get_node(RunManager.netrun.available_nodes()[0])["elite"] = true
	_enter(RC.InfilNodeType.ROUTER)
	assert_eq(_scene.passage.id, "in_elite")
	_play(0.6)
	await get_tree().process_frame
	_play(0.16)
	var fight: Control = _scene.combat_scene
	var foe: WheelView = fight._enemy_views.values()[0]
	assert_gt(foe.scale.x, 1.1, "too big")
	assert_lt(_light_on(fight._player_view), 0.5, "ours is not there yet")
	assert_eq(_light_on(foe), 1.0)
	assert_false(fight.elite_sticker.visible)
	_play(2.0)
	assert_null(_scene.passage)
	assert_eq(foe.scale, Vector2.ONE)
	assert_eq(_light_on(fight._player_view), 1.0)
	assert_true(fight.elite_sticker.visible, "ELITE FIGHT stays")
	assert_true(fight._elite_dimmed.is_empty())


func test_a_rack_and_a_shop_keep_their_room_too() -> void:
	Motion.force_live = true
	_enter(RC.InfilNodeType.SERVER_RACK)
	assert_eq(_scene.passage.id, "in_rack")
	_play(3.0)
	assert_null(_scene.passage)
	assert_not_null(_scene.combat_scene)
	assert_null(_scene.combat_scene.elite_sticker, "a rack is no elite")
	_assert_room_behind()


func test_a_shop_stands_in_its_room_and_its_board_stays_there() -> void:
	Motion.force_live = true
	_enter(RC.InfilNodeType.MAINFRAME)
	assert_eq(_scene.passage.id, "in_shop")
	_play(3.0)
	assert_eq(_scene._shown_screen, "shop")
	_assert_room_behind()
	var board: Control = _scene._panel
	_scene.leave_shop()
	assert_eq(board.get_parent(), _scene.passage, "we leave it lying")
	_play(3.0)
	assert_eq(_scene._shown_screen, "route")


func test_the_way_out_never_jumps_at_its_end() -> void:
	_enter(RC.InfilNodeType.REST)
	Motion.force_live = true
	_scene._node_step(RunManager.netrun.leave_rest())
	var v: StreetRouteView = _scene.street_alive()
	var before: NetrunPose = null
	while _scene.passage != null:
		before = v.rig.pose
		_scene.passage._process(FRAME)
	assert_almost_eq(before.dist, v.rig.pose.dist, v.rig.pose.dist * 0.02)
	assert_almost_eq(float(before.F[0]), float(v.rig.pose.F[0]), 0.5, "it goes to this decision, not to the last one")
	assert_almost_eq(before.yaw, v.rig.pose.yaw, 0.5)


func test_the_loot_stays_lying_in_the_room_while_the_camera_leaves() -> void:
	Motion.force_live = true
	_enter(RC.InfilNodeType.CACHE)
	_play(3.0)
	assert_eq(_scene._shown_screen, "loot")
	_assert_room_behind()
	var loot: Control = _scene._panel
	var v: StreetRouteView = _scene.street_alive()
	_scene.proceed_rewards(true)
	assert_eq(_scene.street_view, v, "no door, no cut: the street page is there at once")
	assert_eq(loot.get_parent(), _scene.passage)
	assert_almost_eq(loot.scale.x, 1.0, 0.001, "where it lay")
	var wall := v.passage_wall()
	_play(0.25)
	assert_almost_eq(loot.scale.x, v.passage_wall().size.x / wall.size.x, 0.001, "it goes with the wall of its room")
	assert_lt(loot.scale.x, 1.0)
	_play(3.0)
	await get_tree().process_frame
	assert_false(is_instance_valid(loot))


func test_a_house_in_the_cameras_way_is_seen_as_hiding_the_room() -> void:
	var room: Dictionary = _scene.street_view.data.rooms().values()[0]
	var f := StreetRoomKit.frame_of(room)
	var inner := RoomPath.inside(room, _scene.street_view.rig.pose, 16.0 / 9.0, 0.97, 1.0)
	var far := NetrunPose.make(inner.F, inner.yaw, 0.0, 30.0, inner.lens)
	var hides := func(away: float, side: float, h: float, bid: String) -> bool:
		var c: Vector2 = Vector2(f["origin"]) - Vector2(f["t"]) * away + Vector2(f["s"]) * side
		var poly := [[c.x - 1.0, c.y - 1.0], [c.x + 1.0, c.y - 1.0], [c.x + 1.0, c.y + 1.0], [c.x - 1.0, c.y + 1.0]]
		return RoomPath.is_hidden(room, [{"bid": bid, "ground": 0.0, "parts": [{"z0": 0.0, "h": h, "poly": poly}]}], far, inner, 1.7)
	assert_true(hides.call(1.5, 0.0, 90.0, "x"))
	assert_false(hides.call(5.0, 9.0, 90.0, "x"), "beside the way in")
	assert_false(hides.call(60.0, 0.0, 90.0, "x"), "behind the camera")
	assert_false(hides.call(-8.0, 0.0, 90.0, "x"), "behind the room")
	assert_false(hides.call(1.5, 0.0, 90.0, String(room["bld"])), "its own house")
	assert_false(hides.call(1.5, 0.0, 0.05, "x"), "a low one")


func test_a_street_nobody_sees_is_drawn_small() -> void:
	var v: StreetRouteView = _scene.street_view
	var whole := v.rig.render_px()
	_enter(RC.InfilNodeType.REST)
	assert_lt(v.rig.render_px().x, whole.x, "headless plays no way in: the street sleeps")
	v.set_asleep(false)
	assert_eq(v.rig.render_px(), whole, "awake it is whole")


func test_a_won_fight_opens_the_door_and_it_stays_open() -> void:
	Motion.force_live = true
	_enter(RC.InfilNodeType.ROUTER)
	_play(3.0)
	var v: StreetRouteView = _scene.street_alive()
	var room := String(RunManager.netrun.run.current_node_id)
	assert_eq(v.rig.room_door_of(room), 0.0, "shut while it is fought for")
	v.win_room()
	assert_eq(v.rig.room_door_of(room), 0.0, "it opens, it is not swapped")
	v._win_tween.custom_step(Motion.seconds(&"room_won") * 0.75)
	assert_between(v.rig.room_door_of(room), 0.05, 0.95, "on its way")
	v._win_tween.custom_step(1.0)
	assert_almost_eq(v.rig.room_door_of(room), 1.0, 0.001)
	assert_eq(v.passage_pool_now(), 0.0, "nothing dark over the store")
	v.passage_begin(room, false)
	assert_almost_eq(v.rig.room_door_of(room), 1.0, 0.001, "open while the camera leaves")
	var at := v.run_state().duplicate()
	v.set_run_state(room, (at["visited"] as Array) + [room], [], false)
	v.passage_end()
	assert_almost_eq(v.rig.room_door_of(room), 1.0, 0.001, "and in the street")


func test_only_a_fight_room_has_a_door_that_opens() -> void:
	_enter(RC.InfilNodeType.REST)
	var v: StreetRouteView = _scene.street_alive()
	var room := String(RunManager.netrun.run.current_node_id)
	v.rig.set_room_door(room, 1.0)
	assert_eq(v.rig.room_door_of(room), 0.0)


func test_nothing_of_a_house_stands_inside_the_room_we_fly_to() -> void:
	Motion.force_live = true
	_enter(RC.InfilNodeType.CACHE)
	var v: StreetRouteView = _scene.street_alive()
	var parts := v.rig._house_part_mats()
	assert_gt(parts.size(), 0, "the houses' strips are found")
	var z: Vector2 = parts[0].get_shader_parameter(&"clear_z")
	assert_gt(z.y, z.x, "the room is kept clear")
	v.wake_on_street()
	assert_eq(parts[0].get_shader_parameter(&"clear_z"), Vector2(), "the street is whole again")
