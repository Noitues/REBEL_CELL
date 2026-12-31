extends GutTest
## Buying for the raid that waits (`RaidBBag`): credits, prices, giving back, and that the pieces reach the raid and are gone after it.

const WALL := RaidBShop.ROADBLOCK

var _g: BCampaignSession


func before_each() -> void:
	_g = BCampaignSession.new_campaign(2)
	for i in _g.pick_n():
		_g.move("op:%s" % _g.c.cand[i].cls)
	_g.move("start")
	_g.c.claim_seq += 1
	_g.c.site("C1")["state"] = "claimed"
	_g.c.site("C1")["claimedAt"] = _g.c.claim_seq
	_g.c.credits = 100


func _raid_comes() -> void:
	_g.heat_add(30)
	assert_true(_g.maybe_raid())


func _buy(kind: String) -> bool:
	return _g.move("%s:%s" % [RaidBBag.BUY, kind])["ok"]


func _back(kind: String) -> bool:
	return _g.move("%s:%s" % [RaidBBag.BACK, kind])["ok"]


func test_only_for_a_raid_that_waits() -> void:
	assert_false(_buy(WALL))
	assert_eq(RaidBBag.why(_g, WALL), RaidBBag.WHY_NONE)
	_raid_comes()
	assert_true(_buy(WALL))


func test_it_costs_and_gives_back_the_same() -> void:
	_raid_comes()
	var first := RaidBBag.price(_g, WALL)
	assert_true(_buy(WALL))
	assert_eq(_g.c.credits, 100 - first)
	assert_eq(RaidBBag.count(_g, WALL), 1)
	var second := RaidBBag.price(_g, WALL)
	assert_gt(second, first, "every one makes the next dearer")
	assert_true(_buy(WALL))
	assert_eq(_g.c.credits, 100 - first - second)
	assert_true(_back(WALL))
	assert_true(_back(WALL))
	assert_eq(_g.c.credits, 100)
	assert_eq(RaidBBag.price(_g, WALL), first)
	assert_false(_back(WALL), "nothing left to give back")
	assert_false(_back("JAM"))
	assert_eq(_g.c.credits, 100)


func test_no_more_than_the_purse_and_the_raid_allow() -> void:
	_raid_comes()
	_g.c.credits = RaidBBag.price(_g, "JAM") - 1
	assert_false(_buy("JAM"))
	assert_false(_buy("NO SUCH"))
	_g.c.credits = 10000
	for kind: String in ["JAM", WALL]:
		var n := 0
		while _buy(kind) and n < 50:
			n += 1
		assert_between(n, 1, 49, "%s has a most" % kind)
		assert_ne(RaidBBag.why(_g, kind), "", "and says why")


func test_the_pieces_reach_the_raid_and_are_gone_after_it() -> void:
	_raid_comes()
	assert_true(_buy(WALL))
	assert_true(_buy("JAM"))
	var last := RaidBNextCheck.RULES.last_kind
	var reads := RaidBCampaign.in_the_city()
	var now := reads.waiting(_g, last)
	var next := RaidBNext.new(RaidBFought.ground())
	var order := next.order(next.ground.the_city(), now.stand, now.kind, now.hard)
	RaidBShop.hand_over(now.stand, order)
	var raid := RaidB.open(order, next.ground, RaidBJudge.RULES)
	var posts: Array[Dictionary] = []
	while raid.state.phase == RaidBState.Phase.CREW:
		posts.append(RaidBPlayer._next(raid))
		assert_eq(RaidBInput.act(raid, posts.back())[1], "")
	assert_eq([raid.state.spare_blocks, raid.state.spare_traps.get("JAM", 0)], [1, 1], "the raid has them")
	var moves := posts + RaidBPlayer.play(raid)
	assert_true(_g.move("%s:%s" % [RaidBFought.MOVE, JSON.stringify(moves)])["ok"], "played with them, it is the same raid in the campaign")
	assert_eq([RaidBBag.count(_g, WALL), RaidBBag.count(_g, "JAM")], [0, 0])
	assert_gt(_g.c.raid_b.bought_blocks, 0, "the next one stays dearer")
