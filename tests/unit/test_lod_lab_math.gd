extends GutTest
## LOD lab (tools/look_parity/lod_lab_math.gd): the band cameras hit their ppb, the crops keep the cell aspect and stay in the frame.

const LabMath := preload("res://tools/look_parity/lod_lab_math.gd")
var _cfg: CityConfig


func before_all() -> void:
	_cfg = load("res://content/config/city_config.tres") as CityConfig


func test_camera_focus_ppb_equals_band_ppb() -> void:
	for b in 4:
		var ppb := CityStreetPlan.band_ppb(_cfg, b)
		var cam := LabMath.camera(_cfg, b, ppb, Vector3(10, 5, 10), Vector2(0, 1))
		assert_almost_eq(CityZoomLayers.focus_ppb(cam), ppb, ppb * 0.01, "band %d" % b)
		assert_eq(CityZoomRules.band_of(_cfg, CityZoomLayers.focus_ppb(cam)), b, "band %d is the band the camera lands in" % b)


func test_cameras_are_ortho_below_near_and_perspective_from_near() -> void:
	assert_false(LabMath.camera(_cfg, 0, 4.9, Vector3.ZERO, Vector2(0, 1)).perspective())
	assert_false(LabMath.camera(_cfg, 1, 12.0, Vector3.ZERO, Vector2(0, 1)).perspective())
	assert_true(LabMath.camera(_cfg, 2, 22.0, Vector3.ZERO, Vector2(0, 1)).perspective())
	assert_true(LabMath.camera(_cfg, 3, 42.0, Vector3.ZERO, Vector2(0, 1)).perspective())


func test_project_box_contains_the_centre() -> void:
	var cam := LabMath.camera(_cfg, 3, 42.0, Vector3(4, 6, 0), Vector2(0, -1))
	var r := LabMath.project_box(cam, Vector3(4, 6, 0), Vector3(9, 12, 9))
	assert_true(r.has_point(cam.project(Vector3(4, 6, 0))))
	assert_gt(r.size.y, r.size.x * 0.5)


func test_crop_box_keeps_aspect_and_frame() -> void:
	var frame := Vector2(1920, 1080)
	for r in [Rect2(900, 500, 40, 80), Rect2(-200, -100, 3000, 2000), Rect2(1800, 1000, 100, 100), Rect2(0, 0, 10, 10)]:
		var c := LabMath.crop_box(r, 0.8, 1.2, frame)
		assert_almost_eq(c.size.x / c.size.y, 0.8, 0.001)
		assert_true(c.position.x >= -0.01 and c.position.y >= -0.01 and c.end.x <= frame.x + 0.01 and c.end.y <= frame.y + 0.01, "inside the frame %s" % str(c))


func test_crop_box_contains_a_small_rect() -> void:
	var r := Rect2(900, 500, 40, 80)
	var c := LabMath.crop_box(r, 1.0, 1.3, Vector2(1920, 1080))
	assert_true(c.encloses(r))


func test_grow_scales_about_the_centre() -> void:
	var g := LabMath.grow(Rect2(100, 100, 100, 200), 3.0)
	assert_eq(g.get_center(), Vector2(150, 200))
	assert_almost_eq(g.size.x, 300.0, 0.01)
