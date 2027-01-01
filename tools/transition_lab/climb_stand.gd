class_name ClimbStand
extends RefCounted
## Puts a campaign of the real game on a step of the run at their HQ, for labs and tests: the run is begun by the pilot (`BJumpDriver`), then taken along
## its own links to where it is wanted. Dev tool.


## A campaign whose run at their HQ stands before its first choice.
static func campaign() -> BCampaignSession:
	var pilot := BJumpDriver.new()
	pilot.gs = BJumpDriver.reach(BJumpDriver.HQ_READY)
	while pilot.gs.c.screen != BCampaignState.SCREEN_NETRUN:
		pilot.gs.move(pilot.next_move(BJumpDriver.CAMPAIGN_BOSS))
	return pilot.gs


## The run of `gs` has gone through its first `steps` rooms, and stands before the next choice.
static func put(gs: BCampaignSession, steps: int) -> void:
	var st: StreetState = gs.c.street
	st.pos = -1
	st.path = []
	for i in steps:
		var next := st.next_nodes()
		st.pos = next[(i / 2) % next.size()].id
		st.path.append(st.pos)
	st.cur = st.pos
	gs.c.screen = BCampaignState.SCREEN_NETRUN
