extends GutTest
## Practice at home (docs/storyboards/transitions/A6_tutorial.md), tier fast: one flow test in and home, and that the flight stays out of
## the houses with our window in sight.

const TITLE_NEAR := 0.01

var _ground: CityViewGround
var _house: OurHouse
var _flight: PracticeFlight
var _title: CityPose


func after_all() -> void:
	CityMeshes.of_session().close()


func after_each() -> void:
	Motion.force_live = false


func before_each() -> void:
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	var campaign := CityLabCampaign.new()
	var view := CityView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, campaign.model())
	view.end_motion()
	view.process_mode = Node.PROCESS_MODE_DISABLED  # the start page holds the city, nobody plays it
	_ground = view.stage
	_house = _ground.put_home()
	var night: FirstNight = autofree(FirstNight.new())
	night._stage = _ground
	_title = night.before_us()
	_flight = PracticeFlight.new()
	add_child_autofree(_flight)
	watch_signals(_flight)


func test_in_and_home_again() -> void:
	_flight.go_home()
	assert_eq(_flight.part, PracticeFlight.Part.NONE, "nobody is inside yet")
	_flight.go_in(_ground, _house, _title)
	await wait_process_frames(2)
	assert_signal_emitted_with_parameters(_flight, "arrived", [false])
	_stands_at(_house.rest_pose(), "before the ring")
	_flight.lesson(&"goal", Vector2(640, 540))
	assert_eq(_flight._pencil.shown().size(), 1)
	_flight.go_home()
	await wait_process_frames(2)
	assert_signal_emitted_with_parameters(_flight, "home", [false])
	_stands_at(_title, "the start page's own place")


func test_a_press_ends_the_move_not_the_practice() -> void:
	Motion.force_live = true
	_flight.go_in(_ground, _house, _title)
	_flight._process(0.1)
	assert_true(_flight.motion_running())
	_flight.complete_motion()
	assert_signal_emitted_with_parameters(_flight, "arrived", [true])
	_flight.complete_motion()
	assert_eq(_flight.part, PracticeFlight.Part.INSIDE)


func test_the_way_is_free_and_our_window_in_sight() -> void:
	_flight.go_in(_ground, _house, _title)
	var houses := CityMeshes.of_session().borrow_far().mass.generate_triangle_mesh()
	var cam := CityIsoCamera.new()
	cam.viewport = Vector2(1280, 720)
	var last := Vector3.INF
	for i in 51:
		_flight.pose_at(i / 50.0).put(cam)
		var eye := cam.transform().origin
		if last != Vector3.INF:
			assert_true(houses.intersect_segment(last, eye).is_empty(), "through a house at %d" % i)
		if i < 45:
			assert_true(houses.intersect_segment(eye, _house.window()).is_empty(), "window hidden at %d" % i)
		last = eye


func _stands_at(p: CityPose, why: String) -> void:
	var now := CityPose.of(_ground.camera)
	assert_almost_eq(now.target, p.target, Vector3.ONE * TITLE_NEAR, why)
	assert_almost_eq(now.wide, p.wide, TITLE_NEAR, why)
	assert_almost_eq(now.yaw, p.yaw, TITLE_NEAR, why)
	assert_almost_eq(now.lens, p.lens, TITLE_NEAR, why)
