class_name RaidWaiting
extends RefCounted
## The raid that waits in a campaign, opened in the rules alone as the game opens it (`RaidOfCampaign`), and what was done in it before it was left.


static func open(gs: BCampaignSession) -> RaidB:
	var ground := RaidBFought.ground()
	var next := RaidBNext.new(ground)
	var now := RaidBCampaign.in_the_city().waiting(gs, next.rules.last_kind)
	var order := next.order(RaidBFought.city(), now.stand, now.kind, now.hard)
	RaidBShop.hand_over(now.stand, order)
	return RaidB.open(order, ground, load(RaidBData.CONFIG_PATH) as RaidBData)


## Does `move` and adds it to `done`; "" or why not.
static func act(raid: RaidB, move: Dictionary, done: Array[Dictionary]) -> String:
	var q := RaidBInput.act(raid, move)
	if q.is_empty() or q[1] != "":
		return "unknown" if q.is_empty() else String(q[1])
	done.append(move)
	return ""


## On to its end with nothing more laid and nobody staying behind; "" or why not.
static func finish(raid: RaidB, done: Array[Dictionary]) -> String:
	while raid.state.phase != RaidBState.Phase.DONE:
		var move := {}
		match raid.state.phase:
			RaidBState.Phase.PLAN:
				move = {"do": "start"}
			RaidBState.Phase.RUN:
				move = {"do": "step"}
			RaidBState.Phase.STAY:
				move = {"do": "stay", "yes": false}
			_:
				return "somebody has no post"
		var why := act(raid, move, done)
		if why != "":
			return why
	return ""
