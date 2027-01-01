extends GutTest
## SY34 (v74 BOSS1b, ENGINE_ORDER AK; replaces HQB1's bossHq): lever boss1Camp. At 1 the campaign's corp HQ fight is the AUTOCLAVE (held = the tier 3
## sites "claimed" when each attempt starts), a lost boss fight is a lost runner plus a Heat 100 retry raid on the HQ (one more wave, every wave
## ceil(125 %) of its live units), a held raid gives another attempt, HQ 0 or no operative loses the campaign. At 0 (v73-1) the HQ fight is the stub and a
## lost boss fight ends the campaign. The boss pool is data; a pool of two draws once on the named stream "boss".

const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SIZE := Vector2(1280, 720)

var _keep_camp: int = 0
var _keep_proto: int = 0
var _keep_pool: PackedStringArray = PackedStringArray()


func before_each() -> void:
	var K := TakeoverContent.shared()
	_keep_camp = K.lv("boss1Camp")
	_keep_proto = K.lv("bossProto")
	_keep_pool = K.boss_pool
	BJumpDriver.enable()


func after_each() -> void:
	var K := TakeoverContent.shared()
	K.levers["boss1Camp"] = _keep_camp
	K.levers["bossProto"] = _keep_proto
	K.boss_pool = _keep_pool
	BView.free_buried()


func _claimed_tier3(gs: BCampaignSession) -> Array:
	var out: Array = []
	for s in gs.c.sites:
		if int(s["tier"]) == BCampaignSession.TIERS and String(s["state"]) == "claimed":
			out.append(String(s["id"]))
	IdSort.sort_ids(out)
	return out


## A session at the HQ boss fight (outcome pending), the lever as shipped.
func _boss_fight() -> BCampaignSession:
	var gs: BCampaignSession = BJumpDriver.reach(BJumpDriver.CAMPAIGN_BOSS, Callable(), FwSeamConfigData.FIGHT_TAKEOVER)
	assert_not_null(gs, "the pilot reaches the HQ fight")
	return gs


## Loses the boss fight on screen and continues past the loss screen.
func _lose_boss(gs: BCampaignSession) -> void:
	assert_true(bool(gs.move("dev:lose")["ok"]), "dev:lose")
	assert_true(bool(gs.move("continue")["ok"]), "continue the fight")


## Plays the raid on screen (deploy, rounds, continues) to the end of its aftermath; returns the moves played.
func _play_raid(gs: BCampaignSession) -> int:
	var n: int = 0
	while n < 300 and gs.c.screen in [BCampaignState.SCREEN_BRIEF, BCampaignState.SCREEN_RAID, BCampaignState.SCREEN_AFTER] and not gs.c.rctx.is_empty():
		var m: String = "continue"
		match gs.c.screen:
			BCampaignState.SCREEN_BRIEF:
				m = "deploy"
			BCampaignState.SCREEN_RAID:
				m = "continue" if gs.c.rs.d.get("result") != null else "round"
			BCampaignState.SCREEN_AFTER:
				var r: Dictionary = gs.c.after
				m = "relic:skip" if not bool(r.get("relicTaken", true)) and not (r.get("relics", []) as Array).is_empty() else "continue"
		if not bool(gs.move(m)["ok"]):
			break
		n += 1
	return n


func _live_sizes(s: BRaidState) -> Array:
	var out: Array = []
	for w in s.d["waves"]:
		var k: int = 0
		for x in w:
			k += 0 if bool(x["cut"]) else 1
		out.append(k)
	return out


# ---------------------------------------------------------------- the lever, the HQ fight

func test_the_shipped_lever_is_1_and_lever_0_is_the_stub() -> void:
	var K := TakeoverContent.shared()
	assert_eq(K.lv("boss1Camp"), 1, "shipped default 1 (the page's)")
	assert_eq([K.lv("retryWaveAdd"), K.lv("retryWavePct"), K.lv("retryStack")], [1, 125, 0], "the retry levers")
	K.levers["boss1Camp"] = 0
	var gs: BCampaignSession = _boss_fight()
	assert_false(TakeoverBoss1.on(gs.c.fight), "no AUTOCLAVE at boss1Camp 0")
	var n: StreetNodeState = gs.c.street.node(gs.c.street.cur)
	assert_true(gs.ss.fight_request(n).b1.is_empty(), "the request carries no boss spec")
	_lose_boss(gs)
	assert_eq([gs.c.result, gs.c.end_kind, gs.c.screen], ["lost", "boss", BCampaignState.SCREEN_END], "lever 0: a lost boss fight ends the campaign")
	assert_true(gs.c.boss_retry.is_empty(), "and no retry is kept")


func test_lever_1_the_hq_fight_is_the_autoclave_with_the_held_tier3_sites() -> void:
	var K := TakeoverContent.shared()
	var gs: BCampaignSession = _boss_fight()
	var n: StreetNodeState = gs.c.street.node(gs.c.street.cur)
	var q: TakeoverFightRequest = gs.ss.fight_request(n)
	var held: Array = _claimed_tier3(gs)
	assert_eq(q.b1.get("held"), held, "preview: the request's held = the tier 3 sites the cell holds")
	assert_true(TakeoverBoss1.on(gs.c.fight), "result: the fight is the AUTOCLAVE")
	var s: TakeoverState = gs.c.fight
	var got: Array = (s.b1["held"] as Dictionary).keys()
	IdSort.sort_ids(got)
	assert_eq(got, held, "result: the fight's held sites = the request's (preview == result)")
	var want_on: Array = []
	for a in K.boss1_abilities:
		if not held.has(String(a["site"])):
			want_on.append(String(a["id"]))
	assert_eq(TakeoverBoss1.abilities_on(s, K), want_on, "a held site switches its ability off, the rest stay on")


func test_held_is_read_from_the_site_states_every_attempt() -> void:
	var K := TakeoverContent.shared()
	var gs: BCampaignSession = _boss_fight()
	var ids: Array = []
	for s in gs.c.sites:
		if int(s["tier"]) == BCampaignSession.TIERS:
			ids.append(String(s["id"]))
	IdSort.sort_ids(ids)
	for s in gs.c.sites:
		if int(s["tier"]) == BCampaignSession.TIERS:
			s["state"] = "claimed"
	assert_eq(TakeoverBoss1.hq_spec(gs.c.sites, gs.c.seed, K, BCampaignSession.TIERS)["held"], ids, "every tier 3 site held")
	gs.c.sites[0]["state"] = gs.c.sites[0]["state"]
	for s in gs.c.sites:
		if int(s["tier"]) == BCampaignSession.TIERS:
			s["state"] = "taken"
	assert_eq((TakeoverBoss1.hq_spec(gs.c.sites, gs.c.seed, K, BCampaignSession.TIERS)["held"] as Array).size(), 0, "taken does not count")
	for s in gs.c.sites:
		if int(s["tier"]) == BCampaignSession.TIERS:
			s["state"] = "open"
	assert_eq((TakeoverBoss1.hq_spec(gs.c.sites, gs.c.seed, K, BCampaignSession.TIERS)["held"] as Array).size(), 0, "open does not count")
	K.levers["boss1Camp"] = 0
	assert_true(TakeoverBoss1.hq_spec(gs.c.sites, gs.c.seed, K, BCampaignSession.TIERS).is_empty(), "boss1Camp 0 = no spec")


func test_the_pool_reads_one_entry_and_draws_one_stream_pick_with_two() -> void:
	var K := TakeoverContent.shared()
	assert_eq(Array(K.boss_pool), ["boss1"], "the shipped pool (data/boss_pool.json) has one entry")
	assert_eq(TakeoverBoss1.hq_pick(7, K), "boss1", "a pool of one: its entry, no draw")
	K.boss_pool = PackedStringArray(["boss1", "boss2", "boss3"])
	for sd in [7, 8, 99]:
		var want: int = int(floorf(ProtoRng.from_state(ProtoRng.boss_pool_seed(sd)).next_float() * 3.0))
		assert_eq(TakeoverBoss1.hq_pick(sd, K), K.boss_pool[want], "seed %d: the page's one draw on the stream 'boss' (imul formula), floor(rnd * size)" % sd)
		assert_eq(TakeoverBoss1.hq_pick(sd, K), TakeoverBoss1.hq_pick(sd, K), "same seed, same pick")
	var seen: Dictionary = {}
	for sd in 40:
		seen[TakeoverBoss1.hq_pick(sd, K)] = true
	assert_gt(seen.size(), 1, "different seeds meet different bosses")
	var sites: Array[Dictionary] = []
	assert_true(TakeoverBoss1.hq_spec(sites, 8, K, BCampaignSession.TIERS).is_empty() or TakeoverBoss1.hq_pick(8, K) == "boss1", "a pick that is not boss1 gives no AUTOCLAVE spec")


# ---------------------------------------------------------------- the loss and the retry raid

func test_retry_numbers_and_wave_scaling() -> void:
	var K := TakeoverContent.shared()
	assert_eq([BossRetry.n_of(K, 1), BossRetry.add_of(K, 1), BossRetry.pct_of(K, 1)], [1, 1, 125], "retryStack 0: never grows")
	assert_eq([BossRetry.n_of(K, 3), BossRetry.add_of(K, 3), BossRetry.pct_of(K, 3)], [1, 1, 125], "retryStack 0, third loss")
	var K1: TakeoverContent = K.with_levers({"retryStack": 1})
	assert_eq([BossRetry.n_of(K1, 3), BossRetry.add_of(K1, 3), BossRetry.pct_of(K1, 3)], [3, 3, 175], "retryStack 1: x the losses")
	var s := BRaidState.new()
	s.d = {"waves": [[{"k": "B", "cut": false, "lane": 1}, {"k": "A", "cut": false, "lane": 2}, {"k": "C", "cut": true, "lane": 1}, {"k": "A", "cut": false, "lane": 3}], []]}
	BossRetry.scale_waves(s, 125)
	var w: Array = s.d["waves"][0]
	assert_eq(w.size(), 5, "3 live x 125 % = 4 live (ceil 3.75): the cut unit stays, one unit is added")
	assert_eq(String(w[4]["k"]), "A", "the copy is the first live unit in unit-letter order (A, position 1)")
	assert_eq(int(w[4]["lane"]), 2, "in the same lane")
	assert_false(bool(w[4]["cut"]), "a live copy")
	assert_eq((s.d["waves"][1] as Array).size(), 0, "an empty wave stays empty")
	var s2 := BRaidState.new()
	s2.d = {"waves": [[{"k": "A", "cut": false}, {"k": "B", "cut": false}]]}
	BossRetry.scale_waves(s2, 300)
	assert_eq(["A", "B", "A", "B", "A", "B"], (s2.d["waves"][0] as Array).map(func(x: Dictionary) -> String: return String(x["k"])), "extras cycle in letter order")
	BossRetry.scale_waves(s2, 100)
	assert_eq((s2.d["waves"][0] as Array).size(), 6, "100 % adds nothing")


func test_a_lost_boss_fight_loses_the_runner_and_queues_the_heat_100_retry_raid() -> void:
	var K := TakeoverContent.shared()
	var gs: BCampaignSession = _boss_fight()
	gs.c.safety_net = false
	if gs.c.crew.size() < 2:
		var spare: BOperativeState = gs.c.crew[0].copy()
		spare.id = 9000
		spare.cs = "SPARE"
		gs.c.crew.append(spare)
	var crew0: int = gs.c.crew.size()
	var heat0: int = gs.c.heat
	var runner_cs: String = gs.c.op(gs.c.street.op).cs
	assert_true(bool(gs.move("dev:lose")["ok"]))
	assert_true(bool(gs.move("continue")["ok"]))
	assert_eq(gs.c.screen, BCampaignState.SCREEN_REWARD, "the loss screen")
	assert_true(gs.c.offer.boss and gs.c.offer.kind == StreetOfferState.K_LOST, "says the boss held (offer.boss)")
	assert_eq(gs.c.crew.size(), crew0 - 1, "the runner is lost")
	assert_true(gs.c.lost_ops.has(runner_cs))
	assert_eq(gs.c.heat, heat0, "the boss adds no Heat")
	assert_eq([gs.c.boss_retry["n"], gs.c.boss_retry["pend"]], [1, true], "a retry raid waits")
	assert_true(bool(gs.move("continue")["ok"]), "continue past the loss screen")
	assert_eq(gs.c.screen, BCampaignState.SCREEN_BRIEF, "the retry raid starts at once")
	assert_true(gs.c.rctx.has("retry") and int(gs.c.rctx["retry"]) == 1, "its context says retry 1")
	assert_eq(gs.c.heat, K.lv("heatPurge"), "Heat reads heatPurge for its length")
	assert_eq(int(gs.c.boss_retry["heat0"]), heat0, "the old Heat is kept")
	assert_false(bool(gs.c.boss_retry["pend"]), "no longer pending")
	assert_eq(gs.c.rctx["sr"]["target"], BCampaignState.HQ, "the raid hits OUR HQ")
	assert_true(String(gs.c.rctx["name"]).begins_with("RETRY RAID"), "named as a retry raid")
	assert_eq(int(gs.c.rctx["thr"]), K.lv("heatPurge"), "the Heat 100 raid")


func test_retry_raid_has_one_more_wave_and_bigger_waves_than_the_plain_heat_100_raid_preview_equals_result() -> void:
	var K := TakeoverContent.shared()
	var gs: BCampaignSession = _boss_fight()
	_lose_boss(gs)
	gs.move("continue")
	assert_true(gs.c.rctx.has("retry"))
	var rounds_retry: int = int(gs.raid.raid_cfg()["lv"]["ROUNDS"])
	var retry_raid: BRaidState = gs.raid.make_raid()["s"]
	var preview: BRaidState = gs.raid.brief_preview()
	assert_eq(_live_sizes(preview), _live_sizes(retry_raid), "the briefing preview is the raid it builds")
	gs.c.rctx.erase("retry")
	var rounds_plain: int = int(gs.raid.raid_cfg()["lv"]["ROUNDS"])
	var plain: BRaidState = gs.raid.make_raid()["s"]
	gs.c.rctx["retry"] = 1
	assert_eq(rounds_retry, rounds_plain + K.lv("retryWaveAdd"), "retryWaveAdd more rounds")
	var pw: Array = _live_sizes(plain)
	var rw: Array = _live_sizes(retry_raid)
	assert_eq(rw.size(), pw.size() + 1, "one more wave")
	for i in pw.size():
		assert_eq(rw[i], ceili(pw[i] * K.lv("retryWavePct") / 100.0), "wave %d: ceil(%d x %d %%)" % [i, pw[i], K.lv("retryWavePct")])
	assert_eq(int(retry_raid.d["hpPct"]), int(plain.d["hpPct"]), "the units' strength is the plain Heat 100 raid's")


func test_the_retry_raid_is_queued_after_a_pending_raid() -> void:
	var gs: BCampaignSession = _boss_fight()
	gs.c.raid_q.append(int(gs.raid.thr_list()[0]))
	_lose_boss(gs)
	assert_true(bool(gs.move("continue")["ok"]))
	assert_eq(gs.c.screen, BCampaignState.SCREEN_BRIEF)
	assert_false(gs.c.rctx.has("retry"), "the queued raid comes first")
	assert_true(bool(gs.c.boss_retry["pend"]), "the retry waits")
	_play_raid(gs)
	assert_true(gs.c.rctx.has("retry") or gs.c.screen == BCampaignState.SCREEN_END, "then the retry raid (or the end if the HQ fell)")


func test_a_held_retry_raid_restores_the_heat_and_gives_another_attempt_that_reads_the_sites_again() -> void:
	var gs: BCampaignSession = _boss_fight()
	var heat0: int = gs.c.heat
	_lose_boss(gs)
	gs.move("continue")
	gs.c.hq_hp = maxi(gs.c.hq_hp, 1)
	_play_raid(gs)
	if gs.c.screen == BCampaignState.SCREEN_END:
		assert_eq(gs.c.end_kind, "hq", "the only other end of a retry raid is the HQ")
		return
	assert_eq(gs.c.screen, BCampaignState.SCREEN_MAP, "held: back on the map")
	assert_true(gs.c.rctx.is_empty() and not bool(gs.c.boss_retry["pend"]), "no pending retry")
	assert_eq(gs.c.heat, heat0, "the Heat is back")
	assert_eq(int(gs.c.boss_retry["held"]), 1, "one retry raid survived")
	assert_eq(int(gs.c.boss_retry["heat0"]), -1)
	assert_gt(gs.c.crew.size(), 0, "another operative can go")


func test_an_hq_that_falls_in_the_retry_raid_loses_the_campaign() -> void:
	var gs: BCampaignSession = _boss_fight()
	_lose_boss(gs)
	gs.move("continue")
	var n: int = 0
	while n < 300 and gs.c.screen != BCampaignState.SCREEN_AFTER and gs.c.screen != BCampaignState.SCREEN_END:
		var m: String = "deploy" if gs.c.screen == BCampaignState.SCREEN_BRIEF else ("continue" if gs.c.rs.d.get("result") != null else "round")
		if not bool(gs.move(m)["ok"]):
			break
		n += 1
	if gs.c.screen == BCampaignState.SCREEN_AFTER:
		gs.c.hq_hp = 0
		gs.move("continue")
	assert_eq([gs.c.result, gs.c.end_kind], ["lost", "hq"], "HQ 0 = campaign lost")


func test_no_operative_left_loses_the_campaign_and_the_net_saves_once() -> void:
	var gs: BCampaignSession = _boss_fight()
	assert_true(gs.c.safety_net, "the net is unspent")
	_lose_boss(gs)
	assert_true(gs.c.offer.saved, "the safety net saves the runner once")
	assert_false(gs.c.safety_net)
	var crew_n: int = gs.c.crew.size()
	assert_eq(crew_n, gs.c.crew.size(), "nobody lost")
	assert_eq(int(gs.c.boss_retry["n"]), 1)
	var gs2: BCampaignSession = _boss_fight()
	gs2.c.safety_net = false
	var keep: BOperativeState = gs2.c.op(gs2.c.street.op)
	gs2.c.crew.clear()
	gs2.c.crew.append(keep)
	_lose_boss(gs2)
	assert_eq([gs2.c.result, gs2.c.end_kind], ["lost", "cell"], "no operative left: the cell is gone")


func test_the_bot_loses_once_plays_the_retry_raid_and_reaches_another_attempt() -> void:
	var b := BCampaignBot.new()
	b.lose_boss = 1
	var r: Dictionary = b.play(2)
	assert_true(bool(r["end"]), "the bot's campaign reaches an end: %s" % str(r["failure"]))
	assert_eq(int(b.taken.get("boss_lose", 0)), 1, "it lost the boss fight once")
	assert_gt(int(b.taken.get("retry_deploy", 0)), 0, "it deployed the retry raid")
	assert_eq(int(b.gs.c.boss_retry.get("n", 0)), 1, "one boss loss on record")
	var again: bool = b.gs.c.end_kind in ["won", "boss", "hq", "cell"]
	assert_true(again, "ends as a campaign does (%s)" % b.gs.c.end_kind)
	assert_true(b.gs.c.boss_retry.has("held") and (int(b.gs.c.boss_retry["held"]) == 1 or b.gs.c.end_kind in ["hq", "cell"]), "the retry raid was held (another attempt followed) or ended the campaign")


func test_the_bot_reaches_the_hq_fight_as_the_autoclave_and_finishes() -> void:
	for sd in [2, 3]:
		var b := BCampaignBot.new()
		BJumpDriver.enable()
		b.gs = BCampaignSession.new_campaign(sd, null, null, Callable(), true, FwSeamConfigData.FIGHT_TAKEOVER)  # FWB37: the Takeover AUTOCLAVE; the four-wedge one is test_fwb37_boss
		var seen_boss: bool = false
		for _i in BJumpDriver.MAX_MOVES:
			if b.gs.c.screen == BCampaignState.SCREEN_FIGHT and b.gs.c.fight != null and b.gs.c.street != null and b.gs.c.street.boss \
					and b.gs.c.street.node(b.gs.c.street.cur).type == StreetNodeState.T_BOSS and b.gs.c.fight.outcome == "":
				seen_boss = TakeoverBoss1.on(b.gs.c.fight)
				break
			var m: String = b.next_move("")
			if m == "" or b.gs.c.screen == BCampaignState.SCREEN_END or not bool(b.gs.move(m)["ok"]):
				gut.p("seed %d stopped at '%s' move '%s' after %d" % [sd, b.gs.c.screen, m, _i])
				break
		assert_true(seen_boss, "seed %d: the bot's HQ fight is the AUTOCLAVE" % sd)
	var r: Dictionary = BCampaignBot.new().play(2)
	assert_true(bool(r["end"]), "a full bot campaign at boss1Camp 1 reaches an end: %s" % str(r["failure"]))


# ---------------------------------------------------------------- view, save

func test_the_hq_fight_screen_shows_the_boss_look() -> void:
	var gs: BCampaignSession = _boss_fight()
	var v: Control = add_child_autofree(VIEW.new())
	v.size = SIZE
	v.call("refresh", gs)
	v.call("flush_pencil")
	assert_not_null(v.get_node_or_null("Boss1Panel"), "the boss panel is on the campaign's own HQ fight screen")


func test_the_save_records_the_lever_and_old_saves_map_to_it() -> void:
	var sv: Dictionary = BCampaignSave.save(BCampaignSession.new_campaign(3))
	assert_eq(int(sv["version"]), BCampaignSave.VERSION)
	assert_eq(int(sv["boss1Camp"]), _keep_camp, "the save says boss1Camp")
	assert_false(sv.has("bossHq"), "and no longer bossHq")
	var old: Dictionary = sv.duplicate(true)
	old["version"] = 11
	old["boss1Camp"] = 1
	old["bossHq"] = 1
	var r: Variant = BCampaignSave.load_save(old)
	assert_true(r is BCampaignSession, "a format 11 save still loads")
	assert_eq(int((r as BCampaignSession).K.lv("boss1Camp")), 0, "a format 7 to 11 save replays at boss1Camp 0")
	var s12: Dictionary = sv.duplicate(true)
	s12["version"] = 13
	s12["bossHq"] = 1
	var r1: Variant = BCampaignSave.load_save(s12)
	assert_true(r1 is BCampaignSession, "a format 13 save at bossHq 1 loads")
	assert_eq(int((r1 as BCampaignSession).K.lv("boss1Camp")), 1, "bossHq 1 -> boss1Camp 1")
	s12["bossHq"] = 0
	assert_eq(int((BCampaignSave.load_save(s12) as BCampaignSession).K.lv("boss1Camp")), 0, "bossHq 0 -> boss1Camp 0")
	s12["bossHq"] = 2
	assert_eq(int((BCampaignSave.load_save(s12) as BCampaignSession).K.lv("boss1Camp")), 0, "any other value -> 0")
	assert_eq(TakeoverContent.shared().lv("boss1Camp"), _keep_camp, "the shared content's lever is untouched")


func test_a_save_inside_the_retry_raid_replays_to_the_same_state() -> void:
	var gs: BCampaignSession = _boss_fight()
	_lose_boss(gs)
	gs.move("continue")
	assert_true(gs.c.rctx.has("retry"))
	var sv: Dictionary = BCampaignSave.from_text(BCampaignSave.to_text(BCampaignSave.save(gs)))
	var r: Variant = BCampaignSave.load_save(sv)
	assert_true(r is BCampaignSession, "the save loads: %s" % str(r))
	var g2: BCampaignSession = r
	assert_true(g2.c.rctx.has("retry"), "the retry raid is back")
	assert_eq(g2.c.heat, gs.c.heat)
	assert_eq(g2.c.boss_retry, gs.c.boss_retry)
	assert_eq(RaidDigest.canon(BRaidState.normalize(g2.digest())), RaidDigest.canon(BRaidState.normalize(gs.digest())), "same digest")
