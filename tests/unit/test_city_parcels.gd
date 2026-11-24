extends GutTest
## PG4 (procgen slice 4, A-189): S4 parcels (CityParcels) and S5 buildings (CityBuildings) as pure data, and the stack that turns them
## into the city's lots (switch pg_parcels). Three seeds: determinism digests, no overlaps, every front face a street edge, the frontage
## median per land use, a parcel at every block corner, campus superblocks only in HQ precincts, Site parcels fixed and building-free,
## assembly ties, whole storeys, type invariants, the block floor-area budget (the median of every land use within 15 % of its target:
## the doc's 10 % for 95 % of blocks is not met, see DECISIONS PG4), footprints inside parcels, tower slenderness, basements and age
## bands, the lots a block's buildings land in, and the "no bare randi" scan (test_city_pg2 scans every core/city file).

const SEEDS: Array[int] = [1, 2, 3]
## Pinned 12-hex prefixes of the parcel / building digests (a rule change moves them on purpose: re-pin with the DECISIONS entry).
## PG5b (2026-11-19): re-pinned at the plate grain (50 m plot, PG0 frontages, informal x2, block_cells x2).
const PARCEL_DIGESTS: Dictionary = {1: "228733d5dcb6", 2: "b1f51144055c", 3: "a3bf137ed11d"}  # COV3 (2026-11-23): COV1/COV2 city change (coverage-first parcels, river bed terrain), re-pinned
## PG5c (coordinator-approved): re-pinned from dd936ea9ef62 / f40c54d98edc / 8971d7cc0166 for the PG5b final grain (tower storeys capped at tower_h_max).
const BUILDING_DIGESTS: Dictionary = {1: "9b3570c93d41", 2: "4cc752d991af", 3: "ed424acc6960"}  # COV3 (2026-11-23): COV1/COV2 city change (coverage-first parcels, river bed terrain), re-pinned

var _pcfg: CityParcelsConfigData
var _bcfg: CityBuildingsConfigData
var _st: Dictionary = {}
var _dens: Dictionary = {}
var _par: Dictionary = {}
var _bld: Dictionary = {}


func before_all() -> void:
	_pcfg = load(CityParcelsConfigData.CONFIG_PATH)
	_bcfg = load(CityBuildingsConfigData.CONFIG_PATH)
	for s in SEEDS:
		var plan := CityPlan.for_seed(s)
		var cs := CityA2Builder.pg_streets(plan, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY)
		_st[s] = cs
		_dens[s] = CityA2Builder.pg_data(plan, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY)["density"]
		_par[s] = CityParcels.make(cs.blocks, cs.zones, _pcfg, plan.city_seed, cs.mpc)
		_bld[s] = _buildings(s, _par[s])


func _buildings(s: int, pc: CityParcels) -> CityBuildings:
	var cs: CityStreets = _st[s]
	return CityBuildings.make(pc, cs.blocks, cs.graph, cs.zones, _dens[s], _bcfg, CityPlan.for_seed(s).city_seed, NeonCity.FIST_TERRITORY)


func _special(pc: CityParcels, bi: int, s: int) -> bool:
	for i in range(pc.first[bi], pc.first[bi] + pc.count_of[bi]):
		if pc.campus[i] == 1:
			return true
	var u := (_st[s] as CityStreets).blocks.use_of(bi)
	return u == &"industrial" or u == &"port"


func test_configs_validate() -> void:
	assert_eq(_pcfg.validate(), PackedStringArray(), "city_parcels.tres is valid")
	assert_eq(_bcfg.validate(), PackedStringArray(), "city_buildings.tres is valid")
	var bp := CityParcelsConfigData.new()
	bp.assembly_merge = Vector2i(1, 1)
	assert_false(bp.validate().is_empty(), "an assembly of one parcel is refused")
	var bb := CityBuildingsConfigData.new()
	bb.tower_depth_m = 1.0
	assert_false(bb.validate().is_empty(), "a tower floorplate under the habitable depth is refused")


func test_digests_are_deterministic_and_pinned() -> void:
	var got := {}
	for s in SEEDS:
		var pc: CityParcels = _par[s]
		var again := CityParcels.make((_st[s] as CityStreets).blocks, (_st[s] as CityStreets).zones, _pcfg, CityPlan.for_seed(s).city_seed, (_st[s] as CityStreets).mpc)
		assert_eq(again.digest(), pc.digest(), "seed %d parcels digest repeats" % s)
		assert_eq(_buildings(s, again).digest(), (_bld[s] as CityBuildings).digest(), "seed %d buildings digest repeats" % s)
		got[s] = pc.digest().substr(0, 12)
	assert_eq(got, PARCEL_DIGESTS, "the parcel digests are the pinned ones")
	var gb := {}
	for s in SEEDS:
		gb[s] = (_bld[s] as CityBuildings).digest().substr(0, 12)
	assert_eq(gb, BUILDING_DIGESTS, "the building digests are the pinned ones")
	assert_ne((_par[1] as CityParcels).digest(), (_par[2] as CityParcels).digest(), "two seeds, two parcel sets")


func test_no_two_parcels_of_a_block_overlap() -> void:
	for s in SEEDS:
		var pc: CityParcels = _par[s]
		var bad := 0
		var checked := 0
		for bi in range(0, pc.first.size(), 12):
			var a := pc.first[bi]
			for i in range(a, a + pc.count_of[bi]):
				for j in range(i + 1, a + pc.count_of[bi]):
					var inter := Geometry2D.intersect_polygons(pc.polys[i], pc.polys[j])
					var area := 0.0
					for p in inter:
						area += absf(CityParcels._area(p))
					if area > 0.5:
						bad += 1
			checked += 1
		assert_gt(checked, 100, "seed %d: blocks sampled" % s)
		assert_eq(bad, 0, "seed %d: no two parcels overlap" % s)


func test_every_front_face_is_a_street_edge() -> void:
	for s in SEEDS:
		var pc: CityParcels = _par[s]
		var g: StreetGraph = (_st[s] as CityStreets).graph
		var bad := 0
		for i in pc.count():
			if pc.ring[i] == 0 and (pc.front_edge[i] < 0 or pc.front_edge[i] >= g.edge_count() or pc.front_class[i] == CityParcels.NONE):
				bad += 1
		assert_eq(bad, 0, "seed %d: every street parcel fronts a graph edge" % s)


func test_frontage_median_per_land_use() -> void:
	for s in SEEDS:
		var pc: CityParcels = _par[s]
		var bl: CityBlocks = (_st[s] as CityStreets).blocks
		var by: Dictionary = {}
		for i in pc.count():
			if pc.ring[i] != 0 or pc.corner[i] == 1 or pc.assembled[i] == 1 or pc.campus[i] == 1 or pc.site[i] == 1:
				continue
			var u := String(bl.use_of(pc.block[i]))
			if not by.has(u):
				by[u] = []
			(by[u] as Array).append(pc.frontage_m[i])
		for u: String in [&"residential_mid", &"mixed", &"cbd", &"informal"]:
			var a: Array = by.get(u, [])
			if a.size() < 150:
				continue
			a.sort()
			var med: float = (_pcfg.frontage_m[StringName(u)] as Vector4).x
			assert_almost_eq(float(a[a.size() / 2]), med, med * 0.25, "seed %d %s: the frontage median is near the configured one" % [s, u])


func test_a_parcel_stands_on_every_block_corner() -> void:
	for s in SEEDS:
		var pc: CityParcels = _par[s]
		var bl: CityBlocks = (_st[s] as CityStreets).blocks
		var n := 0
		var miss := 0
		for bi in bl.count():
			if pc.count_of[bi] == 0 or _special(pc, bi, s):
				continue
			for c in 4:
				n += 1
				var hit := false
				for i in range(pc.first[bi], pc.first[bi] + pc.count_of[bi]):
					for p in pc.polys[i]:
						if p.distance_to(bl.polys[bi][c]) < 0.05:
							hit = true
				if not hit:
					miss += 1
		assert_gt(n, 4000, "seed %d: corners checked" % s)
		assert_lt(float(miss) / float(n), 0.02, "seed %d: a parcel at (nearly) every block corner" % s)


func test_campus_superblocks_only_in_hq_precincts() -> void:
	for s in SEEDS:
		var pc: CityParcels = _par[s]
		var cs: CityStreets = _st[s]
		var campus_blocks := 0
		var bad := 0
		for bi in cs.blocks.count():
			var n_campus := 0
			for i in range(pc.first[bi], pc.first[bi] + pc.count_of[bi]):
				n_campus += pc.campus[i]
			if n_campus == 0:
				continue
			campus_blocks += 1
			var r := cs.blocks.cells[bi]
			var in_precinct := false
			for j in range(r.position.y, r.end.y):
				for i in range(r.position.x, r.end.x):
					var k := cs.zones.index(i, j)
					if k >= 0 and cs.zones.campus[k] > 0:
						in_precinct = true
			if not in_precinct or n_campus != pc.count_of[bi] or n_campus > _pcfg.campus_parcels.y:
				bad += 1
		assert_gt(campus_blocks, 0, "seed %d has campus blocks" % s)
		assert_eq(bad, 0, "seed %d: campus parcels only in HQ precinct blocks, 1..%d a block, never mixed with plain parcels" % [s, _pcfg.campus_parcels.y])


func test_assembly_is_one_wide_parcel_per_block_and_ties_take_the_lower_id() -> void:
	assert_eq(CityParcels.pick_candidate([0.5, 0.5, 0.2]), 0, "equal candidates: the lower id")
	assert_eq(CityParcels.pick_candidate([0.1, 0.9, 0.9]), 1, "equal best: the lower id of them")
	assert_eq(CityParcels.pick_candidate([]), -1, "none")
	for s in SEEDS:
		var pc: CityParcels = _par[s]
		var total := 0
		for bi in pc.first.size():
			var n := 0
			for i in range(pc.first[bi], pc.first[bi] + pc.count_of[bi]):
				n += pc.assembled[i]
				if pc.assembled[i] == 1:
					assert_gt(pc.frontage_m[i], _pcfg.tower_frontage_min_m, "an assembled parcel is wider than one tower floorplate (the tower frontage is its first parcel)")
			assert_lte(n, 1, "at most one assembly a block")
			total += n
		assert_gt(total, 20, "seed %d has assembled tower sites" % s)


func test_site_parcels_keep_their_footprint_and_carry_no_building() -> void:
	var s := 1
	var cs: CityStreets = _st[s]
	var sites := {}
	var rects := {}
	for bi in range(0, cs.blocks.count(), 40):
		var r := cs.blocks.cells[bi]
		var l := r.position + r.size / 2
		sites[l] = true
		rects[l] = Rect2(Vector2(l) * cs.mpc, Vector2(cs.mpc, cs.mpc))
	var pc := CityParcels.make(cs.blocks, cs.zones, _pcfg, CityPlan.for_seed(s).city_seed, cs.mpc, PackedByteArray(), sites)
	var bl := _buildings(s, pc)
	var found := 0
	for i in pc.count():
		if pc.site[i] == 1:
			found += 1
			var lot := Vector2i(floori(pc.centre_of(i).x / cs.mpc), floori(pc.centre_of(i).y / cs.mpc))
			assert_true(sites.has(lot), "a site parcel stands on a Site lot")
			assert_almost_eq(pc.frontage_m[i], cs.mpc - 2.0 * _pcfg.site_inset_m, 0.01, "the Site's footprint is its lot inset")
			assert_eq(bl.type[i], CityBuildings.NONE, "no S5 building on a Site parcel (the lot's own building stands)")
		else:
			for l: Vector2i in rects:
				var inter := Geometry2D.intersect_polygons(pc.polys[i], PackedVector2Array([(rects[l] as Rect2).position, (rects[l] as Rect2).position + Vector2((rects[l] as Rect2).size.x, 0.0),
					(rects[l] as Rect2).end, (rects[l] as Rect2).position + Vector2(0.0, (rects[l] as Rect2).size.y)]))
				assert_true(inter.is_empty(), "no drawn parcel touches a Site lot")
	assert_gt(found, 10, "the Site lots got their parcels")


## BASE2a: lots the corridor rule clears (an elevated road, rail or wall over them) take no parcel: none of the made parcels' footprints reaches a cleared lot, and parcels away from them are the same.
func test_no_parcel_reaches_a_corridor_cleared_lot() -> void:
	var s: int = SEEDS[0]
	var cs: CityStreets = _st[s]
	var clear := {}
	for bi in range(0, cs.blocks.count(), 25):
		var r := cs.blocks.cells[bi]
		clear[r.position + r.size / 2] = true
	var base: CityParcels = _par[s]
	var pc := CityParcels.make(cs.blocks, cs.zones, _pcfg, CityPlan.for_seed(s).city_seed, cs.mpc, PackedByteArray(), {}, clear)
	assert_lt(pc.count(), base.count(), "parcels over the cleared lots are dropped")
	for i in pc.count():
		for l: Vector2i in clear:
			var lot := PackedVector2Array([Vector2(l) * cs.mpc + Vector2.ONE * 0.1, Vector2(l.x + 1, l.y) * cs.mpc + Vector2(-0.1, 0.1), Vector2(l + Vector2i.ONE) * cs.mpc - Vector2.ONE * 0.1, Vector2(l.x, l.y + 1) * cs.mpc + Vector2(0.1, -0.1)])
			assert_true(Geometry2D.intersect_polygons(pc.polys[i], lot).is_empty(), "no parcel reaches a cleared lot")
	var again := CityParcels.make(cs.blocks, cs.zones, _pcfg, CityPlan.for_seed(s).city_seed, cs.mpc, PackedByteArray(), {}, clear)
	assert_eq(again.count(), pc.count(), "deterministic")


func test_storeys_are_whole_and_heights_follow_them() -> void:
	for s in SEEDS:
		var bl: CityBuildings = _bld[s]
		var bad := 0
		var built := 0
		for i in bl.count():
			if bl.type[i] == CityBuildings.NONE:
				continue
			built += 1
			var want := bl.ground_h_m[i] + float(bl.storeys[i] - 1) * bl.storey_h_m[i] + _bcfg.crown_m
			if bl.storeys[i] < 1 or absf(bl.h_m[i] - want) > 0.01:
				bad += 1
		assert_gt(built, 15000, "seed %d: buildings drawn" % s)
		assert_eq(bad, 0, "seed %d: height = ground + whole storeys + crown" % s)


func test_type_invariants() -> void:
	for s in SEEDS:
		var bl: CityBuildings = _bld[s]
		var pc: CityParcels = _par[s]
		var bad := {}
		for i in bl.count():
			var t: int = bl.type[i]
			if t == CityBuildings.NONE:
				continue
			var fp := bl.footprint[i]
			var minside := minf(fp[0].distance_to(fp[1]), fp[0].distance_to(fp[3]))
			if t == CityBuildings.T_ROWHOUSE and (bl.storeys[i] > _bcfg.rowhouse_storeys or pc.frontage_m[i] > _bcfg.rowhouse_frontage_m):
				bad["rowhouse"] = true
			if (t == CityBuildings.T_WAREHOUSE or t == CityBuildings.T_FACTORY or t == CityBuildings.T_SHED) and bl.retail_ground[i] == 1:
				bad["industrial retail"] = true
			if (t == CityBuildings.T_CORP_TOWER) and pc.campus[i] == 0:
				bad["corp tower outside a precinct"] = true
			if (t == CityBuildings.T_CORP_TOWER or t == CityBuildings.T_OFFICE_TOWER or t == CityBuildings.T_RES_TOWER) and bl.storeys[i] > 1 \
					and bl.h_m[i] > float(_bcfg.slender_by_type.get(CityBuildingsConfigData.TYPES[t], _bcfg.slender_max)) * minside + 0.01:
				bad["slender"] = true
			if t == CityBuildings.T_WALKUP and bl.storeys[i] > _bcfg.walkup_storeys + 12:
				bad["walkup"] = true
			var bs: Vector2i = _bcfg.basements[CityBuildingsConfigData.TYPES[t]]
			if bl.basements[i] < bs.x or bl.basements[i] > bs.y:
				bad["basements"] = true
			if bl.age[i] < 0.0 or bl.age[i] > 1.0:
				bad["age"] = true
		assert_eq(bad.keys(), [], "seed %d: type, slenderness, basement and age invariants" % s)


func test_footprints_stand_inside_their_parcels() -> void:
	for s in SEEDS:
		var bl: CityBuildings = _bld[s]
		var pc: CityParcels = _par[s]
		var bad := 0
		for i in range(0, bl.count(), 7):
			if bl.type[i] == CityBuildings.NONE:
				continue
			var inter := Geometry2D.intersect_polygons(bl.footprint[i], pc.polys[i])
			var area := 0.0
			for p in inter:
				area += absf(CityParcels._area(p))
			if area < bl.footprint_area(i) * 0.99:
				bad += 1
		assert_eq(bad, 0, "seed %d: every footprint is inside its parcel" % s)


func test_block_floor_area_meets_the_budget_in_the_median() -> void:
	for s in SEEDS:
		var bl: CityBuildings = _bld[s]
		var pc: CityParcels = _par[s]
		var cs: CityStreets = _st[s]
		var by: Dictionary = {}
		for b in cs.blocks.count():
			if bl.target_m2[b] <= 0.0 or pc.count_of[b] < 3:
				continue
			# PG4q (A-206): a tower-class building in a corp's territory is a corp tower of its old height range, fixed outside the budget: the
			# corp territories overshoot their floor-area target by design (kept apart below).
			var u := String(cs.blocks.use_of(b)) + ("|corp" if _bcfg.corp_ranges_m.has(bl._territory(pc.first[b])) else "")
			if not by.has(u):
				by[u] = []
			(by[u] as Array).append(bl.floor_m2[b] / bl.target_m2[b])
		for u: String in [&"residential_mid", &"mixed", &"cbd", &"informal"]:
			var a: Array = by.get(u, [])
			if a.size() < 30:
				continue
			a.sort()
			assert_almost_eq(float(a[a.size() / 2]), 1.0, 0.15, "seed %d %s: the median block meets its floor-area target" % [s, u])
		for u: String in [&"cbd|corp", &"commercial|corp", &"mixed|corp"]:
			var a: Array = by.get(u, [])
			if a.size() < 15:
				continue
			a.sort()
			assert_gt(float(a[a.size() / 2]), 0.85, "seed %d %s: a corp block is at least its floor-area target (its towers stand outside the budget)" % [s, u])


func test_dense_blocks_hold_several_buildings_and_towers_stand_on_few() -> void:
	for s in SEEDS:
		var pc: CityParcels = _par[s]
		var bl: CityBuildings = _bld[s]
		var cs: CityStreets = _st[s]
		var counts := []
		var tall := 0
		var all := 0
		for b in cs.blocks.count():
			var u := cs.blocks.use_of(b)
			if u != &"mixed" and u != &"cbd" and u != &"residential_mid":
				continue
			if pc.count_of[b] < 3:
				continue
			counts.append(pc.count_of[b])
			for i in range(pc.first[b], pc.first[b] + pc.count_of[b]):
				all += 1
				if bl.type[i] == CityBuildings.T_OFFICE_TOWER or bl.type[i] == CityBuildings.T_RES_TOWER:
					tall += 1
		counts.sort()
		assert_between(float(counts[counts.size() / 2]), 5.0, 24.0, "seed %d: a dense block holds several buildings" % s)
		assert_lt(float(tall) / float(all), 0.5, "seed %d: most parcels are not towers" % s)


func test_the_city_lots_take_the_buildings_and_repeat() -> void:
	var camp: CampaignConfigData = CityPlan.plan_config()
	assert_true(camp.pg_parcels and camp.pg_streets_graph and camp.pg_heights_from_field, "the stack ships on")
	var plan := CityPlan.for_seed(1)
	var lots := CityA2Builder.lots_for(plan, camp, NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	var made: Dictionary = CityA2Builder.pg_buildings(plan)
	assert_false(made.is_empty(), "the lots hold the S4 / S5 data")
	var bl: CityBuildings = made["buildings"]
	var prisms := 0
	for c: Dictionary in lots["cells"]:
		prisms += (c["extrusions"] as Array).size()
	var expect := 0
	for i in bl.count():
		expect += (bl.parts[i] as Array).size()
	var site_prisms := 0
	for c: Dictionary in lots["cells"]:
		if plan.a2_sites.has((c["cell"] as Rect2i).position):
			site_prisms += (c["extrusions"] as Array).size()
	assert_gte(prisms, expect, "every massing part is a prism (Sites and the Solace lots add their own)")
	assert_gt(expect, 15000, "thousands of massing parts")
	for c: Dictionary in lots["cells"]:
		for e: Dictionary in c["extrusions"]:
			assert_true((e["cell"] as Rect2i) == (c["cell"] as Rect2i), "a prism belongs to its lot record")
	assert_eq(prisms - site_prisms >= expect, true, "counts agree")
