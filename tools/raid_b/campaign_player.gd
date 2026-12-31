extends BCampaignBot
## The bot of `campaigns.gd`: `BCampaignBot`, but a raid that waits is played, not called off.

var raids: Array[Dictionary] = []
## So often it plays a raid before it hands over the best: about what somebody reaches who knows the game.
var tries := 40


## The campaign `number` to its end, with or without raid upgrades: how it ended, and each raid.
func campaign(number: int, upgrades: bool) -> Dictionary:
	enable()
	gs = BCampaignSession.new_campaign(number, null, null, BCitySource.maker(), true, fight)
	gs.old_raid_out = upgrades
	while moves_played < MAX_MOVES and gs.c.screen != BCampaignState.SCREEN_END and failure == "":
		var raid := gs.c.screen == BCampaignState.SCREEN_BRIEF and RaidBCampaign.in_the_city().waiting(gs, RaidBFought.ground().rules.last_kind) != null
		var move := _raid() if raid else next_move("")
		var got := gs.move(move) if move != "" else {"ok": false}
		if not got["ok"]:
			failure = "%s on %s: %s" % [move.left(80), gs.c.screen, got]
		elif raid:
			raids[-1]["heat"] = gs.c.heat
			raids[-1]["sites"] = gs.c.sites.filter(func(q: Dictionary) -> bool: return q["state"] == "claimed").size()
		moves_played += 1
	return {"won": gs.c.result == "won", "end": gs.c.end_kind, "failure": failure, "moves": moves_played, "hq": gs.c.hq_hp, "raids": raids}


## The pilot's own move; it calls off a raid that is on its way, so it does not hear of one.
func next_move(state: String) -> String:
	var coming := gs.c.raid_q.duplicate()
	gs.c.raid_q.clear()
	var move := super(state)
	gs.c.raid_q.assign(coming)
	return move


## The waiting raid, opened as the campaign opens it, and played.
func _raid() -> String:
	var next := RaidBNext.new(RaidBFought.ground())
	var now := RaidBCampaign.in_the_city().waiting(gs, next.rules.last_kind)
	var order := next.order(RaidBFought.city(), now.stand, now.kind, now.hard)
	if order == null:
		failure = "no way leads to us"
		return ""
	RaidBShop.hand_over(now.stand, order)
	var rules := load(RaidBData.CONFIG_PATH) as RaidBData
	var best := RaidWinner.new()
	best.search(order, RaidBFought.ground(), rules, tries)
	var raid := RaidB.open(order, RaidBFought.ground(), rules)
	failure = RaidBInput.replay(raid, best.moves)
	if raid.state.result == null:
		failure = "a raid that does not end"
		return ""
	raids.append({"kind": now.kind, "hard": now.hard, "band": raid.state.result.band, "clean": raid.state.result.clean, "cost": raid.state.result.cost, "left": raid.state.result.left, "caught": raid.state.result.gone, "held": raid.state.order.held.size(), "upgrades": Array(order.upgrades)})
	return "%s:%s" % [RaidBFought.MOVE, JSON.stringify(best.moves)]
