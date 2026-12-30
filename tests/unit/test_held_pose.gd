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
