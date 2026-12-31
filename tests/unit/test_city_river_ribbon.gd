extends GutTest
## RIV1 (designer 2026-11-23, "rivers drawn at full width"): the river's water covers every river lot of the A2 raster (CityA2Raster.is_river),
## its quay chain stands on the raster edge (within CityConfig.river_edge_tol_lots), and the lots beside it are not tinted as seabed.

const SEEDS: Array[int] = [1, 3, 7]


func _river_edges(plan: CityPlan) -> Array:
	var segs: Array = []
	var ras := plan.a2
	for j in range(ras.rect.position.y, ras.rect.end.y):
		for i in range(ras.rect.position.x, ras.rect.end.x):
			if not ras.is_river(i, j):
				continue
			for d in CityWater.DIRS:
				if not ras.is_water(i + d.x, j + d.y):
					segs.append(CityWater._edge(Vector2i(i, j), d))
	return segs


func test_every_river_lot_centre_is_under_water() -> void:
	var vcfg := CityView3D.CONFIG
	for s in SEEDS:
		var plan := CityPlan.for_seed(s)
		var t := plan.terrain
		var tr := t.coarse_rect
		var mesh: MeshBlueprint = CityWater._sea_terrain(vcfg, plan, tr, CityWater._wet_of(t, tr))["mesh"]
		var ras := plan.a2
		var n := 0
		var bare: Array[Vector2i] = []
		for j in range(ras.rect.position.y, ras.rect.end.y):
			for i in range(ras.rect.position.x, ras.rect.end.x):
				if not ras.is_river(i, j):
					continue
				n += 1
				# the centre itself lies on its quad's diagonal (a triangle edge), so test a point just off it
				if not CityWater.mesh_covers(vcfg, mesh, Vector2(i + 0.53, j + 0.47)):
					bare.append(Vector2i(i, j))
		assert_gt(n, 100, "seed %d: river lots sampled" % s)
		assert_eq(bare.size(), 0, "seed %d: river lots with no water over their centre: %s" % [s, bare.slice(0, 5)])


func test_the_quay_stands_on_the_raster_edge() -> void:
	var vcfg := CityView3D.CONFIG
	for s in SEEDS:
		var plan := CityPlan.for_seed(s)
		var segs := _river_edges(plan)
		var chains := CityWater.river_chains(vcfg, plan)
		assert_gt(chains.size(), 0, "seed %d: the river has quay chains" % s)
		var worst := 0.0
		var pts_n := 0
		for ch: Array in chains:
			for p: Vector2 in ch:
				var best := INF
				for e: Array in segs:
					var c := Geometry2D.get_closest_point_to_segment(p, e[0], e[1])
					best = minf(best, c.distance_to(p))
				worst = maxf(worst, best)
				pts_n += 1
		assert_gt(pts_n, 100, "seed %d: quay points sampled" % s)
		assert_lte(worst, vcfg.river_edge_tol_lots, "seed %d: the quay chain is within the tolerance of the raster edge (worst %.3f lots)" % [s, worst])


func test_the_bank_is_not_tinted_as_seabed() -> void:
	var vcfg := CityView3D.CONFIG
	var plan := CityPlan.for_seed(7)
	var t := plan.terrain
	assert_true(t.river_bed, "the bed is on")
	var tinted := 0
	var seen := 0
	for j in range(-80, -60):
		var l := Vector2i(-16, j)
		if t.near_plan_river(l.x, l.y):
			seen += 1
			var c := CityTerrainColor.at(vcfg, t, l)
			var blue := vcfg.r6_seabed.b / maxf(vcfg.r6_ground_mul.b, 0.01)
			if absf(c.b - blue) < 0.001:
				tinted += 1
	assert_gt(seen, 5, "bank corners beside the river sampled")
	assert_eq(tinted, 0, "no bank corner takes the seabed blue")
