extends GutTest
## BOT1: the campaign bot answers the G1-G4 choices (doctrine pick, MENDER, SUPPLY LINES, bench assists) and plays a campaign at the shipped
## levers to an end screen without stalling; at lever 0 it plays the pilot's moves unchanged.

const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6]


func test_seeded_campaigns_reach_an_end_and_take_every_choice() -> void:
	var total: Dictionary = {}
	var ends: Array = []
	for s in SEEDS:
		var b := BCampaignBot.new()
		var r: Dictionary = b.play(s)
		ends.append("%d:%s" % [s, str(r["kind"])])
		assert_true(bool(r["end"]), "seed %d reaches an end: %s" % [s, str(r["failure"])])
		for k in (r["taken"] as Dictionary).keys():
			total[k] = int(total.get(k, 0)) + int((r["taken"] as Dictionary)[k])
	gut.p("ends " + str(ends) + " choices " + str(total))
	for k in ["doc", "supply_card", "nr_op", "assist"]:
		assert_gt(int(total.get(k, 0)), 0, "%s was taken at least once in the seed set" % k)


func test_same_seed_same_result() -> void:
	var a: Dictionary = BCampaignBot.new().play(2)
	var b: Dictionary = BCampaignBot.new().play(2)
	assert_eq(a["moves"], b["moves"])
	assert_eq(a["kind"], b["kind"])


func test_lever_0_plays_the_pilots_moves() -> void:
	var lv: Dictionary = {"wheel2": 0, "scope2": 0, "assist2": 0}
	var bot := BCampaignBot.new()
	var r: Dictionary = bot.play(2, lv)
	assert_true(bool(r["end"]), "lever 0 reaches an end: %s" % str(r["failure"]))
	assert_false((r["taken"] as Dictionary).has("assist"), "no assist at assist2 0")
	assert_false((r["taken"] as Dictionary).has("mend"), "no MENDER at wheel2 0")


## Steps a fresh bot until `done` is true (bounded); the bot at that point.
func _until(done: Callable) -> BCampaignBot:
	for s in SEEDS:
		var b := BCampaignBot.new()
		BJumpDriver.enable()
		b.gs = BCampaignSession.new_campaign(s)
		for _i in 3000:
			if bool(done.call(b.gs)):
				return b
			var m: String = b.next_move("")
			if m == "" or b.gs.c.screen == BCampaignState.SCREEN_END or not bool(b.gs.move(m)["ok"]):
				break
	return null


func test_mender_repair_takes_the_lowest_cracked_wedge() -> void:
	var b: BCampaignBot = _until(func(g: BCampaignSession) -> bool: return g.c.screen == BCampaignState.SCREEN_MAP)
	assert_not_null(b)
	if b == null or not b.gs.cell.on() or b.gs.c.w2 == 0:
		return
	var c: BCampaignState = b.gs.c
	c.root_dmg = [2, 5] as Array[int]
	c.mend_q = 1
	assert_eq(b.next_move(""), "mend:2", "the lowest cracked wedge")
	assert_true(bool(b.gs.move("mend:2")["ok"]))
	assert_eq(c.mend_q, 0)


func test_supply_page_rerolls_once_when_it_can_pay_then_takes_a_card() -> void:
	var b: BCampaignBot = _until(func(g: BCampaignSession) -> bool: return g.c.screen == BCampaignState.SCREEN_REWARD and g.c.offer.supply)
	assert_not_null(b)
	if b == null:
		return
	b.gs.c.credits += 500
	assert_eq(b.next_move(""), "reroll")
	assert_true(bool(b.gs.move("reroll")["ok"]))
	var m: String = b.next_move("")
	assert_true(m.begins_with("card:") and m != "card:skip", "then the first card by id: " + m)
	assert_true(bool(b.gs.move(m)["ok"]))
