extends GutTest
## City layout P1 (CITY_GEN_EVAL section 3, rules 5-12): street hierarchy and frontage merge, the height field and its steering,
## waterfront / river bands, sprawl in blocks, ramp ends, park slivers; on small data where a rule is local, on real seeds where it
## is not, always through CityLint. Seeds 1-3 stand for the sweep (test_city_lint_sweep.gd runs all 25).

const SEEDS: Array[int] = [1, 2, 3]
## BASE2a (2026-11-19): these lint checks pin the numbers of the P0 raster layout (its lot cells, one building per raster lot). The PG4 / PG5 procgen stack
## replaced that layout as the city's buildings (50 m plots on the street graph's parcels, the plate census as the target: test_city_plate_parity, test_city_scale_pg5,
## test_city_open_lots), so a P0 baseline no longer measures the city that is drawn. Pending, never deleted; the bodies stay for a revival at stack numbers.
const RETIRED := "retired by the PG4/PG5 stack (designer 2026-11-19 plate scale)"

var _cfg: CampaignConfigData


func before_all() -> void:
	_cfg = CityPlan.plan_config()


## True (and the test pending with the reason) while the P0 baseline checks stay retired.
func _retired(what: String) -> bool:
	pending("%s: %s" % [RETIRED, what])
	return true


func _lint(s: int) -> Dictionary:
	return CityLint.run(CityLintFeed.inputs(s, false))


func test_street_hierarchy_arterials_every_8_to_12_lots_with_a_local_grid_between() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lines := CityA2Builder._axis_lines(_cfg, rng, -80, 85)
	var keys: Array = lines.keys()
	keys.sort_custom(func(a: int, b: int) -> bool: return a < b)
	var arterials: Array[int] = []
	for k: int in keys:
		if lines[k] == 2:
			arterials.append(k)
	assert_gt(arterials.size(), 10, "arterials span the city")
	for i in arterials.size() - 1:
		var gap := arterials[i + 1] - arterials[i]
		assert_between(gap, _cfg.city_a2_arterial_lots.x, _cfg.city_a2_arterial_lots.y, "arterial gap %d" % gap)
	var locals := 0
	for k: int in keys:
		locals += 1 if lines[k] == 1 else 0
	assert_gt(locals, arterials.size(), "local streets split the arterial cells (%d locals, %d arterials)" % [locals, arterials.size()])
	# Consecutive lines of either kind are at most the local period apart (4-6: blocks of 3-5 lots).
	for i in keys.size() - 1:
		assert_lte(int(keys[i + 1]) - int(keys[i]), _cfg.city_a2_local_period.y, "no street period over the local period's top")
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 5
	assert_eq(CityA2Builder._axis_lines(_cfg, rng2, -80, 85), lines, "same stream, same grid")


func test_frontage_merge_brings_no_frontage_far_under_the_baseline() -> void:
	if _retired("the no-frontage count against the P0 layout's 1,000"):
		return
	for s in SEEDS:
		var r: Dictionary = _lint(s)[&"no_frontage"]
		assert_lt(r["count"], 400, "seed %d: %d buildings without a street beside them (the P0 layout had about 1,000)" % [s, r["count"]])


func test_value_noise_is_smooth_and_seeded() -> void:
	var worst := 0.0
	for x in range(-20, 20):
		worst = maxf(worst, absf(CityA2Builder._vnoise(Vector2i(x, 3), 8, 11) - CityA2Builder._vnoise(Vector2i(x + 1, 3), 8, 11)))
	assert_lt(worst, 0.25, "neighbouring lots differ little (step %.2f)" % worst)
	assert_eq(CityA2Builder._vnoise(Vector2i(4, 4), 8, 11), CityA2Builder._vnoise(Vector2i(4, 4), 8, 11), "deterministic")
	assert_ne(CityA2Builder._vnoise(Vector2i(4, 4), 8, 11), CityA2Builder._vnoise(Vector2i(4, 4), 8, 12), "the seed salt moves it")


func test_height_cliffs_are_far_under_the_baseline() -> void:
	if _retired("the height-cliff count against the P0 layout's 44-69"):
		return
	for s in SEEDS:
		var r: Dictionary = _lint(s)[&"height_cliff"]
		assert_lt(r["count"], 25, "seed %d: %d height cliffs (the P0 layout had 44-69)" % [s, r["count"]])


func test_low_rise_share_lands_in_the_band() -> void:
	if _retired("the low-rise band tuned on the P0 raster roofs"):
		return
	for s in SEEDS:
		var r: Dictionary = _lint(s)[&"low_rise_share"]
		assert_true(r["ok"], "seed %d: share %.3f inside %s" % [s, r["info"]["share"], r["info"]["band"]])


func test_low_rise_analysis_on_a_small_grid() -> void:
	var rect := Rect2i(0, 0, 8, 1)
	var cells: Array = []
	var tops := [10.0, 10.0, 2.0, 10.0, 10.0, 10.0, 10.0, 10.0]
	for i in 8:
		cells.append({"cell": Rect2i(i, 0, 1, 1), "h": tops[i]})
	var core := PackedByteArray()
	core.resize(8)
	core.fill(1)
	var an := CityLowRise.analyse(rect, cells, core, 8, 0.5)
	assert_eq(an["low"], [2], "the 2-BU roof among 10-BU roofs is the one low break")
	var src := PackedByteArray([0, 0, 0, 1, 0, 0, 0, 0])
	var d := CityLowRise.dist_field(rect, src, 6)
	assert_eq(d[3], 0, "distance 0 on a source")
	assert_eq(d[5], 2, "two lots away")
	assert_eq(d[0], 3, "three lots away")


func test_waterfront_and_river_lots_are_park_or_low_rise() -> void:
	for s in SEEDS:
		var inp := CityLintFeed.inputs(s, false)
		var R: Rect2i = inp["rect"]
		var kind: PackedByteArray = inp["kind"]
		var water: PackedByteArray = inp["water"]
		var plan := CityPlan.for_seed(s)
		var bad := 0
		for k in kind.size():
			if kind[k] != CityA2Builder.K_GROUND and kind[k] != CityA2Builder.K_BUILDING:
				continue
			var l := Vector2i(R.position.x + k % R.size.x, R.position.y + k / R.size.x)
			for d in CityA2Builder.DIRS:
				var q := l + d
				if R.has_point(q) and water[(q.y - R.position.y) * R.size.x + (q.x - R.position.x)] != 0 and not CityA2Builder._site_ring(plan, l):
					bad += 1
		# A promenade / embankment park lot with a street on both sides is built on (park sliver rule), so a handful of river-side lots stand.
		assert_lt(bad, 12, "seed %d: %d building lots beside the sea or a river (all but a few are promenade / embankment park)" % [s, bad])
		var sea_tops: Array[float] = []
		var all_tops: Array[float] = []
		var cells: Array = inp["cells"]
		for c: Dictionary in cells:
			var f: Vector2i = (c["cell"] as Rect2i).end - Vector2i.ONE
			all_tops.append(c["h"])
			for dj in range(-2, 3):
				for di in range(-2, 3):
					var q := f + Vector2i(di, dj)
					if abs(di) + abs(dj) <= 2 and R.has_point(q) and water[(q.y - R.position.y) * R.size.x + (q.x - R.position.x)] == 1:
						sea_tops.append(c["h"])
						break
				if not sea_tops.is_empty() and sea_tops[sea_tops.size() - 1] == c["h"]:
					break
		all_tops.sort_custom(func(a: float, b: float) -> bool: return a < b)
		var sorted_sea := sea_tops.duplicate()
		sorted_sea.sort_custom(func(a: float, b: float) -> bool: return a < b)
		if sorted_sea.size() > 10:
			assert_lt(sorted_sea[sorted_sea.size() / 2], all_tops[all_tops.size() / 2], "seed %d: buildings within two lots of the sea are low-rise (median %.1f vs %.1f)" % [s, sorted_sea[sorted_sea.size() / 2], all_tops[all_tops.size() / 2]])


func test_sprawl_thins_in_whole_blocks() -> void:
	var t := CityA2Builder.terrain(_cfg, CityView3D.CONFIG.city_rect, NeonCity.BORDER_BLEND, CityView3D.CONFIG.lot_bu)
	var a := CityA2Builder._sprawl_jitter(t, _cfg, Vector2i(40, 40))
	assert_eq(CityA2Builder._sprawl_jitter(t, _cfg, Vector2i(41, 42)), a, "two lots of one 4 x 4 block share the draw")
	assert_eq(CityA2Builder._sprawl_jitter(t, _cfg, Vector2i(43, 43)), a, "(the last lot of the block too)")
	var differs := false
	for i in range(44, 80, 4):
		differs = differs or CityA2Builder._sprawl_jitter(t, _cfg, Vector2i(i, 40)) != a
	assert_true(differs, "other blocks draw their own")


func test_ramps_land_on_road_lots() -> void:
	for s in SEEDS:
		var r: Dictionary = _lint(s)[&"ramp_end_off_land"]
		assert_eq(r["count"], 0, "seed %d: every ramp end is on a road or open land (%s)" % [s, r["worst"].slice(0, 2)])


func test_park_slivers_between_two_streets_are_gone() -> void:
	if _retired("the park-sliver budget of 20 tuned on the P0 raster (35 then); PG6 dresses a few open lots as one-lot parks beside streets by design, seed 1 counts 20"):
		return
	for s in SEEDS:
		var r: Dictionary = _lint(s)[&"park_street_both_sides"]
		assert_lt(r["count"], 20, "seed %d: %d park lots with a street on both sides (the P0 layout had about 35)" % [s, r["count"]])


func test_the_dense_zone_has_no_bare_lots() -> void:
	for s in SEEDS:
		var r: Dictionary = _lint(s)[&"bare_in_dense"]
		assert_eq(r["count"], 0, "seed %d: dense-zone open land is park, not bare ground" % s)


func test_p1_layout_is_deterministic() -> void:
	var a := CityA2Builder._subdivide(CityPlan.for_seed(3), _cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)
	var b := CityA2Builder._subdivide(CityPlan.for_seed(3), _cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)
	assert_eq(a["kind"], b["kind"], "same lot kinds")
	var ta: Array[float] = []
	var tb: Array[float] = []
	for c: Dictionary in a["cells"]:
		ta.append(CityLowRise.cell_top(c))
	for c: Dictionary in b["cells"]:
		tb.append(CityLowRise.cell_top(c))
	assert_eq(ta, tb, "same roofs, after the low-rise steering too")


func test_the_wall_route_clears_every_building_outside_the_site_exemption() -> void:
	for s in [1, 3]:
		var inp := CityLintFeed.inputs(s, true)
		assert_eq((inp["skip_lots"]["wall_skip"] as Array).size(), 0, "seed %d: the view hides no building under the wall or rail routes" % s)
		assert_eq(CityLint.run(inp)[&"corridor_wall"]["count"], 0, "seed %d: corridor_wall is clean" % s)


func test_the_shore_apron_has_no_lone_buildings() -> void:
	if _retired("the shore-apron singletons of the P0 raster cells"):
		return
	for s in SEEDS:
		var r: Dictionary = _lint(s)[&"apron_singleton"]
		assert_eq(r["count"], 0, "seed %d: %s" % [s, r["worst"].slice(0, 2)])
