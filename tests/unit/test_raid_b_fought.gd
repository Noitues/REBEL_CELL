extends GutTest
## A finished raid as one input of the campaign (`RaidBFought`): the campaign plays it again from what the player did and comes to the same end.

var _g: BCampaignSession
var _reads: RaidBCampaign
var _last: int = RaidBNextCheck.RULES.last_kind


func before_each() -> void:
	_g = _campaign()
	_reads = RaidBCampaign.in_the_city()


## A campaign that holds two sites, and the raid of the first Heat mark waits.
func _campaign() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(2)
	for i in g.pick_n():
		g.move("op:%s" % g.c.cand[i].cls)
	g.move("start")
	for id: String in ["C1", "D1"]:
		g.c.claim_seq += 1
		g.c.site(id)["state"] = "claimed"
		g.c.site(id)["claimedAt"] = g.c.claim_seq
	g.heat_add(30)
	g.maybe_raid()
	return g


## The raid that waits, played to its end: [the raid, its moves, how the campaign stood before].
func _played() -> Array:
	var now := _reads.waiting(_g, _last)
	var next := RaidBNext.new(RaidBFought.ground())
	var raid := RaidB.open(next.order(next.ground.the_city(), now.stand, now.kind, now.hard), next.ground, RaidBJudge.RULES)
	var moves := RaidBPlayer.play(raid)
	assert_eq(raid.state.phase, RaidBState.Phase.DONE, "the player came to the end")
	return [raid, moves, now]


func _as_move(moves: Array) -> String:
	return "%s:%s" % [RaidBFought.MOVE, JSON.stringify(moves)]


## What the raid changed, as text.
func _told(g: BCampaignSession) -> String:
	return var_to_str([g.digest(), RaidBScout._values(g.c.raid_b), g.c.lost_ops, g.c.rctx])


func test_the_campaign_plays_it_again_and_goes_on() -> void:
	var played := _played()
	var now: RaidBWaiting = played[2]
	var next := RaidBNext.new(RaidBFought.ground())
	var after := RaidBAfter.close(next, load(RaidBAfterData.CONFIG_PATH) as RaidBAfterData, now.stand, (played[0] as RaidB).state)
	var heat := _g.c.heat
	assert_eq(_g.move(_as_move(played[1])), {"ok": true})
	assert_eq(_g.c.raid_b.raids, 1)
	assert_eq(_g.c.raid_b.hq, after.stand.hq)
	assert_eq(_g.c.raid_b.held, after.stand.held)
	assert_eq(_reads.held(_g.c), after.stand.held)
	assert_eq(_g.c.heat, heat)
	assert_eq(_g.c.screen, BCampaignState.SCREEN_MAP)
	assert_eq(_g.c.rctx, {}, "it is fought")
	assert_null(_reads.waiting(_g, _last))
	assert_eq(_g.c.raids.size(), 1, "and counted")
	var rec: Dictionary = _g.c.raids[0]
	assert_eq([rec["grade"], rec["hq0"], rec["hqAfter"]], [RaidBCampaign.grade_of(after), _campaign().c.hq_hp, _g.c.hq_hp])
	assert_eq(rec["sitesLost"].size(), after.lost.size())
	assert_eq(_g.c.doc_held, 1 if after.result.clean else 0)
	var again := _campaign()
	again.move(_as_move(played[1]))
	assert_eq(_told(again), _told(_g), "the same moves, the same campaign")


func test_a_ghost_chooses_the_side_street_and_the_campaign_repeats_it() -> void:
	for o in _g.c.crew:
		o.wheel["core"] = "W_GHOST"
	var now := _reads.waiting(_g, _last)
	var next := RaidBNext.new(RaidBFought.ground())
	var order := next.order(next.ground.the_city(), now.stand, now.kind, now.hard)
	order.bought_traps = PackedStringArray(["ORDERS"])
	var raid := RaidB.open(order, next.ground, RaidBJudge.RULES)
	var moves: Array[Dictionary] = []
	while raid.state.phase == RaidBState.Phase.CREW:
		moves.append(RaidBPlayer._next(raid))
		assert_eq(RaidBInput.act(raid, moves.back())[1], "")
	var at := -1
	for n in raid.state.map.city_corner.size():
		if raid.trap(n, "ORDERS") != "":
			continue
		if RaidBShapes.side(raid.state, RaidBTraps.at(raid.state, n)) >= 0 and RaidBShapes.sides(raid.state, n).size() > 1:
			at = n
			break
		raid.undo()
	assert_gt(at, -1, "a corner with two side streets")
	var other := RaidBShapes.sides(raid.state, at)[1]
	assert_ne(RaidBShapes.side(raid.state, RaidBTraps.at(raid.state, at)), other)
	var aim := {"do": "aim", "corner": at, "to": other}
	assert_eq(RaidBInput.act(raid, aim), ["aimed", ""])
	assert_eq(RaidBShapes.side(raid.state, RaidBTraps.at(raid.state, at)), other)
	assert_ne(RaidBInput.act(raid, {"do": "aim", "corner": at, "to": at})[1], "", "not to itself")
	moves.append_array([{"do": "trap", "corner": at, "kind": "ORDERS"}, aim] as Array[Dictionary])
	var again := RaidB.open(order, next.ground, RaidBJudge.RULES)
	assert_eq(RaidBInput.replay(again, RaidBFought.moves_of(JSON.stringify(moves))), "")
	assert_eq(RaidBShapes.side(again.state, RaidBTraps.at(again.state, at)), other, "read from a file, it is the same")


func test_a_kept_work_stays_and_only_one_that_was_offered() -> void:
	var played := _played()
	var raid: RaidB = played[0]
	var now: RaidBWaiting = played[2]
	var next := RaidBNext.new(RaidBFought.ground())
	var numbers := load(RaidBAfterData.CONFIG_PATH) as RaidBAfterData
	var after := RaidBAfter.close(next, numbers, now.stand, raid.state)
	var then := _reads.following(_g, _last)
	var keep := RaidBKeep.new(next.ground, numbers, RaidBJudge.RULES, after, next.order(next.ground.the_city(), after.stand, then.kind, then.hard), 0, raid.state.map)
	assert_gt(keep.offers.size(), 0, "this raid had a play worth keeping")
	var before := _told(_g)
	assert_false(_g.move(_as_move(played[1] + [{"do": "keep", "work": {"kind": "NONE", "e": 1}}]))["ok"])
	var work := keep.offers[0].at
	assert_eq(_g.move(_as_move(played[1] + [{"do": "keep", "work": work}, {"do": "nothing"}])), {"ok": true})
	assert_ne(_told(_g), before)
	assert_eq(_g.c.raid_b.lasting.back()["kind"], work["kind"])
	assert_eq(RaidBBuild.is_same_spot(_g.c.raid_b.lasting.back(), work), true)


func test_what_is_no_finished_raid_changes_nothing() -> void:
	var moves: Array = _played()[1]
	var was := [_g.c.screen, _g.c.credits, _g.c.hq_hp, _g.c.crew.size(), _g.c.rctx.duplicate(true)]
	for no: Array in [[], moves.slice(0, -1), [{"do": "fly"}]]:
		assert_false(_g.move(_as_move(no))["ok"])
	assert_false(_g.move(RaidBFought.MOVE + ":not a list")["ok"])
	assert_eq([_g.c.screen, _g.c.credits, _g.c.hq_hp, _g.c.crew.size(), _g.c.rctx], was)
	assert_null(_g.c.raid_b)
	_g.move(_as_move(moves))
	assert_false(_g.move(_as_move(moves))["ok"], "no second time")


func test_a_raid_is_held_when_everything_was_burned() -> void:
	var after := RaidBAftermath.new()
	after.stand = RaidBStand.new()
	after.result = RaidBResult.new()
	after.lost = PackedInt32Array([4])
	after.stand.hq = 60
	assert_eq(RaidBCampaign.grade_of(after), BCampaignRaid.GRADE_REACHED)
	after.result.clean = true
	assert_eq(RaidBCampaign.grade_of(after), BCampaignRaid.GRADE_HELD, "the site is lost in every raid")
	after.stand.hq = 0
	assert_eq(RaidBCampaign.grade_of(after), BCampaignRaid.GRADE_OVERRUN)


func test_worked_out_beside_the_picture_it_is_the_same_campaign() -> void:
	var played := _played()
	var moves := RaidBFought.moves_of(JSON.stringify(played[1]))
	var was := _told(_g)
	RaidBFought.look_ahead(_g, moves)
	assert_eq(_told(_g), was, "asking changes nothing")
	var ahead := _g.raid_beside
	assert_true(ahead.is_busy())
	assert_true(_g.move(_as_move(played[1]))["ok"])
	assert_false(ahead.is_busy(), "the answer was taken")
	assert_null(_g.raid_beside)
	var plain := _campaign()
	assert_true(plain.move(_as_move(played[1]))["ok"])
	assert_eq(_told(_g), _told(plain))


func test_what_was_worked_out_for_other_moves_does_not_count() -> void:
	var played := _played()
	RaidBFought.look_ahead(_g, RaidBFought.moves_of(JSON.stringify(played[1].slice(0, -1))))
	assert_true(_g.move(_as_move(played[1]))["ok"], "not the answer to the raid that was not over")
	var plain := _campaign()
	plain.move(_as_move(played[1]))
	assert_eq(_told(_g), _told(plain))


func test_to_quit_while_it_is_worked_out_loses_nothing() -> void:
	var played := _played()
	_g.raid_left = {"moves": JSON.stringify(played[1]), "asked": false}
	var saved := BCampaignSave.to_text(BCampaignSave.save(_g))
	RaidBFought.look_ahead(_g, RaidBFought.moves_of(JSON.stringify(played[1])))
	assert_eq(BCampaignSave.to_text(BCampaignSave.save(_g)), saved, "what is being worked out is in no save, and decides nothing yet")
	assert_true(_reads.waiting(_g, _last) != null, "the raid still waits")
	var ahead: WeakRef = weakref(_g.raid_beside)
	assert_true((ahead.get_ref() as RaidBAside).is_busy())
	_g = null  # the game is left in the middle of it
	assert_null(ahead.get_ref(), "nothing of it stays behind")
	var left: Dictionary = (BCampaignSave.from_text(saved) as Dictionary)["raid_left"]
	var again := _campaign()
	assert_true(again.move("%s:%s" % [RaidBFought.MOVE, left["moves"]])["ok"], "what was kept is the whole raid")
	var plain := _campaign()
	plain.move(_as_move(played[1]))
	assert_eq(_told(again), _told(plain))
