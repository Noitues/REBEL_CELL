extends GutTest
## Solace tide rules (GDD v2 7): preview equals result, seeded replay, and the rule tests that outlived the v1 rules. Scenarios are
## built by hand on the Solace graph of the old oracle golden (its states, lines and hands are only INPUTS here; the v2 rules are
## pinned against the sim in test_solace_tide_v2_parity and in test_solace_tide_v2).

const GOLDEN := "res://tools/raid_concepts/data/solace_raid_golden.json"

var _cfg: CampaignConfigData
var _board: SolaceTideBoard
var _golden: Dictionary


func before_all() -> void:
	_cfg = load("res://content/config/campaign_config.tres")
	_golden = JSON.parse_string(FileAccess.open(GOLDEN, FileAccess.READ).get_as_text())
	_board = SolaceTideBoard.from_dict(_golden["graph"], _cfg.solace_tide_route_max_links)


# ------------------------------------------------------------------------------------------------ helpers
func _st(owned: Dictionary = {}) -> SolaceTideState:
	var s := SolaceTideState.start(_cfg, 50)
	for k in owned.keys():
		s.owned[StringName(k)] = owned[k]
	return s


func _line(cells: Array, kind: String = "ROUTE", t: String = "D") -> Dictionary:
	var c: Array = []
	for x in cells:
		c.append(StringName(x))
	return {"kind": kind, "cells": c, "type": t, "home": kind == "ROUTE"}


## A draw with the given known routes; the candidates are pool paths 0..2, hunters two streets away from everything.
func _draw(known: Array, cands: Array = []) -> Dictionary:
	var cs: Array = cands
	if cs.is_empty():
		cs = [_line(["t3_f", "t2_f", "t1_f"], "ROUTE", "N"), _line(["t3_g", "t2_g", "t1_g"], "ROUTE", "E"),
			_line(["t3_d", "t2_d", "t1_d"], "ROUTE", "D")]
	return {"known": known, "cands": cs, "real_a": 0, "hunter_type": "D",
		"hunters": [_line(["t3_h"], "STREET"), _line(["t1_h"], "STREET")], "hunter_real": 0, "n_paths": 29}


func _ctx(st: SolaceTideState, draw: Dictionary, hand: Array = ["s0", "s1", "s2", "s5"], idx: int = 1) -> SolaceTideRules.Ctx:
	return SolaceTideRules.make_ctx(_board, st, _cfg, draw, hand, idx)


func _place(sent: Dictionary = {}, ghost: StringName = &"") -> Dictionary:
	var m := {}
	for k in sent.keys():
		m[StringName(k)] = sent[k]
	return {"sentries": m, "ghost": ghost}


func _wounds(st: SolaceTideState, tied: String = "") -> int:
	var n := 0
	for c in st.deck:
		if c[2] == "WOUND" and (tied == "" or c[1] == tied):
			n += 1
	return n


# ------------------------------------------------------------------------------------------------ item 2: preview == result
func test_forecast_equals_play_on_the_golden_raids() -> void:
	var bad := 0
	var rows_checked := 0
	var bend_seen := 0
	for rec in _golden["random_raids"]:
		var st := SolaceTideState.from_dict(rec["before"])
		var draw := SolaceTideRules.draw_from_json(rec["draw"])
		var ctx := SolaceTideRules.make_ctx(_board, st, _cfg, draw, rec["hand"], int(rec["raid"]))
		var place := SolaceTideRules.place_from_json(rec["place"])
		var opts := SolaceTideRules.response_options(ctx, SolaceTideRules.launch(ctx, st, place))
		var pick: Array = []
		for i in opts.size():
			if SolaceTideRules.is_bend(opts[i]) or i % 7 == 0 or i == opts.size() - 1:
				pick.append(opts[i])
		for resp in pick:
			if SolaceTideRules.is_bend(resp):
				bend_seen += 1
			var rows := SolaceTideRules.forecast(ctx, st, place, resp)
			for row in rows:
				var res := SolaceTideRules.play(ctx, st, place, resp, row["a"], row["hunter"])
				var f: Dictionary = row["result"]
				rows_checked += 1
				if res["tier"] != row["tier"] or res["trace"] != f["trace"] or res["b_pick"] != f["b_pick"] \
						or res["lean"] != f["lean"] or res["state"].to_dict() != f["state"].to_dict() or res["clean"] != f["clean"]:
					bad += 1
	gut.p("forecast rows compared: %d (SHIFT bend responses %d)" % [rows_checked, bend_seen])
	assert_eq(bad, 0, "forecast rows that differ from play")
	assert_gt(rows_checked, 1000)
	assert_gt(bend_seen, 0)


# ------------------------------------------------------------------------------------------------ item 3: seeded replay
func _owned_start() -> SolaceTideState:
	return _st({"t1_a": SolaceTideState.Cond.OK, "t1_b": SolaceTideState.Cond.OK, "t2_intel": SolaceTideState.Cond.OK,
		"t1_c": SolaceTideState.Cond.OK})


func test_the_same_seed_draws_the_same_raid() -> void:
	var st := _owned_start()
	var r1 := RandomNumberGenerator.new()
	r1.seed = 4242
	var r2 := RandomNumberGenerator.new()
	r2.seed = 4242
	var d1 := SolaceTideRules.draw_lines(_board, st, _cfg, r1)
	var h1 := SolaceTideRules.draw_hand(st, _cfg, r1)
	var d2 := SolaceTideRules.draw_lines(_board, st, _cfg, r2)
	var h2 := SolaceTideRules.draw_hand(st, _cfg, r2)
	assert_eq(d1, d2)
	assert_eq(h1, h2)
	assert_eq(h1.size(), _cfg.solace_tide_hand_base, "GDD v2 7.2: the hand is the base at every Heat")
	var differs := false
	for seed_i in range(1, 12):
		var r3 := RandomNumberGenerator.new()
		r3.seed = seed_i
		if SolaceTideRules.draw_lines(_board, st, _cfg, r3) != d1:
			differs = true
	assert_true(differs, "other seeds draw other raids")


func test_the_drawn_lines_are_legal() -> void:
	var st := _owned_start()
	for seed_i in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_i
		st.raid_n = seed_i % 8
		var d := SolaceTideRules.draw_lines(_board, st, _cfg, rng)
		var cands: Array = d["cands"]
		assert_eq(cands.size(), 3)
		var types := {}
		var live_counts: Array[int] = []
		var chosen := {}
		for ln in cands:
			types[ln["type"]] = true
			chosen[str(ln["cells"])] = true
			var n := 0
			for s in ln["cells"]:
				if st.is_live(s):
					n += 1
			live_counts.append(n)
		assert_eq(types.size(), 3, "distinct types")
		assert_eq(chosen.size(), 3, "distinct paths")
		var worst: int = live_counts.min()
		for p in _board.route_pool:
			if not chosen.has(str(p)):
				var n := 0
				for s in p:
					if st.is_live(s):
						n += 1
				assert_true(n <= worst, "candidates are the routes through the most live Sites")
		assert_true(d["real_a"] >= 0 and d["real_a"] < 3)
		assert_eq((d["known"] as Array).size(), SolaceTideRules.known_count(st.heat, _cfg), "the known beams the Heat band fires")
		assert_eq((d["hunters"] as Array).size(), 2)
		if st.raid_n < _cfg.solace_tide_early_raids:
			for ln in d["known"]:
				assert_eq(ln["kind"], "ROUTE", "early raids draw known routes")
		else:
			for ln in d["known"]:
				assert_eq(ln["kind"], "STREET", "later raids draw known streets")
		for ln in d["hunters"]:
			assert_eq(ln["home"], false)


func _run_campaign(roundtrip: bool) -> String:
	var st := _owned_start()
	st.schematics = 60
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for idx in 5:
		var ctx := SolaceTideRules.begin_raid(_board, st, _cfg, rng, idx)
		if ctx == null:
			break
		var places := SolaceTideRules.placements(ctx, st)
		var place: Dictionary = places[(idx * 5) % places.size()]
		var sw := SolaceTideRules.launch(ctx, st, place)
		var opts := SolaceTideRules.response_options(ctx, sw)
		var resp: Array = opts[idx % opts.size()]
		var res := SolaceTideRules.play(ctx, st, place, resp, ctx.draw["real_a"], ctx.draw["hunter_real"])
		st = res["state"]
		SolaceTideRules.finish_raid(st, resp, idx)
		if st.lost != "":
			break
		var bo := SolaceTideRules.between_options(st, _cfg)
		st = SolaceTideRules.between(st, bo[bo.size() - 1], _cfg)
		if roundtrip:
			st = SolaceTideState.from_dict(JSON.parse_string(JSON.stringify(st.to_dict())))
	return JSON.stringify(st.to_dict())


func test_a_seeded_campaign_replays_and_survives_a_save() -> void:
	var a := _run_campaign(false)
	assert_eq(_run_campaign(false), a, "same seed, same inputs, same state")
	assert_eq(_run_campaign(true), a, "a save and load between raids changes nothing")


# ------------------------------------------------------------------------------------------------ item 5: rules
func test_a_home_hit_costs_integrity_only() -> void:
	var st := _st({"t1_b": SolaceTideState.Cond.OK})
	var ctx := _ctx(st, _draw([_line(["t3_b", "t2_breach", "t1_b"]), _line(["t3_c", "t2_virus", "t1_c"]),
		_line(["t3_c", "t2_virus", "t1_c"], "ROUTE", "N")]))
	var res := SolaceTideRules.play(ctx, st, _place({"t1_b": "s2"}), ["HOLD"], 0, 0)
	var ns: SolaceTideState = res["state"]
	assert_eq(ns.home, 50 - _cfg.solace_tide_home_hit_damage_by_band[0], "HOME is hit once per raid even when several routes arrive")
	assert_eq(_wounds(ns), 0, "GDD 7.3: INFECTED cards come only from lost Sites, never from a home hit")


func test_the_ghost_on_home_takes_no_hit() -> void:
	var st := _st({"t1_b": SolaceTideState.Cond.OK, "t1_c": SolaceTideState.Cond.OK})
	var ctx := _ctx(st, _draw([_line(["t3_b", "t2_breach", "t1_b"]), _line(["t3_c", "t2_virus", "t1_c"]),
		_line(["t3_c", "t2_virus", "t1_c"], "ROUTE", "N")]))
	var ghosted := SolaceTideRules.play(ctx, st, _place({}, &"HOME"), ["HOLD"], 0, 0)
	assert_eq((ghosted["state"] as SolaceTideState).home, 50)


func test_purge_damage_only_for_the_queued_purge_raid() -> void:
	var st := _st({"t1_b": SolaceTideState.Cond.OK})
	st.heat = 100
	var draw := _draw([_line(["t3_b", "t2_breach", "t1_b"]), _line(["t3_c"], "STREET"), _line(["t3_c"], "STREET")])
	var normal := SolaceTideRules.play(_ctx(st, draw), st, _place(), ["HOLD"], 0, 0)
	assert_eq((normal["state"] as SolaceTideState).home, 50 - _cfg.solace_tide_home_hit_damage_by_band[3])
	st.purge_queued = true
	var purge := SolaceTideRules.play(_ctx(st, draw), st, _place(), ["HOLD"], 0, 0)
	assert_eq((purge["state"] as SolaceTideState).home, 50 - _cfg.solace_tide_home_hit_damage_by_band[4])
	SolaceTideRules.finish_raid(purge["state"], ["HOLD"], 1)
	assert_false((purge["state"] as SolaceTideState).purge_queued)


func test_add_heat_queues_purge_on_a_crossing_while_armed_only() -> void:
	var st := _st()
	st.heat = 95
	assert_true(SolaceTideRules.add_heat(st, 5, _cfg))
	assert_true(st.purge_queued)
	st.purge_queued = false
	assert_false(SolaceTideRules.add_heat(st, 3, _cfg), "100 is used up until Heat falls 10 below it")
	assert_false(st.purge_queued)
	assert_eq(st.heat, 100, "clamped to heat_max")
	assert_eq(st.heat_gained, 8, "gains count in full, even where the meter is capped")


func test_shift_bends_a_known_beam_and_a_card_response_costs_heat() -> void:
	var known := _line(["t3_b", "t2_breach", "t1_b"])
	var st := _st({"t1_a": SolaceTideState.Cond.OK, "t1_b": SolaceTideState.Cond.OK})
	var draw := _draw([known, _line(["t3_c", "t2_virus", "t1_c"]), _line(["t3_c", "t2_virus", "t1_c"])])
	var nbrs := SolaceTideRules.bend_neighbors(_board, draw, st, 1)
	for p in nbrs[0]:
		assert_ne(p, known["cells"])
		assert_true(p[0] == &"t3_b" or p[p.size() - 1] == &"t1_b", "starts or ends at the same Site")
	assert_gt((nbrs[0] as Array).size(), 0)
	var idx := -1
	for p in nbrs[0]:
		var at := _board.route_pool.find(p)
		assert_gt(at, idx, "pool order")
		idx = at
	var target: Array = nbrs[0][0]
	var ctx := _ctx(st, draw, ["s0", "s5", "s1", "s2"])
	var sw := SolaceTideRules.launch(ctx, st, _place())
	var found := false
	for o in SolaceTideRules.response_options(ctx, sw):
		if SolaceTideRules.is_bend(o) and o[1] == 0 and o[2] == target:
			found = true
		assert_true(["HOLD", "SHIFT", "JAM"].has(String(o[0])), "GDD 7.2: three responses, HOLD / SHIFT / JAM")
	assert_true(found, "SHIFT bends a beam with a SHIFT card in hand")
	var plain := SolaceTideRules.play(ctx, st, _place(), ["HOLD"], 0, 0)
	var bent := SolaceTideRules.play(ctx, st, _place(), ["SHIFT", 0, target], 0, 0)
	var hit_plain: Array = []
	for t in plain["trace"]:
		if t[0] == "known0":
			hit_plain.append(t[1])
	assert_true(hit_plain.has("t1_b"), "the plain beam hits t1_b")
	var hit_bent: Array = []
	for t in bent["trace"]:
		if t[0] == "known0":
			hit_bent.append(t[1])
	if not target.has(&"t1_b"):
		assert_false(hit_bent.has("t1_b"), "the bent beam left the old cells")
	assert_eq((bent["state"] as SolaceTideState).heat, _cfg.solace_tide_card_response_heat + st.heat, "a card response costs Heat")
	var quiet := _draw([_line(["t3_h"], "STREET"), _line(["t3_h"], "STREET"), _line(["t3_h"], "STREET")])
	var q := SolaceTideRules.play(_ctx(st, quiet, ["s0", "s5", "s1", "s2"]), st, _place(), ["HOLD"], 0, 0)
	assert_eq(q["b_pick"], plain["b_pick"], "the known beams do not change B")


func test_the_breach_has_one_retry_then_the_exploits_are_spent_and_retaken() -> void:
	var st := _st({"t2_intel": SolaceTideState.Cond.OK, "t2_breach": SolaceTideState.Cond.OK, "t2_virus": SolaceTideState.Cond.OK})
	st.held = [&"t2_breach", &"t2_intel", &"t2_virus"]
	SolaceTideRules.breach_failed(st, _cfg, 5)
	assert_eq(st.breach_fails, 1)
	assert_eq(st.held.size(), 3, "the first failure keeps the Exploits")
	assert_eq(st.deaths, 1)
	assert_eq(st.heat, _cfg.death_heat_base + 4, "death Heat at tier 4")
	SolaceTideRules.breach_failed(st, _cfg, 6)
	assert_eq(st.held.size(), 0, "the second failure spends them")
	assert_eq(st.breach_fails, 0)
	var sites := SolaceTideRules.retake_sites(st, _board)
	assert_eq(sites.size(), 3, "the Exploit Sites are launchable again")
	var h0 := st.heat
	SolaceTideRules.netrun_complete(st, _board, _cfg, &"t2_intel", 0, 0)
	assert_eq(st.held, [&"t2_intel"] as Array[StringName], "a re-take restores one")
	assert_eq(st.heat - h0, _cfg.rack_heat_by_tier[1] + _cfg.exploit_heat, "the Exploit Heat is paid again")
	assert_eq(SolaceTideRules.retake_sites(st, _board).size(), 2)


# ------------------------------------------------------------------------------------------------ H7: R-K, R-L (H7c), R-M
func test_rk_a_won_run_on_a_taken_site_brings_it_back_ok_and_keeps_its_infected_card() -> void:
	var st := _st({"t1_a": SolaceTideState.Cond.TAKEN, "t1_b": SolaceTideState.Cond.OK})
	SolaceTideRules.add_infected(st, [&"t1_a"])
	var inf := _wounds(st, "t1_a")
	var h0 := st.heat
	var s0 := st.schematics
	SolaceTideRules.netrun_complete(st, _board, _cfg, &"t1_a", 0, 0)
	assert_eq(st.owned[&"t1_a"], SolaceTideState.Cond.OK, "retaken: OK at once")
	assert_false(st.pending.has(&"t1_a"), "not waiting for an install")
	assert_eq(_wounds(st, "t1_a"), inf, "its INFECTED card stays (DOSE / CLEAN cure it)")
	assert_eq(st.heat - h0, _cfg.rack_heat_by_tier[0] + _cfg.solace_tide_retake_heat, "the run's Heat plus the retake's")
	assert_eq(st.schematics - s0, _cfg.rack_schematics_by_tier[0] - _cfg.solace_tide_retake_schematics)
	# priced above the bank: the Site waits as a cleared claim; the rule off: the old pending claim
	var c: CampaignConfigData = _cfg.duplicate()
	c.solace_tide_retake_schematics = 999
	var st2 := _st({"t1_a": SolaceTideState.Cond.TAKEN})
	SolaceTideRules.netrun_complete(st2, _board, c, &"t1_a", 0, 0)
	assert_eq(st2.owned[&"t1_a"], SolaceTideState.Cond.TAKEN)
	assert_true(st2.pending.has(&"t1_a"), "too few Schematics: cleared, not retaken")
	c.solace_tide_retake_schematics = 0
	c.solace_tide_retake_taken = false
	var st3 := _st({"t1_a": SolaceTideState.Cond.TAKEN})
	SolaceTideRules.netrun_complete(st3, _board, c, &"t1_a", 0, 0)
	assert_true(st3.pending.has(&"t1_a"), "R-K off: the H6 claim")


## GDD 7.2: a sentry of the beam's type blocks it once and shields its Site from the next beam (the beam goes on past it); then the
## Site is hit like any other.
func test_a_sentry_blocks_once_and_shields_its_site_from_the_next_beam() -> void:
	assert_eq(_cfg.solace_tide_sentry_shield_beams, 1, "shipped: one beam")
	var st := _st({"t1_a": SolaceTideState.Cond.OK})
	var ctx := _ctx(st, _draw([_line(["t1_a"], "ROUTE", "D")]))
	var sw := SolaceTideRules.launch(ctx, st, _place({"t1_a": "s0"}))
	sw.beam = "b1"
	SolaceTideRules.scan(ctx, sw, _line(["t1_a"], "STREET", "D"))
	assert_eq(sw.trace.back(), ["b1", "t1_a", "block"], "the D sentry blocks the first D beam")
	SolaceTideRules.scan(ctx, sw, _line(["t1_a"], "STREET", "N"))
	assert_eq(sw.owned[&"t1_a"], SolaceTideState.Cond.OK, "the next (N) beam finds the Site shielded")
	SolaceTideRules.scan(ctx, sw, _line(["t1_a"], "STREET", "D"))
	assert_eq(sw.owned[&"t1_a"], SolaceTideState.Cond.DOWN, "a sentry blocks once: the second D beam hits the Site")


## GDD 3.3: nothing falls when a raid closes. A Site a beam left DOWN stays DOWN (repair it at HQ), and falls when the next raid starts.
func test_nothing_falls_at_the_close_the_fall_rule_runs_at_the_next_start() -> void:
	var cands := [_line(["t1_a", "t1_b"], "STREET", "N"), _line(["t1_a", "t1_b"], "STREET", "N"), _line(["t1_a", "t1_b"], "STREET", "N")]
	var st := _st({"t1_a": SolaceTideState.Cond.OK, "t1_b": SolaceTideState.Cond.OK, "t1_c": SolaceTideState.Cond.OK})
	var ctx := _ctx(st, _draw([_line(["t3_c"], "STREET")], cands))
	var place := _place({"t1_a": "s0"})
	var res := SolaceTideRules.play(ctx, st, place, ["HOLD"], 0, 0)
	var ns: SolaceTideState = res["state"]
	assert_eq(ns.owned[&"t1_a"], SolaceTideState.Cond.DOWN, "guarded by an N-blind sentry: hit")
	assert_eq(ns.owned[&"t1_b"], SolaceTideState.Cond.DOWN, "unguarded and hit: DOWN, not TAKEN")
	assert_eq(_wounds(ns), 0, "no INFECTED card yet")
	assert_eq(res["tier"], SolaceTideRules.TIER_SITES_LOST, "two Sites newly DOWN")
	for row in SolaceTideRules.forecast(ctx, st, place, ["HOLD"]):
		var r2 := SolaceTideRules.play(ctx, st, place, ["HOLD"], row["a"], row["hunter"])
		assert_eq((row["result"]["state"] as SolaceTideState).to_dict(), (r2["state"] as SolaceTideState).to_dict(), "preview == result")
	SolaceTideRules.decay(ns, _cfg)
	assert_eq(ns.owned[&"t1_a"], SolaceTideState.Cond.TAKEN, "still DOWN at the next raid's start: it falls")
	assert_eq(ns.owned[&"t1_b"], SolaceTideState.Cond.TAKEN)
	assert_eq(_wounds(ns), 2, "one INFECTED card per fallen Site")
	assert_eq(ns.owned[&"t1_c"], SolaceTideState.Cond.OK)


func test_rm_the_sites_lost_tier() -> void:
	var before := _st({"t1_a": SolaceTideState.Cond.DOWN, "t1_b": SolaceTideState.Cond.OK})
	var after := before.duplicate_state()
	after.owned[&"t1_a"] = SolaceTideState.Cond.TAKEN
	assert_eq(SolaceTideRules.tier_of(before, after), "SITES LOST", "R-M: one Site newly TAKEN")
	assert_eq(SolaceTideRules.TIER_SITES_LOST, "SITES LOST")
	assert_eq(SolaceTideTally.TIERS_WORST_FIRST[3], "SITES LOST")


func test_decay_takes_down_sites_and_infects() -> void:
	var st := _st({"t1_a": SolaceTideState.Cond.DOWN, "t1_c": SolaceTideState.Cond.OK})
	SolaceTideRules.decay(st, _cfg)
	assert_eq(st.owned[&"t1_a"], SolaceTideState.Cond.TAKEN)
	assert_eq(st.owned[&"t1_c"], SolaceTideState.Cond.OK)
	assert_eq(_wounds(st, "t1_a"), 1)
	assert_eq(st.sites_lost, 1)


## GDD 7.4: SPREAD spends up to 2 DOSEs, each removing an INFECTED card, and adds no INFECTED of its own (two Sites lost add two cards only).
func test_spread_spends_doses_only_and_adds_nothing() -> void:
	var st := _st({"t1_a": SolaceTideState.Cond.DOWN, "t1_b": SolaceTideState.Cond.DOWN})
	SolaceTideRules.decay(st, _cfg)
	assert_eq(_wounds(st), 2, "two fallen Sites, no spread card")
	st = _st({"t1_a": SolaceTideState.Cond.DOWN, "t1_b": SolaceTideState.Cond.DOWN})
	SolaceTideRules.add_dose(st)
	SolaceTideRules.decay(st, _cfg)
	assert_eq(_wounds(st), 1, "a DOSE removes one INFECTED card")
	assert_eq(st.dose_spent, 1)
	st = _st({"t1_a": SolaceTideState.Cond.DOWN, "t1_b": SolaceTideState.Cond.DOWN})
	for _i in 3:
		SolaceTideRules.add_dose(st)
	SolaceTideRules.decay(st, _cfg)
	assert_eq(_wounds(st), 0)
	assert_eq(st.dose_spent, 2, "at most 2 DOSEs per SPREAD")
	assert_eq(st.dose_cards().size(), 1)
	st = _st()
	SolaceTideRules.add_dose(st)
	SolaceTideRules.decay(st, _cfg)
	assert_eq(st.dose_cards().size(), 1, "a DOSE is not spent with no INFECTED card to remove")


func test_city_lost_when_infected_outnumber_healthy_and_a_dose_counts_healthy() -> void:
	var st := _st()
	st.deck = [["s0", "D", "GUARD"], ["s1", "D", "GUARD"], ["x0", "-", "DOSE"]]
	for i in 3:
		st.deck.append(["w%03d" % i, "t1_a", "WOUND"])
	SolaceTideRules.check_loss(st)
	assert_eq(st.lost, "", "3 INFECTED against 3 healthy (the DOSE counts) is not lost")
	st.deck.append(["w003", "t1_a", "WOUND"])
	SolaceTideRules.check_loss(st)
	assert_eq(st.lost, "CITY_LOST")
	assert_eq(RaidOutcome.verdict_of_tide(st.lost), RaidOutcome.Verdict.CITY_LOST)
	st.lost = ""
	st.home = 0
	SolaceTideRules.check_loss(st)
	assert_eq(RaidOutcome.verdict_of_tide(st.lost), RaidOutcome.Verdict.BREACHED)


func test_clean_defense_pays_heat_and_schematics() -> void:
	# nothing owned on any line and the ghost on HOME: no damage at all
	var st := _st({"t1_j": SolaceTideState.Cond.OK})
	var res := SolaceTideRules.play(_ctx(st, _draw([_line(["t3_c"], "STREET"), _line(["t3_c"], "STREET"), _line(["t3_c"], "STREET")])),
		st, _place({}, &"HOME"), ["HOLD"], 0, 0)
	var ns: SolaceTideState = res["state"]
	assert_eq(ns.heat, _cfg.solace_tide_ghost_heat + _cfg.solace_tide_clean_heat)
	assert_eq(ns.schematics, st.schematics + _cfg.raid_schematics_by_tier[0])
	assert_eq(ns.ghost, st.ghost - 1)
	# GDD 7.3: a home hit and one Site newly DOWN is still a clean defense (no Site TAKEN, at most 1 newly DOWN)
	var st2 := _st({"t1_b": SolaceTideState.Cond.OK})
	var hit := SolaceTideRules.play(_ctx(st2, _draw([_line(["t3_b", "t2_breach", "t1_b"]), _line(["t3_c"], "STREET"), _line(["t3_c"], "STREET")])),
		st2, _place(), ["HOLD"], 0, 0)
	assert_true(hit["clean"])
	assert_lt((hit["state"] as SolaceTideState).home, st2.home, "HOME was hit")
	assert_eq((hit["state"] as SolaceTideState).schematics, st2.schematics + _cfg.raid_schematics_by_tier[0])
	assert_eq((hit["state"] as SolaceTideState).heat, maxi(0, _cfg.solace_tide_clean_heat), "-5 Heat, from 0 it stays 0")
	# two Sites newly DOWN pay nothing
	var st3 := _st({"t1_b": SolaceTideState.Cond.OK, "t1_c": SolaceTideState.Cond.OK})
	var two := SolaceTideRules.play(_ctx(st3, _draw([_line(["t3_b", "t2_breach", "t1_b"])],
		[_line(["t3_c", "t2_virus", "t1_c"], "ROUTE", "N"), _line(["t3_g"], "STREET"), _line(["t3_h"], "STREET")])),
		st3, _place({}, &"HOME"), ["HOLD"], 0, 0)
	assert_false(two["clean"], "two Sites newly DOWN")
	assert_eq((two["state"] as SolaceTideState).schematics, st3.schematics)


func test_the_cadence_counts_and_a_raid_resets_it() -> void:
	var st := _st()
	for i in _cfg.tide_raid_backstop_netruns - 1:
		assert_false(SolaceTideRules.note_netrun(st, _cfg, false))
	assert_true(SolaceTideRules.note_netrun(st, _cfg, false), "the 5th netrun with no raid fires the backstop")
	assert_eq(SolaceTideRules.raid_reason(st, _cfg, false), "BACKSTOP")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	st.owned[&"t1_a"] = SolaceTideState.Cond.OK
	st.heat_gained = 13
	assert_eq(SolaceTideRules.raid_reason(st, _cfg, false), "HEAT")
	assert_eq(SolaceTideRules.raid_reason(st, _cfg, true), "MAJOR", "a level crossed outranks the rest")
	SolaceTideRules.begin_raid(_board, st, _cfg, rng, 0)
	assert_eq(st.netruns_since_raid, 0)
	assert_eq(st.heat_gained, 0)


func test_a_netrun_death_and_the_dose_cadence() -> void:
	var st := _st()
	SolaceTideRules.netrun_death(st, _cfg, 2)
	assert_eq(st.heat, _cfg.death_heat_base + 2)
	assert_eq(st.deaths, 1)
	for n in range(1, 9):
		SolaceTideRules.end_netrun(st, _cfg, n)
	assert_eq(st.dose_cards().size(), 2, "a DOSE card every 4th netrun")


# ------------------------------------------------------------------------------------------------ H6 (R-I, R-J; 2026-10-26)
## A config copy with the R-J flag set (the loaded Resource is never changed).
func _cfg_with(_city_end: bool, known_target: bool) -> CampaignConfigData:
	var c: CampaignConfigData = _cfg.duplicate()
	c.solace_tide_known_target = known_target
	return c


## 8 healthy start cards and 7 INFECTED ones, with two owned DOWN Sites: the next DECAY puts INFECTED over healthy.
func _near_lost() -> SolaceTideState:
	var st := _st({"t1_a": SolaceTideState.Cond.DOWN, "t1_b": SolaceTideState.Cond.DOWN, "t1_c": SolaceTideState.Cond.OK})
	var ids: Array = []
	for i in 7:
		ids.append(&"t3_h")
	SolaceTideRules.add_infected(st, ids)
	return st


func test_loss_margin_counts_the_infected_cards_that_end_the_city() -> void:
	var st := _st()
	assert_eq(SolaceTideRules.loss_margin(st), 9, "8 healthy cards: the 9th INFECTED card ends the city")
	SolaceTideRules.add_infected(st, [&"t1_a", &"t1_b", &"t1_c", &"t1_d", &"t1_e", &"t1_f", &"t1_g"])
	assert_eq(SolaceTideRules.loss_margin(st), 2)
	SolaceTideRules.add_infected(st, [&"t1_h"])
	assert_eq(SolaceTideRules.loss_margin(st), 1, "8 against 8: one more = CITY LOST")
	SolaceTideRules.check_loss(st)
	assert_eq(st.lost, "", "a tie is not lost")
	SolaceTideRules.add_dose(st)
	assert_eq(SolaceTideRules.loss_margin(st), 2, "a DOSE counts as healthy")
	SolaceTideRules.add_infected(st, [&"t2_d", &"t2_e"])
	assert_eq(SolaceTideRules.loss_margin(st), 0, "INFECTED outnumber healthy: the margin is spent")
	SolaceTideRules.check_loss(st)
	assert_eq(st.lost, "CITY_LOST", "margin 0 is exactly the CITY LOST condition")
	SolaceTideRules.add_infected(st, [&"t2_f"])
	assert_eq(SolaceTideRules.loss_margin(st), 0, "never negative")


func test_decay_crossing_the_threshold_does_not_end_the_campaign() -> void:
	var st := _near_lost()
	SolaceTideRules.decay(st, _cfg)
	assert_gt(st.wound_count(), st.deck.size() - st.wound_count(), "DECAY put INFECTED over healthy")
	assert_eq(st.lost, "", "R-I: DECAY does not end the campaign")
	assert_eq(SolaceTideRules.loss_margin(st), 0)
	SolaceTideRules.end_netrun(st, _cfg, 1)
	assert_eq(st.lost, "", "R-I: nor does a netrun's close")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	assert_not_null(SolaceTideRules.begin_raid(_board, _near_lost(), _cfg, rng, 1), "the raid is drawn and played")


func test_city_lost_fires_when_the_raid_resolves() -> void:
	var st := _near_lost()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var ctx := SolaceTideRules.begin_raid(_board, st, _cfg, rng, 1)
	assert_eq(st.lost, "")
	var place: Dictionary = SolaceTideRules.placements(ctx, st)[0]
	var opts := SolaceTideRules.response_options(ctx, SolaceTideRules.launch(ctx, st, place))
	var n := 0
	for resp in opts:
		for row in SolaceTideRules.forecast(ctx, st, place, resp):
			var res := SolaceTideRules.play(ctx, st, place, resp, row["a"], row["hunter"])
			var ns: SolaceTideState = res["state"]
			assert_eq(ns.to_dict(), (row["result"]["state"] as SolaceTideState).to_dict(), "preview == result")
			assert_ne(ns.lost, "", "the close checks the loss")
			if ns.home > 0:
				assert_eq(ns.lost, "CITY_LOST", "CITY LOST after the response")
				assert_eq(RaidOutcome.verdict_of_tide(ns.lost), RaidOutcome.Verdict.CITY_LOST)
				n += 1
	assert_gt(n, 0)
	assert_eq(st.lost, "", "the raid's own state is untouched")


func _live_on(cells: Array, st: SolaceTideState) -> int:
	var n := 0
	for s in cells:
		if st.is_live(s):
			n += 1
	return n


func _best_live(paths: Array, st: SolaceTideState) -> int:
	var best := 0
	for p in paths:
		best = maxi(best, _live_on(p, st))
	return best


func test_known_beams_cross_an_owned_site_when_one_exists() -> void:
	var st := _st({"t1_a": SolaceTideState.Cond.OK, "t2_intel": SolaceTideState.Cond.DOWN, "t3_e": SolaceTideState.Cond.OK,
		"t1_d": SolaceTideState.Cond.TAKEN})
	var off := _cfg_with(true, false)
	var missed_off := 0
	var n := 0
	for seed_i in 60:
		st.raid_n = seed_i % 8
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_i
		var d := SolaceTideRules.draw_lines(_board, st, _cfg, rng)
		var cand_cells: Array = []
		for ln in d["cands"]:
			cand_cells.append(ln["cells"])
		var spool := _board.street_pool(cand_cells, st.owned)
		for ln in d["known"]:
			var pool: Array = _board.route_pool if ln["kind"] == "ROUTE" else spool
			var best := _best_live(pool, st)
			assert_eq(_live_on(ln["cells"], st), best, "R-J: a known beam takes a path through the most owned Sites")
			if best > 0:
				assert_gt(_live_on(ln["cells"], st), 0, "it crosses an owned Site")
			n += 1
		var r2 := RandomNumberGenerator.new()
		r2.seed = seed_i
		for ln in SolaceTideRules.draw_lines(_board, st, off, r2)["known"]:
			if _live_on(ln["cells"], st) == 0:
				missed_off += 1
	assert_eq(n, 60, "one known beam at Heat 0")
	assert_gt(missed_off, 0, "the H5 uniform draw (flag off) misses the owned Sites at times")


func test_known_beams_keep_the_old_draw_when_no_path_crosses_an_owned_site() -> void:
	var st := _st({"t1_d": SolaceTideState.Cond.TAKEN})
	for seed_i in 20:
		st.raid_n = seed_i % 8
		var a := RandomNumberGenerator.new()
		a.seed = seed_i
		var b := RandomNumberGenerator.new()
		b.seed = seed_i
		assert_eq(SolaceTideRules.draw_lines(_board, st, _cfg, a), SolaceTideRules.draw_lines(_board, st, _cfg_with(true, false), b),
			"no live owned Site: the same draw as before R-J")
