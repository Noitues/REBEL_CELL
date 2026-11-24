extends GutTest
## COV1 (designer 2026-11-23, "restarting the city build with a complete city coverage, then replace areas with the pre-defined
## corporations, roads, highways, rivers, etc."): on seeds 1, 2, 3 and 7 every land lot inside the outer ring is built or names its
## carve from the ruling's list (CityA2Coverage: corp HQ, Solace park, street, deck, rail, water, Site); none is unexplained. Also the
## two rules that made it so: corridors clip parcels by their own footprint (CityParcels' capsules) and a local street line one cell
## beside another parallel line is dropped (CityStreets.parallel_local_clear).

const SEEDS: Array[int] = [1, 2, 3, 7]


func test_every_ring_lot_is_built_or_carved_on_every_seed() -> void:
	var cfg := CityPlan.plan_config()
	assert_true(cfg.city_a2_coverage_first, "the coverage-first build ships on")
	for s in SEEDS:
		CityA2Builder.forget()
		var plan := CityPlan.for_seed(s)
		var lots := CityA2Builder.lots_for(plan, cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
		var t := CityA2Coverage.tally(lots, plan, NeonCity.HQ_LOTS)
		var counts: Dictionary = t["counts"]
		var un: Array[Vector2i] = t["unexplained"]
		gut.p("seed %d coverage %s" % [s, counts])
		assert_eq(un.size(), 0, "seed %d: unexplained empty lots %s" % [s, un.slice(0, 8)])
		var total := 0
		for r: StringName in counts:
			assert_true(CityA2Coverage.REASONS.has(r), "seed %d: %s is a ruled reason" % [s, r])
			total += int(counts[r])
		assert_eq(total, (t["reasons"] as Dictionary).size(), "seed %d: one reason per ring lot" % s)
		assert_gt(float(counts[CityA2Coverage.BUILT]) / float(total), 0.5, "seed %d: most ring lots are built" % s)


func test_segment_to_footprint_distance() -> void:
	var sq := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	assert_almost_eq(CityParcels.seg_poly_dist(Vector2(2, -1), Vector2(2, 2), sq), 1.0, 1e-6, "a parallel segment one unit off")
	assert_eq(CityParcels.seg_poly_dist(Vector2(-1, 0.5), Vector2(2, 0.5), sq), 0.0, "a crossing segment touches")
	assert_eq(CityParcels.seg_poly_dist(Vector2(0.2, 0.2), Vector2(0.4, 0.4), sq), 0.0, "a segment inside touches")
	assert_almost_eq(CityParcels.seg_poly_dist(Vector2(3, 3), Vector2(4, 4), sq), sqrt(8.0), 1e-6, "corner to end")
	# COV2: the seed 1 case Geometry2D.segment_intersects_segment called a crossing (a short deck segment 23 lots from a thin parcel)
	var thin := PackedVector2Array([Vector2(-59.06271, 16.5105), Vector2(-59.062, 17.56063), Vector2(-59.37985, 17.56084), Vector2(-59.38056, 16.51071)])
	assert_gt(CityParcels.seg_poly_dist(Vector2(-65.56261, -6.600634), Vector2(-64.9315, -6.406758), thin), 20.0, "a far segment is far")
	# COV4: the seed 1 case Geometry2D.is_point_in_polygon called an end inside (a wall segment 30 lots from a snapped footprint)
	var snapped := PackedVector2Array([Vector2(45.1635, 55.95125), Vector2(44.7635, 55.9515), Vector2(44.76317, 55.41716), Vector2(45.16317, 55.41691)])
	assert_gt(CityParcels.seg_poly_dist(Vector2(28.92638, 29.09385), Vector2(29.09715, 28.1187), snapped), 20.0, "a far wall segment is far from a snapped footprint")
	assert_true(CityParcels.point_in_poly(Vector2(44.9, 55.7), snapped), "a point inside")
	assert_false(CityParcels.point_in_poly(Vector2(28.9, 29.1), snapped), "a point 30 lots off")
	assert_true(CityParcels.segs_cross(Vector2(0, 0), Vector2(2, 2), Vector2(0, 2), Vector2(2, 0)), "an X crosses")
	assert_true(CityParcels.segs_cross(Vector2(0, 0), Vector2(2, 0), Vector2(1, 0), Vector2(1, 3)), "a T touches")
	assert_false(CityParcels.segs_cross(Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(3, 0)), "collinear apart")
	assert_false(CityParcels.segs_cross(Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0.4, 0.6)), "short of the line")


func test_corridor_capsules_drop_only_the_parcels_they_reach() -> void:
	var plan := CityPlan.for_seed(1)
	var cfg := CityPlan.plan_config()
	var caps := CityA2Corridors.capsules(plan, cfg, CityView3D.CONFIG)
	assert_gt(caps.size(), 0, "the plan has corridor segments")
	var cs := CityA2Builder.pg_streets(plan, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY)
	var pcfg := load(CityParcelsConfigData.CONFIG_PATH) as CityParcelsConfigData
	var all := CityParcels.make(cs.blocks, cs.zones, pcfg, plan.city_seed, cs.mpc)
	var clipped := CityParcels.make(cs.blocks, cs.zones, pcfg, plan.city_seed, cs.mpc, PackedByteArray(), {}, {}, caps)
	assert_lt(clipped.count(), all.count(), "the corridors drop some parcels")
	# the capsules bucketed by every lot their box (grown by the radius) touches; a parcel tests the capsules of the lots its box touches
	var at := {}
	for ci in caps.size():
		var a: Vector2 = caps[ci][0]
		var b: Vector2 = caps[ci][1]
		var r: float = caps[ci][2]
		for j in range(floori(minf(a.y, b.y) - r), floori(maxf(a.y, b.y) + r) + 1):
			for i in range(floori(minf(a.x, b.x) - r), floori(maxf(a.x, b.x) + r) + 1):
				if not at.has(Vector2i(i, j)):
					at[Vector2i(i, j)] = []
				(at[Vector2i(i, j)] as Array).append(ci)
	var near := 0
	for i in clipped.count():
		if clipped.site[i] == 1:
			continue  # a Site's own parcel is added after the filter (its building stands whatever the corridor)
		var q := PackedVector2Array()
		var lo := Vector2(INF, INF)
		var hi := -lo
		for p in clipped.polys[i]:
			q.append(p / cs.mpc)
			lo = lo.min(p / cs.mpc)
			hi = hi.max(p / cs.mpc)
		var hit := false
		for j in range(floori(lo.y), floori(hi.y) + 1):
			for k in range(floori(lo.x), floori(hi.x) + 1):
				for ci: int in at.get(Vector2i(k, j), []):
					if not hit and CityParcels.seg_poly_dist(caps[ci][0], caps[ci][1], q) < float(caps[ci][2]):
						hit = true
		near += 1 if hit else 0
	# COV2: the 3 "near" parcels COV1 left open were false hits of Geometry2D.segment_intersects_segment (now CityParcels.segs_cross)
	assert_eq(near, 0, "kept parcels reaching a corridor's footprint: %d" % near)
	var lots_cleared := CityParcels.make(cs.blocks, cs.zones, pcfg, plan.city_seed, cs.mpc, PackedByteArray(), {},
		CityA2Corridors.lot_set(plan, cfg, CityView3D.CONFIG, cs.rect))
	assert_gt(clipped.count(), lots_cleared.count(), "the footprint keeps more parcels than clearing whole lots")


func test_no_local_line_runs_one_cell_beside_a_parallel_street() -> void:
	var plan := CityPlan.for_seed(1)
	var cs := CityA2Builder.pg_streets(plan, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY)
	assert_true(cs.cfg.parallel_local_clear, "the rule ships on")
	var keep := {}
	var kr := cs.cfg.deck_frontage_site_keep
	for l: Vector2i in plan.a2_sites:
		for dj in range(-kr, kr + 1):
			for di in range(-kr, kr + 1):
				keep[l + Vector2i(di, dj)] = true
	var R := cs.rect
	var st := func(i: int, j: int) -> bool: return cs.class_at(i, j) != CityStreets.NONE
	var bad := 0
	var seen := 0
	for j in range(R.position.y + 2, R.end.y - 2):
		for i in range(R.position.x + 2, R.end.x - 2):
			if cs.class_at(i, j) != CityStreets.LOCAL or keep.has(Vector2i(i, j)):
				continue
			seen += 1
			# a horizontal run (E and W streets) with a parallel run above it that is itself a run, and the line one more cell beyond
			for ax in 2:
				var a := Vector2i(1, 0) if ax == 0 else Vector2i(0, 1)
				var x := Vector2i(0, 1) if ax == 0 else Vector2i(1, 0)
				var c := Vector2i(i, j)
				if not (st.call(c.x + a.x, c.y + a.y) and st.call(c.x - a.x, c.y - a.y)):
					continue
				for sg: int in [-1]:
					var q: Vector2i = c + x * sg
					if st.call(q.x, q.y) and st.call(q.x + a.x, q.y + a.y) and st.call(q.x - a.x, q.y - a.y) \
							and cs.class_at(q.x, q.y) == CityStreets.LOCAL and not keep.has(q):
						bad += 1
	assert_gt(seen, 100, "local cells sampled")
	# the hygiene's joins may carve a few lines back after the rule: only a handful, never the whole parallel grid
	assert_lt(bad, seen / 50, "parallel local lines one cell apart: %d of %d local cells" % [bad, seen])
