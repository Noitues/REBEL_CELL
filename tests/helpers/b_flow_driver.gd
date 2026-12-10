extends RefCounted

const FwPilot := preload("res://tests/integration/test_fwb9_street_run.gd")
## Campaign B flow driver (S8a): a plain no-LLM policy that picks the next move id of a BCampaignSession from what
## the screens show (the same facts the views read). Tests and the capture tool feed its moves through the views'
## intents, so the screens are what plays the campaign. Fights: the program whose play gives the best END TURN
## forecast (owned after, then health after), else COMMIT; rewards: the first program and implant; shops: leave.


## The next move id for session `gs` ("" = no idea: the screen is not one S8a plays).
static func next_move(gs: BCampaignSession) -> String:
	var c: BCampaignState = gs.c
	match c.screen:
		BCampaignState.SCREEN_OPS:
			if c.pick.size() < gs.pick_n():
				for o in c.cand:
					if not c.pick.has(o.cls):
						return "op:" + o.cls
			return "start"
		BCampaignState.SCREEN_MAP:
			if not c.adv.is_empty():
				return "advance:no"
			for s in c.sites:
				for o in c.crew:
					if gs.site_why(String(s["id"]), o.id).is_empty():
						return "site:%s@%d" % [s["id"], o.id]
			return _station_move(gs)
		BCampaignState.SCREEN_NETRUN:
			var nx: Array[StreetNodeState] = c.street.next_nodes()
			for n in nx:
				if not n.is_elite():
					return "go:%d" % n.id
			return "go:%d" % nx[0].id if not nx.is_empty() else ""
		BCampaignState.SCREEN_FIGHT:
			if gs.ss != null and gs.ss.fw != null:  # FWB32: four-wedge is the shipped street fight
				return FwStreetAdapter.MOVE_CONTINUE if gs.ss.fw.is_over() else FwPilot.greedy_move(gs.ss.fw)
			return fight_move(gs.ss.fs)
		BCampaignState.SCREEN_REWARD:
			var o: StreetOfferState = c.offer
			if o.kind == StreetOfferState.K_LOST:
				return "continue"
			if not o.card_taken:
				return "card:" + (o.cards[0] if not o.cards.is_empty() else "skip")
			if not o.imp_taken and not o.imps.is_empty():
				return "imp:" + o.imps[0]
			if not o.uq.is_empty() and not bool(o.uq["done"]):
				return "uniq:skip"
			return "continue"
		BCampaignState.SCREEN_NRWARD:
			return "nr:skip"  # PRS1: the policy takes nothing from the netrun-complete page
		BCampaignState.SCREEN_SAFE:
			return "leave"
		BCampaignState.SCREEN_EVENT:
			if c.offer.ev_new:
				return "ev:%s" % EventRules.LEAVE  # SY32 (C8): a data event is a page of option rows, left with ev:leave
			if c.street.hp < c.street.max_hp:
				return "heal"
			if c.offer.imp != "":
				return "implant"
			if TakeoverFightConfig.proto_replay:
				return "upgrade2"  # the page goldens' stash
			var targets: Array = gs.ss.upgrade_targets(gs.ss.runner())  # PTU1 ST2: the stash's UPGRADE sticker, the player's pick
			return "upgrade:%d" % (targets[0] as TakeoverCardState).id if not targets.is_empty() else "leave"  # SLV1: a stash with nothing to take is left
	return ""


## DE1: no operative can launch where it stands (stationed cells deep in claimed territory reach only the sites next to
## their own station): a re-station move. The free fall back to HQ first (from HQ the tier 1 sites are in reach), else a
## move to a claimed site that borders an open one (Heat, credits or free: whichever the rules allow).
static func _station_move(gs: BCampaignSession) -> String:
	var c: BCampaignState = gs.c
	for o in c.crew:
		if c.station_of(o.id) != BCampaignState.HQ and gs.station_why(o, BCampaignState.HQ, "free").is_empty():
			return "station:%d@%s:free" % [o.id, BCampaignState.HQ]
	for o in c.crew:
		for id in gs.claimed_ids():
			var open_next: bool = false
			for n in gs.nbr_ids(String(id)):
				if gs.site_state(c.site(String(n))) == "open":
					open_next = true
			if not open_next:
				continue
			for pay in ["free", "heat", "cr"]:
				if gs.station_why(o, String(id), pay).is_empty():
					return "station:%d@%s:%s" % [o.id, id, pay]
	return ""


## The best play of fight session `live` (probed on a copy) by the END TURN forecast ("end" when no program helps; "continue" once over).
static func fight_move(live: TakeoverSession) -> String:
	var fs: TakeoverSession = TakeoverSession.make(live.s.copy(), live.C)
	if fs.s.outcome != "":
		return "continue"
	var base: Dictionary = TakeoverForecast.of(fs.s, fs.C)
	var best: String = "end"
	var best_v: int = _score(base) - 1
	for hi in fs.s.deck.hand.size():
		var card: TakeoverCardState = fs.s.deck.hand[hi]
		if not fs.why_not(card).is_empty():
			continue
		var d: BCardData = fs.C.card(card.k)
		var tg: Array = []
		if TakeoverSession.TARGETED.has(d.target):
			for i in fs.s.segs.size():
				if fs.can_target(card, i):
					tg.append("@%d" % i)
		elif d.target == TakeoverSession.T_DIR:
			tg = ["@+1", "@-1"]
		else:
			tg = [""]
		for t in tg:
			var m: String = "play:%d%s" % [hi, t]
			if not fs.apply_move(m):
				continue
			var f: Dictionary = TakeoverForecast.of(fs.s, fs.C)
			var v: int = 100000 if fs.s.outcome == "won" else _score(f)
			fs.undo()
			if v > best_v:
				best_v = v
				best = m
	return best


static func _score(f: Dictionary) -> int:
	return int(f["owned_after"]) * 100 + int(f["hp_after"])
