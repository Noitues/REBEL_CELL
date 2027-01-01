extends GutTest
## The run's street on the World (storyboard group "rooms"): the run's graph stands in the street's bays, the player's rules are the old street's, one camera
## goes from the street into the hall and back. Headless: the end states and the poses.

const Lab := preload("res://tools/transition_lab/world_route_lab.gd")
const SITE := 1

var _world: World
var _view: WorldRouteView


func before_all() -> void:
	_world = World.of_session()
	RunWorld._open(_world, Vector2(1280, 720))
	_world.prepare_street(SITE, 7, WorldRouteData.kinds_of(Lab.graph()))
	_world.street.finish()
	_world._joined()


func after_all() -> void:
	_world.drop_street()


func before_each() -> void:
	var data := WorldRouteData.of_graph(_world, SITE, Lab.graph(), "solace")
	assert_eq(data.error, "")
	var host := Control.new()
	add_child_autofree(host)
	host.size = Vector2(1280, 720)
	_view = WorldRouteView.new()
	host.add_child(_view)
	_view.setup(data, null, "L2_1", ["L1_0", "L2_1"], ["L3_0", "L3_1", "L3_2"])
	_view.rig._process(0.0)


func test_every_node_has_a_bay_of_its_own() -> void:
	var bays := {}
	for id: String in _view.data.rooms():
		bays[_view.data.rooms()[id]["bay"]] = id
	assert_eq(bays.size(), 18)
	assert_eq(_view.data.rooms()["L1_0"]["bay"], "r0_1", "a room alone in its step is in the middle")
	assert_true(_view.rig.is_prepared())


func test_no_front_hides_the_back_wall_of_a_room() -> void:
	for id: String in _view.data.rooms():
		var bay: MeshInstance3D = _world.street.fronts.rooms[_view.data.rooms()[id]["bay"]]
		var skin := bay.get_parent().get_node("bld_" + String(_view.data.rooms()[id]["bld"])) as MeshInstance3D
		var box := bay.mesh.get_aabb()
		var hidden := 0
		var tris := skin.mesh.generate_triangle_mesh()
		for i in 15:
			var at := Vector2(box.position.x + box.size.x * (i % 5 + 0.5) / 5.0, box.position.y + box.size.y * (i / 5 + 0.5) / 3.0)
			if not tris.intersect_segment(Vector3(at.x, at.y, box.end.z), Vector3(at.x, at.y, box.position.z)).is_empty():
				hidden += 1
		assert_lt(hidden, 5, "%s: a pipe may cross it, a wall may not (%d of 15)" % [id, hidden])


func test_what_can_be_chosen_is_in_the_free_part_of_the_picture() -> void:
	for id: String in ["L2_1", "L3_0", "L3_1", "L3_2"]:
		assert_true(_view.overlay.usable.encloses(_view.rig.room_box_px(id)), "%s %s in %s" % [id, _view.rig.room_box_px(id), _view.overlay.usable])


func test_number_keys_choose_at_once() -> void:
	watch_signals(_view)
	var k := InputEventKey.new()
	k.keycode = KEY_2
	k.pressed = true
	_view._unhandled_key_input(k)
	assert_signal_emitted_with_parameters(_view, "node_selected", ["L3_1"])


func test_shutters_are_down_where_the_run_cannot_go() -> void:
	var up := func(id: String) -> float: return (_view.ground().shutters as WorldShutters).up_of(_view.data.rooms()[id]["bay"])
	for id: String in ["L1_0", "L2_1", "L3_0", "L3_1", "L3_2"]:
		assert_eq(up.call(id), 1.0, id)
	for id: String in ["L2_0", "L4_1", "L8_0"]:
		assert_lt(up.call(id), 0.5, id)


func test_the_shutters_come_down_one_after_another() -> void:
	var some := WorldShutters.new(_world.street, {})
	assert_eq(some.up_of("r7_1"), 1.0, "rolled up when the street comes into sight")
	for i in 3:
		some.roll(0.05, false)
	assert_lt(some.up_of("r0_0"), 1.0, "the first falls")
	assert_eq(some.up_of("r7_1"), 1.0, "the last still waits")
	var rest := WorldShutters.new(_world.street, {})
	rest.roll(0.0, true)
	for i in 60:
		some.roll(0.05, false)
	for bay: String in _world.street.fronts.rooms:
		assert_eq(some.up_of(bay), rest.up_of(bay), "both end shut: " + bay)
	some.clear()
	rest.clear()


func test_the_bloom_overgrows_what_its_front_has_passed() -> void:
	var b := BloomState.new()
	b.enabled = true
	b.front_milli = 1500
	b.layer_milli = 3000
	var cfg := load("res://content/config/campaign_config.tres") as CampaignConfigData
	var look := _view.set_bloom(b, cfg)
	assert_eq(look["strength"], 1.0)
	assert_eq(look["band"], int(BloomRules.band_for_gap(1500, cfg)))
	var passed := func(id: String) -> bool: return _view.ground().bloom.has_passed(_view.data.rooms()[id]["u"])
	assert_true(passed.call("L1_0"), "behind the front")
	assert_false(passed.call("L4_1"), "ahead of it")
	b.front_milli = 4500
	_view.set_bloom(b, cfg)
	assert_false(passed.call("L4_1"), "it creeps there")
	_view.rig._process(0.05)
	assert_true(passed.call("L4_1"), "without motion it is there at once")
	b.enabled = false
	assert_eq(_view.set_bloom(b, cfg)["strength"], 0.0, "another corporation has none")
	assert_false(passed.call("L1_0"))


func test_the_way_into_a_fight_ends_where_the_ring_hangs() -> void:
	_view.passage_begin("L3_1", true, {"ring": true})
	_view.passage_camera(1.0)
	var wall := _view.passage_wall()
	assert_almost_eq(wall.size.x, 825.0, 2.0)
	assert_almost_eq(wall.get_center().x, 640.0, 1.0)
	assert_almost_eq(wall.get_center().y, 312.0, 1.0)


func test_an_event_has_its_window_beside_its_page_and_the_camera_stays_outside() -> void:
	var plan: Dictionary = StreetRouteConfigData.shipped().passages["in_page"]
	for id: String in ["L3_0", "L3_1"]:
		var stood := _world.shown()
		_view.passage_begin(id, true, plan)
		assert_true(_world.shown().same_as(stood), "nothing has moved yet")
		_view.passage_camera(1.0)
		assert_null(_view.room_now(), "it does not go in")
		assert_almost_eq(_world.shown().wide, stood.wide, 0.001, "as far away as before")
		var at := _view.room_uv(id)
		assert_almost_eq(at.x, float(plan["room_at"]["x"]), 0.01)
		assert_almost_eq(at.y, float(plan["room_at"]["y"]), 0.01)
		_view.passage_camera(0.0)
		_view.passage_end()


func test_the_camera_never_jumps_on_the_way_in() -> void:
	_view.passage_begin("L3_1", true, {"ring": true})
	var last := _world.shown()
	var most := 0.0
	for i in 201:
		_view.passage_camera(i / 200.0)
		var now := _world.shown()
		most = maxf(most, absf(log(now.wide / last.wide)))
		last = now
	assert_lt(most, 0.06, "no step is more than 6 percent nearer than the one before")


func test_the_hall_stands_until_the_street_is_back_and_a_won_door_stays_open() -> void:
	_view.passage_begin("L3_1", true, {"ring": true})
	_view.passage_end()
	assert_not_null(_view.room_now())
	assert_false((_world.street.fronts.rooms[_view.room_now().id] as Node3D).visible, "the shallow bay gives way")
	_view.win_room()
	assert_eq(_view.rig.room_door_of("L3_1"), 1.0)
	_view.passage_begin("L3_1", false)
	assert_not_null(_view.room_now(), "it still stands on the way out")
	_view.passage_end()
	assert_null(_view.room_now())
	assert_true((_world.street.fronts.rooms["r2_1"] as Node3D).visible)


func test_from_inside_a_hall_the_city_is_not_drawn_and_is_there_again_outside() -> void:
	var stood := _world.shown()
	var hall := WorldRoom.behind(_world.street, "r2_1", RoomMaterial.FIGHT_KIND, false, "solace")
	hall.open_in(_world)
	for pose: WorldPose in [hall.whole_pose(16.0 / 9.0), hall.ring_pose(16.0 / 9.0)]:
		_world.show_from(pose)
		assert_eq(_world._eye.cull_mask, World.EVERYTHING & ~World.CITY, "its walls are all there is to see")
	assert_eq(hall.hall.layers & World.CITY, 0, "the hall itself is no city")
	assert_eq((_world.street.houses.get_child(0) as VisualInstance3D).layers, World.CITY)
	_world.show_from(hall.window_pose(16.0 / 9.0, 1.2))
	assert_eq(_world._eye.cull_mask, World.EVERYTHING, "before the window the whole street is seen")
	_world.show_from(hall.whole_pose(16.0 / 9.0))
	hall.leave()
	assert_eq(_world._eye.cull_mask, World.EVERYTHING, "no hall, no walls")
	_world.show_from(stood)


func test_a_room_at_rest_shows_its_own_place_through_its_wall() -> void:
	var rest: Dictionary = StreetRouteConfigData.shipped().passages["common"]["hall"]["at_rest"]
	for kind: String in rest:
		var hall := WorldRoom.behind(_world.street, "r2_1", kind, false, "solace")
		assert_not_null(hall, kind)
		hall.show_sign("a visit", Vector2i(1280, 720))
		assert_eq(hall.sign != null, kind == "mainframe", "only the shop has the sign: " + kind)
		assert_eq(hall.get_node_or_null(^"Shop") != null, kind == "mainframe")
		var word: RoomPicture = null
		for c in hall.get_children():
			word = c if c.name == &"Word" else word
		assert_eq(word != null, kind == "cache", "OURS NOW stands on the cache's wall: " + kind)
		hall.free()


func test_a_fights_lock_hangs_in_the_hall_where_the_ring_is_drawn() -> void:
	var cfg: Dictionary = StreetRouteConfigData.shipped().rooms["lock"]
	var plan: Dictionary = StreetRouteConfigData.shipped().passages["in_fight"]
	var lock := RoomLock.hang(_view, "L3_1", plan, 2)
	assert_not_null(lock)
	assert_eq(lock.get_parent(), _view.room_now(), "it goes with its hall")
	var whole := _view.room_now().hall.mesh
	_view.passage_begin("L3_1", true, plan)
	_view.passage_camera(1.0)
	assert_eq(_view.room_now().hall.mesh, whole, "the way in keeps the hall it hangs in")
	var at := lock.ring_px()
	assert_almost_eq(float(at["radius"]), float(cfg["ring_px"]), 1.0)
	assert_almost_eq((at["center"] as Vector2).x, 640.0, 1.0)
	assert_almost_eq((at["center"] as Vector2).y, 312.0, 1.0)
	lock.hold_light()
	var mat: ShaderMaterial = _view.room_now().hall.material_override
	var rest := float(mat.get_shader_parameter(&"energy"))
	lock.put(LockTake.rest(cfg["take"]))
	assert_almost_eq(float(mat.get_shader_parameter(&"energy")), rest, 0.001, "at rest the lock leaves the hall its light")
	lock.put(LockTake.won(cfg["take"], LockTake.won_seconds(cfg["take"])))
	assert_almost_eq(float(mat.get_shader_parameter(&"energy")), rest * float(cfg["take"]["won_level"]), 0.001, "an open store shines past a hall's most")
	assert_gt(float(lock.parted_px()["by"]), 200.0, "the halves have gone with the leaves")
	for box in lock.loot_px(3):
		assert_true(Rect2(0, 0, 1280, 720).encloses(box))
	_view.passage_begin("L3_1", false)
	_view.passage_end()
	assert_null(_view.room_now())
	await get_tree().process_frame
	assert_false(is_instance_valid(lock), "the lock is gone with it")


func test_the_way_into_a_fight_shows_the_room_before_the_ring_shuts() -> void:
	for way: String in ["in_fight", "in_elite", "in_rack"]:
		var plan: Dictionary = StreetRouteConfigData.shipped().passages[way]
		assert_gte(float(plan["shut"][0]) - float(plan["camera"][1]), 0.14, way + ": the camera stands in the lit room first")
		assert_gte(float(plan["page"]), float(plan["shut"][1]), way + ": the page comes on the shut lock")
		assert_gte(float(plan["dim"][0]), float(plan["shut"][0]), way + ": the light stays until the ring shuts")
	var lock := RoomLock.hang(_view, "L3_1", StreetRouteConfigData.shipped().passages["in_fight"])
	var hall := _view.room_now()
	var mat: ShaderMaterial = hall.hall.material_override
	assert_ne(mat.get_shader_parameter(&"tint"), Palette.NO_TINT, "the room stands in the corporation's colour")
	var ring := lock.find_child("LeafLeft", true, false).get_child(-1) as MeshInstance3D
	assert_eq((ring.material_override as ShaderMaterial).get_shader_parameter(&"window_half"), mat.get_shader_parameter(&"window_half"), "the ring too is seen through the window only")
	lock.shut(0.0)
	var wide := float(mat.get_shader_parameter(&"door_open"))
	assert_gt(wide, 0.2)
	hall.set_door(0.0)
	assert_eq(float(mat.get_shader_parameter(&"door_open")), wide, "the lock alone moves the door it hangs on")
	lock.shut(1.0)
	assert_eq(float(mat.get_shader_parameter(&"door_open")), 0.0)
	lock.take_down()
	assert_false(hall.has_lock)
	_view.passage_end()


func test_every_room_to_choose_says_what_it_is() -> void:
	var words := _view.overlay.get_node(^"RoomWords") as RoomWords
	var options: Array = _view.run_state()["options"]
	assert_gt(options.size(), 0)
	for id: String in options:
		assert_has(words.on_show(), id)
	assert_eq(_view.overlay.tags, {}, "no tag says it a second time")
	assert_false(_view.overlay.target_said, "the last room cannot be chosen yet: the pencil says it")
	assert_eq(RoomWords.word_of("fight"), "FIGHT")
	assert_eq(RoomWords.word_of("rest"), "REST")


func test_words_shrink_where_the_rooms_stand_close() -> void:
	var words := _view.overlay.get_node(^"RoomWords") as RoomWords
	assert_eq(words._room_for([] as Array[String]), 1.0)
	var ids: Array[String] = []
	for id: String in _view.run_state()["options"]:
		if _view.overlay.sticker_pos(id).is_finite():
			ids.append(id)
	var k := words._room_for(ids)
	assert_between(k, RoomWords.LEAST, 1.0)
	if not ids.is_empty():
		assert_eq(words._room_for([ids[0], ids[0]] as Array[String]), RoomWords.LEAST, "two rooms in one place: as small as words get")


func test_every_campaign_site_has_a_stretch_of_street_of_its_own() -> void:
	var seen := {}
	for chain: String in ["A", "B", "C", "D", "E"]:
		for tier in range(1, 4):
			var there := CityCampaign.place_of(chain + str(tier))
			assert_false(there.x in [CityViewModel.HOME, CityViewModel.THEIRS])
			assert_gte(_world.layer.street_of(there.x, there.y).x, 0, "%s%d has a street" % [chain, tier])
			assert_false(seen.has(there), "%s%d and %s" % [chain, tier, seen.get(there)])
			seen[there] = chain + str(tier)


func test_the_street_chooses_houses_that_hold_every_room_of_the_run() -> void:
	var need := PackedInt32Array([4, 4, 4, 4, 4, 4, 2])  # the most rooms the rules give a step, all the way
	var kinds := {}
	for step in need.size():
		for lane in need[step]:
			kinds["r%d_%d" % [step, lane]] = {"kind": "router", "elite": false}
	assert_eq(WorldStreetPlan.needs(kinds), need)
	var look: Dictionary = StreetRouteConfigData.shipped().world
	var city := RaidBoardCity.read(String(look["city"]))
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(look["districts"])))
	for s: Dictionary in d["sites"]:
		if int(s["id"]) != 3:
			continue
		var which := _world.layer.streets[3]
		var plan := WorldStreetPlan.of(city, which.x, Vector2(s["x"], s["y"]), 420.0, 0.1, which.y == 1)
		var rooms := plan.rooms(8, StreetR2OneCity.floor_bu(), 0.12, need)
		for id: String in kinds:
			assert_true(rooms.has(id), id)
		for k in range(1, plan.columns.size()):
			assert_gt(float(plan.columns[k]["u"]), float(plan.columns[k - 1]["u"]), "left to right")


func test_the_word_target_lies_on_no_room_one_can_choose() -> void:
	var ink: StreetRouteOverlay = _view.overlay
	var rooms: Array[Rect2] = []
	for id: String in ink.state["options"]:
		rooms.append(_view.rig.room_box_px(id))
	assert_gt(rooms.size(), 0)
	var at := rooms[0].get_center()
	var mark := Rect2(at - Vector2(40, 20), Vector2(80, 40))
	var by := ink._clear_of_rooms(mark, true)
	assert_ne(by, Vector2.ZERO, "it lay on a room")
	assert_eq(by.x, 0.0, "along its edge")
	assert_false(rooms.any(func(b: Rect2) -> bool: return b.intersects(Rect2(mark.position + by, mark.size))))


func test_the_word_target_leaves_a_shut_window_too_where_it_can() -> void:
	var ink: StreetRouteOverlay = _view.overlay
	var shut: Array[Rect2] = []
	for id: String in ink.data.rooms():
		var window := _view.rig.room_box_px(id)
		if not (ink.state["options"] as Array).has(id) and window.position.is_finite() and ink.usable.encloses(window):
			shut.append(window)
	assert_gt(shut.size(), 0, "one is in sight, else this proves nothing")
	var mark := Rect2(shut[0].get_center() - Vector2(40, 20), Vector2(80, 40))
	var by := ink._clear_of_rooms(mark, true)
	assert_false(shut.any(func(b: Rect2) -> bool: return b.grow(-mark.size.x * StreetRouteOverlay.SHUT_EDGE).intersects(Rect2(mark.position + by, mark.size))))
	assert_lte(absf(by.y), mark.size.y * 0.25 * StreetRouteOverlay.SHUT_TRIES * 0.5, "and stays near")


func test_the_street_rises_until_the_rooms_on_offer_are_below_the_signs_at_the_top() -> void:
	var data := _view.data as WorldRouteData
	var options: Array = ["L3_0", "L3_1", "L3_2"]
	var line := float(WorldRouteData._look()["decision_top"]) * _view.size.y
	assert_gt(line, PanelLayer.LOOK.tabs_at.end.y, "the line is under PAUSE, HQ and CREW")
	var low := data._stand(options, float(WorldRouteData._look()["decision_least"]))
	low.target.y *= 0.25
	_view.ground().stand_at(low)
	assert_lt(_top(options), line, "they stand under the signs, else this proves nothing")
	data._lift(low, options)
	_view.ground().stand_at(low)
	assert_almost_eq(_top(options), line, 1.5)
	var up := low.target.y
	low.target.y += 5.0
	data._lift(low, options)
	assert_almost_eq(low.target.y, up + 5.0, 0.001, "where they are clear nothing moves")


func _top(ids: Array) -> float:
	var out := INF
	for id: String in ids:
		out = minf(out, _view.rig.room_box_px(id).position.y)
	return out


func test_one_sticker_names_the_other_view() -> void:
	var to_street := _view.find_child("ToggleDecision", true, false) as Button
	var to_overview := _view.find_child("ToggleOverview", true, false) as Button
	assert_eq([to_street.visible, to_overview.visible], [false, true], "in the street: the way to the overview")
	_view.set_base_view(StreetRouteRules.View.OVERVIEW)
	assert_eq([to_street.visible, to_overview.visible], [true, false])
	assert_eq(to_street.text, "STREET")
	_view.set_base_view(StreetRouteRules.View.DECISION)


func test_a_path_goes_on_behind_a_board_that_hangs_before_it() -> void:
	var board: Array[PackedVector2Array] = [PackedVector2Array([Vector2(40, -10), Vector2(60, -10), Vector2(60, 10), Vector2(40, 10)])]
	var parts := StreetRouteOverlay._uncovered(PackedVector2Array([Vector2(0, 0), Vector2(100, 0)]), board)
	assert_eq(parts.size(), 2, "it is seen on both sides")
	for part in parts:
		for p in part:
			assert_true(p.x <= 40.1 or p.x >= 59.9, "and not on the board")
	assert_gt(_view.ground().boards_px().size(), 3, "the street has such boards")
	assert_true(_view.overlay.covers.is_valid(), "and the paths know them")


func test_the_whole_run_in_one_picture_every_sign_on_the_edge_of_its_open_window() -> void:
	var small := _view.overlay.sticker_radius()
	_view.set_base_view(StreetRouteRules.View.OVERVIEW)
	for i in 80:
		_view.rig._process(0.1)
	var r := _view.overlay.sticker_radius()
	assert_almost_eq(r, small * float(StreetRouteConfigData.shipped().world["overview_signs"]), 0.1)
	for id: String in _view.data.rooms():
		var at := _view.overlay.sticker_pos(id)
		assert_true(Rect2(Vector2.ZERO, _view.size).grow(-r).has_point(at), "%s is in the picture" % id)
		var window := Rect2(_view.rig.room_corners_px(id)[0], Vector2.ZERO)
		for p in _view.rig.room_corners_px(id):
			window = window.expand(p)
		assert_between(window.position.x - at.x, 0.0, r * 0.5, "%s hangs on its window's edge, most of it outside" % id)
		if not id in ["L1_0", "L2_0", "L2_1", "L2_2"]:
			assert_true(id in _view.ground().shown_too, "%s can still be reached: its shutter is up" % id)
	for step: Array in [["L3_0", "L3_1"], ["L3_1", "L3_2"]]:
		assert_gt(_view.overlay.sticker_pos(step[0]).distance_to(_view.overlay.sticker_pos(step[1])), r * 1.9, "signs over each other do not hide each other")
	_view.set_base_view(StreetRouteRules.View.DECISION)
	for i in 80:
		_view.rig._process(0.1)
	assert_almost_eq(_view.overlay.sticker_radius(), small, 0.1)
	assert_eq(_view.ground().shown_too.size(), 0, "and down again")


func test_a_room_has_one_sticker_on_the_edge_of_its_window_and_on_no_other() -> void:
	for view: StreetRouteRules.View in [StreetRouteRules.View.DECISION, StreetRouteRules.View.OVERVIEW]:
		_view.set_base_view(view)
		for i in 80:
			_view.rig._process(0.1)
		var words := _view.overlay.get_node(^"RoomWords") as RoomWords
		words._process(0.0)
		var said := 0
		for id: String in _view.run_state()["options"]:
			var word := words._words[id] as VinylSticker
			if word.modulate.a < 0.5:
				continue
			said += 1
			var box := words._box(id, words._sides[id], words.scale.x)
			for other: String in _view.data.rooms():
				var over := _view.rig.room_box_px(other).intersection(box).size
				if other == id:
					assert_gt(over.x, 0.0, "%s's sticker touches its window" % id)
					assert_lt(over.x, _view.rig.room_box_px(id).size.x * 0.45, "and leaves what stands in it")
				else:
					assert_eq(over, Vector2.ZERO, "%s's sticker covers nothing of %s" % [id, other])
			if view == StreetRouteRules.View.DECISION:
				for board in _view.ground().boards_px():
					assert_false(StreetRouteOverlay._box_of(board).intersects(box), "%s's sticker lies on no board of a house" % id)
			assert_eq(_view.overlay.worn[id], box, "the overlay draws no sign and no number of its own there")
			assert_eq(_view.overlay.node_at(box.get_center()), id, "and it is pressed like the window")
			assert_eq(words._signs[id].number, _view.run_state()["options"].find(id) + 1)
			assert_not_null(words._signs[id].icon)
		if view == StreetRouteRules.View.DECISION:
			assert_eq(said, _view.run_state()["options"].size(), "in the street every choice says its word")
	_view.set_base_view(StreetRouteRules.View.DECISION)
	for i in 80:
		_view.rig._process(0.1)


func test_the_sky_behind_the_street_lives_and_goes_with_the_page() -> void:
	var sky := _view.ground().sky
	assert_true(is_instance_valid(sky))
	assert_gt(sky.get_child_count(), 3, "lanes and holo signs")
	assert_gt((sky.get_node(^"Lanes") as MultiMeshInstance3D).multimesh.instance_count, 50)


func test_a_room_turns_ours_only_when_the_camera_is_out_of_it() -> void:
	var plan: Dictionary = StreetRouteConfigData.shipped().passages["out"]
	_view.passage_begin("L3_1", true, {})
	_view.passage_end()
	assert_eq(_view.rig.room_walked_of("L3_1"), 0.0)
	_view.passage_begin("L3_1", false)
	assert_eq(_view.rig.room_walked_of("L3_1"), 0.0, "its own colour while we are in it")
	_view.passage_camera(RoomPath.go_out(float(plan["ours"][0]) / float(plan["camera"][1])))
	var pane := _view.rig.room_box_px("L3_1")
	assert_true(Rect2(Vector2.ZERO, _view.size).encloses(pane), "its whole window is before us: %s" % pane)
	_view.passage_ours(1.0)
	assert_gt(_view.rig.room_walked_of("L3_1"), 0.0)
	_view.passage_end()


## Found by the mouse that plays: something taken in an event, and at once to the title, was an error for every room.
func test_a_street_that_was_handed_on_is_left_alone() -> void:
	var take_down := _view.ground().leave_standing()
	_view.passage_end_street()
	assert_engine_error_count(0)
	take_down.call()


func test_a_fight_says_who_waits_small_under_its_word() -> void:
	var words: RoomWords = _view.find_child("RoomWords", true, false)
	_view.name_enemies({"L3_1": "INTAKE DAEMON"} as Dictionary[String, String])
	await wait_process_frames(3)
	for id: String in words.on_show():
		var sign := words._signs[id]
		assert_eq(sign.who, "INTAKE DAEMON" if id == "L3_1" else "")
		if id == "L3_1":
			assert_eq(sign.word, "", "the name and the sword say it")
			var alone := sign.body()
			_view.overlay.focus = id
			await wait_process_frames(2)
			assert_eq(sign.word, "FIGHT", "pointed at, it says what one does there")
			assert_gt(sign.body().y, alone.y, "on a line of its own")
			_view.overlay.focus = ""


func test_only_what_can_be_chosen_throws_its_light_on_the_street() -> void:
	var fronts: WorldStreetBuilder = _view.ground().world.street.fronts
	var options: Array = _view.run_state()["options"]
	_view.ground()._process(0.0)
	var at := fronts._thrown_at
	assert_eq(at.size(), WorldStreetBuilder.ROOM_LIGHTS)
	var lit := 0
	for l in at:
		lit += int(l.w > 0.0)
	assert_eq(lit, mini(options.size(), WorldStreetBuilder.ROOM_LIGHTS))
	assert_eq(fronts._others[0].get_shader_parameter(&"room_light"), at, "the wet ground has it too")


func test_where_we_are_stands_one_sword_and_no_other_sign() -> void:
	var overlay := _view.overlay
	var here := String(_view.run_state()["current"])
	assert_true(overlay.is_bare(here))
	for id: String in _view.run_state()["options"]:
		assert_false(overlay.is_bare(id))
	overlay.focus = here
	assert_false(overlay.is_bare(here), "pointed at, it says what it is")
	overlay.focus = ""


func test_a_chosen_room_asks_for_its_second_press_only_while_it_is_new() -> void:
	var words := _view.overlay.get_node(^"RoomWords") as RoomWords
	var ask := words.get_node(^"Ask") as Control
	var id: String = _view.run_state()["options"][0]
	_view.select(id)
	for i in 80:
		_view.rig._process(0.1)
	words._process(0.0)
	assert_false(ask.visible, "no longer new")
	_view.ask_again(true)
	words._process(0.0)
	assert_true(ask.visible)
	var s := words._words[id] as VinylSticker
	assert_true((s.get_transform() * s.body_rect).grow(1.0).has_point(ask.position), "on the sticker of the one that is chosen")
	_view.selected_id = ""
	_view.overlay.selected = ""
	words._process(0.0)
	assert_false(ask.visible, "nothing chosen, nothing asked")
	_view.ask_again(false)
