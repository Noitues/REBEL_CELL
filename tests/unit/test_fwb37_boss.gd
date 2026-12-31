extends GutTest
## FWB37 (engine v26): the HQ boss AUTOCLAVE and the bench assists. Core: the boss start (4 yours / 8 corp, held sites switch abilities off), the
## barriers and the cleanse, the quarantine (sealed wedges are frozen and untargeted), the phases, the four assists, preview == result, a seeded
## replay, the digest round trip. Seam: the HQ boss node plays AUTOCLAVE with `held` from the claimed tier 3 sites (site -> ability map equal to the
## export's), the bench's classes come from the crew, an assist goes through the campaign moves, a save made mid-boss replays equal, Takeover is
## unchanged. The golden fights (test_fwb1_golden) replay the six `_boss_h` files and every assist step.

const SEED := 2
const MAX_MOVES := 6000
const ABILITY_OF: Dictionary = {"AC_BARRIER2": "SECOND", "AC_LONGSEAL": "LONG", "AC_REGROW": "REGROW", "AC_FASTMEND": "MEND", "AC_DEFUSE": "DEFUSE"}
const BENCH: Array[String] = ["GUNNER", "SAPPER", "HACKER", "FIXER"]

var _c: FwContent = null
var _dev: bool = false


func before_all() -> void:
	_c = FwContent.shared()


func before_each() -> void:
	_dev = BCampaignSession.dev_allowed


func after_each() -> void:
	BCampaignSession.dev_allowed = _dev


func _deck() -> PackedStringArray:
	return FwStreetAdapter.deck_for("virus", FwSeamConfigData.shipped())


func _boss(seed_value: int = 1, held: Array = [], bench: Array = []) -> FwState:
	return FwFight.new_fight(_c, "autoclave", seed_value, "virus", _deck(), "block", -1, {"held": held, "bench": bench})


## The first slot owned by `o`.
func _slot(s: FwState, o: String, from: int = 0) -> int:
	for i in range(from, s.wedges.size()):
		if s.wedges[i].o == o:
			return i
	return -1


# ---- the start ------------------------------------------------------------------------------------------------------------------

func test_the_boss_starts_four_yours_eight_corp_with_its_first_outline() -> void:
	var s: FwState = _boss()
	assert_eq(s.owned("P"), 4)
	assert_eq(s.owned("C"), 8)
	assert_eq(s.bz["ph"], 1)
	assert_eq((s.bz["out"] as Array).size(), 2, "phase 1 outlines two")
	assert_true((s.bz["off"] as Dictionary).is_empty(), "no site held: every ability on")
	assert_true(s.as_left.is_empty(), "no bench: no assists")
	for w in s.wedges:
		if w.o == "C":
			assert_eq(w.hp, 9)
		assert_eq(w.sl, 0, "nothing is sealed before the first turn ends")


func test_held_sites_and_ability_ids_switch_abilities_off_and_unknown_ids_are_ignored() -> void:
	var s: FwState = _boss(1, ["A3", "B3", "DEFUSE", "ZZ9"])
	var off: Array = (s.bz["off"] as Dictionary).keys()
	IdSort.sort_ids(off)
	assert_eq(off, ["DEFUSE", "LONG", "SECOND"])


func test_a_plain_fight_has_no_boss_state_and_the_guided_fight_no_bench() -> void:
	var s: FwState = FwFight.new_fight(_c, "intake", 1, "virus", _deck(), "block", -1, {"held": ["A3"], "bench": ["GUNNER"]})
	assert_true(s.bz.is_empty(), "a street enemy is no boss")
	assert_eq(s.as_left, {"GUNNER": 1}, "bench assists work in every fight")
	var g: FwState = FwFight.new_fight(_c, "training", 1, "virus", PackedStringArray(), "block", -1, {"bench": ["GUNNER"]})
	assert_true(g.as_left.is_empty(), "the guided fight ignores the bench")
	assert_eq(FwFight.bz_text(g), "")


func test_the_site_to_ability_map_equals_the_exports_and_the_map_stickers_read_it() -> void:
	var b: Dictionary = _c.boss.bosses["autoclave"]
	var K: TakeoverContent = TakeoverContent.shared()
	var pairs: Array[Dictionary] = BBossTape.pairs(K)
	assert_eq(pairs.size(), (b["sites"] as Dictionary).size())
	for p in pairs:
		var aid: String = String(ABILITY_OF[String(p["id"])])
		assert_eq(String((b["sites"] as Dictionary)[String(p["site"])]), aid, "site %s switches off %s in both" % [p["site"], aid])
		assert_eq(String(p["name"]), String((b["names"] as Dictionary)[aid]), "the sticker's words are the export's name of %s" % aid)


# ---- barriers, cleanse, phases -------------------------------------------------------------------------------------------------

func test_barriers_by_phase_and_held_second_barrier() -> void:
	var s: FwState = _boss()
	assert_eq(FwBoss.bars(s, _c), [3, 9], "SECOND BARRIER on: both from the start")
	var h: FwState = _boss(1, ["A3"])
	assert_eq(FwBoss.bars(h, _c), [3], "held A3: only the first")
	h.bz["ph"] = 3
	h.bz["p3"] = 4
	h.turn = 5
	assert_eq(FwBoss.bars(h, _c), [3, 9], "phase 3: the second arrives")
	h.turn = 7
	assert_eq(FwBoss.bars(h, _c), [3, 9, 0], "three turns into phase 3 the third arrives")


func test_a_wedge_crossing_a_barrier_is_cleansed_and_a_corp_wedge_regrows() -> void:
	var s: FwState = _boss()
	var i: int = posmod(3 - 1 - s.rot, 12)   # position 2: one step clockwise it crosses the barrier at 3
	while s.wedges[i].o != "C":
		s.rot += 1
		i = posmod(3 - 1 - s.rot, 12)
	var w: FwWedge = s.wedges[i]
	w.st["VIRUS"] = 3
	w.blk = 2
	w.kb = 2
	w.b = PackedStringArray(["AMP", "BOMB", "DELAY"])
	w.hp = 2
	FwBoss.cleanse(s, _c, 1)
	assert_eq(w.st["VIRUS"], 0)
	assert_eq([w.blk, w.kb], [0, 0])
	assert_eq(Array(w.b), ["AMP"], "DEFUSING BARRIER takes BOMB and DELAY, other buffs stay")
	assert_eq(w.hp, 2 + 4, "REGROWTH: half its max (9 / 2 = 4)")
	# the same with the abilities switched off (sites C3 and E3 held)
	var o: FwState = _boss(1, ["C3", "E3"])
	o.rot = s.rot
	var ow: FwWedge = o.wedges[i]
	ow.hp = 2
	ow.b = PackedStringArray(["BOMB"])
	FwBoss.cleanse(o, _c, 1)
	assert_eq(ow.hp, 2)
	assert_eq(Array(ow.b), ["BOMB"])


func test_a_nudge_cleanses_before_the_wheel_moves() -> void:
	var s: FwState = _boss(1, ["A3"])
	var i: int = _slot(s, "P")
	# put wedge i one step before the barrier at 3 and mark it
	s.rot = posmod(2 - i, 12)
	s.wedges[i].st["JAM"] = 2
	s.wedges[i].blk = 3
	assert_eq(FwBoss.crossing(s, _c, 1), [i])
	assert_eq(FwBoss.crossing(s, _c, -1).has(i), false, "the other way it does not cross")
	FwBoss.cleanse(s, _c, 1)
	assert_eq([s.wedges[i].st["JAM"], s.wedges[i].blk], [0, 0])


func test_the_phase_follows_the_corp_wedges_left_and_never_goes_back() -> void:
	var s: FwState = _boss()
	var n: int = 0
	for w in s.wedges:
		if w.o == "C" and n < 2:
			w.o = "P"
			n += 1
	FwBoss.boss_turn(s, _c)   # 6 corp wedges left
	assert_eq(s.bz["ph"], 2)
	n = 0
	for w in s.wedges:
		if w.o == "C" and n < 3:
			w.o = "P"
			n += 1
	s.turn = 5
	FwBoss.boss_turn(s, _c)   # 3 left
	assert_eq(s.bz["ph"], 3)
	assert_eq(s.bz["p3"], 5, "phase 3 began this turn")
	for w in s.wedges:
		if w.o == "P":
			w.o = "C"   # the corp takes them back: the phase stays
	FwBoss.boss_turn(s, _c)
	assert_eq(s.bz["ph"], 3)


func test_the_quarantine_seals_the_outlined_wedges_counts_down_and_spares_your_last_wedge() -> void:
	var s: FwState = _boss()
	var first: Array = (s.bz["out"] as Array).duplicate()
	FwBoss.boss_turn(s, _c)
	for i in first:
		assert_eq(s.wedges[int(i)].sl, 2, "phase 1 seals for 1 turn + 1 (LONG SEALS on)")
	FwBoss.boss_turn(s, _c)
	for i in first:
		assert_eq(s.wedges[int(i)].sl, 1, "a seal counts down")
	# never your last unsealed wedge
	var t: FwState = _boss()
	var ps: Array[int] = []
	for i in range(12):
		if t.wedges[i].o == "P":
			ps.append(i)
	for k in range(3):
		t.wedges[ps[k]].sl = 5
	t.bz["out"] = [ps[3]]
	FwBoss.boss_turn(t, _c)
	assert_eq(t.wedges[ps[3]].sl, 0, "the last unsealed wedge of yours is never sealed")
	for _k in range(12):
		for i in FwBoss.outline(t, _c):
			assert_ne(i, ps[3], "and never outlined")


func test_a_sealed_wedge_is_untargeted_and_frozen_through_send_it() -> void:
	var s: FwState = _boss(3)
	FwResolver.end_turn(s, _c)   # the first seals land
	var sealed: int = -1
	for i in range(12):
		if s.wedges[i].sl > 0 and s.wedges[i].o == "C":
			sealed = i
	assert_gt(sealed, -1, "a corp wedge is sealed")
	var w: FwWedge = s.wedges[sealed]
	assert_false(FwBoss.can_assist(s, _c, "GUNNER", sealed))
	assert_eq(FwBoss.refusal(s, _c, "GUNNER", sealed), "used", "no bench: nothing left to use")
	assert_false(FwResolver.reach_of(s, _c, _slot(s, "P"), 12, false, true).has(sealed), "an action does not reach it")
	for h in range(s.hand.size()):
		assert_false(FwPlay.can_play(s, _c, h, sealed), "no card goes on it")
	var before: String = JSON.stringify([w.o, w.hp, w.blk, w.kb, w.st, Array(w.b), w.fl])
	var sl0: int = w.sl
	FwResolver.end_turn(s, _c)
	var after: FwWedge = s.wedges[sealed]
	assert_eq(JSON.stringify([after.o, after.hp, after.blk, after.kb, after.st, Array(after.b), after.fl]), before, "nothing changed on it")
	assert_eq(after.sl, sl0 - 1)


# ---- assists -------------------------------------------------------------------------------------------------------------------

func test_gunner_hits_block_first_with_exposed_and_may_break() -> void:
	var s: FwState = _boss(1, [], BENCH)
	var c: int = _slot(s, "C")
	while s.wedges[c].sl > 0:
		c = _slot(s, "C", c + 1)
	s.wedges[c].blk = 1
	var hp: int = s.wedges[c].hp
	assert_true(FwBoss.assist(s, _c, "GUNNER", c))
	assert_eq([s.wedges[c].blk, s.wedges[c].hp], [0, hp - 3], "4 damage, 1 to block first")
	assert_eq(s.as_left["GUNNER"], 0)
	assert_false(FwBoss.assist(s, _c, "GUNNER", c), "once per fight")
	assert_eq(FwBoss.refusal(s, _c, "GUNNER", c), "used")
	var d: int = _slot(s, "C", c + 1)
	while s.wedges[d].sl > 0:
		d = _slot(s, "C", d + 1)
	s.wedges[d].hp = 5
	s.wedges[d].st["EXPOSED"] = 2
	s.as_left["GUNNER"] = 1
	assert_true(FwBoss.assist(s, _c, "GUNNER", d))
	assert_eq(s.wedges[d].o, "P", "5 health, 4 + 1 EXPOSED: the wedge breaks and is yours")


func test_fixer_hacker_and_sapper_rules_and_refusals() -> void:
	var s: FwState = _boss(1, [], BENCH)
	var p: int = _slot(s, "P")
	var c: int = _slot(s, "C")
	while s.wedges[c].sl > 0:
		c = _slot(s, "C", c + 1)
	assert_false(FwBoss.can_assist(s, _c, "FIXER", c), "FIXER needs a wedge of yours")
	assert_eq(FwBoss.refusal(s, _c, "FIXER", c), "side_yours")
	assert_eq(FwBoss.refusal(s, _c, "GUNNER", p), "side_corp")
	assert_true(FwBoss.assist(s, _c, "FIXER", p))
	assert_eq([s.wedges[p].blk, s.wedges[p].kb], [4, 4])
	s.wedges[c].res["JAM"] = true
	assert_false(FwBoss.can_assist(s, _c, "HACKER", c), "a JAM-immune wedge")
	assert_eq(FwBoss.refusal(s, _c, "HACKER", c), "immune")
	s.wedges[c].res = {}
	var jam: int = int(s.wedges[c].st["JAM"])
	assert_true(FwBoss.assist(s, _c, "HACKER", c))
	assert_eq(int(s.wedges[c].st["JAM"]), mini(_c.cfg.st_max, jam + 2))
	assert_true(FwBoss.assist(s, _c, "SAPPER", c))
	assert_eq(s.wedges[c].ch, 6)
	assert_eq(FwBoss.refusal(s, _c, "SAPPER", c), "used")
	assert_eq(FwBoss.assists(s, _c).filter(func(a: Dictionary) -> bool: return a["a"] != "GUNNER").size(), 0, "FIXER, HACKER and SAPPER are used")
	assert_eq(FwFight.digest(s)[25], "FIXER:0,GUNNER:1,HACKER:0,SAPPER:0")


func test_the_sapper_charge_goes_off_at_the_end_of_send_it_and_preview_equals_result() -> void:
	var s: FwState = _boss(5, [], ["SAPPER"])
	var c: int = -1
	for i in range(12):
		if s.wedges[i].o == "C" and s.wedges[i].sl == 0 and not (s.bz["out"] as Array).has(i):
			c = i
			break
	s.wedges[c].blk = 5
	var hp: int = s.wedges[c].hp
	assert_true(FwBoss.assist(s, _c, "SAPPER", c))
	var f: Dictionary = FwResolver.forecast(s, _c)
	var r: Dictionary = FwResolver.end_turn(s, _c)
	assert_eq(JSON.stringify(f["board"]), JSON.stringify(r["board"]), "preview == result")
	assert_eq(JSON.stringify(f["events"]), JSON.stringify(r["events"]))
	var perk: Array = r["events"].filter(func(e: Array) -> bool: return e[0] == "perk")
	assert_eq(perk.size(), 1, "one perk event for the charge")
	assert_eq(s.wedges[c].ch, 0, "the charge is gone")
	assert_lt(s.wedges[c].hp, hp, "block did not stop it")


func test_a_charge_dies_with_a_taken_wedge() -> void:
	var s: FwState = _boss(1, [], ["SAPPER"])
	var c: int = _slot(s, "C")
	while s.wedges[c].sl > 0:
		c = _slot(s, "C", c + 1)
	FwBoss.assist(s, _c, "SAPPER", c)
	s.wedges[c].hp = 0
	FwResolver.take(s, _c, c)
	assert_eq(s.wedges[c].ch, 0)
	assert_eq(s.wedges[c].o, "P")


# ---- replay, copy, digest ------------------------------------------------------------------------------------------------------

## Plays `n` turns of a fight with a fixed policy (first legal move each time, an assist now and then, SEND IT); the digests of every step.
func _run(seed_value: int, held: Array, turns: int) -> Array:
	var s: FwState = _boss(seed_value, held, BENCH)
	var out: Array = [FwFight.digest(s)]
	var t: int = 0
	while s.outcome == "" and t < turns:
		var as_list: Array = FwBoss.assists(s, _c)
		if t % 2 == 0 and not as_list.is_empty():
			FwBoss.assist(s, _c, String(as_list[0]["a"]), int(as_list[0]["i"]))
			out.append(FwFight.digest(s))
		var mv: Array = FwPlay.moves(s, _c)
		if not mv.is_empty() and t % 3 != 2:
			FwPlay.play(s, _c, int(mv[0]["h"]), int(mv[0]["i"]))
		else:
			FwResolver.end_turn(s, _c)
			t += 1
		out.append(FwFight.digest(s))
	return out


func test_a_seeded_boss_fight_replays_the_same_and_another_seed_differs() -> void:
	var a: Array = _run(4, ["A3"], 14)
	var b: Array = _run(4, ["A3"], 14)
	assert_eq(JSON.stringify(a), JSON.stringify(b))
	assert_ne(JSON.stringify(a), JSON.stringify(_run(5, ["A3"], 14)))


func test_the_copy_and_the_digest_round_trip_carry_the_boss_and_the_assists() -> void:
	var s: FwState = _boss(6, ["B3"], BENCH)
	FwBoss.assist(s, _c, "FIXER", _slot(s, "P"))
	FwResolver.end_turn(s, _c)
	FwResolver.end_turn(s, _c)
	var cp: FwState = s.copy()
	assert_eq(FwFight.digest(cp), FwFight.digest(s))
	cp.bz["cur"] = 99
	assert_ne(s.bz["cur"], 99, "the copy's boss state is its own")
	var d: Array = FwFight.digest(s)
	var back: FwState = FwFight.from_digest(_c, d, "autoclave", "virus", 6, "block", -1)
	assert_eq(JSON.stringify(FwFight.digest(back)), JSON.stringify(d))
	var plan: Array = FwBoss.boss_plan(s, _c, 3)
	assert_eq(plan.size(), 3)
	assert_eq(plan[0], s.bz["out"])
	assert_eq(JSON.stringify(FwFight.digest(s)), JSON.stringify(d), "a plan changes nothing")


# ---- the campaign seam ----------------------------------------------------------------------------------------------------------

## The pilot's session at the HQ fight; `hire` = the first recruit the netrun-complete page offers, so the crew has a bench.
func _boss_session(hire: bool = false) -> BCampaignSession:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(int(BJumpDriver.SEEDS[BJumpDriver.CAMPAIGN_BOSS]))
	var hired: bool = not hire
	for n in range(MAX_MOVES):
		if d.is_state(BJumpDriver.CAMPAIGN_BOSS):
			return d.gs
		if not hired and d.gs.c.screen == BCampaignState.SCREEN_NRWARD:
			for i in range(d.gs.c.nr.size()):
				var e: Dictionary = d.gs.c.nr[i]
				if String(e["kind"]) == "op" and d.gs.c.credits >= int(e["price"]):
					hired = true
					assert_true(bool(d.gs.move("nr:take:%d" % i)["ok"]), "the netrun-complete page's recruit")
					break
			if hired:
				continue
		var m: String = d.next_move(BJumpDriver.CAMPAIGN_BOSS)
		if m == "" or not bool(d.gs.move(m)["ok"]):
			break
	assert_true(false, "the pilot reaches the HQ fight: %s" % d.failure)
	return null


func test_the_hq_boss_reached_from_a_campaign_plays_autoclave_with_held_from_the_map() -> void:
	var gs: BCampaignSession = _boss_session(true)
	if gs == null:
		return
	assert_not_null(gs.ss.fw, "the HQ fight is four-wedge")
	var fw: FwStreetAdapter = gs.ss.fw
	assert_eq(fw.enemy_id, "autoclave")
	assert_false(fw.state.bz.is_empty())
	var held: Array = TakeoverBoss1.held_ids(gs.c.sites, gs.K, BCampaignSession.TIERS)
	assert_eq(Array(fw.held_sites), held, "the held tier 3 sites of the map")
	var want: Array = []
	for site in held:
		want.append(String((_c.boss.bosses["autoclave"]["sites"] as Dictionary)[String(site)]))
	IdSort.sort_ids(want)
	var off: Array = (fw.state.bz["off"] as Dictionary).keys()
	IdSort.sort_ids(off)
	assert_eq(off, want, "each held site switches its ability off")
	var bench: Array = []
	for o in gs.c.crew:
		if o.id != gs.ss.runner().id:
			bench.append(o.cls)
	assert_eq(bench.size(), 1, "the hired operative is on the bench, the runner is not")
	assert_eq(Array(fw.bench), bench, "one assist per benched operative: its class")
	assert_eq(fw.state.as_left, {String(bench[0]): 1})


func test_an_assist_goes_through_the_campaign_moves_in_the_boss_and_a_save_replays_equal() -> void:
	var gs: BCampaignSession = _boss_session(true)
	if gs == null:
		return
	var fw: FwStreetAdapter = gs.ss.fw
	var as_list: Array = FwBoss.assists(fw.state, fw.content)
	if as_list.is_empty():
		pending("this crew has no bench")
		return
	var a: Dictionary = as_list[0]
	var m: String = FwStreetAdapter.assist_move(String(a["a"]), int(a["i"]))
	var before: int = int(fw.state.as_left[String(a["a"])])
	assert_true(bool(gs.move(m)["ok"]), m)
	assert_eq(int(fw.state.as_left[String(a["a"])]), before - 1)
	assert_false(bool(gs.move(m)["ok"]), "once per fight: the same assist again is refused")
	assert_true(bool(gs.move(FwStreetAdapter.MOVE_SEND)["ok"]))
	var d: Dictionary = BCampaignSave.save(gs)
	var g2: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(d)))
	assert_true(g2 is BCampaignSession, str(g2))
	if not g2 is BCampaignSession:
		return
	var gl: BCampaignSession = g2
	assert_eq(gl.ss.fw.enemy_id, "autoclave")
	assert_eq(JSON.stringify(FwFight.digest(gl.ss.fw.state)), JSON.stringify(FwFight.digest(fw.state)), "Continue resumes inside the boss, on the same board")
	assert_true(bool(gs.move(FwStreetAdapter.MOVE_SEND)["ok"]))
	assert_true(bool(gl.move(FwStreetAdapter.MOVE_SEND)["ok"]))
	assert_eq(JSON.stringify(FwFight.digest(gl.ss.fw.state)), JSON.stringify(FwFight.digest(gs.ss.fw.state)))


func test_a_street_fight_brings_the_bench_and_takes_an_assist() -> void:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(SEED)
	d.gs.guided_first = false
	var found: bool = false
	for n in range(MAX_MOVES):
		if d.gs.c.screen == BCampaignState.SCREEN_FIGHT and d.gs.ss != null and d.gs.ss.fw != null:
			found = true
			break
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "":
			break
		if not bool(d.gs.move(m)["ok"]):
			break
	if not found:
		# walk the street to its first fight
		for n in range(MAX_MOVES):
			if d.gs.c.screen == BCampaignState.SCREEN_FIGHT:
				found = d.gs.ss.fw != null
				break
			var m2: String = d.next_move(BJumpDriver.NETRUN_BOSS)
			if m2 == "" or not bool(d.gs.move(m2)["ok"]):
				break
	assert_true(found, "a street fight on four-wedge was reached: %s" % d.failure)
	if not found:
		return
	var fw: FwStreetAdapter = d.gs.ss.fw
	assert_ne(fw.enemy_id, "autoclave", "a street fight is no boss")
	assert_true(fw.state.bz.is_empty())
	assert_eq(fw.held_sites.size(), 0)
	var as_list: Array = FwBoss.assists(fw.state, fw.content)
	if as_list.is_empty():
		assert_eq(fw.bench.size(), 0, "no bench, no assist")
		return
	var a: Dictionary = as_list[0]
	assert_true(bool(d.gs.move(FwStreetAdapter.assist_move(String(a["a"]), int(a["i"])))["ok"]))


func test_takeover_keeps_its_own_boss() -> void:
	assert_false(FwStreetAdapter.wants(FwSeamConfigData.FIGHT_TAKEOVER, StreetNodeState.T_BOSS), "Takeover: no four-wedge boss")
	assert_true(FwStreetAdapter.wants(FwSeamConfigData.FIGHT_FOUR_WEDGE, StreetNodeState.T_BOSS))


# ---- the fight screen (view glue: one flow check) ------------------------------------------------------------------------------

func test_the_screens_words_are_the_exports_words() -> void:
	var b: Dictionary = _c.boss.bosses["autoclave"]
	var want: Array = []
	for id in FwBossModel.ABILITIES:
		want.append(String((b["names"] as Dictionary)[id]))
		want.append(String((b["lines"] as Dictionary)[id]))
	for cls in FwBossModel.CLASSES:
		want.append(String((_c.boss.assists[cls] as Dictionary)["line"]))
	assert_eq(Array(FwBossModel.data_words()), want, "names, lines and assist lines are the data's English")
	assert_eq((b["abilities"] as PackedStringArray).size(), FwBossModel.ABILITIES.size())
	for cls in FwBossModel.CLASSES:
		assert_true(_c.boss.assists.has(cls))
	var csv := FileAccess.get_file_as_string("res://assets/text/strings.csv")
	for w in FwBossModel.data_words():
		assert_true(csv.contains(w), "strings.csv has '%s'" % w)


func _screen(bound: bool, held: Array, bench: Array, enemy: String = "autoclave") -> FwFightScreen:
	var scr := (load("res://scenes/fw/fw_fight.tscn") as PackedScene).instantiate() as FwFightScreen
	scr.bound = bound
	add_child_autofree(scr)
	await get_tree().process_frame
	scr.start(FwFightController.start(enemy, 1, "virus", "block", PackedStringArray(), null, {"held": held, "bench": bench}))
	return scr


func test_the_boss_screen_shows_the_panel_the_assist_buttons_and_takes_an_assist() -> void:
	var scr: FwFightScreen = await _screen(false, ["A3"], BENCH)
	var v: FwFightView = scr.view
	assert_true(v.boss_panel.visible)
	assert_true(v.assist_panel.visible)
	assert_eq(v.assist_buttons.keys().size(), 4)
	assert_eq(v.boss_abil_box.get_child_count(), 5)
	var second: Control = v.boss_abil_box.get_node("Abil_SECOND")
	assert_eq(second.get_meta("site"), "A3", "a held site shows its ability OFF (FWB46: a black bar on the document, the site on the row)")
	assert_false(bool(second.get_meta("on")))
	assert_eq(second.tooltip_text, "the 9 o'clock barrier is up from the start")
	assert_eq(v.overlay.bars, [3] as Array[int], "A3 held: one barrier on the wheel")
	assert_eq(v.overlay.outlined.size(), 2)
	# pick GUNNER, then a corp wedge
	(v.assist_buttons["GUNNER"] as Button).pressed.emit()
	assert_eq(scr.picked_assist, "GUNNER")
	assert_gt(v.overlay.legal_pos.size(), 0, "the wedges it may go on are outlined")
	var s: FwState = scr.controller.state
	var slot: int = FwBossModel.legal_slots(s, scr.controller.content, "GUNNER")[0]
	var hp: int = s.wedges[slot].hp
	scr._on_wedge_clicked(s.pos(slot, scr.controller.content.cfg))
	assert_eq(scr.picked_assist, "")
	assert_eq(s.as_left["GUNNER"], 0)
	assert_lt(s.wedges[slot].hp, hp)
	assert_true((v.assist_buttons["GUNNER"] as Button).disabled, "used: the button is spent")
	# a wedge of the wrong side is refused with words, nothing changes
	(v.assist_buttons["FIXER"] as Button).pressed.emit()
	scr._on_wedge_clicked(s.pos(slot, scr.controller.content.cfg))
	assert_eq(scr.controller.reason, "This assist goes on a wedge of yours.")
	assert_eq(s.as_left["FIXER"], 1)
	# ESC drops the pending assist
	scr._on_card_picked(-1)
	assert_eq(scr.picked_assist, "")
	# sealed wedges wear their mark after a SEND IT
	scr._on_send_it()
	await get_tree().process_frame
	assert_gt(v.overlay.sealed.size(), 0)
	assert_eq(v.overlay.sealed.size(), s.wedges.filter(func(w: FwWedge) -> bool: return w.sl > 0).size())


func test_in_a_street_run_the_assist_goes_up_as_a_campaign_move() -> void:
	var scr: FwFightScreen = await _screen(true, [], ["HACKER"], "intake")
	var got: Array[String] = []
	scr.intent.connect(func(m: String) -> void: got.append(m))
	assert_false(scr.view.boss_panel.visible, "an enemy that is no boss: no boss panel")
	assert_true(scr.view.assist_panel.visible, "but the bench is there in every fight")
	(scr.view.assist_buttons["HACKER"] as Button).pressed.emit()
	var s: FwState = scr.controller.state
	var slot: int = FwBossModel.legal_slots(s, scr.controller.content, "HACKER")[0]
	scr._on_wedge_clicked(s.pos(slot, scr.controller.content.cfg))
	assert_eq(got, [FwStreetAdapter.assist_move("HACKER", slot)], "the screen changes no state: it sends the move")
	assert_eq(s.as_left["HACKER"], 1)
