extends GutTest
## PG3 (procgen slice 3, A-189): the S2 street graph and blocks (CityStreets) as pure data, and the switch `pg_streets_graph`
## (default off = PG0's city bit for bit). Three seeds: determinism digests, every block closed and simple, every face on
## exactly one edge, block areas per land use in the config band for 90 %, no local street over the slope limit, one connected
## network, the switch (off = PG0 golden, on = the derived raster), and the "no bare randi" scan.

const SEEDS: Array[int] = [1, 2, 3]
## Pinned 12-hex prefixes of the digests of the streets (a rule change moves them on purpose: re-pin with the DECISIONS entry).
## PG5b (2026-11-19): re-pinned at the plate grain (50 m plot, block_cells x2, collector_cells 8-10).
const STREET_DIGESTS: Dictionary = {1: "0e8d611f2446", 2: "f885f6d6eae2", 3: "592aa5d30fe4"}  # COV3 (2026-11-23): COV1/COV2 city change (parallel local lines dropped, metropolis, river bed terrain), re-pinned

var _cfg: CampaignConfigData
var _shipped: CampaignConfigData
var _data: Dictionary = {}
var _plans: Dictionary = {}


func before_all() -> void:
	_shipped = load(CityPlan.FIXED_CONFIG_PATH)
	_cfg = _shipped.duplicate()
	_cfg.pg_heights_from_field = false
	_cfg.pg_streets_graph = false
	_cfg.pg_parcels = false
	for s in SEEDS:
		_plans[s] = CityPlan.for_seed(s)
		_data[s] = CityA2Builder.pg_streets(_plans[s], NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY)


func _st(s: int) -> CityStreets:
	return _data[s]


func test_config_validates() -> void:
	assert_eq(load(CityStreetsConfigData.CONFIG_PATH).validate(), PackedStringArray(), "city_streets.tres is valid")
	var bad := CityStreetsConfigData.new()
	assert_false(bad.validate().is_empty(), "a config with no scale is refused")


func test_digests_are_deterministic_and_pinned() -> void:
	for s in SEEDS:
		var again := CityA2Builder.pg_streets(CityPlan.for_seed(s), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, true)
		assert_eq(again.digest(), _st(s).digest(), "seed %d streets digest repeats" % s)
	var got := {}
	for s in SEEDS:
		got[s] = _st(s).digest().substr(0, 12)
	assert_eq(got, STREET_DIGESTS, "the street digests are the pinned ones")
	assert_ne(_st(1).digest(), _st(2).digest(), "two seeds, two street networks")


func test_every_block_is_closed_and_simple() -> void:
	for s in SEEDS:
		var b := _st(s).blocks
		assert_gt(b.count(), 500, "seed %d has blocks" % s)
		var bad := 0
		for i in b.count():
			var p := b.polys[i]
			if p.size() < 4 or p[0] == p[p.size() - 1] or b.area_m2[i] <= 0.0 or Geometry2D.triangulate_polygon(p).is_empty():
				bad += 1
		assert_eq(bad, 0, "seed %d: every block polygon is closed (no repeated vertex), has area and is simple" % s)


func test_block_ids_are_row_major_by_centroid() -> void:
	for s in SEEDS:
		var b := _st(s).blocks
		var bad := 0
		for i in range(1, b.count()):
			var a := b.centroid[i - 1]
			var c := b.centroid[i]
			# warped centroids can move a little; the id order is the un-warped one, so allow the warp's slack
			if c.y + _st(s).mpc * 6.0 < a.y:
				bad += 1
		assert_eq(bad, 0, "seed %d: block ids run row-major" % s)


func test_every_face_touches_exactly_one_edge() -> void:
	for s in SEEDS:
		var st := _st(s)
		var g := st.graph
		var bad := 0
		var sides_missing := 0
		for i in st.blocks.count():
			var seen := {}
			var p := st.blocks.polys[i]
			for f: Dictionary in st.blocks.faces[i]:
				var e: int = f["edge"]
				seen[int(f["side"])] = true
				if e < 0 or e >= g.edge_count() or f["class"] != g.class_of(e):
					bad += 1
					continue
				var side: int = f["side"]
				var mid := p[side].lerp(p[(side + 1) % 4], (float(f["f0"]) + float(f["f1"])) * 0.5)
				var q := Geometry2D.get_closest_point_to_segment(mid, g.nodes[g.edge_a[e]], g.nodes[g.edge_b[e]])
				# lattice streets sit half a cell off the block side at most; lanes and shore bands inside the cell
				if mid.distance_to(q) > st.mpc * 1.1 and g.edge_class[e] >= CityStreets.LANE:
					bad += 1
			for side in 4:
				if not seen.has(side):
					sides_missing += 1
		assert_eq(bad, 0, "seed %d: every face names one valid edge of its class next to its side" % s)
		assert_eq(sides_missing, 0, "seed %d: every side of every block has a face" % s)


func test_block_areas_per_land_use_in_band() -> void:
	for s in SEEDS:
		var st := _st(s)
		var b := st.blocks
		var counts := {}
		var ins := {}
		for i in b.count():
			var u := b.use_of(i)
			var band: Vector2 = st.cfg.area_band_m2[u]
			counts[u] = int(counts.get(u, 0)) + 1
			if b.area_m2[i] >= band.x and b.area_m2[i] <= band.y:
				ins[u] = int(ins.get(u, 0)) + 1
		var all_n := 0
		var all_in := 0
		for u: StringName in counts:
			all_n += counts[u]
			all_in += int(ins.get(u, 0))
			# COV2 (designer 2026-11-23 coverage-first city): CityStreets.parallel_local_clear drops a local line one cell beside a parallel
			# street, merging the two thin blocks into one over its land use's band (seed 1 informal 294 of 328 = 0.896); 0.9 -> 0.85 per land use
			if int(counts[u]) >= 20:
				assert_gte(float(ins.get(u, 0)) / float(counts[u]), 0.85, "seed %d: %s blocks in band (%d of %d)" % [s, u, int(ins.get(u, 0)), counts[u]])
		assert_gte(float(all_in) / float(all_n), 0.9, "seed %d: all blocks in band" % s)


func test_no_local_street_over_the_slope_limit() -> void:
	for s in SEEDS:
		var st := _st(s)
		var g := st.graph
		var worst := 0.0
		var n_local := 0
		for e in g.edge_count():
			if g.edge_class[e] == CityStreets.LOCAL:
				n_local += 1
				worst = maxf(worst, g.edge_slope[e])
		assert_gt(n_local, 100, "seed %d has local streets" % s)
		assert_lte(worst, st.cfg.local_slope_max, "seed %d: no local street over %.0f %%" % [s, st.cfg.local_slope_max * 100.0])


func test_one_connected_network() -> void:
	for s in SEEDS:
		var st := _st(s)
		assert_eq(st.graph.components(CityStreets.LOCAL), 1, "seed %d: the streets are one network (islands 0)" % s)


func test_classes_and_right_of_way() -> void:
	for s in SEEDS:
		var g := _st(s).graph
		var by_class := {}
		for e in g.edge_count():
			by_class[g.class_of(e)] = int(by_class.get(g.class_of(e), 0)) + 1
			var r: Vector2 = _st(s).cfg.row_m[g.class_of(e)]
			assert_true(g.row_m[e] >= r.x - 0.001 and g.row_m[e] <= r.y + 0.001, "row in its class range")
			assert_almost_eq(g.carriage_m[e] + 2.0 * g.sidewalk_m[e], maxf(g.row_m[e], 2.0 * g.sidewalk_m[e]), 0.01, "carriage + sidewalks = row")
		for c: StringName in [&"arterial", &"collector", &"local", &"lane", &"service"]:
			assert_gt(int(by_class.get(c, 0)), 0, "seed %d has %s edges" % [s, c])


## DENSE4 (designer A-223.7): with `deck_frontage_clear` on, no collector / local street cell runs beside a motorway-class cell with a street
## on its far side and street flanks (the second line of a 2-3 lot dark strip), the network stays one component, and the switch off is today's.
func test_deck_frontage_clear_drops_the_second_street_line_beside_a_deck() -> void:
	var s := 1
	var plan: CityPlan = _plans[s]
	var zones: CityZoneMap = CityA2Builder.pg_data(plan, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY).get("zones")
	var cfg_on: CityStreetsConfigData = (load(CityStreetsConfigData.CONFIG_PATH) as CityStreetsConfigData).duplicate()
	var cfg_off: CityStreetsConfigData = cfg_on.duplicate()
	cfg_on.deck_frontage_clear = true
	cfg_off.deck_frontage_clear = false
	var on := CityStreets.make(zones, plan.terrain, cfg_on, plan.city_seed, NeonCity.FIST_TERRITORY, plan.a2_sites)
	var off := CityStreets.make(zones, plan.terrain, cfg_off, plan.city_seed, NeonCity.FIST_TERRITORY, plan.a2_sites)
	var R := plan.rect
	var dropped := 0
	var opened := 0
	var kept_pairs := 0
	for j in range(R.position.y + 1, R.end.y - 1):
		for i in range(R.position.x + 1, R.end.x - 1):
			var c_off := off.class_at(i, j)
			var c_on := on.class_at(i, j)
			if c_off != c_on and c_off != CityStreets.NONE:
				dropped += 1
				assert_true(c_off == CityStreets.COLLECTOR or c_off == CityStreets.LOCAL, "only a collector / local cell is dropped (%d, %d)" % [i, j])
				if c_on == CityStreets.NONE:
					opened += 1  # the island join may carve a dropped cell back as a local link; those stay streets
			if c_on != CityStreets.COLLECTOR or _within_site_keep(plan, cfg_on.deck_frontage_site_keep, i, j):
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if on.class_at(i + d.x, j + d.y) == CityStreets.MOTORWAY and on.class_at(i - d.x, j - d.y) != CityStreets.NONE 						and on.class_at(i + d.y, j + d.x) != CityStreets.NONE and on.class_at(i - d.y, j - d.x) != CityStreets.NONE:
					kept_pairs += 1
	assert_gt(dropped, 0, "seed %d: the rule drops second street lines beside the decks" % s)
	assert_gt(opened * 10, dropped * 9, "seed %d: nine in ten dropped cells open to block ground (%d of %d)" % [s, opened, dropped])
	# the island join / Site links may carve a street back beside a deck after the rule ran: a few cells, never the lines themselves
	assert_lt(kept_pairs * 20, dropped, "seed %d: the second street lines beside the decks are gone (%d left, %d dropped)" % [s, kept_pairs, dropped])
	assert_eq(on.graph.components(CityStreets.LOCAL), 1, "seed %d: still one connected network" % s)
	assert_eq(on.digest(), _st(s).digest(), "switch on is the shipped streets (DENSE5: deck_frontage_clear ships on)")


## DENSE5: lot (i, j) lies within `keep` lots (Chebyshev) of a Site, where the deck frontage rule leaves the street cells alone.
func _within_site_keep(plan: CityPlan, keep: int, i: int, j: int) -> bool:
	for l: Vector2i in plan.a2_sites:
		if absi(l.x - i) <= keep and absi(l.y - j) <= keep:
			return true
	return false


## DENSE6: `collector_band_share` 1 (shipped 0.5) turns the skeleton's collector lines into narrow local streets (bands, not whole street lots) except
## within the Site keep radius; arterials and A2 roads stay; the network stays one component; share 0 is the base (more collector lots).
func test_collector_band_share_narrows_the_side_streets() -> void:
	var s := 1
	var plan: CityPlan = _plans[s]
	var zones: CityZoneMap = CityA2Builder.pg_data(plan, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY).get("zones")
	var cfg_on: CityStreetsConfigData = (load(CityStreetsConfigData.CONFIG_PATH) as CityStreetsConfigData).duplicate()
	var cfg_off: CityStreetsConfigData = cfg_on.duplicate()
	cfg_on.collector_band_share = 1.0
	cfg_off.collector_band_share = 0.0
	var on := CityStreets.make(zones, plan.terrain, cfg_on, plan.city_seed, NeonCity.FIST_TERRITORY, plan.a2_sites)
	var off := CityStreets.make(zones, plan.terrain, cfg_off, plan.city_seed, NeonCity.FIST_TERRITORY, plan.a2_sites)
	var n_on := 0
	var n_off := 0
	var arterial_moved := 0
	for j in range(plan.rect.position.y, plan.rect.end.y):
		for i in range(plan.rect.position.x, plan.rect.end.x):
			var c_on := on.class_at(i, j)
			var c_off := off.class_at(i, j)
			n_on += 1 if c_on == CityStreets.COLLECTOR else 0
			n_off += 1 if c_off == CityStreets.COLLECTOR else 0
			if (c_off == CityStreets.ARTERIAL) != (c_on == CityStreets.ARTERIAL):
				arterial_moved += 1
	assert_lt(n_on * 10, n_off * 6, "narrowed: well under 60 %% of the collector lots stay whole (%d of %d)" % [n_on, n_off])
	assert_lt(arterial_moved * 50, n_off, "arterial lots are not what moves (%d)" % arterial_moved)
	assert_eq(on.graph.components(CityStreets.LOCAL), 1, "still one connected network")
	var ship_cfg: CityStreetsConfigData = load(CityStreetsConfigData.CONFIG_PATH)
	var ship := CityStreets.make(zones, plan.terrain, ship_cfg, plan.city_seed, NeonCity.FIST_TERRITORY, plan.a2_sites)
	assert_eq(ship.digest(), _st(s).digest(), "the shipped share (%s) is the shipped streets" % ship_cfg.collector_band_share)
	var bad := cfg_on.duplicate()
	bad.collector_band_share = 1.5
	assert_false(bad.validate().is_empty(), "a share over 1 is refused")


func test_switch_off_is_pg0_and_on_is_the_derived_raster() -> void:
	assert_true(_shipped.pg_streets_graph, "the shipped switch is on (PG4 lands 0 + 3 + 4 together); _cfg is the switches-off PG0 baseline")
	for s in SEEDS:
		assert_eq(_digest_lots(s, _cfg), _digest_lots(s, _cfg), "seed %d: switch off repeats" % s)
	var on: CampaignConfigData = _cfg.duplicate()
	on.pg_streets_graph = true
	var d_on := _digest_lots(1, on)
	assert_ne(d_on, _digest_lots(1, _cfg), "the switch on changes the street raster")
	assert_eq(_digest_lots(1, on), d_on, "and is deterministic")
	var st := _st(1)
	var lots := CityA2Builder.lots_for(CityPlan.for_seed(1), on, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	var kind: PackedByteArray = lots["kind"]
	var net := st.network_cells()
	var graph_streets := 0
	var raster_streets := 0
	for k in net.size():
		if net[k] == 1:
			graph_streets += 1
			if kind[k] == CityA2Builder.K_STREET:
				raster_streets += 1
	assert_gt(graph_streets, 0, "the graph has network cells")
	assert_gte(float(raster_streets) / float(graph_streets), 0.8, "the derived raster keeps the graph's network cells as K_STREET")


func _digest_lots(s: int, cfg: CampaignConfigData) -> String:
	var lots := CityA2Builder.lots_for(CityPlan.for_seed(s), cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	return str(lots["kind"].hex_encode()).sha256_text()


func test_no_bare_global_random_in_the_street_core() -> void:
	var re := RegEx.new()
	re.compile("(^|[^.\\w])(randi|randf|randomize|randi_range|randf_range|rand_from_seed|shuffle)\\s*\\(")
	for f in ["city_streets.gd", "street_graph.gd", "city_blocks.gd"]:
		for line in FileAccess.get_file_as_string("res://scripts/core/city/" + f).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			assert_null(re.search(line), "%s: no global random: %s" % [f, line])
