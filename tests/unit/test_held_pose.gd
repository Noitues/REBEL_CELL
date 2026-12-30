extends GutTest
## The camera pose that holds a ground point on a line of the screen (HeldPose), tier fast.


func _cam(yaw: float, pitch: float, wide: float, target: Vector3) -> CityIsoCamera:
	var c := CityIsoCamera.new()
	c.viewport = Vector2(1280, 720)
	c.yaw_deg = yaw
	c.pitch_deg = pitch
	c.ortho = wide
	c.target = target
	return c


func test_the_place_goes_straight_and_both_ends_are_exact() -> void:
	var site := Vector3(238.9, 0, 110.7)
	var city := _cam(135, 40, 1022.7, Vector3(24.8, 0, -72.6))
	var raid := _cam(90, 58, 450.8, Vector3(240, 0, 130))
	var a := HeldPose.of(city, site)
	var b := HeldPose.of(raid, site)
	var cam := _cam(0, 45, 1, Vector3.ZERO)
	var last := city.ortho
	for i in 21:
		var s := i / 20.0
		a.mix(b, s).put(cam)
		assert_lt(cam.project(site).distance_to(a.px.lerp(b.px, s)), 0.05, "on its line at %.2f" % s)
		assert_lte(cam.ortho, last)
		last = cam.ortho
		for end: Array in [[0.0, city], [1.0, raid]]:
			if s == end[0]:
				for p: Vector2 in [Vector2.ZERO, Vector2(1280, 0), Vector2(640, 720)]:
					assert_lt(cam.unproject(p).distance_to((end[1] as CityIsoCamera).unproject(p)), 0.05, "the same picture at the end")


func test_it_runs_in_the_shared_camera_path() -> void:
	var site := Vector3(238.9, 0, 110.7)
	var a := HeldPose.of(_cam(135, 40, 1022.7, Vector3(24.8, 0, -72.6)), site)
	var b := HeldPose.of(_cam(90, 58, 450.8, Vector3(240, 0, 130)), site)
	var path := CameraPath.new(a).to(b, 1.0, &"answer").rest(0.5).to(a, 1.0, &"travel")
	assert_eq(path.at(0.0).get("wide"), a.wide)
	assert_almost_eq(float(path.at(1.2).get("wide")), b.wide, 0.001, "it rests on the raid")
	assert_almost_eq(float(path.at(9.0).get("wide")), a.wide, 0.001, "and comes back")
	var cam := _cam(0, 45, 1, Vector3.ZERO)
	for i in 26:
		(path.at(i * 0.1) as HeldPose).put(cam)
		var on := cam.project(site)
		assert_lt(on.distance_to(Geometry2D.get_closest_point_to_segment(on, a.px, b.px)), 0.05, "never off its line")


func test_headless_the_run_ends_on_the_last_pose() -> void:
	var a := HeldPose.new(Vector3.ZERO, Vector2(700, 600), 135, 40, 1000)
	var b := HeldPose.new(Vector3.ZERO, Vector2(720, 280), 90, 58, 450)
	var shown: Array[HeldPose] = []
	var run := CameraRun.start(self, CameraPath.new(a).to(b, 1.1, &"answer"), func(p: HeldPose) -> void: shown.append(p))
	assert_true(await wait_for_signal(run.ended, 2.0), "it is over")
	assert_eq(shown.back(), b)
