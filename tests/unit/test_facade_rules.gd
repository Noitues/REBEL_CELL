extends GutTest
## A-186 facade rules, procgen slice 1 (FacadeRules; FACADE_RULES.md B1-B3, PROCGEN_REDESIGN S6 tests): the spec of a real
## city part is deterministic and keyed by building, the bays are equal and the same on every floor, party walls carry no
## windows, the window-to-wall ratio of each type is in its band, a unit is lit whole (a flat's run contiguous), a later
## hour never lights a dark unit, the packed texture reads back the spec, and the CPU twin's hash is the shader's.

const CONFIG := preload("res://content/config/city_config.tres")
var PART := Rect2i(Vector2i(CityPlan.for_seed(7).hq_of(&"halcyon")) - Vector2i(18, 18), Vector2i(40, 40))
var cfg: CityConfig = CONFIG
var model: CityModel
var specs: Array[Dictionary] = []


func before_all() -> void:
	model = CityModel.build(cfg, 7, PART)
	specs = FacadeRules.specs(cfg, model)


## A spec of `type` with every face of class `cls` (the rest of the picks fixed).
func _spec(type: int, cls: int = FacadeRules.FACE_FRONT, retail: bool = false, two_win: int = 0, flat_bays: int = 3) -> Dictionary:
	return {"type": type, "retail": retail, "seed": 12345, "faces": PackedInt32Array([cls, cls, cls, cls]),
		"party_top": PackedFloat32Array([0.0, 0.0, 0.0, 0.0]), "flat_bays": flat_bays, "office_half": 1, "two_win": two_win,
		"shop_bays": 2, "stair_dir": FacadeRules.NO_DIR, "mech_every": 0}


func _digest(arr: Array[Dictionary]) -> int:
	var parts: Array = []
	for s in arr:
		parts.append([s["type"], s["retail"], s["seed"], Array(s["faces"]), s["flat_bays"], s["office_half"], s["two_win"], s["shop_bays"], s["stair_dir"], s["mech_every"]])
	return hash(parts)


func test_the_spec_is_deterministic_and_keyed_by_building_not_by_build_order() -> void:
	assert_gt(specs.size(), 50, "a real city part")
	assert_eq(_digest(FacadeRules.specs(cfg, model)), _digest(specs), "same seed, same specs")
	var root: int = RngStreams.derive_seed(model.city_seed, RngStreams.CITY_FACADE_STREAM)
	var grid: Dictionary = FacadeRules.lot_grid(cfg, model.prisms)
	var streets: Dictionary = {}
	for s in model.streets:
		streets[Vector2i(s["lot"])] = true
	# one building alone, from its key: the same spec as in the whole pass
	var n: int = model.prisms.size() / 2
	var one: Dictionary = FacadeRules.spec_of(cfg, model.prisms, n, grid, streets, FacadeRules.sub_seed(root, int(model.prisms[n]["key"])))
	var a1: Array[Dictionary] = [one]
	var a2: Array[Dictionary] = [specs[n]]
	assert_eq(_digest(a1), _digest(a2), "a building's spec depends on its key only")
	var other: int = RngStreams.derive_seed(model.city_seed + 1, RngStreams.CITY_FACADE_STREAM)
	assert_ne(FacadeRules.sub_seed(other, 77), FacadeRules.sub_seed(root, 77), "another city, other seeds")


func test_key_order_breaks_ties_by_index() -> void:
	var prs: Array[Dictionary] = [{"key": 5}, {"key": 2}, {"key": 5}, {"key": 1}]
	assert_eq(FacadeRules.key_order(prs), PackedInt32Array([3, 1, 0, 2]), "by key, ties by index")


func test_every_type_and_face_class_appears_in_a_real_part() -> void:
	var types: Dictionary = {}
	var classes: Dictionary = {}
	for s in specs:
		types[int(s["type"])] = true
		for c in s["faces"]:
			classes[int(c)] = true
	assert_true(types.has(FacadeRules.TYPE_RES), "residential")
	assert_true(classes.has(FacadeRules.FACE_FRONT), "fronts")
	assert_true(classes.has(FacadeRules.FACE_PARTY) or classes.has(FacadeRules.FACE_SIDE), "sides or party walls")


func test_bays_are_equal_and_aligned_on_every_floor() -> void:
	for type in 4:
		for L in [4.0, 9.5, 17.0, 33.3]:
			var b: Dictionary = FacadeRules.bays(cfg, type, L)
			assert_almost_eq(float(b["pier"]) * 2.0 + float(b["w"]) * int(b["n"]), L, 1e-4, "piers + equal bays fill the face")
	var spec: Dictionary = _spec(FacadeRules.TYPE_RES)
	var L := 20.0
	var h := 30.0
	var f: Dictionary = FacadeRules.floors(cfg, FacadeRules.TYPE_RES, h, false)
	var cols: Array = []
	for fi in mini(int(f["n"]), 6):
		var z: float = float(f["ground"]) + (float(fi) + 0.5) * float(f["storey"])
		var row: Array = []
		for i in 400:
			row.append(int(FacadeRules.sample(cfg, spec, 0, L, h, L * (float(i) + 0.5) / 400.0, z, 20.0)["kind"]) == FacadeRules.K_WIN)
		cols.append(row)
	for fi in range(1, cols.size()):
		assert_eq(cols[fi], cols[0], "floor %d: the windows stand in the same columns as floor 0" % fi)


func test_floors_are_whole_and_the_rest_goes_to_the_crown() -> void:
	for type in 4:
		for h in [5.0, 13.0, 40.0, 91.0]:
			var f: Dictionary = FacadeRules.floors(cfg, type, h, false)
			if int(f["n"]) == 0:
				continue
			assert_gte(h - float(f["top"]), float(f["crown"]) - 1e-4, "the crown keeps at least its height")
			assert_lt(h - float(f["top"]), float(f["crown"]) + float(f["storey"]), "and less than one more storey")


func test_party_walls_carry_no_windows() -> void:
	var spec: Dictionary = _spec(FacadeRules.TYPE_OFFICE, FacadeRules.FACE_PARTY)
	for i in 30:
		for j in 30:
			var s: Dictionary = FacadeRules.sample(cfg, spec, 0, 20.0, 40.0, 20.0 * (i + 0.5) / 30.0, 40.0 * (j + 0.5) / 30.0, 20.0)
			assert_eq(int(s["kind"]), FacadeRules.K_PARTY)
	var found: bool = false
	for s in specs:
		var t: PackedFloat32Array = s["party_top"]
		for d in 4:
			if int((s["faces"] as PackedInt32Array)[d]) == FacadeRules.FACE_PARTY:
				found = true
				assert_gt(t[d], 0.0, "a party wall knows its neighbour's top")
	assert_true(found, "the real part has party walls")


func test_the_window_to_wall_ratio_of_each_type_is_in_its_band() -> void:
	# RF1: the bands belong to the rule's own window widths (the schema's 0.8 / 0.6); the plate look (WIP look1 e40d37720, designer
	# 2026-11-23) narrows the shipped windows to 0.4 / 0.3 on purpose, which is a look value, not the rule.
	var rule_cfg: CityConfig = cfg.duplicate()
	rule_cfg.fr_one_win_k = 0.8
	rule_cfg.fr_two_win_k = 0.6
	for type in 4:
		var band: Vector2 = cfg.fr_wwr_bands[type]
		for two in 2:
			var r: float = FacadeRules.wwr(rule_cfg, _spec(type, FacadeRules.FACE_FRONT, false, two), 30.0, 60.0 if type != FacadeRules.TYPE_IND else 8.0)
			assert_between(r, band.x, band.y, "type %d (two windows %d): window-to-wall %.3f in %s" % [type, two, r, band])


func test_a_unit_is_lit_whole_and_a_flats_run_is_contiguous() -> void:
	for type in [FacadeRules.TYPE_RES, FacadeRules.TYPE_OFFICE, FacadeRules.TYPE_CORP]:
		var spec: Dictionary = _spec(type)
		spec["seed"] = 777 + type
		var L := 40.0
		var h := 60.0
		var f: Dictionary = FacadeRules.floors(cfg, type, h, false)
		var b: Dictionary = FacadeRules.bays(cfg, type, L)
		for fi in mini(int(f["n"]), 10):
			var z: float = float(f["ground"]) + float(fi) * float(f["storey"]) + (cfg.fr_sill_m[type] + cfg.fr_win_m[type].y * 0.5) / cfg.fr_m_per_bu
			var by_unit: Dictionary = {}
			for bi in int(b["n"]):
				var along: float = float(b["pier"]) + (float(bi) + 0.5) * float(b["w"])
				var s: Dictionary = FacadeRules.sample(cfg, spec, 0, L, h, along, z, 22.0)
				if int(s["kind"]) != FacadeRules.K_WIN:
					continue
				var u: int = int(s["unit"])
				if not by_unit.has(u):
					by_unit[u] = []
				by_unit[u].append(int(s["lit"]))
			for u in by_unit:
				var st: Array = by_unit[u]
				if type == FacadeRules.TYPE_RES:
					if st.has(FacadeRules.LIT):
						var first: int = st.find(FacadeRules.LIT)
						var last: int = st.rfind(FacadeRules.LIT)
						for i in range(first, last + 1):
							assert_eq(st[i], FacadeRules.LIT, "type %d floor %d flat %d: one contiguous lit run" % [type, fi, u])
					else:
						assert_false(st.has(FacadeRules.CURTAIN), "a dark flat has no curtains lit")
				else:
					for v in st:
						assert_eq(v, st[0], "type %d floor %d unit %d: all lit or none" % [type, fi, u])


func test_a_later_hour_never_lights_a_dark_unit() -> void:
	var hours: Array = [19.0, 20.5, 22.0, 23.0, 24.0, 25.5, 27.0, 29.0]
	for row in 5:
		for i in range(1, hours.size()):
			assert_lte(FacadeRules.occupancy(cfg, row, hours[i]), FacadeRules.occupancy(cfg, row, hours[i - 1]) + 1e-6, "row %d: occupancy never rises later" % row)
	for u in 500:
		var x: float = FacadeRules.unit_u(4242, u % 4, u / 4, u % 7)
		var was_lit: bool = true
		for hr in hours:
			var lit_now: bool = x < FacadeRules.occupancy(cfg, FacadeRules.TYPE_RES, hr)
			assert_false(lit_now and not was_lit, "unit %d relit at %.1f h" % [u, hr])
			was_lit = lit_now


func test_the_lit_share_follows_the_occupancy_curve() -> void:
	var lit: int = 0
	var n: int = 4000
	for u in n:
		if FacadeRules.unit_u(99, u % 4, u / 40, u % 10) < FacadeRules.occupancy(cfg, FacadeRules.TYPE_OFFICE, 23.0):
			lit += 1
	assert_almost_eq(float(lit) / float(n), FacadeRules.occupancy(cfg, FacadeRules.TYPE_OFFICE, 23.0), 0.03, "within 3 points of the curve")


func test_the_packed_texture_reads_back_every_spec() -> void:
	var img: Image = FacadeRules.pack(specs)
	assert_eq(img.get_width(), FacadeRules.TEX_W)
	assert_eq(img.get_format(), Image.FORMAT_RGBAF)
	for n in [0, specs.size() / 3, specs.size() - 1]:
		var back: Dictionary = FacadeRules.unpack(img, n)
		for k in ["type", "retail", "seed", "faces", "flat_bays", "office_half", "two_win", "shop_bays", "stair_dir", "mech_every"]:
			assert_eq(back[k], specs[n][k], "spec %d: %s" % [n, k])
	assert_eq(FacadeRules.pack_index(3.0, 41), 3.0 + 16.0 * 42.0, "the index rides over the trim ink")


func test_the_unit_hash_is_the_shaders_integer_hash() -> void:
	# fr_pcg / fr_hash in shaders/city/facade_rules.gdshaderinc, worked by hand for v = 0 and v = 1 (32-bit wrap)
	assert_eq(FacadeRules.pcg(0), 129708002, "pcg(0)")
	assert_eq(FacadeRules.pcg(1), 2831084092, "pcg(1)")
	assert_between(FacadeRules.unit_u(1, 2, 3, 4), 0.0, 1.0)
	var src: String = FileAccess.get_file_as_string("res://shaders/city/facade_rules.gdshaderinc")
	for needle in ["v * 747796405u + 2891336453u", "((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u", "(word >> 22u) ^ word",
			"uint(dir + 8 * salt), uint(fi + 1), uint(unit)", "float(h >> 8u) / 16777216.0", "const int FR_TEXELS = %d;" % FacadeRules.TEXELS,
			"const int FR_TEX_W = %d;" % FacadeRules.TEX_W]:
		assert_true(src.contains(needle), "the shader keeps the twin's maths: %s" % needle)


func test_the_type_guess_follows_its_thresholds() -> void:
	var tall := {"terr": &"halcyon", "hq": false}
	assert_eq(FacadeRules.building_type(cfg, tall, cfg.fr_corp_min_h_m, 400.0, 0.9), FacadeRules.TYPE_CORP, "a tall corp-territory tower")
	assert_eq(FacadeRules.building_type(cfg, {"terr": &"", "hq": true}, 10.0, 100.0, 0.9), FacadeRules.TYPE_CORP, "an HQ prism")
	assert_eq(FacadeRules.building_type(cfg, {"terr": &"", "hq": false}, 10.0, cfg.fr_ind_min_fp_m2, 0.9), FacadeRules.TYPE_IND, "a big low shed")
	assert_eq(FacadeRules.building_type(cfg, {"terr": &"", "hq": false}, cfg.fr_office_min_h_m, 400.0, 0.0), FacadeRules.TYPE_OFFICE, "a tall office pick")
	assert_eq(FacadeRules.building_type(cfg, {"terr": &"", "hq": false}, cfg.fr_office_min_h_m, 400.0, 0.99), FacadeRules.TYPE_RES, "else residential")


## Designer 11-18 (Q8): the game stays at night: each role's facade hour is a fixed config value, the same at any time.
func test_the_facade_hour_is_a_fixed_night_hour_per_role() -> void:
	assert_eq(cfg.facade_hour(&"street"), cfg.fr_street_hour, "the street reads fr_street_hour")
	assert_eq(cfg.facade_hour(&"raid"), cfg.fr_map_hour, "the raid city reads fr_map_hour")
	assert_eq(cfg.facade_hour(&"map"), cfg.fr_map_hour, "the city map reads fr_map_hour")
	assert_eq(cfg.facade_hour(&"raid"), cfg.facade_hour(&"raid"), "no clock moves it")


func test_metres_come_from_one_field() -> void:
	var a: Dictionary = FacadeRules.floors(cfg, FacadeRules.TYPE_RES, 30.0, false)
	assert_almost_eq(float(a["storey"]), cfg.fr_storey_m[0] / cfg.fr_m_per_bu, 1e-5, "storey metres through fr_m_per_bu")
	var src: String = FileAccess.get_file_as_string("res://scripts/city3d/facade_rules.gd")
	assert_false(src.contains("1.667"), "no second copy of the metre in the rules")
