extends BCampaignBot
## The bot of `campaigns.gd`: `BCampaignBot`, but a raid that waits is played, not called off.

## What it buys, in this order as far as the credits go: by what a piece saved in the browser's measurements (`PIECE` in camp_bot.js).
const PIECES: Array[String] = ["DARK", "FIRE", "FOAM", "JAM", "ORDERS", RaidBShop.ROADBLOCK]
## What the browser's bot goes by when it chooses an upgrade, [the first rank, each further one] (`VALUE` in raid_bot.js); without it the pilot takes the first on offer.
const WORTH := {"LIFT": [2.5, 0.8], "TALK": [2.5, 0.8], "GLUE": [2.5, 0.8], "GAS": [1.8, 0.7], "LIGHTS": [1.6, 0.6], "ROADS": [2.0, 0.7], "WIRES": [2.6, 0.7], "BONFIRE": [2.6, 0.6],
	"NIGHT": [2.5, 0.5], "LOOSE": [2.2, 0.5], "DOUBLE": [2.0, 0.4], "STICKY": [1.8, 0.7], "DOOR": [1.5, 0.5], "PASS": [1.4, 0.6], "MINUTE": [1.2, 0.6]}
## From this level on a new sheet has to replace an old one: left alone.
const FULL := 4

var raids: Array[Dictionary] = []
## So often it plays a raid before it hands over the best: about what somebody reaches who knows the game.
var tries := 40
## It spends what it has on pieces for the raid that waits, the most useful first (`PIECES`).
var buys := false
## It gives every level it wins, to whoever has the fewest, and takes what does most in a raid.
var levels := false
## It chooses upgrades by what they are worth in a raid (`WORTH`).
var picks := false
## Who plays the raids: the best of `tries` plays by rule, or the browser's own careful bot (`browser_player.gd`).
var careful := false
## A folder for what each raid was made from, for `raid_orders.js`; "": none.
var keep := ""

var _rules := load(RaidBData.CONFIG_PATH) as RaidBData


## The campaign `number` to its end, with or without raid upgrades: how it ended, and each raid.
func campaign(number: int, upgrades: bool) -> Dictionary:
	enable()
	gs = BCampaignSession.new_campaign(number, null, null, BCitySource.maker(), true, fight)
	gs.old_raid_out = upgrades
	while moves_played < MAX_MOVES and gs.c.screen != BCampaignState.SCREEN_END and failure == "":
		var had := raids.size()
		var move := one_move()
		var raid := raids.size() > had
		var got := gs.move(move) if move != "" else {"ok": false}
		if not got["ok"]:
			failure = "%s on %s: %s %s" % [move.left(80), gs.c.screen, got, failure]
		elif raid:
			raids[-1]["heat"] = gs.c.heat
			raids[-1]["sites"] = gs.c.sites.filter(func(q: Dictionary) -> bool: return q["state"] == "claimed").size()
		moves_played += 1
	return {"won": gs.c.result == "won", "end": gs.c.end_kind, "failure": failure, "moves": moves_played, "hq": gs.c.hq_hp, "raids": raids}


## The next move of the campaign as it stands: what it takes, gives or buys first, then the raid that waits, else the pilot's own.
func one_move() -> String:
	var raid := gs.c.screen == BCampaignState.SCREEN_BRIEF and RaidBCampaign.in_the_city().waiting(gs, RaidBFought.ground().rules.last_kind) != null
	var piece := _upgrade() if picks else ""
	if piece == "" and levels:
		piece = _level()
	if piece == "" and raid and buys:
		piece = _piece()
	if piece != "":
		return piece
	return _raid() if raid else next_move("")


## The pilot's own move; it calls off a raid that is on its way, so it does not hear of one.
func next_move(state: String) -> String:
	var coming := gs.c.raid_q.duplicate()
	gs.c.raid_q.clear()
	var move := super(state)
	gs.c.raid_q.assign(coming)
	return move


func _upgrade() -> String:
	var offer := RaidBGains.offer(gs) if RaidBGains.SCREENS.has(gs.c.screen) else ([] as Array[Dictionary])
	if offer.is_empty():
		return ""
	var have := RaidBGains.carried(gs)
	have.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _held(a) < _held(b) if _held(a) != _held(b) else a["id"] < b["id"])
	var best := ""
	var drop := ""
	var most := 0.0
	for q in offer:
		var adds: float = WORTH[q["id"]][0 if q["rank"] == 1 else 1] - (_held(have[0]) if q["full"] else 0.0)
		if adds > most:
			most = adds
			best = q["id"]
			drop = have[0]["id"] if q["full"] else ""
	return RaidBGains.move_of(best, drop)


## What carried upgrade `q` {id, rank} is worth.
func _held(q: Dictionary) -> float:
	return WORTH[q["id"]][0] + WORTH[q["id"]][1] * (int(q["rank"]) - 1)


func _level() -> String:
	if gs.c.levels < 1 or not BLevels.SCREENS.has(gs.c.screen) or not RaidBGains.offer(gs).is_empty():
		return ""
	var who: BOperativeState = null
	for o in gs.c.crew:
		if o.lv < FULL and gs.levels.why(o.id).is_empty() and (who == null or o.lv < who.lv):
			who = o
	if who == null:
		return ""
	var offer := gs.levels.offer(who.id)
	var best := 0
	var most := -1
	for i in offer.size():
		var n := TalentWheel.stickers(offer[i]).filter(func(k: String) -> bool: return _rules.talent_words(k) != "").size()
		if n > most:
			most = n
			best = i
	return "%s:%d@%d" % [BLevels.MOVE, who.id, best]


func _piece() -> String:
	for kind in PIECES:
		if RaidBBag.why(gs, kind) == "":
			return "%s:%s" % [RaidBBag.BUY, kind]
	return ""


## The waiting raid, opened as the campaign opens it, and played.
func _raid() -> String:
	var next := RaidBNext.new(RaidBFought.ground())
	var now := RaidBCampaign.in_the_city().waiting(gs, next.rules.last_kind)
	var order := next.order(RaidBFought.city(), now.stand, now.kind, now.hard)
	if order == null:
		failure = "no way leads to us"
		return ""
	RaidBShop.hand_over(now.stand, order)
	if keep != "":
		var file := FileAccess.open("%s/%d%s_%d.json" % [keep, gs.c.seed, "u" if gs.old_raid_out else "n", raids.size()], FileAccess.WRITE)
		file.store_string(JSON.stringify(load("res://tools/raid_b/browser_player.gd").told(order), "", false))
		file.close()
	var best: RefCounted = load("res://tools/raid_b/browser_player.gd").new() if careful else RaidWinner.new()
	best.search(order, RaidBFought.ground(), _rules, tries)
	var raid := RaidB.open(order, RaidBFought.ground(), _rules)
	failure = str(best.get("failure") if careful else "") + RaidBInput.replay(raid, best.moves)
	if raid.state.result == null:
		failure += " a raid that does not end"
		return ""
	raids.append({"kind": now.kind, "hard": now.hard, "start": raid.state.start, "bought": order.bought_blocks + order.bought_traps.size(), "talents": order.talents.values().reduce(func(n: int, l: PackedStringArray) -> int: return n + l.size(), 0), "said": best.left, "credits": gs.c.credits, "crew": gs.c.crew.size(), "blocks": raid.state.order.bought_blocks, "band": raid.state.result.band, "clean": raid.state.result.clean, "cost": raid.state.result.cost, "left": raid.state.result.left, "caught": raid.state.result.gone, "held": raid.state.order.held.size(), "upgrades": Array(order.upgrades)})
	return "%s:%s" % [RaidBFought.MOVE, JSON.stringify(best.moves)]
