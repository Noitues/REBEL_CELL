extends GutTest
## City layout P0 (CITY_GEN_EVAL section 3, rules 1-4 and 17): street hygiene (CityA2Streets) on small hand-built grids,
## the corridor geometry, and the rules on real seeds through CityLint (corridor, sea, park, dead end, connectivity, Site
## frontage all clean), determinism of the layout.
##
## Grid legend: '.' ground, '#' local street, 'R' A2 road street, '~' sea, 'P' park, 'o' bare, 'S' a Site on ground.

const SEEDS: Array[int] = [1, 2, 3, 7, 11]


func _plan(rows: Array[String]) -> Dictionary:
	var h := rows.size()
	var w := rows[0].length()
	var ras := CityA2Raster.new()
	ras.rect = Rect2i(0, 0, w, h)
	ras.a2 = CityPlanA2.new()
	for a: String in ["water", "park", "terr", "road"]:
		var arr := PackedByteArray()
		arr.resize(w * h)
		ras.set(a, arr)
	var kind := PackedByteArray()
	var base := PackedByteArray()
	var rank := PackedByteArray()
	kind.resize(w * h)
	base.resize(w * h)
	rank.resize(w * h)
	var plan := CityPlan.new()
	plan.rect = ras.rect
	plan.a2 = ras
	for j in h:
		for i in w:
			var k := j * w + i
			match rows[j][i]:
				"#":
					kind[k] = CityA2Builder.K_STREET
				"R":
					kind[k] = CityA2Builder.K_STREET
					rank[k] = 1
					ras.road[k] = 1
				"~":
					kind[k] = CityA2Builder.K_WATER
					base[k] = CityA2Builder.K_WATER
					ras.water[k] = 1
				"P":
					kind[k] = CityA2Builder.K_PARK
					base[k] = CityA2Builder.K_PARK
					ras.park[k] = 1
				"o":
					kind[k] = CityA2Builder.K_BARE
					base[k] = CityA2Builder.K_BARE
				"S":
					plan.a2_sites[Vector2i(i, j)] = true
	return {"plan": plan, "kind": kind, "base": base, "rank": rank}


func _tidy(rows: Array[String]) -> Dictionary:
	var p := _plan(rows)
	var cfg := CampaignConfigData.new()
	cfg.city_a2_hygiene_sweeps = 64
	var res := CityA2Streets.tidy(p["plan"], cfg, p["kind"], p["rank"], p["base"], {}, {})
	p["flagged"] = res["flagged"]
	p["info"] = res["info"]
	return p


func _at(p: Dictionary, i: int, j: int) -> int:
	return (p["kind"] as PackedByteArray)[j * (p["plan"] as CityPlan).rect.size.x + i]


func test_streets_ending_in_the_sea_are_trimmed_and_shore_runs_are_quays() -> void:
	# A street running into the sea is trimmed back; the loop's shore run stays as a flagged quay.
	var rows: Array[String] = ["~~~~~~~", ".#####.", ".#...#.", ".#####.", "...#...", "...#...", "......."]
	var p := _tidy(rows)
	assert_eq(_at(p, 3, 1), CityA2Builder.K_STREET, "the shore run stays")
	assert_eq(p["flagged"].get(Vector2i(3, 1)), CityA2Streets.FLAG_QUAY, "flagged a quay")
	var rows2: Array[String] = ["~~~~~~~", "...#...", "...#...", ".#####.", ".#...#.", ".#####.", "......."]
	var q := _tidy(rows2)
	assert_eq(_at(q, 3, 1), CityA2Builder.K_GROUND, "the street that ends in the sea is trimmed")
	assert_eq(_at(q, 3, 2), CityA2Builder.K_GROUND, "and the stub behind it")
	assert_gt(q["info"]["sea_trimmed"], 0, "trimming counted")


func test_short_dead_end_runs_stay_as_cul_de_sacs() -> void:
	var rows: Array[String] = [".........", ".#####...", ".#...#...", ".#####...", "...#.....", "...#.....", "........."]
	var p := _plan(rows)
	var cfg := CampaignConfigData.new()
	cfg.city_a2_hygiene_sweeps = 64
	cfg.city_a2_cul_de_sac_max = 3
	var res := CityA2Streets.tidy(p["plan"], cfg, p["kind"], p["rank"], p["base"], {}, {})
	assert_eq(_at(p, 3, 5), CityA2Builder.K_STREET, "a two-lot stub stays")
	assert_eq(res["flagged"].get(Vector2i(3, 5)), CityA2Streets.FLAG_CUL, "its end is a flagged cul-de-sac")
	var longer: Array[String] = [".........", ".#####...", ".#...#...", ".#####...", "...#.....", "...#.....", "...#.....", "...#.....", "...#.....", "........."]
	var p2 := _plan(longer)
	CityA2Streets.tidy(p2["plan"], cfg, p2["kind"], p2["rank"], p2["base"], {}, {})
	assert_eq(_at(p2, 3, 8), CityA2Builder.K_GROUND, "a five-lot stub is pruned")


func test_dead_end_stubs_are_pruned_to_a_fixed_point() -> void:
	var p := _tidy([".........", ".#####...", ".#...#...", ".#####...", "...#.....", "...#.....", "...#.....", "........."] as Array[String])
	assert_eq(_at(p, 3, 4), CityA2Builder.K_GROUND, "the stub lot beside the loop goes")
	assert_eq(_at(p, 3, 5), CityA2Builder.K_GROUND, "and the next lot")
	assert_eq(_at(p, 3, 6), CityA2Builder.K_GROUND, "and the stub's end")
	assert_eq(_at(p, 3, 3), CityA2Builder.K_STREET, "the loop stays")
	assert_eq(p["info"]["pruned"], 3, "three lots pruned")


func test_a2_roads_never_move_and_their_ends_are_flagged() -> void:
	var p := _tidy([".......", ".RRRR..", ".......", "...#...", "......."] as Array[String])
	assert_eq(_at(p, 1, 1), CityA2Builder.K_STREET, "an A2 road end is the plan's")
	assert_eq(p["flagged"].get(Vector2i(1, 1)), CityA2Streets.FLAG_PLAN_END, "and flagged as the plan's end")
	assert_ne(_at(p, 3, 3), CityA2Builder.K_STREET, "a lone local lot goes")


func test_an_island_is_joined_to_the_network() -> void:
	var rows: Array[String] = [".#######..", ".#.....#..", ".#######..", "..........", "..........", "...###....", "...#.#....", "...###....", ".........."]
	var p := _tidy(rows)
	var res := CityLint.run({"rect": Rect2i(0, 0, 10, 9), "kind": p["kind"]})
	assert_eq(res[&"street_components"]["info"]["components"], 1, "the ring island was joined to the main network")
	assert_eq(p["info"]["joined"], 1, "one island joined")


func test_an_island_out_of_reach_is_dropped() -> void:
	var rows: Array[String] = []
	for j in 60:
		rows.append("".lpad(60, "."))
	rows[1] = ".#####" + "".lpad(54, ".")
	rows[2] = ".#...#" + "".lpad(54, ".")
	rows[3] = ".#####" + "".lpad(54, ".")
	rows[40] = "".lpad(40, ".") + "###" + "".lpad(17, ".")
	rows[41] = "".lpad(40, ".") + "#.#" + "".lpad(17, ".")
	rows[42] = "".lpad(40, ".") + "###" + "".lpad(17, ".")
	var p := _tidy(rows)
	assert_eq(_at(p, 40, 40), CityA2Builder.K_GROUND, "an island with no street within reach is given back")
	assert_eq(p["info"]["dropped"], 1, "one island dropped")
	assert_eq(_at(p, 1, 1), CityA2Builder.K_STREET, "the main network stays")


func test_a_site_gets_a_flagged_cul_de_sac_street() -> void:
	var p := _tidy(["..........", ".########.", ".#......#.", ".#..S...#.", ".#......#.", ".########.", ".........."] as Array[String])
	assert_eq(_at(p, 4, 3), CityA2Builder.K_GROUND, "the Site lot itself stays ground")
	var found := false
	for d: Vector2i in CityA2Builder.DIRS:
		if _at(p, 4 + d.x, 3 + d.y) == CityA2Builder.K_STREET:
			found = true
	assert_true(found, "a street lot beside the Site")
	assert_eq(p["info"]["site_streets"], 1, "one Site street carved")
	var cul := 0
	for l: Vector2i in p["flagged"]:
		if p["flagged"][l] == CityA2Streets.FLAG_CUL:
			cul += 1
	assert_eq(cul, 1, "its end is a flagged cul-de-sac")


func test_a_station_becomes_a_flagged_plaza() -> void:
	var p := _plan([".......", ".#####.", ".#...#.", ".#####.", "......."] as Array[String])
	var plan: CityPlan = p["plan"]
	var ras := plan.a2
	ras.a2.stations.append({"id": &"st", "name": "", "kind": &"rail", "position": Vector2.ZERO})
	ras.origin = Vector2(3.5, 2.5)
	ras.metres_per_lot = 1.0
	var cfg := CampaignConfigData.new()
	cfg.city_a2_hygiene_sweeps = 64
	var res := CityA2Streets.tidy(plan, cfg, p["kind"], p["rank"], p["base"], {}, {})
	assert_eq((res["flagged"] as Dictionary).get(Vector2i(3, 2)), CityA2Streets.FLAG_PLAZA, "the station lot is a flagged plaza")
	assert_eq(res["info"]["stations"], 1, "counted")


func test_corridor_distance_is_the_lint_distance() -> void:
	assert_eq(CityA2Corridors.seg_square_dist(Vector2(0, 0.5), Vector2(5, 0.5), 2, 0), 0.0, "a line through the square")
	assert_almost_eq(CityA2Corridors.seg_square_dist(Vector2(0, 2.5), Vector2(5, 2.5), 2, 0), 1.5, 0.0001, "a line 1.5 lots away")
	assert_almost_eq(CityA2Corridors.seg_square_dist(Vector2(4, 4), Vector2(5, 5), 0, 0), sqrt(18.0), 0.0001, "diagonal gap to the corner")


func test_corridors_streets_sea_parks_and_frontage_are_clean_on_real_seeds() -> void:
	for s in SEEDS:
		var res := CityLint.run(CityLintFeed.inputs(s, false))
		for rule: StringName in [&"corridor_highway", &"corridor_rail", &"corridor_ramp", &"corridor_wall", &"street_touches_sea", &"street_in_park",
				&"dead_end", &"site_without_street"]:  # street_components: islands allowed (designer 2026-11-22)
			assert_true(res[rule]["ok"], "seed %d: %s within budget (count %d, budget %d) %s" % [s, rule, res[rule]["count"], res[rule]["budget"], res[rule]["worst"].slice(0, 3)])


func test_the_layout_is_deterministic() -> void:
	var cfg := CityPlan.plan_config()
	var a := CityA2Builder._subdivide(CityPlan.for_seed(3), cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)
	var b := CityA2Builder._subdivide(CityPlan.for_seed(3), cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)
	assert_eq(a["kind"], b["kind"], "same seed, same lot kinds")
	assert_eq(a["flagged"], b["flagged"], "same flags")
	assert_eq((a["cells"] as Array).size(), (b["cells"] as Array).size(), "same buildings")
	assert_ne(CityA2Builder._subdivide(CityPlan.for_seed(4), cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)["kind"], a["kind"], "another seed differs")
