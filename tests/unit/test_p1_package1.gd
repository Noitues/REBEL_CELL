extends GutTest
## P1 / M10 Q5w_B (rules tier fast): the first post-port package on v2 campaigns (GDD 3.2, 4.2, 7.3, 7.5, 11.6).
## (1) the Safehouse station card is wild, preview == result; (2) the Proxy Relay has no raid effect; (3) an Elite / layer-4 Rack
## defense card is no longer dealt first; (4) COOL is cut from the v2 HQ step; (5) CITY LOST at 5 INFECTED cards, DOSEs not counted, a
## warning at 3 and 4; (6) a failed breach retry queues a Core raid with a home hit of 50, saved and loaded, seeded replay.
## v1 campaigns keep their behavior throughout (the same checks on a v1 campaign).

const GRAPH := "res://tests/fixtures/tide_v2_golden/graph.json"
const OK := SolaceTideState.Cond.OK

var _cfg: CampaignConfigData
var _lookup: ContentLookup
var _corp: CorporationData
var _breaker: ClassData
var _board: SolaceTideBoard


func before_all() -> void:
	_cfg = CombatFixture.config()
	_lookup = GridFixture.lookup()
	_corp = ContentRegistry.get_content(&"solace") as CorporationData
	_breaker = ContentRegistry.get_content(&"breaker") as ClassData
	_board = SolaceTideBoard.from_dict(JSON.parse_string(FileAccess.open(GRAPH, FileAccess.READ).get_as_text()), _cfg.solace_tide_route_max_links)


func _campaign(v2: bool, seed_value: int = 1) -> CampaignState:
	var c := CampaignRules.new_campaign(_corp, _cfg, _lookup, seed_value, _breaker, GridFixture.home_node())
	c.schematics = 1000
	if v2:
		c.combat_model = NetrunWaves.MODEL_WAVES
	return c


func _ring() -> Array[StringName]:
	var ids: Array[StringName] = []
	for l in _corp.city_grid.get_site(&"home").links:
		ids.append(l)
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids


func _run(site_id: StringName) -> RunState:
	var r := RunState.new()
	r.site_id = site_id
	r.kind = "netrun"
	return r


func _own(c: CampaignState, n: int) -> Array[StringName]:
	var owned: Array[StringName] = []
	for id in _ring().slice(0, n):
		CampaignRules.on_run_completed(c, _corp, _cfg, _run(id))
		CampaignRules.claim(c, _corp, _cfg, _lookup, id, &"relay")
		owned.append(id)
	return owned


# ------------------------------------------------------------------------------------------------ pure tide helpers
func _st(owned: Dictionary = {}) -> SolaceTideState:
	var s := SolaceTideState.start(_cfg, 50)
	for k in owned.keys():
		s.owned[StringName(k)] = owned[k]
	return s


func _line(cells: Array, kind: String, t: String) -> Dictionary:
	var c: Array = []
	for x in cells:
		c.append(StringName(x))
	return {"kind": kind, "cells": c, "type": t, "home": kind == "ROUTE"}


func _draw(known: Array) -> Dictionary:
	return {"known": known, "cands": [_line(["t3_e", "t2_e", "t1_e"], "ROUTE", "N"), _line(["t3_f", "t2_f", "t1_f"], "ROUTE", "E"),
		_line(["t3_g", "t2_g", "t1_g"], "ROUTE", "D")], "real_a": 0, "hunter_type": "N",
		"hunters": [_line(["t3_h"], "STREET", "N"), _line(["t3_h"], "STREET", "N")], "hunter_real": 0, "n_paths": 29}


func _place(site: StringName, card: String) -> Dictionary:
	return {"sentries": {site: card}, "ghost": &""}


# ------------------------------------------------------------------------------------------------ 1. the wild Safehouse card (named at placement, P2)
func _place_named(site: StringName, card: String, t: String) -> Dictionary:
	return {"sentries": {site: card}, "ghost": &"", "names": {card: t}}


## s0 is a D GUARD; the known beam is type N through t1_b. A wild s0 named N blocks it; named D (or E) does not; a plain D card does not.
## Preview == result for every case.
func test_a_named_wild_card_answers_its_type_and_not_another_and_the_forecast_equals_the_result() -> void:
	var beam := _line(["t3_b", "t2_breach", "t1_b"], "ROUTE", "N")
	for mode in ["N", "D", "E", "plain"]:
		var st := _st({"t1_b": OK})
		var place := _place(&"t1_b", "s0")
		if mode != "plain":
			st.wild_cards = ["s0"]
			place = _place_named(&"t1_b", "s0", mode)
		var ctx := SolaceTideRules.make_ctx(_board, st, _cfg, _draw([beam]), ["s0", "s2", "s4", "s5", "s7"], 2)
		var res := SolaceTideRules.play(ctx, st, place, ["HOLD"], 0, 0)
		var after: SolaceTideState = res["state"]
		assert_eq(after.owned[&"t1_b"], OK if mode == "N" else SolaceTideState.Cond.DOWN, "mode=%s" % mode)
		for row in SolaceTideRules.forecast(ctx, st, place, ["HOLD"]):
			var played := SolaceTideRules.play(ctx, st, place, ["HOLD"], int(row["a"]), int(row["hunter"]))
			var f: SolaceTideState = row["result"]["state"]
			var p: SolaceTideState = played["state"]
			assert_eq(f.owned, p.owned, "preview == result (owned) mode=%s" % mode)
			assert_eq([f.home, f.heat, f.lost, row["tier"]], [p.home, p.heat, p.lost, played["tier"]], "preview == result mode=%s" % mode)


## The sim's rule (raid.py fits / gates_of): a named wild sentry is a sentry of the named type, so on the last Site before home it guards
## home against ROUTEs of that type, like any typed sentry; an unnamed wild card stands as its own type.
func test_a_named_wild_sentry_guards_the_home_gate_of_its_type_and_the_plan_check_follows_the_name() -> void:
	var st := _st({"t1_b": OK})
	st.wild_cards = ["s0"]
	var beam := _line(["t3_b", "t2_breach", "t1_b"], "ROUTE", "N")
	var ctx := SolaceTideRules.make_ctx(_board, st, _cfg, _draw([beam]), ["s0", "s2", "s4", "s5", "s7"], 2)
	assert_eq(SolaceTideRules.launch(ctx, st, _place_named(&"t1_b", "s0", "N")).gates, ["N"] as Array[String], "named N guards the N gate")
	assert_eq(SolaceTideRules.launch(ctx, st, _place(&"t1_b", "s0")).gates, ["D"] as Array[String], "unnamed: its own type")
	assert_false(bool(SolaceTideTally.sentry_check(ctx, st, _place_named(&"t1_b", "s0", "N"), &"t1_b", "s0")["useless"]), "named N: an N beam reaches t1_b")
	var bad := SolaceTideTally.sentry_check(ctx, st, _place_named(&"t1_b", "s0", "E"), &"t1_b", "s0")
	assert_eq(String(bad["why"]), "type", "named E does not stop the N beam")
	st.wild_cards = []
	var ctx2 := SolaceTideRules.make_ctx(_board, st, _cfg, _draw([beam]), ["s0", "s2", "s4", "s5", "s7"], 2)
	assert_eq(String(SolaceTideTally.sentry_check(ctx2, st, _place(&"t1_b", "s0"), &"t1_b", "s0")["why"]), "type", "the plain D card is useless against N")


## placements() lists a wild card once per type and only the wild card; a plan with names is deterministic (same list twice).
func test_placements_name_every_wild_card_in_each_type_and_leave_other_plans_unchanged() -> void:
	var st := _st({"t1_b": OK})
	st.wild_cards = ["s0"]
	var beam := _line(["t3_b", "t2_breach", "t1_b"], "ROUTE", "N")
	var ctx := SolaceTideRules.make_ctx(_board, st, _cfg, _draw([beam]), ["s0", "s2", "s4", "s5", "s7"], 2)
	var all := SolaceTideRules.placements(ctx, st)
	var named := 0
	for p in all:
		var names: Dictionary = p.get("names", {})
		var has_wild := false
		for card in (p["sentries"] as Dictionary).values():
			if card == "s0":
				has_wild = true
		assert_eq(names.is_empty(), not has_wild, "names appear exactly when the wild card is placed")
		if has_wild:
			named += 1
			assert_true(SolaceTideRules.TYPES.has(names["s0"]))
	assert_gt(named, 0)
	assert_eq(named % SolaceTideRules.TYPES.size(), 0, "each wild placement is listed once per type")
	assert_eq(str(SolaceTideRules.placements(ctx, st)), str(all), "deterministic")


func _stationed(c: CampaignState) -> StringName:
	var owned := _own(c, 1)
	c.grid.site(owned[0])["stationed"] = String(c.roster[0].id)
	return owned[0]


func test_the_campaign_loads_the_station_card_wild_on_v2_only() -> void:
	for v2 in [true, false]:
		var c := _campaign(v2)
		_stationed(c)
		var st := SolaceTideCampaign.load_state(c, _corp, _cfg)
		var id: String = SolaceTideCampaign.CLASS_CARD_PREFIX + String(c.roster[0].id)
		assert_true(st.station_cards.has(id), "the station card is dealt (v2=%s)" % v2)
		assert_eq(st.wild_cards.has(id), v2, "wild only on a v2 campaign (v2=%s)" % v2)


# ------------------------------------------------------------------------------------------------ 2. Proxy Relay raid effect cut
func test_the_proxy_relay_has_no_raid_effect_on_v2_and_keeps_it_on_v1() -> void:
	for v2 in [true, false]:
		var c := _campaign(v2)
		var owned := _own(c, 2)
		c.grid.site(owned[1])["node_type"] = "proxy_relay"
		var st := SolaceTideCampaign.load_state(c, _corp, _cfg)
		assert_eq(st.proxies.size(), 0 if v2 else 1, "v2=%s" % v2)


# ------------------------------------------------------------------------------------------------ 3. the dealt-first card
func test_an_elite_rack_defense_card_is_not_dealt_first_on_v2() -> void:
	for v2 in [true, false]:
		var c := _campaign(v2)
		var before := c.corp_theme.solace.tide.next_hand.size()
		var card := SolaceTideCampaign.asset_banked(c, _cfg, _lookup, &"flak_array", true)
		assert_false(card.is_empty(), "the card still joins the defense deck")
		assert_eq(c.corp_theme.solace.tide.next_hand.size(), before if v2 else before + 1, "v2=%s" % v2)
	# the Safehouse card is always dealt (v2): station_cards come first in the hand
	var c2 := _campaign(true)
	_stationed(c2)
	var st := SolaceTideCampaign.load_state(c2, _corp, _cfg)
	var hand := SolaceTideRules.draw_hand(st, _cfg, RandomNumberGenerator.new())
	assert_true(hand.has(st.station_cards[0]), "the Safehouse card is always dealt")


# ------------------------------------------------------------------------------------------------ 4. COOL cut
func test_cool_is_not_offered_or_bought_at_the_v2_hq_step() -> void:
	for v2 in [true, false]:
		var c := _campaign(v2)
		c.heat = 40
		var st := SolaceTideCampaign.load_state(c, _corp, _cfg)
		var cools := 0
		for o in SolaceTideRules.between_options(st, _cfg):
			if o[1] == SolaceTideRules.BUILD_COOL:
				cools += 1
		assert_eq(cools > 0, not v2, "COOL options (v2=%s)" % v2)
		var ns := SolaceTideRules.between(st, ["", SolaceTideRules.BUILD_COOL, false], _cfg)
		assert_eq(ns.heat == 40, v2, "between() ignores a COOL pick on v2 (v2=%s)" % v2)
		var schem := c.schematics
		CampaignRules.tide_hq_step(c, _cfg, _lookup, ["", SolaceTideRules.BUILD_COOL, false])
		assert_eq(c.heat == 40 and c.schematics == schem, v2, "the campaign HQ step buys nothing on v2 (v2=%s)" % v2)


# ------------------------------------------------------------------------------------------------ 5. CITY LOST
func _with_infected(st: SolaceTideState, n: int) -> void:
	var sites: Array = []
	for i in n:
		sites.append("t1_%d" % i)
	SolaceTideRules.add_infected(st, sites)


func test_city_lost_at_five_infected_and_doses_do_not_count() -> void:
	var st := _st()
	st.city_lost_at = _cfg.city_lost_infected_at
	assert_eq(st.city_lost_at, 5)
	for n in [1, 2, 3, 4]:
		var s := _st()
		s.city_lost_at = 5
		_with_infected(s, n)
		for i in 6:
			SolaceTideRules.add_dose(s)
		SolaceTideRules.check_loss(s)
		assert_eq(s.lost, SolaceTideState.LOST_NONE, "%d INFECTED with 6 DOSEs: not lost" % n)
		assert_eq(SolaceTideRules.loss_margin(s), 5 - n)
	var lost := _st()
	lost.city_lost_at = 5
	_with_infected(lost, 5)
	for i in 8:
		SolaceTideRules.add_dose(lost)
	SolaceTideRules.check_loss(lost)
	assert_eq(lost.lost, SolaceTideState.LOST_CITY, "5 INFECTED lose the city however many DOSEs are held")
	assert_eq(SolaceTideRules.loss_margin(lost), 0)
	# v1 / the older rule: 5 INFECTED against 8 healthy cards is not lost
	var old := _st()
	_with_infected(old, 5)
	SolaceTideRules.check_loss(old)
	assert_eq(old.lost, SolaceTideState.LOST_NONE, "the older rule needs INFECTED to outnumber healthy cards")


func test_the_hq_warning_shows_at_three_and_four_infected_only() -> void:
	for n in [0, 1, 2, 3, 4, 5, 6]:
		var s := _st()
		s.city_lost_at = 5
		_with_infected(s, n)
		assert_eq(SolaceTideRules.city_lost_warning(s, _cfg), n == 3 or n == 4, "%d INFECTED" % n)
	var old := _st()
	_with_infected(old, 3)
	assert_false(SolaceTideRules.city_lost_warning(old, _cfg), "never under the older rule")


## A raid closes with the 5th INFECTED card (a TAKEN Site): lost at 5, held at 4 (preview == result through the forecast).
func test_a_raid_close_applies_city_lost_with_the_forecast_equal_to_the_result() -> void:
	var beam := _line(["t3_b", "t2_breach", "t1_b"], "ROUTE", "N")
	for held in [3, 4]:
		var st := _st({"t1_b": SolaceTideState.Cond.DOWN})
		st.city_lost_at = 5
		_with_infected(st, held)
		var ctx := SolaceTideRules.make_ctx(_board, st, _cfg, _draw([beam]), ["s0", "s2", "s4", "s5", "s7"], 2)
		var place := {"sentries": {}, "ghost": &"HOME"}
		var played := SolaceTideRules.play(ctx, st, place, ["HOLD"], 0, 0)
		var after: SolaceTideState = played["state"]
		assert_eq(after.owned[&"t1_b"], SolaceTideState.Cond.TAKEN)
		assert_eq(after.lost == SolaceTideState.LOST_CITY, held + 1 >= 5, "%d held + the Site that fell" % held)
		for row in SolaceTideRules.forecast(ctx, st, place, ["HOLD"]):
			var f: SolaceTideState = row["result"]["state"]
			var p: SolaceTideState = SolaceTideRules.play(ctx, st, place, ["HOLD"], int(row["a"]), int(row["hunter"]))["state"]
			assert_eq(f.lost, p.lost, "preview == result (lost)")


func test_the_campaign_loads_the_v2_loss_rule_and_v1_keeps_the_older_one() -> void:
	for v2 in [true, false]:
		var st := SolaceTideCampaign.load_state(_campaign(v2), _corp, _cfg)
		assert_eq(st.city_lost_at, 5 if v2 else 0, "v2=%s" % v2)


## Seeded replay: five INFECTED cards at a v2 raid close end the campaign (CITY LOST); the same seed gives the same hash; four do not.
func _raid_with_infected(n: int, seed_value: int) -> CampaignState:
	var c := _campaign(true, seed_value)
	_own(c, 2)
	var tide := c.corp_theme.solace.tide
	var sites: Array = []
	for i in n:
		sites.append("x%d" % i)
	SolaceTideRules.add_infected(tide, sites)
	var pending := {"raid_id": "raid_claim", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "", "corporation": "solace", "model": "tide", "cadence": "BACKSTOP"}
	c.pending_raids.append(pending)
	var raid := SolaceTideRaid.open(c, _corp, _cfg, pending)
	c.pending_raids.erase(pending)
	if not raid.over:
		raid.plan_auto()
		raid.resolve()
	return c


func test_a_seeded_v2_raid_with_five_infected_ends_in_city_lost_and_four_survive() -> void:
	var a := _raid_with_infected(5, 7)
	var b := _raid_with_infected(5, 7)
	assert_true(a.is_over(), "CITY LOST at the raid's close")
	assert_eq(a.state_hash(), b.state_hash(), "the same seed replays the same campaign")
	assert_eq(String(a.last_raid.get("tier", "")).is_empty(), false)
	var four := _raid_with_infected(4, 7)
	assert_false(four.is_over() and four.last_raid.get("lost", "") == SolaceTideState.LOST_CITY, "four INFECTED cards do not end the city by themselves")


# ------------------------------------------------------------------------------------------------ 6. the Core raid
func _failed_breach(c: CampaignState, times: int) -> void:
	for s in _corp.city_grid.sites:
		if s != null and s.objective == RC.SiteObjective.EXPLOIT and not c.has_exploit(s.exploit_type):
			c.exploits.append(s.exploit_type)
	for i in times:
		c.deaths += 1
		CampaignRules.on_run_closed(c, _corp, _cfg, _lookup, true)


func test_the_failed_breach_retry_queues_a_core_raid_at_once_on_v2() -> void:
	var c := _campaign(true)
	_failed_breach(c, 1)
	assert_true(c.pending_raids.is_empty() or int(c.pending_raids[0]["source"]) != RC.RaidTriggerSource.CORE, "the first failure queues no Core raid")
	_failed_breach(c, 1)
	assert_eq(c.exploits.size(), 0, "the retry that failed spent the Exploits")
	assert_eq(c.pending_raids.size(), 1)
	assert_eq(int(c.pending_raids[0]["source"]), RC.RaidTriggerSource.CORE)
	assert_eq(String(c.pending_raids[0]["cadence"]), SolaceTideCampaign.REASON_CORE, "the raid's tag")
	var v1 := _campaign(false)
	_failed_breach(v1, 2)
	for p in v1.pending_raids:
		assert_ne(int(p["source"]), RC.RaidTriggerSource.CORE, "v1 queues no Core raid")


func test_a_pending_raid_becomes_the_core_raid_and_the_slot_is_used_once() -> void:
	var c := _campaign(true)
	c.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.HEAT_THRESHOLD, "site_id": "", "corporation": "solace", "model": "tide", "cadence": "HEAT"})
	_failed_breach(c, 2)
	assert_eq(c.pending_raids.size(), 1)
	assert_eq(int(c.pending_raids[0]["source"]), RC.RaidTriggerSource.CORE)


func test_the_core_raid_hits_home_for_the_config_value_and_survives_save_and_load() -> void:
	var c := _campaign(true, 3)
	_failed_breach(c, 2)
	var loaded := CampaignState.from_dict(c.to_dict())
	assert_eq(int(loaded.pending_raids[0]["source"]), RC.RaidTriggerSource.CORE, "saved and loaded")
	assert_eq(String(loaded.pending_raids[0]["cadence"]), SolaceTideCampaign.REASON_CORE)
	var raid := SolaceTideRaid.open(loaded, _corp, _cfg, loaded.pending_raids[0])
	assert_eq(raid.st.forced_home, _cfg.core_raid_home_hit)
	assert_eq(_cfg.core_raid_home_hit, 50)
	for row in raid.preview():
		assert_eq(int(row["result"]["home_dmg"]), 50, "every outcome of the preview carries the Core hit")
	# a normal raid is decided by the Heat band
	var normal := SolaceTideRaid.open(_campaign(true, 3), _corp, _cfg, {"raid_id": "raid_claim", "source": RC.RaidTriggerSource.HEAT_THRESHOLD, "cadence": "HEAT"})
	assert_eq(normal.st.forced_home, 0)


func _core_raid(seed_value: int) -> CampaignState:
	var c := _campaign(true, seed_value)
	_own(c, 2)
	_failed_breach(c, 2)
	var pending: Dictionary = c.pending_raids[0]
	var raid := SolaceTideRaid.open(c, _corp, _cfg, pending)
	c.pending_raids.erase(pending)
	if not raid.over:
		raid.plan_auto()
		raid.resolve()
	return c


func test_a_seeded_core_raid_replays_and_resolves_through_the_normal_tide_raid() -> void:
	var a := _core_raid(11)
	var b := _core_raid(11)
	assert_eq(a.state_hash(), b.state_hash(), "seeded replay")
	assert_eq(a.raids_won + a.raids_lost, 1, "one raid was fought")
	assert_eq(a.last_raid.get("model", ""), "tide")
	var hit: int = a.grid.home_max_integrity - a.grid.home_integrity
	assert_true(hit == 0 or hit == _cfg.core_raid_home_hit or a.is_over(), "home is hit for 50 or not at all (ghost, gate)")
