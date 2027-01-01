extends GutTest
## PG4q (A-208): the per-building fields of the S5 city (`CityBuildingFields`): art's wealth as a pure function (the corp floor, the informal
## cap, an old corp-core building still rich), the party-wall and street-exposure data, one crown / mast decision per building (the top part,
## gated on the whole height), the taller towers (A-206), the prism fields (`bid`, `part`, `parts_n`, `h_top`), the field texture and the
## per-building instance lookup. Seeds 1 / 7 (stack on, the shipped switches).

const SEEDS: Array[int] = [1, 7]

var _look: CityLookConfigData
var _data: Dictionary = {}


func before_all() -> void:
	_look = load(CityLookConfigData.CONFIG_PATH)
	for sd in SEEDS:
		var plan := CityPlan.for_seed(sd)
		CityA2Builder.lots_for(plan, CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
		_data[sd] = CityA2Builder.pg_buildings(plan)


func test_look_config_validates() -> void:
	assert_eq(_look.validate(), PackedStringArray(), "city_look.tres is valid")
	var bad := CityLookConfigData.new()
	bad.corp_floor = 1.5
	assert_false(bad.validate().is_empty(), "a corp floor above 1 is refused")
	assert_eq(_look.land_rank[&"cbd"], 1.0)
	assert_eq(_look.land_rank[&"informal"], 0.05)


func test_wealth_is_art_formula() -> void:
	# commercial, 600 m from an HQ, age 0.5, p_tower 0.4: 0.55 * 0.75 + 0.25 * (1 - 0.5) + 0.1 * 0.5 + 0.1 * 0.4
	var w := CityBuildingFields.wealth_of(_look, &"commercial", 600.0, 0.5, 0.4, &"", false)
	assert_almost_eq(w, 0.4125 + 0.125 + 0.05 + 0.04, 0.0001, "the weighted sum")
	assert_eq(CityBuildingFields.wealth_of(_look, &"cbd", 0.0, 1.0, 1.0, &"", false), 1.0, "clamped to 1")
	assert_eq(CityBuildingFields.wealth_of(_look, &"industrial", 5000.0, 0.0, 0.0, &"", false), 0.15 * 0.55, "far from every HQ the HQ term is 0")


func test_corp_floor_informal_cap_and_old_corp_core() -> void:
	var poor := CityBuildingFields.wealth_of(_look, &"residential_low", 3000.0, 0.0, 0.0, &"", false)
	assert_lt(poor, 0.2, "a plain low-rise far from an HQ reads poor")
	assert_eq(CityBuildingFields.wealth_of(_look, &"residential_low", 3000.0, 0.0, 0.0, &"halcyon", false), _look.corp_floor, "a corp building is floored")
	assert_eq(CityBuildingFields.wealth_of(_look, &"residential_low", 3000.0, 0.0, 0.0, &"", true), _look.corp_floor, "a campus building is floored")
	# An old corp-core building: age 0 (the oldest) in an industrial block next to the HQ still reads rich.
	assert_true(CityBuildingFields.wealth_of(_look, &"industrial", 0.0, 0.0, 0.0, &"halcyon", true) >= 0.9, "an old corp-core building is still rich")
	assert_eq(CityBuildingFields.wealth_of(_look, &"informal", 0.0, 1.0, 1.0, &"", false), _look.informal_cap, "informal is capped")
	assert_eq(CityBuildingFields.wealth_of(_look, &"informal", 0.0, 1.0, 1.0, &"halcyon", true), _look.informal_cap, "informal wins over the corp floor")


func test_fields_are_deterministic_and_complete() -> void:
	for sd in SEEDS:
		var pg: Dictionary = _data[sd]
		var f: CityBuildingFields = pg["fields"]
		var bl: CityBuildings = pg["buildings"]
		assert_eq(f.land_use.size(), bl.count(), "seed %d: one row per parcel" % sd)
		var again := CityBuildingFields.make(bl, bl._zones, bl._density, bl._blocks, _look)
		assert_eq(again.digest(), f.digest(), "seed %d: the fields repeat" % sd)
		var rich := 0
		var corp_n := 0
		for i in bl.count():
			if bl.type[i] == CityBuildings.NONE:
				continue
			assert_between(f.wealth[i], 0.0, 1.0, "wealth in 0..1")
			if f.wealth[i] >= _look.corp_floor - 0.0001:
				rich += 1
			if f.corp[i] != &"":
				corp_n += 1
				assert_true(f.wealth[i] >= _look.corp_floor - 0.0001, "a corp building is rich (the floor applies through the corp flag)")
		assert_gt(corp_n, 0, "seed %d: some buildings are corp" % sd)
		assert_gt(rich, 0, "seed %d: some buildings are rich" % sd)


## PG4s (art RECIPE 1): the corp flag = corp territory, that corp's HQ the nearest, within `corp_flag_reach_m`, at least
## `corp_flag_min_storeys` storeys; the look land use is cbd inside `cbd_reach_m` of an HQ in corp territory, commercial in the rest of it.
func test_the_corp_flag_and_the_look_land_use() -> void:
	for sd in SEEDS:
		var pg: Dictionary = _data[sd]
		var f: CityBuildingFields = pg["fields"]
		var bl: CityBuildings = pg["buildings"]
		var z: CityZoneMap = bl._zones
		var per_corp := {}
		var differs := 0
		for i in bl.count():
			if bl.type[i] == CityBuildings.NONE:
				continue
			var k: int = bl.parcels.home[i]
			var terr: StringName = bl.corp[i]
			if f.corp[i] != &"":
				per_corp[f.corp[i]] = int(per_corp.get(f.corp[i], 0)) + 1
				assert_eq(f.corp[i], terr, "the flag is the building's own territory")
				assert_eq(CityBuildingFields.nearest_hq(z, k), terr, "its own corp's HQ is the nearest")
				assert_lte(z.d_hq[k], _look.corp_flag_reach_m, "within the flag reach")
				assert_gte(int(bl.storeys[i]), _look.corp_flag_min_storeys, "tall enough")
			elif z.precincts.has(terr) and CityBuildingFields.nearest_hq(z, k) == terr and z.d_hq[k] <= _look.corp_flag_reach_m:
				assert_lt(int(bl.storeys[i]), _look.corp_flag_min_storeys, "an unflagged building inside the reach is a low one")
			if z.precincts.has(terr):
				var want := CityZoneMap.CBD if z.d_hq[k] <= _look.cbd_reach_m else CityZoneMap.COMMERCIAL
				assert_eq(int(f.look_land_use[i]), want, "corp territory takes the look land use by the cbd reach")
			else:
				assert_eq(int(f.look_land_use[i]), int(f.land_use[i]), "elsewhere the look land use is PG2's")
			if f.look_land_use[i] != f.land_use[i]:
				differs += 1
		gut.p("seed %d: corp flags per corp %s; look land use differs from PG2's on %d of %d" % [sd, str(per_corp), differs, bl.count()])


func test_party_walls_are_mutual_and_exposure_is_a_class() -> void:
	for sd in SEEDS:
		var pg: Dictionary = _data[sd]
		var f: CityBuildingFields = pg["fields"]
		var bl: CityBuildings = pg["buildings"]
		var parties := 0
		var lateral := 0
		for i in bl.count():
			if bl.type[i] == CityBuildings.NONE:
				continue
			assert_eq(f.party_h[i * 4], 0.0, "a front is never a party wall")
			assert_eq(f.party_h[i * 4 + 2], 0.0, "a rear is never marked")
			for e in [1, 3]:
				lateral += 1
				if f.party_h[i * 4 + e] > 0.0:
					parties += 1
					assert_eq(int(f.face_class[i * 4 + e]), CityParcels.NONE, "a party wall looks onto no street")
		assert_gt(parties, 0, "seed %d: party walls exist" % sd)
		assert_gt(float(parties) / float(lateral), 0.3, "seed %d: most row buildings share walls (%d of %d)" % [sd, parties, lateral])
		var classed := 0
		for i in bl.count():
			if bl.type[i] != CityBuildings.NONE and int(f.face_class[i * 4]) != CityParcels.NONE:
				classed += 1
		assert_gt(classed, 100, "seed %d: front faces carry their street class" % sd)


func test_prisms_carry_the_building() -> void:
	var m := CityModel.build(CityView3D.CONFIG, 7)
	var s5 := 0
	for pr: Dictionary in m.prisms:
		if int(pr["bid"]) < 0:
			continue
		s5 += 1
		assert_true(int(pr["part"]) < int(pr["parts_n"]), "part below the part count")
		assert_true(float(pr["h_top"]) > 0.0, "the building top is set")
	assert_gt(s5, 1000, "the stack-on city has S5 prisms")
	assert_not_null(m.fields)
	# parts of a building: bottom to top, the top part carries the whole height.
	var checked := 0
	var multi: Array[int] = []
	for pr: Dictionary in m.prisms:
		if int(pr["parts_n"]) > 1 and int(pr["part"]) == 0 and multi.size() < 200:
			multi.append(int(pr["bid"]))
	for bid in multi:
		var ps := m.prisms_of_building(bid)
		if ps.size() < 2:
			continue
		checked += 1
		var top := 0.0
		for n in ps:
			top = maxf(top, float(m.prisms[n]["y0"]) - float(m.prisms[n]["ground"]) + float(m.prisms[n]["h"]))
		assert_almost_eq(float(CityNeonKit.building_tops(m.prisms)[bid]), top, 0.01, "the building's top is its highest part's top")
		assert_eq(int(m.prisms[ps[ps.size() - 1]]["part"]), int(m.prisms[ps[0]]["parts_n"]) - 1, "the last prism is the top part")
	assert_gt(checked, 20, "multi-part buildings exist")
	# the field texture round trip.
	var img := CityBFieldImage.of(m)
	for n in [0, 5000, 12000]:
		var pr: Dictionary = m.prisms[n]
		var rec := CityBFieldImage.unpack(img, n)
		if int(pr["bid"]) < 0:
			# BASE3: a building the stack did not make (infill, Site, entrance, Solace) carries its own field record; only a prism with none is 255.
			var fld: Dictionary = pr.get("fld", {})
			assert_eq(rec["type"], 255 if fld.is_empty() else int(fld["type"]), "a non-stack prism reads its own field record, else none (255)")
		else:
			assert_eq(rec["type"], int(m.fields.buildings.type[pr["bid"]]), "texel 0 holds the type")
			assert_almost_eq(float(rec["wealth"]), float(m.fields.wealth[pr["bid"]]), 0.0001, "texel 1 holds the wealth")
			assert_eq(int(rec["lit_seed"]), int(m.fields.buildings.lit_seed[pr["bid"]]) & 0xFFFFFF, "texel 1 holds the lit seed (low 24 bits)")


func test_one_crown_and_mast_per_building() -> void:
	var m := CityModel.build(CityView3D.CONFIG, 7)
	var cfg := CityView3D.CONFIG
	var plaza_lots: Array = []
	for pz: Dictionary in m.plazas:
		plaza_lots.append(pz["lot"])
	var quads := CityNeonKit.plan(cfg, m.prisms, m.streets, func(l: Vector2) -> float: return m.ground_at(l), 7, plaza_lots, m.crossings, m.fields)
	var crowned := {}
	var tops := {}
	var tops_by := CityNeonKit.building_tops(m.prisms)
	for q: Dictionary in quads:
		var cat := String(q.get("cat", ""))
		if cat != "crown" and cat != "holo" and cat != "roof_logo":
			continue
		var pr: Dictionary = m.prisms[int(q["own"])]
		assert_eq(int(pr["part"]), int(pr["parts_n"]) - 1, "%s only on the top part" % cat)
		var need := cfg.neon_crown_min_h if cat == "crown" else (minf(cfg.neon_holo_min_h, cfg.neon_holo_floor_h) if cat == "holo" else cfg.neon_bg_min_h)
		assert_true(tops_by[int(pr["bid"])] >= need if int(pr["bid"]) >= 0 else true, "%s on a building of enough height" % cat)
		if cat == "crown":
			crowned[int(pr["bid"])] = true
			tops[int(pr["bid"])] = float(pr["h_top"])
	assert_gt(crowned.size(), 30, "crowns exist")
	var masts := CityNeonKit.masts(cfg, m.prisms)
	for q: Dictionary in masts:
		var pr: Dictionary = m.prisms[int(q["own"])]
		assert_eq(int(pr["part"]), int(pr["parts_n"]) - 1, "a mast only on the top part")


func test_hotspots_come_from_graph_crossings() -> void:
	var m := CityModel.build(CityView3D.CONFIG, 7)
	assert_gt(m.crossings.size(), 100, "the street graph has crossings")
	for c: Dictionary in m.crossings:
		assert_true(int(c["class"]) >= CityStreets.ARTERIAL and int(c["class"]) <= CityStreets.LANE, "a crossing's class is a network class")
	var cfg := CityView3D.CONFIG
	var spots := CityNeonKit.hotspots_graph(m.prisms, m.crossings, cfg.neon_hotspots_per_terr, cfg.neon_hotspot_min_traffic, cfg.neon_hotspot_min_built,
		cfg.neon_hotspot_sep_lots, 7, cfg.neon_class_tr, cfg.neon_hotspot_graph_radius)
	var again := CityNeonKit.hotspots_graph(m.prisms, m.crossings, cfg.neon_hotspots_per_terr, cfg.neon_hotspot_min_traffic, cfg.neon_hotspot_min_built,
		cfg.neon_hotspot_sep_lots, 7, cfg.neon_class_tr, cfg.neon_hotspot_graph_radius)
	assert_eq(spots, again, "deterministic")
	assert_gt(spots.size(), 20, "the graph gives hotspots across the city")


func test_towers_are_taller_but_other_types_keep_their_range() -> void:
	var bl: CityBuildings = _data[7]["buildings"]
	var cfg: CityBuildingsConfigData = bl.cfg
	var corp := PackedFloat32Array()
	# PG5b: the A-206 metres scale with the stack's tower factor (the corp range floor 101 m x tk; tk 0.3 at the plate grain,
	# where the plate's vertical scale stack_height_k 3.2 stands them back up on screen)
	var tk: float = cfg.corp_tower_range_m.x / 101.0
	var tall_office := 0
	var low_max := {}
	for i in bl.count():
		if bl.type[i] == CityBuildings.NONE:
			continue
		var t := bl.type[i]
		if t == CityBuildings.T_CORP_TOWER:
			corp.append(bl.h_m[i])
			assert_true(bl.h_m[i] <= cfg.tower_h_max_m + 0.01, "no building above the hard cap")
		elif t == CityBuildings.T_OFFICE_TOWER and bl.h_m[i] >= 150.0 * tk:
			tall_office += 1
		elif t in [CityBuildings.T_ROWHOUSE, CityBuildings.T_WALKUP, CityBuildings.T_RES_SLAB, CityBuildings.T_OFFICE_SLAB, CityBuildings.T_WAREHOUSE]:
			low_max[t] = maxf(float(low_max.get(t, 0.0)), bl.h_m[i])
	assert_gt(corp.size(), 20, "corp towers exist")
	var n_tall := 0
	for h in corp:
		if h >= 150.0 * tk:
			n_tall += 1
	corp.sort()
	assert_gt(float(n_tall) / float(corp.size()), 0.15, "a good share of the corp towers is in the upper old corp range")
	assert_gt(corp[corp.size() / 2], 100.0 * tk, "the median corp tower is at the old range's floor (101 m)")
	assert_gt(corp[corp.size() - 1], 240.0 * tk, "the tallest corp tower reaches the old range")
	assert_gt(tall_office, 5, "office towers reach 150 m or more")
	assert_lt(float(low_max.get(CityBuildings.T_WALKUP, 0.0)), 60.0, "a walk-up stays low")
	assert_lt(float(low_max.get(CityBuildings.T_ROWHOUSE, 0.0)), 20.0, "a rowhouse stays low")
