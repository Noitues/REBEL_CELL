class_name BCampaignBot
extends BJumpDriver
## BOT1 (designer 2026-12-01): the jump pilot that also answers the G1-G4 choices, so a campaign at the shipped levers (wheel2, scope2,
## assist2) runs from the start to an end screen. Mirrors the prototype page's bot (campaign_auto.html CMP_BOT), ties by IdSort / lowest
## index. The extra choices are asked only when they are pending (a doctrine offer, a MENDER repair, a SUPPLY LINES page, a bench assist
## with a target), and none is pending at lever 0, so a lever 0 run plays the pilot's moves unchanged. Fights are still passed with dev:win
## (bots are not in the recorded games); a bench assist is used first, as the page's botAssistFight does.
##   - mend:W        when c.mend_q > 0: the lowest cracked wedge (page `mend:` + rootDmg[0]; the port keeps root_dmg sorted ascending).
##   - doc:pick:I@W  when a doctrine offer waits: the first offered sticker in BOT_DOC order, on the lowest free uncracked wedge (else the
##                   lowest free).
##   - ev:OPTION[:CARD]  on a data event (SY32, page evBot): scrub at Heat 40+, pry with 20+ credits, buy with 30+, sell above 14 cards, a
##                   dirty job at low Heat and credits, else leave.
##   - raid_up:ID[@DROP]  when raid upgrades were won: the first on offer, for the oldest one we carry when there is no room.
##   - holster:      the default (first payload by id) is kept: no move.
##   - SUPPLY LINES: one reroll when credits allow, then the first offered card by id (page: best card score; the port has no TKB score).
##   - assist:OID@W  each bench assist with a target, on the wedge whose position scores best after it (our wedge hp minus the corp's,
##                   TakeoverAssist.forecast state), ties to the lowest wedge.

const BOT_DOC: Array[String] = ["b_cell_doctrine_open_source", "b_cell_doctrine_ghost", "b_cell_doctrine_hardline", "b_cell_doctrine_entrench",
	"b_cell_doctrine_discipline", "b_cell_doctrine_scorched", "b_cell_doctrine_leak", "b_cell_doctrine_early_warning",
	"b_cell_doctrine_supply_lines", "b_cell_doctrine_deep_bench", "b_cell_doctrine_safehouse", "b_cell_doctrine_black_budget"]
const SEED_DEFAULT := 2

## Choice counters of the run (what the bot answered), by kind.
var taken: Dictionary = {}
var moves_played: int = 0
## SY34 (BOSS1b): how many boss fights the bot loses on purpose (dev:lose) before it plays on; the retry raid that follows a boss
## loss is played with round / continue moves (the raid is not decided by the bot: whatever the planning leaves).
var lose_boss: int = 0
var boss_lost: int = 0


## Plays a new campaign of `p_seed` to an end screen. {end, kind, moves, taken, failure}; `end` false when it stalled (failure says where).
func play(p_seed: int = SEED_DEFAULT, levers: Dictionary = {}, city_maker: Callable = Callable()) -> Dictionary:
	enable()
	gs = BCampaignSession.new_campaign(p_seed, null, null, city_maker, true, fight)
	if not levers.is_empty():
		gs.apply_levers(levers)
	taken = {}
	boss_lost = 0
	moves_played = 0
	while moves_played < MAX_MOVES and gs.c.screen != BCampaignState.SCREEN_END:
		var m: String = next_move("")
		if m == "":
			if failure == "":
				failure = "no move on screen '%s'" % gs.c.screen
			break
		var r: Dictionary = gs.move(m)
		if not bool(r["ok"]):
			failure = "move '%s' refused on '%s': %s" % [m, gs.c.screen, str(r)]
			break
		moves_played += 1
	var done: bool = gs.c.screen == BCampaignState.SCREEN_END
	if not done and failure == "":
		failure = "move limit reached on screen '%s'" % gs.c.screen
	return {"end": done, "kind": gs.c.end_kind, "won": gs.c.result == "won", "moves": moves_played, "taken": taken.duplicate(), "failure": failure}


## The pending G1-G4 choice first, else the pilot's own move.
func next_move(state: String) -> String:
	var m: String = _choice_move()
	if m != "":
		return m
	return super.next_move(state)


func _count(kind: String) -> void:
	taken[kind] = int(taken.get(kind, 0)) + 1


func _choice_move() -> String:
	var c: BCampaignState = gs.c
	if BCampaignSession.DOC_SCREENS.has(c.screen):
		if c.w2 != 0 and gs.cell.on() and c.mend_q > 0 and not c.root_dmg.is_empty() and gs.cell.mend_why(str(c.root_dmg[0])) == "":
			_count("mend")
			return "%s:%d" % [BCampaignSession.MEND_MOVE, c.root_dmg[0]]
		if gs.cell.on() and not c.doc_offer.is_empty():
			var mv: String = _doc_move()
			if mv != "":
				_count("doc")
				return mv
	if RaidBGains.SCREENS.has(c.screen):
		var ups := RaidBGains.offer(gs)
		if not ups.is_empty():
			_count("raid_up")
			return RaidBGains.move_of(ups[0]["id"], RaidBGains.carried(gs)[0]["id"] if ups[0]["full"] else "")
	if c.screen == BCampaignState.SCREEN_NRWARD and gs.K.lv("assist2") != 0:
		return _nr_op_move()
	if c.screen == BCampaignState.SCREEN_REWARD and c.offer != null and c.offer.supply and not c.offer.card_taken:
		return _supply_move()
	if c.screen == BCampaignState.SCREEN_EVENT and c.offer != null and c.offer.ev_new:  # SY32 (C8, page evBot)
		_count("ev")
		return EventRules.bot_move(gs.ss)
	if c.screen == BCampaignState.SCREEN_FIGHT and _fight_on() and boss_lost < lose_boss and c.street != null \
			and c.street.node(c.street.cur).type == StreetNodeState.T_BOSS and gs.K.lv("boss1Camp") > 0:
		boss_lost += 1
		_count("boss_lose")
		return DEV_LOSE
	if c.rctx.has("retry"):
		var rm: String = _retry_raid_move()
		if rm != "":
			return rm
	if c.screen == BCampaignState.SCREEN_FIGHT and gs.ss != null and gs.ss.fw != null and not gs.ss.fw.is_over():
		return _fw_assist_move()
	if c.screen == BCampaignState.SCREEN_FIGHT and c.fight != null and c.fight.outcome == "":
		return _assist_move()
	return ""


## FWB37: the four-wedge fight's bench assist, at the first legal moment (classes in id order, slots ascending, as FwBoss lists them).
func _fw_assist_move() -> String:
	var a: FwStreetAdapter = gs.ss.fw
	var list: Array = FwBoss.assists(a.state, a.content)
	if list.is_empty():
		return ""
	_count("assist")
	return FwStreetAdapter.assist_move(String((list[0] as Dictionary)["a"]), int((list[0] as Dictionary)["i"]))


## True while the fight on screen (Takeover or four-wedge) has no outcome.
func _fight_on() -> bool:
	if gs.ss != null and gs.ss.fw != null:
		return not gs.ss.fw.is_over()
	return gs.c.fight != null and gs.c.fight.outcome == ""


## The retry raid (SY34): deploy, play the rounds the planning leaves, continue through the stops and the aftermath.
func _retry_raid_move() -> String:
	var c: BCampaignState = gs.c
	match c.screen:
		BCampaignState.SCREEN_BRIEF:
			_count("retry_deploy")
			return "deploy"
		BCampaignState.SCREEN_RAID:
			if c.rs != null and c.rs.d.get("result") != null:
				return MOVE_CONTINUE
			return "round"
		BCampaignState.SCREEN_AFTER:
			var r: Dictionary = c.after
			if not bool(r.get("relicTaken", true)) and not (r.get("relics", []) as Array).is_empty():
				return "relic:skip"
			return MOVE_CONTINUE
	return ""


## Page botNr: an operative while the active crew has a free place (a bench is what the netrun assists need); else the pilot's skip.
func _nr_op_move() -> String:
	var c: BCampaignState = gs.c
	if c.crew.size() >= gs.active_max() or c.crew.size() >= gs.roster_cap():
		return ""
	for i in c.nr.size():
		var e: Dictionary = c.nr[i]
		if String(e["kind"]) == "op" and c.credits >= int(e["price"]):
			_count("nr_op")
			return "nr:take:%d" % i
	return ""


## The first offered sticker in BOT_DOC order (else the first offered) on the lowest free uncracked wedge.
func _doc_move() -> String:
	var c: BCampaignState = gs.c
	var offer: PackedStringArray = c.doc_offer
	var pick: int = 0
	var best: int = BOT_DOC.size() + 1
	for i in offer.size():
		var rank: int = BOT_DOC.find(offer[i])
		if rank < 0:
			rank = BOT_DOC.size()
		if rank < best:
			best = rank
			pick = i
	var w: int = -1
	for k in c.hq_max:
		if not c.doc.has(k) and not c.root_dmg.has(k):
			w = k
			break
	if w < 0:
		for k in c.hq_max:
			if not c.doc.has(k):
				w = k
				break
	return "doc:pick:%d@%d" % [pick, w] if w >= 0 else ""


## SUPPLY LINES: one reroll per page when it can be paid, then the first card by id (skip when the offer is empty).
func _supply_move() -> String:
	var c: BCampaignState = gs.c
	var o: StreetOfferState = c.offer
	if o.rerolls == 0 and not o.cards.is_empty() and c.purse() >= PriceRules.hag(c, PriceRules.reroll_price(0, gs.K)):
		_count("supply_reroll")
		return "reroll"
	if o.cards.is_empty():
		_count("supply_skip")
		return "card:skip"
	var ids: Array = Array(o.cards)
	IdSort.sort_ids(ids)
	_count("supply_card")
	return "card:%s" % String(ids[0])


## Each bench assist with a target goes at the first legal moment, on the best-scoring wedge.
func _assist_move() -> String:
	var s: TakeoverState = gs.c.fight
	if s.cfg.assists.is_empty():
		return ""
	var list: Array = s.cfg.assists.get("list", [])
	for a in list:
		var oid: int = int((a as Dictionary)["oid"])
		var targets: Array[int] = TakeoverAssist.targets(s, oid)
		if targets.is_empty():
			continue
		var best_i: int = -1
		var best_v: int = -1000000
		for i in targets:
			var f: Dictionary = TakeoverAssist.forecast(s, TakeoverContent.shared(), oid, i)
			if f.is_empty():
				continue
			var v: int = _score(f["state"] as TakeoverState)
			if v > best_v:
				best_v = v
				best_i = i
		if best_i >= 0:
			_count("assist")
			return "assist:%d@%d" % [oid, best_i]
	return ""


## Our wedge hp minus the corp's (alive wedges).
func _score(s: TakeoverState) -> int:
	var v: int = 0
	for g in s.segs:
		if g.hp <= 0:
			continue
		v += g.hp if g.is_ours() else -g.hp
	return v
