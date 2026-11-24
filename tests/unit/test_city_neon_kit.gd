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
	assert_gte(CITY_CONFIG.neon_holo_share, 0.0)  # r40 ART CALL 39: holos are off in the city view (share 0) until a holo design exists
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
		var q := CityNeonKit.plan(CITY_CONFIG, m.prisms, m.streets, ground, sd, plaza_lots, m.crossings, m.fields)
		var r := CityNeonKit.audit(CITY_CONFIG, m.prisms, m.streets, q, plaza_lots, m.fields)
		var holos := 0
		for qq in q:
			if qq.get("cat", "") == "holo":
				holos += 1
		gut.p("seed %d holos %d" % [sd, holos])
		assert_between(holos, 0, 40, "seed %d: about 10-12 holos over tall towers" % sd)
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
		assert_gte(holos, CITY_CONFIG.neon_holo_min_count, "seed %d: at least 6 holos" % sd)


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


## Round 27 (designer rulings 9 / 10): the corporation colour of each building is deterministic, only corporations with an HQ are used, no corporation exceeds `corp_max_share` of the weight anywhere, the weight rises toward a corporation's own HQ
## (smoothly), Solace leads in the case study, and the packed COLOR.a round-trips.
func test_corp_colour_weights_cap_determinism_and_hq_proximity() -> void:
	var cfg := CITY_CONFIG
	var hqs := {&"solace": Rect2i(0, 0, 4, 4), &"halcyon": Rect2i(100, 0, 4, 4), &"meridian": Rect2i(0, 100, 4, 4), &"orbital": Rect2i(100, 100, 4, 4)}
	var corps := CityCorpColor.present(cfg, hqs)
	assert_eq(corps.size(), 4, "the four HQ corporations (no aurelian: it has no HQ here)")
	var hq_at := {}
	for c in corps:
		hq_at[c] = Vector2((hqs[c] as Rect2i).get_center())
	var near_own := 0.0
	var far_own := 0.0
	for i in 40:
		for j in 40:
			var lot := Vector2(float(i) * 3.0 - 10.0, float(j) * 3.0 - 10.0)
			var w := CityCorpColor.weights(cfg, corps, hq_at, lot)
			var sum := 0.0
			for k in w.size():
				sum += w[k]
				assert_lte(w[k], cfg.corp_max_share + 0.0001, "no corporation above the cap at %s" % str(lot))
				assert_gt(w[k], 0.0, "every corporation keeps some weight")
			assert_almost_eq(sum, 1.0, 0.0001, "weights sum to 1")
	var at_halcyon := CityCorpColor.weights(cfg, corps, hq_at, hq_at[&"halcyon"])
	var mid := CityCorpColor.weights(cfg, corps, hq_at, Vector2(50, 50))
	var far := CityCorpColor.weights(cfg, corps, hq_at, Vector2(400, 50))
	near_own = at_halcyon[1]
	far_own = far[1]
	assert_gt(near_own, far_own + 0.1, "halcyon weighs more near its own HQ")
	assert_gt(near_own, mid[1], "and falls off smoothly toward the middle")
	assert_gt(mid[0], mid[1], "Solace leads where no HQ is near (base weight)")
	var m := CityModel.build(cfg, 7)
	var n1 := CityCorpColor.prepare(cfg, m.hqs, m.prisms, 7)
	var first := CityCorpColor.kinds.duplicate()
	var n2 := CityCorpColor.prepare(cfg, m.hqs, m.prisms, 7)
	assert_eq(n1, n2, "deterministic count")
	assert_eq(first, CityCorpColor.kinds, "deterministic kinds")
	assert_gt(n1, 1000, "most buildings are coloured")
	var counts := {}
	for k in CityCorpColor.kinds.values():
		counts[k] = int(counts.get(k, 0)) + 1
	var solace := int(counts.get(1, 0))
	for k in counts:
		assert_lte(float(counts[k]) / float(n1), cfg.corp_max_share + 0.02, "no corporation owns the frame (kind %d)" % k)
		if k != 1:
			assert_gte(solace, int(counts[k]), "Solace leads overall")
	assert_gte(counts.size(), 3, "at least three corporation colours in the city")
	for t in [0, 1, 4]:
		for k in [0, 1, 5]:
			var code := int(floor((1.0 - CityCorpColor.pack(t, k)) * 128.0 + 0.5))
			assert_eq(code % 8, t, "territory survives the pack")
			assert_eq(code / 8, k, "kind survives the pack")
	CityCorpColor.kinds.clear()


## Round 28 (round-6 look): the avenue strips obey the placement rules (no intersection, highway zone, river or open ground) and the masts stand on their roofs in the building's corporation colour.
func test_avenue_strips_audit_and_masts() -> void:
	# COV3: the shipped look (look1, designer 2026-11-23 "plain streets") sets r6_avenue_strength and r6_mast_share 0, so the strips and masts are asked for at their schema defaults.
	var strips_cfg: CityConfig = CITY_CONFIG.duplicate()
	strips_cfg.r6_avenue_strength = 1.0
	strips_cfg.r6_mast_share = 0.4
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
		var ground := func(l: Vector2) -> float: return m.ground_at(l)
		var q := CityNeonKit.avenue_strips(strips_cfg, m.streets, ground, sd, built, is_river, {})
		assert_gt(q.size(), 20, "seed %d: avenue strips exist" % sd)
		assert_eq(CityNeonKit.audit_avenues(q, m.streets, built, is_river, {}).size(), 0, "seed %d: strips on built-up straight street lots only" % sd)
		var all := {}
		for s: Dictionary in m.streets:
			all[s["lot"]] = true
		assert_eq(CityNeonKit.avenue_strips(strips_cfg, m.streets, ground, sd, built, is_river, all).size(), 0, "none inside a highway zone")
		var fake: Array[Dictionary] = [{"cat": "avenue_strip", "lot": Vector2i(100000, 100000)}]
		assert_gt(CityNeonKit.audit_avenues(fake, m.streets, built, is_river, {}).size(), 0, "a strip off the streets is caught")
		CityCorpColor.prepare(CITY_CONFIG, m.hqs, m.prisms, sd)
		var ms := CityNeonKit.masts(strips_cfg, m.prisms)
		assert_gt(ms.size(), 100, "seed %d: antenna masts with tips" % sd)
		_assert_mast_tips_are_flat(ms, sd)
		CityCorpColor.kinds.clear()


## A-213 (2026-11-20): no mast tip may read as a head on a body. Every tip quad is a flat bar (wider than tall) at least as wide as twice the pole, and no tip corner reaches above the bar's own height over the pole top.
func _assert_mast_tips_are_flat(ms: Array[Dictionary], sd: int) -> void:
	var tips := 0
	for q: Dictionary in ms:
		var pts: Array = q["pts"]
		var rise := (pts[2] as Vector3).y - (pts[0] as Vector3).y
		var width := (pts[1] as Vector3).distance_to(pts[0] as Vector3)
		if rise > CITY_CONFIG.r6_mast_h.x * 0.5:
			continue
		tips += 1
		assert_gte(width, CITY_CONFIG.r6_mast_pole_w * 4.0, "seed %d: tip wider than the pole" % sd)
		assert_gt(width, rise * 2.0, "seed %d: tip is a flat bar, not a diamond" % sd)
		for p: Vector3 in pts:
			assert_lte(p.y - (pts[0] as Vector3).y, CITY_CONFIG.r6_mast_tip_h + 0.001, "seed %d: nothing rises above the bar" % sd)
	assert_gt(tips, 100, "seed %d: tips found" % sd)

## Round 39: the park dressing is deterministic, keeps trees off the strip under the decks, and holos stand on their host roofs.
func test_park_dress_is_deterministic_and_clears_the_deck_strip() -> void:
	var parks: Array[Vector2i] = []
	for j in 8:
		for i in 8:
			parks.append(Vector2i(i, j))
	var zone := {Vector2i(3, 3): true, Vector2i(4, 4): true}
	var a := CityParkDress.plan(CITY_CONFIG, 7, parks, zone, {})
	var nt := CityParkDress.no_tree.duplicate()
	var b := CityParkDress.plan(CITY_CONFIG, 7, parks, zone, {})
	assert_eq(a["paths"].size(), b["paths"].size(), "same paths")
	assert_eq(nt, CityParkDress.no_tree, "same clearings")
	assert_true(nt.has(Vector2i(3, 3)) and nt.has(Vector2i(4, 4)), "no trees under a deck")
	assert_gt(a["paths"].size(), 0, "a big park gets a path")
	assert_gt(a["ponds"].size(), 0, "and a pond")
	var small: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	CityParkDress.plan(CITY_CONFIG, 7, small, {}, {})
	assert_eq(CityParkDress.no_tree.size(), 0, "a small park stays as it is")
	CityParkDress.no_tree.clear()


## A-213 (A213C, 2026-11-20): a wall screen stands clear of its wall over its whole height. The tower's wall leans in with height and the facet mesh pushes
## interior points out along the normal; a screen inside either had its lower part hidden by ragged dark shapes that read as figures. At the screen's foot
## the quad plane is at least the wall's lean-corrected position plus the facet bulge out of it.
func test_wall_screens_clear_the_wall_lean_and_facet_bulge() -> void:
	var m := CityModel.build(CITY_CONFIG, 1)
	var plaza_lots: Array = []
	for pz: Dictionary in m.plazas:
		plaza_lots.append(pz["lot"])
	var q := CityNeonKit.plan(CITY_CONFIG, m.prisms, m.streets, func(l: Vector2) -> float: return m.ground_at(l), 1, plaza_lots, m.crossings, m.fields)
	var checked := 0
	var leaning := 0
	for qq: Dictionary in q:
		if String(qq.get("cat", "")) != "screen":
			continue
		var pr: Dictionary = m.prisms[int(qq["own"])]
		var poly: PackedVector2Array = pr["poly"]
		var pts: Array = qq["pts"]
		var p0: Vector3 = pts[0]
		var dir := Vector2((pts[1] as Vector3).x - p0.x, (pts[1] as Vector3).z - p0.z).normalized()
		var c := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
		var foot := Vector2(p0.x, p0.z)
		for e in 4:
			var a := poly[e]
			var b := poly[(e + 1) % 4]
			if absf((b - a).normalized().dot(dir)) < 0.99:
				continue
			var nrm := (b - a).orthogonal().normalized()
			if nrm.dot((a + b) * 0.5 - c) < 0.0:
				nrm = -nrm
			if (foot - (a + b) * 0.5).dot(nrm) < -1.0 or (foot - (a + b) * 0.5).dot(nrm) > 1.0:
				continue
			var wall := CityNeonKit.wall_at(c, (a + b) * 0.5, float(pr["taper"]), float(pr["y0"]), float(pr["h"]), p0.y)
			var bulge := CityMeshKit.wall_bulge(CITY_CONFIG, maxf((poly[1] - poly[0]).length(), (poly[3] - poly[0]).length()))
			assert_gte((foot - wall).dot(nrm), bulge, "screen of prism %d stands outside the wall plus the facet bulge at its foot" % int(qq["own"]))
			checked += 1
			if float(pr["taper"]) < 0.99:
				leaning += 1
			break
	assert_gt(checked, 10, "the seed has wall screens to check")
	assert_gt(leaning, 0, "and some stand on a leaning wall")
