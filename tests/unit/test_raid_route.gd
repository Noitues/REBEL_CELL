extends GutTest
## The red route of the column (RaidBoardRoute): only what is wrong in it is wiped and written anew, and as they walk it is used up from behind; and
## the front that runs down the streets (RaidBoardFront).

const DIR := "res://tools/raid_board_lab/fixtures/"

static var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


func _open(raid: String) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city))
	return view


func _marks_of(view: RaidBoardView) -> Dictionary:
	return view.marks._pencil._marks


func test_what_is_wrong_in_a_route() -> void:
	assert_eq(RaidBoardRoute.change([1, 2, 3, 4, 5], [1, 2, 9, 8, 4, 5]), {"gone": 0, "head": 2, "tail": 2}, "only its middle")
	assert_eq(RaidBoardRoute.change([1, 2, 3, 4], [3, 4]), {"gone": 2, "head": 2, "tail": 0}, "walked: nothing is wrong")
	assert_eq(RaidBoardRoute.change([1, 2, 3], [1, 2]), {"gone": 0, "head": 2, "tail": 0}, "it ends sooner")
	assert_eq(RaidBoardRoute.change([1, 2, 3], [7, 8]), {"gone": 0, "head": 0, "tail": 0}, "all of it")
	assert_eq(RaidBoardRoute.change([1, 2, 1, 3], [1, 3]), {"gone": 0, "head": 1, "tail": 1}, "never counted twice")
	assert_eq(RaidBoardRoute.change([1, 2], []), {"gone": 0, "head": 0, "tail": 0})


func test_a_roadblock_rewrites_only_where_the_way_changed() -> void:
	var view := _open("turn")
	view.show_frame(1, true)
	assert_false(view.marks.route.moving())
	var end: PackedVector2Array = _marks_of(view)["route0"].strokes()[-1]
	view.show_frame(2)
	assert_true(view.marks.route.moving())
	assert_false(_marks_of(view).has("route0_new"), "the roadblock slaps down first")
	view.marks._process(view.look.number(&"LINE_AFTER"))
	assert_true(_marks_of(view).has("route0_old") and _marks_of(view).has("route0_new"))
	assert_eq(_marks_of(view)["route0_new"].progress, 0.0, "first the cloth")
	assert_eq(_marks_of(view)["route0"].strokes()[-1], end, "its point stays where it was")
	view.marks._process(view.look.route_wipe)
	assert_almost_eq(_marks_of(view)["route0_old"].wiped_share, 1.0, 0.001)
	view.marks._process(view.look.route_write)
	assert_false(view.marks.route.moving())
	assert_false(_marks_of(view).has("route0_old") or _marks_of(view).has("route0_new"))
	var whole: Array[PackedVector2Array] = _marks_of(view)["route0"].strokes().duplicate()
	view.show_frame(2, true)
	assert_eq(_marks_of(view)["route0"].strokes(), whole, "the same as if it had always been so")


func test_the_route_is_used_up_as_they_walk() -> void:
	var view := _open("turn")
	view.show_frame(6, true)
	view.show_frame(7)
	assert_true(view.marks.route.moving())
	assert_false(_marks_of(view).has("route0_old"), "nothing is wiped but what they walked")
	var last := 0.0
	for n in 60:
		view.marks._process(view.look.step_seconds * 0.05)
		var gone: float = _marks_of(view)["route0"].wiped_share
		assert_true(gone >= last - 0.0001)
		last = gone
	assert_gt(last, 0.0)
	assert_false(view.marks.route.moving())


func test_with_less_motion_the_route_is_there_at_once() -> void:
	var was := Settings.reduce_motion
	Settings.reduce_motion = true
	var view := _open("turn")
	view.show_frame(1, true)
	view.show_frame(2)
	assert_false(view.marks.route.moving())
	Settings.reduce_motion = was


func test_a_front_runs_down_the_streets_and_not_through_houses() -> void:
	var model := RaidBoardModel.read(DIR + "raid_turn.json", _city)
	var way: Array = model.frames[0]["routes"][0]
	var from := int(way[0])
	var front := RaidBoardFront.even(model, from, 100.0)
	assert_eq(front.far_to(from), 0.0)
	assert_eq(front.when_to(from), 0.0)
	var next := int(way[1])
	assert_almost_eq(front.far_to(next), PencilShapes.length_of(model.path([from, next])), 0.1)
	for i in model.corners.size():
		if front.far_to(i) != INF:
			assert_true(front.far_to(i) >= model.corners[from].distance_to(model.corners[i]) - 1.0, "never shorter than straight on")
	assert_almost_eq(front.when_to(next), front.far_to(next) / 100.0, 0.05)
	assert_almost_eq(front.run(front.when_to(next)), front.far_to(next), 1.0, "back again")
	assert_almost_eq(front.far_at(model.corners[next]), front.far_to(next), 0.5)
	var half := front.when_to(next) * 0.5
	var heads := front.heads(half)
	assert_gt(heads.size(), 0)
	for p in heads:
		assert_almost_eq(front.far_at(p), front.run(half), 2.0, "every head is as far as the front")
	var street := -1
	for i in (model.data["streets"] as Array).size():
		var s: Dictionary = model.data["streets"][i]
		if [int(s["a"]), int(s["b"])] == [from, next] or [int(s["b"]), int(s["a"])] == [from, next]:
			street = i
	assert_gt(RaidBoardFront.even(model, from, 100.0, [street] as Array[int]).far_to(next), front.far_to(next), "round what is shut")
