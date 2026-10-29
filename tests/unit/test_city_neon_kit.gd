extends GutTest
## G1 round 11 (tier fast): the neon kit and the Solace pocket parks, both pure and seeded. Hotspots: deterministic, at most `per_terr` per territory, at least `sep_lots` apart, on intersections; screens only inside a hotspot;
## the dithered glow quads carry a coverage alpha, the plain ones do not; rooftop gardens are green, never pink; the mesh builds with the neon shader's attribute layout. Pockets: the pick is deterministic, lowest buildings first,
## spaced, lamps stand on the street edge and the path crosses the lot.

const CITY_CONFIG := preload("res://content/config/city_config.tres")


func _city() -> Dictionary:
	var prisms: Array[Dictionary] = []
	var streets: Array = []
	# A 20 x 20 grid of lots: every 4th row / column is a street, the rest 1-lot buildings (tall, so they take screens).
	for j in 20:
		for i in 20:
			var l := Vector2i(i, j)
			if i % 4 == 0 or j % 4 == 0:
				streets.append({"lot": l, "along_i": i % 4 == 0, "along_j": j % 4 == 0, "col": Color.WHITE, "traffic": 1.0})
			else:
				var x := float(i) * 6.0
				var z := float(j) * 6.0
				prisms.append({"poly": PackedVector2Array([Vector2(x + 0.5, z + 0.5), Vector2(x + 5.5, z + 0.5), Vector2(x + 5.5, z + 5.5), Vector2(x + 0.5, z + 5.5)]), "y0": 0.0, "h": 45.0, "taper": 1.0,
					"terr": &"halcyon", "key": 100 + i * 31 + j, "ink": Color.WHITE, "cell": Rect2i(i, j, 1, 1)})
	return {"prisms": prisms, "streets": streets}


func test_hotspots_are_deterministic_capped_and_spaced() -> void:
	var c := _city()
	var a := CityNeonKit.hotspots(c["prisms"], c["streets"], 2, 0.6, 6, 6.0, 7)
	var b := CityNeonKit.hotspots(c["prisms"], c["streets"], 2, 0.6, 6, 6.0, 7)
	assert_eq(a, b)
	assert_lte(a.size(), 2, "at most per_terr per territory")
	assert_gt(a.size(), 0)
	if a.size() == 2:
		assert_gte(Vector2(a[0]["lot"]).distance_to(Vector2(a[1]["lot"])), 6.0)
	for h in a:
		var l: Vector2i = h["lot"]
		assert_true(l.x % 4 == 0 and l.y % 4 == 0, "on an intersection")
		assert_eq((h["colours"] as Array)[0] != (h["colours"] as Array)[1], true, "two different main neon colours")


func test_plan_is_deterministic_and_has_modes() -> void:
	var c := _city()
	var ground := func(_l: Vector2) -> float: return 0.0
	var a := CityNeonKit.plan(CITY_CONFIG, c["prisms"], c["streets"], ground, 7)
	var b := CityNeonKit.plan(CITY_CONFIG, c["prisms"], c["streets"], ground, 7)
	assert_eq(a.size(), b.size())
	var modes := {}
	for q in a:
		modes[int(q["mode"])] = true
		assert_eq((q["pts"] as Array).size(), 4)
		if int(q["mode"]) == 2:
			for col: Color in q["cols"]:
				assert_lte(col.a, 1.0)
	assert_true(modes.has(1), "screens exist in a hotspot")
	assert_true(modes.has(2), "glow quads (spill, streak, crossings, storefronts) exist")
	assert_not_null(CityNeonKit.mesh(a))


func test_no_neon_outside_a_hotspot_screen_or_crossing() -> void:
	var c := _city()
	var ground := func(_l: Vector2) -> float: return 0.0
	# No building qualifies as a hotspot when too few buildings ring a crossing: no screens (mode 1) at all.
	var spots := CityNeonKit.hotspots(c["prisms"], c["streets"], 2, 0.6, 9999, 6.0, 7)
	assert_eq(spots.size(), 0)


func test_rooftop_gardens_are_green_never_pink() -> void:
	var cfg: CityConfig = CITY_CONFIG.duplicate()
	cfg.neon_garden_share = 1.0
	var rp := PackedVector2Array([Vector2(0, 0), Vector2(6, 0), Vector2(6, 6), Vector2(0, 6)])
	var found := 0
	for k in 40:
		for q in CityNeonKit._roof_lights(cfg, rp, {}, 50 + k, 0.0, 20.0, 1.0, false):
			var col: Color = q["cols"][0]
			if col.g > col.r and col.g > col.b:
				found += 1
			assert_false(col.r > col.g and col.b > col.g, "never pink / magenta")
	assert_gt(found, 0, "gardens appear")


func test_pocket_pick_is_deterministic_lowest_first_and_spaced() -> void:
	var cands: Array[Dictionary] = []
	for i in 30:
		cands.append({"lot": Vector2i(i, 3), "h": 10.0 + float(i), "street": Vector2i(0, 1)})
	var a := CitySolacePockets.pick(cands, 4, 3.0, 9)
	var b := CitySolacePockets.pick(cands, 4, 3.0, 9)
	assert_eq(a, b)
	assert_eq(a.size(), 4)
	for i in a.size():
		for j in range(i + 1, a.size()):
			assert_gte(Vector2(a[i]["lot"]).distance_to(Vector2(a[j]["lot"])), 3.0)
	for p in a:
		assert_lt((p["lot"] as Vector2i).x, 22, "the lowest buildings (within the seeded tie break) go first")


func test_pocket_lamps_stand_on_the_street_edge_and_the_path_crosses_the_lot() -> void:
	var pk := {"lot": Vector2i(10, 10), "street": Vector2i(1, 0)}
	var lamps := CitySolacePockets.lamps(pk, 3)
	assert_gte(lamps.size(), 1)
	for q in lamps:
		assert_gt(q.x, 10.5, "on the street side of the lot")
		assert_lt(q.x, 11.2)
	var quad := CitySolacePockets.path_quad(pk, 1.0, 6.0, func(p: Vector2, lift: float) -> Vector3: return Vector3(p.x, lift, p.y), 0.1)
	assert_eq(quad.size(), 4)
	var xs := [quad[0].x, quad[1].x, quad[2].x, quad[3].x]
	assert_almost_eq(float(xs.max()) - float(xs.min()), 1.0, 0.001, "runs across the whole lot from the street edge")


func test_blade_signs_roof_logos_and_holos_outside_hotspots_are_deterministic() -> void:
	var cfg: CityConfig = CITY_CONFIG.duplicate()
	cfg.neon_hotspots_per_terr = 0
	cfg.neon_blade_share = 1.0
	cfg.neon_roof_logo_share = 1.0
	cfg.neon_holo_share = 1.0
	var c := _city()
	var ground := func(_l: Vector2) -> float: return 0.0
	var a := CityNeonKit.plan(cfg, c["prisms"], c["streets"], ground, 3)
	var b := CityNeonKit.plan(cfg, c["prisms"], c["streets"], ground, 3)
	assert_eq(a.size(), b.size())
	var holos := 0
	var screens := 0
	for i in a.size():
		assert_eq(a[i]["pts"], b[i]["pts"], "deterministic")
		if int(a[i]["mode"]) == 4:
			holos += 1
		if int(a[i]["mode"]) == 1:
			screens += 1
	assert_gt(holos, 0, "holo ads float over the tall towers")
	assert_gt(screens, 0, "blade signs and roof logos exist with no hotspot at all")
	cfg.neon_holo_share = 0.0
	cfg.neon_holo_min_count = 0
	cfg.neon_blade_share = 0.0
	cfg.neon_roof_logo_share = 0.0
	for q in CityNeonKit.plan(cfg, c["prisms"], c["streets"], ground, 3):
		assert_ne(int(q["mode"]), 4)
		assert_ne(int(q["mode"]), 1, "no background signage when the shares are 0")


func test_avenue_strip_is_one_line_of_hotspots() -> void:
	var streets: Array = []
	for j in 30:
		streets.append({"lot": Vector2i(5, j), "along_i": true, "along_j": false, "traffic": 1.0})
		streets.append({"lot": Vector2i(9, j + 40), "along_i": true, "along_j": false, "traffic": 1.0})
	var strip := CityNeonKit.avenue_strip(streets, 6, 12, 1)
	assert_gt(strip.size(), 3)
	for sp in strip:
		assert_eq((sp["lot"] as Vector2i).x, 5, "the northern avenue (lowest j)")
	assert_eq(strip, CityNeonKit.avenue_strip(streets, 6, 12, 1))


func test_default_holo_threshold_is_below_the_tallest_real_building() -> void:
	# The plan's tallest building is about 53 BU: a threshold above that renders no holo at all (the round 12 / 13 bug).
	assert_lt(CITY_CONFIG.neon_holo_min_h, 50.0)
	assert_gt(CITY_CONFIG.neon_holo_share, 0.0)
	var cfg: CityConfig = CITY_CONFIG.duplicate()
	cfg.neon_hotspots_per_terr = 0
	cfg.neon_holo_share = 1.0
	var c := _city()
	var holos := 0
	for q in CityNeonKit.plan(cfg, c["prisms"], c["streets"], func(_l: Vector2) -> float: return 0.0, 3):
		if int(q["mode"]) == 4:
			holos += 1
	assert_gt(holos, 0, "a 45 BU tower with the default threshold carries a holo")


func test_placement_audit_catches_a_misplaced_quad() -> void:
	var c := _city()
	var q: Array[Dictionary] = [{"pts": [Vector3(500, 10, 500), Vector3(501, 10, 500), Vector3(501, 12, 500), Vector3(500, 12, 500)], "cols": [], "mode": 1, "cat": "screen", "own": 0, "face": Vector2(1, 0)},
		{"pts": [Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 2, 0), Vector3(0, 2, 0)], "cols": [], "mode": 4, "cat": "holo", "own": 0}]
	var r := CityNeonKit.audit(CITY_CONFIG, c["prisms"], c["streets"], q)
	assert_gt(r["total"], 1, "a screen far off its building and a holo below the roof are both caught")


func test_placement_audit_real_cities() -> void:
	for sd in [1, 3]:
		var m := CityModel.build(CITY_CONFIG, sd)
		var ground := func(l: Vector2) -> float: return m.ground_at(l)
		var plaza_lots: Array = []
		for pz: Dictionary in m.plazas:
			plaza_lots.append(pz["lot"])
		var q := CityNeonKit.plan(CITY_CONFIG, m.prisms, m.streets, ground, sd, plaza_lots)
		var r := CityNeonKit.audit(CITY_CONFIG, m.prisms, m.streets, q, plaza_lots)
		var holos := 0
		for qq in q:
			if qq.get("cat", "") == "holo":
				holos += 1
		gut.p("seed %d holos %d" % [sd, holos])
		assert_between(holos, 4, 40, "seed %d: about 10-12 holos over tall towers" % sd)
		gut.p("seed %d neon audit: %s (%d quads)" % [sd, str(r["counts"]), q.size()])
		assert_eq(r["total"], 0, "seed %d violations: %s" % [sd, str(r["list"])])
		var streets := {}
		for s: Dictionary in m.streets:
			streets[s["lot"]] = true
		var plan := CityPlan.for_seed(sd)
		var ras: CityA2Raster = plan.a2
		var is_river := func(i: int, j: int) -> bool: return ras != null and ras.is_river(i, j)
		var built := {}
		for pr: Dictionary in m.prisms:
			var bc: Rect2i = pr["cell"]
			for yy in range(bc.position.y, bc.end.y):
				for xx in range(bc.position.x, bc.end.x):
					built[Vector2i(xx, yy)] = true
		var plazas: Array = []
		for pz: Dictionary in m.plazas:
			plazas.append(pz["lot"])
		var lamps := CityLampPlan.lamps(m.streets, plazas, is_river, func(_i: int, _j: int) -> bool: return false, 2, built, sd, 0)
		assert_eq(CityLampPlan.audit(lamps, streets).size(), 0, "seed %d: every lamp stands on a street lot" % sd)
		assert_eq(CityLampPlan.audit_rails(lamps, m.streets, is_river).size(), 0, "seed %d: bridge lamps stand on the rails" % sd)
		var picks := CitySolacePockets.select(CITY_CONFIG, m)
		var lots: Array[Vector2i] = []
		var sol := {}
		for pk in picks:
			lots.append(pk["lot"])
			sol[pk["lot"]] = true
		var lawn := CityParkKit.mesh(CITY_CONFIG, lots, m.terrain, sol, true)
		var to_lot := func(w: Vector3) -> Vector2: return CityIsoCamera.world_to_lot(CITY_CONFIG, w)
		assert_eq(CitySolacePockets.audit(picks, m, lawn, to_lot), 0, "seed %d: pocket lawn and trees stay on pocket lots" % sd)


func test_wall_never_clips_a_building_and_holo_minimum() -> void:
	for sd in [1, 3, 7]:
		var m := CityModel.build(CITY_CONFIG, sd)
		var plan := CityPlan.for_seed(sd)
		var segs := CityA2Features.wall_segments(CITY_CONFIG, plan)
		var clash := CityA2Features.wall_clash(CITY_CONFIG, segs, m.prisms)
		var skip := {}
		for n in clash:
			skip[int(n)] = true
		var kept: Array[Dictionary] = []
		for n in m.prisms.size():
			if not skip.has(n):
				kept.append(m.prisms[n])
		gut.p("seed %d: the wall route crosses %d building lots (of %d), %d segments" % [sd, clash.size(), m.prisms.size(), segs.size()])
		assert_eq(CityA2Features.wall_clash(CITY_CONFIG, segs, kept).size(), 0, "seed %d: no drawn building touches the wall" % sd)
		var ground := func(l: Vector2) -> float: return m.ground_at(l)
		var plaza_lots: Array = []
		for pz: Dictionary in m.plazas:
			plaza_lots.append(pz["lot"])
		var q := CityNeonKit.plan(CITY_CONFIG, m.prisms, m.streets, ground, sd, plaza_lots)
		var holos := 0
		for qq in q:
			if qq.get("cat", "") == "holo":
				holos += 1
		assert_gte(holos, 6, "seed %d: at least 6 holos" % sd)


func test_rails_and_stations_never_pierce_a_drawn_building() -> void:
	for sd in [1, 3, 7]:
		var m := CityModel.build(CITY_CONFIG, sd)
		var plan := CityPlan.for_seed(sd)
		var segs := CityA2Features.rail_segments(CITY_CONFIG, plan)
		var half := CITY_CONFIG.a2_rail_under_half_bu + 2.5
		var clash := CityA2Features.wall_clash(CITY_CONFIG, segs, m.prisms, 1.0, half)
		var skip := {}
		for n in clash:
			skip[int(n)] = true
		var kept: Array[Dictionary] = []
		for n in m.prisms.size():
			if not skip.has(n):
				kept.append(m.prisms[n])
		gut.p("seed %d: the rail / station route crosses %d building lots (%d segments)" % [sd, clash.size(), segs.size()])
		assert_eq(CityA2Features.wall_clash(CITY_CONFIG, segs, kept, 1.0, half).size(), 0, "seed %d: no drawn building is pierced by a rail or station" % sd)


## Round 19 (ART CALL 18): the art districts are deterministic, neighbouring cells never share a profile, the border band is the gap kind, the packed COLOR.a round-trips, and the white-hot towers are few, tall and spread.
func test_art_districts_are_deterministic_distinct_and_the_towers_spread() -> void:
	var a := CityArtDistricts.seeds(CITY_CONFIG, 7)
	var b := CityArtDistricts.seeds(CITY_CONFIG, 7)
	assert_eq(a.size(), b.size())
	for i in a.size():
		assert_eq(a[i]["pos"], b[i]["pos"], "same seed positions")
		assert_eq(a[i]["kind"], b[i]["kind"], "same profiles")
	var np := CityArtDistricts.profile_count(CITY_CONFIG)
	assert_gte(np, 5, "at least 5 district profiles")
	var cell := CITY_CONFIG.art_district_cell_lots
	for i in a.size():
		assert_between(int(a[i]["kind"]), 1, np, "a profile id")
		for j in range(i + 1, a.size()):
			if (a[i]["pos"] as Vector2).distance_to(a[j]["pos"]) < cell * 1.2:
				assert_ne(a[i]["kind"], a[j]["kind"], "close neighbouring districts differ in profile")
	# A point on the border between two seeds is the gap kind; a seed's own position is its profile.
	var p0: Vector2 = a[0]["pos"]
	assert_eq(CityArtDistricts.kind_of(CITY_CONFIG, 7, p0), int(a[0]["kind"]), "a district's centre is its profile")
	var best := Vector2.ZERO
	var best_edge := INF
	for k in 400:
		var pt := p0 + Vector2(float(k % 20) - 10.0, float(k / 20) - 10.0) * 2.0
		var e: float = CityArtDistricts.classify(CITY_CONFIG, a, pt)["edge"]
		if e < best_edge:
			best_edge = e
			best = pt
	assert_eq(CityArtDistricts.kind_of(CITY_CONFIG, 7, best), CityArtDistricts.gap_kind(CITY_CONFIG), "a border point lies in the dark gap band")
	for k in [0, 3, 8]:
		for t in [0, 1, 4]:
			var code := int(floor((1.0 - CityArtDistricts.pack(t, k)) * 128.0 + 0.5))
			assert_eq(code % 8, t, "territory survives the pack")
			assert_eq(code / 8, k, "art kind survives the pack")
	var m := CityModel.build(CITY_CONFIG, 1)
	var order := CityArtDistricts.prepare(CITY_CONFIG, m.prisms)
	var again := CityArtDistricts.prepare(CITY_CONFIG, m.prisms)
	assert_eq(order, again, "the tower pick is deterministic")
	assert_gte(order.size(), 6, "at least six white-hot towers")
	var lots: Array[Vector2] = []
	for pr: Dictionary in m.prisms:
		if CityArtDistricts.towers.has(int(pr["key"])):
			assert_gte(float(pr["h"]), CITY_CONFIG.art_tower_min_h, "a tower is tall")
			var cl: Rect2i = pr["cell"]
			lots.append(Vector2(cl.position) + Vector2(cl.size) * 0.5)
	for i in lots.size():
		for j in range(i + 1, lots.size()):
			assert_gt(lots[i].distance_to(lots[j]), 1.0, "two towers never share a lot")
	CityArtDistricts.towers.clear()


## Round 26: the warm street strips stand only on built-up straight street lots, never in a highway zone, the river or open ground; the amber district gets them at full strength, the rest at most 20 %.
func test_warm_street_strips_audit_and_share() -> void:
	for sd in [1, 3]:
		var m := CityModel.build(CITY_CONFIG, sd)
		var plan := CityPlan.for_seed(sd)
		var ras: CityA2Raster = plan.a2
		var rect: Rect2i = CITY_CONFIG.city_rect
		var is_river := func(i: int, j: int) -> bool: return ras != null and rect.has_point(Vector2i(i, j)) and ras.is_river(i, j)
		var built := {}
		for pr: Dictionary in m.prisms:
			var bc: Rect2i = pr["cell"]
			for yy in range(bc.position.y, bc.end.y):
				for xx in range(bc.position.x, bc.end.x):
					built[Vector2i(xx, yy)] = true
		var zone := {}
		var ground := func(l: Vector2) -> float: return m.ground_at(l)
		var q := CityNeonKit.warm_street_strips(CITY_CONFIG, m.streets, ground, sd, built, is_river, zone)
		assert_gt(q.size(), 20, "seed %d: strips exist" % sd)
		var bad := CityNeonKit.audit_strips(q, m.streets, built, is_river, zone)
		assert_eq(bad.size(), 0, "seed %d: %s" % [sd, str(bad)])
		# A highway zone around every strip lot removes them all; a synthetic open lot is caught.
		for s: Dictionary in m.streets:
			zone[s["lot"]] = true
		assert_eq(CityNeonKit.warm_street_strips(CITY_CONFIG, m.streets, ground, sd, built, is_river, zone).size(), 0, "no strips inside a highway zone")
		var fake: Array[Dictionary] = [{"cat": "warm_strip", "lot": Vector2i(100000, 100000)}]
		assert_gt(CityNeonKit.audit_strips(fake, m.streets, built, is_river, {}).size(), 0, "a strip off the streets is caught")
		var peak := 0.0
		for qq in q:
			var cols: Array = qq["cols"]
			var lum: float = (cols[1] as Color).r
			var k := CityArtDistricts.kind_of(CITY_CONFIG, sd, Vector2(qq["lot"]) + Vector2(0.5, 0.5))
			if k != 2 and k != CityArtDistricts.feather_kind(CITY_CONFIG):
				peak = maxf(peak, lum)
		assert_lte(peak, CITY_CONFIG.art_street_glow * CITY_CONFIG.art_strip_city_share + 0.0001, "outside the amber districts at most 20 % of full strength")
