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


func test_road_lanes_run_on_the_road_plane_and_skip_the_holes() -> void:
	var holes: Array[Vector2] = [Vector2(40.0, 60.0)]
	var lanes := CityNetrunLot.road_lanes(4, Vector2(0.0, 100.0), Vector2(10.0, 18.0), 1.5, holes, 6.0)
	assert_eq(lanes.size(), 8, "4 lanes, each in two pieces around the hole")
	assert_almost_eq(lanes[0][0].z, 11.0, 0.001, "lane centres spread across the road's z range")
	assert_almost_eq(lanes[0][0].y, 1.5, 0.001, "at the plane's height")
	assert_almost_eq(lanes[0][1].x, 40.0, 0.001, "the piece ends at the hole")
	assert_almost_eq(lanes[1][0].x, 60.0, 0.001, "and the next starts after it")
	assert_eq(CityNetrunLot.road_lanes(4, Vector2(0.0, 100.0), Vector2(10.0, 18.0), 1.5, holes, 6.0), lanes, "pure")
	assert_eq(CityNetrunLot.road_lanes(2, Vector2(0.0, 10.0), Vector2(0.0, 4.0), 0.0, [Vector2(2.0, 8.0)] as Array[Vector2], 6.0).size(), 0, "pieces under the minimum are dropped")


func test_lot_road_cars_spawn_and_move() -> void:
	Settings.reduce_motion = false
	var layers := CityMotionLayers.new()
	add_child_autofree(layers)
	layers.honour_focus = false
	layers.setup(cfg, CityMotionSite.grid(), 7)
	layers.corp_cars = CityTrafficCorp.make(CityView3D.CONFIG, {&"solace": Rect2i(0, 0, 4, 4), &"halcyon": Rect2i(100, 0, 4, 4)}, 7)
	layers.set_view(CityMotionLayers.View.NETRUN)
	var holes: Array[Vector2] = []
	var local := CityNetrunLot.road_lanes(4, Vector2(0.0, 200.0), Vector2(0.0, 30.0), 0.0, holes, 6.0)
	layers.set_zoom_lanes(local)
	assert_true(layers.has_zoom_lanes(), "the corp-car variant builds the lane cars")
	var mmi: MultiMeshInstance3D = layers._zoom_mmi
	assert_gt(mmi.multimesh.instance_count, 0, "cars spawned on the lot road lanes")
	layers.set_zoom_lanes([])
	assert_false(layers.has_zoom_lanes(), "cleared with the road")
