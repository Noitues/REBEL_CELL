extends GutTest
## NS1 (art A-184 / A-186, DECISIONS "Netrun E4 + A-186" build side): the netrun E side camera reads a run left to right
## only when its frontage side is -1, and the camera never swaps sides. `run_prefer_side` is a LOOK rule on the run pick:
## 0 = the RC4 pick bit for bit; -1 / +1 = the frontage quality ties and the run ranking go to that side first, never a
## poorer frontage for the side. Guard: the pick moves the run (lots, side), never the rules (stations, the web, every
## node's room, the campaign state).

const SEEDS: Array[int] = [1, 2, 3, 5, 8, 11]
const TIERS := 3
## sha256 of the run ids ("seed site run_id" per line, every site then the HQ, SEEDS above) of the RC4b pick at
## run_prefer_side = 0, measured on the base sha a4c93bdc4 before NS1 touched the pick. PG0 (one metre) moved the lot raster of a
## seed by about 0.3% of its cells, so the pin was re-taken on port-b/pg3-streets (switch pg_streets_graph off = PG0's city).
## PG4 (parcels on with streets + heights): the seating moved with the city (the frontage seats on S5 parcels), so the pin was re-taken; with the
## three switches off (pg_heights_from_field, pg_streets_graph, pg_parcels) the old pin 23503b4a84823575911102b162e8298aacba15687ce00e9a2eccaa605966d841 holds
## (verified 2026-11-18). The rules did not move: test_rules_only_hash_is_the_pre_pg4_one.
## PG5b (plate grain, 50 m plot): the S5 parcels the frontage seats on moved with the grain, so the pin was re-taken (2026-11-19);
## test_rules_only_hash_is_the_pre_pg4_one still holds.
## PG6 (dense lots): open block ground inside the ring gets whole-lot buildings, so the S5 parcels the frontage seats on moved; re-taken
## (2026-11-19). test_rules_only_hash_is_the_pre_pg4_one still holds, so the rules did not move.
## BASE2a (corridor clearing for the stack: no S5 parcel reaches a lot a deck, rail or wall runs over): the frontage seats on the remaining parcels, so the pin was re-taken (2026-11-19);
## test_rules_only_hash_is_the_pre_pg4_one still holds, so the rules did not move.
## BASE3 (the lots beside a deck that the lot-reach rule cleared stay open under PG6, so the frontage seats on other parcels): re-taken 2026-11-20; test_rules_only_hash_is_the_pre_pg4_one still holds.
## S8U (open parking / plaza lots hold underground buildings, so the netrun frontage seats rooms on those lots): re-taken 2026-11-20; test_rules_only_hash_is_the_pre_pg4_one and test_raid_golden still hold.
## DENSE1 (the deck clearing narrowed to the deck's own footprint, buildings stand beside the decks, so the frontage seats on parcels there): re-taken 2026-11-20; test_rules_only_hash_is_the_pre_pg4_one and test_raid_golden still hold.
## DENSE2 (the elevated street row 45 -> 23 m and the highway corridor 30 -> 21 m, so parcels stand nearer the decks): re-taken 2026-11-20; test_rules_only_hash_is_the_pre_pg4_one and test_raid_golden still hold.
## DENSE3 (designer 2026-11-20: highway road band narrowed to the deck footprint, rails and walls narrowed; buildings come up to them): re-taken 2026-11-20; test_rules_only_hash_is_the_pre_pg4_one and test_raid_golden still hold.
## DENSE5 (designer 2026-11-21: deck_frontage_clear ships on, wider sprawl fade / streets): re-taken 2026-11-21; test_rules_only_hash_is_the_pre_pg4_one and test_raid_golden are checked unmoved.
const BASE_RUNS_SHA := "1277131d21d6e9e7381606c0035898ba4b92647b18f1859ebb43f1852ed0105b"  # PTN1 (2026-11-25): no sprawl on the mountains, re-pinned; COV3 (2026-11-23): COV1/COV2 city change (coverage-first parcels, river bed terrain), re-pinned

var ccfg: BCityConfigData = null
var _states: Dictionary = {}
var _maps: Dictionary = {}


func before_all() -> void:
	ccfg = BCityConfigData.shipped()


func _cfg(side: int) -> BCityConfigData:
	var c: BCityConfigData = ccfg.duplicate()
	c.run_prefer_side = side
	return c


func _state(seed: int) -> BCampaignState:
	if not _states.has(seed):
		_states[seed] = BCampaignSession.new_campaign(seed).c
	return _states[seed]


func _map(seed: int, side: int) -> BCityMap:
	var key: String = "%d/%d" % [seed, side]
	if not _maps.has(key):
		_maps[key] = BCitySource.map_for(_state(seed), RngStreams.city_seed_for(seed), TIERS, _cfg(side))
	return _maps[key]


func _ids(c: BCampaignState) -> Array[String]:
	var out: Array[String] = []
	for s in c.sites:
		out.append(String(s["id"]))
	out.append(BCampaignState.HQ)
	return out


func _street(c: BCampaignState, id: String) -> StreetState:
	var boss: bool = id == BCampaignState.HQ
	var st: StreetState = StreetGenerator.generate(int(c.site(id)["seed"]), 2, StreetGenerator.options(TakeoverContent.shared().lv("hqDepth") if boss else 0, boss), TakeoverContent.shared())
	st.site_id = id
	return st


## The run of every netrun of every seed under preference `side`: "seed id" -> run.
func _runs(side: int) -> Dictionary:
	var out: Dictionary = {}
	for seed in SEEDS:
		var c := _state(seed)
		var m := _map(seed, side)
		for id in _ids(c):
			var st := _street(c, id)
			out["%d %s" % [seed, id]] = m.run_of(id, st.layers.size(), BCityMap.web_of(st))
	return out


func _lines(runs: Dictionary) -> PackedStringArray:
	var keys: Array = runs.keys()
	keys.sort()
	var out := PackedStringArray()
	for k in keys:
		out.append("%s %s" % [k, (runs[k] as Dictionary).get("run_id", "-")])
	return out


func _count_side(runs: Dictionary, side: int) -> int:
	var n: int = 0
	for k in runs:
		if int((runs[k] as Dictionary).get("frontage_side", 0)) == side:
			n += 1
	return n


func test_config_is_sound() -> void:
	assert_eq(ccfg.validate(), PackedStringArray())
	assert_eq(ccfg.run_prefer_side, -1, "shipped: the side camera reads left to right (art A-186)")
	assert_eq(BCityConfigData.new().run_prefer_side, 0, "the schema default is off")
	for bad in [-2, 2]:
		var b := BCityConfigData.new()
		b.run_prefer_side = bad
		assert_false(b.validate().is_empty(), "run_prefer_side %d is refused" % bad)


## 0 = today: the runs are the RC4b pick's, exactly the base sha's (frozen digest), and no run carries the preference.
func test_preference_zero_is_todays_runs() -> void:
	var runs: Dictionary = _runs(0)
	var lines: PackedStringArray = _lines(runs)
	var sha: String = "\n".join(lines).sha256_text()
	gut.p("NS1 pref 0: %d runs, side -1: %d, +1: %d, digest %s" % [runs.size(), _count_side(runs, -1), _count_side(runs, 1), sha])
	assert_eq(sha, BASE_RUNS_SHA, "preference 0 picks the same runs as before NS1")


## -1: every netrun whose run can face -1 at the quality the rules pick does; the count never drops under 0's and +1's.
## A run stays +1 only when its end class / frontage quality needs that side (the frontage follows the site, RC4).
func test_preference_minus_one_picks_side_minus_one() -> void:
	var neg: Dictionary = _runs(-1)
	var zero: Dictionary = _runs(0)
	var pos: Dictionary = _runs(1)
	var n_neg: int = _count_side(neg, -1)
	var n_zero: int = _count_side(zero, -1)
	var n_pos: int = _count_side(pos, -1)
	gut.p("NS1 side -1 runs of %d: pref -1: %d, pref 0: %d, pref +1: %d" % [neg.size(), n_neg, n_zero, n_pos])
	assert_gt(n_neg, n_zero, "the preference gains -1 runs (never at a poorer frontage or end)")
	assert_gte(n_neg, n_pos)
	var left: PackedStringArray = []
	for k in neg:
		if int((neg[k] as Dictionary).get("frontage_side", 0)) != -1:
			left.append(String(k))
	gut.p("NS1 pref -1 runs still +1: %s" % ", ".join(left))
	assert_lte(left.size(), MAX_LEFT, "the runs the frontage quality and the site end pin to +1 stay (measured 46 of 96)")
	for k in neg:
		assert_true(bool((neg[k] as Dictionary).get("seats", false)), "%s: still seats a full web" % k)
	# +1 mirrors: the same code prefers +1
	for k in pos:
		assert_between(int((pos[k] as Dictionary).get("frontage_side", 0)), -1, 1)


const MAX_LEFT := 50


## Same inputs, same runs (a rebuilt map).
func test_deterministic() -> void:
	var a: PackedStringArray = _lines(_runs(-1))
	_maps.clear()
	var b: PackedStringArray = _lines(_runs(-1))
	assert_eq(a, b)


## The look rule: with the preference on, the stations, every node's room (the node set, no node lost) and the campaign
## state are exactly the ones with it off: the pick moves the run (its lots, its side), never the rules.
func test_rules_outcome_is_unchanged() -> void:
	var diff_runs: int = 0
	for seed in SEEDS:
		var c := _state(seed)
		var snap_before: String = var_to_str(c.sites).sha256_text()
		var m0 := _map(seed, 0)
		var m1 := _map(seed, -1)
		assert_eq(m1.site_keys, m0.site_keys, "seed %d: the same station keys" % seed)
		assert_eq(m1.places, m0.places, "seed %d: the same stations" % seed)
		for id in _ids(c):
			var st := _street(c, id)
			# the web and its kinds / payouts / links are the generator's: identical per config by construction, and the
			# rooms cover exactly its nodes under both
			var web_digest: String = var_to_str(_web_rules(st)).sha256_text()
			var st2 := _street(c, id)
			assert_eq(var_to_str(_web_rules(st2)).sha256_text(), web_digest, "seed %d %s: the same web" % [seed, id])
			var r0: Dictionary = m0.rooms(id, st)
			var r1: Dictionary = m1.rooms(id, st2)
			var k0: Array = r0.keys()
			var k1: Array = r1.keys()
			k0.sort()
			k1.sort()
			assert_eq(k1, k0, "seed %d %s: a room for the same nodes" % [seed, id])
			assert_eq(k1.size(), st.nodes().size(), "seed %d %s: every node has a room" % [seed, id])
			if m0.run_of(id, st.layers.size(), BCityMap.web_of(st)).get("run_id", "") != m1.run_of(id, st2.layers.size(), BCityMap.web_of(st2)).get("run_id", ""):
				diff_runs += 1
		assert_eq(var_to_str(c.sites).sha256_text(), snap_before, "seed %d: building the maps left the campaign state alone" % seed)
	gut.p("NS1 rules guard: %d runs differ in lots / side, 0 rules differences" % diff_runs)


## The rules of a street: per node its kind, arch, tier, links, preview (what a room pays and costs comes from these).
func _web_rules(st: StreetState) -> Array:
	var out: Array = []
	for n in st.nodes():
		out.append([n.id, n.layer, n.idx, n.row, n.type, n.arch, n.tier, n.links, n.pv])
	return out


## PG4 (coordinator option a, 2026-11-18): the netrun street seats on the S5 frontage parcels of the street-graph blocks; only the seating
## moves. The rules-only hash (per seed: the stations' key / column / row / kind / id and the site keys; per netrun: the web's nodes
## (id, layer, idx, row, type, arch, tier, links, preview) and the node ids that hold a room) is the one measured with the parcel
## switch off on the same stack (identical with the parcel switch off and with all three switches off, checked 2026-11-18) and unchanged by the seating.
## PNB1 (2026-11-25): re-pinned once for the branching street shape (3 start rooms, 1-2 links); still invariant under the seating.
const RULES_SHA := "d6d7f616a2685761127c8479b5e9e7b51a4b9bc7bc8ea3015d2147d9fc15c850"


func _rules_lines() -> PackedStringArray:
	var out := PackedStringArray()
	for seed in SEEDS:
		var c := _state(seed)
		var m := _map(seed, 0)
		var pl: Array = []
		var pk: Array = m.places.keys()
		pk.sort()
		for k in pk:
			var p: Dictionary = m.places[k]
			pl.append([k, p.get("col"), p.get("row"), p.get("kind"), p.get("id")])
		var sk: Array = m.site_keys.keys()
		sk.sort()
		var skv: Array = []
		for k in sk:
			skv.append([k, m.site_keys[k]])
		out.append("%d places %s" % [seed, var_to_str([pl, skv]).sha256_text()])
		for id in _ids(c):
			var st := _street(c, id)
			var rk: Array = m.rooms(id, st).keys()
			rk.sort()
			out.append("%d %s web %s rooms %s" % [seed, id, var_to_str(_web_rules(st)).sha256_text(), var_to_str(rk).sha256_text()])
	return out


func test_rules_only_hash_is_the_pre_pg4_one() -> void:
	var sha: String = "\n".join(_rules_lines()).sha256_text()
	gut.p("PG4 rules-only hash %s" % sha)
	assert_eq(sha, RULES_SHA, "the stations, webs and room node sets are the same whatever seats the frontage")
