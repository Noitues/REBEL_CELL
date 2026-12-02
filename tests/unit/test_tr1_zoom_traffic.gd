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
