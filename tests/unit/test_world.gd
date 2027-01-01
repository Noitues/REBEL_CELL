extends GutTest
## The one world (docs/storyboards/WORLD.md), tier fast: what is there follows from the pose, a street is built in pieces and waited for, the layer over
## the city touches nothing of the rules', and the city view runs on it.

const SCREEN := Vector2(1280, 720)
const SITE := 1

var _campaign := CityLabCampaign.new()
var _world: World


func before_all() -> void:
	CityMeshes.of_session().close()


func after_each() -> void:
	Motion.force_live = false
	if is_instance_valid(_world):
		_world.free()


func after_all() -> void:
	World.of_session().free()  # a World of an earlier suite must not go on without the meshes it stands on
	CityMeshes.of_session().close()


func _open() -> World:
	_world = World.new()
	add_child(_world)
	_world.size = SCREEN
	_world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, _campaign.from, _campaign.to, SCREEN)
	_world.set_places(_campaign.model())
	_world.stand(_world.rest(_campaign.model()))
	return _world


func test_numbers_are_sound() -> void:
	assert_eq((load(WorldLookData.CONFIG_PATH) as WorldLookData).validate(), [] as Array[String])
	assert_eq((load(WorldCityLayerData.CONFIG_PATH) as WorldCityLayerData).validate(), [] as Array[String])


func test_what_still_loads_for_a_street_thrown_away_is_taken_at_the_quit() -> void:
	var asked := PackedStringArray(["res://content/city/districts.png", "res://content/config/world_look.tres"])
	var fronts := WorldStreetBuilder.new()
	for path in asked:
		assert_eq(ResourceLoader.load_threaded_request(path), OK)
		fronts._loads.append(path)
	fronts.stop()
	assert_true(WorldStreetBuilder._late.is_empty() or get_tree().root.tree_exiting.is_connected(WorldStreetBuilder.take_late), "somebody takes them")
	WorldStreetBuilder.take_late()
	for path in asked:
		assert_eq(ResourceLoader.load_threaded_get_status(path), ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "%s was taken" % path)


func test_layer_touches_only_houses() -> void:
	var plain := RaidBoardCity.read(CityLabCampaign.CITY)
	var laid := RaidBoardCity.read(CityLabCampaign.CITY)
	var layer: WorldCityLayerData = load(WorldCityLayerData.CONFIG_PATH)
	layer.lay_on(laid)
	assert_eq(laid.courses, plain.courses, "streets are the rules'")
	assert_eq(laid.corners, plain.corners, "crossings too")
	assert_eq(laid.blocks.slice(0, plain.blocks.size()), plain.blocks, "the file's blocks too; the shore's come after them")
	assert_eq(laid.blocks.size(), plain.blocks.size() + layer.shore.size())
	assert_eq(laid.footprints.size(), plain.footprints.size(), "every house keeps its number")
	assert_true(range(plain.heights.size()).all(func(i: int) -> bool: return laid.heights[i] >= plain.heights[i]), "no house gets lower")
	var other := RaidBoardCity.new()
	layer.lay_on(other)
	assert_eq(other.footprints.size(), 0, "it is laid on no other city")


func test_every_site_has_a_street_for_three_lanes() -> void:
	var city := RaidBoardCity.read(CityLabCampaign.CITY)
	var layer: WorldCityLayerData = load(WorldCityLayerData.CONFIG_PATH)
	layer.lay_on(city)
	for id: int in _campaign.sites:
		assert_true(layer.streets.has(id), "%s has a street" % _campaign.sites[id]["name"])
		var seen := {}
		for stretch in 1 if id in [CityViewModel.HOME, CityViewModel.THEIRS] else 3:
			var which := layer.street_of(id, stretch)
			assert_false(seen.has(which), "%s: stretch %d is a street of its own" % [_campaign.sites[id]["name"], stretch])
			seen[which] = true
			var plan := layer.plan_of(city, id, _campaign.sites[id]["at"], 420.0, 0.1, stretch)
			plan.rooms(8, StreetR2OneCity.floor_bu(), 0.12)
			assert_eq(plan.columns.size(), 8, "%s, %d: columns" % [_campaign.sites[id]["name"], stretch])
			if id == CityViewModel.THEIRS:  # its houses stay low: the Core is looked at over their roofs
				continue
			var most := PackedInt32Array([4, 4, 4, 4, 4, 4, 2])  # the longest run the rules make
			plan.rooms(8, StreetR2OneCity.floor_bu(), 0.12, most)
			assert_eq(plan.columns.size(), most.size(), "%s, %d: steps" % [_campaign.sites[id]["name"], stretch])
			for k in plan.columns.size():
				assert_true(int(plan.columns[k]["lanes"]) >= most[k], "%s, %d: step %d holds its rooms" % [_campaign.sites[id]["name"], stretch, k])


func test_the_games_city_is_the_rules_city() -> void:
	assert_eq(FileAccess.get_md5(CityLabCampaign.CITY), FileAccess.get_md5("res://tools/raid_board_lab/fixtures/city.json"), "the raids are recorded in it")


func test_a_street_with_other_rooms_or_another_stretch_is_built_anew() -> void:
	_open()
	_world.prepare_street(SITE, 7, {"r0_0": {"kind": "terminal"}})
	var first := _world.street
	_world.prepare_street(SITE, 7)
	assert_same(_world.street, first, "no wish: it stays")
	_world.prepare_street(SITE, 7, {"r0_0": {"kind": "router"}})
	assert_not_same(_world.street, first)
	var second := _world.street
	_world.prepare_street(SITE, 7, {"r0_0": {"kind": "router"}}, 1)
	assert_not_same(_world.street, second)
	assert_eq(_world.street.stretch, 1)
	assert_false(_world.has_street(SITE), "the first is not the second")


func test_a_place_behind_the_eye_is_drawn_off_the_screen() -> void:
	_open()
	var view := CityView.new(_world)
	add_child_autofree(view)
	view.size = SCREEN
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, _campaign.from, _campaign.to, _campaign.model())
	_world.prepare_street(SITE, 7)
	_world.show_from(_world.first_pose())
	var behind := 0
	for id: int in _campaign.sites:
		assert_true(view.marks.px(id).is_finite())
		behind += int(view.marks.px(id) == CityViewSigns.BEHIND)
	assert_gt(behind, 0)
	_world.drop_street()
	remove_child(view)
	add_child(view)


func test_a_mixed_pose_is_the_same_both_ways() -> void:
	var up := WorldPose.new(Vector3(10, 0, 20), 135, 40, 500, 0)
	var down := WorldPose.new(Vector3(50, 3, 60), 80, 7, 16, 52)
	for k: float in [0.0, 0.2, 0.5, 0.8, 1.0]:
		assert_true(up.mix(down, k).same_as(down.mix(up, 1.0 - k)), "share %s" % k)
	assert_almost_eq(up.mix(down, 0.001).lens, WorldPose.LEAST, 0.01, "the lens opens from almost nothing")


func test_shaders_have_every_place_to_add_to() -> void:
	WorldShaders.missing.clear()
	var parts: Array[String] = ["mass", "soil", "road", "house"]
	for key: String in RaidBoardStage.SHADERS:
		parts.append("raid_" + key)
	for part in parts:
		assert_not_null(WorldShaders.of(part))
	assert_eq(WorldShaders.missing, [] as Array[String])
	assert_false(WorldShaders.of("raid_building").code.get_slice("void fragment() {", 1).contains("discard"), "a house of the raid is left out by its corners, never pixel by pixel")


func test_city_view_runs_on_the_world() -> void:
	_open()
	var view := CityView.new(_world)
	add_child_autofree(view)
	view.size = SCREEN
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, _campaign.from, _campaign.to, _campaign.model())
	assert_same(view.stage, _world)
	assert_true(_world.visible, "lent to the view")
	assert_almost_eq(_world.pixel(_world.at(6)), view.marks.px(6), Vector2(0.5, 0.5), "marks stand where the world draws")
	remove_child(view)
	assert_false(_world.visible, "back when the view goes")
	add_child(view)


func test_down_waits_for_the_street_and_a_press_does_not() -> void:
	_open()
	watch_signals(_world)
	_world.prepare_street(SITE, 7)
	assert_false(_world.has_street(SITE), "it takes a while")
	var goal := _world.street_pose(40.0)
	_world.descend(goal)  # headless: no motion, the last pose at once
	assert_true(_world.has_street(SITE), "who jumps to the end finds the street standing")
	assert_true(_world.shown().same_as(goal))
	assert_true(_world.street.fronts.root.visible)
	assert_signal_emitted(_world, "street_ready")
	assert_eq(_world.street.fronts.rooms.size(), 24, "eight steps, three lanes")
	_world.stand(_world.rest(_campaign.model()))
	assert_false(_world.street.fronts.root.visible, "from above there are no fronts")
	_world.drop_street()
	assert_null(_world.street)


func test_the_camera_waits_high_up_and_goes_on_by_itself() -> void:
	Motion.force_live = true
	_open()
	_world.numbers = _world.numbers.duplicate()
	_world.numbers.down_first = 0.4
	_world.prepare_street(SITE, 7)
	await wait_process_frames(2)  # headless builds the houses in one long frame; so short a dive must not begin in it
	assert_false(_world.has_street(SITE), "the dive begins before its street stands")
	var goal := _world.street_pose(40.0)
	var run := _world.descend(goal)
	var lowest := INF
	var frames := 0
	while run != null and is_instance_valid(run) and run.running() and frames < 5000:
		if not _world.has_street(SITE):
			lowest = minf(lowest, _world.shown().wide / _world.look.metre)
		frames += 1
		await get_tree().process_frame
	assert_true(_world.has_street(SITE))
	assert_gt(lowest, _world.numbers.wait_across * 0.5, "it does not come near a street that is not there")
	assert_true(_world.shown().same_as(goal), "and it arrives")


func test_houses_round_home_go_back_to_masses_as_the_eye_rises() -> void:
	_open()
	_world.keep_home(_world.at(CityViewModel.HOME))
	var near := func(up: float) -> float:
		var p := WorldPose.new(Vector3(0, up, 0) * _world.look.metre, 0.0, 0.1, 300.0 * _world.look.metre, 50.0)
		_world.show_from(p)
		return (_world._house.get_shader_parameter(&"hand_home") as Vector4).z
	assert_gt(near.call(100.0), _world.numbers.home_reach, "all of them down here")
	assert_between(near.call(500.0), 1.0, near.call(100.0) - 1.0, "fewer higher up")
	assert_eq(near.call(2000.0), 0.0, "none from far")
	_world.stand(_world.rest(_campaign.model()))
	assert_eq((_world._house.get_shader_parameter(&"hand_home") as Vector4).z, 0.0, "none on the slant")


func test_the_city_view_goes_down_into_its_street_and_wakes_again() -> void:
	_open()
	var view := CityView.new(_world)
	view.size = SCREEN
	add_child_autofree(view)
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, _campaign.from, _campaign.to, _campaign.model())
	var way := CityRunWay.new(view, _world, func(_site: int) -> int: return 7)
	add_child_autofree(way)
	var up_there := _world.shown()
	watch_signals(way)
	way.down(SITE)
	await wait_for_signal(way.arrived, 5.0)
	assert_true(_world.has_street(SITE), "the street stands")
	assert_false(view.visible, "nothing of the city view is left")
	assert_eq(view.process_mode, Node.PROCESS_MODE_DISABLED, "and it sleeps")
	way.up()
	await wait_for_signal(way.returned, 5.0)
	assert_true(_world.shown().same_as(up_there), "the stand it was left from")
	assert_true(view.visible and view.modulate.a == 1.0)
	assert_eq(view.process_mode, Node.PROCESS_MODE_INHERIT)
	assert_null(_world.street)


func test_street_goes_dark_but_for_one_front_and_one_sign() -> void:
	_open()
	_world.prepare_street(SITE, 7)
	_world.street.finish()
	_world._joined()
	var s := _world.street
	var front: Dictionary = s.front_of("r2_1")
	assert_almost_eq((front["left"] as Vector2).distance_to(front["right"]), float(s.plan.house_of("r2_1")["wide"]), 0.1)
	assert_true(s.front_of("r99_0").is_empty())
	assert_gt(s.fronts.signs.size(), 0)
	var sign: Dictionary = s.fronts.signs[0]
	_world.set_dark(1.0)
	s.keep_sign(sign["id"], 0.0)
	assert_eq((sign["node"] as GeometryInstance3D).get_instance_shader_parameter(&"dark"), -1.0, "it shines whatever goes dark")
	assert_eq(_world._house.get_shader_parameter(&"street_dark"), 1.0)
	s.set_front_light("r2_1", 1.0, 0.6)
	var room: GeometryInstance3D = s.fronts.rooms["r2_1"]
	assert_almost_eq(float(room.get_instance_shader_parameter(&"ours")), 0.5 * (float(front["high"]) + 2.0), 0.01, "in whole steps")
	_world.drop_street()
	assert_eq(_world._house.get_shader_parameter(&"street_dark"), 0.0, "the city is lit again")


func test_the_city_behind_the_street_steps_back_and_the_street_does_not() -> void:
	_open()
	_world.prepare_street(SITE, 7)
	_world.street.finish()
	_world._joined()
	_world.show_from(_world.street_pose(0.0))
	_world.step_back(1.0)
	var dark := float(_world._house.get_shader_parameter(&"street_dark"))
	assert_almost_eq(lerpf(1.0, World.NIGHT, dark), 1.0 - _world.numbers.steps_back, 0.001, "so much of its light is left")
	for m in _world.street.mats:
		assert_eq(float(m.get_shader_parameter(&"street_dark") if m.get_shader_parameter(&"street_dark") != null else 0.0), 0.0, "our street keeps its light")
	_world.set_dark(1.0)
	assert_eq(_world._house.get_shader_parameter(&"street_dark"), 1.0, "out is out")
	_world.set_dark(0.0)
	_world.stand(_world.rest(_campaign.model()))
	assert_eq(_world._house.get_shader_parameter(&"street_dark"), 0.0, "over the city it is back by itself")
	_world.show_from(_world.street_pose(0.0))
	_world.step_back(0.0)
	assert_eq(_world._house.get_shader_parameter(&"street_dark"), 0.0)


func test_a_room_opens_in_its_house_and_the_run_says_what_stands_where() -> void:
	_open()
	_world.prepare_street(SITE, 7, {"r0_0": {"kind": "terminal"}, "r2_1": {"kind": "router", "elite": true}})
	_world.street.finish()
	_world._joined()
	assert_eq(_world.street.fronts.rooms.keys(), ["r0_0", "r2_1"], "only the run's rooms, the rest of the front is whole")
	assert_true(_world.street.fronts.bay("r1_0").is_empty())
	assert_false(_world.street.fronts.bay("r2_1").is_empty(), "known before it is built, too")
	var room: MeshInstance3D = _world.street.fronts.rooms["r2_1"]
	_world.open_bay("r2_1", Transform3D.IDENTITY, Vector4.ONE, Vector3(1, 0, -3))
	assert_false(room.visible)
	assert_eq(_world._house.get_shader_parameter(&"hole_half"), Vector4.ONE)
	_world.open_bay("")
	assert_true(room.visible, "and closed again")
	assert_eq(_world._house.get_shader_parameter(&"hole_half"), Vector4.ZERO)
	_world.street.set_front_lamp("r2_1", Color.GREEN, 40.0)
	assert_eq((_world.street.mats[0].get_shader_parameter(&"front_lamp") as Vector4).z, 40.0)
	_world.street.set_front_light("r2_1", 0.5, 0.0)
	assert_eq((_world.street.mats[0].get_shader_parameter(&"street_fall") as Vector3).z, 0.5, "the lamps before it go with it")


func test_street_is_built_in_pieces() -> void:
	_open()
	_world.prepare_street(SITE, 7)
	var street := _world.street
	while street.fronts.waits():
		await get_tree().process_frame
	var pieces := 1
	while not street.fronts.work():
		pieces += 1
	assert_gt(pieces, 60, "one house, room or sign at a time")
	street.finish()
	assert_true(street.is_done())


func test_every_house_outside_the_blocks_has_one_of_the_shore() -> void:
	var city := RaidBoardCity.read(CityLabCampaign.CITY)
	var layer: WorldCityLayerData = load(WorldCityLayerData.CONFIG_PATH)
	layer.lay_on(city)
	var boxes := city.blocks.map(func(p: PackedVector2Array) -> Rect2: return PencilShapes.bounds(p))
	var held := func(p: Vector2) -> bool:
		return range(boxes.size()).any(func(b: int) -> bool: return (boxes[b] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, city.blocks[b]))
	var without := 0
	for i in range(0, city.footprints.size(), 7):
		if city.footprints[i].size() > 2 and not held.call(PencilShapes.bounds(city.footprints[i]).get_center()):
			without += 1
	assert_lt(without, city.footprints.size() / 7 / 100, "fewer than one in a hundred is never drawn")
	for p in layer.harbour:
		assert_false(held.call(Vector2(p.x, p.y)), "the harbour stands on open ground")


func test_windows_stand_in_rows_and_keep_clear() -> void:
	var look: WorldLookData = load(WorldLookData.CONFIG_PATH)
	var house := {"uid": "a", "x0": 0.0, "x1": 9.0, "y0": 2.0, "h": 14.0}
	var keep: Array[Rect2] = [Rect2(3.0, 2.0, 3.0, 5.0)]
	var one := WorldStreetWindows.of(house, 7, 1.9, look, keep)
	assert_gt(one.list.size(), 12)
	assert_true(one.list.any(func(w: Dictionary) -> bool: return (w["light"] as Color).a > 0.0), "some are lit")
	for w in one.list:
		assert_false((w["rect"] as Rect2).intersects(keep[0]), "none over a room")
		assert_true(Rect2(0.0, 1.9, 9.0, 12.1).encloses(w["rect"]), "all on the wall, over the shop")
	for i in one.list.size():
		for j in i:
			assert_false((one.list[i]["rect"] as Rect2).intersects(one.list[j]["rect"]), "none over another")
	assert_gt(one.list.map(func(w: Dictionary) -> int: return w["inside"]).reduce(func(a: Dictionary, k: int) -> Dictionary: return a.merged({k: 1}), {}).size(), 3, "they live differently")
	assert_false(one.stairs.intersects(keep[0]))
	assert_eq(WorldStreetWindows.of(house, 7, 1.9, look, keep).list, one.list, "the same house has the same windows")


func test_a_street_thrown_away_while_it_loads_never_stops_the_next() -> void:
	_open()
	for site: int in [SITE, SITE + 1, SITE]:
		_world.prepare_street(site, 7)
	assert_true(_world.street.fronts.waits(), "nothing of it is there yet")
	_world.street.fronts.raise()
	assert_false(_world.street.fronts.waits())
	_world.street.finish()
	assert_true(_world.street.is_done())


func test_every_front_of_a_run_has_a_sign_and_no_room_is_behind_one() -> void:
	_open()
	_world.prepare_street(SITE, 7)
	_world.street.finish()
	var fronts: WorldStreetBuilder = _world.street.fronts
	assert_eq(fronts.summary["bare"], 0, "every front has a board besides its shop's")
	for s: Dictionary in fronts.plan["signs"]:
		if s["kind"] == WorldStreetSigns.KIND:
			assert_false(fronts._on_room(s), "%s hangs before a room" % s["id"])


func test_boards_hang_over_the_road_and_before_no_room() -> void:
	_open()
	_world.prepare_street(SITE, 7)
	_world.street.finish()
	var fronts: WorldStreetBuilder = _world.street.fronts
	assert_gt(int(fronts.summary.get("hanging", 0)), 5, "along the whole run")
	var last := -INF
	for s: Dictionary in WorldStreetSigns.hanging_free(fronts.plan, [], _world.numbers.hang_gap / WorldStreetPlan.BU, Vector2.ZERO):
		assert_false(fronts._on_room(s), "%s hangs before a room" % s["id"])
		assert_gte(float(s["u0"]) - last, _world.numbers.hang_gap / WorldStreetPlan.BU, "each has its own place")
		last = s["u0"]


func test_nobody_stands_in_the_street() -> void:
	_open()
	_world.prepare_street(SITE, 7)
	_world.street.finish()
	for n in _world.street.find_children("*", "", true, false):
		var said := (String(n.name) + (((n as GeometryInstance3D).material_override as ShaderMaterial).shader.resource_path if n is GeometryInstance3D and (n as GeometryInstance3D).material_override is ShaderMaterial else "")).to_lower()
		for word: String in ["people", "person", "figure", "crowd", "pedestrian"]:
			assert_false(said.contains(word), "%s: no people anywhere in art" % n.name)
	assert_false(FileAccess.file_exists("res://shaders/world/world_people.gdshader"))


func test_the_cars_drive_where_the_road_has_their_light() -> void:
	var code := FileAccess.get_file_as_string("res://shaders/world/world_street.gdshaderinc")
	assert_string_contains(code, "const int WS_LANES = %d;" % WorldStreetBuilder.LANES)
	assert_string_contains(code, "vec3(2.6 - float(i) * 4.4 - (i > 1 ? 1.4 : 0.0)", "as WorldStreetBuilder._lane_at")
	assert_almost_eq(WorldStreetBuilder._lane_at(3), 2.6 - 13.2 - 1.4, 0.001)


func test_light_is_a_pool() -> void:
	var light := WorldStreetLight.new()
	light.pool(Vector2(0, 30), Vector2(20, 20), Color.WHITE, 1.0)
	assert_gt(light.at(Vector2(1, 31)).x, 0.9)
	assert_lt(light.at(Vector2(15, 31)).x, 0.3)
	assert_eq(light.at(Vector2(40, 31)), Vector3.ZERO, "dark between")
