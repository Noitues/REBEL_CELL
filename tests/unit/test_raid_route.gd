extends GutTest
## SY6b (prototype v47 raid routes, campaign lever routeRule; ENGINE_ORDER section J): a raid's route is its target, the
## claimed sites on the way to our HQ (routeMaxStops), then HQ; a fallen stop moves the units alive (plus the leak
## carry) and the waves not yet played on; the HQ stop costs routeHqDmg per unit that reaches it (capped); Heat 100 is a
## routed raid (no PURGE). The page probes (tests/fixtures/b_raid/routes.json, tools/proto_web/export/route_fixture.js)
## check the stops, the stop transitions and the later stops' starts against the page; the campaign cases check
## routeRule 0 (= v46) and 1, preview == result at every stop, the seeded replay and the save inside a route, and the
## city-mode stops on real cities. Numbers come from the levers, never from the test.

const FIX := "res://tests/fixtures/b_raid/routes.json"
const LEVERS: Array[String] = ["routeRule", "routeMaxStops", "routeLeakCarry", "routeHqPerUnit", "routeFallbackFight"]

var K: RaidContent = null
var fx: Dictionary = {}
var _saved: Dictionary = {}


func before_all() -> void:
	K = RaidContent.shared()
	fx = JSON.parse_string(FileAccess.get_file_as_string(FIX))
	TakeoverFightConfig.proto_replay = true  # PRT1: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false


func before_each() -> void:
	var TK: TakeoverContent = TakeoverContent.shared()
	for k in LEVERS:
		_saved[k] = TK.levers[k]


func after_each() -> void:
	var TK: TakeoverContent = TakeoverContent.shared()
	for k in _saved:
		TK.levers[k] = _saved[k]


func _canon(v: Variant) -> String:
	return RaidDigest.canon(BRaidState.normalize(v))


# ---------------------------------------------------------------- the page probes

func test_route_stops_equal_the_page() -> void:
	var n: int = 0
	for b in fx["begins"]:
		var stops: Array = b["stops"]
		var tid: String = String(stops[0])
		var got: Array = RaidRoute.stops_of(tid, RaidRoute.grid_path(b["snap"], tid), int(b["lv"]["routeMaxStops"]))
		assert_eq(_canon(got), _canon(stops), "%s: the route's stops" % b["label"])
		assert_eq(String(got[-1]), RaidRoute.HQ, "every route ends at our HQ")
		n += 1
	gut.p("route stops: %d begins compared" % n)
	assert_gt(n, 4, "the route goldens and the campaigns open routed raids")


func test_stop_transitions_equal_the_page() -> void:
	var n: int = 0
	for t in fx["nexts"]:
		var lv: Dictionary = t["lv"]
		var carry: Dictionary = t["carry"]
		assert_eq(String(t["stops"][int(t["stop_idx"])]), String(t["target"]), "%s: the next stop is fought" % t["label"])
		assert_eq(String(t["sr_why"]), "route", "a later stop's why")
		var pre: Dictionary = t["pre"]
		if pre["rs"] == null:
			assert_eq((carry["units"] as Array).size(), 0, "%s: an evacuated stop carries no unit" % t["label"])
			continue
		var s: BRaidState = BRaidState.from_page(pre["rs"], K.cfg, K)
		var rev: Variant = {"units": pre["rev"]} if pre["rev"] is Array else null
		var units: Array = RaidRoute.carried_units(s, rev, int(lv["routeLeakCarry"]), bool(pre["evacd"]))
		assert_eq(_canon(units), _canon(carry["units"]), "%s: the carried units" % t["label"])
		var played: int = int(s.d["result"]["rounds"])
		assert_eq(_canon(RaidRoute.waves_left(s, played)), _canon(carry["waves"]), "%s: the waves not yet played" % t["label"])
		var min_r: int = int(lv["routeMinRounds"]) if int(lv["routeMinRounds"]) != 0 else 1
		assert_eq(maxi(min_r, s.lv.rounds - played), int(carry["rounds"]), "%s: the rounds of the next stop" % t["label"])
		var last: Dictionary = (t["slog"] as Array)[-1]
		assert_eq(int(last["carried"]), units.size(), "the stop log counts the carried units")
		assert_eq(int(last["waves"]), RaidRoute.wave_units(carry["waves"]), "the stop log counts the waves to come")
		n += 1
	gut.p("route transitions: %d compared" % n)
	assert_gt(n, 2, "the route goldens move fallen stops on")


func test_later_stops_start_equal_the_page() -> void:
	var n: int = 0
	for st in fx["stops"]:
		var lv: Dictionary = st["lv"]
		var ns: Dictionary = st["new_state"]
		assert_eq(RaidRoute.stop_seed(int(st["raid_seed"]), int(st["stop_idx"])), int(ns["seed"]), "%s: the stop's state seed" % st["label"])
		var s: BRaidState = BRaidState.from_page(ns["raw"], K.cfg, K)
		RaidRoute.apply_carry(s, st["carry"], int(lv["routeCarryPct"]), int(lv["routeNextWavePct"]))
		var start: Dictionary = BRaidState.normalize((st["start"] as Dictionary).duplicate(true))
		assert_eq(_canon(s.d["corp"]), _canon(start["corp"]), "%s: the carried units at the start of their lanes" % st["label"])
		assert_eq(_canon(s.d["waves"]), _canon(start["waves"]), "%s: the carried waves" % st["label"])
		assert_eq(int(s.d["uid"]), int(start["uid"]), "%s: the unit ids" % st["label"])
		n += 1
	gut.p("later stops: %d starts compared" % n)
	assert_gt(n, 2, "the route goldens fight later stops")


func test_grid_path_rules() -> void:
	# our HQ row 1; B2 (col 2, row 0) -> west to A? / south to row 1: a site beats the Border Rd, the lower id wins a tie
	var snap: Dictionary = {"city": {"ourRow": 1, "nCh": 3, "sites": [
		{"id": "A1", "col": 1, "row": 0, "state": "claimed"}, {"id": "B1", "col": 2, "row": 1, "state": "claimed"},
		{"id": "B2", "col": 2, "row": 0, "state": "claimed"}, {"id": "A2", "col": 1, "row": 1, "state": "open"}]}}
	assert_eq(_canon(RaidRoute.grid_path(snap, "B2")), _canon(["A1"]), "west (A1) beats south (B1) by id; A1 -> Border Rd")
	assert_eq(_canon(RaidRoute.stops_of("B2", ["A1", "B1"], 2)), _canon(["B2", "B1", "HQ"]), "routeMaxStops 2 keeps the stop nearest HQ")
	assert_eq(_canon(RaidRoute.stops_of("B2", ["A1", "B1"], 0)), _canon(["B2", "A1", "B1", "HQ"]), "0 = no cap")
	assert_eq(_canon(RaidRoute.stops_of("HQ", [], 2)), _canon(["HQ"]), "no claimed site: the route is our HQ")
	assert_eq(RaidRoute.fold_lane(3, 2), 1, "lane 3 folds onto lane 1 of 2")
	assert_eq(RaidRoute.fold_lane(null, 2), 1, "no lane = lane 1")
	assert_eq(RaidRoute.words(["B2", "C1", "HQ"], ["B2"], "FELL"), "B2 (FELL) > C1 > HQ")


# ---------------------------------------------------------------- the campaign

func _started(seed: int = 2) -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(seed)
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	return g


## Two claimed sites on one chain, tier 2 (the target, with the first operative and one launch) and tier 1 (nobody);
## the second operative at HQ. Returns [g, target, via].
func _two_sites(seed: int = 2) -> Array:
	var g := _started(seed)
	var t1: Dictionary = {}
	var t2: Dictionary = {}
	for x in g.c.sites:
		if int(x["col"]) == 1 and int(x["row"]) == g.c.our_row:
			t1 = x
		if int(x["col"]) == 2 and int(x["row"]) == g.c.our_row:
			t2 = x
	for s in [t1, t2]:
		s["state"] = "claimed"
		g.c.claim_seq += 1
		s["claimedAt"] = g.c.claim_seq
		s["assets"] = {}
	g.stn()
	g.c.stn_at[g.c.crew[0].id] = String(t2["id"])
	g.c.stn_launches[String(t2["id"])] = 1
	return [g, t2, t1]


func test_route_rule_0_is_v46_heat_100_is_the_purge() -> void:
	TakeoverContent.shared().levers["routeRule"] = 0
	var a := _two_sites()
	var g: BCampaignSession = a[0]
	g.raid.begin_raid(g.K.lv("heatPurge"))
	assert_true(bool(g.c.rctx["purge"]), "routeRule 0: the last mark is the PURGE")
	assert_false(g.c.rctx.has("stops"), "no route stops under routeRule 0")
	var g2: BCampaignSession = _two_sites()[0]
	g2.raid.begin_raid(g2.K.lv(g2.cr.heat_mark_levers[0]))
	assert_false(g2.c.rctx.has("stops"), "a v46 site raid has no stops")
	assert_false(g2.raid.route_next(), "no move on under routeRule 0")


func test_route_rule_1_heat_100_is_a_routed_raid() -> void:
	TakeoverContent.shared().levers["routeRule"] = 1
	var a := _two_sites()
	var g: BCampaignSession = a[0]
	g.raid.begin_raid(g.K.lv("heatPurge"))
	assert_false(bool(g.c.rctx["purge"]), "routeRule 1: no PURGE")
	assert_true(bool(g.c.rctx["route"]["small"]), "the Heat 100 raid is a site raid")
	assert_false(bool(g.c.rctx["route"].get("recall", false)), "no recall")
	assert_eq(String(g.c.rctx["name"]), "Raid 4 (Heat %d)" % g.K.lv("heatPurge"))
	assert_eq(_canon(g.c.rctx["stops"]), _canon([a[1]["id"], a[2]["id"], "HQ"]), "target, the claimed site on the way, HQ")


## Plays the raid's rounds to its end with preview == result at every round; returns the rounds played.
func _play(g: BCampaignSession) -> int:
	var n: int = 0
	while g.c.screen == BCampaignState.SCREEN_RAID and g.c.rs != null and g.c.rs.d.get("result") == null and n < 30:
		var fc: Variant = RaidRoundResolver.forecast(g.c.rs, g.RK)
		var r: Dictionary = g.move("round")
		assert_true(bool(r["ok"]), "round %d starts" % n)
		if fc != null and g.c.rev != null:
			assert_eq(RaidDigest.first_diff(fc["frames"], g.c.rev["frames"], "frames"), "", "preview == result")
		n += 1
	return n


func test_a_fallen_route_moves_on_to_hq() -> void:
	TakeoverContent.shared().levers["routeRule"] = 1
	var a := _two_sites()
	var g: BCampaignSession = a[0]
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	var hq0: int = g.c.hq_hp
	# evacuating the target is a fall in round 0: every wave moves on
	assert_true(bool(g.move("evac:%d" % g.c.crew[0].id)["ok"]), "the target's operative evacuates")
	assert_eq(g.c.screen, BCampaignState.SCREEN_BRIEF, "the next stop's briefing")
	assert_eq(int(g.c.rctx["stopIdx"]), 1)
	assert_eq(_canon(g.c.rctx["fell"]), _canon([a[1]["id"]]))
	assert_eq(String(g.c.rctx["sr"]["target"]), String(a[2]["id"]), "the claimed site on the way")
	assert_eq(int(g.c.rctx["carry"]["rounds"]), maxi(g.K.lv("routeMinRounds"), g.K.lv("siteRaidRounds")), "every round is still to play")
	assert_false(bool(g.raid.evac_why(g.c.crew[1].id).is_empty()), "nobody evacuates at a later stop")
	assert_ne(BWords.route_banner(g.raid.route_banner()), "", "the stop banner")
	var seen_hq: bool = false
	var guard: int = 0
	while g.c.screen == BCampaignState.SCREEN_BRIEF and guard < 4:
		guard += 1
		if String(g.c.rctx["sr"]["kind"]) == BCampaignRaid.KIND_HQ:
			seen_hq = true
		assert_true(bool(g.move("deploy")["ok"]), "deploy at stop %d" % (int(g.c.rctx["stopIdx"]) + 1))
		_play(g)
		assert_true(bool(g.move("continue")["ok"]), "continue")
	assert_eq(g.c.screen, BCampaignState.SCREEN_AFTER, "the raid is over")
	var rec: Dictionary = g.c.after
	assert_eq(String(rec["grade"]), BCampaignRaid.GRADE_OVERRUN, "a fallen stop makes an overrun")
	assert_true((rec["fell"] as Array).has(a[1]["id"]), "rec.fell")
	assert_eq((rec["stops"] as Array).size(), (rec["fell"] as Array).size() + 1, "one record per stop")
	var last: Dictionary = (rec["stops"] as Array)[-1]
	if seen_hq and bool(rec["reached"]):
		var want: int = mini(g.K.lv("routeHqDmg") * maxi(1, int(rec["leaked"])), RaidSiteBuilder.hq_cap(g.c.hq_max, g.cc))
		assert_eq(int(rec["hqDmg"]), want, "per-unit HQ damage, capped")
		assert_eq(int(last["hq"]), want)
	else:
		assert_eq(int(rec["hqDmg"]), 0, "a route that ended at a site never touches HQ")
	assert_eq(g.c.hq_hp, clampi(hq0 - int(rec["hqDmg"]), 0, g.c.hq_max))
	for o in g.c.crew:
		var at: String = g.c.station_of(o.id)
		assert_true(at == BCampaignState.HQ or String(g.c.site(at)["state"]) == "claimed", "%s stands on a claimed station after the raid" % o.cs)


const Golden := preload("res://tests/unit/test_campaign_golden.gd")


## The first stop transition inside a campaign golden (route_fixture.js): the golden move index of that `continue`.
func _campaign_transition() -> Array:
	for t in fx["nexts"]:
		var lab: String = String(t["label"])
		if lab.begins_with("0") and lab.contains("_seed"):
			var parts: PackedStringArray = lab.split(" move ")
			return [parts[0], int(parts[1])]
	return []


func test_a_route_replays_and_saves_inside_a_later_stop() -> void:
	TakeoverContent.shared().levers["routeRule"] = 1
	var runs: Array = []
	for k in 2:
		var g0: BCampaignSession = _two_sites()[0]
		g0.raid.begin_raid(g0.K.lv(g0.cr.heat_mark_levers[0]))
		g0.move("evac:%d" % g0.c.crew[0].id)
		runs.append(g0)
	assert_eq(_canon((runs[0] as BCampaignSession).digest()), _canon((runs[1] as BCampaignSession).digest()), "same inputs, same campaign")
	assert_eq(_canon((runs[0] as BCampaignSession).c.rctx["carry"]), _canon((runs[1] as BCampaignSession).c.rctx["carry"]), "same carry")
	assert_true(int(BCampaignSave.VERSION) >= 6, "save format 6 or later (v47 routes; 7 = PTT2a talent wheel)")
	var ct: Array = _campaign_transition()
	assert_false(ct.is_empty(), "a campaign golden moves a fallen stop on")
	if ct.is_empty():
		return
	# the campaign golden stopped right after the transition (the next stop's briefing)
	var r: Dictionary = Golden.replay(String(ct[0]), [], int(ct[1]) + 1)
	var g: BCampaignSession = r["session"]
	assert_eq(String(r["diff"]), "", "the golden replays to the transition")
	assert_eq(g.c.screen, BCampaignState.SCREEN_BRIEF, "the next stop's briefing")
	assert_gt(int(g.c.rctx.get("stopIdx", 0)), 0, "a later stop")
	var sv: Dictionary = BCampaignSave.save(g)
	assert_true(sv["route"] is Dictionary, "the save holds the route at the stop-2 briefing")
	var back: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(sv)))
	assert_true(back is BCampaignSession, "the save at a later stop's briefing loads: %s" % str(back if back is Dictionary else ""))
	if back is BCampaignSession:
		assert_eq(_canon((back as BCampaignSession).c.rctx["carry"]), _canon(g.c.rctx["carry"]), "the carry replays")
	var old: Dictionary = sv.duplicate(true)
	old["version"] = 5
	assert_eq(String(BCampaignSave.load_save(old)["why"]), BCampaignSave.WHY_OLD, "a format 5 save is refused with the reason")
	var other: Dictionary = sv.duplicate(true)
	other["route_rule"] = 0
	assert_eq(String(BCampaignSave.load_save(other)["why"]), BCampaignSave.WHY_ROUTE, "a save of the other routeRule is refused")
	var moved: Dictionary = sv.duplicate(true)
	moved["route"]["stopIdx"] = 0
	assert_eq(String(BCampaignSave.load_save(moved)["why"]), BCampaignSave.WHY_DRIFT, "a save whose route does not replay is refused")
	# inside the later stop: the golden's own save points (save, load, go on) end where the no-save run ends
	var base: Dictionary = Golden.replay(String(ct[0]), [], int(ct[1]) + 12)
	var r2: Dictionary = Golden.replay(String(ct[0]), [int(ct[1]) + 2, int(ct[1]) + 6], int(ct[1]) + 12)
	assert_eq(String(r2["diff"]), "", "saves inside the later stop replay every checkpoint")
	assert_eq(RaidDigest.canon(r2["digest"]), RaidDigest.canon(base["digest"]), "save + load inside stop 2 = the no-save run")


func test_city_mode_stops_follow_the_real_streets() -> void:
	TakeoverContent.shared().levers["routeRule"] = 1
	var maker: Callable = BCitySource.maker()
	for seed in [1, 2]:
		var g: BCampaignSession = BCampaignSession.new_campaign(seed, null, null, maker)
		assert_true(g.city != null, "city mode on seed %d" % seed)
		for x in g.c.sites:
			if int(x["col"]) >= 1 and int(x["col"]) <= 2:
				x["state"] = "claimed"
		var cap: int = g.K.lv("routeMaxStops")
		var n: int = 0
		for x in g.c.sites:
			if String(x["state"]) != "claimed":
				continue
			var st: Array = g.raid.route_stops(String(x["id"]))
			assert_eq(String(st[0]), String(x["id"]), "the target is stop 1")
			assert_eq(String(st[-1]), RaidRoute.HQ, "seed %d %s: the route ends at our HQ" % [seed, x["id"]])
			assert_true(cap <= 0 or st.size() <= cap + 1, "routeMaxStops honored")
			var seen: Dictionary = {}
			for id in st.slice(1, st.size() - 1):
				assert_eq(String(g.c.site(String(id))["state"]), "claimed", "a stop is a claimed site")
				assert_false(seen.has(id), "no stop twice")
				seen[id] = true
			assert_eq(_canon(st), _canon(g.raid.route_stops(String(x["id"]))), "the same city gives the same stops")
			n += 1
		assert_gt(n, 3, "seed %d: routes checked" % seed)
	# ties by id: two sites at the same walk index are listed by id
	assert_true(IdSort.less("A1", "B1"))


## RB2 (designer 2026-11-20, "Entry gap 3 to 4 lots"): the entry gap is 4 lots, and where a window cannot hold it (the four
## outer-site raids RB1 measured: seeds 4 and 8 row 0 column 3, seeds 3 and 10 row 1 column 3) the gap is clamped lower so the
## raid still builds a stop-0 grid; every other raid keeps entries at least `raid_entry_gap` apart. A raid starts the way
## tools/raid/rb1_free_cells.gd starts one (claimed sites 1..column of the row, the operative stationed at the target).
func _raid_at(seed: int, row: int, tcol: int) -> BCampaignSession:
	TakeoverContent.shared().levers["routeRule"] = 1
	var g: BCampaignSession = BCampaignSession.new_campaign(seed, null, null, BCitySource.maker())
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	var target: Dictionary = {}
	for x in g.c.sites:
		if int(x["row"]) == row and int(x["col"]) >= 1 and int(x["col"]) <= tcol:
			x["state"] = "claimed"
			g.c.claim_seq += 1
			x["claimedAt"] = g.c.claim_seq
			x["assets"] = {}
			if int(x["col"]) == tcol:
				target = x
	g.stn()
	g.c.stn_at[g.c.crew[0].id] = String(target["id"])
	g.c.stn_launches[String(target["id"])] = 1
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	return g


func _min_entry_gap(gr: RaidGrid) -> int:
	var cells: Array[int] = []
	for p in gr.paths:
		cells.append(p.cells[0])
	var best: int = 1 << 20
	for i in cells.size():
		for j in range(i + 1, cells.size()):
			best = mini(best, maxi(absi(cells[i] % gr.w - cells[j] % gr.w), absi(cells[i] / gr.w - cells[j] / gr.w)))
	return best


func test_entry_gap_is_clamped_only_where_the_window_cannot_hold_it() -> void:
	var gap: int = BCityConfigData.shipped().raid_entry_gap
	assert_eq(gap, 4, "the shipped entry gap is 4 lots")
	for t in [[4, 0, 3], [8, 0, 3], [3, 1, 3], [10, 1, 3]]:
		var g: BCampaignSession = _raid_at(int(t[0]), int(t[1]), int(t[2]))
		var gr: RaidGrid = g.raid.stop_grid(0)
		assert_true(gr != null and not gr.paths.is_empty(), "seed %d r%d_%d builds a stop-0 grid with a path" % [t[0], t[1], t[2]])
	var g1: BCampaignSession = _raid_at(1, 0, 1)
	var gr1: RaidGrid = g1.raid.stop_grid(0)
	assert_true(gr1 != null and not gr1.paths.is_empty(), "seed 1 r0_1 builds a stop-0 grid")
	if gr1.paths.size() > 1:
		assert_gte(_min_entry_gap(gr1), gap, "a window that holds the gap keeps entries that far apart")
	var again: RaidGrid = _raid_at(4, 0, 3).raid.stop_grid(0)
	assert_eq(_gsig(again), _gsig(_raid_at(4, 0, 3).raid.stop_grid(0)), "the clamped cut replays the same")


# ---------------------------------------------------------------- RR1: every stop's grid is fixed at raid start

## A grid's identity: every cell (id, road) and every site cell, in order.
func _gsig(grid: RaidGrid) -> String:
	var out: PackedStringArray = PackedStringArray()
	for cl in grid.cells:
		out.append("%d%s" % [cl.id, "r" if cl.road else "."])
	for q in grid.sites:
		out.append("%s@%d" % [String(q["id"]), int(q["cell"])])
	return "|".join(out)


## The signatures of every stop's grid as the raid start fixed them.
func _stop_sigs(g: BCampaignSession) -> Array:
	var out: Array = []
	for i in (g.c.rctx["stops"] as Array).size():
		var grid: RaidGrid = g.raid.stop_grid(i)
		assert_true(grid != null, "stop %d has its grid at raid start" % i)
		out.append(_gsig(grid) if grid != null else "")
	return out


func test_every_stop_grid_is_known_at_raid_start_and_matches_the_stop() -> void:
	TakeoverContent.shared().levers["routeRule"] = 1
	var g: BCampaignSession = _two_sites()[0]
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	var sigs: Array = _stop_sigs(g)
	assert_eq(sigs.size(), 3, "target, the site on the way, HQ")
	assert_eq(_gsig(g.raid.grid_of(g.c.rctx["gspec"])), sigs[0], "stop 1 is the grid it plays on")
	assert_null(g.raid.stop_grid(3), "outside the route: no grid")
	assert_null(g.raid.stop_grid(-1))
	# the stop the raid reaches is the grid it was shown (fresh build at that time == the fixed one)
	assert_true(bool(g.move("evac:%d" % g.c.crew[0].id)["ok"]), "the target's operative evacuates")
	assert_eq(int(g.c.rctx["stopIdx"]), 1)
	assert_eq(_gsig(g.raid.grid_of(g.c.rctx["gspec"])), sigs[1], "stop 2 plays on the grid shown at raid start")
	assert_eq(_stop_sigs(g), sigs, "the fixed grids did not move")


func test_later_stop_grids_ignore_what_the_player_does_in_between() -> void:
	TakeoverContent.shared().levers["routeRule"] = 1
	var a: BCampaignSession = _two_sites()[0]
	a.raid.begin_raid(a.K.lv(a.cr.heat_mark_levers[0]))
	var want: Array = _stop_sigs(a)
	# run b: another site is claimed on the way, Heat and credits change, a slot is asked for, rounds are played
	var b: BCampaignSession = _two_sites()[0]
	b.raid.begin_raid(b.K.lv(b.cr.heat_mark_levers[0]))
	assert_eq(_stop_sigs(b), want, "same seed, same fixed grids")
	b.c.heat += 7
	b.c.credits += 50
	for x in b.c.sites:
		if int(x["col"]) == 3 and String(x["state"]) != "claimed":
			x["state"] = "claimed"
			b.c.claim_seq += 1
			x["claimedAt"] = b.c.claim_seq
			x["assets"] = {}
	assert_true(bool(b.move("deploy")["ok"]), "deploy")
	_play(b)
	assert_eq(_stop_sigs(b), want, "playing the stop does not move the later grids")
	var guard: int = 0
	while b.c.screen != BCampaignState.SCREEN_AFTER and guard < 8:
		guard += 1
		if b.c.screen == BCampaignState.SCREEN_BRIEF:
			assert_true(bool(b.move("deploy")["ok"]), "deploy at the next stop")
			_play(b)
		elif b.c.screen == BCampaignState.SCREEN_RAID:
			assert_true(bool(b.move("continue")["ok"]), "continue")
		else:
			break
		if b.c.rctx.get("stops") is Array and b.c.screen == BCampaignState.SCREEN_BRIEF:
			var i: int = int(b.c.rctx["stopIdx"])
			assert_eq(_gsig(b.raid.grid_of(b.c.rctx["gspec"])), want[i], "stop %d plays on the grid fixed at raid start" % (i + 1))
	assert_eq(String(b.c.screen), BCampaignState.SCREEN_AFTER, "the raid ended")


func test_the_fixed_grids_survive_a_save_inside_the_route() -> void:
	TakeoverContent.shared().levers["routeRule"] = 1
	var ct: Array = _campaign_transition()
	assert_false(ct.is_empty(), "a campaign golden moves a fallen stop on")
	if ct.is_empty():
		return
	var r: Dictionary = Golden.replay(String(ct[0]), [], int(ct[1]) + 1)
	var g: BCampaignSession = r["session"]
	var want: Array = _stop_sigs(g)
	var back: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(BCampaignSave.save(g))))
	assert_true(back is BCampaignSession, "the save loads")
	if back is BCampaignSession:
		assert_eq(_stop_sigs(back), want, "save mid-raid -> load: the same grids for every stop")
		var i: int = int((back as BCampaignSession).c.rctx["stopIdx"])
		assert_eq(_gsig((back as BCampaignSession).raid.grid_of((back as BCampaignSession).c.rctx["gspec"])), want[i], "and the stop in play is its fixed grid")


# ---------------------------------------------------------------- RR2: every stop's dock sockets are known at raid start

## `stop_sockets` as one comparable string: operative id -> cells, ids ascending.
func _ssig(g: BCampaignSession, i: int) -> String:
	var m: Dictionary = g.raid.stop_sockets(i)
	var out: PackedStringArray = PackedStringArray()
	for id in m:
		var cs: PackedStringArray = PackedStringArray()
		for c in m[id]:
			cs.append(str(c))
		out.append("%d:%s" % [int(id), ",".join(cs)])
	return ";".join(out)


## Two sites claimed, crew 0 at the target, crew 1 at the site on the way, the rest at HQ; the raid begun.
func _docked_raid() -> BCampaignSession:
	TakeoverContent.shared().levers["routeRule"] = 1
	var a: Array = _two_sites()
	var g: BCampaignSession = a[0]
	g.c.stn_at[g.c.crew[1].id] = String((a[2] as Dictionary)["id"])
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	return g


func test_stop_sockets_are_the_stationed_operatives_sockets_and_equal_the_raid_at_that_stop() -> void:
	var g: BCampaignSession = _docked_raid()
	assert_true(g.raid.dock_active(), "the campaign docks (slot rule on)")
	var m0: Dictionary = g.raid.stop_sockets(0)
	assert_eq(m0.keys(), [g.c.crew[0].id], "stop 1: only the operative stationed at the target")
	assert_false((m0[g.c.crew[0].id] as Array).is_empty(), "it has sockets")
	assert_eq(g.raid.stop_sockets(1).keys(), [g.c.crew[1].id], "stop 2: the operative stationed there")
	assert_true(g.raid.stop_sockets(2).is_empty(), "the HQ stop: nobody stationed there")
	assert_true(g.raid.stop_sockets(3).is_empty(), "outside the route: empty")
	assert_true(g.raid.stop_sockets(-1).is_empty())
	# the raid at stop 1: its real state's sockets for the same operatives
	var s0: BRaidState = g.raid.brief_preview()
	assert_eq(_compare_sockets(g, s0, m0), 1, "stop 1: the stationed operative's sockets equal the raid's")
	assert_true(bool(g.move("evac:%d" % g.c.crew[0].id)["ok"]), "the target's operative evacuates")
	assert_eq(int(g.c.rctx["stopIdx"]), 1)
	var m1: Dictionary = g.raid.stop_sockets(1)
	var s1: BRaidState = g.raid.brief_preview()
	assert_eq(_compare_sockets(g, s1, m1), 1, "stop 2: the stationed operative's sockets equal the raid's")


## How many of the accessor's operatives (campaign ids) have, in the raid state `s` (its own operative ids, matched by
## codename), exactly these sockets. The raid must hold every one of them.
func _compare_sockets(g: BCampaignSession, s: BRaidState, m: Dictionary) -> int:
	var n: int = 0
	for id in m:
		var cs: String = g.c.op(int(id)).cs
		for o in s.d["ops"]:
			if String(o["cs"]) == cs:
				assert_eq(RaidDock.sockets_of(s, o), m[id], "%s: sockets equal the raid's" % cs)
				n += 1
	return n


func test_stop_sockets_ignore_plays_and_buys_draw_no_stream_and_change_only_with_stations() -> void:
	var g: BCampaignSession = _docked_raid()
	var want: Array = [_ssig(g, 0), _ssig(g, 1), _ssig(g, 2)]
	var saved: String = BCampaignSave.to_text(BCampaignSave.save(g))
	assert_eq([_ssig(g, 0), _ssig(g, 1), _ssig(g, 2)], want, "asking twice gives the same")
	assert_eq(BCampaignSave.to_text(BCampaignSave.save(g)), saved, "the accessor changes nothing (no state, no stream)")
	g.c.heat += 7
	g.c.credits += 50
	assert_true(bool(g.move("deploy")["ok"]), "deploy")
	assert_true(bool(g.move("round")["ok"]), "a round is played")
	assert_eq(_ssig(g, 1), want[1], "a round at stop 1 leaves stop 2's sockets")
	assert_eq(_ssig(g, 2), want[2], "and the HQ stop's")
	# a station change: the operative at stop 2 falls back to HQ
	g.c.stn_at[g.c.crew[1].id] = BCampaignState.HQ
	assert_eq(g.raid.stop_sockets(1).size(), 0, "nobody at stop 2 now: no sockets")
	assert_eq(_ssig(g, 0), want[0], "stop 1 is untouched")
	assert_ne(_ssig(g, 2), want[2], "the HQ stop now carries the operative that fell back")


func test_stop_sockets_survive_a_save() -> void:
	TakeoverContent.shared().levers["routeRule"] = 1
	var ct: Array = _campaign_transition()
	assert_false(ct.is_empty(), "a campaign golden moves a fallen stop on")
	if ct.is_empty():
		return
	var g: BCampaignSession = Golden.replay(String(ct[0]), [], int(ct[1]) + 1)["session"]
	var back: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(BCampaignSave.save(g))))
	assert_true(back is BCampaignSession, "the save loads")
	if back is BCampaignSession:
		for i in (g.c.rctx["stops"] as Array).size():
			assert_eq(_ssig(back, i), _ssig(g, i), "stop %d: save -> load gives the same sockets" % (i + 1))
