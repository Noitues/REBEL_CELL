extends GutTest
## COV2 (designer 2026-11-23, "Something is broken with the river and terrain height mapping associated with it"): the terrain's
## beach fell to sea level round every river lot, so a river through the hills ran at the bottom of a canyon up to 65 BU deep (seed 7)
## with buildings on its steep sides. With `city_a2_river_bed` the beach falls to the sea and lakes only: the banks are level land, a
## river lot's corners keep the bank's height, the river is drawn `river_wall_h` under its banks (CityWater.river_y_of), its lots draw
## no ground floor, the bridge deck and the bridge cars ride the bank's level.

const SEEDS: Array[int] = [7, 1]


func test_the_shipped_terrain_runs_level_to_the_river() -> void:
	var cfg := CityPlan.plan_config()
	assert_true(cfg.city_a2_river_bed, "the river bed ships on")
	assert_false(CampaignConfigData.new().city_a2_river_bed, "the schema default is the old canyon")
	for s in SEEDS:
		var plan := CityPlan.for_seed(s)
		var t := plan.terrain
		var ras := plan.a2
		assert_true(t.river_bed, "seed %d: the terrain knows the bed" % s)
		var n := 0
		var worst := 0.0
		for j in range(ras.rect.position.y, ras.rect.end.y):
			for i in range(ras.rect.position.x, ras.rect.end.x):
				if not ras.is_river(i, j) or t.outside_ring(i + 0.5, j + 0.5) > 0.0:
					continue
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q := Vector2i(i, j) + d
					if ras.is_water(q.x, q.y):
						continue
					n += 1
					# the bank lot's own drop across it: a canyon side falls the whole beach height over one lot
					var c := Vector2(q) + Vector2(0.5, 0.5)
					var near := c - Vector2(d) * 0.5
					worst = maxf(worst, absf(t.height_at(c.x, c.y) - t.height_at(near.x, near.y)))
		assert_gt(n, 50, "seed %d: river banks sampled" % s)
		# a hill's own grade only (seed 7 north reads about 1 BU over half a lot); the canyon fell 15-35 BU there
		assert_lt(worst, 4.0, "seed %d: the bank is level up to the river (worst half-lot drop %.2f BU)" % [s, worst])


func test_the_river_surface_lies_under_its_banks() -> void:
	var vcfg := CityView3D.CONFIG
	var plan := CityPlan.for_seed(7)
	var ry := CityWater.river_y_of(vcfg, plan)
	assert_true(ry.is_valid(), "a bed height with the bed on")
	var ras := plan.a2
	var seen := 0
	for j in range(ras.rect.position.y, ras.rect.end.y, 3):
		for i in range(ras.rect.position.x, ras.rect.end.x):
			if not ras.is_river(i, j):
				continue
			var p := Vector2(i + 0.5, j + 0.5)
			assert_almost_eq(float(ry.call(p)), plan.terrain.height_at(p.x, p.y) - vcfg.river_wall_h, 1e-4, "%s: the surface is the quay's height under the ground" % p)
			seen += 1
	assert_gt(seen, 10, "river lots sampled")


func test_river_lots_draw_no_floor_and_the_deck_rides_the_bank() -> void:
	var vcfg := CityView3D.CONFIG
	var plan := CityPlan.for_seed(7)
	var t := plan.terrain
	var ras := plan.a2
	var lot := Vector2i(1 << 30, 0)
	for j in range(ras.rect.position.y, ras.rect.end.y):
		for i in range(ras.rect.position.x, ras.rect.end.x):
			if lot.x == (1 << 30) and ras.is_river(i, j) and t.height_at(i + 0.5, j + 0.5) > 5.0:
				lot = Vector2i(i, j)
	assert_ne(lot.x, 1 << 30, "a river lot up in the hills")
	var bp := CityMeshKit.ground_blueprint_on(vcfg, Rect2i(lot, Vector2i.ONE), [], [], t)
	assert_eq(bp.to_mesh().get_surface_count(), 0, "%s: no ground floor over the river" % lot)
	var deck := CityMeshKit.ground_blueprint_on(vcfg, Rect2i(lot, Vector2i.ONE), [], [{"lot": lot, "along_i": true, "along_j": false}], t).to_mesh()
	assert_eq(deck.get_surface_count(), 1, "a bridge lot draws its deck")
	var top := -INF
	for v: Vector3 in (deck.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		top = maxf(top, v.y)
	var g := t.height_at(lot.x + 0.5, lot.y + 0.5)
	assert_almost_eq(top, g + vcfg.river_deck_h + vcfg.river_rail_h, 2.0, "%s: the deck and its parapet ride the bank (%.2f vs ground %.2f)" % [lot, top, g])
