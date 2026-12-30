extends GutTest
## Their HQ in the city (storyboards H1, H3): the ground it takes, the way of the camera to it and back.

const METRE := 0.1


func _slant() -> CityIsoCamera:
	var cam := CityIsoCamera.new()
	cam.viewport = Vector2(1280, 720)
	cam.ortho = 880.0
	cam.target = Vector3(-33, 0, -49)
	return cam


func test_ground_is_cleared_on_a_copy() -> void:
	var city := RaidBoardCity.new()
	var foot := TheirHq.FOOT
	city.blocks = [PackedVector2Array([foot + Vector2(-900, -900), foot + Vector2(900, -900), foot + Vector2(900, 900), foot + Vector2(-900, 900)]),
		PackedVector2Array([Vector2(3000, 3000), Vector2(3200, 3000), Vector2(3200, 3200), Vector2(3000, 3200)])]
	var before := city.blocks[0].duplicate()
	var cleared := TheirHq.clear_ground(city)
	assert_eq(city.blocks.size(), 2, "the given city keeps its blocks")
	assert_eq(city.blocks[0], before)
	for p: Vector2 in [foot, TheirHq.spot(400), TheirHq.spot(800, 60), TheirHq.spot(200, -150)]:
		for i in cleared.blocks.size():
			assert_false(Geometry2D.is_point_in_polygon(p, cleared.blocks[i]), "%s is free" % p)
	assert_true(city.blocks[1] in cleared.blocks, "a block far away stays as it is")


func test_the_way_in_starts_as_the_slant() -> void:
	var cam := _slant()
	var pose := HqPose.of_slant(cam, METRE).city_pose(METRE, 16.0 / 9.0)
	var seen := cam.copy()
	pose.put(seen)
	for p: Vector3 in [Vector3(-33, 0, -49), Vector3(-314, 0, -95), Vector3(100, 0, 60)]:
		assert_lt(seen.project(p).distance_to(cam.project(p)), 8.0, "no jump at %s" % p)


func test_the_eye_never_goes_through_a_house() -> void:
	var from := HqPose.of_slant(_slant(), METRE)
	for way: Array in [[from, HqPose.face()], [HqPose.face(), HqPose.far()], [HqPose.face(), HqPose.gate()]]:
		for i in 201:
			var p: HqPose = (way[0] as HqPose).mix(way[1], i / 200.0)
			assert_true(p.eye.y >= 4.9, "above the road")
			var over_avenue := p.eye.z < TheirAvenueMesher.TO and absf(p.eye.x) < TheirAvenueMesher.ROAD
			if not (over_avenue or p.eye.y > CityViewMesher.TALLEST):
				fail_test("in the houses at %s, %d of 200" % [p.eye, i])


func test_the_way_back_is_the_way_in() -> void:
	var a := HqPose.of_slant(_slant(), METRE)
	var b := HqPose.face()
	for s: float in [0.0, 0.3, 0.62, 0.9, 1.0]:
		var there := a.mix(b, s)
		var back := b.mix(a, 1.0 - s)
		assert_almost_eq(there.eye.y / back.eye.y, 1.0, 0.001)
		assert_almost_eq(there.eye.z / back.eye.z, 1.0, 0.001)
		assert_lt(absf(there.eye.x - back.eye.x), 1.0)


func test_the_boards_are_where_the_camera_looks() -> void:
	for i in GenomeCoreMesher.POWERS:
		assert_eq(HqPose.board(i).target, GenomeCoreMesher.board(i))


func test_the_shaders_know_where_the_boards_hang() -> void:
	var code := FileAccess.get_file_as_string("res://shaders/city_view/their_boards.gdshaderinc")
	var list := code.get_slice("BOARDS[5] = {", 1).get_slice("}", 0).split_floats(",")
	assert_eq(list.size(), GenomeCoreMesher.POWERS)
	for i in list.size():
		assert_almost_eq(list[i], GenomeCoreMesher.board(i).y, 0.01, "board %d" % i)
	assert_almost_eq(float(code.get_slice("BOARD_HALF = vec2(", 1).get_slice(",", 0)), GenomeCoreMesher.BOARD.x, 0.01)


func test_the_boards_say_the_powers_of_whichever_boss() -> void:
	var hq := TheirHq.new(METRE)
	add_child_autofree(hq)
	var names: Array[String] = ["ONE", "TWO", "THREE", "A LONG NAME", "FIVE"]
	hq.set_names(names)
	for i in names.size():
		assert_eq((hq.get_node("Power%d" % i) as Label3D).text, names[i])


func test_the_kits_own_page_is_not_changed() -> void:
	var mats := HqSolaceMaterials.make("hq_sx_skin", null)
	assert_null(mats.get_shader_parameter(&"core_on"), "only TheirHq switches it on")
	assert_string_contains(FileAccess.get_file_as_string("res://shaders/city/hq_solace_core.gdshaderinc"), "uniform float core_on = 0.0;")
