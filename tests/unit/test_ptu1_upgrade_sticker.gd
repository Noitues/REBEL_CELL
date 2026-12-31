extends GutTest
## PTU1 (MF5 + ST2): the mainframe has no free move; its UPGRADE sticker is bought for the existing rising upgrade price and
## upgrades one un-upgraded sticker at once; the stash's UPGRADE sticker is free, one pick, any un-upgraded sticker.
## Preview (the why / price functions) == result (the move); a seeded replay matches.

const Gen := preload("res://tests/unit/test_street_generator.gd")
const FIX := "res://tests/fixtures/b_street/streets_seed3.json"

var K: TakeoverContent = null
var snap: Dictionary = {}


func before_all() -> void:
	K = TakeoverContent.shared()
	snap = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]


func after_each() -> void:
	TakeoverFightConfig.proto_replay = false


func _street() -> StreetSession:
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	var ss := StreetSession.make(c, K)
	var d := StreetState.new()
	d.d_st = int(snap["district"]["st"])
	d.d_seed = int(snap["district"]["seed"])
	d.name = String(snap["district"]["name"])
	ss.start(d, int(snap["runner"]), StreetSession.gen_options(snap, K))
	return ss


func _shop(ss: StreetSession, credits: int) -> void:
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_SHOP
	o.buy = PackedStringArray([K.rules.neutral_cards[0]])
	ss.c.offer = o
	ss.c.screen = BCampaignState.SCREEN_SAFE
	ss.c.credits = credits
	ss.c.street.unb_credits = 0


func _stash(ss: StreetSession) -> void:
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_EVENT
	ss.c.offer = o
	ss.c.screen = BCampaignState.SCREEN_EVENT


func test_a_shop_node_has_no_free_move() -> void:
	var ss: StreetSession = _street()
	ss.c.street.d_st = 1
	ss.c.street.street_no = 0
	var n := StreetNodeState.new()
	n.id = 9001
	n.type = StreetNodeState.T_SHOP
	n.layer = 1
	assert_true(ss.enter_node(n)["ok"])
	assert_false(ss.c.offer.free_ok, "tier 1, first street: the free move is gone from the rules")
	ss.c.credits = 0
	ss.c.street.unb_credits = 0
	var k: String = ss.c.offer.buy[0]
	assert_eq(ss.move("buy:" + k)["why"], StreetSession.WHY_CREDITS, "a card costs credits on every visit")


func test_the_upgrade_sticker_preview_equals_the_result() -> void:
	var ss: StreetSession = _street()
	var op: BOperativeState = ss.runner()
	var target: TakeoverCardState = ss.upgrade_targets(op)[0]
	var price: int = PriceRules.upgrade_sticker_price(op, K)
	assert_eq(price, PriceRules.upgrade_price(target, op, K), "the sticker's price is the existing upgrade rule")
	_shop(ss, price - 1)
	var why: Dictionary = ss.upgrade_sticker_why()
	assert_eq(why["why"], StreetSession.WHY_CREDITS, "short purse: refused with the price")
	assert_eq(why["price"], price)
	assert_eq(ss.move("upgrade:%d" % target.id)["why"], StreetSession.WHY_CREDITS, "the move agrees with the preview")
	assert_eq(target.up, 0)
	ss.c.credits = price + 5
	assert_true(ss.upgrade_sticker_why().is_empty(), "usable")
	assert_true(ss.shop_why("upgrade", "").is_empty(), "the shop's why for the bare sticker agrees")
	assert_true(ss.move("upgrade:%d" % target.id)["ok"])
	assert_eq(ss.c.credits, 5, "charged the previewed price, nothing free")
	assert_eq(target.up, 1, "upgraded at once")
	assert_eq(PriceRules.upgrade_sticker_price(op, K), price + K.lv("upgStep"), "the price rises per upgrade")


func test_the_sticker_takes_an_un_upgraded_sticker_only_and_a_target_is_needed() -> void:
	var ss: StreetSession = _street()
	var op: BOperativeState = ss.runner()
	_shop(ss, 999)
	assert_eq(ss.move("upgrade")["why"], StreetSession.WHY_NO_CARD, "no target, no move")
	var t: TakeoverCardState = ss.upgrade_targets(op)[0]
	t.up = 1
	assert_eq(ss.move("upgrade:%d" % t.id)["why"], StreetSession.WHY_MAX_UP, "an upgraded sticker cannot take it")
	assert_eq(ss.c.credits, 999)
	for x in op.deck:
		x.up = 1
	var why: Dictionary = ss.upgrade_sticker_why()
	assert_eq(why["why"], StreetSession.WHY_MAX_UP, "an all-upgraded deck: the sticker is unusable, with a why")
	assert_eq(why["rule"], "all_upgraded")
	assert_eq(ss.shop_why("upgrade", "")["rule"], "all_upgraded")


func test_the_stash_upgrade_is_free_one_pick_and_any_un_upgraded_sticker() -> void:
	var ss: StreetSession = _street()
	var op: BOperativeState = ss.runner()
	_stash(ss)
	ss.c.credits = 0
	assert_true(ss.stash_upgrade_why("").is_empty(), "offered while a sticker is un-upgraded")
	assert_eq(ss.move("upgrade2")["why"], StreetSession.WHY_UNKNOWN, "the page's two random payloads are gone")
	var t: TakeoverCardState = ss.upgrade_targets(op)[1]
	var before: int = ss.upgrade_targets(op).size()
	assert_true(ss.stash_upgrade_why(str(t.id)).is_empty(), "preview: legal")
	assert_true(ss.move("upgrade:%d" % t.id)["ok"])
	assert_eq(t.up, 1, "the picked sticker is upgraded")
	assert_eq(ss.upgrade_targets(op).size(), before - 1, "exactly one sticker")
	assert_eq(ss.c.credits, 0, "free")
	assert_eq(op.use_of(BOperativeState.USE_UP1), 0, "it does not raise the shop's upgrade price")
	assert_eq(ss.c.screen, BCampaignState.SCREEN_NETRUN, "one pick: the stash is done")


func test_the_stash_upgrade_refuses_an_upgraded_sticker_and_an_all_upgraded_deck() -> void:
	var ss: StreetSession = _street()
	var op: BOperativeState = ss.runner()
	_stash(ss)
	var t: TakeoverCardState = op.deck[0]
	t.up = 1
	var why: Dictionary = ss.stash_upgrade_why(str(t.id))
	assert_eq(why["why"], StreetSession.WHY_MAX_UP)
	assert_eq(ss.move("upgrade:%d" % t.id)["why"], StreetSession.WHY_MAX_UP, "the move agrees with the preview")
	assert_eq(ss.move("upgrade:99999")["why"], StreetSession.WHY_NO_CARD)
	for x in op.deck:
		x.up = 1
	assert_eq(ss.stash_upgrade_why("")["rule"], "all_upgraded")


func test_the_page_goldens_keep_their_free_move_and_payloads() -> void:
	TakeoverFightConfig.proto_replay = true
	var ss: StreetSession = _street()
	ss.c.street.d_st = 1
	ss.c.street.street_no = 0
	var n := StreetNodeState.new()
	n.id = 9002
	n.type = StreetNodeState.T_SHOP
	n.layer = 1
	assert_true(ss.enter_node(n)["ok"])
	assert_true(ss.c.offer.free_ok, "proto_replay: the recorded free move")


func test_a_seeded_replay_of_the_upgrade_moves_matches() -> void:
	var digests: Array = []
	for i in 2:
		var ss: StreetSession = _street()
		var op: BOperativeState = ss.runner()
		_shop(ss, 500)
		assert_true(ss.move("upgrade:%d" % ss.upgrade_targets(op)[0].id)["ok"])
		assert_true(ss.move("upgrade:%d" % ss.upgrade_targets(op)[0].id)["ok"])
		_stash(ss)
		assert_true(ss.move("upgrade:%d" % ss.upgrade_targets(op)[2].id)["ok"])
		digests.append(JSON.stringify(ss.digest()))
	assert_eq(digests[0], digests[1], "same snapshot + same moves = same state")
