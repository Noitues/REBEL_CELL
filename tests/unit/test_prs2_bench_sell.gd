extends GutTest
## PRS2 (designer 2026-11-26): the netrun-complete offer always holds an operative (even on a full roster, no tier scaling); an operative
## sells for credits (weapons to the stash, the last one never); the roster holds `roster_cap` (6), at most `active_max` (4) fight in a
## raid, the rest sit on the bench; raid bots carry no traits and fill only empty ACTIVE places.

const SEED: int = 2

var _maker: Callable = Callable()


func before_all() -> void:
	_maker = BCitySource.maker()


func after_each() -> void:
	BCampaignSession.dev_allowed = false


## A started city campaign driven by the jump pilot until the netrun-complete page opens (null when it never does).
func _to_reward() -> BCampaignSession:
	BJumpDriver.enable()
	var g: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, _maker)
	var d := BJumpDriver.new()
	d.gs = g
	for i in 200:
		if g.c.screen == BCampaignState.SCREEN_NRWARD:
			return g
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			return null
	return null


## Fills the roster to `n` operatives through the rules' own add_op (classes repeat once all four are in).
func _fill(g: BCampaignSession, n: int) -> void:
	var i: int = 0
	while g.c.crew.size() < n:
		var k: String = String(g.cr.op_classes[i % g.cr.op_classes.size()])
		var roll: Array[BOperativeState] = g.roll_set(PackedStringArray([k]))
		g.add_op(k, roll[0])
		i += 1


func _has_op(nr: Array) -> bool:
	for e in nr:
		if String(e["kind"]) == "op":
			return true
	return false


func test_the_shipped_numbers() -> void:
	var g := _to_reward()
	assert_not_null(g)
	if g == null:
		return
	assert_eq(g.roster_cap(), 6)
	assert_eq(g.active_max(), 4)
	assert_true(g.sc.validate().is_empty(), str(g.sc.validate()))


func test_the_offer_always_holds_an_operative_even_on_a_full_roster() -> void:
	var g := _to_reward()
	assert_not_null(g)
	if g == null:
		return
	for crew_n in [g.c.crew.size(), 4, 5, 6]:
		_fill(g, crew_n)
		for n in 30:
			g.roll_netrun_reward()
			assert_true(_has_op(g.c.nr), "crew %d, roll %d: an operative is in the offer" % [crew_n, n])
			assert_lte(g.c.nr.size(), g.sc.reward_offer_n, "no scaling: the offer size is the config's")
	var full: Dictionary = {}
	for e in g.c.nr:
		if String(e["kind"]) == "op":
			full = e
	assert_false(full.is_empty())


func test_taking_an_operative_on_a_full_roster_asks_to_sell_or_skip() -> void:
	var g := _to_reward()
	assert_not_null(g)
	if g == null:
		return
	_fill(g, g.roster_cap())
	g.c.credits = 500
	g.c.nr = [g._nr_entry("op")]
	var r: Dictionary = g.move("nr:take:0")
	assert_false(bool(r["ok"]))
	assert_eq(String(r["why"]), BCampaignSession.WHY_CREW_FULL)
	assert_eq(String(r["rule"]), "sell_or_skip")
	assert_eq(g.c.screen, BCampaignState.SCREEN_NRWARD, "a refused take leaves the page open")
	var victim: BOperativeState = g.c.crew[-1]
	var cr0: int = g.c.credits
	var price: int = g.sell_price(victim)
	assert_true(bool(g.move("sell:%d" % victim.id)["ok"]), "selling works on the page")
	assert_eq(g.c.credits - cr0, price, "preview == paid")
	assert_eq(g.c.screen, BCampaignState.SCREEN_NRWARD)
	var crew0: int = g.c.crew.size()
	g.c.nr = [g._nr_entry("op")]
	var price2: int = int(g.c.nr[0]["price"])
	var cr1: int = g.c.credits
	assert_true(bool(g.move("nr:take:0")["ok"]), "room made: the take works")
	assert_eq(g.c.crew.size(), crew0 + 1)
	assert_eq(cr1 - g.c.credits, price2)
	assert_lte(g.c.crew.size(), g.roster_cap())


func test_sell_price_rule_and_what_a_sold_operative_leaves() -> void:
	var g := _to_reward()
	assert_not_null(g)
	if g == null:
		return
	_fill(g, 3)
	var o: BOperativeState = g.c.crew[-1]
	o.lv = 3
	assert_eq(g.sell_price(o), g.K.lv("recruitCost") * g.sc.sell_pct / 100 + 2 * g.sc.sell_per_level)
	o.keep = [{"k": "PISTOL", "st": 2}]
	var carry0: int = g.c.carry.size()
	var cls_n: int = Array(g.c.ops).count(o.cls)
	var imps0: int = g.c.imps.size()
	var cs: String = o.cs
	var cr0: int = g.c.credits
	g.c.screen = BCampaignState.SCREEN_MAP
	g.c.nr.clear()
	var r: Dictionary = g.move("sell:%d" % o.id)
	assert_true(bool(r["ok"]), str(r))
	assert_eq(g.c.credits - cr0, g.K.lv("recruitCost") * g.sc.sell_pct / 100 + 2 * g.sc.sell_per_level)
	assert_eq(g.c.carry.size(), carry0 + 1, "its weapons go to the stash")
	assert_eq(Array(g.c.ops).count(o.cls), cls_n - 1, "its class opens up again")
	assert_eq(g.c.imps.size(), imps0, "implants are the cell's")
	assert_null(g.c.op(o.id))
	assert_false(g.c.lost_ops.has(cs), "sold is not lost")
	assert_false(g.c.stn_at.has(o.id), "its station is dropped")


func test_the_last_operative_cannot_be_sold() -> void:
	var g := BCampaignSession.new_campaign(SEED, null, null, _maker)
	g.move("op:" + g.c.cand[0].cls)
	g.move("start")
	assert_eq(g.c.crew.size(), 1)
	var r: Dictionary = g.move("sell:%d" % g.c.crew[0].id)
	assert_false(bool(r["ok"]))
	assert_eq(String(r["why"]), BCampaignSession.WHY_BENCH)
	assert_eq(g.c.crew.size(), 1)


func test_the_bench_holds_the_extra_operatives_and_the_active_set_is_capped() -> void:
	var g := BCampaignSession.new_campaign(SEED, null, null, _maker)
	g.move("op:" + g.c.cand[0].cls)
	g.move("start")
	_fill(g, 6)
	assert_eq(g.c.crew.size(), 6)
	assert_eq(g.active_crew().size(), 4, "four fight")
	assert_eq(g.c.bench.size(), 2, "the extra two start on the bench")
	var benched: int = g.c.bench[0]
	var r: Dictionary = g.move("field:%d" % benched)
	assert_false(bool(r["ok"]), "the active places are full")
	assert_eq(String(r["rule"]), "active_full")
	var active: BOperativeState = g.active_crew()[0]
	assert_true(bool(g.move("bench:%d" % active.id)["ok"]))
	assert_eq(g.active_crew().size(), 3)
	assert_true(bool(g.move("field:%d" % benched)["ok"]))
	assert_eq(g.active_crew().size(), 4)
	assert_false(g.is_benched(benched))
	assert_true(g.is_benched(active.id))
	assert_false(bool(g.move("bench:%d" % active.id)["ok"]), "already on the bench")


func test_the_last_active_operative_cannot_sit_out() -> void:
	var g := BCampaignSession.new_campaign(SEED, null, null, _maker)
	g.move("op:" + g.c.cand[0].cls)
	g.move("start")
	_fill(g, 2)
	var a: BOperativeState = g.c.crew[0]
	var b: BOperativeState = g.c.crew[1]
	assert_true(bool(g.move("bench:%d" % a.id)["ok"]))
	var r: Dictionary = g.move("bench:%d" % b.id)
	assert_false(bool(r["ok"]))
	assert_eq(String(r["rule"]), "last_active")
	assert_true(g.crew_why("bench", str(b.id)).has("why"), "the preview is the same refusal")


func test_a_benched_operative_does_not_fight_and_bots_fill_only_active_places() -> void:
	var d := BJumpDriver.new()
	var g: BCampaignSession = d.run(BJumpDriver.RAID_INCOMING, _maker)
	assert_not_null(g, d.failure)
	if g == null:
		return
	assert_eq(g.c.screen, BCampaignState.SCREEN_BRIEF)
	_fill(g, 6)
	for o in g.c.crew:
		if g.is_benched(o.id):
			continue
	var raid_cs: Array = []
	for r in g.raid.raid_crew():
		if not bool(r.get("bot", false)):
			raid_cs.append(String(r["cs"]))
	for o in g.c.crew:
		if g.is_benched(o.id):
			assert_false(raid_cs.has(o.cs), "%s: a benched operative does not fight" % o.cs)
	assert_lte(raid_cs.size(), g.active_max())
	assert_true(g.raid.bot_records().is_empty(), "four active: no empty active place, no bots")
	# bench two: two active places are empty again, the bots fill them (at most bot_count)
	var act: Array = g.active_crew()
	assert_true(bool(g.move("bench:%d" % act[0].id)["ok"]), "the raid setup benches")
	assert_true(bool(g.move("bench:%d" % act[1].id)["ok"]))
	var bots: Array = g.raid.bot_records()
	assert_eq(bots.size(), mini(g.sc.bot_count, g.active_max() - g.active_crew().size()))
	for b in bots:
		assert_true((b["traits"] as Array).is_empty(), "bots have no traits")
		assert_eq(int(b["lv"]), g.sc.bot_level)
	var preview: BRaidState = g.raid.brief_preview()
	var in_raid: int = 0
	for o in preview.d["ops"]:
		if not bool(o.get("bot", false)):
			assert_false(g.is_benched(_crew_id(g, String(o["cs"]))), "a benched operative is not in the briefing's raid")
			in_raid += 1
	assert_lte(in_raid, g.active_crew().size())


func _crew_id(g: BCampaignSession, cs: String) -> int:
	for o in g.c.crew:
		if o.cs == cs:
			return o.id
	return -1


func test_golden_campaigns_have_no_bench() -> void:
	BCampaignSession.roster_rule_override = 0  # PV2: only proto_replay or rosterRule 0 keeps the page's roster
	var plain := BCampaignSession.new_campaign(SEED)
	assert_false(plain.paired())
	assert_eq(plain.roster_cap(), plain.K.lv("crewPlaces"))
	assert_gte(plain.active_max(), plain.c.crew.size())
	assert_true(plain.c.bench.is_empty())
	BCampaignSession.roster_rule_override = -1


## PV2: a campaign without a city plays the paired rules when the lever rosterRule is 1 (the live config), as the page does.
func test_roster_rule_pairs_a_campaign_without_a_city() -> void:
	var plain := BCampaignSession.new_campaign(SEED)
	assert_false(plain.c.city_mode)
	assert_eq(plain.cc.roster_rule, BCampaignSession.ROSTER_RULE_PAIRED)
	assert_true(plain.paired())
	assert_eq(plain.roster_cap(), plain.sc.roster_cap)
	assert_eq(plain.c.cand.size(), plain.sc.start_offer_n)
