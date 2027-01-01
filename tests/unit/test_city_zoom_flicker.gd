extends GutTest
## ART zoom rules round 7 (motion pass): the neon sign flicker is deterministic, mostly steady, never a strobe (photosensitivity), slower in the City band, and off when frozen / reduced motion.

var _cfg: CityConfig


func before_all() -> void:
	_cfg = load("res://content/config/city_config.tres") as CityConfig


func _dips(p: Dictionary, sid: int, glyph: int, seconds: float, hz: float, thr: float) -> Array[float]:
	## The times (s) at which sign `sid` falls below `thr` (a downward crossing), sampled at `hz`.
	var out: Array[float] = []
	var prev := 1.0
	var steps := int(seconds * hz)
	for i in steps:
		var t := float(i) / hz
		var g := CityZoomFlicker.gain(sid, glyph, t, p)
		if g < thr and prev >= thr:
			out.append(t)
		prev = g
	return out


func test_the_flicker_is_a_pure_function_of_id_letter_and_time() -> void:
	var p := CityZoomFlicker.params(_cfg, true)
	for sid in [0, 7, 311, 1023]:
		for t in [0.0, 1.3, 17.77, 123.4]:
			assert_eq(CityZoomFlicker.gain(sid, -1, t, p), CityZoomFlicker.gain(sid, -1, t, p), "same inputs, same light")
			assert_eq(CityZoomFlicker.gain(sid, 2, t, p), CityZoomFlicker.gain(sid, 2, t, p))
	assert_eq(CityZoomFlicker.sign_id(12345, 2, 1), CityZoomFlicker.sign_id(12345, 2, 1), "the id is a hash of the ids")
	assert_between(CityZoomFlicker.sign_id(999, 3, 4), 0, 1023)


func test_most_signs_are_steady_and_a_seeded_share_flicker() -> void:
	var p := CityZoomFlicker.params(_cfg, true)
	var movers := 0
	for sid in 400:
		var moved := false
		for i in 1200:  # 60 s at 20 Hz
			var g := CityZoomFlicker.gain(sid, -1, float(i) * 0.05, p)
			assert_between(g, 1.0 - _cfg.zr_flick_depth - 0.001, 1.0, "a dip never goes dark")
			if g < 1.0:
				moved = true
		if moved:
			movers += 1
	var share := float(movers) / 400.0
	assert_lt(share, _cfg.zr_flick_share + 0.03, "no more signs flicker than the share")
	assert_gt(share, 0.5 * _cfg.zr_flick_share, "but a visible handful do")


func test_no_sign_flashes_more_than_twice_a_second() -> void:
	assert_gte(_cfg.zr_flick_slot_s, 0.5, "slot never under half a second")
	assert_gte(_cfg.zr_flick_city_slot_s, _cfg.zr_flick_slot_s, "the City band is not faster")
	for street in [true, false]:
		var p := CityZoomFlicker.params(_cfg, street)
		var worst := 0
		for sid in 160:
			for glyph in [-1, 0, 3]:
				var d := _dips(p, sid, glyph, 14.0, 100.0, 1.0 - 0.3 * _cfg.zr_flick_depth)
				for i in d.size():
					var n := 1
					while i + n < d.size() and d[i + n] - d[i] < 1.0:
						n += 1
					worst = maxi(worst, n)
		assert_lt(worst, 3, "under 3 flashes in any second (street=%s, worst %d)" % [str(street), worst])


func test_the_city_band_is_slower_and_shallower() -> void:
	var s := CityZoomFlicker.params(_cfg, true)
	var c := CityZoomFlicker.params(_cfg, false)
	assert_gt(float(c[&"fl_slot"]), float(s[&"fl_slot"]))
	assert_gt(float(c[&"fl_dip_s"]), float(s[&"fl_dip_s"]), "the City dips are slower")
	assert_lt(float(c[&"fl_depth"]), float(s[&"fl_depth"]))
	assert_eq(float(c[&"fl_p_dead"]), 0.0, "no dead letters at city scale")


func test_a_dead_letter_drops_one_letter_and_leaves_the_frame_lit() -> void:
	var p := CityZoomFlicker.params(_cfg, true)
	var found := false
	for sid in 300:
		if found:
			break
		for i in 4000:
			var t := float(i) * 0.01
			if CityZoomFlicker.gain(sid, -1, t, p) < 1.0:
				continue
			for g in 6:
				if CityZoomFlicker.gain(sid, g, t, p) < 0.5:
					found = true
					break
			if found:
				break
	assert_true(found, "rarely, one letter goes dark while the frame stays lit")


func test_reduced_motion_frozen_and_effects_off_turn_it_off() -> void:
	assert_true(CityZoomFlicker.enabled(_cfg, false, false, false))
	assert_false(CityZoomFlicker.enabled(_cfg, true, false, false), "a frozen capture has no flicker (bit-exact frames)")
	assert_false(CityZoomFlicker.enabled(_cfg, false, true, false), "reduce effects")
	assert_true(_cfg.zr_flick_reduce_off, "default: reduce motion turns it off")
	assert_false(CityZoomFlicker.enabled(_cfg, false, false, true), "reduce motion")
	var c2 := _cfg.duplicate() as CityConfig
	c2.zr_flick_reduce_off = false
	assert_true(CityZoomFlicker.enabled(c2, false, false, true), "the config flag can keep it under reduce motion")
	c2.zr_flick_on = false
	assert_false(CityZoomFlicker.enabled(c2, false, false, false), "the master switch")


func test_sign_quads_carry_their_id_and_plain_quads_do_not() -> void:
	var col := Color(1, 0.4, 0.8, 1)
	var pts: Array[Vector3] = [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0)]
	var plain := {"pts": pts, "cols": [col, col, col, col], "phase": 0.3, "mode": 1}
	var sign_q := {"pts": pts, "cols": [col, col, col, col], "phase": 0.3, "mode": 1, "sid": 5}
	var m0 := CityNeonKit.mesh([plain] as Array[Dictionary])
	var m1 := CityNeonKit.mesh([sign_q] as Array[Dictionary])
	var u0: PackedVector2Array = m0.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var u1: PackedVector2Array = m1.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	assert_eq(u0[0].y, 1.0, "an unflagged quad keeps UV2.y = mode exactly (frozen frames unchanged)")
	assert_eq(u1[0].y, 1.0 + 8.0 * 6.0, "mode + 8 * (sid + 1)")
	var zq := {"pts": pts, "cols": [col, col, col, col], "mode": 0, "cls": 1, "own": 0, "fl": CityZoomFlicker.code(9, 2)}
	var zp := {"pts": pts, "cols": [col, col, col, col], "mode": 0, "cls": 1, "own": 0}
	var z1: PackedVector2Array = CityZoomPlan.mesh([zq] as Array[Dictionary], false).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var z0: PackedVector2Array = CityZoomPlan.mesh([zp] as Array[Dictionary], false).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	assert_eq(z0[0].y, 0.0, "not a sign")
	assert_eq(z1[0].y, float(1 + 9 + 1024 * 3), "1 + sid + 1024 * (letter + 1)")
