extends GutTest
## RD1 (2026-11-01): the raid decision-depth levers, each behind a config key that defaults to today's rules. The ghost taking a
## sentry slot (`solace_tide_ghost_takes_slot`) and a Site hit twice in one raid falling TAKEN (`solace_tide_site_hits_per_raid`).
## For each: the rule, preview == result over every placement and response of a seeded raid, and a seeded replay. The default-off
## proof is the raid tests and the RB1 flow test passing unchanged (and the RB1 sweep reproducing its numbers, RD1 report).

const GRAPH := "res://tests/fixtures/tide_v2_golden/graph.json"
const OK := SolaceTideState.Cond.OK
const DOWN := SolaceTideState.Cond.DOWN
const TAKEN := SolaceTideState.Cond.TAKEN

var _shipped: CampaignConfigData
var _board: SolaceTideBoard


func before_all() -> void:
	_shipped = load("res://content/config/campaign_config.tres")
	_board = SolaceTideBoard.from_dict(JSON.parse_string(FileAccess.open(GRAPH, FileAccess.READ).get_as_text()), _shipped.solace_tide_route_max_links)


## A copy of the shipped config with the levers set (the loaded Resource is never written).
func _cfg(ghost_slot: bool, hits: int) -> CampaignConfigData:
	var c := _shipped.duplicate() as CampaignConfigData
	c.solace_tide_ghost_takes_slot = ghost_slot
	c.solace_tide_site_hits_per_raid = hits
	return c


func _st(cfg: CampaignConfigData, owned: Dictionary, heat: int = 0) -> SolaceTideState:
	var s := SolaceTideState.start(cfg, 50)
	s.heat = heat
	for k in owned.keys():
		s.owned[StringName(k)] = owned[k]
	return s


func _line(cells: Array, kind: String, t: String) -> Dictionary:
	var c: Array = []
	for x in cells:
		c.append(StringName(x))
	return {"kind": kind, "cells": c, "type": t, "home": kind == "ROUTE"}


func _rng(seed_n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	return r


# ------------------------------------------------------------------------------------------------ the ghost takes a sentry slot
func test_the_ghost_takes_a_sentry_slot_only_with_the_lever_on() -> void:
	for on in [false, true]:
		var cfg := _cfg(on, 1)
		var st := _st(cfg, {"t1_a": OK, "t1_b": OK, "t2_intel": OK})
		var ctx := SolaceTideRules.begin_raid(_board, st, cfg, _rng(7), 0)
		var most_with_ghost := 0
		var most_without := 0
		for p in SolaceTideRules.placements(ctx, st):
			var n := (p["sentries"] as Dictionary).size()
			if p["ghost"] != &"":
				most_with_ghost = maxi(most_with_ghost, n)
			else:
				most_without = maxi(most_without, n)
		assert_eq(most_without, cfg.solace_tide_max_placed, "lever %s: no ghost, every slot" % on)
		assert_eq(most_with_ghost, cfg.solace_tide_max_placed - (1 if on else 0), "lever %s: the ghost uses a slot only when on" % on)
		assert_eq(SolaceTideRules.sentry_slots(cfg, true), most_with_ghost)
		assert_eq(SolaceTideRules.sentry_slots(cfg, false), most_without)


func test_with_the_ghost_slot_lever_off_the_placements_are_todays() -> void:
	var st := _st(_shipped, {"t1_a": OK, "t1_b": OK})
	var a := SolaceTideRules.placements(SolaceTideRules.begin_raid(_board, st, _shipped, _rng(3), 0), st)
	var cfg := _cfg(false, 1)
	var st2 := _st(cfg, {"t1_a": OK, "t1_b": OK})
	var b := SolaceTideRules.placements(SolaceTideRules.begin_raid(_board, st2, cfg, _rng(3), 0), st2)
	assert_eq(str(b), str(a), "the same placements, in the same order")


# ------------------------------------------------------------------------------------------------ a second hit takes the Site
func _two_beam_raid(cfg: CampaignConfigData, st: SolaceTideState) -> SolaceTideRules.Ctx:
	# the known D ROUTE and every candidate cross t1_b; the hunter is elsewhere
	var known := [_line(["t3_b", "t2_breach", "t1_b"], "ROUTE", "D")]
	var cands := [_line(["t3_b", "t2_breach", "t1_b"], "ROUTE", "N"), _line(["t3_f", "t2_f", "t1_f"], "ROUTE", "E"),
		_line(["t3_g", "t2_g", "t1_g"], "ROUTE", "D")]
	var hunter := _line(["t3_h"], "STREET", "N")
	var draw := {"known": known, "cands": cands, "real_a": 0, "hunter_type": "N", "hunters": [hunter, hunter], "hunter_real": 0, "n_paths": 29}
	return SolaceTideRules.make_ctx(_board, st, cfg, draw, ["s0", "s2", "s4", "s5", "s7"], 0)


func test_a_site_hit_by_two_unblocked_beams_falls_taken_only_with_two_hits_per_raid() -> void:
	var place := {"sentries": {}, "ghost": SolaceTideRules.HOME_WORD}
	var one := _cfg(false, 1)
	var st1 := _st(one, {"t1_b": OK})
	var r1 := SolaceTideRules.play(_two_beam_raid(one, st1), st1, place, ["HOLD"], 0, 0)
	assert_eq((r1["state"] as SolaceTideState).owned[&"t1_b"], DOWN, "today: a Site is hit once per raid")
	assert_eq((r1["state"] as SolaceTideState).wound_count(), 0)
	var two := _cfg(false, 2)
	var st2 := _st(two, {"t1_b": OK})
	var r2 := SolaceTideRules.play(_two_beam_raid(two, st2), st2, place, ["HOLD"], 0, 0)
	assert_eq((r2["state"] as SolaceTideState).owned[&"t1_b"], TAKEN, "the second beam takes the DOWN Site")
	assert_eq((r2["state"] as SolaceTideState).wound_count(), 1, "one INFECTED card for the Site taken")
	assert_eq(r2["tier"], SolaceTideRules.TIER_SITES_LOST)
	assert_false(r2["clean"], "a Site TAKEN is no clean defense")
	# a D sentry blocks the known D beam and shields t1_b from the next beam (sealed A): the Site stays OK
	var guarded := {"sentries": {&"t1_b": "s0"}, "ghost": SolaceTideRules.HOME_WORD}
	var r3 := SolaceTideRules.play(_two_beam_raid(two, st2), st2, guarded, ["HOLD"], 0, 0)
	assert_eq((r3["state"] as SolaceTideState).owned[&"t1_b"], OK, "a sentry still saves the Site")


# ------------------------------------------------------------------------------------------------ preview == result, replay
## Every placement x every response of a seeded raid: each forecast row equals `play` for its outcome.
func _check_preview(cfg: CampaignConfigData, seed_n: int) -> int:
	var st := _st(cfg, {"t1_a": OK, "t1_b": OK, "t2_intel": OK}, 50)
	var ctx := SolaceTideRules.begin_raid(_board, st, cfg, _rng(seed_n), 0)
	var checked := 0
	for p in SolaceTideRules.placements(ctx, st):
		for r in SolaceTideRules.response_options(ctx, SolaceTideRules.launch(ctx, st, p)):
			for row in SolaceTideRules.forecast(ctx, st, p, r):
				if int(row["b_slot"]) != 0:
					continue
				var res := SolaceTideRules.play(ctx, st, p, r, int(row["a"]), int(row["hunter"]))
				assert_eq((row["result"]["state"] as SolaceTideState).to_dict(), (res["state"] as SolaceTideState).to_dict(), "preview == result")
				assert_eq(row["tier"], res["tier"])
				checked += 1
	return checked


func test_preview_equals_result_with_each_lever_on() -> void:
	for c in [_cfg(true, 1), _cfg(false, 2), _cfg(true, 2)]:
		assert_gt(_check_preview(c, 11), 50, "rows checked")


func _replay(cfg: CampaignConfigData) -> String:
	var st := _st(cfg, {"t1_a": OK, "t1_b": OK, "t2_intel": OK, "t3_a": OK}, 30)
	st.schematics = 100
	var rng := _rng(2026)
	var out := PackedStringArray()
	for idx in 4:
		var ctx := SolaceTideRules.begin_raid(_board, st, cfg, rng, idx)
		var places := SolaceTideRules.placements(ctx, st)
		var place: Dictionary = places[(idx * 5 + 2) % places.size()]
		var opts := SolaceTideRules.response_options(ctx, SolaceTideRules.launch(ctx, st, place))
		var resp: Array = opts[(idx * 3) % opts.size()]
		var res := SolaceTideRules.play(ctx, st, place, resp, ctx.draw["real_a"], ctx.draw["hunter_real"])
		st = res["state"]
		SolaceTideRules.finish_raid(st)
		out.append("%s|%s" % [res["tier"], str(res["trace"])])
		if st.lost != "":
			break
	out.append(JSON.stringify(st.to_dict()))
	return "\n".join(out)


func test_a_seeded_replay_with_the_levers_on_is_the_same() -> void:
	var cfg := _cfg(true, 2)
	var a := _replay(cfg)
	assert_eq(_replay(cfg), a, "same seed, same inputs, same raids")
	assert_ne(_replay(_cfg(false, 1)), a, "the levers change the raids (the replay is not vacuous)")
