extends GutTest
## HQB1: lever bossHq. At 1 the campaign's corp HQ fight is the AUTOCLAVE: the fight request carries the boss spec with `held` = the
## tier 3 sites the cell holds at that moment; at 0 (the default) the request has no boss spec (the stub, every golden). The pick is a
## pool read (one entry, no stream drawn); a pool of two draws on the named stream, the same each time for a seed.

const VIEW := preload("res://scripts/ui/b/b_fight_view.gd")
const SIZE := Vector2(1280, 720)

var _keep_hq: int = 0
var _keep_proto: int = 0
var _keep_pool: PackedStringArray = PackedStringArray()


func before_each() -> void:
	var K := TakeoverContent.shared()
	_keep_hq = K.lv("bossHq")
	_keep_proto = K.lv("bossProto")
	_keep_pool = K.boss_pool
	BJumpDriver.enable()


func after_each() -> void:
	var K := TakeoverContent.shared()
	K.levers["bossHq"] = _keep_hq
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


func test_the_shipped_lever_is_0_and_the_hq_fight_is_the_stub() -> void:
	var K := TakeoverContent.shared()
	assert_eq(K.lv("bossHq"), 0, "shipped default 0")
	var gs: BCampaignSession = BJumpDriver.reach(BJumpDriver.CAMPAIGN_BOSS)
	assert_not_null(gs)
	assert_false(TakeoverBoss1.on(gs.c.fight), "no AUTOCLAVE at bossHq 0")
	var n: StreetNodeState = gs.c.street.node(gs.c.street.cur)
	assert_true(gs.ss.fight_request(n).b1.is_empty(), "the request carries no boss spec")


func test_lever_1_the_hq_fight_is_the_autoclave_with_the_held_tier3_sites() -> void:
	var K := TakeoverContent.shared()
	K.levers["bossHq"] = 1
	var gs: BCampaignSession = BJumpDriver.reach(BJumpDriver.CAMPAIGN_BOSS)
	assert_not_null(gs, "the pilot reaches the HQ fight")
	var n: StreetNodeState = gs.c.street.node(gs.c.street.cur)
	var q: TakeoverFightRequest = gs.ss.fight_request(n)
	var held: Array = _claimed_tier3(gs)
	assert_eq(q.b1.get("held"), held, "preview: the request's held = the tier 3 sites the cell holds")
	assert_true(TakeoverBoss1.on(gs.c.fight), "result: the fight is the AUTOCLAVE")
	var s: TakeoverState = gs.c.fight
	var got: Array = (s.b1["held"] as Dictionary).keys()
	IdSort.sort_ids(got)
	assert_eq(got, held, "result: the fight's held sites = the request's (preview == result)")
	assert_eq(int(s.b1["r"]), 1 if K.lv("boss1Ruled") > 0 else 0, "boss1Ruled as shipped")
	var want_on: Array = []
	for a in K.boss1_abilities:
		if not held.has(String(a["site"])):
			want_on.append(String(a["id"]))
	assert_eq(TakeoverBoss1.abilities_on(s, K), want_on, "a held site switches its ability off, the rest stay on")


func test_a_site_not_held_leaves_its_ability_on() -> void:
	var K := TakeoverContent.shared()
	K.levers["bossHq"] = 1
	var gs: BCampaignSession = BJumpDriver.reach(BJumpDriver.CAMPAIGN_BOSS)
	assert_not_null(gs)
	for s in gs.c.sites:
		if int(s["tier"]) == BCampaignSession.TIERS:
			s["state"] = "claimed"
	var all_held: Dictionary = TakeoverBoss1.hq_spec(gs.c.sites, gs.c.seed, K, BCampaignSession.TIERS)
	assert_eq((all_held["held"] as Array).size(), K.boss1_abilities.size(), "every tier 3 site held")
	for s in gs.c.sites:
		if int(s["tier"]) == BCampaignSession.TIERS:
			s["state"] = "open"
	assert_eq((TakeoverBoss1.hq_spec(gs.c.sites, gs.c.seed, K, BCampaignSession.TIERS)["held"] as Array).size(), 0, "none held")
	K.levers["bossHq"] = 0
	assert_true(TakeoverBoss1.hq_spec(gs.c.sites, gs.c.seed, K, BCampaignSession.TIERS).is_empty(), "bossHq 0 = no spec")


func test_the_pick_reads_the_pool_and_draws_a_stream_only_with_two() -> void:
	var K := TakeoverContent.shared()
	assert_eq(TakeoverBoss1.hq_pick(7, K), "boss1", "a pool of one: its entry")
	K.boss_pool = PackedStringArray(["boss1", "boss2", "boss3"])
	var a: String = TakeoverBoss1.hq_pick(7, K)
	assert_true(K.boss_pool.has(a), "the draw is a pool entry")
	assert_eq(TakeoverBoss1.hq_pick(7, K), a, "same seed, same pick")
	var seen: Dictionary = {}
	for sd in 40:
		seen[TakeoverBoss1.hq_pick(sd, K)] = true
	assert_gt(seen.size(), 1, "different seeds meet different bosses")
	K.levers["bossHq"] = 1
	assert_true(TakeoverBoss1.hq_spec([] as Array[Dictionary], 7, K, BCampaignSession.TIERS).is_empty() or a == "boss1", "a pick that is not boss1 gives no AUTOCLAVE spec")


func test_the_bot_reaches_the_hq_fight_as_the_autoclave_and_finishes() -> void:
	var K := TakeoverContent.shared()
	K.levers["bossHq"] = 1
	for sd in [2, 3]:
		var b := BCampaignBot.new()
		BJumpDriver.enable()
		b.gs = BCampaignSession.new_campaign(sd)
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
	assert_true(bool(r["end"]), "a full bot campaign at bossHq 1 reaches an end: %s" % str(r["failure"]))


func test_the_hq_fight_screen_shows_the_boss_look() -> void:
	var K := TakeoverContent.shared()
	K.levers["bossHq"] = 1
	var gs: BCampaignSession = BJumpDriver.reach(BJumpDriver.CAMPAIGN_BOSS)
	assert_not_null(gs)
	var v: Control = add_child_autofree(VIEW.new())
	v.size = SIZE
	v.call("refresh", gs)
	v.call("flush_pencil")
	assert_not_null(v.get_node_or_null("Boss1Panel"), "the boss panel is on the campaign's own HQ fight screen")


func test_the_save_records_the_lever_and_an_old_save_replays_at_0() -> void:
	var sv: Dictionary = BCampaignSave.save(BCampaignSession.new_campaign(3))
	assert_eq(int(sv["bossHq"]), 0, "the save says bossHq")
	var old: Dictionary = sv.duplicate(true)
	old["version"] = 11
	old["bossHq"] = 1  # a format 11 save never carries it; a stray value is read as 0
	var r: Variant = BCampaignSave.load_save(old)
	assert_true(r is BCampaignSession, "a format 11 save still loads")
	assert_eq(int((r as BCampaignSession).K.lv("bossHq")), 0)
	var s1: Dictionary = sv.duplicate(true)
	s1["bossHq"] = 1
	var r1: Variant = BCampaignSave.load_save(s1)
	assert_true(r1 is BCampaignSession, "a format 12 save at bossHq 1 loads")
	assert_eq(int((r1 as BCampaignSession).K.lv("bossHq")), 1)
	assert_eq(TakeoverContent.shared().lv("bossHq"), _keep_hq, "the shared content's lever is untouched")
