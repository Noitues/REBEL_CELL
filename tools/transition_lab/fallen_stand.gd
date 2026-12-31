class_name FallenStand
extends RefCounted
## A campaign whose HQ falls in the raid that waits: a few places are ours, the hardest raid comes, our HQ has next to nothing left, and nobody lays
## anything in their way. For labs and tests.

const SEED := 2
const SITES := 3


## The campaign, with its last raid called.
static func campaign() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(SEED)
	g.guided_first = false
	for i in g.pick_n():
		g.move("op:%s" % g.c.cand[0].cls)
	g.move("start")
	for i in SITES:
		var facts := BCityPage.facts_of(g)
		g.move(facts.run_move(facts.model.places()[0], facts.model.at_hand()[0]))
		g.claim_site(g.c.site(String(g.c.district["site"])), g.c.street)
		g.to_city(true)
	g.c.hq_hp = 1
	for lever in g.cr.heat_mark_levers:
		g.c.raid_q.clear()
		g.heat_add(g.K.lv(lever) - g.c.heat)
	g.maybe_raid()
	return g


## Lets the raid of `page` come without lifting a hand: one step more, if the board waits for one.
static func watch(page: BCityPage) -> void:
	var trip := page.raid.trip if page.raid != null else null
	if trip == null or trip.board == null:
		return
	var now := trip.live
	if not now.is_busy() and not now.is_running() and now.after.is_ready():
		match now.raid.state.phase:
			RaidBState.Phase.CREW:
				now.play(RaidLivePlayer.next(now))
			RaidBState.Phase.STAY:
				now.play({"do": "stay", "yes": false})
			_:
				now.play({"do": "step"})
