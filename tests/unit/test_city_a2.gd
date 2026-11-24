extends GutTest
## CITY-A2 step 1 (D3), fast tier: the planner city A2 is every generated seed's city. The vendored city_A2.json
## validates (and a broken one does not); same seed -> byte-identical plan and full-city `city.json`; two seeds differ
## inside the same A2 plan; every corporation's HQ rect lies on land inside its own A2 district and is the model's HQ;
## every A2 road inside the city is on the model's streets (or an HQ plaza); every Site has a building; the plan has no
## plan-level problem; the default seed is an A2 city too (step 2). Step 2: the terrain (heights, rails, landmarks) is
## the same after a rebuild from scratch; buildings stand on the ground. The 200-seed sweep and the time budget:
## test_city_a2_sweep.gd.

const CITY_CONFIG := preload("res://content/config/city_config.tres")
const SEED := 1
const SEED_B := 2

var _cfg: CampaignConfigData
var _model: CityModel


func before_all() -> void:
	_cfg = load(CityPlan.FIXED_CONFIG_PATH)
	_model = CityModel.build(CITY_CONFIG, SEED)


func test_a2_file_validates() -> void:
	var a2 := CityPlanA2.shared(_cfg.city_a2_path)
	assert_eq(a2.errors, PackedStringArray(), "city_A2.json validates")
	assert_eq(a2.districts.size(), 7, "seven districts")
	assert_eq(a2.roads.size(), 53, "53 roads")
	var bad := CityPlanA2.validate({"meta": {"version": 2}, "districts": [], "terrain": {}, "roads": [{"id": "r", "class": "lane"}]})
	assert_true(bad.size() >= 4, "a broken plan reports its problems: %s" % ", ".join(bad))


func test_generated_seed_is_the_a2_city() -> void:
	var p := CityPlan.for_seed(SEED)
	assert_eq(p.source(), "a2", "a generated seed is the planner city")
	assert_false(p.fallback, "no fallback: %s" % p.failure)
	assert_eq(CityPlan.for_seed(CityPlan.default_seed()).source(), "a2", "CITY-A2 step 2: the default seed is an A2 city too")


func test_same_seed_gives_a_byte_identical_city() -> void:
	var a := JSON.stringify(CityPlan.generate(SEED, _cfg).to_dict(), "", true)
	var b := JSON.stringify(CityPlan.generate(SEED, _cfg).to_dict(), "", true)
	assert_eq(a, b, "same plan")
	var ja := _export(_model)
	CityPlan.forget_all()
	var again := CityModel.build(CITY_CONFIG, SEED)
	assert_eq(_export(again), ja, "same seed, byte-identical city.json after a rebuild from scratch")
	assert_eq(again.prisms.size(), _model.prisms.size(), "same prisms")


func test_two_seeds_two_cities_in_one_plan() -> void:
	var a := CityPlan.for_seed(SEED)
	var b := CityPlan.for_seed(SEED_B)
	assert_ne(JSON.stringify(a.to_dict()), JSON.stringify(b.to_dict()), "HQ spots or Site headings differ")
	var ra := CityA2Builder.lots_for(a, _cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)
	var rb := CityA2Builder.lots_for(b, _cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)
	assert_ne(ra["kind"], rb["kind"], "the blocks differ")
	for i in range(a.rect.position.x, a.rect.end.x, 7):
		for j in range(a.rect.position.y, a.rect.end.y, 7):
			assert_eq(a.is_water(i, j), b.is_water(i, j), "same coast at %d, %d" % [i, j])
			assert_eq(a.territory_pair(i, j)[0], b.territory_pair(i, j)[0], "same districts at %d, %d" % [i, j])


func test_each_corp_hq_is_inside_its_a2_district() -> void:
	for s in [SEED, SEED_B, 77]:
		var p := CityPlan.for_seed(s)
		var rects := p.hq_rects(NeonCity.HQ_LOTS)
		for id: StringName in [&"halcyon", &"meridian", &"orbital", &"solace", &"rebel_cell"]:
			assert_true(rects.has(id), "seed %d: %s has an HQ" % [s, id])
			var r: Rect2i = rects.get(id, Rect2i())
			var a2_id := &"centre" if id == &"rebel_cell" else id
			var bad := 0
			for j in range(r.position.y, r.end.y):
				for i in range(r.position.x, r.end.x):
					if p.is_water(i, j) or p.a2.district_id(i, j) != a2_id:
						bad += 1
			assert_eq(bad, 0, "seed %d: %s HQ rect %s inside A2 district %s" % [s, id, r, a2_id])
	for id: StringName in _model.hqs:
		assert_eq(_model.hqs[id], CityPlan.for_seed(SEED).hq_rects(NeonCity.HQ_LOTS)[id], "%s: the model's HQ is the plan's" % id)
	assert_false(_model.hqs.has(NeonCity.FIST_TERRITORY), "the Cell has no plaza")


func test_every_a2_road_is_on_the_streets() -> void:
	var have := {}
	for s in _model.streets:
		have[s["lot"]] = true
	for pz in _model.plazas:
		have[pz["lot"]] = true
	var ras := CityPlan.for_seed(SEED).a2
	var roads := 0
	for id: StringName in ras.road_lots:
		var missing := 0
		var inside := 0
		for l: Vector2i in ras.road_lots[id]:
			if CITY_CONFIG.city_rect.has_point(l):
				inside += 1
				if not have.has(l):
					missing += 1
		if inside > 0:
			roads += 1
		assert_eq(missing, 0, "road %s: every lot inside the city is a street" % id)
	assert_eq(roads, ras.a2.roads.size(), "every A2 road crosses the city")


func test_sites_stand_on_buildings_and_the_plan_is_clean() -> void:
	var corps := CityGenFixture.corps()
	assert_eq(CityGenFixture.plan_problems(CityPlan.for_seed(SEED), corps), PackedStringArray(), "plan problems")
	assert_eq(CityGenFixture.full_city_problems(_model, corps), PackedStringArray(), "full-city problems")


func test_layout_draws_no_global_rng() -> void:
	seed(12345)
	var before := randi()
	seed(12345)
	CityA2Builder.forget()
	CityA2Builder.make_plan(SEED_B, _cfg, CITY_CONFIG.city_rect, [&"halcyon", &"rebel_cell"], NeonCity.FIST_TERRITORY,
		NeonCity.HQ_LOTS, CityPlan.site_frame(), NeonCity.BORDER_BLEND, CITY_CONFIG.lot_bu)
	CityA2Builder.lots_for(CityPlan.for_seed(SEED_B), _cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)
	assert_eq(randi(), before, "the global RNG did not advance")


## CITY-A2 step 2: the terrain is a pure function of the A2 file and the config (two fresh builds agree to the bit), A2's
## hills rise where the file puts them (the Panopticon's hill, 247 m -> about 12 BU), the water stays at sea level, and the
## mountains rise past the outer ring.
func test_terrain_is_deterministic_and_follows_a2() -> void:
	var cc: CityConfig = CITY_CONFIG
	var ras := CityA2Builder.raster(_cfg, cc.city_rect, NeonCity.BORDER_BLEND)
	var a := CityA2Terrain.make(ras, _cfg, cc.city_rect, cc.lot_bu)
	var b := CityA2Terrain.make(ras, _cfg, cc.city_rect, cc.lot_bu)
	assert_eq(a.fine, b.fine, "same fine grid")
	assert_eq(a.coarse, b.coarse, "same coarse grid")
	var hill := ras.lot_of(Vector2(700.0, 5900.0))
	var want := 247.0 * cc.lot_bu / _cfg.city_a2_metres_per_lot * _cfg.city_a2_hill_exag
	assert_between(a.height_at(hill.x, hill.y), want, want * 1.5, "the Panopticon's hill")
	var wet := 0
	for j in range(cc.city_rect.position.y, cc.city_rect.end.y, 3):
		for i in range(cc.city_rect.position.x, cc.city_rect.end.x, 3):
			if ras.is_water(i, j) and ras.water[ras.index(i, j)] == CityA2Raster.SEA and a.lot_height(i, j) > 0.0:
				wet += 1
	assert_eq(wet, 0, "the sea lots are at sea level")
	var top := 0.0
	for k in a.coarse.size():
		top = maxf(top, a.coarse[k])
	assert_gt(top, _cfg.bu(_cfg.city_a2_foot_h), "mountains past the outer ring")
	assert_almost_eq(CityPlan.for_seed(SEED).ground_at(hill.x, hill.y), a.height_at(hill.x, hill.y), 0.0001, "the plan's ground")


## CITY-A2 step 2: every building stands on the ground (its "ground" is its cell's lowest corner, its base on it); city.json
## keeps parts relative to that ground and carries it; a screen pick lands on the terrain.
func test_buildings_and_picks_follow_the_ground() -> void:
	var t := CityPlan.for_seed(SEED).terrain
	var off := 0
	var raised := 0
	# LOOK L5 (designer 2026-10-20): in the drowned quarter `city_a2_sink_share` of the buildings stand sunk, their base
	# up to `city_a2_sink_m`.y under the ground.
	var ras := CityPlan.for_seed(SEED).a2
	var sink_max: float = _cfg.bu(_cfg.city_a2_sink_m.y) if _cfg.city_a2_sink_share > 0.0 else 0.0
	for pr: Dictionary in _model.prisms:
		var g := t.cell_ground(pr["cell"])
		var floor_y := g - 0.0001
		var c: Rect2i = pr["cell"]
		if sink_max > 0.0 and not ras.a2.drowned.is_empty() \
				and Geometry2D.is_point_in_polygon(ras.metres_of(Vector2(c.get_center())), ras.a2.drowned):
			floor_y -= sink_max
		if absf(float(pr["ground"]) - g) > 0.0001 or float(pr["y0"]) < floor_y:
			off += 1
		if g > 1.0:
			raised += 1
	assert_eq(off, 0, "every prism on its cell's ground")
	assert_gt(raised, 100, "the hills lift buildings")
	var doc: Dictionary = JSON.parse_string(_export(_model))
	var by_bid := {}
	for b: Dictionary in doc["buildings"]:
		by_bid[b["bid"]] = b
	for pr: Dictionary in _model.prisms.slice(0, 200):
		var cell: Rect2i = pr["cell"]
		var bid := "hq:%s" % pr["terr"] if bool(pr["hq"]) else "%d:%d" % [cell.position.x, cell.position.y]
		assert_almost_eq(float(by_bid[bid]["ground"]), float(pr["ground"]), 0.0001, bid)
		assert_true(float(by_bid[bid]["parts"][0]["z0"]) < float(pr["y0"]) + 0.0001, "%s: z0 relative" % bid)
	var cam := CityIsoCamera.for_view(CITY_CONFIG, "grid", Vector2(1920, 1080))
	var hill := CityPlan.for_seed(SEED).a2.lot_of(Vector2(700.0, 5900.0))
	cam.target = CityIsoCamera.lot_to_world(CITY_CONFIG, hill, t.height_at(hill.x, hill.y))
	var g := _model.ground_point(cam, Vector2(960, 540))
	var l := CityIsoCamera.world_to_lot(CITY_CONFIG, g)
	assert_almost_eq(g.y, t.height_at(l.x, l.y), 0.05, "the pick lands on the hill")


## CITY-A2 step 2: the features (roads by class, rails and stations, walls and checkpoints, port, drowned quarter,
## undercity entrances) come from the plan alone: two builds give the same vertices; every part is there; tunnels stay
## under ground and the walls open at their gates; every deck vertex stands at or over the ground.
func test_features_are_deterministic_and_complete() -> void:
	var plan := CityPlan.for_seed(SEED)
	var a := CityA2Features.build(CITY_CONFIG, plan)
	var b := CityA2Features.build(CITY_CONFIG, plan)
	for k: String in CityA2Features.ORDER:
		var pa: Dictionary = a["parts"][k]
		if k in ["rails", "rail_glow", "stations"] and not CITY_CONFIG.a2_rails_draw:
			assert_eq(int(pa["quads"]), 0, "rails not drawn")
			continue
		if k == "walls":
			assert_eq(int(pa["quads"]), 0, "round 35: the wall routes draw as highways (roads / road_glow / hwy_light / pillars) or nothing, never as walls")
			continue
		if k == "walls" and not CITY_CONFIG.a2_walls_draw:
			assert_eq(int(pa["quads"]), 0, "district walls are not drawn")
			continue
		if k == "ramps" and CITY_CONFIG.interchange_on and CITY_CONFIG.hide_plan_ramps:
			# The plan's ground ramp stubs are hidden under the round-10 flyovers: either they are drawn or the flyovers replace them.
			if not CITY_CONFIG.plan_ramps_on:
				assert_eq(int(pa["quads"]), 0, "plan ramps hidden")  # round 37: with plan_ramps_on the plan ramps that land on road lots are drawn
			assert_gt(int(a["parts"]["flyovers"]["quads"]), 0, "ramps replaced by flyovers")
			continue
		assert_gt(int(pa["quads"]), 0, "%s drawn" % k)
		assert_eq(int(pa["quads"]), int(b["parts"][k]["quads"]), "%s: same count" % k)
		if pa["mesh"] != null:
			assert_eq((pa["mesh"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX],
				(b["parts"][k]["mesh"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX], "%s: same vertices" % k)
	assert_gt(int(a["hidden"]), 0, "tunnel stretches are not drawn")
	assert_gt(int(a["gates"]), 0, "the walls open at their gates")
	var below := 0
	var verts: PackedVector3Array = (a["parts"]["roads"]["mesh"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for k in range(0, verts.size(), 7):
		var l := CityIsoCamera.world_to_lot(CITY_CONFIG, verts[k])
		if verts[k].y < plan.ground_at(l.x, l.y) - 0.001:
			below += 1
	assert_eq(below, 0, "road decks stand on the ground")


func _export(m: CityModel) -> String:
	return JSON.stringify(NetrunArtExport.city_json(m.city_seed, CITY_CONFIG.lot_bu, CITY_CONFIG.district_centre, m.prisms, m.streets,
		m.plazas, m.hqs, m.city_sections()), "", true)


## CITY-A2 r2: the land is one surface: no step where the raster's fine heights meet the coarse land, the land mesh and
## the chunks' ground share the city edge's corners, and the land mesh leaves the city rect to the chunks.
func test_the_land_is_one_surface_with_the_city() -> void:
	var cc: CityConfig = CITY_CONFIG
	var t := CityPlan.for_seed(SEED).terrain
	var fr := t.fine_rect
	var step := 0.0
	for i in range(fr.position.x, fr.end.x + 1):
		for y: int in [fr.position.y, fr.end.y]:
			step = maxf(step, absf(t.height_at(i, y - 0.001) - t.height_at(i, y + 0.001)))
	for j in range(fr.position.y, fr.end.y + 1):
		for x: int in [fr.position.x, fr.end.x]:
			step = maxf(step, absf(t.height_at(x - 0.001, j) - t.height_at(x + 0.001, j)))
	# PG0: the slope per lot grows with the lot (x retune_k), so the tolerance does.
	assert_lt(step, 0.05 * cc.scale.retune_k(), "no step at the raster's edge (largest %.3f BU over 0.002 lots)" % step)
	var mesh := CityMeshKit.land_mesh(cc, t, cc.city_rect)
	assert_not_null(mesh, "land past the city")
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var inside := 0
	var edge := 0
	var off_edge := 0
	var r := cc.city_rect
	for v in verts:
		var l := CityIsoCamera.world_to_lot(cc, v)
		if l.x > r.position.x + 0.01 and l.x < r.end.x - 0.01 and l.y > r.position.y + 0.01 and l.y < r.end.y - 0.01:
			inside += 1
		elif (is_equal_approx(l.x, r.position.x) or is_equal_approx(l.y, r.position.y)) and r.grow(1).has_point(Vector2i(l.round())):
			edge += 1
			if absf(v.y - (CityMeshKit.shore_h(cc, t, int(roundf(l.x)), int(roundf(l.y))) - 0.02)) > 0.0005:  # G1: the visual ground's beach is smoothed (shore_h), the same on the chunks' corners
				off_edge += 1
	assert_eq(inside, 0, "the chunks draw the city rect's ground")
	assert_gt(edge, 0, "the land meets the city edge")
	assert_eq(off_edge, 0, "on the chunks' own corners (the ground's height there)")


## CITY-A2 r2: the sea follows A2's coast out to the land's extent: the terrain's water inside the raster is the raster's,
## and past it the coarse grid's (A2's ocean polygon, its edge carried on), so the sea mesh covers the whole extent.
func test_the_sea_follows_the_coast_to_the_extent() -> void:
	var p := CityPlan.for_seed(SEED)
	var t := p.terrain
	for j in range(t.fine_rect.position.y, t.fine_rect.end.y, 7):
		for i in range(t.fine_rect.position.x, t.fine_rect.end.x, 7):
			assert_eq(t.is_water_at(i + 0.5, j + 0.5), p.a2.is_water(i, j), "lot %d,%d" % [i, j])
	var past_wet := 0
	var past_dry := 0
	for j in range(t.coarse_rect.position.y, t.coarse_rect.end.y, 9):
		for i in range(t.coarse_rect.position.x, t.coarse_rect.end.x, 9):
			if t.fine_rect.has_point(Vector2i(i, j)):
				continue
			if t.is_water_at(i + 0.5, j + 0.5):
				past_wet += 1
			else:
				past_dry += 1
	assert_gt(past_wet, 0, "sea past the raster")
	assert_gt(past_dry, 0, "land wraps round past the raster")
	var sea := MeshBlueprint.realize(CityWater._sea_mesh(CITY_CONFIG, p)) as ArrayMesh
	assert_gte(sea.get_aabb().size.x, float(t.coarse_rect.size.x - 2 * t.step) * CITY_CONFIG.lot_bu, "the sea spans the land's extent")


## CITY-A2 r2 (art-pass zoning): no building on ground over the build height or slope, none in an elevated road's
## corridor, the sprawl thins past the outer ring, and every Site keeps its buildings; deterministic.
func test_open_land_corridors_and_sprawl() -> void:
	var p := CityPlan.for_seed(SEED)
	var t := p.terrain
	var lots := CityA2Builder.lots_for(p, _cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)
	var R: Rect2i = lots["rect"]
	var kind: PackedByteArray = lots["kind"]
	var zone := CityA2Builder._site_zone(p, _cfg.city_a2_sprawl_site_keep)
	var bad := 0
	var bare := 0
	var past_built := 0
	var past := 0
	for k in kind.size():
		var l := Vector2i(R.position.x + k % R.size.x, R.position.y + k / R.size.x)
		var c := Vector2(l) + Vector2(0.5, 0.5)
		if kind[k] == CityA2Builder.K_BARE:
			bare += 1
		if kind[k] != CityA2Builder.K_BUILDING:
			continue
		var steep := t.height_at(c.x, c.y) > _cfg.bu(_cfg.city_a2_max_build_h) or t.slope_at(c.x, c.y) > _cfg.city_a2_max_build_slope
		# COV2 (designer 2026-11-23, "Every remaining green or open lot inside the city (hillside and steep ground inside the ring ...)
		# gets buildings"; city_a2_ring_builds_steep): only steep ground past the outer ring stays open
		var in_ring := _cfg.city_a2_ring_builds_steep and t.outside_ring(c.x, c.y) <= 0.0
		if steep and not in_ring and not CityA2Builder._near_site(p, l):
			bad += 1
		if t.outside_ring(c.x, c.y) > _cfg.city_a2_sprawl_fade.y + _cfg.city_a2_edge_noise:
			past += 1
			if not zone.has(l):
				past_built += 1
	assert_eq(bad, 0, "no building on high or steep ground past the ring")
	assert_gt(bare, 0, "open land")
	assert_eq(past_built, 0, "no sprawl far past the outer ring")
	var ring_lots: Array = p.a2.road_lots.get(&"road_000", p.a2.road_lots.get("road_000", []))
	assert_gt(ring_lots.size(), 0, "R1's lots")
	# DENSE1: the clearing is the deck's own footprint plus a small clearance (`city_a2_corridor_m`), no longer a lot ring round the road's
	# lots, so a building may stand on a lot beside a deck. What stays: no building lot touches a ring / motorway / truck deck's footprint
	# (half DECK_HALF_M each side of the polyline; the piers stand on that line), a Site's own neighbourhood aside.
	# COV2 (designer 2026-11-23, "roads ... removing only the buildings they cross"): the deck clips by its own footprint, so a lot under
	# a deck keeps buildings beside it; the check reads the building footprints, not the lot squares
	assert_eq(_buildings_under_decks(p, lots), [] as Array[Vector2i], "the ring's deck runs over open ground: no building on a deck or its piers")
	for l: Vector2i in p.a2_sites:
		var built := CityGenFixture.site_has_building(CityA2Builder.lots_for(p, _cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0), l, CITY_CONFIG.art_site_bid_reach_lots)
		assert_true(built, "Site %s keeps a building (surface or underground)" % l)
	CityA2Builder.forget()
	var again := CityA2Builder.lots_for(p, _cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0)
	assert_eq(again["kind"], kind, "the same lots again")


const DECK_HALF_M := 20.0  # the elevated roads are 40 m wide (plan metres)


## DENSE1: the building lots (a Site's neighbourhood aside) touching a highway deck's footprint. COV2: by each ground-standing building's
## footprint (CityParcels.seg_poly_dist), not its home lot's square: the record's home lot, one per lot.
func _buildings_under_decks(p: CityPlan, lots: Dictionary) -> Array[Vector2i]:
	var half := DECK_HALF_M / p.a2.metres_per_lot
	var segs: Array = []
	for cor: Dictionary in CityA2Corridors.polylines(p, CITY_CONFIG):
		if cor["class"] != &"highway":
			continue
		var pts: PackedVector2Array = cor["points"]
		for s in pts.size() - 1:
			segs.append([pts[s], pts[s + 1]])
	var bad: Array[Vector2i] = []
	for rec: Dictionary in lots["cells"]:
		if rec.has("underground"):
			continue
		var l: Vector2i = (rec["cell"] as Rect2i).position
		if CityA2Builder._near_site(p, l) or bad.has(l):
			continue
		for e: Dictionary in rec["extrusions"]:
			if float(e["z0"]) > 0.0:
				continue
			var base: PackedVector2Array = e["base"]
			var c := Vector2.ZERO
			for q in base:
				c += q / float(base.size())
			var hit := false
			for sg: Array in segs:
				var a: Vector2 = sg[0]
				var b: Vector2 = sg[1]
				if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) > half + 3.0:
					continue
				if CityParcels.seg_poly_dist(a, b, base) < half:
					hit = true
					break
			if hit:
				bad.append(l)
				break
	return bad


## DENSE3: an elevated road (ring / motorway / truck) takes exactly the raster lots whose square lies within the deck's half width
## (`city_a2_road_half_m`) of its polyline: no lot the deck does not touch is a road lot, and every lot it touches is (the polyline is
## walked in lot space, so a lot grazed at the corner counts too).
func test_elevated_road_raster_is_the_deck_footprint() -> void:
	var p := CityPlan.for_seed(SEED)
	var ras := p.a2
	var half := float(_cfg.city_a2_road_half_m[&"ring"]) / ras.metres_per_lot
	var checked := 0
	for rd: Dictionary in ras.a2.roads:
		if not _cfg.city_a2_road_half_m.has(rd["class"]) or not ras.road_lots.has(rd["id"]):
			continue
		var pts := PackedVector2Array()
		for m: Vector2 in rd["polyline"]:
			pts.append(ras.lot_of(m))
		var on_road := {}
		for l: Vector2i in ras.road_lots[rd["id"]]:
			on_road[l] = true
		var far := 0
		for l: Vector2i in on_road:
			var d := INF
			for s in pts.size() - 1:
				d = minf(d, CityA2Corridors.seg_square_dist(pts[s], pts[s + 1], l.x, l.y))
			# the corner lot that keeps a diagonal run 4-connected sits up to one lot's diagonal off the line
			if d > half and d > 0.75:
				far += 1
		assert_eq(far, 0, "road %s: no raster lot beyond the deck footprint (and a diagonal's corner lot)" % rd["id"])
		var touched := 0
		var missing := 0
		for s in pts.size() - 1:
			var a := pts[s]
			var b := pts[s + 1]
			for j in range(floori(minf(a.y, b.y)) - 1, floori(maxf(a.y, b.y)) + 2):
				for i in range(floori(minf(a.x, b.x)) - 1, floori(maxf(a.x, b.x)) + 2):
					if ras.rect.has_point(Vector2i(i, j)) and CityA2Corridors.seg_square_dist(a, b, i, j) < half - 0.02:
						touched += 1
						if not on_road.has(Vector2i(i, j)):
							missing += 1
		assert_eq(missing, 0, "road %s: every lot the deck covers is a road lot" % rd["id"])
		checked += touched
	assert_gt(checked, 0, "elevated roads checked")


## Placement audit (round 16): highway traffic dashes ride their deck. Every road_glow vertex is either at street level (under 1 BU, the avenue lines) or at or over the lowest elevated deck lift: nothing floats between the ground and a deck.
func test_highway_traffic_dashes_ride_the_deck() -> void:
	var plan := CityPlan.for_seed(SEED)
	var built := CityA2Features.build(CITY_CONFIG, plan)
	var mesh: ArrayMesh = built["parts"]["road_glow"]["mesh"]
	var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var min_lift := 1e9
	for k in CITY_CONFIG.a2_road_lift:
		var lv: Variant = CITY_CONFIG.a2_road_lift[k]
		var f := minf((lv as Vector2).x, (lv as Vector2).y) if lv is Vector2 else float(lv)
		if f >= CITY_CONFIG.a2_pillar_from:
			min_lift = minf(min_lift, f)
	for id in CITY_CONFIG.a2_road_lift_ids:
		min_lift = minf(min_lift, float(CITY_CONFIG.a2_road_lift_ids[id]))
	var floating := 0
	for p in v:
		var lp := CityIsoCamera.world_to_lot(CITY_CONFIG, p)
		var above := p.y - plan.terrain.height_at(lp.x, lp.y)
		if above > 1.0 and above < min_lift - 0.5:
			floating += 1
	assert_eq(floating, 0, "no road glow or dash floats between the ground and the lowest deck (%.1f BU over the terrain)" % min_lift)


## Round 19: the rails and stations are hidden (A-106 not landed), and the highway lights (lit streams, deck edges, glow) ride the decks like the dashes did: nothing floats between the ground and the lowest deck.
func test_rails_hidden_and_highway_lights_ride_the_deck() -> void:
	assert_false(CITY_CONFIG.a2_rails_draw, "rails and stations are not drawn until the plan's rail is rerouted")
	var plan := CityPlan.for_seed(SEED)
	var built := CityA2Features.build(CITY_CONFIG, plan)
	var min_lift := 1e9
	for k in CITY_CONFIG.a2_road_lift:
		var lv: Variant = CITY_CONFIG.a2_road_lift[k]
		var f := minf((lv as Vector2).x, (lv as Vector2).y) if lv is Vector2 else float(lv)
		if f >= CITY_CONFIG.a2_pillar_from:
			min_lift = minf(min_lift, f)
	for id in CITY_CONFIG.a2_road_lift_ids:
		min_lift = minf(min_lift, float(CITY_CONFIG.a2_road_lift_ids[id]))
	for part in ["hwy_light"]:
		var pa: Dictionary = built["parts"][part]
		assert_gt(int(pa["quads"]), 100, "%s drawn" % part)
		var v: PackedVector3Array = (pa["mesh"] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var floating := 0
		for p in v:
			var lp := CityIsoCamera.world_to_lot(CITY_CONFIG, p)
			var above := p.y - plan.terrain.height_at(lp.x, lp.y)
			if above > 1.0 and above < min_lift - 0.5:
				floating += 1
		assert_eq(floating, 0, "%s: nothing floats between the ground and the lowest deck" % part)
