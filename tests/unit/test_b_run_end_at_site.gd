extends GutTest
## RC4 (designer 2026-11-16: "End at or adjacent to the site. Can we achieve 100%?"; docs/design/campaign_b/REAL_CITY.md
## RC4): on campaign seeds 1-8 and 11 every netrun (every site and the Solace HQ) ends at its site: the last room (the last
## layer's one node) stands in the site's own building (the HQ for the HQ netrun), or in a frontage building sharing a lot
## edge with it, or (run_end_across) directly across the run's street from it; underground only for a park site; the run
## still seats inside the step reach; tall buildings take rooms on their bottom floors only, framed up to those rooms
## ("just let it go off screen"). Prints the at / adjacent / across / fail table per config and the cost.

const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 11]
const TIERS := 3

var ccfg: BCityConfigData = null
var _states: Dictionary = {}
var _maps: Dictionary = {}


func before_all() -> void:
	ccfg = BCityConfigData.shipped()


func _state(seed: int) -> BCampaignState:
	if not _states.has(seed):
		_states[seed] = BCampaignSession.new_campaign(seed).c
	return _states[seed]


func _map(seed: int, cfg: BCityConfigData, tag: String) -> BCityMap:
	var key: String = "%s/%d" % [tag, seed]
	if not _maps.has(key):
		_maps[key] = BCityMap.make(BCitySource.city(CampaignRules.city_seed_for(seed)), BCityMap.graph_of(_state(seed), TIERS), cfg)
	return _maps[key]


func _street(c: BCampaignState, id: String) -> StreetState:
	var boss: bool = id == BCampaignState.HQ
	var st: StreetState = StreetGenerator.generate(int(c.site(id)["seed"]), 2, StreetGenerator.options(TakeoverContent.shared().lv("hqDepth") if boss else 0, boss), TakeoverContent.shared())
	st.site_id = id
	return st


func _site_ids(c: BCampaignState) -> Array[String]:
	var out: Array[String] = []
	for s in c.sites:
		out.append(String(s["id"]))
	out.append(BCampaignState.HQ)
	return out


## The class of the last room of `id`'s street on `m`, judged from the room alone (not from the pick's own label):
## "at" / "adjacent" / "across" / "fail".
func _judge(m: BCityMap, id: String, st: StreetState) -> String:
	var own: Dictionary = BStreetRun.own_of(m, m.site_place(id))
	var last: int = (st.layers[st.layers.size() - 1][0] as StreetNodeState).id
	var r: Dictionary = m.rooms(id, st)[last]
	var sr: Dictionary = m.street_run(id, st)
	var room: Dictionary = {}
	for x in sr["rooms"]:
		if int(x["node"]) == last:
			room = x
	var rect: Rect2i = own["rect"]
	var lot: Vector2i = room["lot"]
	if String(room["place"]) == BStreetRun.PLACE_STREET:
		return "fail"
	if bool(r["underground"]) and not bool(own["park"]):
		return "fail"
	if int(room["tier"]) == BStreetRun.TIER_STREET:
		return "fail"  # under the road is not a building
	if bool(own["hq"]):
		return "at" if r.has("hq") and BStreetRun.cell_gap_cheb(Rect2i(lot, Vector2i.ONE), rect) <= m.cfg.run_end_hq_lots else "fail"
	if rect.has_point(lot):
		return "at"
	var k: int = m.cell_index_at(lot)
	var cell: Rect2i = m.cells[k] if k >= 0 and not bool(r["underground"]) else Rect2i(lot, Vector2i.ONE)
	if bool(own["hq"]) and BStreetRun.cell_gap_cheb(cell, rect) <= m.cfg.run_end_hq_lots:
		return "adjacent"
	if not bool(own["hq"]) and BStreetRun.cell_gap(cell, rect) <= m.cfg.run_end_adjacent_lots:
		return "adjacent"
	var dir: Vector2i = sr["dir"]
	var perp := Vector2i(-dir.y, dir.x)
	if m.cfg.run_end_across and BStreetRun._across(m, room["cell"], -perp * int(sr["frontage_side"]), rect):
		return "across"
	return "fail"


## Why netrun `id` fails on `m`: "no run" (no straight run of the street length in reach has an end slot by the site) or
## "no seat" (runs with an end slot exist, none seats the layers in the step reach).
func _why(m: BCityMap, id: String, D: int) -> String:
	var place: Dictionary = m.site_place(id)
	var own: Dictionary = BStreetRun.own_of(m, place)
	var own_k: int = int(own.get("k", -1))
	var need: int = ceili(float(D) * m.cfg.room_pitch_lots) + 1
	var with_end: int = 0
	for step in range(1, m.cfg.run_reach_steps + 1):
		for c in BStreetRun._candidates(m, place["door"], need, m.cfg.run_door_reach_lots * step, own_k, own, D):
			if int(c["end_cls"]) < BStreetRun.END_NONE:
				with_end += 1
	# the longest straight main-network street beside the site's own footprint (a run lot 4-adjacent to one of its lots,
	# counted along the edge's axis)
	var rect: Rect2i = own["rect"]
	var longest: int = 0
	for j in range(rect.position.y - 1, rect.end.y + 1):
		for i in range(rect.position.x - 1, rect.end.x + 1):
			var l := Vector2i(i, j)
			if rect.has_point(l) or not m._is_street(l):
				continue
			var side_x: bool = j >= rect.position.y and j < rect.end.y  # beside a vertical edge: the street runs in y
			var side_y: bool = i >= rect.position.x and i < rect.end.x
			for ax in ([Vector2i(0, 1)] if side_x else []) + ([Vector2i(1, 0)] if side_y else []):
				var n: int = 1
				for sgn in [1, -1]:
					var q: Vector2i = l + ax * sgn
					while m._is_street(q):
						n += 1
						q += ax * sgn
				longest = maxi(longest, n)
	var tag: String = "%s rect %s door %s, longest straight street beside it %d lots (need %d, the end in its last %d)" % [
		"park" if bool(own["park"]) else ("hq" if bool(own["hq"]) else "building"), rect, place["door"], longest, need, 2 + int(BStreetRun.step_reach(m))]
	return ("no seat (%d runs end by the site); " % with_end if with_end > 0 else "no run; ") + tag


## Tallies one config over the sample: classes, frontage buildings that take rooms, rooms on tall buildings, underground.
func _tally(cfg: BCityConfigData, tag: String, lines: PackedStringArray) -> Dictionary:
	var t := {"at": 0, "adjacent": 0, "across": 0, "fail": 0, "runs": 0, "room_bld": 0, "bld": 0, "rooms": 0, "under": 0, "tall_rooms": 0,
		"widened": 0, "street": 0, "stacked": 0, "fails": [], "hq": {"at": 0, "adjacent": 0, "across": 0, "fail": 0}}
	for seed in SEEDS:
		var c := _state(seed)
		var m := _map(seed, cfg, tag)
		for id in _site_ids(c):
			var st := _street(c, id)
			var D: int = st.layers.size()
			var run: Dictionary = m.run_of(id, D, BCityMap.web_of(st))
			var w0: int = m.run_widened
			var f0: int = m.step_fallbacks
			var s0: int = m.run_stacked
			var recs: Dictionary = m.rooms(id, st)
			t["widened"] += m.run_widened - w0
			t["street"] += m.step_fallbacks - f0
			t["stacked"] += m.run_stacked - s0
			if m.run_widened - w0 + m.step_fallbacks - f0 > 0:
				(t["fails"] as Array).append("seed %d %s: WIDE %d rooms past the step reach, %d on the street (run %s)" % [seed, id, m.run_widened - w0, m.step_fallbacks - f0,
					"seats" if bool(run["seats"]) else "does not seat"])
			var cls: String = _judge(m, id, st)
			if id == BCampaignState.HQ:
				# RC4b (designer 2026-11-16: "We need to make a dedicated pass at the HQ netrun design ... ignore it till after
				# this porting session."): the HQ netrun is out of the target, counted apart ("HQ: deferred")
				t["hq"][cls] += 1
			else:
				t[cls] += 1
				t["runs"] += 1
			if cls == "fail" and id != BCampaignState.HQ:
				(t["fails"] as Array).append("seed %d %s: %s" % [seed, id, _why(m, id, D)])
			var seen: Dictionary = {}
			var room_seen: Dictionary = {}
			for k in run["front_k"]:
				if int(k) >= 0:
					seen[int(k)] = true
					if BStreetRun.room_ok(m, int(k)):
						room_seen[int(k)] = true
			t["bld"] += seen.size()
			t["room_bld"] += room_seen.size()
			for nid in recs:
				t["rooms"] += 1
				if bool(recs[nid]["underground"]):
					t["under"] += 1
				elif bool(recs[nid]["building"]) and not recs[nid].has("hq") and BStreetRun.is_tall(m, m.cell_index_at(recs[nid]["front_lot"])):
					t["tall_rooms"] += 1
	var hq: Dictionary = t["hq"]
	var all_runs: int = int(t["runs"]) + int(hq["at"]) + int(hq["adjacent"]) + int(hq["across"]) + int(hq["fail"])
	lines.append("%s: non-HQ at %d, adjacent %d, across %d, fail %d of %d (HQ deferred: at %d, fail %d); frontage buildings %.2f a run, taking rooms %.2f; rooms %d, underground %d (%.1f %%), on tall buildings %d, stacked %d; widened %d, street %d" % [
		tag, t["at"], t["adjacent"], t["across"], t["fail"], t["runs"], hq["at"], hq["fail"], float(t["bld"]) / float(all_runs), float(t["room_bld"]) / float(all_runs),
		t["rooms"], t["under"], 100.0 * float(t["under"]) / maxf(1.0, float(t["rooms"])), t["tall_rooms"], t["stacked"], t["widened"], t["street"]])
	for f in t["fails"]:
		lines.append("    FAIL %s" % f)
	return t


func test_config_is_sound() -> void:
	assert_eq(ccfg.validate(), PackedStringArray())
	assert_true(ccfg.run_end_at_site, "the end constraint is on (designer 2026-11-16)")
	assert_true(ccfg.run_end_across, "across the street counts as adjacent (default on; the brief)")
	assert_eq(ccfg.run_end_adjacent_lots, 1, "adjacent = sharing a lot edge")
	assert_true(ccfg.tall_rooms, "tall buildings take rooms (designer 2026-11-16)")


## The shipped config: every netrun of the sample ends at or adjacent to its site; the last room's slot is the pick's
## end slot; it stands above grade unless the site is a park site; every room still seats in the step reach.
func test_every_netrun_ends_at_its_site() -> void:
	var lines := PackedStringArray()
	var t: Dictionary = _tally(ccfg, "shipped", lines)
	var rc4 := ccfg.duplicate() as BCityConfigData
	rc4.site_on_straight_run = false
	rc4.run_stack_storeys = 0
	rc4.run_stack_under = false
	var t2: Dictionary = _tally(rc4, "RC4 (sites at the nearest building, no stacked floors)", lines)
	gut.p("RUN RC4b end at the site\n    " + "\n    ".join(lines))
	# RC4b (designer 2026-11-16: "make that change, and do the extra floors to reach the last few"): every non-HQ netrun
	# ends at or next to its site; the HQ netrun is deferred (its own pass) and counted apart
	assert_true(ccfg.site_on_straight_run, "sites on straight runs (RC4b)")
	assert_true(ccfg.run_stack_under, "stacked floors below grade on (RC4b; what seats the last runs)")
	assert_eq(int(t["fail"]), 0, "every non-HQ netrun ends at or adjacent to its site: %s" % [t["fails"]])
	assert_eq(int(t["runs"]), int(t2["runs"]), "the same netruns counted")
	assert_lt(int(t["fail"]), int(t2["fail"]), "RC4b ends more netruns at the site than RC4")
	assert_gt(int(t["stacked"]), 0, "stacked floors are exercised on the sample")
	assert_eq(int(t["widened"]), 0, "no room widened past the step reach")
	assert_eq(int(t["street"]), 0, "no street fallback")
	for seed in SEEDS:
		var c := _state(seed)
		var m := _map(seed, ccfg, "shipped")
		for id in _site_ids(c):
			var st := _street(c, id)
			var run: Dictionary = m.run_of(id, st.layers.size())
			assert_true(bool(run["seats"]), "seed %d %s: the run seats" % [seed, id])
			if _judge(m, id, st) == "fail":
				assert_true((run["end"] as Dictionary).is_empty(), "seed %d %s: a documented exception has no end slot" % [seed, id])
				continue
			if (run["end"] as Dictionary).is_empty():
				continue  # no run seats with an end slot, yet RC3's fallback run ends by the site anyway
			var last: int = (st.layers[st.layers.size() - 1][0] as StreetNodeState).id
			var r: Dictionary = m.rooms(id, st)[last]
			assert_eq(int(r["run_i"]), int(run["end"]["i"]), "seed %d %s: the last room is on the end slot" % [seed, id])
			assert_eq(String(r["end"]), BStreetRun.END_NAMES[int(run["end"]["cls"])], "the room carries its class")
			assert_eq(String(r["end"]), _judge(m, id, st), "seed %d %s: the pick's class is the room's geometry" % [seed, id])
			var own: Dictionary = BStreetRun.own_of(m, m.site_place(id))
			if bool(r["underground"]):
				assert_true(bool(own["park"]), "seed %d %s: an underground last room only for a park site" % [seed, id])


## Variants for the designer (printed, not asserted beyond sanity): across off, the end constraint off (RC3 + tall rooms),
## tall rooms off, both off (RC3 as shipped before RC4).
func test_variant_table() -> void:
	var lines := PackedStringArray()
	var variants: Array = [
		["RC4b candidate: sites on, no stacked floors", {"run_stack_storeys": 0, "run_stack_under": false}],
		["RC4b candidate: sites on, real web, no stacked floors", {"run_stack_storeys": 0, "run_stack_under": false, "run_seat_real_web": true}],
		["RC4b: stacked floors below grade only", {"run_stack_storeys": 0}],
		["RC4b candidate: sites on, real web + stacked floors", {"run_seat_real_web": true}],
		["RC4b: stacked storeys only (none below grade)", {"run_stack_under": false}],
		["RC4b: real web + stacked storeys only", {"run_seat_real_web": true, "run_stack_under": false}],
		["RC4b: stacked floors 2", {"run_stack_storeys": 2}],
		["RC4b: sites off, stacked floors", {"site_on_straight_run": false}],
		["across off", {"run_end_across": false}], ["end off", {"run_end_at_site": false}],
		["tall off", {"tall_rooms": false}], ["RC3 (end off, tall off, sites off, no stack)", {"run_end_at_site": false, "tall_rooms": false, "site_on_straight_run": false, "run_stack_storeys": 0, "run_stack_under": false}],
		["extend 2", {"run_end_extend_lots": 2}], ["HQ 6", {"run_end_hq_lots": 6}],
		["RC4b: underground share 0.30", {"run_underground_share": 0.30}], ["RC4b: underground share 0.25", {"run_underground_share": 0.25}]]
	for v in variants:
		var cfg := ccfg.duplicate() as BCityConfigData
		var d: Dictionary = v[1]
		for key in d:
			cfg.set(key, d[key])
		_tally(cfg, String(v[0]), lines)
	gut.p("RUN RC4 variants\n    " + "\n    ".join(lines))
	assert_eq(lines.is_empty(), false)


## Tall buildings: a room on one stands at storey 0 .. min(floors - 1, tall_room_max_storey); the frame counts it up to
## that storey's top (frame_bu), so a frame's span never counts a tower's roof.
func test_tall_buildings_take_bottom_floor_rooms() -> void:
	var tall_n: int = 0
	for seed in SEEDS:
		var c := _state(seed)
		var m := _map(seed, ccfg, "shipped")
		for id in _site_ids(c):
			var st := _street(c, id)
			var recs: Dictionary = m.rooms(id, st)
			for nid in recs:
				var r: Dictionary = recs[nid]
				if not bool(r["building"]) or r.has("hq"):
					continue
				var k: int = m.cell_index_at(r["front_lot"])
				if BStreetRun.is_tall(m, k):
					tall_n += 1
					assert_lte(int(r["storey"]), ccfg.tall_room_max_storey, "seed %d %s node %d: a tall building's room on a bottom floor" % [seed, id, int(nid)])
					assert_almost_eq(float(r["frame_bu"]), float(int(r["storey"]) + 1) * ccfg.storey_bu, 0.001, "framed up to its room")
				else:
					assert_almost_eq(float(r["frame_bu"]), float(r["height_bu"]), 0.001, "any other building framed at its roof")
			for f in m.frame_spans(id, st):
				assert_lte(float(f["span"]), maxf(ccfg.frame_span_max_bu, float(f["above"]) + maxf(ccfg.underground_min_bu, ccfg.under_street_depth_bu)) + 0.001,
					"seed %d %s: frame span within the cap" % [seed, id])
	gut.p("RUN RC4 rooms on tall buildings: %d" % tall_n)
	assert_gt(tall_n, 0, "the sample has rooms on tall buildings (the rule is exercised)")


## RC4b stacked floors: a stacked room stands on a frontage building of its layer at the layer's storey +- its offset
## (1 .. run_stack_storeys), inside the building's floors and its storey cap; no two rooms of a netrun share a building
## storey; the HQ netrun never stacks (deferred).
func test_stacked_floors_stay_in_the_building() -> void:
	var n: int = 0
	var n_under: int = 0
	for seed in SEEDS:
		var c := _state(seed)
		var m := _map(seed, ccfg, "shipped")
		for id in _site_ids(c):
			var st := _street(c, id)
			var recs: Dictionary = m.rooms(id, st)
			var run: Dictionary = m.street_run(id, st)
			var seen: Dictionary = {}
			for nid in recs:
				var r: Dictionary = recs[nid]
				if r.has("stacked") and bool(r["underground"]):
					# below grade: the lower level under a run street lot whose road-level room is taken
					n_under += 1
					assert_ne(id, BCampaignState.HQ, "the HQ netrun does not stack (deferred)")
					assert_eq(int(r["stacked"]), -1)
					assert_eq(int(r["tier"]), BStreetRun.TIER_LOWER, "the lower drop")
					assert_eq(r["lot"], r["run_cell"], "under the run's street lot")
					var road: int = 0
					for nid2 in recs:
						var r2: Dictionary = recs[nid2]
						if bool(r2["underground"]) and int(r2["tier"]) == BStreetRun.TIER_STREET and r2["lot"] == r["lot"]:
							road += 1
					assert_eq(road, 1, "seed %d %s node %d: under a taken road-level room" % [seed, id, int(nid)])
					continue
				if not bool(r["building"]) or r.has("hq"):
					continue
				var key: String = "%s/%d" % [str(r["lot"]), int(r["storey"])]
				assert_false(seen.has(key), "seed %d %s node %d: one room per building storey" % [seed, id, int(nid)])
				seen[key] = true
				if not r.has("stacked"):
					continue
				n += 1
				assert_ne(id, BCampaignState.HQ, "the HQ netrun does not stack (deferred)")
				var k: int = m.cell_index_at(r["front_lot"])
				var f: Dictionary = run["frontage"][int(r["run_i"])]
				var tall: bool = BStreetRun.is_tall(m, k)
				var d: int = int(r["stacked"])
				assert_between(absi(d), 1, ccfg.run_stack_storeys, "the offset within run_stack_storeys")
				assert_eq(int(r["storey"]), BStreetRun.storey_of(m, int(r["layer"]), st.layers.size(), int(f["floors"]), tall) + d, "the layer's storey + the offset")
				assert_between(int(r["storey"]), 0, mini(int(f["floors"]) - 1, ccfg.tall_room_max_storey if tall else ccfg.storey_max), "inside the floors and the cap")
	gut.p("RUN RC4b stacked rooms: %d on a storey, %d below grade" % [n, n_under])
	assert_gt(n + n_under, 0, "the sample has stacked rooms (the rule is exercised)")


## RC4b stacked storeys (no seed of the sample needs one: its last blockers have no frontage building, so the lower level
## below grade seats them): with the layer's storey taken on a frontage building, _take_above's `stack` gives the storey
## above it (then below), never past the building's floors or its cap, and nothing when stacking is off.
func test_stacked_storey_takes_the_next_floor() -> void:
	var exercised: int = 0
	for seed in [1, 2, 11]:
		var c := _state(seed)
		var m := _map(seed, ccfg, "shipped")
		for id in _site_ids(c):
			var D: int = _street(c, id).layers.size()
			var run: Dictionary = m.run_of(id, D)
			var fk: PackedInt32Array = run["front_k"]
			for i in fk.size():
				var k: int = fk[i]
				if k < 0 or k == int(run["own_k"]) or not BStreetRun.room_ok(m, k):
					continue
				var fl: int = int(run["frontage"][i]["floors"])
				var tall: bool = BStreetRun.is_tall(m, k)
				var cap: int = mini(fl - 1, ccfg.tall_room_max_storey if tall else ccfg.storey_max)
				var l: int = 0
				var sto: int = BStreetRun.storey_of(m, l, D, fl, tall)
				var order: Array[int] = [i]
				var used: Dictionary = {"%d/%d" % [k, sto]: true}
				assert_true(BStreetRun._take_above(m, run, order, l, D, used.duplicate(), {}).is_empty(), "the layer's storey is taken")
				var got: Dictionary = BStreetRun._take_above(m, run, order, l, D, used, {}, 1)
				if sto + 1 <= cap:
					assert_eq(int(got["storey"]), sto + 1, "seed %d %s lot %d: the next storey up" % [seed, id, i])
					assert_eq(int(got["stacked"]), 1)
					exercised += 1
				elif sto - 1 >= 0:
					assert_eq(int(got["storey"]), sto - 1, "the storey below when the top is reached")
				else:
					assert_true(got.is_empty(), "a one-floor building has no other storey")
	assert_gt(exercised, 0)


## RC4b: the HQ netrun is RC4's (designer 2026-11-16: "ignore it till after this porting session"): its run and rooms are
## the same with or without stacked floors, and (printed) the same as RC4's with the sites at their nearest buildings.
func test_hq_netrun_unchanged() -> void:
	var nostack := ccfg.duplicate() as BCityConfigData
	nostack.run_stack_storeys = 0
	nostack.run_stack_under = false
	var rc4 := ccfg.duplicate() as BCityConfigData
	rc4.run_stack_storeys = 0
	rc4.run_stack_under = false
	rc4.site_on_straight_run = false
	var same_rc4: int = 0
	for seed in SEEDS:
		var c := _state(seed)
		var st := _street(c, BCampaignState.HQ)
		var a: Dictionary = _map(seed, ccfg, "shipped").street_run(BCampaignState.HQ, st)
		var b: Dictionary = _map(seed, nostack, "nostack").street_run(BCampaignState.HQ, st)
		assert_eq(var_to_str(a), var_to_str(b), "seed %d: the HQ netrun is the same with or without stacked floors" % seed)
		if var_to_str(a) == var_to_str(_map(seed, rc4, "rc4").street_run(BCampaignState.HQ, st)):
			same_rc4 += 1
	gut.p("RUN RC4b HQ netrun identical to RC4 on %d of %d seeds" % [same_rc4, SEEDS.size()])


## Same seed, same end: a map built apart picks the same run and last room.
func test_end_is_deterministic() -> void:
	for seed in [3, 11]:
		var c := _state(seed)
		var a := _map(seed, ccfg, "shipped")
		var b := BCityMap.make(BCitySource.city(CampaignRules.city_seed_for(seed)), BCityMap.graph_of(c, TIERS), ccfg)
		for id in _site_ids(c):
			var st := _street(c, id)
			assert_eq(var_to_str(a.street_run(id, st)), var_to_str(b.street_run(id, st)), "seed %d %s: same run" % [seed, id])
			assert_eq(var_to_str(a.run_of(id, st.layers.size())["end"]), var_to_str(b.run_of(id, st.layers.size())["end"]))
