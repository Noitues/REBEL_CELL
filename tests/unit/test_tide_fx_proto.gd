extends GutTest
## P3 prototype (tier fast): the new TideFx functions of the daemon travel and the HOME hit, which are pure functions of the frame and tide_look.tres. Corner slow-down,
## travel clock, the flash (a short step then an afterglow that holds under the peak, so the head stays legible), reduce motion (one capped step, no shake, no flying
## ticks), the shake, the six thrown ticks, the ribbon strip and the head textures.

func _lk() -> TideLookData:
	return TideFx.look()


func test_shipped_look_validates_with_the_proto_keys() -> void:
	assert_eq(_lk().validate().size(), 0, str(_lk().validate()))
	assert_eq(_lk().fps, 30)
	assert_eq(_lk().home_shake_px, 3.0)
	assert_eq(_lk().home_ticks_thrown, 6)
	assert_eq(_lk().home_ring_ticks, 50)
	assert_between(_lk().shield_peak_hold_f, 6, 8, "the peak holds 6-8 frames")
	assert_eq(_lk().home_hold_f, 8)
	assert_eq(_lk().home_flash_f, 2)


func test_invalid_proto_keys_are_reported() -> void:
	var bad := TideLookData.new()
	bad.home_ticks_thrown = bad.home_ring_ticks + 1
	bad.fps = 0
	assert_gt(bad.validate().size(), 0)


func test_corner_factor_slows_a_turn_and_keeps_a_floor() -> void:
	assert_eq(TideFx.corner_factor(0.0), 1.0)
	assert_almost_eq(TideFx.corner_factor(_lk().daemon_corner_ref_deg), 1.0 - _lk().daemon_corner_slow, 0.0001)
	assert_almost_eq(TideFx.corner_factor(180.0), 1.0 - _lk().daemon_corner_slow * _lk().daemon_corner_cap, 0.0001)
	assert_lt(TideFx.corner_factor(90.0), TideFx.corner_factor(30.0))


func test_travel_is_slower_through_corners_and_the_clock_inverts() -> void:
	var straight := PackedVector3Array([Vector3.ZERO, Vector3(100.0, 0.0, 0.0), Vector3(200.0, 0.0, 0.0)])
	var bent := PackedVector3Array([Vector3.ZERO, Vector3(100.0, 0.0, 0.0), Vector3(100.0, 0.0, 100.0)])
	var ts := TideFx.travel_times(straight)
	var tb := TideFx.travel_times(bent)
	assert_almost_eq(ts[2], 200.0 / _lk().daemon_cruise_bu_f, 0.001)
	assert_gt(tb[2], ts[2], "the turn costs time")
	assert_almost_eq(TideFx.travel_dist(bent, tb, tb[1]), 100.0, 0.01)
	assert_almost_eq(TideFx.travel_dist(bent, tb, tb[2] + 50.0), 200.0, 0.01, "clamped to the whole path")
	assert_eq(TideFx.travel_dist(bent, tb, -3.0), 0.0)
	assert_almost_eq(TideFx.path_len(bent), 200.0, 0.001)
	var pt := TideFx.point_on(bent, 150.0)
	assert_almost_eq((pt["p"] as Vector3).z, 50.0, 0.001)
	assert_almost_eq((pt["dir"] as Vector3).z, 1.0, 0.001)


func test_flash_is_a_short_step_then_a_quiet_afterglow() -> void:
	var lk := _lk()
	var peak := 0.9
	assert_eq(TideFx.flash_alpha(0.0, lk.home_flash_f, lk.home_hold_f, lk.home_decay_f, peak, false), peak)
	assert_eq(TideFx.flash_alpha(float(lk.home_flash_f - 1), lk.home_flash_f, lk.home_hold_f, lk.home_decay_f, peak, false), peak)
	var hold := TideFx.flash_alpha(float(lk.home_flash_f + 1), lk.home_flash_f, lk.home_hold_f, lk.home_decay_f, peak, false)
	assert_lt(hold, peak * 0.3, "no white-out through the hold: the head stays legible")
	assert_gt(hold, 0.0)
	var end := float(lk.home_flash_f + lk.home_hold_f + lk.home_decay_f)
	assert_eq(TideFx.flash_alpha(end, lk.home_flash_f, lk.home_hold_f, lk.home_decay_f, peak, false), 0.0)
	assert_eq(TideFx.flash_alpha(-1.0, lk.home_flash_f, lk.home_hold_f, lk.home_decay_f, peak, false), 0.0)


func test_reduce_flash_is_one_capped_step() -> void:
	var lk := _lk()
	for f in [0.0, 1.0, float(lk.reduce_flash_f) - 0.5]:
		assert_almost_eq(TideFx.flash_alpha(f, lk.shield_flash_f, lk.shield_peak_hold_f, lk.shield_decay_f, 1.0, true), lk.reduce_flash_cap_alpha, 0.0001)
	assert_eq(TideFx.flash_alpha(float(lk.reduce_flash_f), lk.shield_flash_f, lk.shield_peak_hold_f, lk.shield_decay_f, 1.0, true), 0.0)


func test_shake_is_three_px_for_four_frames_and_none_under_reduce() -> void:
	var lk := _lk()
	assert_eq(TideFx.shake_px(0.0, false), 3.0)
	assert_eq(TideFx.shake_px(float(lk.home_shake_f) - 0.1, false), 3.0)
	assert_eq(TideFx.shake_px(float(lk.home_shake_f), false), 0.0)
	assert_eq(TideFx.shake_px(-1.0, false), 0.0)
	assert_eq(TideFx.shake_px(0.0, true), 0.0)


func test_thrown_ticks_are_the_six_nearest_the_arrival() -> void:
	var a := TideFx.thrown_slots(PI)
	assert_eq(a.size(), _lk().home_ticks_thrown)
	assert_eq(a, TideFx.thrown_slots(PI), "deterministic")
	var last := -1
	for s in a:
		assert_gt(s, last, "sorted, no repeats")
		last = s
	# Slot i sits at TAU * i / n - PI/2: slot 3n/4 points left (PI), slot n/4 points right (0). Each is among the six.
	assert_true(a.has(3 * _lk().home_ring_ticks / 4))
	var b := TideFx.thrown_slots(0.0)
	assert_true(b.has(_lk().home_ring_ticks / 4))
	assert_ne(a, b)


func test_frames_and_seconds_round_trip() -> void:
	assert_almost_eq(TideFx.secs_frames(TideFx.frames_secs(12.0)), 12.0, 0.0001)
	assert_almost_eq(TideFx.frames_secs(30.0), 1.0, 0.0001)


func _corner_path() -> PackedVector3Array:
	return PackedVector3Array([Vector3.ZERO, Vector3(60.0, 0.0, 0.0), Vector3(60.0, 0.0, 40.0), Vector3(100.0, 0.0, 40.0)])


func test_fillet_rounds_every_corner_and_clamps_to_half_the_short_segment() -> void:
	var f := TideRibbon.fillet(_corner_path(), 8.0, -1)
	# The first corner (60, 0): tangent length = radius (a right angle), the arc stays within `r` of its centre (52, 8).
	var found := false
	for q in f:
		if absf(q.x - 52.0) < 0.001 and absf(q.z) < 0.001:
			found = true
		if q.x > 52.0 and q.x < 60.0 and q.z < 8.0:
			assert_almost_eq(Vector2(q.x - 52.0, q.z - 8.0).length(), 8.0, 0.001, "on the arc")
	assert_true(found, "the arc starts one radius before the corner")
	# A short middle segment (4 BU) clamps the radius to half of it.
	var tight := TideRibbon.fillet(PackedVector3Array([Vector3.ZERO, Vector3(50.0, 0.0, 0.0), Vector3(50.0, 0.0, 4.0), Vector3(100.0, 0.0, 4.0)]), 20.0, 2)
	for q in tight:
		assert_true(q.z >= -0.001 and q.z <= 4.001 and q.x >= -0.001, "the clamped arcs never leave the corner box")
	assert_eq(TideRibbon.fillet(PackedVector3Array([Vector3.ZERO, Vector3(10.0, 0.0, 0.0)]), 8.0, -1).size(), 2)


func test_the_resampled_route_has_no_kinks_and_no_spikes() -> void:
	var r := TideRibbon.resample(TideRibbon.fillet(_corner_path(), 8.0, -1), TideRibbon.STEP_BU)
	var p: PackedVector3Array = r["pts"]
	assert_gt(p.size(), 100)
	var worst := 0.0
	for i in range(1, p.size() - 1):
		var a := Vector2(p[i].x - p[i - 1].x, p[i].z - p[i - 1].z)
		var b := Vector2(p[i + 1].x - p[i].x, p[i + 1].z - p[i].z)
		worst = maxf(worst, absf(a.angle_to(b)))
	assert_lt(worst, 0.12, "a turn per half-BU step is a smooth arc, never a mitre")


func test_braid_mesh_is_three_continuous_strips_with_one_phase() -> void:
	var lk := TideFx.look()
	var mesh := TideRibbon.braid_mesh(_corner_path(), lk)
	assert_eq(mesh.get_surface_count(), 3, "halo, strand A, strand B")
	for k in 3:
		var arr := mesh.surface_get_arrays(k)
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		assert_eq(uvs.size() % 2, 0, "a shared vertex pair per sample")
		assert_eq((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), (uvs.size() / 2 - 1) * 6)
		for i in range(2, uvs.size(), 2):
			assert_gte(uvs[i].x, uvs[i - 2].x - 0.0001, "the route distance never runs back")
			if k > 0:
				assert_lt(absf(cols[i].r - cols[i - 2].r), 0.17, "the phase never resets: sin is continuous through the corners")
				assert_lt(verts[i].distance_to(verts[i - 2]), 1.5, "no jumps in the strand")
	var arr1 := mesh.surface_get_arrays(1)
	assert_almost_eq((arr1[Mesh.ARRAY_COLOR] as PackedColorArray)[0].g, 1.0, 0.01, "strands carry kind 1")
	assert_almost_eq((mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray)[0].g, 0.0, 0.01, "the halo carries kind 0")


func test_beads_sit_at_every_half_twist() -> void:
	var lk := TideFx.look()
	var total := 120.0
	var crossings := 0
	var prev := TideRibbon.strand_offset(8.0, total, lk.ribbon_helix_amp_bu, lk.ribbon_helix_period_bu, 0.0)
	var s := 8.5
	while s < total - 8.0:
		var cur := TideRibbon.strand_offset(s, total, lk.ribbon_helix_amp_bu, lk.ribbon_helix_period_bu, 0.0)
		if prev * cur < 0.0:
			crossings += 1
		prev = cur
		s += 0.5
	assert_almost_eq(float(crossings), (total - 16.0) / (lk.ribbon_helix_period_bu * 0.5), 1.5)
	assert_almost_eq(TideRibbon.strand_offset(30.0, total, 1.0, 10.0, 0.0), -TideRibbon.strand_offset(30.0, total, 1.0, 10.0, PI), 0.0001, "the two strands mirror")
	assert_eq(TideRibbon.braid_mesh(PackedVector3Array([Vector3.ZERO]), lk).get_surface_count(), 0)


func test_the_three_heads_load_as_textures() -> void:
	for t in ["D", "N", "E"]:
		assert_not_null(TideFx.head_texture(t), t)
	assert_null(TideFx.head_texture("Z"))
