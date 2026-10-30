extends GutTest
## GDD v2 (S6) rule tests for the Infected Tide: the three responses, the home gate, the Firewall and Proxy Relay effects, the
## guaranteed defense-card draw and the Safehouse card, the INFECTED hand cap, death Heat, and a seeded replay of 5 raids through the
## whole raid path. The fixture parity with the Python model is test_solace_tide_v2_parity; the cadence is in test_solace_tide_campaign.

const GRAPH := "res://tests/fixtures/tide_v2_golden/graph.json"

var _cfg: CampaignConfigData
var _board: SolaceTideBoard


func before_all() -> void:
	_cfg = load("res://content/config/campaign_config.tres")
	_board = SolaceTideBoard.from_dict(JSON.parse_string(FileAccess.open(GRAPH, FileAccess.READ).get_as_text()), _cfg.solace_tide_route_max_links)


func _st(owned: Dictionary = {}, heat: int = 0) -> SolaceTideState:
	var s := SolaceTideState.start(_cfg, 50)
	s.heat = heat
	for k in owned.keys():
		s.owned[StringName(k)] = owned[k]
	return s


func _line(cells: Array, kind: String = "ROUTE", t: String = "D") -> Dictionary:
	var c: Array = []
	for x in cells:
		c.append(StringName(x))
	return {"kind": kind, "cells": c, "type": t, "home": kind == "ROUTE"}


## Three candidate ROUTEs on spokes e, f, g (so they never touch the Sites of the scenarios), the given known beams, a hunter on spoke h.
func _draw(known: Array, cands: Array = [], hunter_cells: Array = ["t3_h"]) -> Dictionary:
	var cs: Array = cands
	if cs.is_empty():
		cs = [_line(["t3_e", "t2_e", "t1_e"], "ROUTE", "N"), _line(["t3_f", "t2_f", "t1_f"], "ROUTE", "E"), _line(["t3_g", "t2_g", "t1_g"], "ROUTE", "D")]
	return {"known": known, "cands": cs, "real_a": 0, "hunter_type": "N",
		"hunters": [_line(hunter_cells, "STREET", "N"), _line(hunter_cells, "STREET", "N")], "hunter_real": 0, "n_paths": 29}


func _ctx(st: SolaceTideState, draw: Dictionary, hand: Array = ["s0", "s2", "s4", "s5", "s7"]) -> SolaceTideRules.Ctx:
	return SolaceTideRules.make_ctx(_board, st, _cfg, draw, hand, 2)


func _place(sent: Dictionary = {}, ghost: StringName = &"") -> Dictionary:
	var m := {}
	for k in sent.keys():
		m[StringName(k)] = sent[k]
	return {"sentries": m, "ghost": ghost}


const OK := SolaceTideState.Cond.OK


# ------------------------------------------------------------------------------------------------ responses (GDD 7.2)
func test_the_responses_are_hold_shift_and_jam_and_each_but_hold_costs_two_heat() -> void:
	var st := _st({"t1_a": OK, "t1_b": OK})
	var ctx := _ctx(st, _draw([_line(["t3_a", "t2_intel", "t1_a"])]))
	var sw := SolaceTideRules.launch(ctx, st, _place({"t1_a": "s0"}))
	var heads := {}
	for o in SolaceTideRules.response_options(ctx, sw):
		heads[String(o[0])] = true
	assert_eq(heads.keys().size(), 3, "HOLD, SHIFT and JAM")
	assert_true(heads.has("HOLD") and heads.has("SHIFT") and heads.has("JAM"))
	var hold := SolaceTideRules.play(ctx, st, _place({"t1_a": "s0"}), ["HOLD"], 0, 0)
	assert_eq((hold["state"] as SolaceTideState).heat, maxi(0, _cfg.solace_tide_clean_heat) if hold["clean"] else 0)
	for resp in [["JAM"], ["SHIFT", &"t1_a", &"t1_b"]]:
		var r := SolaceTideRules.play(ctx, st, _place({"t1_a": "s0"}), resp, 0, 0)
		var base := 0 if not r["clean"] else _cfg.solace_tide_clean_heat
		assert_eq((r["state"] as SolaceTideState).heat, maxi(0, _cfg.solace_tide_card_response_heat + base), "%s costs %d Heat" % [resp[0], _cfg.solace_tide_card_response_heat])


func test_jam_cancels_the_hunter() -> void:
	var st := _st({"t1_a": OK})
	var draw := _draw([_line(["t3_h"], "STREET")], [], ["t3_a", "t2_intel", "t1_a"])
	var ctx := _ctx(st, draw)
	var held := SolaceTideRules.play(ctx, st, _place(), ["HOLD"], 0, 0)
	assert_eq((held["state"] as SolaceTideState).owned[&"t1_a"], SolaceTideState.Cond.DOWN, "the hunter hits the Site")
	var jammed := SolaceTideRules.play(ctx, st, _place(), ["JAM"], 0, 0)
	assert_eq((jammed["state"] as SolaceTideState).owned[&"t1_a"], OK, "JAM cancels it")
	assert_false(jammed["trace"].any(func(e: Array) -> bool: return e[0] == "hunter"))


func test_shift_moves_a_sentry_to_a_free_site_on_a_line() -> void:
	var st := _st({"t1_a": OK, "t1_b": OK})
	var known := _line(["t3_b", "t2_breach", "t1_b"], "ROUTE", "N")
	var ctx := _ctx(st, _draw([known], [_line(["t3_a", "t2_intel", "t1_a"], "ROUTE", "E"), _line(["t3_f", "t2_f", "t1_f"], "ROUTE", "E"), _line(["t3_g", "t2_g", "t1_g"], "ROUTE", "D")]))
	var place := _place({"t1_a": "s2"})  # an N sentry on t1_a, where no N beam arrives
	var moved := ["SHIFT", &"t1_a", &"t1_b"]
	var sw := SolaceTideRules.launch(ctx, st, place)
	assert_true(SolaceTideRules.response_options(ctx, sw).has(moved), "SHIFT is offered with a SHIFT card in the response hand")
	assert_false(SolaceTideRules.is_bend(moved))
	var stay := SolaceTideRules.play(ctx, st, place, ["HOLD"], 0, 0)
	assert_eq((stay["state"] as SolaceTideState).owned[&"t1_b"], SolaceTideState.Cond.DOWN)
	var res := SolaceTideRules.play(ctx, st, place, moved, 0, 0)
	assert_eq((res["state"] as SolaceTideState).owned[&"t1_b"], OK, "the moved N sentry blocks the N beam")
	assert_true((res["trace"] as Array).has(["known0", "t1_b", "block"]))
	for row in SolaceTideRules.forecast(ctx, st, place, moved):
		var again := SolaceTideRules.play(ctx, st, place, moved, row["a"], row["hunter"])
		assert_eq((row["result"]["state"] as SolaceTideState).to_dict(), (again["state"] as SolaceTideState).to_dict(), "preview == result")


# ------------------------------------------------------------------------------------------------ the home gate (GDD 7.2)
## A sentry on the last owned Site before home on any ROUTE guards home against every ROUTE of its type.
func test_the_home_gate_guards_home_against_every_route_of_the_sentrys_type() -> void:
	var st := _st({"t1_b": OK, "t1_c": OK})
	var draw := _draw([_line(["t3_b", "t2_breach", "t1_b"], "ROUTE", "D")], [_line(["t3_c", "t2_virus", "t1_c"], "ROUTE", "N"),
		_line(["t3_f", "t2_f", "t1_f"], "ROUTE", "E"), _line(["t3_g", "t2_g", "t1_g"], "ROUTE", "D")])
	var ctx := _ctx(st, draw)
	var ungated := SolaceTideRules.play(ctx, st, _place(), ["HOLD"], 0, 0)
	assert_lt((ungated["state"] as SolaceTideState).home, 50, "no sentry: home is hit")
	# an N sentry on t1_c (the last owned Site before home on the N ROUTE) guards home against every N ROUTE; the D beam still arrives
	var place := _place({"t1_c": "s2"})
	var sw := SolaceTideRules.launch(ctx, st, place)
	assert_eq(sw.gates, ["N"], "the gate is the sentry's type")
	var res := SolaceTideRules.play(ctx, st, place, ["HOLD"], 0, 0)
	assert_lt((res["state"] as SolaceTideState).home, 50, "the D ROUTE is not gated")
	# a D sentry on t1_b gates the D ROUTE: with the other ROUTEs blocked by the ghost-less plan, only the N ROUTE can hit
	var d_gate := SolaceTideRules.launch(ctx, st, _place({"t1_b": "s0"}))
	assert_eq(d_gate.gates, ["D"])
	var both := SolaceTideRules.launch(ctx, st, _place({"t1_b": "s0", "t1_c": "s2"}))
	assert_eq(both.gates, ["D", "N"], "two gates")
	# a D gate on t1_b stops every other D ROUTE at home: the known D beam is blocked by the sentry itself, the three D candidates (on
	# spokes where nothing is owned) arrive at home and find it guarded
	var all_d := _draw([_line(["t3_b", "t2_breach", "t1_b"], "ROUTE", "D")], [_line(["t3_e", "t2_e", "t1_e"], "ROUTE", "D"),
		_line(["t3_f", "t2_f", "t1_f"], "ROUTE", "D"), _line(["t3_g", "t2_g", "t1_g"], "ROUTE", "D")])
	var gated := SolaceTideRules.play(_ctx(st, all_d), st, _place({"t1_b": "s0"}), ["HOLD"], 0, 0)
	assert_eq((gated["state"] as SolaceTideState).home, 50, "the gate guards home against every D ROUTE")
	assert_true((gated["trace"] as Array).any(func(e: Array) -> bool: return e[2] == "gate"), "a gated ROUTE is stopped at home")
	var open := SolaceTideRules.play(_ctx(st, all_d), st, _place(), ["HOLD"], 0, 0)
	assert_lt((open["state"] as SolaceTideState).home, 50, "without the sentry the same raid hits home")
	# a sentry elsewhere is no gate
	assert_true(SolaceTideRules.launch(ctx, st, _place({"t3_b": "s0"})).gates.is_empty())


func test_a_sentry_that_stands_before_the_last_owned_site_is_no_gate() -> void:
	var st := _st({"t1_b": OK, "t2_breach": OK})
	var ctx := _ctx(st, _draw([_line(["t3_b", "t2_breach", "t1_b"], "ROUTE", "D")]))
	assert_true(SolaceTideRules.launch(ctx, st, _place({"t2_breach": "s0"})).gates.is_empty(), "t2_breach is not the last owned Site before home")
	assert_eq(SolaceTideRules.launch(ctx, st, _place({"t1_b": "s0"})).gates, ["D"])


# ------------------------------------------------------------------------------------------------ node effects (GDD 3.3)
func test_a_firewall_relay_is_a_fixed_sentry_while_the_node_is_ok() -> void:
	var st := _st({"t1_b": OK})
	st.relays[&"t1_b"] = "D"
	var ctx := _ctx(st, _draw([_line(["t3_b", "t2_breach", "t1_b"], "STREET", "D")]))
	var res := SolaceTideRules.play(ctx, st, _place(), ["HOLD"], 0, 0)
	assert_true((res["trace"] as Array).has(["known0", "t1_b", "block"]), "the Relay's D sentry blocks the D beam with nothing placed")
	assert_eq((res["state"] as SolaceTideState).owned[&"t1_b"], OK)
	# a DOWN node loses its effect
	var down := _st({"t1_b": SolaceTideState.Cond.DOWN})
	down.relays[&"t1_b"] = "D"
	var hit := SolaceTideRules.play(_ctx(down, _draw([_line(["t3_b", "t2_breach", "t1_b"], "STREET", "D")])), down, _place(), ["HOLD"], 0, 0)
	assert_false((hit["trace"] as Array).has(["known0", "t1_b", "block"]), "a DOWN Relay does not block")
	# a placed card on the Relay's Site overrides its fixed type
	var over := SolaceTideRules.play(ctx, st, _place({"t1_b": "s2"}), ["HOLD"], 0, 0)  # an N card on a D Relay
	assert_false((over["trace"] as Array).has(["known0", "t1_b", "block"]), "the placed N card replaces the fixed D")


func test_a_proxy_relay_takes_one_off_the_home_hit_on_its_route() -> void:
	var line := _line(["t3_b", "t2_breach", "t1_b"], "ROUTE", "D")
	var st := _st({"t1_b": OK})
	var plain := SolaceTideRules.play(_ctx(st, _draw([line])), st, _place(), ["HOLD"], 0, 0)
	var dmg: int = _cfg.solace_tide_home_hit_damage_by_band[0]
	assert_eq(50 - (plain["state"] as SolaceTideState).home, dmg)
	st.proxies.append(&"t1_b")
	# the D beam is blocked by nothing, hits t1_b (DOWN) and then home: the Proxy Relay's node is OK at the raid's start
	var res := SolaceTideRules.play(_ctx(st, _draw([line])), st, _place(), ["HOLD"], 0, 0)
	assert_eq(50 - (res["state"] as SolaceTideState).home, dmg - 1, "1 off the hit")
	var down := _st({"t1_b": SolaceTideState.Cond.DOWN})
	down.proxies.append(&"t1_b")
	var none := SolaceTideRules.play(_ctx(down, _draw([line])), down, _place(), ["HOLD"], 0, 0)
	assert_eq(50 - (none["state"] as SolaceTideState).home, dmg, "a DOWN Proxy Relay does nothing")


# ------------------------------------------------------------------------------------------------ the hand (GDD 7.2)
func _rng(seed_: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r


func test_a_card_won_since_the_last_raid_is_dealt_first_and_spent_by_the_raid() -> void:
	var st := _st({"t1_a": OK})
	SolaceTideRules.add_asset(st, "E", "SHIFT", true)
	SolaceTideRules.add_asset(st, "N", "GUARD", false)
	assert_eq(st.next_hand, ["a00"])
	for seed_i in 25:
		var hand := SolaceTideRules.draw_hand(st, _cfg, _rng(seed_i))
		assert_eq(hand[0], "a00", "the guaranteed card leads the hand (seed %d)" % seed_i)
		assert_eq(hand.size(), _cfg.solace_tide_hand_base)
		assert_eq(hand.size(), (hand as Array).filter(func(x: String) -> bool: return hand.count(x) == 1).size(), "no card twice")
	SolaceTideRules.finish_raid(st)
	assert_true(st.next_hand.is_empty(), "spent")
	var sizes := {}
	for seed_i in 40:
		sizes[SolaceTideRules.draw_hand(st, _cfg, _rng(seed_i))[0]] = true
	assert_gt(sizes.size(), 1, "with nothing guaranteed the first card is the shuffle's")


func test_the_stationed_operatives_card_is_always_dealt() -> void:
	var st := _st({"t1_a": OK})
	st.deck.append(["c_op1", "D", "GUARD"])
	st.sort_deck()
	st.station_cards.append("c_op1")
	SolaceTideRules.add_asset(st, "E", "SHIFT", true)
	for seed_i in 25:
		var hand := SolaceTideRules.draw_hand(st, _cfg, _rng(seed_i))
		assert_true(hand.has("c_op1"), "the Safehouse card is in the hand (seed %d)" % seed_i)
		assert_true(hand.has("a00"), "and so is the card won")
		assert_eq(hand.slice(0, 2), ["a00", "c_op1"], "both lead: the won card, then the station card")


func test_at_most_two_infected_cards_are_dealt_into_a_hand_and_the_rest_stay_in_the_deck() -> void:
	var st := _st({"t1_a": OK})
	var ids: Array = []
	for i in 9:
		ids.append(&"t1_a")
	SolaceTideRules.add_infected(st, ids)
	assert_eq(st.wound_count(), 9)
	var most := 0
	for seed_i in 60:
		var hand := SolaceTideRules.draw_hand(st, _cfg, _rng(seed_i))
		var n := 0
		for id in hand:
			for c in st.deck:
				if c[0] == id and c[2] == "WOUND":
					n += 1
		assert_lte(n, _cfg.raid_hand_infected_cap, "seed %d" % seed_i)
		most = maxi(most, n)
		assert_eq(hand.size(), _cfg.solace_tide_hand_base)
	assert_eq(most, _cfg.raid_hand_infected_cap, "the cap is reached")
	assert_eq(st.wound_count(), 9, "the others stay in the deck: they still count for CITY LOST")
	SolaceTideRules.check_loss(st)
	assert_eq(st.lost, SolaceTideState.LOST_CITY, "9 INFECTED against 8 healthy")


# ------------------------------------------------------------------------------------------------ death Heat (GDD 11.4)
func test_a_death_adds_ten_plus_the_tier_of_the_run() -> void:
	for tier in [1, 2, 3, 4]:
		var c := CampaignState.new()
		c.heat = 0
		assert_eq(HeatRules.death_heat(c, _cfg, tier), 10 + tier)
	var st := _st()
	SolaceTideRules.netrun_death(st, _cfg, 3)
	assert_eq(st.heat, 13)
	assert_eq(st.heat_gained, 13, "and it counts toward the next raid")


# ------------------------------------------------------------------------------------------------ the raid path: node effects and a seeded replay
func _replay(roundtrip: bool) -> String:
	var st := _st({"t1_a": OK, "t1_b": OK, "t1_c": OK, "t2_intel": OK, "t2_breach": OK}, 30)
	st.relays[&"t1_b"] = "N"
	st.proxies.append(&"t1_c")
	st.schematics = 100
	SolaceTideRules.add_dose(st)
	SolaceTideRules.add_asset(st, "D", "GUARD", true)
	var rng := _rng(2026)
	var out := PackedStringArray()
	for idx in 5:
		var ctx := SolaceTideRules.begin_raid(_board, st, _cfg, rng, idx)
		var places := SolaceTideRules.placements(ctx, st)
		var place: Dictionary = places[(idx * 7 + 1) % places.size()]
		var opts := SolaceTideRules.response_options(ctx, SolaceTideRules.launch(ctx, st, place))
		var resp: Array = opts[(idx * 3) % opts.size()]
		var rows := SolaceTideRules.forecast(ctx, st, place, resp)
		var res := SolaceTideRules.play(ctx, st, place, resp, ctx.draw["real_a"], ctx.draw["hunter_real"])
		for row in rows:  # preview == result, for the real outcome
			if row["a"] == ctx.draw["real_a"] and row["hunter"] == ctx.draw["hunter_real"] and row["b_slot"] == 0:
				assert_eq((row["result"]["state"] as SolaceTideState).to_dict(), (res["state"] as SolaceTideState).to_dict(), "raid %d: preview == result" % idx)
		st = res["state"]
		SolaceTideRules.finish_raid(st)
		out.append("%s|%s|%s" % [res["tier"], str(res["trace"]), str(resp)])
		if st.lost != "":
			break
		# HQ: repair every Site that is DOWN, so the fall rule has little to do; the replay stays alive
		for s in st.owned.keys():
			if int(st.owned[s]) == SolaceTideState.Cond.DOWN and st.schematics >= 5:
				st.owned[s] = OK
				st.schematics -= 5
		st.heat = mini(st.heat + 4, 99)
		if roundtrip:
			var relays := st.relays.duplicate()
			var proxies := st.proxies.duplicate()
			var next := SolaceTideState.from_dict(JSON.parse_string(JSON.stringify(st.to_dict())))
			next.relays = relays
			next.proxies = proxies
			st = next
	out.append(JSON.stringify(st.to_dict()))
	return "\n".join(out)


func test_a_seeded_replay_of_five_raids_is_the_same_with_a_save_between_them() -> void:
	var a := _replay(false)
	assert_eq(_replay(false), a, "same seed, same inputs, same raids")
	assert_eq(_replay(true), a, "a save and load between raids changes nothing")
	assert_gt(a.length(), 200)
