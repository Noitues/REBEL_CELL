extends GutTest
## Campaign B street depth (S8a2): the target segment grows with the layer count (CityZoomTarget.for_layers), the camera slides inside it, and CityZoomSegment picks a straight road run
## with no cross street and a clear foreground per CityZoomFrame.score, deterministically, with a fallback when none passes. Pure maths and quad lists only: no rendering.

var _cfg: CityConfig
var _flat := func(_l: Vector2) -> float: return 0.0


func before_all() -> void:
	# BASE2a: the segment picker and its synthetic streets (a frame about 8.4 lots wide) are built for the 6 BU lot the zoom rules were tuned at; PG0 made the shipped lot 36.4 BU (the frame is then
	# about 1.4 lots). Same rules, run at their design grain: a config copy at the legacy lot. The shipped config is untouched.
	_cfg = (load("res://content/config/city_config.tres") as CityConfig).duplicate() as CityConfig
	_cfg.lot_bu = _cfg.scale.legacy_lot_bu


## A synthetic street: the frontage row at lot y 0 (x0..x1, mid-rise), towers / mid-rises in rows 1..3 behind, every lot of y -14..-1 open street; `gaps` are lot x columns where a cross
## street runs away from the camera through the frontage and the rows behind it.
func _street(x0: int, x1: int, gaps: Array[int] = []) -> Array:
	var occ := {}
	var road := {}
	for y in range(-14, 0):
		for x in range(x0 - 12, x1 + 13):
			road[Vector2i(x, y)] = true
	for x in range(x0, x1 + 1):
		for y in range(0, 4):
			if gaps.has(x):
				road[Vector2i(x, y)] = true
			else:
				occ[Vector2i(x, y)] = _cfg.zr_frame_h_bu if y == 0 or (x + y) % 2 != 0 else _cfg.zr_frame_tower_bu + 8.0
	return [occ, road]


# --- length from layers ----------------------------------------------------------------------------

func test_the_segment_length_follows_the_layer_count() -> void:
	assert_lte(_cfg.zr_layer_pitch_lots, 2.0, "3.5 layers fit the 8.4-lot frame only at a pitch of 2 lots or less")
	for layers: int in [8, 10]:
		var t := CityZoomTarget.for_layers(_cfg, layers)
		assert_almost_eq(t.half_len_lots, float(layers) * _cfg.zr_layer_pitch_lots * 0.5 + _cfg.zr_segment_margin_lots, 0.0001)
		assert_gte(t.half_len_lots * 2.0, float(layers) * _cfg.zr_layer_pitch_lots, "%d layers fit the segment" % layers)
		assert_eq(t.layers, layers)
		assert_eq(t.centre, CityZoomTarget.make(_cfg).centre, "same default lot as make()")
	assert_almost_eq(CityZoomTarget.for_layers(_cfg, 8).half_len_lots, 9.0, 0.0001, "shipped config: 8 layers -> 18 lots")
	assert_almost_eq(CityZoomTarget.for_layers(_cfg, 10).half_len_lots, 11.0, 0.0001, "shipped config: 10 layers -> 22 lots")
	assert_eq(CityZoomTarget.make(_cfg).half_len_lots, 6.0, "the round-4 default segment is unchanged")


func test_layers_sit_at_the_pitch_and_the_camera_frame_stays_inside_the_segment() -> void:
	var hw := CityZoomFrame.half_width_lots(_cfg)
	for layers: int in [8, 10]:
		var t := CityZoomTarget.for_layers(_cfg, layers)
		assert_almost_eq(t.layer_along(0) + t.layer_along(layers - 1), 0.0, 0.0001, "symmetric about the centre")
		for k in range(1, layers):
			assert_almost_eq(t.layer_along(k) - t.layer_along(k - 1), _cfg.zr_layer_pitch_lots, 0.0001, "one pitch per layer")
		var prev := -INF
		for k in layers:
			var a := t.layer_camera_along(_cfg, k)
			assert_lte(absf(a) + hw, t.half_len_lots + 0.0001, "layer %d: the frame never leaves the segment" % k)
			assert_gte(a, prev, "the camera slides one way")
			prev = a
			# the layer itself is in frame, inside the 8% edge margin
			var edge := hw * (1.0 - 0.08)
			assert_lte(absf(t.layer_along(k) - a) + _cfg.zr_layer_pitch_lots * 0.5, edge + 0.0001, "layer %d inside the frame's edge margin" % k)


func test_the_street_camera_at_the_centre_is_the_round_4_camera() -> void:
	var t := CityZoomTarget.for_layers(_cfg, 8)
	var a := t.street_cam_at(_cfg, 0.0)
	var b := CityZoomRules.street_cam(_cfg, CityIsoCamera.lot_to_world(_cfg, t.frontage_lot(), 0.0), Vector2(float(t.look.x), float(t.look.y)))
	assert_almost_eq(a.eye().distance_to(b.eye()), 0.0, 0.001)
	var c := t.street_cam_at(_cfg, 3.0)
	var step := c.eye() - a.eye()
	assert_almost_eq(step.length(), 3.0 * _cfg.lot_bu, 0.01, "sliding 3 lots moves the eye 3 lots")
	assert_almost_eq(Vector2(step.x, step.z).normalized().dot(Vector2(t.heading())), 1.0, 0.001, "along the street heading")
	assert_almost_eq(c.yaw_deg, a.yaw_deg, 0.001, "the look does not turn")


# --- the picker ------------------------------------------------------------------------------------

func test_the_picker_is_deterministic() -> void:
	var sc := _street(-20, 20, [5])
	var a := CityZoomSegment.pick(_cfg, sc[0], sc[1], Vector2i(0, 0), 8, _flat, 8)
	var b := CityZoomSegment.pick(_cfg, sc[0], sc[1], Vector2i(0, 0), 8, _flat, 8)
	assert_not_null(a["target"], "a run exists left of the cross street")
	var ta: CityZoomTarget = a["target"]
	var tb: CityZoomTarget = b["target"]
	assert_eq(ta.centre, tb.centre, "same city, same pick")
	assert_eq(ta.look, tb.look)
	assert_eq(float(a["score"]), float(b["score"]))
	assert_eq(a["rejects"], b["rejects"])
	assert_eq(ta.look, Vector2i(0, 1), "looking S at the frontage row")


func test_ties_break_by_lot_then_look() -> void:
	# a uniform street with no gaps: many runs score the same; the lowest centre x wins
	var sc := _street(-30, 30)
	var p := CityZoomSegment.pick(_cfg, sc[0], sc[1], Vector2i(0, 0), 8, _flat, 6)
	var t: CityZoomTarget = p["target"]
	assert_not_null(t)
	for dx in range(-6, 7):
		var o := CityZoomTarget.for_layers(_cfg, 8, Vector2(float(dx) + 0.5, -1.5), Vector2i(0, 1))
		var c := CityZoomSegment.check(_cfg, sc[0], sc[1], o, _flat)
		if bool(c["ok"]) and is_equal_approx(float(c["score"]), float(p["score"])):
			assert_lte(t.centre.x, o.centre.x, "an equal run further east never wins")


func test_picked_runs_have_no_cross_street_and_a_clear_foreground() -> void:
	var sc := _street(-20, 20, [5])
	var occ: Dictionary = sc[0]
	var road: Dictionary = sc[1]
	for layers: int in [8, 10]:
		var p := CityZoomSegment.pick(_cfg, occ, road, Vector2i(0, 0), layers, _flat, 8)
		var t: CityZoomTarget = p["target"]
		assert_not_null(t, "%d layers: picked" % layers)
		assert_eq(String(p["reason"]), "")
		var front := t.frontage_lot()
		for j: int in CityZoomSegment.run_offsets(t):
			var fc := CityZoomFrame.cell_at(front, t.look, 0.5, float(j))
			assert_false(road.has(fc), "no cross street through the frontage at %s" % str(fc))
			assert_ne(fc.x, 5, "the run stops short of the cross street")
			assert_true(road.has(CityZoomFrame.cell_at(front, t.look, -0.5, float(j))), "one straight road in front")
		var d := CityZoomFrame.eye_lots(_cfg)
		for a: float in CityZoomSegment.camera_poses(_cfg, t):
			var f := t.frontage_at(a)
			var s := CityZoomFrame.score(_cfg, occ, road, f, t.look, 0.0, _flat)
			assert_false(bool(s["gated"]), "pose %.1f: the scorer finds the foreground clear" % a)
			assert_true(bool(s["eye_ok"]))
			assert_gte(float(s["score"]), float(p["score"]) - 0.0001, "the run scores its weakest pose")
		assert_false(occ.has(CityZoomFrame.cell_at(front, t.look, -d, 0.0)), "the eye lot is open")


func test_a_cross_street_or_an_occluder_rejects_a_run() -> void:
	var sc := _street(-20, 20, [3])
	var t := CityZoomTarget.for_layers(_cfg, 8, Vector2(0.5, -1.5), Vector2i(0, 1))
	var c := CityZoomSegment.check(_cfg, sc[0], sc[1], t, _flat)
	assert_false(bool(c["ok"]))
	assert_eq(String(c["reason"]), CityZoomSegment.REJECT_CROSS)
	var clean := _street(-20, 20)
	assert_true(bool(CityZoomSegment.check(_cfg, clean[0], clean[1], t, _flat)["ok"]), "the same run without the cross street passes")
	# a kiosk block in the wedge in front of the end pose
	var occ: Dictionary = (clean[0] as Dictionary).duplicate()
	var poses := CityZoomSegment.camera_poses(_cfg, t)
	var f := t.frontage_at(poses[poses.size() - 1])
	for s in range(-5, -3):
		for a in range(-2, 3):
			occ[CityZoomFrame.cell_at(f, t.look, float(s) + 0.5, float(a))] = 12.0
	var c2 := CityZoomSegment.check(_cfg, occ, clean[1], t, _flat)
	assert_false(bool(c2["ok"]))
	assert_eq(String(c2["reason"]), CityZoomSegment.REJECT_GATED, "the scorer gates the occluded pose")


func _strict_cfg() -> CityConfig:
	var c := _cfg.duplicate() as CityConfig  # a copy: the loaded config stays read-only
	c.zr_segment_relaxed = false
	c.zr_run_on = false  # B-103: the staged pick would take the core run; this pins the strict-only picker
	return c


func test_no_strict_run_falls_back_to_the_default_target_lengthened() -> void:
	# cross streets every 4 lots (the seed-7 core's 3-lot blocks): no strict 18-lot run anywhere
	var strict := _strict_cfg()
	var gaps: Array[int] = []
	for x in range(-40, 41, 4):
		gaps.append(x)
	var sc := _street(-40, 40, gaps)
	var p := CityZoomSegment.pick(strict, sc[0], sc[1], Vector2i(0, 0), 8, _flat, 6)
	assert_null(p["target"])
	assert_false(bool(p["strict"]))
	assert_ne(String(p["reason"]), "", "a reason when nothing passes")
	assert_gt(int((p["rejects"] as Dictionary)[CityZoomSegment.REJECT_CROSS]), 0)
	assert_eq(int(p["tried"]), 13 * 13 * 4)
	var t := CityZoomSegment.pick_or_default(strict, sc[0], sc[1], Vector2i(0, 0), 8, _flat, 6)
	assert_eq(t.centre, CityZoomTarget.make(_cfg).centre, "the default lot")
	assert_almost_eq(t.half_len_lots, CityZoomTarget.half_len_for(_cfg, 8), 0.0001, "lengthened for 8 layers")
	# a 4-layer street (10 lots) fits between two cross streets 12 lots apart
	var wide: Array[int] = [-12, 0, 12]
	var sw := _street(-24, 24, wide)
	assert_not_null(CityZoomSegment.pick(strict, sw[0], sw[1], Vector2i(0, 0), 4, _flat, 8)["target"], "a short street still finds a run")
	assert_null(CityZoomSegment.pick(strict, sw[0], sw[1], Vector2i(0, 0), 8, _flat, 8)["target"], "a long one does not")


func test_the_relaxed_pick_takes_the_fewest_cross_streets_and_no_road_still_falls_back() -> void:
	assert_true(_cfg.zr_segment_relaxed, "shipped: relaxed when no strict run exists")
	var rc := _cfg.duplicate() as CityConfig  # a copy with the B-103 staged pick off: the relaxed order itself
	rc.zr_run_on = false
	var gaps: Array[int] = []
	for x in range(-40, 41, 4):
		gaps.append(x)
	var sc := _street(-40, 40, gaps)
	var a := CityZoomSegment.pick(rc, sc[0], sc[1], Vector2i(0, 0), 8, _flat, 6)
	var b := CityZoomSegment.pick(rc, sc[0], sc[1], Vector2i(0, 0), 8, _flat, 6)
	var t: CityZoomTarget = a["target"]
	assert_not_null(t, "a relaxed run")
	assert_false(bool(a["strict"]))
	assert_true(String(a["reason"]).contains("relaxed"))
	assert_eq(t.centre, (b["target"] as CityZoomTarget).centre, "deterministic")
	assert_eq(int((a["check"] as Dictionary)["cross"]), 4, "19 lots over a 4-lot period: the fewest cross-street lots any run can have")
	assert_eq(int((a["check"] as Dictionary)["gated_poses"]), 0, "no pose gated in the open synthetic street")
	# no street at all: nothing eligible, the default target lengthened
	var none := CityZoomSegment.pick(_cfg, sc[0], {}, Vector2i(0, 0), 10, _flat, 4)
	assert_null(none["target"])
	assert_eq(int((none["rejects"] as Dictionary)[CityZoomSegment.REJECT_NO_ROAD]), int(none["tried"]))
	var fb := CityZoomSegment.pick_or_default(_cfg, sc[0], {}, Vector2i(0, 0), 10, _flat, 4)
	assert_almost_eq(fb.half_len_lots, 11.0, 0.0001)
	assert_eq(fb.look, CityZoomTarget.make(_cfg).look)


# --- the view parts that read half_len_lots ------------------------------------------------------

func test_the_highlight_covers_a_long_segment() -> void:
	var t := CityZoomTarget.for_layers(_cfg, 10)
	var road := {}
	for j in range(-14, 15):
		road[CityZoomFrame.cell_at(t.frontage_lot(), t.look, -1.5, float(j))] = true
	var q := CityZoomHighlight.quads_for(_cfg, t, 4.9, _flat, road)
	var c0 := t.centre_world(_cfg, 0.0)
	var h := Vector2(t.heading())
	var lo := INF
	var hi := -INF
	var fills := 0
	for e: Dictionary in q:
		if e.get("fill", false):
			fills += 1
		for p: Vector3 in e["pts"]:
			var a := Vector2(p.x - c0.x, p.z - c0.z).dot(h) / _cfg.lot_bu
			lo = minf(lo, a)
			hi = maxf(hi, a)
	assert_almost_eq(lo, -t.half_len_lots, 0.01, "the outline reaches the first end")
	assert_almost_eq(hi, t.half_len_lots, 0.01, "and the last end")
	assert_eq(fills, int(t.half_len_lots * 2.0) + 1, "one fill quad per road lot of the 22-lot segment (its ends sit on lot centres: two half lots), none outside")


func test_the_staged_rows_follow_the_camera_along_a_long_segment() -> void:
	var t := CityZoomTarget.for_layers(_cfg, 10)
	var hw := CityZoomFrame.half_width_lots(_cfg)
	for k in t.layers:
		var a := t.layer_camera_along(_cfg, k)
		var cam := t.street_cam_at(_cfg, a)
		var cells := CityZoomStage.cells(_cfg, CityIsoCamera.world_to_lot(_cfg, cam.eye()), CityZoomStage.look_of(cam), cam.eye_distance() / _cfg.lot_bu)
		var ys := {}
		var xs := {}
		for c: Vector2i in cells:
			ys[c.y] = true
			xs[c.x] = true
		assert_eq(ys.size(), t.rows, "layer %d: the staged rows" % k)
		for r in t.rows:
			assert_true(ys.has(int(floorf(t.centre.y - 1.0)) + r), "layer %d: the rows of the target" % k)
		var fx := floori(t.frontage_at(a).x)
		assert_true(xs.has(fx), "layer %d: the widening is under the camera" % k)
		var span := float(xs.size())
		assert_lte(span, 2.0 * (hw + _cfg.zr_stage_margin_lots) + 3.0, "layer %d: the widening is camera sized, not segment sized" % k)
