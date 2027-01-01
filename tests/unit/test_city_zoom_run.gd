extends GutTest
## B-103 staged run (CityZoomRun): along an 8- and a 10-layer Campaign B street the staging fills the frontage row's cross streets with infill buildings, melts the near block over the
## whole run so no layer camera pose sees a building before the frontage, builds deterministically, makes CityZoomSegment accept the run, and never applies off the Street band. Pure maths
## on a synthetic seed-7-like core (3-lot blocks between 1-lot streets): no rendering.

const ROWS_BACK := 12
var _cfg: CityConfig
var _flat := func(_l: Vector2) -> float: return 0.0


func before_all() -> void:
	# BASE2a: the staged run and its synthetic core (1-lot streets, 3-lot blocks, a frame about 8 lots wide) are built for the 6 BU lot the zoom rules were tuned at; PG0 made the shipped lot 36.4 BU
	# (a street lot is then 60 m wide, the frame about 1.4 lots). Same rules, run at their design grain: a config copy at the legacy lot. The shipped config is untouched.
	_cfg = (load("res://content/config/city_config.tres") as CityConfig).duplicate() as CityConfig
	_cfg.lot_bu = _cfg.scale.legacy_lot_bu


## A prism on lot `c` (1 x 1, inset 0.4 BU), height `h`, key from the lot.
func _prism(c: Vector2i, h: float) -> Dictionary:
	var a := CityIsoCamera.lot_to_world(_cfg, Vector2(c))
	var b := CityIsoCamera.lot_to_world(_cfg, Vector2(c) + Vector2.ONE)
	var lo := Vector2(a.x, a.z) + Vector2.ONE * 0.4
	var hi := Vector2(b.x, b.z) - Vector2.ONE * 0.4
	return {"poly": PackedVector2Array([lo, Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y)]), "y0": 0.0, "h": h, "taper": 0.0, "ink": Color(0.2, 0.1, 0.3), "terr": &"",
		"key": 100000 + (c.x + 500) * 1000 + (c.y + 500), "building": 0, "cell": Rect2i(c, Vector2i.ONE), "centre": (lo + hi) * 0.5, "chunk": Vector2i.ZERO, "hq": false, "ground": 0.0}


## The seed-7 core in miniature: E-W streets on lot rows y = 3 (mod 4), N-S cross streets on columns x = 3 (mod 4), every other lot a building (heights by lot hash, mid-rise to tower).
## Returns [prisms, occ, road].
func _core(x0: int, x1: int, y0: int, y1: int) -> Array:
	var prisms: Array[Dictionary] = []
	var road := {}
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var c := Vector2i(x, y)
			if posmod(x, 4) == 3 or posmod(y, 4) == 3:
				road[c] = true
			else:
				prisms.append(_prism(c, 12.0 + float(posmod(x * 7 + y * 13, 5)) * 6.0))
	return [prisms, CityZoomFrame.occupancy(prisms), road]


## A target on the E-W street at lot row -1 (posmod 3): the frontage row y = 0 (looking S, +y) or y = -2 (looking N); the staged rows run over the street and the block across it.
func _target(layers: int, look: Vector2i) -> CityZoomTarget:
	var front := Vector2(1.5, 0.0) if look.y > 0 else Vector2(1.5, -1.0)
	return CityZoomTarget.for_layers(_cfg, layers, front - Vector2(look) * float(_cfg.zr_stage_rows) * 0.5, look)


func _hidden_set(run: CityZoomRun) -> Dictionary:
	var out := {}
	for n: int in run.hidden:
		out[n] = true
	return out


# --- the near block melts over the whole run --------------------------------------------------------

func test_no_layer_pose_sees_a_building_before_the_frontage() -> void:
	var city := _core(-40, 40, -24, 16)
	var prisms: Array = city[0]
	var tan_h := tan(deg_to_rad(CityZoomRules.fov_h_of(_cfg.zr_fov)) * 0.5)
	var d := CityZoomFrame.eye_lots(_cfg)
	for layers: int in [8, 10]:
		for look: Vector2i in [Vector2i(0, 1), Vector2i(0, -1)]:
			var t := _target(layers, look)
			var run := CityZoomRun.build(_cfg, t, prisms, _flat)
			var gone := _hidden_set(run)
			var poses := CityZoomSegment.camera_poses(_cfg, t)
			assert_gt(poses.size(), 3, "%d layers: the camera slides" % layers)
			for a: float in poses:
				var f := t.frontage_at(a)
				var cam := t.street_cam_at(_cfg, a)
				assert_not_null(CityZoomRun.on_cam(_cfg, run, cam), "%d layers %s pose %.1f: the camera stands on the run" % [layers, str(look), a])
				var bad := 0
				for n in prisms.size():
					if gone.has(n):
						continue
					var cell: Rect2i = prisms[n]["cell"]
					for y in range(cell.position.y, cell.end.y):
						for x in range(cell.position.x, cell.end.x):
							var rel := Vector2(float(x) + 0.5, float(y) + 0.5) - f
							var s := rel.dot(Vector2(t.look))
							var lat := rel.dot(Vector2(t.heading()))
							# in the frustum between the eye (and its own lot) and the frontage line, a lot's half diagonal of slack
							if s < 0.0 and s > -d - 0.75 and absf(lat) <= maxf(d + s, 0.0) * tan_h + 0.75:
								bad += 1
				assert_eq(bad, 0, "%d layers %s pose %.1f: no unhidden building lot in the frustum before the frontage" % [layers, str(look), a])
				var eye := CityIsoCamera.world_to_lot(_cfg, cam.eye())
				assert_true(run.near.has(Vector2i(floori(eye.x), floori(eye.y))), "pose %.1f: the eye lot is melted" % a)


func test_the_melt_covers_the_run_not_one_pose_and_never_the_frontage() -> void:
	var city := _core(-40, 40, -24, 16)
	var prisms: Array = city[0]
	var t := _target(10, Vector2i(0, 1))
	var run := CityZoomRun.build(_cfg, t, prisms, _flat)
	var offs := CityZoomRun.offsets(_cfg, t)
	assert_eq(offs.size(), 2 * ceili(t.half_len_lots + _cfg.zr_run_margin_lots) + 1, "the segment plus the margin each side")
	var ys := {}
	for c: Vector2i in run.cells:
		ys[c.y] = true
		assert_eq(int((run.cells[c] as Dictionary)["axis"]), 0, "the road runs across the view (along X)")
	assert_eq(ys.size(), _cfg.zr_stage_rows, "the staged rows")
	assert_eq(run.cells.size(), _cfg.zr_stage_rows * offs.size(), "every row over the whole run")
	var gone := _hidden_set(run)
	for n in prisms.size():
		var cell: Rect2i = prisms[n]["cell"]
		if cell.position.y == 0 and absi(cell.position.x - 1) <= int(t.half_len_lots):
			assert_false(gone.has(n), "frontage building %s stands" % str(cell.position))
	for n: int in run.hidden:
		var c: Vector2i = (prisms[n]["cell"] as Rect2i).position
		assert_true(run.cells.has(c) or run.near.has(c), "only staged or near lots melt (%s)" % str(c))
	# the same rows as the round-3 per-camera staging where both exist (one road shader format)
	var cam := t.street_cam_at(_cfg, 0.0)
	var per := CityZoomStage.cells(_cfg, CityIsoCamera.world_to_lot(_cfg, cam.eye()), CityZoomStage.look_of(cam), cam.eye_distance() / _cfg.lot_bu)
	for c: Vector2i in per:
		if run.cells.has(c):
			assert_eq(run.cells[c], per[c], "lot data of %s" % str(c))


func test_hosts_are_never_melted() -> void:
	var city := _core(-40, 40, -24, 16)
	var prisms: Array = city[0]
	var t := _target(8, Vector2i(0, 1))
	var base := CityZoomRun.build(_cfg, t, prisms, _flat)
	assert_gt(base.hidden.size(), 0)
	var host_n: int = base.hidden[0]
	var run := CityZoomRun.build(_cfg, t, prisms, _flat, {int(prisms[host_n]["key"]): true})
	assert_false(run.hidden.has(host_n), "a host stays")
	assert_eq(run.hidden.size(), base.hidden.size() - 1)


# --- the frontage row has no gap -------------------------------------------------------------------

func test_the_frontage_row_has_no_gap_and_the_infill_continues_the_wall() -> void:
	var city := _core(-40, 40, -24, 16)
	var prisms: Array = city[0]
	var road: Dictionary = city[2]
	for layers: int in [8, 10]:
		var t := _target(layers, Vector2i(0, 1))
		var run := CityZoomRun.build(_cfg, t, prisms, _flat)
		var gone := _hidden_set(run)
		var covered := {}
		for n in prisms.size():
			if not gone.has(n):
				var cell: Rect2i = prisms[n]["cell"]
				covered[cell.position] = float(prisms[n]["h"])
		var crossings := 0
		for j: int in CityZoomRun.offsets(_cfg, t):
			var c := CityZoomFrame.cell_at(t.frontage_lot(), t.look, 0.5, float(j))
			if road.has(c):
				crossings += 1
			assert_true(covered.has(c) or run.fill.has(c), "%d layers: frontage lot %s is wall" % [layers, str(c)])
		assert_gt(crossings, 2, "%d layers: the core run crosses cross streets" % layers)
		assert_eq(run.fill.size(), crossings, "one infill per cross-street lot")
		assert_eq(run.infill.size(), run.fill.size())
		for i in run.fill.size():
			var c: Vector2i = run.fill[i]
			var pr: Dictionary = run.infill[i]
			assert_true(road.has(c), "infill only on a gap")
			assert_eq(pr["cell"], Rect2i(c, Vector2i.ONE))
			assert_true(bool(pr["infill"]))
			assert_eq(float(pr["taper"]), 0.0, "a flat-roofed street wall")
			var want := CityZoomRun.fill_height(_cfg, float(covered.get(c + Vector2i(-1, 0), INF)), float(covered.get(c + Vector2i(1, 0), INF)))
			assert_almost_eq(float(pr["h"]), want, 0.001, "the mean of the neighbours either side")
			var lo := CityIsoCamera.lot_to_world(_cfg, Vector2(c))
			for p: Vector2 in pr["poly"]:
				assert_true(p.x >= lo.x - 0.001 and p.x <= lo.x + _cfg.lot_bu + 0.001 and p.y >= lo.z - 0.001 and p.y <= lo.z + _cfg.lot_bu + 0.001, "inside its lot")
			assert_almost_eq((pr["poly"] as PackedVector2Array)[0].y - lo.z, 0.4, 0.001, "the template's setback keeps the wall line")
	assert_eq(CityZoomRun.fill_height(_cfg, INF, INF), _cfg.zr_frame_h_bu, "no neighbour: the mid-rise target")
	assert_eq(CityZoomRun.fill_height(_cfg, 1.0, INF), _cfg.zr_podium_bu, "never under the podium")


func test_infill_buildings_are_plain_families() -> void:
	var city := _core(-40, 40, -24, 16)
	var run := CityZoomRun.build(_cfg, _target(10, Vector2i(0, 1)), city[0], _flat)
	var fams := CityZoomInfill.families(_cfg, run.infill)
	var total := 0
	for fk: int in fams:
		assert_eq(fk / 16, 4, "four-sided plain prisms")
		total += (fams[fk] as PackedInt32Array).size()
	assert_eq(total, run.infill.size())


# --- determinism -----------------------------------------------------------------------------------

func test_staging_is_deterministic() -> void:
	var city := _core(-40, 40, -24, 16)
	var t := _target(10, Vector2i(0, -1))
	var a := CityZoomRun.build(_cfg, t, city[0], _flat)
	var b := CityZoomRun.build(_cfg, _target(10, Vector2i(0, -1)), city[0], _flat)
	assert_eq(a.hidden, b.hidden)
	assert_eq(a.fill, b.fill)
	assert_eq(a.cells, b.cells)
	assert_eq(a.near, b.near)
	assert_eq(a.infill, b.infill, "same infill buildings, same order")
	for i in range(1, a.hidden.size()):
		assert_gt(a.hidden[i], a.hidden[i - 1], "hidden prisms ascending")
	# the fill lots follow the offsets along the heading
	var h := Vector2(t.heading())
	for i in range(1, a.fill.size()):
		assert_gt((Vector2(a.fill[i]) - Vector2(a.fill[i - 1])).dot(h), 0.0, "fill in offset order")
	var m1 := CityZoomRun.staged_maps(_cfg, t, city[1], city[2])
	var m2 := CityZoomRun.staged_maps(_cfg, t, city[1], city[2])
	assert_eq(m1, m2)


# --- the picker accepts a staged run ----------------------------------------------------------------

func test_the_picker_takes_a_staged_run_when_no_strict_one_exists() -> void:
	var city := _core(-40, 40, -30, 20)
	var occ: Dictionary = city[1]
	var road: Dictionary = city[2]
	for layers: int in [8, 10]:
		var p := CityZoomSegment.pick(_cfg, occ, road, Vector2i(0, 0), layers, _flat, 6)
		var t: CityZoomTarget = p["target"]
		assert_not_null(t, "%d layers: a staged run" % layers)
		assert_false(bool(p["strict"]), "no strict run in the core")
		assert_true(bool(p["staged"]), "%d layers: staged pick" % layers)
		assert_true(String(p["reason"]).contains("staged"))
		var cs: Dictionary = (p["check"] as Dictionary)["staged"]
		assert_true(bool(cs["ok"]))
		assert_eq(int(cs["gated_poses"]), 0)
		assert_gt(int(cs["fill"]), 0, "the staging fills cross streets")
		assert_gt(int(cs["melt"]), 0, "and melts the near block")
		assert_false(bool(CityZoomSegment.check(_cfg, occ, road, t, _flat)["ok"]), "the raw run is not strict")
		var again := CityZoomSegment.pick(_cfg, occ, road, Vector2i(0, 0), layers, _flat, 6)
		assert_eq((again["target"] as CityZoomTarget).centre, t.centre, "deterministic")
		assert_eq((again["target"] as CityZoomTarget).look, t.look)
		assert_eq(float(again["score"]), float(p["score"]))
		assert_eq(CityZoomSegment.pick_or_default(_cfg, occ, road, Vector2i(0, 0), layers, _flat, 6).centre, t.centre, "pick_or_default returns it")
	var off := _cfg.duplicate() as CityConfig  # a copy: the loaded config stays read-only
	off.zr_run_on = false
	var r := CityZoomSegment.pick(off, occ, road, Vector2i(0, 0), 8, _flat, 6)
	assert_false(bool(r["staged"]), "switch off: the relaxed fallback as before")
	assert_true(String(r["reason"]).contains("relaxed"))


func test_a_slope_still_rejects_a_staged_run() -> void:
	var city := _core(-40, 40, -24, 16)
	var t := _target(8, Vector2i(0, 1))
	assert_true(bool(CityZoomSegment.check_staged(_cfg, city[1], city[2], t, _flat)["ok"]), "flat: staged ok")
	var hill := func(l: Vector2) -> float: return maxf(l.x - 2.0, 0.0) * 3.0
	assert_false(bool(CityZoomSegment.check_staged(_cfg, city[1], city[2], t, hill)["ok"]), "a hill along the run gates it")
	assert_false(bool(CityZoomSegment.check_staged(_cfg, city[1], {}, t, _flat)["eligible"]), "no road row: not eligible")


# --- off the Street band and with the switches off ----------------------------------------------------

func test_the_run_never_applies_off_the_street_band() -> void:
	assert_false(CityConfig.new().zoom_rules_on, "the zoom rules are off by default")
	var city := _core(-40, 40, -24, 16)
	var t := _target(8, Vector2i(0, 1))
	var run := CityZoomRun.build(_cfg, t, city[0], _flat)
	var street := t.street_cam_at(_cfg, 0.0)
	assert_not_null(CityZoomRun.on_cam(_cfg, run, street), "the street camera on the run")
	var plan := CityIsoCamera.new()
	plan.ortho = 394.6
	plan.target = t.centre_world(_cfg)
	assert_null(CityZoomRun.on_cam(_cfg, run, plan), "the City band plan frame never")
	var far := street.copy()
	far.ortho = 394.6
	assert_null(CityZoomRun.on_cam(_cfg, run, far), "a perspective camera at the City scale never")
	assert_null(CityZoomRun.on_cam(_cfg, null, street), "no run, nothing")
	var turned := t.street_cam_at(_cfg, 0.0)
	turned.yaw_deg += 90.0
	assert_null(CityZoomRun.on_cam(_cfg, run, turned), "a camera looking along the street is not on the run")
	var off_run := CityZoomTarget.for_layers(_cfg, 8, t.centre + Vector2(40.0, 0.0), t.look).street_cam_at(_cfg, 0.0)
	assert_null(CityZoomRun.on_cam(_cfg, run, off_run), "a street camera elsewhere is not on the run")
	var stage_off := _cfg.duplicate() as CityConfig
	stage_off.zr_stage_on = false
	assert_null(CityZoomRun.on_cam(stage_off, run, street), "the staging switch off")
	var v := CityView3D.new()
	add_child_autofree(v)
	assert_null(v.zoom_street, "a new view has no zoom node, so no run")


# --- landmarks never melt ---------------------------------------------------------------------------

func test_solid_landmark_lots_never_melt_and_block_the_pick() -> void:
	var city := _core(-40, 40, -30, 20)
	var occ: Dictionary = city[1]
	var road: Dictionary = city[2]
	var t := _target(8, Vector2i(0, 1))
	var solid := {}
	# a landmark on the near block, right where the camera line runs
	for y in range(-8, -5):
		for x in range(-1, 3):
			solid[Vector2i(x, y)] = true
	var m := CityZoomRun.staged_maps(_cfg, t, occ, road, solid)
	for c: Vector2i in solid:
		assert_true((m[0] as Dictionary).has(c), "solid lot %s stays occupied" % str(c))
	assert_true(bool(CityZoomSegment.check_staged(_cfg, occ, road, t, _flat)["ok"]), "without the landmark the run stages")
	assert_false(bool(CityZoomSegment.check_staged(_cfg, occ, road, t, _flat, false, -INF, solid)["ok"]), "a landmark in front of the camera gates it")
	var p := CityZoomSegment.pick(_cfg, occ, road, Vector2i(0, 0), 8, _flat, 6, solid)
	var pt: CityZoomTarget = p["target"]
	assert_not_null(pt)
	var run := CityZoomRun.build(_cfg, pt, city[0], _flat, {}, solid)
	for c: Vector2i in solid:
		assert_false(run.near.has(c) and bool(p["staged"]), "the staged pick's near side holds no landmark lot (%s)" % str(c))
	# a landmark lot in the frontage row is wall, not a gap
	var front_solid := {CityZoomFrame.cell_at(t.frontage_lot(), t.look, 0.5, 2.0): true}
	var gap := CityZoomFrame.cell_at(t.frontage_lot(), t.look, 0.5, 2.0)
	var r2 := CityZoomRun.build(_cfg, t, city[0], _flat, {}, front_solid)
	assert_false(r2.fill.has(gap), "no infill on a landmark lot")
