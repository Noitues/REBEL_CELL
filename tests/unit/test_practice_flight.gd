extends GutTest
## Practice at home (docs/storyboards/transitions/A6_tutorial.md), tier fast: one flow test in and home, and that the flight stays out of
## the houses with our window in sight.

const TITLE_NEAR := 0.01

var _world: World
var _flight: PracticeFlight
var _title: WorldPose
var _near: TriangleMesh
var _far: TriangleMesh
var _round := Vector3.ZERO  # our quarter: its middle, and in y its radius


func before_all() -> void:
	if World.of_session().is_open():  # another script may have closed the meshes under it
		World.of_session().free()


func after_all() -> void:
	World.of_session().free()
	CityMeshes.of_session().close()


func after_each() -> void:
	Motion.force_live = false
	PracticeFlight.forced = false
	PracticeFlight.away = false
	RunManager.pending_tutorial = false
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func before_each() -> void:
	var campaign := CityLabCampaign.new()
	_world = World.of_session()
	_world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, Vector2(1280, 720))
	_world.set_places(campaign.model())
	_world.keep_home(_world.at(CityViewModel.HOME))
	_world.finish_home()
	var night: FirstNight = autofree(FirstNight.new())
	night._stage = _world
	_title = night.before_us()
	_flight = PracticeFlight.new()
	add_child_autofree(_flight)
	watch_signals(_flight)


func test_in_and_home_again() -> void:
	_flight.go_home()
	assert_eq(_flight.part, PracticeFlight.Part.NONE, "nobody is inside yet")
	_flight.go_in(_world, _title)
	await wait_process_frames(2)
	assert_signal_emitted_with_parameters(_flight, "arrived", [false])
	_stands_at(_world.build_house().rest_pose(), "before the ring")
	_flight.lesson(&"goal", Vector2(640, 540))
	assert_eq(_flight._pencil.shown().size(), 1)
	_flight.go_home()
	await wait_process_frames(2)
	assert_signal_emitted_with_parameters(_flight, "home", [false])
	_stands_at(_title, "the start page's own place")


func test_a_press_ends_the_move_not_the_practice() -> void:
	Motion.force_live = true
	_flight.go_in(_world, _title)
	_flight._process(0.1)
	assert_true(_flight.motion_running())
	_flight.complete_motion()
	assert_signal_emitted_with_parameters(_flight, "arrived", [true])
	_flight.complete_motion()
	assert_eq(_flight.part, PracticeFlight.Part.INSIDE)


func test_the_way_is_free_and_our_window_in_sight() -> void:
	_flight.go_in(_world, _title)
	var home := _world.at(CityViewModel.HOME)
	_near = CityMeshes.of_session().borrow_home(home).whole().generate_triangle_mesh()
	_far = CityMeshes.of_session().borrow_far().mass.generate_triangle_mesh()
	_round = Vector3(home.x, _world.numbers.home_reach * 0.9, home.y) * _world.look.metre
	var cam := CityIsoCamera.new()
	cam.viewport = Vector2(1280, 720)
	var last := Vector3.INF
	for i in 51:
		_flight.pose_at(i / 50.0).put(cam)
		var eye := cam.transform().origin
		if last != Vector3.INF:
			assert_true(_free(last, eye), "through a house at %d" % i)
		if i < 45:
			assert_true(_free(eye, _world.build_house().window()), "window hidden at %d" % i)
		last = eye
	var core := _world.core.position + Vector3(0, _world.core.top() * 0.5 * _world.look.metre, 0)
	assert_true(_free(last, core), "their HQ stands in the far window")


## Nothing between `a` and `b`: no near house, and no mass where no near houses stand for it.
func _free(a: Vector3, b: Vector3) -> bool:
	if not _near.intersect_segment(a, b).is_empty():
		return false
	var hit := _far.intersect_segment(a, b)
	while not hit.is_empty():
		var p: Vector3 = hit.position
		if Vector2(p.x - _round.x, p.z - _round.z).length() > _round.y:
			return false
		hit = _far.intersect_segment(p + (b - a).normalized() * 0.01, b)
	return true


func _stands_at(p: CityPose, why: String) -> void:
	var now := _world.shown()
	assert_almost_eq(now.target, p.target, Vector3.ONE * TITLE_NEAR, why)
	assert_almost_eq(now.wide, p.wide, TITLE_NEAR, why)
	assert_almost_eq(now.yaw, p.yaw, TITLE_NEAR, why)
	assert_almost_eq(now.lens, p.lens, TITLE_NEAR, why)


func test_simulate_flies_home_only_when_it_is_switched_on() -> void:
	AudioDirector.muted = true
	RunManager.scene_switching_enabled = false
	var t := _title_scene()
	t.start_tutorial()
	assert_true(RunManager.pending_tutorial and not PracticeFlight.away, "switched off: straight to the tutorial")
	RunManager.pending_tutorial = false
	PracticeFlight.forced = true
	t.start_tutorial()
	t.start_tutorial()
	assert_false(RunManager.pending_tutorial, "first the way")
	await wait_process_frames(3)
	assert_true(RunManager.pending_tutorial and PracticeFlight.away, "before the ring the practice begins")
	_stands_at(_world.build_house().rest_pose(), "before the ring")
	var back := _title_scene()
	back.come_from_practice()
	await wait_process_frames(3)
	_stands_at(back.city.title, "the title again")
	assert_false(PracticeFlight.away, "once")


## The title over the city, which headless does not open by itself.
func _title_scene() -> Control:
	var t: Control = add_child_autofree(load("res://scenes/menu/title_scene.tscn").instantiate())
	var was := PracticeFlight.away
	t.city = TitleCity.new()
	t.city.open(t)
	PracticeFlight.away = was
	return t
