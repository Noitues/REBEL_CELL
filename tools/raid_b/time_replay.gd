extends SceneTree
## Measures what a played raid costs when a save is loaded: ten late raids on a full board, each played again as the campaign's input (`RaidBFought`).
## godot --headless --path . -s tools/raid_b/time_replay.gd [-- <raids> [keep]]     keep: after every raid its best play stays

const SITES: Array[String] = ["A1", "B1", "C1", "D1", "E1", "A2", "B2", "C2"]
const CREW := 6


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var raids := args[0].to_int() if not args.is_empty() else 10
	var g := BCampaignSession.new_campaign(2)
	for i in g.pick_n():
		g.move("op:%s" % g.c.cand[i].cls)
	g.move("start")
	while g.c.crew.size() < CREW:
		g.add_op(g.c.crew[0].cls, g.c.crew[0].copy())
		g.c.crew.back().cs = "OP%d" % g.c.crew.size()
	var began := Time.get_ticks_usec()
	var ground := RaidBFought.ground()
	print("the city's ground, once: %d ms" % _since(began))
	var reads := RaidBCampaign.in_the_city()
	var next := RaidBNext.new(ground)
	var w := ground.the_city()
	var last := next.rules.last_kind
	var rules := load(RaidBData.CONFIG_PATH) as RaidBData
	var whole := 0
	for n in raids:
		_ready_again(g)
		var now := reads.waiting(g, last)
		began = Time.get_ticks_usec()
		var order := next.order(w, now.stand, now.kind, now.hard)
		var streets := _since(began)
		if order == null:
			print("raid %d: no way leads to us" % (n + 1))
			break
		var raid := RaidB.open(order, ground, rules)
		var moves := RaidBPlayer.play(raid)
		var again := RaidB.open(order, ground, rules)
		began = Time.get_ticks_usec()
		RaidBInput.replay(again, moves)
		var played := _since(began)
		began = Time.get_ticks_usec()
		if args.size() > 1:
			moves.append_array(_kept(g, next, raid, now, reads))
			began = Time.get_ticks_usec()
		var answer := g.move("%s:%s" % [RaidBFought.MOVE, JSON.stringify(moves)])
		var all := _since(began)
		whole += all
		print("raid %d, kind %d, %d sites, %d moves: %d ms (its streets %d, its moves %d, the rest is the raid after it and what may stay) %s" % [n + 1, now.kind,
			now.stand.held.size(), moves.size(), all, streets, played, "" if answer["ok"] else answer["why"]])
	print("all: %d ms" % whole)
	quit()


## Its best play stays, if there is one.
func _kept(g: BCampaignSession, next: RaidBNext, raid: RaidB, now: RaidBWaiting, reads: RaidBCampaign) -> Array[Dictionary]:
	var numbers := load(RaidBAfterData.CONFIG_PATH) as RaidBAfterData
	var after := RaidBAfter.close(next, numbers, now.stand, raid.state, now.is_extra)
	if after.is_over():
		return []
	var then := reads.following(g, next.rules.last_kind)
	var order := next.order(next.ground.the_city(), after.stand, then.kind, then.hard)
	var keep := RaidBKeep.new(next.ground, numbers, raid.state.rules, after, order, 0, raid.state.map)
	return [] if keep.offers.is_empty() else [{"do": RaidBVerdict.KEEP, "work": keep.offers[0].at}]


## The sites are ours again, our HQ is whole, and the last kind of raid is called.
func _ready_again(g: BCampaignSession) -> void:
	for id in SITES:
		var s := g.c.site(id)
		if not s.is_empty() and s["state"] != "claimed":
			g.c.claim_seq += 1
			s["state"] = "claimed"
			s["claimedAt"] = g.c.claim_seq
	g.c.hq_hp = g.c.hq_max
	if g.c.raid_b != null:
		g.c.raid_b.hq = RaidBCampaign.WHOLE
	g.c.raid_q.clear()
	g.c.rctx = {}
	g.c.screen = BCampaignState.SCREEN_MAP
	g.c.boss_retry = {"n": 1, "pend": true, "heat0": -1, "held": 0}
	g.maybe_raid()


func _since(began: int) -> int:
	return (Time.get_ticks_usec() - began) / 1000
