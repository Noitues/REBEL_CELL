extends GutTest
## PZ1 (designer playtest 2026-11-28: "a continuous zoom from city wide to the city street ... on the actual buildings"): the
## jack's dive starts on the map's own live camera and the dive back lands on it; the path between them has no jump; the map's
## picture lies over the first / last stretch only; the city pose path (no map camera) is unchanged.

const VS := Vector2(1920, 1080)
const STEPS := 2000
## The most a projected point may move between two of STEPS samples of the path (px at 1080p): a cut moves it hundreds.
const MAX_STEP_PX := 12.0

var _cfg: CityConfig = null


func before_all() -> void:
	_cfg = CityView3D.CONFIG


## A street pose as CityZoomTo.street_pose_for_lot makes it: level, perspective, shifted horizon, near the ground.
func _fin() -> CityIsoCamera:
	var c := CityZoomRules.street_cam(_cfg, CityIsoCamera.lot_to_world(_cfg, Vector2(40.0, 36.0), 0.0), Vector2(0, -1), VS)
	c.pitch_deg = 0.0
	c.shift_y = _cfg.zr_to_horizon - 0.5
	return c


## The map's grid camera, off the lot (as the map frames the whole site network).
func _map() -> CityIsoCamera:
	var m := CityIsoCamera.for_view(_cfg, "grid", VS)
	m.target = CityIsoCamera.lot_to_world(_cfg, Vector2(30.0, 44.0), 0.0)
	return m


func _same(a: CityIsoCamera, b: CityIsoCamera, tag: String) -> void:
	assert_almost_eq(a.target.distance_to(b.target), 0.0, 0.01, tag + ": target")
	assert_almost_eq(a.ortho, b.ortho, 0.01, tag + ": frame width")
	assert_almost_eq(wrapf(a.yaw_deg - b.yaw_deg, -180.0, 180.0), 0.0, 0.01, tag + ": heading")
	assert_almost_eq(a.pitch_deg, b.pitch_deg, 0.01, tag + ": pitch")
	assert_almost_eq(a.fov_deg, b.fov_deg, 0.01, tag + ": lens")


func test_the_dive_starts_on_the_maps_camera() -> void:
	var fin := _fin()
	var map := _map()
	var s := CityZoomTo.start_pose(_cfg, fin, map)
	assert_true(s.perspective(), "a perspective lens (the street end is one)")
	assert_almost_eq(s.fov_deg, _cfg.zr_pz_fov0_deg, 0.0001, "the narrow first lens")
	assert_eq(s.target, map.target, "the map's centre")
	assert_eq(s.ortho, map.ortho, "the map's frame width")
	assert_eq(s.yaw_deg, map.yaw_deg)
	assert_eq(s.pitch_deg, map.pitch_deg)
	_same(CityZoomTo.cam_at(_cfg, s, fin, 0.0), s, "w 0 is the map's camera")
	_same(CityZoomTo.cam_at(_cfg, s, fin, 1.0), fin, "w 1 is the street pose")
	_same(CityZoomTo.start_pose(_cfg, fin, null), CityZoomTo.city_pose(_cfg, fin), "no map camera: the lot's city pose")


func test_the_narrow_lens_frames_as_the_map_does() -> void:
	var map := _map()
	var s := CityZoomTo.from_map(_cfg, map, _fin())
	# a point on the ground anywhere in the frame and one a tall tower up project within a pixel or two of the map's own picture
	for p: Vector3 in [map.target, map.target + Vector3(300.0, 0.0, -200.0), map.target + Vector3(-250.0, 160.0, 120.0)]:
		var d: float = map.project(p).distance_to(s.project(p))
		assert_lt(d, 3.0, "point %s: %.2f px from the map's picture" % [p, d])


func test_the_path_from_the_map_has_no_jump_and_keeps_the_lot_in_frame() -> void:
	var fin := _fin()
	var s := CityZoomTo.start_pose(_cfg, fin, _map())
	var lot := CityZoomTo.city_pose(_cfg, fin).target
	var probes: Array[Vector3] = [lot, lot + Vector3(20.0, 0.0, 0.0), lot + Vector3(0.0, 40.0, 0.0), fin.target]
	var prev: Array[Vector2] = []
	var worst: float = 0.0
	for i in STEPS + 1:
		var w: float = float(i) / float(STEPS)
		var c := CityZoomTo.cam_at(_cfg, s, fin, w)
		var now: Array[Vector2] = []
		for p: Vector3 in probes:
			now.append(c.project(p))
		if w < _cfg.zr_to_push_share:
			var lp: Vector2 = now[0]
			assert_true(Rect2(Vector2.ZERO, VS).has_point(lp), "w %.3f: the lot stays in frame (%s)" % [w, lp])
		if not prev.is_empty():
			for k in now.size():
				if now[k].is_finite() and prev[k].is_finite():
					worst = maxf(worst, now[k].distance_to(prev[k]))
		prev = now
	assert_lt(worst, MAX_STEP_PX, "the largest move between two samples: %.2f px" % worst)


func test_the_city_pose_path_is_the_plain_push() -> void:
	var fin := _fin()
	var s := CityZoomTo.city_pose(_cfg, fin)
	for w: float in [0.05, 0.2, 0.35]:
		var c := CityZoomTo.cam_at(_cfg, s, fin, w)
		assert_almost_eq(c.target.distance_to(s.target), 0.0, 0.001, "w %.2f: the push stays on the lot" % w)
		assert_almost_eq(c.yaw_deg, s.yaw_deg, 0.001)
		assert_almost_eq(c.pitch_deg, s.pitch_deg, 0.001)
		assert_almost_eq(c.fov_deg, s.fov_deg, 0.001)
		assert_lt(c.ortho, s.ortho, "it narrows")


func test_the_maps_picture_and_the_corridor_melt_take_turns() -> void:
	var fa: Vector2 = _cfg.zr_pz_in_fade
	assert_eq(CityZoomTo.map_alpha(0.0, fa), 1.0, "the map's picture on its own camera")
	assert_eq(CityZoomTo.map_alpha(fa.x, fa), 1.0, "whole up to the window")
	assert_eq(CityZoomTo.map_alpha(fa.y, fa), 0.0, "gone by its end")
	assert_eq(CityZoomTo.dive_melt(_cfg, fa.y, true, fa), 0.0, "no building melts under the map's picture")
	assert_eq(CityZoomTo.dive_melt(_cfg, fa.y + _cfg.zr_pz_melt_share, true, fa), 1.0, "the corridor gone after the melt")
	assert_eq(CityZoomTo.dive_melt(_cfg, 0.0, false, fa), 1.0, "from the city pose: PCN1's whole-dive hide")


func test_the_dive_back_lands_on_the_maps_camera() -> void:
	var fin := _fin()
	var map := _map()
	var land := CityZoomMotion.static_cam(_cfg, CityZoomMotion.Mode.CITY, fin, fin.target, map)
	_same(land, CityZoomTo.from_map(_cfg, map, fin), "the CITY framing is the map's camera")
	var x: PackedFloat32Array = CityZoomMotion.exit_beats(_cfg)
	var dive_from: float = x[0] + x[1] + x[2]
	var end := CityZoomMotion.cam_at(_cfg, CityZoomMotion.K_EXIT, dive_from + maxf(x[3], 0.001) * 2.0, fin, fin, fin.target, map)
	_same(end, CityZoomMotion.static_cam(_cfg, CityZoomMotion.Mode.AWAY, fin, fin.target, map), "the dive back ends on AWAY")
	_same(CityZoomTo.cam_at(_cfg, land, fin, 1.0 - _cfg.zr_mo_exit_rise_k),
		CityZoomMotion.static_cam(_cfg, CityZoomMotion.Mode.AWAY, fin, fin.target, map), "AWAY is the path's end from the street")
	if x[3] > 0.0:
		var mid := CityZoomMotion.cam_at(_cfg, CityZoomMotion.K_EXIT, dive_from + x[3] * 0.5, fin, fin, fin.target, map)
		_same(mid, CityZoomTo.cam_at(_cfg, land, fin, 1.0 - 0.5 * _cfg.zr_mo_exit_rise_k), "the jack-in's own path backwards")


## The landing hands the dive's corridor set over to the landed street's set: 0 before the window, 1 at its end, no step.
func test_the_landing_hand_over_has_no_step() -> void:
	assert_eq(CityZoomTo.land_blend(_cfg, 0.0), 0.0)
	assert_eq(CityZoomTo.land_blend(_cfg, 1.0), 1.0)
	var prev := 0.0
	var worst := 0.0
	for i in STEPS + 1:
		var l := CityZoomTo.land_blend(_cfg, float(i) / STEPS)
		assert_true(l >= prev - 0.000001, "land_blend goes back at %d" % i)
		worst = maxf(worst, l - prev)
		prev = l
	assert_lt(worst, 0.01, "land_blend steps")


## Each building's melt moves smoothly from the corridor set to the landed set: the two ends equal the two sets alone.
func test_the_blend_ends_are_the_two_sets() -> void:
	var hide: int = CityZoomOcclude.Treat.HIDE
	var flat: int = CityZoomOcclude.Treat.FLATTEN
	var a := {1: {"treat": hide}, 2: {"treat": hide}, 4: {"treat": flat}}
	var b := {2: {"treat": hide}, 3: {"treat": hide}, 4: {"treat": hide}}
	for l: float in [0.0, 1.0]:
		var cl := {}
		var amt := {}
		CityZoomStreet.blend_melts(a, 1.0, b, 1.0, l, cl, amt)
		var want: Dictionary = a if l == 0.0 else b
		for n: int in [1, 2, 3, 4]:
			assert_almost_eq(float(amt[n]), 1.0 if want.has(n) else 0.0, 0.0001, "prism %d at l=%.0f" % [n, l])
			if want.has(n):
				assert_eq(int(cl[n]["treat"]), int(want[n]["treat"]), "treat %d at l=%.0f" % [n, l])
	var last := {}
	var worst := 0.0
	for i in 101:
		var cl := {}
		var amt := {}
		CityZoomStreet.blend_melts(a, 1.0, b, 1.0, i / 100.0, cl, amt)
		for n: int in amt:
			if last.has(n):
				worst = maxf(worst, absf(float(amt[n]) - float(last[n])))
		last = amt
	assert_lt(worst, 0.021, "a building's melt jumps")


## PZ1c: a city of 60 x 60 lots of prisms (some 2 x 2), deterministic.
func _prisms() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in 3600:
		var lx: int = (k % 60) * 2
		var ly: int = (k / 60) * 2
		var size: int = 2 if k % 7 == 0 else 1
		var centre := Vector2((float(lx) + float(size) * 0.5) * _cfg.lot_bu, (float(ly) + float(size) * 0.5) * _cfg.lot_bu)
		var half: float = float(size) * _cfg.lot_bu * 0.45
		var poly := PackedVector2Array([centre + Vector2(-half, -half), centre + Vector2(half, -half), centre + Vector2(half, half),
			centre + Vector2(-half, half)])
		out.append({"poly": poly, "y0": 0.0, "h": 20.0 + float((k * 37) % 90), "taper": 1.0, "centre": centre,
			"cell": Rect2i(lx, ly, size, size), "key": 1000 + k})
	return out


func test_the_strip_offers_every_prism_near_the_segment() -> void:
	var prisms := _prisms()
	var grid := CityPrismGrid.build(_cfg, prisms)
	var a := Vector2(3.0, 100.0) * _cfg.lot_bu
	var b := Vector2(80.0, 20.0) * _cfg.lot_bu
	for r: float in [10.0, 60.0, 300.0]:
		var got := {}
		for n: int in grid.near_segment(a, b, r):
			got[n] = true
		for n in prisms.size():
			var c: Vector2 = prisms[n]["centre"]
			if c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b)) <= r:
				assert_true(got.has(n), "prism %d within %.0f of the segment is offered" % [n, r])
		assert_lt(got.size(), prisms.size(), "the strip is not the whole city")


func test_classify_from_a_far_eye_reads_the_strip_with_the_same_marks() -> void:
	var prisms := _prisms()
	var grid := CityPrismGrid.build(_cfg, prisms)
	var focus := Vector3(60.0 * _cfg.lot_bu, 0.0, 60.0 * _cfg.lot_bu)
	for setup: Array in [[Vector2(-1.0, -0.8), 0.0], [Vector2(0.3, 1.0), 4.0], [Vector2(1.0, 0.0), -3.0]]:
		var dir := (setup[0] as Vector2).normalized()
		var e2 := Vector2(focus.x, focus.z) - dir * 50.0 * _cfg.lot_bu
		var eye := Vector3(e2.x, 900.0, e2.y)
		var look := dir.rotated(deg_to_rad(float(setup[1])))  # the look a few degrees off the eye-to-focus line
		var full := CityZoomOcclude.classify(_cfg, prisms, eye, look, focus, {1000 + 1830: true}, 12.0)
		var fast := CityZoomOcclude.classify(_cfg, prisms, eye, look, focus, {1000 + 1830: true}, 12.0, grid)
		assert_false(full.is_empty(), "the far eye marks prisms")
		assert_eq(fast.keys(), full.keys(), "the same prisms in the same order")
		for n: int in full:
			assert_eq(int(fast[n]["treat"]), int(full[n]["treat"]), "prism %d treatment" % n)
			assert_eq(int(fast[n]["cls"]), int(full[n]["cls"]), "prism %d class" % n)
