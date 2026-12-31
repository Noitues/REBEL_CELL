extends GutTest
## RC1 (designer rulings 2026-11-16, docs/design/campaign_b/REAL_CITY.md): Campaign B on the real city. For a sample of
## campaign seeds (each its own city seed): every station of the campaign street grid stands on a real building with
## its door on the city's main street network; every road raid (any source site, 1-3 lanes) and every site raid cuts a
## layout the validator accepts, every path cell holding a real street; every netrun room of an 8-layer site street and
## of the 10-layer HQ street is its own real building beside the netrun street; the map is a pure function (two builds
## agree) and the city differs by seed.

const SEEDS: Array[int] = [1, 2, 3, 4]
const TIERS := 3

var rcfg: BRaidConfigData = null
var ccfg: BCityConfigData = null
var _maps: Dictionary = {}


func before_all() -> void:
	rcfg = load("res://content/config/b_raid_config.tres")
	ccfg = BCityConfigData.shipped()


func _state(seed: int) -> BCampaignState:
	return BCampaignSession.new_campaign(seed).c


func _map(seed: int) -> BCityMap:
	if not _maps.has(seed):
		_maps[seed] = BCitySource.map_for(_state(seed), RngStreams.city_seed_for(seed), TIERS, ccfg)
	return _maps[seed]


## A road route from site (col, row) home: along its avenue to col 0, then the border road to our HQ.
func _road(m: BCityMap, col: int, row: int) -> Dictionary:
	var path: Array = []
	for c in range(col, -1, -1):
		path.append([c, row])
	if row != m.our_row:
		path.append([0, m.our_row])
	return {"path": path, "small": false, "sites": [{"idx": 0}]}


func _street_cells(m: BCityMap, lay: Dictionary, city: Dictionary) -> int:
	var o: Array = city["origin"]
	var cl: int = int(city["cell_lots"])
	var bad: int = 0
	for p in lay["paths"]:
		for c in (p as Dictionary)["cells"]:
			var any: bool = false
			for j in cl:
				for i in cl:
					if m._is_street(Vector2i(int(o[0]) + int(c[0]) * cl + i, int(o[1]) + int(c[1]) * cl + j)):
						any = true
			if not any:
				bad += 1
	return bad


func test_config_is_sound() -> void:
	assert_eq(ccfg.validate(), PackedStringArray())
	var rules: BCampaignRulesData = load(BCampaignSession.RULES_PATH)
	assert_true(rules.corps.has(ccfg.corp), "the city corp is a campaign corp")
	assert_eq(ccfg.corp, "Solace", "Always solace.")


func test_stations_stand_on_real_buildings() -> void:
	for seed in SEEDS:
		var m := _map(seed)
		assert_eq(m.problems, PackedStringArray(), "seed %d: %s" % [seed, m.problems])
		var bids: Dictionary = {}
		for k in m.places:
			var p: Dictionary = m.places[k]
			assert_true(m._is_street(p["door"]), "seed %d station %d: door on the main street network" % [seed, k])
			if p["kind"] == BCityMap.KIND_SITE:
				assert_false(bids.has(p["bid"]), "seed %d: station buildings are not shared" % seed)
				bids[p["bid"]] = true
		for s in _state(seed).sites:
			assert_false(m.site_place(String(s["id"])).is_empty(), "seed %d: site %s has a place" % [seed, s["id"]])




## Every road raid (each source x 1-3 lanes) under road cut `mode`; returns the 1-lane cell sizes.
func _roads(mode: StringName) -> Array:
	var cls: Array = []
	var c2: BCityConfigData = ccfg.duplicate()
	c2.road_cut = mode
	for seed in SEEDS:
		var m := _map(seed)
		var keep: BCityConfigData = m.cfg
		m.cfg = c2
		for col in range(1, TIERS + 1):
			for row in m.n_ch:
				for lanes in [1, 2, 3]:
					var r: Dictionary = m.raid_layout(_road(m, col, row), lanes, rcfg.grid_w, rcfg.grid_h, rcfg)
					var tag: String = "%s seed %d road %d.%d x%d" % [mode, seed, col, row, lanes]
					assert_eq(RaidLayoutValidator.rule_ids(r["errors"]), [] as Array[StringName], tag + " " + str(r["tries"]))
					assert_eq(_street_cells(m, r["layout"], r["city"]), 0, tag + ": every path cell holds a real street")
					if lanes == 1:
						cls.append(int(r["city"]["cell_lots"]))
					if mode == BCityConfigData.CUT_LAST_STRETCH:
						var ps: Array = r["layout"]["paths"]
						for k in range(1, ps.size()):
							var e: Array = ps[k]["cells"][0]
							assert_true(int(e[0]) == 0 or int(e[1]) == 0 or int(e[0]) == rcfg.grid_w - 1 or int(e[1]) == rcfg.grid_h - 1,
								tag + ": lane %d enters at the board edge" % k)
		m.cfg = keep
	IdSort.sort_ids(cls)
	gut.p("%s: road raid cell lots (1 lane, %d routes): min %d median %d max %d" % [mode, cls.size(), cls[0], cls[cls.size() / 2], cls[-1]])
	return cls


func test_road_raids_last_stretch() -> void:
	var cls: Array = _roads(BCityConfigData.CUT_LAST_STRETCH)
	assert_eq(cls[-1], ccfg.raid_cell_lots_min, "last stretch: every cell is raid_cell_lots_min lots")
	var m := _map(1)
	assert_gt(m.route_polyline(_road(m, 3, 0)["path"]).size(), 2, "the whole route as a line for the city map")


func test_road_raids_whole_route() -> void:
	_roads(BCityConfigData.CUT_WHOLE_ROUTE)


func test_site_raids_cut_legal_city_layouts() -> void:
	for seed in SEEDS:
		var m := _map(seed)
		for s in _state(seed).sites:
			var p: Dictionary = m.site_place(String(s["id"]))
			for lanes in [1, 2]:
				var rt: Dictionary = {"path": [[int(p["col"]), int(p["row"])]], "small": true}
				var r: Dictionary = m.raid_layout(rt, lanes, rcfg.grid_w, rcfg.grid_h, rcfg)
				var tag: String = "seed %d site %s x%d" % [seed, s["id"], lanes]
				if not (r["errors"] as Array).is_empty():
					gut.p("%s refused: %s" % [tag, r["tries"]])
				assert_eq(RaidLayoutValidator.rule_ids(r["errors"]), [] as Array[StringName], tag + " " + str(r["tries"]))
				assert_eq(_street_cells(m, r["layout"], r["city"]), 0, tag)


## RC4b (sites on straight runs move the stations, so every raid cut changes): on the whole RC sample (seeds 1-8 and
## campaign 11) every road raid (each source, 1-3 lanes, the shipped cut) and every site raid (1-2 lanes) still cuts a
## validator-legal layout of real streets, every path ending at the HQ (the validator's path_end_not_hq); prints how many
## cuts needed a retry or a fallback (RC1's ladder: coarser, fewer lanes, no stops) with the sites moved and at RC4's.
func test_rc4b_moved_sites_cut_legal_raids_on_the_sample() -> void:
	var rc4 := ccfg.duplicate() as BCityConfigData
	rc4.site_on_straight_run = false
	var lines := PackedStringArray()
	for v in [["RC4b (sites on straight runs)", ccfg], ["RC4 (nearest building)", rc4]]:
		var cfg: BCityConfigData = v[1]
		var cuts: int = 0
		var retried: int = 0
		var fewer: int = 0
		var nostops: int = 0
		for seed in [1, 2, 3, 4, 5, 6, 7, 8, 11]:
			var c := _state(seed)
			var m := BCitySource.map_for(c, RngStreams.city_seed_for(seed), TIERS, cfg)
			assert_eq(m.problems, PackedStringArray(), "seed %d: %s" % [seed, m.problems])
			var rts: Array = []
			for col in range(1, TIERS + 1):
				for row in m.n_ch:
					for lanes in [1, 2, 3]:
						rts.append([_road(m, col, row), lanes, "road %d.%d" % [col, row]])
			for s in c.sites:
				var p: Dictionary = m.site_place(String(s["id"]))
				if String(p.get("kind", "")) != BCityMap.KIND_SITE:
					continue
				for lanes in [1, 2]:
					rts.append([{"path": [[int(p["col"]), int(p["row"])]], "small": true}, lanes, "site %s" % s["id"]])
			for e in rts:
				var r: Dictionary = m.raid_layout(e[0], int(e[1]), rcfg.grid_w, rcfg.grid_h, rcfg)
				var tag: String = "%s seed %d %s x%d" % [v[0], seed, e[2], int(e[1])]
				assert_eq(RaidLayoutValidator.rule_ids(r["errors"]), [] as Array[StringName], tag + " " + str(r["tries"]))
				assert_eq(_street_cells(m, r["layout"], r["city"]), 0, tag + ": every path cell holds a real street")
				cuts += 1
				var tr: Array = r["tries"]
				if not tr.is_empty():
					retried += 1
				if (r["layout"]["paths"] as Array).size() < int(e[1]):
					fewer += 1
				if tr.size() == cfg.raid_cut_retries + int(e[1]):
					nostops += 1  # the ladder's last rung: the plain farthest-entry cut without the route's stops
		lines.append("%s: %d cuts legal, %d needed a retry, %d with fewer lanes, %d on the plain (no stops) cut" % [v[0], cuts, retried, fewer, nostops])
	gut.p("RUN RC4b raid cuts\n    " + "\n    ".join(lines))


## A street of `depth` layers, 4 rooms a layer (the widest web: every row taken).
func _street(depth: int, seed: int) -> StreetState:
	var s := StreetState.new()
	s.seed = seed
	s.depth = depth
	for l in depth:
		var layer: Array = []
		for i in StreetGenerator.ROWS:
			var n := StreetNodeState.new()
			n.id = (l + 1) * 10 + i + 1
			n.layer = l + 1
			n.idx = i
			n.row = i
			layer.append(n)
		s.layers.append(layer)
	return s


## RC1 / RC2 placement along the real walk (RC3: straight_run off; the straight run is test_b_street_run).
func test_netrun_rooms_are_real_buildings_on_the_street() -> void:
	var walk_cfg := ccfg.duplicate() as BCityConfigData
	walk_cfg.straight_run = false
	for seed in SEEDS:
		var m := BCitySource.map_for(_state(seed), RngStreams.city_seed_for(seed), TIERS, walk_cfg)
		for s in _state(seed).sites:
			var id: String = String(s["id"])
			var depth: int = 10 if id == BCampaignState.HQ else 8
			var st := _street(depth, int(s["seed"]))
			var line: Array[Vector2i] = m.netrun_street(id, depth)
			assert_gt(line.size(), 1, "seed %d %s: a netrun street" % [seed, id])
			for l in line:
				assert_true(m._is_street(l), "seed %d %s: the netrun street is real street" % [seed, id])
			for k in range(1, line.size()):
				assert_eq(absi(line[k].x - line[k - 1].x) + absi(line[k].y - line[k - 1].y), 1, "a walk")
			var rooms: Dictionary = m.rooms(id, st)
			var bids: Dictionary = {}
			var missing: int = 0
			for n in st.nodes():
				var r: Dictionary = m.room_lot(id, st, n.id)
				assert_false(r.is_empty(), "every node has a room")
				if not bool(r["building"]) and not bool(r["underground"]):
					missing += 1
					continue
				assert_false(bids.has(r["bid"]), "seed %d %s: room buildings are not shared" % [seed, id])
				bids[r["bid"]] = true
				if bool(r["underground"]):
					assert_true(m.open_lot(r["lot"]), "seed %d %s node %d: an underground room is under open land (RC2) %s" % [seed, id, n.id, r])
				elif r["bid"] != m.site_place(id).get("bid", ""):
					assert_true(m.drawn_building(m.cell_index_at(r["lot"])), "seed %d %s node %d: the room is a building the view draws (A-142) %s" % [seed, id, n.id, r])
				var c: Rect2i = r["cell"]
				var near: int = maxi(maxi(c.position.x - (r["street"] as Vector2i).x, (r["street"] as Vector2i).x - c.end.x + 1),
					maxi(c.position.y - (r["street"] as Vector2i).y, (r["street"] as Vector2i).y - c.end.y + 1))
				assert_lte(near, ccfg.room_search_lots * ccfg.room_search_steps + 2, "seed %d %s node %d: the room stands by its street lot %s" % [seed, id, n.id, r])
			assert_eq(missing, 0, "seed %d %s: every room found a building or an underground room (street %d lots)" % [seed, id, line.size()])
			assert_eq(rooms.size(), st.nodes().size())
			if id != BCampaignState.HQ:
				var last: StreetNodeState = st.layers[depth - 1][0]
				assert_eq(m.room_lot(id, st, last.id)["bid"], m.site_place(id)["bid"], "the last room is the site's own building")


## RC1b / A-142: the drawn-building predicate reads the heights the 3D city draws: every cell has one, and the floor
## (room_min_lots, room_min_bu) splits the city (some cells are pods / lawn, most are buildings).
func test_drawn_building_predicate() -> void:
	var m := _map(1)
	assert_eq(m.tops.size(), m.cells.size(), "a roof height per cell")
	var yes: int = 0
	var no: int = 0
	for k in m.cells.size():
		var want: bool = m.cells[k].get_area() >= ccfg.room_min_lots and m.tops[k] >= ccfg.room_min_bu
		assert_eq(m.drawn_building(k), want)
		if want:
			yes += 1
		else:
			no += 1
	assert_gt(yes, 0, "the city has drawn buildings")
	assert_false(m.drawn_building(-1))
	# PG5b (plate grain, 2026-11-19): at the plate's heights every cell of seed 1 clears the shipped floor, so the floor's cut is
	# checked with the floor raised to the median roof: cells under it are kept out, the rest are drawn.
	var tops: Array = Array(m.tops)
	tops.sort()
	var hi := ccfg.duplicate() as BCityConfigData
	hi.room_min_bu = float(tops[tops.size() / 2])
	var m2 := BCitySource.map_for(_state(1), RngStreams.city_seed_for(1), TIERS, hi)
	var no2: int = 0
	for k in m2.cells.size():
		var want2: bool = m2.cells[k].get_area() >= hi.room_min_lots and m2.tops[k] >= hi.room_min_bu
		assert_eq(m2.drawn_building(k), want2)
		if not want2:
			no2 += 1
	assert_gt(no2, 0, "the floor keeps some cells out (%d of %d with the shipped floor)" % [no, m.cells.size()])


func test_pure_and_seeded() -> void:
	var a := BCitySource.map_for(_state(1), RngStreams.city_seed_for(1), TIERS, ccfg)
	var b := _map(1)
	var ka: Array = a.places.keys()
	ka.sort()
	for k in ka:
		assert_eq(a.places[k]["bid"], b.places[k]["bid"], "same city, same stations")
	var ra: Dictionary = a.raid_layout(_road(a, 3, 0), 2, rcfg.grid_w, rcfg.grid_h, rcfg)
	var rb: Dictionary = b.raid_layout(_road(b, 3, 0), 2, rcfg.grid_w, rcfg.grid_h, rcfg)
	assert_eq(JSON.stringify(ra["layout"]), JSON.stringify(rb["layout"]), "same raid layout")
	var c := _map(2)
	var differ: bool = false
	for k in ka:
		if c.places.has(k) and c.places[k]["bid"] != a.places[k]["bid"]:
			differ = true
	assert_true(differ, "another campaign seed lays another city")


## City mode end to end: a campaign made with the city maker is Solace on its own city seed; its raid briefing gets a
## validator-legal layout cut from that city (gspec.city = where the board lies); the save says city mode and loads only
## with a city maker; golden mode (no maker) is unchanged.
func test_city_mode_campaign() -> void:
	var g := BCampaignSession.new_campaign(2, null, null, BCitySource.maker())
	assert_true(g.c.city_mode)
	assert_eq(g.c.corp, "Solace")
	assert_eq(g.c.city_seed, RngStreams.city_seed_for(2))
	assert_not_null(g.city)
	g.raid.begin_raid(int(g.raid.thr_list()[0]))
	var gsp: Dictionary = g.c.rctx["gspec"]
	assert_true(gsp.get("layout") is Dictionary, "the raid layout is the city's")
	assert_true(gsp.get("city") is Dictionary, "the board's place on the city")
	assert_eq(RaidLayoutValidator.rule_ids(RaidLayoutValidator.errors(gsp["layout"], rcfg)), [] as Array[StringName])
	assert_eq(g.raid.grid_of(gsp).w, rcfg.grid_w)
	var fresh := BCampaignSession.new_campaign(2, null, null, BCitySource.maker())
	var d: Dictionary = BCampaignSave.save(fresh)
	assert_eq(d["city_mode"], true)
	var back: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(d)), null, null, BCitySource.maker())
	assert_true(back is BCampaignSession, "a city save loads with the city maker")
	if back is BCampaignSession:
		assert_eq((back as BCampaignSession).c.city_seed, fresh.c.city_seed)
	assert_false(BCampaignSave.load_save(d) is BCampaignSession, "a city save needs its city")
	var gold := BCampaignSession.new_campaign(2)
	var rules: BCampaignRulesData = load(BCampaignSession.RULES_PATH)
	assert_false(gold.c.city_mode)
	assert_eq(gold.c.corp, rules.corps[(2 - 1) % rules.corps.size()], "golden mode keeps the prototype's pick")
	assert_eq(gold.c.city_seed, 0)


## A campaign's rules stand on the city's data: read back from disk (`BCityStore`) it is what was built, and the source gives it out without building.
func test_the_city_kept_on_disk_is_the_one_built() -> void:
	var store := BCityStore.new("user://test_city_kept")
	for seed in SEEDS:
		var cs := RngStreams.city_seed_for(seed)
		var built := BCitySource.city(cs)
		var key := BCitySource.key_of(cs)
		assert_true(store.write(key, built))
		var back := store.read(key)
		assert_eq(back.keys(), built.keys())
		for k: String in built:
			assert_true(typeof(back[k]) == typeof(built[k]) and var_to_bytes(back[k]) == var_to_bytes(built[k]) and back[k] == built[k], "%s of seed %d" % [k, seed])
			if built[k] is Array:
				assert_true((back[k] as Array).is_same_typed(built[k]), k)
		BCitySource._cache.erase(key)
		BCitySource.store = store
		assert_true(BCitySource.is_at_hand(cs))
		BCitySource.store = null
		assert_eq(var_to_bytes(BCitySource.city(cs)), var_to_bytes(built))
		BCitySource._cache[key] = built
		DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path_of(key)))
