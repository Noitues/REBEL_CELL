extends GutTest
## ART zoom rules round 3 (ART CALL 48): the staged street is a view-only, deterministic, gated widening of the road in front of the frontage, and nodes sit only on floors the frame shows.

var _cfg: CityConfig


func before_all() -> void:
	# BASE2a: the dolly / staged-street maths is built for the 6 BU lot the zoom rules were tuned at; PG0 made the shipped lot 36.4 BU (a street lot is then 60 m wide, the frame about 1.4 lots).
	# Same rules, run at their design grain: a config copy at the legacy lot (CityScaleConfigData.legacy_lot_bu). The shipped config is untouched.
	_cfg = (load("res://content/config/city_config.tres") as CityConfig).duplicate() as CityConfig
	_cfg.lot_bu = _cfg.scale.legacy_lot_bu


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


# --- round 4: one target street, every pose derives from it ------------------------------------------

func _dolly_poses(t: CityZoomTarget, n: int) -> Array[CityIsoCamera]:
	var cw := t.centre_world(_cfg, 0.0)
	var fw := CityIsoCamera.lot_to_world(_cfg, t.frontage_lot(), 0.0)
	var fin := CityZoomRules.street_cam(_cfg, fw, Vector2(float(t.look.x), float(t.look.y)))
	var c3 := CityIsoCamera.new()
	c3.ortho = 131.0
	c3.target = cw
	var out: Array[CityIsoCamera] = []
	for i in n:
		out.append(CityZoomRules.dolly_cam(_cfg, c3, fin, float(i) / float(n - 1)))
	return out


func test_the_target_street_defines_the_frontage_and_the_camera_axis() -> void:
	var t := CityZoomTarget.make(_cfg)
	assert_eq(t.frontage_lot(), Vector2(34.5, -9.0), "the frontage line of the staged rows: the lot the street camera was chosen on")
	assert_eq(t.heading(), Vector2i(1, 0), "looking N across the street: the street runs along X")
	var ends := t.end_lots()
	assert_eq(ends[0].y, t.centre.y)
	assert_almost_eq(ends[0].x + ends[1].x, 2.0 * t.centre.x, 0.001, "the end lots are symmetric about the centre")
	var cam := CityZoomRules.street_cam(_cfg, CityIsoCamera.lot_to_world(_cfg, t.frontage_lot(), 0.0), Vector2(float(t.look.x), float(t.look.y)))
	var cells := CityZoomStage.cells(_cfg, CityIsoCamera.world_to_lot(_cfg, cam.eye()), CityZoomStage.look_of(cam), cam.eye_distance() / _cfg.lot_bu)
	var ys := {}
	for c: Vector2i in cells:
		ys[c.y] = true
	assert_true(ys.has(int(floorf(t.centre.y))), "the staged rows contain the centre of the target segment")


func test_every_dolly_pose_looks_at_the_target() -> void:
	var t := CityZoomTarget.make(_cfg)
	var cw := t.centre_world(_cfg, 0.0)
	for cam in _dolly_poses(t, 75):
		assert_lt(CityZoomTarget.angle_to(cam, cw), 14.0, "the camera looks at the target segment centre within 14 degrees")


func test_the_dolly_heading_changes_smoothly_by_the_shortest_arc() -> void:
	var t := CityZoomTarget.make(_cfg)
	var poses := _dolly_poses(t, 75)
	var total := 0.0
	var worst := 0.0
	for i in range(1, poses.size()):
		var d := CityZoomTarget.yaw_step(poses[i - 1].yaw_deg, poses[i].yaw_deg)
		worst = maxf(worst, absf(d))
		total += d
	assert_lt(worst, 3.0, "no frame turns more than 3 degrees (no sudden swing)")
	assert_lt(absf(total), 180.0, "the whole dolly turns by the shortest arc")
	assert_almost_eq(total, CityZoomTarget.yaw_step(poses[0].yaw_deg, poses[poses.size() - 1].yaw_deg), 0.5, "monotone: no overshoot")
	assert_almost_eq(poses[poses.size() - 1].yaw_deg, 90.0, 0.01, "it ends looking N")


## Round 6: the shop band's brightest horizontal is the fascia sign row, not the window bottoms (area-weighted emission of the storefront quads by height).
func _band_light(quads: Array[Dictionary], y0: float, y1: float) -> float:
	var sum := 0.0
	for q: Dictionary in quads:
		if int(q["cls"]) != CityZoomPlan.Cls.STORE and int(q["cls"]) != CityStreetPlan.TEXT_CLS:
			continue
		var p: Array = q["pts"]
		var cy := ((p[0] as Vector3).y + (p[2] as Vector3).y) * 0.5
		if cy < y0 or cy >= y1:
			continue
		var w := ((p[1] as Vector3) - (p[0] as Vector3)).length()
		var h := ((p[3] as Vector3) - (p[0] as Vector3)).length()
		var c: Color = (q["cols"] as Array)[0]
		sum += w * h * (0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b)
	return sum


func test_the_sign_row_outshines_the_window_row() -> void:
	for seed_i in [3, 11, 29, 57]:
		var q := CityStreetPlan.build_for_band(&"storefront", CityZoomRules.Band.STREET, seed_i, _cfg)
		var fh := _cfg.zr_shop_h_bu
		var windows := _band_light(q, 0.2, fh - 0.4)
		var signs := _band_light(q, fh - 0.3, fh - 0.3 + _cfg.zr_fascia_h + 0.01)
		assert_gt(signs, windows, "seed %d: the fascia row carries more light than the window row" % seed_i)


func test_the_round_6_defaults_darken_the_foot_and_the_far_towers() -> void:
	assert_lt(_cfg.zr_win_bot, _cfg.zr_win_top, "window glow rises toward the sign row")
	assert_lt(_cfg.zr_base_dim_a, 1.0, "the facade foot dims in the street")
	assert_gt(_cfg.zr_far_dim, 0.0, "the far towers take the plum / dim rule")
	assert_false(_cfg.zr_stage_hide_cars, "TR1: the staged street keeps the moving street cars (fast traffic at the jack-in zoom)")


func test_the_target_highlight_is_additive_inside_the_segment_and_fades_out_of_the_city_band() -> void:
	var t := CityZoomTarget.make(_cfg)
	var ground := func(_l: Vector2) -> float: return 0.0
	var a := CityZoomHighlight.quads_for(_cfg, t, 4.9, ground)
	var b := CityZoomHighlight.quads_for(_cfg, t, 4.9, ground)
	assert_gt(a.size(), 6, "fill, outline, end markers and the column")
	assert_eq(a.size(), b.size())
	var c0 := t.centre_world(_cfg, 0.0)
	var reach := (t.half_len_lots + 1.0) * _cfg.lot_bu
	for q: Dictionary in a:
		assert_eq(int(q["mode"]), 2, "additive")
		for p: Vector3 in q["pts"]:
			assert_lt(Vector2(p.x - c0.x, p.z - c0.z).length(), reach * 1.5, "inside the segment")
	assert_almost_eq(CityZoomHighlight.fade_at(_cfg, 4.9), 1.0, 0.001, "full in the City band")
	assert_almost_eq(CityZoomHighlight.fade_at(_cfg, _cfg.zr_hl_fade.y), 0.0, 0.001, "gone from the District band")


func test_round_7_highlight_fill_is_faint_and_only_on_the_road_cells() -> void:
	assert_lte(_cfg.zr_hl_fill, 0.25, "O-16: the fill is well below round 6 (0.35); round 7b middle value 0.22")
	assert_true(_cfg.zr_hl_fill_roads)
	var t := CityZoomTarget.make(_cfg)
	var ground := func(_l: Vector2) -> float: return 0.0
	var none := CityZoomHighlight.quads_for(_cfg, t, 4.9, ground, {})
	for q: Dictionary in none:
		assert_false(q.get("fill", false), "no road cell, no fill")
	var road := {Vector2i(34, -8): true, Vector2i(35, -8): true, Vector2i(80, 80): true}
	var some := CityZoomHighlight.quads_for(_cfg, t, 4.9, ground, road)
	var fills := 0
	var c0 := t.centre_world(_cfg, 0.0)
	for q: Dictionary in some:
		if q.get("fill", false):
			fills += 1
			for p: Vector3 in q["pts"]:
				assert_lt(Vector2(p.x - c0.x, p.z - c0.z).length(), 3.0 * _cfg.lot_bu, "the fill sits on the two road cells, not on the far one")
	assert_eq(fills, 2, "one flat quad per road cell of the segment")
	assert_eq(some.size(), none.size() + 2)
