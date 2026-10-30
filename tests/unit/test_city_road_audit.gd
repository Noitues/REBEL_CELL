extends GutTest
## Round 37 (CITY_GEN_EVAL rules 16, 19, 21): one road-geometry source (ramp ends on road lots, deck centre offset within tolerance), ground cars only on street lots with at least 2 street neighbours, and the view skip lists REPORTED with a baseline they may not grow past.

const CITY_CONFIG := preload("res://content/config/city_config.tres")
## The r36 baselines (seed -> sizes). A list may shrink; it may not grow until build's corridor rule (A-110) lands.
const SKIP_BASELINE := {1: {"wall_skip": 11, "pockets": 5}, 3: {"wall_skip": 12, "pockets": 5}}  # r38 (after the layout P0 merge)


func test_ramps_land_on_road_lots_and_decks_follow_the_raster() -> void:
	for sd in [1, 3, 7]:
		var plan := CityPlan.for_seed(sd)
		var ras: CityA2Raster = plan.a2
		var ctx_ramps: Array = []
		var ctx := CityA2Features._Ctx.new(CITY_CONFIG, plan)
		for rp: Dictionary in CityA2Features.flyover_ramps(ctx):
			ctx_ramps.append(rp["points"])
		var bad := CityRoadAudit.audit_ramp_ends(ras, ctx_ramps)
		assert_eq(bad.size(), 0, "seed %d: every drawn invented ramp ends on a road lot: %s" % [sd, str(bad)])
		var plan_ok := 0
		var plan_all := 0
		var drawn := ctx_ramps.duplicate()
		for ix: Dictionary in ras.a2.interchanges:
			for pl: PackedVector2Array in ix["ramps"]:
				plan_all += 1
				if CityRoadAudit.plan_ramp_ok(ras, pl, drawn, CITY_CONFIG.plan_ramp_dedup_m):
					plan_ok += 1
					drawn.append(pl)
					assert_eq(CityRoadAudit.audit_ramp_ends(ras, [pl]).size(), 0, "an accepted plan ramp ends on road lots")
		var off := CityRoadAudit.deck_offsets(CITY_CONFIG, plan)
		gut.p("seed %d: invented ramps %d, plan ramps %d of %d accepted, deck offset max %.2f mean %.2f BU over %d vertices" % [sd, ctx_ramps.size(), plan_ok, plan_all, off["max"], off["mean"], off["n"]])
		assert_lte(float(off["max"]), CITY_CONFIG.road_deck_offset_bu, "seed %d: deck centre line within the raster tolerance" % sd)


func test_ramp_audit_catches_a_ramp_off_the_road() -> void:
	var plan := CityPlan.for_seed(1)
	var ras: CityA2Raster = plan.a2
	var far := PackedVector2Array([ras.a2.roads[0]["polyline"][0] + Vector2(900000, 900000), ras.a2.roads[0]["polyline"][0]])
	assert_gt(CityRoadAudit.audit_ramp_ends(ras, [far]).size(), 0, "an end outside the raster is caught")


func test_ground_traffic_runs_only_on_street_lots_with_street_neighbours() -> void:
	for sd in [1, 3]:
		var m := CityModel.build(CITY_CONFIG, sd)
		var d := CityDistrict.new()
		d.streets = m.streets
		var lines := CityTraffic.avenue_lines(d)
		assert_gt(lines.size(), 5, "seed %d: avenue lines exist" % sd)
		var bad := CityTraffic.audit_lines(lines, m.streets)
		assert_eq(bad.size(), 0, "seed %d: %s" % [sd, str(bad.slice(0, 5))])
		var fake: Array[Dictionary] = [{"axis": 0, "line": 100000, "a": Vector2(100000.5, 0), "b": Vector2(100000.5, 3), "traffic": 1.0, "n": 3}]
		assert_gt(CityTraffic.audit_lines(fake, m.streets).size(), 0, "a line off the streets is caught")


func test_view_skip_lists_are_reported_and_do_not_grow() -> void:
	for sd in [1, 3]:
		var m := CityModel.build(CITY_CONFIG, sd)
		var sz := CityRoadAudit.skip_sizes(CITY_CONFIG, m)
		gut.p("seed %d view skip lists: wall_skip %d, pockets %d (_in_cleared needs the live view)" % [sd, sz["wall_skip"], sz["pockets"]])
		var base: Dictionary = SKIP_BASELINE[sd]
		for k: String in base:
			assert_lte(int(sz[k]), int(base[k]), "seed %d: skip list %s must not grow past its r36 baseline" % [sd, k])
