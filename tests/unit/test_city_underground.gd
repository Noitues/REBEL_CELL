extends GutTest
## PG8a (procgen S8, PROCGEN_REDESIGN 2.8, designer A-195): the underground planner (Underground) lays a street edge's
## ground as strata in metres (bands, continuous runs of volumes) and the legal room boxes; BCityMap seats every netrun
## underground room in one. Pinned here: no two volumes overlap in a section; a basement stays inside its building's
## frontage lot; the sewer main lies under the carriageway centre; every netrun underground room lies inside a volume;
## the plan is a pure function of (edge, config, city seed) (digests, three seeds); and the rules guard: the planner moves
## no room to another node or kind, only the box it stands in (same nodes, places, kinds, tiers, lots, bids).

const SEEDS: Array[int] = [1, 2, 3]
const TIERS := 3

var ccfg: BCityConfigData = null
var ucfg: CityUndergroundConfigData = null
var _states: Dictionary = {}
var _maps: Dictionary = {}


func before_all() -> void:
	ccfg = BCityConfigData.shipped()
	ucfg = load(CityUndergroundConfigData.CONFIG_PATH)


func _state(seed: int) -> BCampaignState:
	if not _states.has(seed):
		_states[seed] = BCampaignSession.new_campaign(seed).c
	return _states[seed]


func _map(seed: int) -> BCityMap:
	if not _maps.has(seed):
		_maps[seed] = BCitySource.map_for(_state(seed), RngStreams.city_seed_for(seed), TIERS, ccfg, 0)  # RF1 (PZ2ON, pz2b..e): the old RC4b run placement (stretch 0); the final stretch has test_pz2b_final_stretch
	return _maps[seed]


func _street(c: BCampaignState, id: String) -> StreetState:
	var boss: bool = id == BCampaignState.HQ
	var st: StreetState = StreetGenerator.generate(int(c.site(id)["seed"]), 2, StreetGenerator.options(TakeoverContent.shared().lv("hqDepth") if boss else 0, boss), TakeoverContent.shared())
	st.site_id = id
	return st


func _ids(c: BCampaignState) -> Array[String]:
	var out: Array[String] = []
	for s in c.sites:
		out.append(String(s["id"]))
	out.append(BCampaignState.HQ)
	return out


## A synthetic edge exercising every kind: a basement building, open land, a tall CBD building, a metro line and a
## station, an undercity tunnel, a corp lot, a cross street.
func _edge() -> Dictionary:
	var lots: Array = []
	for i in 12:
		lots.append({"bid": "b%d" % (i / 3) if i % 4 != 3 else "", "top_bu": 30.0 if i == 5 else 8.0, "floors": 4 + i * 5, "open": i % 4 == 3,
			"junction": i == 6, "corp": i >= 10, "metro": 1 if i in [4, 5, 6] else (2 if i == 7 else 0), "tunnel": i in [1, 2]})
	return {"key": "test/edge", "lot_m": 10.0, "lots": lots}


func test_config_is_sound() -> void:
	assert_eq(ucfg.validate(), PackedStringArray())
	assert_true(ucfg.enabled)
	var bad := ucfg.duplicate() as CityUndergroundConfigData
	bad.sewer_d_m = 10.0
	assert_false(bad.validate().is_empty(), "a sewer through the gallery is refused")


func _overlap(a: Dictionary, b: Dictionary) -> bool:
	for ax in [["x0", "x1"], ["y0", "y1"], ["z0", "z1"]]:
		if float(a[ax[1]]) <= float(b[ax[0]]) + 0.0001 or float(b[ax[1]]) <= float(a[ax[0]]) + 0.0001:
			return false
	return true


## No two volumes overlap (the ground bands are the matrix they cut through): the synthetic edge and every real run.
func test_no_two_volumes_overlap() -> void:
	var plans: Array[Underground] = [Underground.make(_edge(), ucfg, 7)]
	for seed in SEEDS:
		var m := _map(seed)
		for id in _ids(_state(seed)):
			var st := _street(_state(seed), id)
			var u: Underground = m.underground_of(id, st)
			assert_not_null(u, "seed %d %s: a planner" % [seed, id])
			plans.append(u)
	for u in plans:
		var vols: Array[Dictionary] = []
		for s in u.strata:
			if not bool(s["band"]):
				vols.append(s)
		assert_gt(vols.size(), 0)
		for i in vols.size():
			for j in range(i + 1, vols.size()):
				if _overlap(vols[i], vols[j]):
					fail_test("%s: %s %s overlaps %s %s" % [u.edge_key, vols[i]["id"], vols[i]["kind"], vols[j]["id"], vols[j]["kind"]])
					return
	pass_test("no volumes overlap")


## A basement lies inside the frontage lot of its building's lots (its footprint) and the building a lot holds is its bid;
## the sewer main is a continuous run on the carriageway centre line (y = 0), inside the carriageway.
func test_basement_footprint_and_sewer_under_carriageway() -> void:
	var edge: Dictionary = _edge()
	var u := Underground.make(edge, ucfg, 7)
	var half: float = float(edge["lot_m"]) * 0.5
	var carr: float = float(edge["lot_m"]) * ucfg.carriageway_frac * 0.5
	var bases: int = 0
	var sewers: int = 0
	for s in u.strata:
		if s["kind"] == Underground.K_BASEMENT:
			bases += 1
			assert_gte(float(s["y0"]), half - 0.0001, "a basement stays out of the street")
			assert_lte(float(s["y1"]), half + float(edge["lot_m"]) + 0.0001, "a basement stays inside its frontage lot")
			for i in range(int(s["lot0"]), int(s["lot1"]) + 1):
				assert_eq(String((edge["lots"][i] as Dictionary)["bid"]), String(s["bid"]), "the basement's lots hold its building")
			assert_gte(float(s["x0"]), float(s["lot0"]) * float(edge["lot_m"]) - 0.0001)
			assert_lte(float(s["x1"]), float(int(s["lot1"]) + 1) * float(edge["lot_m"]) + 0.0001)
		if s["kind"] == Underground.K_SEWER:
			sewers += 1
			assert_lte(float(s["y0"]), 0.0)
			assert_gte(float(s["y1"]), 0.0)
			assert_lte(absf(float(s["y0"])), carr + 0.0001)
			assert_lte(absf(float(s["y1"])), carr + 0.0001)
			assert_eq(int(s["lot0"]), 0, "the sewer main runs the whole edge")
			assert_eq(int(s["lot1"]), 11)
			assert_eq((s["path"] as PackedVector3Array).size(), 2, "a centre line")
			assert_almost_eq((s["path"] as PackedVector3Array)[0].y, 0.0, 0.0001)
	assert_gt(bases, 0)
	assert_eq(sewers, 1, "one continuous sewer main")
	# the kinds laid: the HQ vault under the corp lots, the metro box and the station, a tunnel, a CBD sidewalk corridor
	var kinds: Dictionary = {}
	for s in u.strata:
		kinds[String(s["kind"])] = true
	for k in ["utility", "sewer", "storm", "basement", "service_corridor", "metro", "tunnel", "data_vault", "fill", "water_table", "rock"]:
		assert_true(kinds.has(k), "the planner lays %s" % k)


## Every netrun underground room (every site and the HQ, the shipped run mode) lies inside a volume: its slot is a legal
## room box of the street's planner, inside its stratum, at the room's depth; a room never sits without one.
func test_every_netrun_underground_room_lies_inside_a_volume() -> void:
	var seated: int = 0
	for seed in SEEDS:
		var m := _map(seed)
		assert_gt(m.m_per_bu, 0.0, "the metre scale reaches the map")
		for id in _ids(_state(seed)):
			var st := _street(_state(seed), id)
			var u: Underground = m.underground_of(id, st)
			var rooms: Dictionary = m.rooms(id, st)
			for nid in rooms:
				var r: Dictionary = rooms[nid]
				if not bool(r["underground"]):
					assert_false(r.has("slot"), "an above-grade room has no slot")
					continue
				assert_true(r.has("slot"), "seed %d %s node %d: an underground room is seated (%s)" % [seed, id, nid, r["under_kind"]])
				if not r.has("slot"):
					continue
				var s: Dictionary = r["slot"]
				seated += 1
				assert_true(u.slot_inside(s), "seed %d %s node %d: the slot lies inside its volume %s" % [seed, id, nid, s["volume"]])
				assert_true(bool(u.stratum(String(s["volume"]))["room"]), "a room volume")
				assert_lt(float(s["z0"]), float(s["z1"]))
				assert_almost_eq(float(r["depth_bu"]), Underground.bu_of(float(s["z1"]), m.m_per_bu), 0.001, "the depth is the box's bottom")
				assert_eq(int(s["lot"]), int(r["run_i"]), "the box is on the room's run lot")
				if String(r["under_kind"]) == BStreetRun.UNDER_BASEMENT:
					assert_eq(s["kind"], Underground.K_BASEMENT)
					var run: Dictionary = m.run_of(id, st.layers.size(), BCityMap.web_of(st))
					assert_eq(String(u.stratum(String(s["volume"]))["bid"]), String(run["frontage"][int(r["run_i"])]["bid"]), "under its building")
	assert_gt(seated, 20, "rooms were seated")


func _strip(rooms: Dictionary) -> String:
	var ids: Array = rooms.keys()
	ids.sort()
	var parts: PackedStringArray = []
	for nid in ids:
		var r: Dictionary = (rooms[nid] as Dictionary).duplicate()
		r.erase("depth_bu")
		r.erase("slot")
		parts.append("%d=%s" % [nid, var_to_str(r)])
	return "\n".join(parts)


## The rules guard (as NS1): with the planner on, the netrun's outcome is the one with it off: every node keeps a room,
## on the same lot / building / storey / kind / tier; only the box (depth_bu, slot) may differ. The planner is the one
## thing switched, through its config. Also the frame rule: every frame's span stays within the cap, or the tier floor.
func test_rules_outcome_unchanged_by_the_planner() -> void:
	var off := ucfg.duplicate() as CityUndergroundConfigData
	off.enabled = false
	var differing: int = 0
	for seed in [1, 2, 3, 4]:
		var on_map := _map(seed)
		var off_map := BCityMap.make(BCitySource.city(RngStreams.city_seed_for(seed)), BCityMap.graph_of(_state(seed), TIERS), ccfg)
		off_map.underground_cfg = off
		assert_null(off_map.underground_of(_ids(_state(seed))[0], _street(_state(seed), _ids(_state(seed))[0])), "off: no planner")
		for id in _ids(_state(seed)):
			var st := _street(_state(seed), id)
			var a: Dictionary = on_map.rooms(id, st)
			var b: Dictionary = off_map.rooms(id, st)
			assert_eq(a.size(), st.nodes().size(), "a room per node")
			assert_eq(_strip(a), _strip(b), "seed %d %s: same rooms, nodes and kinds, only the boxes differ" % [seed, id])
			for nid in a:
				if absf(float(a[nid]["depth_bu"]) - float(b[nid]["depth_bu"])) > 0.001:
					differing += 1
			var floor_bu: float = maxf(ccfg.underground_min_bu, ccfg.under_street_depth_bu)
			for f in on_map.frame_spans(id, st):
				assert_lte(float(f["span"]), maxf(ccfg.frame_span_max_bu, float(f["above"]) + floor_bu) + 0.001, "seed %d %s: the frame rule holds" % [seed, id])
	assert_gt(differing, 0, "the planner does change the boxes")


## Same edge, config and city seed = the same plan (digest); another seed or another edge key lays another one; three
## real seeds' runs are repeatable from a second map.
func test_plan_is_deterministic() -> void:
	var edge: Dictionary = _edge()
	assert_eq(Underground.make(edge, ucfg, 7).digest(), Underground.make(edge, ucfg, 7).digest())
	assert_ne(Underground.make(edge, ucfg, 7).digest(), Underground.make(edge, ucfg, 8).digest(), "another city seed")
	var e2: Dictionary = edge.duplicate()
	e2["key"] = "test/other"
	assert_ne(Underground.make(edge, ucfg, 7).digest(), Underground.make(e2, ucfg, 7).digest(), "another edge")
	assert_eq(Underground.slots_along(edge, ucfg, 7), Underground.make(edge, ucfg, 7).slots())
	for seed in SEEDS:
		var a := _map(seed)
		var b := BCitySource.map_for(_state(seed), RngStreams.city_seed_for(seed), TIERS, ccfg, 0)
		var id: String = _ids(_state(seed))[0]
		var st := _street(_state(seed), id)
		assert_eq(a.underground_of(id, st).digest(), b.underground_of(id, st).digest(), "seed %d: the same strata from two maps" % seed)


## The street_run() contract carries what the planner reads: underground_for(street_run) is the plan underground_of gives.
func test_street_run_contract_feeds_the_planner() -> void:
	for seed in SEEDS:
		var m := _map(seed)
		var id: String = _ids(_state(seed))[0]
		var st := _street(_state(seed), id)
		var run: Dictionary = m.street_run(id, st)
		assert_true(run.has("junction"), "seed %d: the run carries junction" % seed)
		var u: Underground = m.underground_for(run)
		assert_not_null(u, "seed %d: underground_for(street_run) is not null" % seed)
		assert_eq(u.digest(), m.underground_of(id, st).digest(), "seed %d: same digest as underground_of" % seed)


## Art's section view data (PG8a): with PG8A_DUMP set to a file path, writes the strata dump of the first netrun street of
## campaign seed 3 (Underground.to_dict plus the rooms' slots) as JSON; otherwise nothing is written.
func test_dump_strata_for_art() -> void:
	var path: String = OS.get_environment("PG8A_DUMP")
	if path == "":
		pass_test("no dump asked")
		return
	var seed: int = 3
	var c := _state(seed)
	var m := _map(seed)
	var id: String = String(c.sites[0]["id"])
	var st := _street(c, id)
	var u: Underground = m.underground_of(id, st)
	var rooms: Dictionary = m.rooms(id, st)
	var ids: Array = rooms.keys()
	ids.sort()
	var room_list: Array = []
	for nid in ids:
		var r: Dictionary = rooms[nid]
		room_list.append({"node": nid, "under_kind": r["under_kind"], "place": r["place"], "tier": r["tier"], "run_lot": r["run_i"], "depth_bu": r["depth_bu"], "slot": r.get("slot", {})})
	var dump: Dictionary = {"campaign_seed": seed, "city_seed": RngStreams.city_seed_for(seed), "site": id, "street_seed": int(c.site(id)["seed"]),
		"units": "metres: x along the edge, y across (0 = street centre, + = frontage side), z DOWN from grade; a room's depth_bu = slot z1 / m_per_bu",
		"m_per_bu": m.m_per_bu, "lot_bu": m.lot_bu,
		"api": "BCityMap.underground_of(site_id, street_state) -> Underground: to_dict() {edge, lot_m, lots, strata, slots}, strata, slots(), slots_at(lot, zone, kinds), stratum(id), slot_inside(slot); room record rec['slot']",
		"plan": u.to_dict(), "rooms": room_list}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(dump, "  "))
	f.close()
	assert_gt(u.strata.size(), 0)
