extends GutTest
## Slice S7 part 2: save / load of the Campaign B campaign (BCampaignSave) and the seeded restart. A save at any input
## (mid-street, inside a fight, at a raid briefing, inside a raid, after it), loaded from its JSON text, continues to
## the same end as the run that never saved (each golden, several points); old, newer, foreign and broken saves are
## refused with the reason; a save that no longer replays to its digest is refused.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const FILES: Array[String] = ["01_seed2_won.json", "02_seed3_won.json", "03_seed4_won.json"]
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"


func _moves(file: String) -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string(GOLDEN.path_join(file))) as Dictionary)["moves"]


## Save points of a golden: inside the first street's fight, at the first raid briefing, inside a raid (after a bot
## setup), on the map after the last raid.
func _points(file: String) -> Array:
	var mv: Array = _moves(file)
	var raids: Array = Golden.raids_of(file)
	var mid_fight: int = mv.find("end", 10)
	var brief: int = int(raids[1]["brief"]["at"]) + 1
	var in_raid: int = int(raids[1]["bots"][0]["at"]) + 2
	var late: int = int(raids[-1]["after"]["at"]) + 3
	return [mid_fight, brief, in_raid, late]


func test_save_load_continue_equals_the_no_save_run() -> void:
	var bad: Array[String] = []
	var n: int = 0
	for f in FILES:
		var base: Dictionary = Golden.replay(f)
		assert_eq(String(base["diff"]), "", "%s replays" % f)
		var pts: Array = _points(f)
		var r: Dictionary = Golden.replay(f, pts)
		n += pts.size()
		if String(r["diff"]) != "":
			bad.append("%s saved at %s: %s" % [f, str(pts), r["diff"]])
		elif RaidDigest.canon(r["digest"]) != RaidDigest.canon(base["digest"]):
			bad.append("%s saved at %s: the end differs from the no-save run" % [f, str(pts)])
	gut.p("save / load at %d points of 3 goldens, every checkpoint compared after each load" % n)
	assert_eq(bad.size(), 0, "\n".join(bad))


func _short(levers: Dictionary = {}) -> BCampaignSession:
	var gs := BCampaignSession.new_campaign(2)
	if not levers.is_empty():
		gs.apply_levers(levers)
	for m in _moves("01_seed2_won.json").slice(0, 60):
		gs.move(String(m))
	return gs


func test_old_newer_foreign_and_broken_saves_are_refused() -> void:
	var sv: Dictionary = BCampaignSave.save(_short())
	var old: Dictionary = sv.duplicate(true)
	old["version"] = BCampaignSave.MIGRATE_FROM - 1
	var newer: Dictionary = sv.duplicate(true)
	newer["version"] = BCampaignSave.VERSION + 1
	var foreign: Dictionary = sv.duplicate(true)
	foreign["kind"] = "some_other_game"
	var broken: Dictionary = sv.duplicate(true)
	broken.erase("inputs")
	var cases: Dictionary = {BCampaignSave.WHY_OLD: old, BCampaignSave.WHY_NEW: newer, BCampaignSave.WHY_FOREIGN: foreign, BCampaignSave.WHY_BROKEN: broken}
	for why in cases:
		var r: Variant = BCampaignSave.load_save(cases[why])
		assert_true(r is Dictionary and String(r["why"]) == why, "%s refused: %s" % [why, str(r)])
		assert_true(r is Dictionary and String(r.get("text", "")) != "", "%s has a reason in words" % why)
	assert_true(BCampaignSave.load_save("not a save") is Dictionary, "a string is not a save")
	assert_true(BCampaignSave.load_save(sv) is BCampaignSession, "the save itself loads")


func test_sy28_a_format_7_save_migrates_to_wheel2_0() -> void:
	var sv: Dictionary = BCampaignSave.save(_short())
	assert_eq(BCampaignSave.VERSION, 15, "15 = raidUpgrades; SY34 bumped the save format to 14 (boss1Camp replaces bossHq; SY32: 13 = rarity5Rule, eventData, eventNew; HQB1: 12 = bossHq; SY31: 11 = assistRaid, implFree2; SY30: 10 = the save says assist2; SY29: 9 = the save says scope2 and implPrice2; SY28: 8 = wheel2)")
	assert_true(sv.has("wheel2"), "a format 8 or 9 save says the campaign's wheel2")
	var old: Dictionary = sv.duplicate(true)
	old["version"] = 7
	old.erase("wheel2")
	old["wheel2"] = 1  # a format 7 save never carries it; even a stray flag is read as wheel2 0
	var r: Variant = BCampaignSave.load_save(old)
	assert_true(r is BCampaignSession, "a format 7 save still loads: %s" % str(r))
	if r is BCampaignSession:
		assert_eq((r as BCampaignSession).c.w2, 0, "and replays at wheel2 0")


## SY29: a format 9 save says its scope2 / implPrice2 and replays on them; a format 7 or 8 save was played on the v68-3 rules: it replays
## at scope2 0 / implPrice2 0 whatever the shipped values are.
func test_sy29_a_format_8_save_migrates_to_scope2_0() -> void:
	var prev: bool = TakeoverFightConfig.proto_replay
	TakeoverFightConfig.proto_replay = false  # the shipped levers (a legacy-golden session starts on the v56 values, scope2 0)
	var g: BCampaignSession = _short()
	var sv: Dictionary = BCampaignSave.save(g)
	assert_eq(int(sv["scope2"]), 1, "the shipped game plays G2: the save says scope2 1")
	assert_eq(int(sv["implPrice2"]), 1)
	var r9: Variant = BCampaignSave.load_save(sv)
	assert_true(r9 is BCampaignSession, str(r9))
	if r9 is BCampaignSession:
		assert_eq((r9 as BCampaignSession).cc.scope2, 1, "a format 9 save replays at its own scope2")
	var old: Dictionary = sv.duplicate(true)
	old["version"] = 8
	old["scope2"] = 1  # a format 8 save never carries it; even a stray flag is read as scope2 0
	old["implPrice2"] = 1
	var r: Variant = BCampaignSave.load_save(old)
	assert_true(r is BCampaignSession, "a format 8 save still loads: %s" % str(r))
	if r is BCampaignSession:
		assert_eq((r as BCampaignSession).cc.scope2, 0, "and replays at scope2 0")
		assert_eq((r as BCampaignSession).cc.impl_price2, 0, "and implPrice2 0")
	# a save written at scope2 0 round-trips at scope2 0
	var g0: BCampaignSession = _short({"scope2": 0, "implPrice2": 0})
	var sv0: Dictionary = BCampaignSave.save(g0)
	assert_eq(int(sv0["scope2"]), 0)
	var r0: Variant = BCampaignSave.load_save(sv0)
	assert_true(r0 is BCampaignSession and (r0 as BCampaignSession).cc.scope2 == 0, "a scope2 0 save loads at scope2 0")
	TakeoverFightConfig.proto_replay = prev


func test_sy28_a_wheel2_wheel_survives_the_operative_round_trip() -> void:
	var o := BOperativeState.new()
	o.id = 1
	o.cls = "STRIKER"
	o.wheel = TalentWheel2.empty()
	o.wheel["core"] = "CQB"
	(o.wheel["seg"] as Array)[0] = "HEAD"
	(o.wheel["seg"] as Array)[3] = "SHOT"
	var txt: String = JSON.stringify(o.digest())
	var back: BOperativeState = BOperativeState.from_digest(JSON.parse_string(txt))
	assert_true(TalentWheel2.is_w2(back.wheel), "the w2 flag survives JSON")
	assert_eq(String(back.wheel["core"]), "CQB")
	assert_eq(TalentWheel2.sig_n({"wheel": back.wheel}, "CQB", TalentWheel2.MODE_NETRUN), TalentWheel2.sig_n({"wheel": o.wheel}, "CQB", TalentWheel2.MODE_NETRUN),
		"the signature number reads the same after the round trip")


func test_a_format_1_save_from_before_the_weapon_lockers_is_refused() -> void:
	# SY4c (prototype v43): the keep entries became the weapon locker, so a format 1 save replays under other rules.
	assert_gte(BCampaignSave.VERSION, 2, "the locker change bumped the save format to 2 (v44: 3)")
	var sv: Dictionary = BCampaignSave.save(_short())
	sv["version"] = 1
	var r: Variant = BCampaignSave.load_save(sv)
	assert_true(r is Dictionary and String(r["why"]) == BCampaignSave.WHY_OLD, "a format 1 save is refused as old: %s" % str(r))
	assert_true(r is Dictionary and String(r.get("text", "")).contains("older version"), "with the reason in words: %s" % str(r))


func test_a_save_that_no_longer_replays_is_refused() -> void:
	var sv: Dictionary = BCampaignSave.save(_short())
	(sv["inputs"] as Array).remove_at(30)
	var r: Variant = BCampaignSave.load_save(sv)
	assert_true(r is Dictionary and String(r["why"]) == BCampaignSave.WHY_DRIFT, "a changed input list does not reach the saved digest: %s" % str(r))


func test_round_trip_through_text_keeps_state_and_log() -> void:
	var gs := _short()
	var txt: String = BCampaignSave.to_text(BCampaignSave.save(gs))
	var ld: Variant = BCampaignSave.load_save(BCampaignSave.from_text(txt))
	assert_true(ld is BCampaignSession)
	assert_eq(RaidDigest.canon((ld as BCampaignSession).digest()), RaidDigest.canon(BRaidState.normalize(gs.digest())), "same campaign after the text round trip")
	assert_eq((ld as BCampaignSession).log.size(), gs.log.size(), "the session log comes back")
	assert_eq((ld as BCampaignSession).inputs.size(), gs.inputs.size(), "every input comes back")
	# the loaded session keeps going exactly as the original
	var mv: Array = _moves("01_seed2_won.json")
	for m in mv.slice(60, 120):
		gs.move(String(m))
		(ld as BCampaignSession).move(String(m))
	assert_eq(RaidDigest.canon((ld as BCampaignSession).digest()), RaidDigest.canon(gs.digest()), "the loaded session continues like the original")


func test_session_log_has_a_record_per_input_and_raid_facts() -> void:
	var r: Dictionary = Golden.replay("02_seed3_won.json")
	assert_eq(String(r["diff"]), "")
	var gs: BCampaignSession = r["session"]
	var moves: Array = gs.log.filter(func(x: Dictionary) -> bool: return x.has("n"))
	assert_eq(moves.size(), gs.inputs.size(), "one record per input")
	var kinds: Dictionary = {}
	for x in gs.log:
		if x.has("k"):
			kinds[x["k"]] = int(kinds.get(x["k"], 0)) + 1
	# v47 routes: one briefing per raid plus one per later stop (a fallen site moves the raid on)
	var briefs: int = 0
	for rec in gs.c.raids:
		briefs += 1 + (rec.get("fell", []) as Array).size()
	assert_eq(int(kinds.get("raid", 0)), briefs, "every raid briefing is logged (each stop of a route)")
	assert_eq(gs.c.raids.size(), 4, "4 raids")
	assert_eq(int(kinds.get("aftermath", 0)), 4, "every aftermath is logged")
	assert_eq(int(kinds.get("end", 0)), 1, "the campaign end is logged")


func test_seeded_restart_goes_back_to_the_fight_start() -> void:
	var mv: Array = _moves("01_seed2_won.json")
	var gs := BCampaignSession.new_campaign(2)
	var i: int = 0
	while gs.c.screen != BCampaignState.SCREEN_FIGHT:
		gs.move(String(mv[i]))
		i += 1
	var at_start: String = RaidDigest.canon(TakeoverDigest.of(gs.c.fight, gs.K))
	var moves0: int = gs.c.moves
	for k in 3:
		gs.move(String(mv[i + k]))
	assert_ne(RaidDigest.canon(TakeoverDigest.of(gs.c.fight, gs.K)), at_start, "the fight moved on")
	var rs: Variant = gs.restart()
	assert_true(rs is BCampaignSession, "restart inside a fight")
	var g2: BCampaignSession = rs
	assert_eq(RaidDigest.canon(TakeoverDigest.of(g2.c.fight, g2.K)), at_start, "the fight is back at its start, same seed")
	assert_eq(g2.c.moves, moves0, "the moves since the fight started are undone")
	assert_eq(String(g2.log[-1]["k"]), "restart", "the restart is logged")
	var map := BCampaignSession.new_campaign(2)
	assert_false(bool((map.restart() as Dictionary)["ok"]), "no restart outside a fight or a raid")


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
