extends GutTest
## ART zoom rules round 3 (ART CALL 48): the staged street is a view-only, deterministic, gated widening of the road in front of the frontage, and nodes sit only on floors the frame shows.

var _cfg: CityConfig


func before_all() -> void:
	_cfg = load("res://content/config/city_config.tres") as CityConfig


func _street_cam() -> CityIsoCamera:
	var fw := CityIsoCamera.lot_to_world(_cfg, Vector2(34.5, -9.0), 0.0)
	return CityZoomRules.street_cam(_cfg, fw, Vector2(0.0, -1.0))


func test_the_widening_is_three_lots_across_and_deterministic() -> void:
	var cam := _street_cam()
	var a := CityZoomStage.for_cam(_cfg, cam, true)
	var b := CityZoomStage.for_cam(_cfg, cam, true)
	assert_gt(a.size(), 20, "a road across the whole frame")
	assert_eq(a.size(), b.size())
	for c: Vector2i in a:
		assert_true(b.has(c), "same cells every call")
	var rows := {}
	var offs := {}
	for c: Vector2i in a:
		rows[c.y] = true
		offs[int((a[c] as Dictionary)["off"])] = true
	assert_eq(rows.size(), _cfg.zr_stage_rows, "3 rows of lots = 36 m, three times a one-lot street")
	assert_eq(offs.size(), _cfg.zr_stage_rows, "one road-shader offset per row")
	assert_eq(int((a.values()[0] as Dictionary)["axis"]), 0, "looking along Z the road runs along X")


func test_the_rows_stand_in_front_of_the_frontage_line_and_never_on_it() -> void:
	var cam := _street_cam()
	var a := CityZoomStage.for_cam(_cfg, cam, true)
	# frontage line is lot y = -9.0; looking N the camera side has larger y: the cells are y = -9, -8, -7
	for c: Vector2i in a:
		assert_true(c.y >= -9 and c.y <= -7, "cell %s in front of the line, none inside the frontage row" % str(c))
	# every look gives rows on the camera's side
	for look: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var cells := CityZoomStage.cells(_cfg, Vector2(10.5, 10.5), look, 6.5)
		for c: Vector2i in cells:
			var along := (c.x if look.x != 0 else c.y)
			if look.x + look.y > 0:
				assert_true(along >= 10 and along <= 16, "positive look: ahead of the eye, short of the line (%d)" % along)
			else:
				assert_true(along <= 10 and along >= 3, "negative look: ahead of the eye, short of the line (%d)" % along)


func test_the_staging_is_view_only() -> void:
	var prisms: Array = [{"cell": Rect2i(34, -8, 1, 1), "h": 10.0, "key": 1}, {"cell": Rect2i(34, -12, 1, 1), "h": 30.0, "key": 2}]
	var snapshot := prisms.duplicate(true)
	var cells := CityZoomStage.for_cam(_cfg, _street_cam(), true)
	var hid := CityZoomStage.hidden_prisms(prisms, cells)
	assert_eq(hid, [0] as Array[int], "the building standing on the widened road is hidden, the facing row (y -12) is not touched")
	assert_eq(prisms, snapshot, "no prism data changed (the heights and cells are the real ones)")


func test_the_gate_needs_rules_a_perspective_camera_and_the_street_band() -> void:
	var cam := _street_cam()
	assert_true(CityZoomStage.active(_cfg, cam, true))
	assert_false(CityZoomStage.active(_cfg, cam, false), "rules off: no staging")
	assert_true(CityZoomStage.for_cam(_cfg, cam, false).is_empty())
	var ortho := CityIsoCamera.new()
	assert_false(CityZoomStage.active(_cfg, ortho, true), "the city view (orthographic) is never staged")
	var far := cam.copy()
	far.ortho = far.ortho * 4.0
	assert_false(CityZoomStage.active(_cfg, far, true), "above the street band: no staging")
	assert_false(CityZoomStage.active(_cfg, null, true))


func test_nodes_and_markers_use_only_floors_the_frame_shows() -> void:
	var depth := _cfg.lot_bu * CityZoomFrame.eye_lots(_cfg)
	var top := CityZoomStage.frame_top_bu(_cfg, depth)
	assert_gt(top, 20.0, "about 20 BU (40 m) of facade above the eye at the frontage")
	var f := CityZoomStage.node_floor(_cfg, 40, 80.0, depth)
	assert_true(float(f + 1) * _cfg.zr_floor_bu <= top, "the chosen floor's top is inside the frame")
	assert_eq(CityZoomStage.node_floor(_cfg, 2, 80.0, depth), 2, "a low preferred floor is kept")
	assert_eq(CityZoomStage.node_floor(_cfg, 40, 4.0, depth), 1, "a low building caps the floor by its own height")
	assert_gt(CityZoomStage.frame_top_bu(_cfg, depth * 2.0), top, "farther facades show more height")
	assert_eq(CityZoomStage.node_floor(_cfg, 5, 80.0, 0.0), 0, "at the lens nothing is visible: ground floor")


func test_the_staging_defaults() -> void:
	assert_true(_cfg.zr_stage_on)
	assert_false(_cfg.zoom_rules_on, "the zoom rules (and so the staging) stay off by default")
