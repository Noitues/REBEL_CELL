extends GutTest
## H7 (FileLeaves): the way from the last picture of a campaign home to the title.

const LOOK: TitleCityLook = preload("res://content/config/title_city_look.tres")

var _screen: Control
var _city: TitleCity


func before_each() -> void:
	Motion.force_live = true
	_screen = Control.new()
	_screen.size = Vector2(1280, 720)
	add_child_autofree(_screen)
	_city = TitleCity.new()
	_city.open(_screen)


func after_each() -> void:
	Motion.force_live = false
	World.of_session().drop_street()


func after_all() -> void:
	World.of_session().get_parent().free()  # it must not stay open without its meshes: the next script gets a new one
	CityMeshes.of_session().close()


func _end(end: HqCaseFile.End) -> HqCaseFile:
	var facts := HqFacts.new()
	var e := HqCaseFile.new()
	var d := DossierFacts.new()
	d.won = end == HqCaseFile.End.WON
	e.with_file(end, d, [])
	_screen.add_child(e)
	e.setup(_city.world, facts)
	e.seek(e.length())
	return e


func test_the_titles_stand_is_the_same_picture() -> void:
	var made := _city.stand().world_pose(_city.world.look.metre)
	var title := _city.title
	assert_almost_eq(made.target.distance_to(title.target), 0.0, 0.01, "the eye stands at the title's place")
	assert_almost_eq(angle_difference(deg_to_rad(made.yaw), deg_to_rad(title.yaw)), 0.0, 0.001)
	assert_almost_eq(made.pitch, title.pitch, 0.01)
	assert_almost_eq(made.wide, title.wide, 0.05)


func test_it_starts_where_the_end_stood_and_lands_on_the_title() -> void:
	for end in [HqCaseFile.End.WON, HqCaseFile.End.LOST, HqCaseFile.End.STOPPED]:
		var e := _end(end)
		var before := _city.world.shown()
		var f := FileLeaves.start(e, _city)
		var home := [false]
		f.landed.connect(func() -> void: home[0] = true)
		f.set_process(false)
		f.seek(0.0)
		assert_lt(_city.world.shown().target.distance_to(before.target), 0.01, "no jump on the first picture")
		f.seek((LOOK.sheets_go if end == HqCaseFile.End.WON else LOOK.file_goes).y)
		assert_false(e.visible, "the paper is out of the picture")
		assert_lt(_city.world.shown().target.distance_to(before.target), before.target.distance_to(_city.title.target) * 0.25, "while the camera has hardly left")
		f.complete_motion()
		assert_true(home[0], "it says that it has landed")
		assert_eq(_city.world.shown().target, _city.title.target, "home")
		assert_eq(_city.world.modulate, Palette.NO_TINT, "the city's own light")
		assert_true(e.is_queued_for_deletion())
		await wait_process_frames(1)


func test_the_cars_over_the_city_stay_while_the_file_changes_its_place_and_go_with_it() -> void:
	var e := _end(HqCaseFile.End.WON)
	var cars := e.cars
	var other := Control.new()
	_screen.add_child(other)
	e.reparent(other)  # as on the way home in the game
	await wait_process_frames(2)
	assert_true(is_instance_valid(cars) and cars.visible)
	e.free()
	await wait_process_frames(2)
	assert_false(is_instance_valid(cars))


func test_their_folder_goes_with_its_stamp_on() -> void:
	var e := _end(HqCaseFile.End.LOST)
	var f := FileLeaves.start(e, _city)
	f.set_process(false)
	f.seek(LOOK.file_shuts.y * 0.5)
	assert_true(e.file.case_stamp.visible, "the report keeps its stamp while the cover falls")
	assert_false(f._stamp.visible)
	f.seek(LOOK.file_goes.x)
	assert_true(f._stamp.visible)
	assert_eq(f._stamp.scale, Vector2.ONE, "it sits before they pull")
	assert_true(Rect2(e.file.cover.position, e.file.cover.size).encloses(Rect2(f._stamp.position, f._stamp.size)), "on the cover")
	f.complete_motion()


func test_an_end_that_was_skipped_lies_as_it_should() -> void:
	var e := _end(HqCaseFile.End.LOST)
	e.seek(0.0)
	await wait_process_frames(10)  # it is not yet to be seen
	e.seek(e.length())
	await wait_process_frames(6)
	var at := e.file.case_stamp.position
	e.file.seek(1.0)
	assert_lt(at.distance_to(e.file.case_stamp.position), 1.0, "nothing jumps when the way home begins")
	assert_lt(at.distance_to(e.file.stamp_spot()), 1.0)


func test_the_way_home_has_no_tabs() -> void:
	var e := _end(HqCaseFile.End.LOST)
	assert_eq(WorldPanels.place().node, e)
	var f := FileLeaves.start(e, _city)
	var place := WorldPanels.place()
	assert_true(place == null or place.node != e)
	f.complete_motion()
