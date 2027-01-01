extends GutTest
## SLV1: the stash's `leave` move. Legal only when heal, implant and upgrade are all refused (the soft lock: full health, no
## implant, every sticker upgraded); refused with a named why otherwise. Preview (stash_leave_why) == result (the move);
## a seeded replay matches.

const Gen := preload("res://tests/unit/test_street_generator.gd")
const FIX := "res://tests/fixtures/b_street/streets_seed3.json"

var K: TakeoverContent = null
var snap: Dictionary = {}


func before_all() -> void:
	K = TakeoverContent.shared()
	snap = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]


func _street() -> StreetSession:
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	var ss := StreetSession.make(c, K)
	var d := StreetState.new()
	d.d_st = int(snap["district"]["st"])
	d.d_seed = int(snap["district"]["seed"])
	d.name = String(snap["district"]["name"])
	ss.start(d, int(snap["runner"]), StreetSession.gen_options(snap, K))
	return ss


func _stash(ss: StreetSession, imp: String) -> void:
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_EVENT
	o.imp = imp
	ss.c.offer = o
	ss.c.screen = BCampaignState.SCREEN_EVENT


func _soft_lock(ss: StreetSession) -> void:
	_stash(ss, "")
	ss.c.street.hp = ss.c.street.max_hp
	for x in ss.runner().deck:
		x.up = 1


func test_the_soft_lock_state_reaches_the_next_floor_through_leave() -> void:
	var ss: StreetSession = _street()
	_soft_lock(ss)
	assert_true(ss.stash_leave_why().is_empty(), "preview: legal")
	assert_eq(ss.move("heal")["why"], StreetSession.WHY_FULL, "no other move exists")
	assert_eq(ss.move("implant")["why"], StreetSession.WHY_NO_IMPLANT)
	assert_false(ss.move("upgrade")["ok"])
	assert_true(ss.move("leave")["ok"], "the result agrees with the preview")
	assert_eq(ss.c.screen, BCampaignState.SCREEN_NETRUN, "next_floor: back to the street")
	assert_null(ss.c.offer)


func test_leave_is_refused_while_any_option_is_legal() -> void:
	var ss: StreetSession = _street()
	_soft_lock(ss)
	ss.c.street.hp = ss.c.street.max_hp - 1  # heal legal
	var w: Dictionary = ss.stash_leave_why()
	assert_eq(w["why"], StreetSession.WHY_STASH_OFFERS)
	assert_eq(w["option"], "heal")
	assert_eq(ss.move("leave")["why"], StreetSession.WHY_STASH_OFFERS, "the move agrees with the preview")
	assert_eq(ss.c.screen, BCampaignState.SCREEN_EVENT, "a refused leave changes nothing")
	ss.c.street.hp = ss.c.street.max_hp
	ss.c.offer.imp = ss.K.implants.keys()[0]  # implant legal
	assert_eq(ss.stash_leave_why()["option"], "implant")
	assert_false(ss.move("leave")["ok"])
	ss.c.offer.imp = ""
	ss.runner().deck[0].up = 0  # upgrade legal
	assert_eq(ss.stash_leave_why()["option"], "upgrade")
	assert_eq(ss.move("leave")["why"], StreetSession.WHY_STASH_OFFERS)
	assert_eq(ss.c.screen, BCampaignState.SCREEN_EVENT)


func test_a_seeded_replay_matches() -> void:
	var digests: Array[String] = []
	for _i in 2:
		var ss: StreetSession = _street()
		_soft_lock(ss)
		ss.move("leave")
		digests.append(JSON.stringify(ss.digest()))
	assert_eq(digests[0], digests[1])
