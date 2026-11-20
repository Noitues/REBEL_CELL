extends GutTest
## PG2 (procgen slice 2, A-189): the S1 zone map and the S3 density field as pure data, and the render switch
## `pg_heights_from_field` (default off = today's city bit for bit). Three seeds: determinism digests, campus only in the
## HQ precincts, towers round HQs and stations, the waterfront step-down, the bands, the switch, and the "no bare randi" scan.

const SEEDS: Array[int] = [1, 2, 3]
## SHA-256 of today's city (kind raster, cells, extrusions) of seeds 1..3: taken on a7aa545eb before PG2 (the switch off had to
## reproduce it), re-pinned by PG0 (one metre: lot_bu 36.4, heights in metres; the building heights are the old x the lot ratio).
const TODAY_GOLDEN: Dictionary = {1: "18c841d37a0a5d7007e56345482f750c8a1393a5047a5ac316a23460d74c2fc6", 2: "cd1345f66871aa8c0c068b35ebcac2d4d658be5f4d05f5a62989e3f2f949900a", 3: "fdcd12bbeccdde889b3cd1ae6733390fabaaed24b4587bf62652ba5b95f34dc3"}
## Pinned 12-hex prefixes of the digests of the zone map and the density field (a rule change moves them on purpose: re-pin with the DECISIONS entry).
const ZONE_DIGESTS: Dictionary = {1: "55cd78d22458", 2: "fee00cb6c472", 3: "f42515a0f5ae"}
## PG5b (2026-11-19): density re-pinned at the plate grain (max_build_h 160, h_low_k 0.6; heights read the 50 m plot metre).
const DENSITY_DIGESTS: Dictionary = {1: "27e5ea00bb60", 2: "fdf5dd36f806", 3: "77131cd82a02"}

var _cfg: CampaignConfigData
var _shipped: CampaignConfigData
var _data: Dictionary = {}


func before_all() -> void:
	_shipped = load(CityPlan.FIXED_CONFIG_PATH)
	_cfg = _shipped.duplicate()
	_cfg.pg_heights_from_field = false
	_cfg.pg_streets_graph = false
	_cfg.pg_parcels = false
	# BASE4: TODAY_GOLDEN is the switches-off city of the PG0 corridors. DENSE1 (designer A-223.7, "the city encroaches right on the
	# highway") narrowed the shipped corridors (lot reach 1 -> 0, highway 90 -> 30 m), which moved the lot kinds of the baseline;
	# the baseline pins the PG0 values on its own copy (the dictionaries are copied, the shipped resource is never touched).
	_cfg.city_a2_corridor = _shipped.city_a2_corridor.duplicate()
	for cls: StringName in [&"ring", &"motorway", &"truck"]:
		_cfg.city_a2_corridor[cls] = 1
	_cfg.city_a2_corridor_m = _shipped.city_a2_corridor_m.duplicate()
	_cfg.city_a2_corridor_m[&"highway"] = 90.0
	for s in SEEDS:
		_data[s] = CityA2Builder.pg_data(CityPlan.for_seed(s), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY)


func _zones(s: int) -> CityZoneMap:
	return _data[s]["zones"]


func _field(s: int) -> CityDensityField:
	return _data[s]["density"]


func test_configs_validate() -> void:
	assert_eq(load(CityZonesConfigData.CONFIG_PATH).validate(), PackedStringArray(), "city_zones.tres is valid")
	assert_eq(load(CityDensityConfigData.CONFIG_PATH).validate(), PackedStringArray(), "city_density.tres is valid")
	var bad := CityZonesConfigData.new()
	bad.precinct_blocks_max = 0
	assert_false(bad.validate().is_empty(), "a bad precinct is refused")


func test_digests_are_deterministic_and_pinned() -> void:
	for s in SEEDS:
		var again := CityA2Builder.pg_data(CityPlan.for_seed(s), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, true)
		assert_eq(again["zones"].digest(), _zones(s).digest(), "seed %d zones digest repeats" % s)
		assert_eq(again["density"].digest(), _field(s).digest(), "seed %d density digest repeats" % s)
		assert_true(_zones(s).digest().begins_with(ZONE_DIGESTS[s]), "seed %d zone digest is the pinned one" % s)
		assert_true(_field(s).digest().begins_with(DENSITY_DIGESTS[s]), "seed %d density digest is the pinned one (%s)" % [s, _field(s).digest().left(12)])
	assert_ne(_field(1).digest(), _field(2).digest(), "two seeds, two density fields")


func test_every_corp_has_a_precinct_and_campus_stays_in_it() -> void:
	for s in SEEDS:
		var z := _zones(s)
		var plan := CityPlan.for_seed(s)
		var corps: Array = plan.hq_rects(NeonCity.HQ_LOTS).keys()
		corps.erase(NeonCity.FIST_TERRITORY)
		IdSort.sort_ids(corps)
		assert_eq(Array(z.precinct_ids), corps, "seed %d: a precinct per corp, sorted by id" % s)
		var seen := {}
		for k in z.land_use.size():
			var corp := z.campus_corp(k)
			if corp == &"":
				continue
			seen[corp] = true
			var pr: Rect2i = z.precincts[corp]["rect"]
			assert_true(pr.has_point(z.cell_at(k)), "campus cell inside its precinct")
			assert_eq(int(z.land_use[k]), CityZoneMap.CBD, "campus is cbd land")
			var b: int = z.precincts[corp]["blocks"]
			assert_true(b >= z.cfg.precinct_blocks_min and b <= z.cfg.precinct_blocks_max, "precinct 2-3 blocks")
		for c: StringName in corps:
			assert_true(seen.has(c), "seed %d: %s has campus cells" % [s, c])
		var share := 0.0
		for k in z.land_use.size():
			share += 1.0 if z.campus[k] > 0 else 0.0
		assert_lt(share / float(z.land_use.size()), 0.1, "campus is a small part of the city")


func test_land_use_follows_the_template() -> void:
	var z := _zones(1)
	var ras := z.raster
	for k in z.land_use.size():
		var c := z.cell_at(k)
		if ras.is_water(c.x, c.y):
			assert_eq(int(z.land_use[k]), CityZoneMap.WATER, "water cells are water")
	# The port polygon is port (outside the precincts), a station cell is mixed or denser, the old centre is cbd.
	var port_cell := ras.lot_of(ras.a2.port["terminal"][0].lerp(ras.a2.port["terminal"][2], 0.5)).floor()
	var kp := z.index(int(port_cell.x), int(port_cell.y))
	if kp >= 0 and z.campus[kp] == 0 and not ras.is_water(int(port_cell.x), int(port_cell.y)):
		assert_eq(int(z.land_use[kp]), CityZoneMap.PORT, "the port terminal is port")
	var centre := ras.lot_of(ras.a2.old_city_centre).floor()
	var kc := z.index(int(centre.x), int(centre.y))
	assert_true(int(z.land_use[kc]) == CityZoneMap.CBD or int(z.land_use[kc]) == CityZoneMap.PARK or int(z.land_use[kc]) == CityZoneMap.CIVIC,
			"the old-city centre is cbd (or its plaza / park)")
	var denser := [CityZoneMap.MIXED, CityZoneMap.CBD, CityZoneMap.COMMERCIAL, CityZoneMap.WATER, CityZoneMap.PARK, CityZoneMap.PORT,
			CityZoneMap.INDUSTRIAL, CityZoneMap.INFORMAL, CityZoneMap.CIVIC, CityZoneMap.TRANSPORT]
	for k in z.land_use.size():
		if z.transit[k] <= z.cfg.station_r_m and not denser.has(int(z.land_use[k])):
			fail_test("a cell within the station walk is residential")
			return
	pass_test("station cells are mixed or denser")


func test_far_base_stays_in_the_land_use_band() -> void:
	for s in SEEDS:
		var z := _zones(s)
		var f := _field(s)
		for k in z.land_use.size():
			var u := int(z.land_use[k])
			if u == CityZoneMap.WATER or u == CityZoneMap.PARK:
				assert_eq(f.far[k], 0.0, "no density on water or park")
				continue
			var band: Vector2 = f.cfg.far_band[CityZoneMap.LAND_USES[u]]
			if f.far_base[k] < band.x - 0.001 or f.far_base[k] > band.y + 0.001:
				fail_test("seed %d cell %d far_base %.3f outside %s" % [s, k, f.far_base[k], band])
				return
			if f.max_h_m[k] > f.cfg.max_build_h_m + 0.01:
				fail_test("height over the cap")
				return
	pass_test("bands hold")


func test_towers_stand_round_hqs_and_stations() -> void:
	for s in SEEDS:
		var z := _zones(s)
		var f := _field(s)
		var campus_h := 0.0
		var campus_n := 0
		var other_h := 0.0
		var other_n := 0
		var near := 0.0
		var near_n := 0
		var away := 0.0
		var away_n := 0
		for k in z.land_use.size():
			var u := int(z.land_use[k])
			if u == CityZoneMap.WATER or u == CityZoneMap.PARK or z.in_hq_rect(k) or f.far_base[k] <= 0.0:
				continue
			if z.campus[k] > 0:
				campus_h += f.max_h_m[k]
				campus_n += 1
			else:
				other_h += f.max_h_m[k]
				other_n += 1
			if f.sea_blocks[k] == 0 and z.campus[k] == 0:
				var ratio := f.far[k] / f.far_base[k]
				if z.transit[k] <= 400.0:
					near += ratio
					near_n += 1
				elif z.transit[k] >= 1000.0:
					away += ratio
					away_n += 1
		assert_gt(campus_n, 0, "campus blocks exist")
		assert_gt(campus_h / float(campus_n), 2.0 * other_h / float(other_n), "seed %d: towers round the HQs" % s)
		assert_gt(near_n, 0, "station blocks exist")
		assert_gt(near / float(near_n), 1.15 * away / float(away_n), "seed %d: denser round stations" % s)


func test_waterfront_steps_down() -> void:
	for s in SEEDS:
		var z := _zones(s)
		var f := _field(s)
		var shore := 0.0
		var shore_n := 0
		var inland := 0.0
		var inland_n := 0
		for k in z.land_use.size():
			var u := int(z.land_use[k])
			if u == CityZoneMap.WATER or u == CityZoneMap.PARK or z.in_hq_rect(k) or f.far_base[k] <= 0.0 or z.campus[k] > 0:
				continue
			var ratio := f.far[k] / f.far_base[k]
			if f.sea_blocks[k] == 1:
				shore += ratio
				shore_n += 1
				assert_almost_eq(f.coverage[k], f.cfg.shore_coverage, 0.0001, "the first block from the sea is low coverage")
			elif f.sea_blocks[k] == 0 and f.river_blocks[k] == 0 and z.transit[k] >= 1000.0:
				inland += ratio
				inland_n += 1
		assert_gt(shore_n, 0, "seed %d has a shore" % s)
		assert_lt(shore / float(shore_n), 0.8 * inland / float(inland_n), "seed %d: the shore steps down" % s)


func test_hq_rect_is_plaza() -> void:
	var z := _zones(1)
	var f := _field(1)
	var n := 0
	for k in z.land_use.size():
		if z.in_hq_rect(k):
			n += 1
			assert_eq(f.coverage[k], 0.0, "the HQ rect has coverage 0")
			assert_eq(f.building_h_bu(k, 0.5), -1.0, "and is not field-driven")
	assert_gt(n, 0, "HQ rect cells exist")


func _digest_today(s: int, cfg: CampaignConfigData) -> String:
	var plan := CityPlan.for_seed(s)
	var lots := CityA2Builder.lots_for(plan, cfg, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	var parts := PackedStringArray()
	parts.append(str(lots["kind"].hex_encode()))
	for c: Dictionary in lots["cells"]:
		parts.append(str(c["cell"]))
		for e: Dictionary in c["extrusions"]:
			parts.append("%s|%s|%s|%s|%s|%s|%s" % [e["base"], e["z0"], e["h"], e["taper"], e["ink"], e["terr"], e["key"]])
	return "\n".join(parts).sha256_text()


func test_switch_off_is_todays_city_and_on_moves_heights() -> void:
	assert_true(_shipped.pg_heights_from_field, "the shipped switch is on (PG4 lands 0 + 3 + 4 together); _cfg is the switches-off PG0 baseline")
	for s in SEEDS:
		assert_eq(_digest_today(s, _cfg), TODAY_GOLDEN[s], "seed %d: switch off = today's city bit for bit" % s)
	var on: CampaignConfigData = _cfg.duplicate()
	on.pg_heights_from_field = true
	var d_on := _digest_today(1, on)
	assert_ne(d_on, TODAY_GOLDEN[1], "the switch on changes the heights")
	assert_eq(_digest_today(1, on), d_on, "and is deterministic")
	assert_eq(_digest_today(1, _cfg), TODAY_GOLDEN[1], "turning it on does not leak into the off cache")


func test_no_bare_global_random_in_core_city() -> void:
	var re := RegEx.new()
	re.compile("(^|[^.\\w])(randi|randf|randomize|randi_range|randf_range|rand_from_seed|shuffle)\\s*\\(")
	var dir := DirAccess.open("res://scripts/core/city")
	assert_not_null(dir, "scripts/core/city exists")
	var n := 0
	for f in dir.get_files():
		if not f.ends_with(".gd"):
			continue
		n += 1
		var text := FileAccess.get_file_as_string("res://scripts/core/city/" + f)
		for line in text.split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			assert_null(re.search(line), "%s: no global random call: %s" % [f, line])
		assert_false(text.contains("RandomNumberGenerator"), "%s: no RNG object (ArtSeed only)" % f)
	assert_gt(n, 1, "the scan saw the stage files")
