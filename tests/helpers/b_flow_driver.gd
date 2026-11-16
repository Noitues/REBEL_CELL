extends RefCounted
## Campaign B flow driver (S8a): a plain no-LLM policy that picks the next move id of a BCampaignSession from what
## the screens show (the same facts the views read). Tests and the capture tool feed its moves through the views'
## intents, so the screens are what plays the campaign. Fights: the program whose play gives the best END TURN
## forecast (owned after, then health after), else COMMIT; rewards: the first program and implant; shops: leave.


## The next move id for session `gs` ("" = no idea: the screen is not one S8a plays).
static func next_move(gs: BCampaignSession) -> String:
	var c: BCampaignState = gs.c
	match c.screen:
		BCampaignState.SCREEN_OPS:
			if c.pick.size() < BCampaignSession.PICK_N:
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
			return ""
		BCampaignState.SCREEN_NETRUN:
			var nx: Array[StreetNodeState] = c.street.next_nodes()
			for n in nx:
				if not n.is_elite():
					return "go:%d" % n.id
			return "go:%d" % nx[0].id if not nx.is_empty() else ""
		BCampaignState.SCREEN_FIGHT:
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
		BCampaignState.SCREEN_SAFE:
			return "leave"
		BCampaignState.SCREEN_EVENT:
			if c.street.hp < c.street.max_hp:
				return "heal"
			return "implant" if c.offer.imp != "" else "upgrade2"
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
