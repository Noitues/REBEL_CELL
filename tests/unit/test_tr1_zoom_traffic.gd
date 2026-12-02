extends GutTest
## TR1 (tier fast): fast traffic stays on at the jack-in zoom. The staged street no longer hides the moving street cars, and the
## street-car clock moves (the shader reads it: two frames differ), so the zoom road carries moving traffic, not only static streaks.

var cfg: CityMotionConfigData
var _reduce_motion: bool = false


func before_all() -> void:
	cfg = CityMotionConfigData.shipped()
	_reduce_motion = Settings.reduce_motion


func after_each() -> void:
	Settings.reduce_motion = _reduce_motion


func test_the_stage_keeps_the_street_cars() -> void:
	assert_false(CityConfig.new().zr_stage_hide_cars, "the staged street does not hide the street car layer")


func test_the_street_car_clock_runs_at_the_zoom_pose() -> void:
	Settings.reduce_motion = false
	var layers := CityMotionLayers.new()
	add_child_autofree(layers)
	layers.honour_focus = false
	layers.setup(cfg, CityMotionSite.grid(), 7)
	layers.set_view(CityMotionLayers.View.NETRUN)
	assert_true((layers.groups[&"traffic"] as Node3D).visible, "the traffic group shows")
	assert_not_null(layers._street_mmi, "street cars exist")
	assert_true(CityMotionClock.street_streaks(false), "the cars streak at speed")
	var L := CityMotionClock.Layer.STREET_CARS
	assert_gt(CityMotionClock.rate(cfg, L, false, false, true), 0.0, "a live street-car clock advances (the shader reads it: two frames differ)")
	assert_gt(CityMotionClock.rate(cfg, L, false, true, true), 0.0, "and under reduce motion still moves at the reduced share")


func test_moving_lanes_follow_the_road_lots() -> void:
	var c := CityConfig.new()
	var strip := {Vector2i(3, 5): true, Vector2i(3, 6): true, Vector2i(3, 7): true, Vector2i(3, 9): true, Vector2i(4, 5): true}
	var ground := func(_l: Vector2) -> float: return 2.0
	var lanes := CityZoomRoad.moving_lanes(c, strip, 1, ground)
	# column 3: a run of 3 lots and a run of 1 lot; column 4: a run of 1: three runs of zr_moving_lanes lanes
	assert_eq(lanes.size(), 3 * c.zr_moving_lanes, "one polyline per lane per run")
	assert_eq(lanes[0].size(), 4, "a 3-lot run has 3 lots + the far edge as points")
	assert_almost_eq(lanes[0][0].y, 2.0 + c.zr_moving_lift_bu, 0.001, "lifted over the ground")
	assert_gt(lanes[0][3].z, lanes[0][0].z, "runs along z for axis 1")
	var again := CityZoomRoad.moving_lanes(c, strip, 1, ground)
	assert_eq(again, lanes, "pure and ordered")
	var x := CityZoomRoad.moving_lanes(c, strip, 0, ground)
	assert_gt(x[0][x[0].size() - 1].x, x[0][0].x, "axis 0 runs along x")
