class_name MovesB
extends RefCounted
## TOOLS1 (alpha audit S7): the game moves of Campaign B's screens (GameMoves). The black-box testers play through function calls
## only, so every B screen lists what a player can do there, read from the session and the screen's own model (never the Control
## tree), each move calling what its press calls:
##   - every view's `intent` signal ends in BGame.apply_intent, so a move that is a plain campaign move (a site pick, a card pick, a
##     shop buy) calls it with the move id the view would emit (`_go`); a refusal comes back in the session's words (BWords);
##   - a move the view shapes itself calls the view's own function: the four-wedge screen's `_play` / `_on_send_it` /
##     `_on_end_pressed`, the street's `click_room`, the raid screen's `hold` / `click_cell` / `send_it` / `close_playback`, the title's
##     `press_new` / `start_campaign`, the map's `hq_requested` door, an overlay's own `intent` / `closed` signals;
##   - a screen with nothing to decide yet says why (`waiting`).
## The listing order is model order (sites by id, operatives by crew order, cards by hand place), so it is deterministic.

const SEEDS: Array = [2, 7, 11]

## TOOLS2: every move head (the word before the first colon) a screen's `intent` can end in, and where a tester finds it: the listing's own
## move ids, `view` (made of moves listed here: a press that sends several) or `dev` (a developer panel, never a player move).
## `test_tools2_move_coverage` scans the screens' scripts for the heads they emit and fails on one that is not named here.
const HEADS: Dictionary = {
	"advance": "map: advance:yes / advance:no", "assist": "takeover fight: assist:OID@WEDGE", "continue": "fight, reward, raid, aftermath",
	"dev": "dev", "doc": "HQ: doc_pick / doc_move", "ev": "event: ev:...", "go": "street: go:ROOM", "impup": "shop: impup:IMPLANT", "leave": "shop, event, terminal",
	"nr": "netrun complete: nr:take:I / nr:skip", "play": "fight: play:H@SLOT", "reroll": "reward, raid shelf", "round": "raid: send_it",
	"sell": "map, brief, netrun complete, HQ: sell:OP", "site": "map: site:ID@OP", "skip_rest": "view",
	"start": "start pick", "station": "map, HQ: station:OP@DEST:PAY", "talent": "raid, aftermath, a level of the pool on map / brief / HQ: talent:OP@I", "undo": "fight, raid",
	"upgrade": "shop, event, HQ: upgrade:CARD",
}


## The listing of the Campaign B screen `game` shows: {screen, moves} or {screen, waiting}.
static func list(game: BGame) -> Dictionary:
	var out: Dictionary = _list(game)
	if game.gs != null and not out.has("state"):
		out["state"] = _state(game)
	return out


static func _list(game: BGame) -> Dictionary:
	if game.loading():
		return {"screen": "loading", "waiting": "the city is loading"}
	if game.gs == null:
		return _title(game)
	if WorldPanels.layer().standing():
		return {"screen": "menu", "moves": [GameMoves.mv("close_menu", "RESUME (close what lies over the game)", func(_a: Dictionary) -> String:
			WorldPanels.layer().close_now()
			return "")]}
	var ov: Control = game.overlay if game.overlay != null and is_instance_valid(game.overlay) else null
	if ov != null:
		return _overlay(game, ov)
	var c: BCampaignState = game.gs.c
	var out: Dictionary
	match c.screen:
		BCampaignState.SCREEN_OPS:
			out = _ops(game)
		BCampaignState.SCREEN_MAP:
			out = _map(game)
		BCampaignState.SCREEN_NETRUN:
			out = _street(game)
		BCampaignState.SCREEN_FIGHT:
			out = _fight(game)
		BCampaignState.SCREEN_REWARD:
			out = _reward(game)
		BCampaignState.SCREEN_SAFE:
			out = _shop(game)
		BCampaignState.SCREEN_EVENT:
			out = _event(game)
		BCampaignState.SCREEN_NRWARD:
			out = _nr_reward(game)
		BCampaignState.SCREEN_BRIEF, BCampaignState.SCREEN_RAID, BCampaignState.SCREEN_AFTER:
			out = _raid(game)
		BCampaignState.SCREEN_END:
			out = _end(game)
		_:
			out = {"screen": c.screen, "waiting": "no moves listed for screen '%s'" % c.screen}
	if out.has("moves") and c.screen != BCampaignState.SCREEN_END:
		(out["moves"] as Array).append(GameMoves.mv("menu", "PAUSE (options, codex, quit)", func(_a: Dictionary) -> String:
			game.open_menu()
			return ""))
	return out


## `m` as the session's move (what a view's `intent` signal ends in); "" = done, else the refusal in the game's words.
static func _go(game: BGame, m: String) -> String:
	var r: Dictionary = game.apply_intent(m)
	return "" if bool(r.get("ok", false)) else BWords.why(r)


## A move that is the campaign move `m`.
static func _intent(id: String, name: String, game: BGame, m: String, preview: String = "") -> Dictionary:
	return GameMoves.mv(id, name, func(_a: Dictionary) -> String: return _go(game, m), [], preview)


static func _title(game: BGame) -> Dictionary:
	var v: Control = game.view
	if v == null or not is_instance_valid(v) or not v.has_method("press_new"):
		return {"screen": "title", "waiting": "loading"}
	var moves: Array = []
	var start := func(a: Dictionary) -> String:
		if String(v.get("page_name")) != BTitleView.NEW:
			v.call("press_new")
		_start_there(v, int(a.get("seed", SEEDS[0])))
		return ""
	moves.append(GameMoves.mv("new_campaign", "NEW CAMPAIGN (pick a seed)", start, [GameMoves.arg("seed", _pairs(SEEDS, "seed "), SEEDS[0])]))
	var summary: Dictionary = v.get("summary") if v.get("summary") is Dictionary else {}
	if not summary.is_empty():
		moves.append(GameMoves.mv("continue", "CONTINUE the saved campaign", func(_a: Dictionary) -> String:
			return "" if bool(v.call("press_continue")) else "There is no saved campaign to continue."))
	return {"screen": "title", "moves": moves}


## Presses START once the page of the new campaign is there: the camera may still be on its way to it.
static func _start_there(v: Control, p_seed: int) -> void:
	while is_instance_valid(v) and v.is_inside_tree() and String(v.get("page_name")) != BTitleView.NEW:
		await v.get_tree().process_frame
	if is_instance_valid(v) and v.is_inside_tree():
		v.call("start_campaign", p_seed)


static func _pairs(values: Array, prefix: String) -> Array:
	var out: Array = []
	for x in values:
		out.append([x, "%s%s" % [prefix, str(x)]])
	return out


# --- the start pick ------------------------------------------------------------------------------------------------------

static func _ops(game: BGame) -> Dictionary:
	var c: BCampaignState = game.gs.c
	var moves: Array = []
	for o in c.cand:
		var on: bool = c.pick.has(o.cls)
		moves.append(_intent("op:" + o.cls, ("UNPICK " if on else "PICK ") + o.cls.to_upper(), game, "op:" + o.cls))
	if c.pick.size() == game.gs.pick_n():
		moves.append(_intent("start", "START", game, "start"))
	return {"screen": "start_pick", "moves": moves}


# --- the city map --------------------------------------------------------------------------------------------------------

static func _map(game: BGame) -> Dictionary:
	var gs: BCampaignSession = game.gs
	var c: BCampaignState = gs.c
	var moves: Array = []
	if not c.adv.is_empty():
		moves.append(_intent("advance:yes", "MOVE IN at the claimed site", game, "advance:yes"))
		moves.append(_intent("advance:no", "BACK to where they were", game, "advance:no"))
		return {"screen": "map", "moves": moves}
	for s in c.sites:
		if gs.site_state(s) != "open":
			continue
		for o in c.crew:
			if gs.site_why(String(s["id"]), o.id).is_empty():
				moves.append(_intent("site:%s@%d" % [s["id"], o.id], "JACK IN at site %s (tier %d) with %s" % [s["id"], int(s["tier"]), o.cs], game,
					"site:%s@%d" % [s["id"], o.id]))
	var dests: Array = [BCampaignState.HQ]
	dests.append_array(gs.claimed_ids())
	for o in c.crew:
		for d in dests:
			for pay in ["free", "cr", "heat"]:
				if gs.station_why(o, String(d), pay).is_empty():
					moves.append(_intent("station:%d@%s:%s" % [o.id, d, pay], "MOVE %s to %s (%s)" % [o.cs, d, pay], game,
						"station:%d@%s:%s" % [o.id, d, pay]))
	moves.append_array(_mgmt(game, func(m: String) -> String: return _go(game, m)))
	if gs.c.rcand_on and not gs.paired() and gs.c.crew.size() < gs.cr.op_classes.size():
		for o in gs.c.rcand:
			moves.append(_intent("recruit:" + o.cls, "RECRUIT %s" % o.cls.to_upper(), game, "recruit:" + o.cls, "%d credits" % gs.recruit_cost()))
	var v: Control = game.view
	if v != null and is_instance_valid(v) and v.has_signal("hq_requested"):
		moves.append(GameMoves.mv("open_hq", "HQ WORKSHOP (defense, repairs, lie low)", func(_a: Dictionary) -> String:
			v.emit_signal("hq_requested")
			return ""))
		moves.append(GameMoves.mv("open_market", "MARKET (WAR CHEST, its ARMORY)", func(_a: Dictionary) -> String:
			v.emit_signal("workshop_requested", BWorkshopScreen.TAB_WEAPONS)
			return ""))
	if moves.is_empty():
		return {"screen": "map", "waiting": "no site can be run and no cell can move"}
	return {"screen": "map", "moves": moves}


# --- the street ------------------------------------------------------------------------------------------------------------

static func _street(game: BGame) -> Dictionary:
	var c: BCampaignState = game.gs.c
	var v: Control = game.view
	var moves: Array = []
	# PTFIX1 B1: the street's arrival (the dive from the city, then the entry beats that open the rooms) is still playing: the rooms are not
	# on screen yet, so no room is listed (a tester's shot taken then showed only the dark facades the dive passes)
	if v != null and is_instance_valid(v) and v.has_method("arriving") and bool(v.call("arriving")):
		return {"screen": "street", "waiting": "the street is still arriving (the dive into the city)"}
	for n in c.street.next_nodes():
		var id: int = n.id
		moves.append(GameMoves.mv("go:%d" % id, "GO to room %d (%s)" % [id, n.type], func(_a: Dictionary) -> String:
			if v != null and is_instance_valid(v) and v.has_method("click_room"):
				v.call("click_room", id)
				return ""
			return _go(game, "go:%d" % id)))
	if moves.is_empty():
		return {"screen": "street", "waiting": "the street has no next room"}
	return {"screen": "street", "moves": moves}


# --- the fight ---------------------------------------------------------------------------------------------------------------

static func _fight(game: BGame) -> Dictionary:
	var gs: BCampaignSession = game.gs
	if gs.ss == null:
		return {"screen": "fight", "waiting": "loading"}
	if gs.ss.fw != null:
		return _fw_fight(game)
	return _takeover_fight(game)


static func _fw_fight(game: BGame) -> Dictionary:
	var a: FwStreetAdapter = game.gs.ss.fw
	var v: Control = game.view
	if v == null or not is_instance_valid(v) or v.get_meta("mounted", "") != BGame.FW_MOUNT:
		return {"screen": "fight", "waiting": "the fight is loading"}
	var view: Object = v.get("view")
	if view != null and bool(view.call("is_playing")):
		return {"screen": "fight", "waiting": "the turn is playing"}
	var moves: Array = []
	if a.is_over():
		moves.append(GameMoves.mv("continue", "CONTINUE (%s)" % a.outcome().to_upper(), func(_x: Dictionary) -> String:
			v.call("_on_end_pressed")
			return ""))
		return {"screen": "fight", "moves": moves}
	var s: FwState = a.state
	var forced: bool = FwGuide.forced(s, a.content)
	if a.guided:
		moves.append(_intent("skip", "SKIP the guided fight (go to the first room)", game, StreetSession.MOVE_SKIP))
	for m in FwPlay.moves(s, a.content):
		var h: int = int(m["h"])
		var i: int = int(m["i"])
		var card: FwCardData = a.content.cards[s.hand[h]]
		if forced and not FwGuide.allows_play(s, a.content, String(s.hand[h]), i):
			continue  # FWB36: a forced step lists only the move the guide asks for (any other press only pulses the arrow)
		var nm: String = TextDb.t(card, "display_name")
		var on: String = ""
		if i >= 0:
			var w: FwWedge = s.wedges[i]
			on = " on wedge %d (%s %s, %d hp)" % [i, "yours" if w.o == FwFight.OWNER_PLAYER else "corp", w.t, w.hp]
		var play := func(_x: Dictionary) -> String:
			var why: String = (v.get("controller") as FwFightController).refusal(h, i)
			v.call("_play", h, i)
			return why
		moves.append(GameMoves.mv("play:%d@%d" % [h, i], "PLAY %s%s" % [nm, on], play, [], "cost %d" % FwPlay.cost_of(s, a.content, s.hand[h])))
	for am in FwBoss.assists(s, a.content):
		var cls: String = String(am["a"])
		var slot: int = int(am["i"])
		var w: FwWedge = s.wedges[slot]
		moves.append(GameMoves.mv("fw:assist:%s@%d" % [cls, slot], "ASSIST with the benched %s on wedge %d (%s %s, %d hp; %d left)" % [cls, slot, "yours" if w.o == FwFight.OWNER_PLAYER else "corp", w.t, w.hp, int(s.as_left[cls])],
			func(_x: Dictionary) -> String:
				var why: String = (v.get("controller") as FwFightController).assist_refusal(cls, slot)
				if why == "":
					game.apply_intent(FwStreetAdapter.assist_move(cls, slot))
				return why))
	if FwGuide.allows_send(s, a.content):
		moves.append(GameMoves.mv("send", "SEND IT (end the turn; %d energy unspent)" % s.energy, func(_x: Dictionary) -> String:
			v.call("_on_send_it")
			return ""))
	return {"screen": "fight", "moves": moves}


static func _takeover_fight(game: BGame) -> Dictionary:
	var fs: TakeoverSession = game.gs.ss.fs
	var c: BCampaignState = game.gs.c
	var moves: Array = []
	if c.fight == null or c.fight.outcome != "":
		moves.append(_intent("continue", "CONTINUE", game, "continue"))
		return {"screen": "fight", "moves": moves}
	var hand: Array = fs.s.deck.hand
	for hi in hand.size():
		var cs: TakeoverCardState = hand[hi]
		if not fs.why_not(cs).is_empty():
			continue
		var d: BCardData = fs.C.card(cs.k)
		var nm: String = TextDb.t(d, "display_name")
		var cost: String = "cost %d" % fs.card_cost(cs)
		if TakeoverSession.TARGETED.has(d.target):
			for i in fs.s.segs.size():
				if fs.target_why(cs, i).is_empty():
					moves.append(_intent("play:%d@%d" % [hi, i], "PLAY %s on wedge %d" % [nm, i], game, "play:%d@%d" % [hi, i], cost))
		elif d.target == TakeoverSession.T_DIR:
			for dir in ["+1", "-1"]:
				moves.append(_intent("play:%d@%s" % [hi, dir], "PLAY %s (turn %s)" % [nm, dir], game, "play:%d@%s" % [hi, dir], cost))
		else:
			moves.append(_intent("play:%d" % hi, "PLAY %s" % nm, game, "play:%d" % hi, cost))
	for row in BFightAssistPanel.data(fs.s):
		if String(row["why"]) != "":
			continue
		for wi in row["targets"]:
			var am: String = "assist:%d@%d" % [int(row["oid"]), int(wi)]
			moves.append(_intent(am, "ASSIST with %s on wedge %d" % [row["cs"], int(wi)], game, am))
	if not fs.history.is_empty():
		moves.append(_intent("undo", "UNDO the last program", game, "undo"))
	moves.append(_intent("end", "END TURN", game, TakeoverSession.MOVE_END))
	return {"screen": "fight", "moves": moves}


# --- rewards, the terminal, events ---------------------------------------------------------------------------------------

static func _reward(game: BGame) -> Dictionary:
	var gs: BCampaignSession = game.gs
	var o: StreetOfferState = gs.c.offer
	var moves: Array = []
	if o.kind == StreetOfferState.K_LOST:
		moves.append(_intent("continue", "CONTINUE (the room is lost)", game, "continue"))
		return {"screen": "reward", "moves": moves}
	if not o.card_taken:
		var ids: Array = Array(o.cards)
		IdSort.sort_ids(ids)
		for k in ids:
			moves.append(_intent("card:%s" % k, "TAKE payload %s" % _card_name(gs, String(k)), game, "card:%s" % k))
		moves.append(_intent("card:skip", "SKIP the payloads", game, "card:skip"))
		if not o.power_pick and not ids.is_empty():
			var price: int = PriceRules.hag(gs.c, PriceRules.reroll_price(o.rerolls, gs.K))
			if gs.c.purse() >= price:
				moves.append(_intent("reroll", "REROLL the payloads", game, "reroll", "%d credits" % price))
	if not o.imps.is_empty() and not o.imp_taken:
		for k in o.imps:
			moves.append(_intent("imp:%s" % k, "TAKE implant %s" % k, game, "imp:%s" % k))
		moves.append(_intent("imp:skip", "SKIP the implants", game, "imp:skip"))
	if not o.uq.is_empty() and not bool(o.uq["done"]):
		for k in (o.uq["opts"] as Array):
			moves.append(_intent("uniq:%s" % k, "TAKE unique %s" % _card_name(gs, String(k)), game, "uniq:%s" % k))
		moves.append(_intent("uniq:skip", "SKIP the unique", game, "uniq:skip"))
	if moves.is_empty():
		return {"screen": "reward", "waiting": "nothing left to settle"}
	return {"screen": "reward", "moves": moves}


static func _card_name(gs: BCampaignSession, k: String) -> String:
	var d: BCardData = gs.K.card(k)
	return TextDb.t(d, "display_name") if d != null else k


static func _shop(game: BGame) -> Dictionary:
	var gs: BCampaignSession = game.gs
	var o: StreetOfferState = gs.c.offer
	var moves: Array = []
	for k in o.buy:
		var m: String = "buy:%s" % k
		if (gs.ss.shop_why("buy", String(k)) as Dictionary).is_empty():
			moves.append(_intent(m, "BUY payload %s" % _card_name(gs, String(k)), game, m,
				"%d credits" % PriceRules.hag(gs.c, PriceRules.card_price(String(k), gs.K))))
	if o.imp_sale != "" and (gs.ss.shop_why("buyimp", o.imp_sale) as Dictionary).is_empty():
		moves.append(_intent("buyimp:%s" % o.imp_sale, "BUY implant %s" % o.imp_sale, game, "buyimp:%s" % o.imp_sale))
	var op: BOperativeState = gs.ss.runner()
	for cd in op.deck:
		for w in ["upgrade", "remove", "transform"]:
			if (gs.ss.shop_why(w, str(cd.id)) as Dictionary).is_empty():
				moves.append(_intent("%s:%d" % [w, cd.id], "%s %s" % [w.to_upper(), _card_name(gs, cd.k)], game, "%s:%d" % [w, cd.id]))
	for k in gs.c.imps:
		if (gs.ss.shop_why("impup", String(k)) as Dictionary).is_empty():
			moves.append(_intent("impup:%s" % k, "UPGRADE implant %s" % k, game, "impup:%s" % k))
	if (gs.ss.shop_why("patch", "") as Dictionary).is_empty():
		moves.append(_intent("patch", "PATCH the runner", game, "patch", "%d credits" % PriceRules.patch_price(o.patches, gs.K)))
	moves.append(_intent("leave", "LEAVE the shop", game, "leave"))
	return {"screen": "shop", "moves": moves}


static func _event(game: BGame) -> Dictionary:
	var gs: BCampaignSession = game.gs
	var c: BCampaignState = gs.c
	var o: StreetOfferState = c.offer
	var moves: Array = []
	if o.ev_new:
		for m in EventRules.legal_ids(gs.ss):
			moves.append(_intent(m, "EVENT " + m.trim_prefix("ev:").replace(":", " card "), game, m))
		return {"screen": "event", "moves": moves}
	if c.street.hp < c.street.max_hp:
		moves.append(_intent("heal", "HEAL the runner", game, "heal"))
	if o.imp != "":
		moves.append(_intent("implant", "TAKE implant %s" % o.imp, game, "implant"))
	for cd in gs.ss.upgrade_targets(gs.ss.runner()):
		moves.append(_intent("upgrade:%d" % cd.id, "UPGRADE %s" % _card_name(gs, cd.k), game, "upgrade:%d" % cd.id))
	if (gs.ss.stash_leave_why() as Dictionary).is_empty():
		moves.append(_intent("leave", "LEAVE", game, "leave"))
	if moves.is_empty():
		return {"screen": "event", "waiting": "nothing to take and the stash cannot be left yet"}
	return {"screen": "event", "moves": moves}


static func _nr_reward(game: BGame) -> Dictionary:
	var c: BCampaignState = game.gs.c
	var moves: Array = []
	for i in c.nr.size():
		var e: Dictionary = c.nr[i]
		moves.append(_intent("nr:take:%d" % i, "TAKE %s (%s)" % [e["kind"], str(e.get("key", e.get("id", "")))], game, "nr:take:%d" % i,
			"%d credits" % int(e["price"])))  # a full crew or a lack of credits comes back in the rules' words (SELL or BENCH makes room)
	moves.append(_intent("nr:skip", "SKIP the offer", game, "nr:skip"))
	moves.append_array(_mgmt(game, func(m: String) -> String: return _go(game, m)))
	return {"screen": "netrun_complete", "moves": moves}


# --- the HQ and the workshop (overlays over the map) ---------------------------------------------------------------------

## The books on the table of HQ in HqTable's order.
const HQ_BOOKS: PackedStringArray = ["root", "roster", "archive", "chest"]


static func _overlay(game: BGame, ov: Control) -> Dictionary:
	var gs: BCampaignSession = game.gs
	var moves: Array = []
	var send := func(m: String) -> String:
		var before: int = gs.inputs.size()
		ov.emit_signal("intent", m)
		if gs.inputs.size() > before and not bool(gs.log[-1].get("ok", true)):
			return game.refusal_text() if game.refusal_text() != "" else String(gs.log[-1].get("why", "refused"))
		return ""
	moves.append(GameMoves.mv("back", "BACK (close the HQ)", func(_a: Dictionary) -> String:
		ov.emit_signal("closed")
		return ""))
	if ov.name == "HqOverlay":
		for i in HQ_BOOKS.size():
			moves.append(GameMoves.mv("tab:" + HQ_BOOKS[i], "open the book %s" % HQ_BOOKS[i].to_upper(), func(_a: Dictionary) -> String:
				ov.call("turn_to", i)
				return ""))
		var items: Array = []
		items.append(["shop:heat", "LIE LOW (Heat down)", gs.shop_why("heat", ""), gs.K.lv("shopHeat")])
		items.append(["shop:net", "RESTORE the safety net", gs.shop_why("net", ""), gs.K.lv("shopNet")])
		items.append(["shop:hq", "REPAIR HQ integrity", gs.shop_why("hq", ""), gs.shop_hq_cost()])
		items.append(["ws:repair", "WORKSHOP repair", gs.ws_why("repair", ""), gs.ws_cost("repair")])
		items.append(["ws:inv", "WORKSHOP inventory +1", gs.ws_why("inv", ""), gs.ws_cost("inv")])
		items.append(["ws:depot", "WORKSHOP depot +1", gs.ws_why("depot", ""), gs.ws_cost("depot")])
		items.append(["ws:vault", "WORKSHOP vault +1", gs.ws_why("vault", ""), gs.ws_cost("vault")])
		for it in items:
			if (it[2] as Dictionary).is_empty():
				var m: String = String(it[0])
				var buy := func(_a: Dictionary) -> String: return send.call(m)
				moves.append(GameMoves.mv(m, String(it[1]), buy, [], "%d credits" % int(it[3])))
		moves.append_array(_cards(game, send))
		moves.append_array(_weapons(game, send))
		moves.append_array(_mgmt(game, send))
		return {"screen": "hq", "moves": moves}
	var tab: String = String(ov.call("tab")) if ov.has_method("tab") else ""
	for t2 in BWorkshopScreen.TABS:
		var t3: String = t2
		if t3 != tab:
			moves.append(GameMoves.mv("tab:" + t3, "open the %s tab" % t3.to_upper(), func(_a: Dictionary) -> String:
				ov.emit_signal("tab_requested", t3)
				return ""))
	moves.append(GameMoves.mv("open_hq", "DEFENSE (the HQ upgrades)", func(_a: Dictionary) -> String:
		ov.emit_signal("defense_requested")
		return ""))
	moves.append_array(_mgmt(game, send))
	return {"screen": "workshop_" + tab if tab != "" else "workshop", "moves": moves}


# --- management moves: crew, doctrine, weapons (what the map, the briefing, the netrun page, the HQ and the workshop send) -----

## The crew moves (bench / field / sell), the doctrine picks and moves, the MENDER picks and the SECOND HOLSTER picks that are legal now,
## each sent through `send` (a plain campaign move, or the open overlay's own `intent`). `with_crew` false leaves the crew moves out.
static func _mgmt(game: BGame, send: Callable, with_crew: bool = true) -> Array:
	var gs: BCampaignSession = game.gs
	var c: BCampaignState = gs.c
	var moves: Array = []
	if with_crew:
		for o in c.crew:
			for a in ["bench", "field", "sell"]:
				if (gs.crew_why(a, str(o.id)) as Dictionary).is_empty():
					var m: String = "%s:%d" % [a, o.id]
					var nm: String = "%s %s" % [a.to_upper(), o.cs]
					moves.append(GameMoves.mv(m, nm, func(_x: Dictionary) -> String: return send.call(m), [],
						("%d credits" % gs.sell_price(o)) if a == "sell" else ""))
	if RaidBGains.SCREENS.has(c.screen):
		var raid_offer := RaidBGains.offer(gs)
		for q in raid_offer:
			for drop: Dictionary in RaidBGains.carried(gs) if q["full"] else [{"id": ""}]:
				var um := RaidBGains.move_of(q["id"], drop["id"])
				moves.append(GameMoves.mv(um, "RAID UPGRADE: take %s, rank %d%s" % [q["id"], q["rank"], "" if drop["id"] == "" else " for " + drop["id"]], func(_x: Dictionary) -> String: return send.call(um)))
		if not raid_offer.is_empty():
			moves.append(GameMoves.mv(RaidBGains.move_of(""), "RAID UPGRADE: take none", func(_x: Dictionary) -> String: return send.call(RaidBGains.move_of(""))))
	for o in c.crew:
		if not gs.wheel_on() or not gs.levels.why(o.id).is_empty():
			continue
		var offer := gs.levels.offer(o.id)
		for i in offer.size():
			var lm := "talent:%d@%d" % [o.id, i]
			var gives := ", ".join(PackedStringArray(TalentWheel.stickers(offer[i])))
			moves.append(GameMoves.mv(lm, "LEVEL UP %s: %s" % [o.cs, gives], func(_x: Dictionary) -> String: return send.call(lm)))
	if BCampaignSession.DOC_SCREENS.has(c.screen) and gs.cell.on():
		if not c.doc_offer.is_empty():
			var picks: Array = []
			for i in c.doc_offer.size():
				picks.append([i, "sticker %d (%s)" % [i, c.doc_offer[i]]])
			var free: Array = []
			for w in c.hq_max:
				if not c.doc.has(w):
					free.append([w, "wedge %d" % w])
			if not free.is_empty():
				moves.append(GameMoves.mv("doc_pick", "DOCTRINE: place a sticker on a /root wedge", func(a: Dictionary) -> String:
					return send.call("doc:pick:%d@%d" % [int(a["sticker"]), int(a["wedge"])]),
					[GameMoves.arg("sticker", picks, 0), GameMoves.arg("wedge", free, free[0][0])]))
		elif not c.doc.is_empty():
			var placed: Array = []
			var free2: Array = []
			for w in c.hq_max:
				if c.doc.has(w):
					placed.append([w, "wedge %d (%s)" % [w, c.doc[w]]])
				else:
					free2.append([w, "wedge %d" % w])
			if not placed.is_empty() and not free2.is_empty():
				moves.append(GameMoves.mv("doc_move", "DOCTRINE: move a placed sticker to a free wedge", func(a: Dictionary) -> String:
					return send.call("doc:move:%d@%d" % [int(a["from"]), int(a["to"])]),
					[GameMoves.arg("from", placed, placed[0][0]), GameMoves.arg("to", free2, free2[0][0])]))
		if c.mend_q > 0:
			for w in c.root_dmg:
				var wd: int = w
				moves.append(GameMoves.mv("mend:%d" % wd, "MENDER: mend cracked wedge %d" % wd, func(_x: Dictionary) -> String:
					return send.call("mend:%d" % wd)))
	if BCampaignSession.WS_SCREENS.has(c.screen):
		for o in c.crew:
			for k in gs.fw_holster_keys(o):
				var hm: String = "%d:%s" % [o.id, k]
				if gs.fw_holster_why(hm) == "" and o.fw_holster != k:
					moves.append(GameMoves.mv("fwholster:" + hm, "SECOND HOLSTER of %s: %s" % [o.cs, k], func(_x: Dictionary) -> String:
						return send.call("fwholster:" + hm)))
	return moves


## The ARMORY: pieces for the next raid; in a campaign of the old raid locker merges, armory buys, workshop weapon slots and orders (the moves the WEAPONS screen sends).
static func _weapons(game: BGame, send: Callable) -> Array:
	var gs: BCampaignSession = game.gs
	var c: BCampaignState = gs.c
	var moves: Array = []
	if gs.old_raid_out:
		for kind in RaidBBag.kinds():
			for q: Array in [[RaidBBag.BUY, "ARMORY: buy a %s for the next raid", RaidBBag.why(gs, kind) == ""], [RaidBBag.BACK, "ARMORY: give a %s back", RaidBBag.count(gs, kind) > 0]]:
				var pm := "%s:%s" % [q[0], kind]
				if q[2]:
					moves.append(GameMoves.mv(pm, q[1] % kind, func(_x: Dictionary) -> String: return send.call(pm), [], "%d credits" % RaidBBag.price(gs, kind) if q[0] == RaidBBag.BUY else ""))
		return moves
	for o in c.crew:
		if (gs.ws_why("slot", str(o.id)) as Dictionary).is_empty():
			var sm: String = "ws:slot:%d" % o.id
			moves.append(GameMoves.mv(sm, "WEAPON SLOT +1 for %s" % o.cs, func(_x: Dictionary) -> String: return send.call(sm), [], "%d credits" % gs.ws_slot_cost()))
	for lm in gs.merge.moves():
		var mm: String = lm
		var q: Dictionary = BCampaignMerge.parse(mm.trim_prefix("lmerge:"))
		moves.append(GameMoves.mv(mm, "MERGE %s %d-star into %d-star for %s" % [q["k"], int(q["st"]), int(q["st"]) + 1, c.op(int(q["op"])).cs],
			func(_x: Dictionary) -> String: return send.call(mm)))
	for S in gs.armory.stations():
		var st: String = String(S["id"])
		var of: Dictionary = gs.armory.offers(st)
		for i in (of["w"] as Array).size():
			if of["w"][i] == null:
				continue
			for o in S["ops"]:
				for mg in [false, true]:
					if (gs.armory.why(BCampaignArmory.KIND_W, st, i, o.id, mg) as Dictionary).is_empty():
						var am: String = "arm:w:%s:%d@%d%s" % [st, i, o.id, ":m" if mg else ""]
						moves.append(GameMoves.mv(am, "ARMORY %s: buy %s for %s%s" % [st, of["w"][i], o.cs, " and merge it" if mg else ""],
							func(_x: Dictionary) -> String: return send.call(am), [], "%d credits" % int(of["wp"][i])))
		for i in (of["d"] as Array).size():
			if (gs.armory.why(BCampaignArmory.KIND_D, st, i, -1) as Dictionary).is_empty():
				var dm: String = "arm:d:%s:%d" % [st, i]
				moves.append(GameMoves.mv(dm, "ARMORY %s: buy device %s" % [st, of["d"][i]], func(_x: Dictionary) -> String: return send.call(dm), [], "%d credits" % int(of["dp"][i])))
	var keys: Array = gs.RK.weapons.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		if gs.orderable(String(k)) and (gs.ws_why("order", String(k)) as Dictionary).is_empty():
			var om: String = "ws:order:%s" % k
			moves.append(GameMoves.mv(om, "ORDER weapon %s" % k, func(_x: Dictionary) -> String: return send.call(om), [], "%d credits" % gs.ws_order_cost(1, true)))
	return moves


## Remove / upgrade a deck card at the HQ (the shop's `remove:ID` / `upgrade:ID`), sent through `send`.
static func _cards(game: BGame, send: Callable) -> Array:
	var gs: BCampaignSession = game.gs
	var moves: Array = []
	for o in gs.c.crew:
		for cd in o.deck:
			for w in ["remove", "upgrade"]:
				if (gs.shop_why(w, str(cd.id)) as Dictionary).is_empty():
					var m: String = "shop:%s:%d" % [w, cd.id]
					moves.append(GameMoves.mv(m, "%s %s (%s)" % [w.to_upper(), _card_name(gs, cd.k), o.cs], func(_x: Dictionary) -> String: return send.call(m)))
	return moves


# --- read-only state --------------------------------------------------------------------------------------------------------

## What a tester may read beside the moves (nothing here changes the game): purse, Heat, the HQ's integrity, the operative's integrity
## on the fight's scale (M4FIX: one health number per mode), the crew with its bench, and in a four-wedge fight the guide, the boss
## panel and the bench assists left.
static func _state(game: BGame) -> Dictionary:
	var gs: BCampaignSession = game.gs
	var c: BCampaignState = gs.c
	var crew: Array = []
	for o in c.crew:
		crew.append({"id": o.id, "cs": o.cs, "cls": o.cls, "benched": gs.is_benched(o.id)})
	var out: Dictionary = {"credits": c.credits, "heat": c.heat, "hq_integrity": [c.hq_hp, c.hq_max], "crew": crew, "result": c.result}
	var rh: Dictionary = BGame.run_health(gs)
	if not rh.is_empty():
		out["operative_integrity"] = [int(rh["hp"]), int(rh["max"])]
	if gs.ss != null and gs.ss.fw != null and c.screen == BCampaignState.SCREEN_FIGHT:
		var a: FwStreetAdapter = gs.ss.fw
		out["guided"] = a.guided
		out["fight_over"] = a.is_over()
		out["wedges_yours"] = a.state.owned("P")
		out["wedges_corp"] = a.state.owned("C")
		out["assists_left"] = a.state.as_left.duplicate()
		out["boss"] = FwBossModel.boss_panel(a.state, a.content)
	return out


# --- the raid (briefing, plan, playback, aftermath) ---------------------------------------------------------------------

static func _raid(game: BGame) -> Dictionary:
	var gs: BCampaignSession = game.gs
	var v: Control = game.view
	if not v is BRaidView:
		return {"screen": "raid", "waiting": "the raid screen is loading"}
	var rv: BRaidView = v
	var moves: Array = []
	match rv.step():
		BRaidView.STEP_BRIEF:
			return {"screen": "raid_brief", "moves": _brief(game, rv)}
		BRaidView.STEP_PLAYBACK:
			moves.append(GameMoves.mv("done", "DONE (close the playback)", func(_a: Dictionary) -> String:
				rv.close_playback()
				return ""))
			return {"screen": "raid_playback", "moves": moves}
		BRaidView.STEP_AFTER:
			return {"screen": "raid_after", "moves": _after(game, rv)}
	return {"screen": "raid_plan", "moves": _plan(game, rv)}


static func _brief(game: BGame, rv: BRaidView) -> Array:
	var gs: BCampaignSession = game.gs
	var c: BCampaignState = gs.c
	var moves: Array = []
	for sl in c.rctx.get("slots", []):
		for kind in gs.cr.slot_kinds:
			var m: String = "slot:%s@%s" % [sl["id"], kind]
			if (gs.raid.slot_why(String(sl["id"]), String(kind)) as Dictionary).is_empty():
				moves.append(_intent(m, "SLOT %s becomes %s" % [sl["id"], kind], game, m))
	for o in c.crew:
		if (gs.raid.evac_why(o.id) as Dictionary).is_empty():
			moves.append(_intent("evac:%d" % o.id, "EVACUATE %s from the site" % o.cs, game, "evac:%d" % o.id))
	var room: int = maxi(0, c.credits - gs.raid.slot_cost_total())
	var deploy: Dictionary = GameMoves.mv("deploy", "TO FIELD SUPPLY (deploy, bring credits)", func(a: Dictionary) -> String:
		return _go(game, "deploy:%d" % int(a.get("bring", room))),
		[GameMoves.arg("bring", [[room, "bring %d credits" % room], [0, "bring nothing"]], room)], "bring %d credits" % room)
	moves.append(deploy)
	moves.append_array(_mgmt(game, func(m: String) -> String: return _go(game, m)))
	moves.append(GameMoves.mv("open_hq", "HQ WORKSHOP", func(_a: Dictionary) -> String:
		rv.emit_signal("hq_requested")
		return ""))
	return moves


static func _plan(game: BGame, rv: BRaidView) -> Array:
	var gs: BCampaignSession = game.gs
	var st: BRaidState = gs.c.rs
	var moves: Array = []
	if st == null:
		return moves
	if st.d.get("result") != null:
		moves.append(_intent("continue", "CONTINUE (the raid is over)", game, "continue"))
		return moves
	var pending: bool = false
	for o in st.d["ops"]:
		var offers: Array = o.get("offers", [])
		if offers.is_empty():
			continue
		pending = true
		for i in (offers[0] as Array).size():
			var tk: String = String(((offers[0] as Array)[i] as Dictionary).get("k", ""))
			moves.append(_intent("talent:%d@%d" % [int(o["id"]), i], "TALENT %s for %s" % [tk, o["cs"]], game, "talent:%d@%d" % [int(o["id"]), i]))
	if pending:
		return moves
	var model: BRaidPlaceModel = rv.model
	if rv.held != "" and model != null:
		var p: Dictionary = model.piece(rv.held)
		moves.append(GameMoves.mv("drop", "PUT DOWN %s" % rv.held, func(_a: Dictionary) -> String:
			rv.hold("")
			return ""))
		for cell in model.slots(rv.held):
			if model.why(rv.held, cell).is_empty():
				var at: int = cell
				moves.append(GameMoves.mv("place:%d" % at, "PLACE %s on cell %d" % [rv.held, at], func(_a: Dictionary) -> String:
					rv.click_cell(at)
					return rv.refusal_text))
		if int(p.get("at", -1)) >= 0:
			var from: int = int(p["at"])
			moves.append(GameMoves.mv("lift", "TAKE %s off the board" % rv.held, func(_a: Dictionary) -> String:
				rv.click_cell(from)
				return ""))
	elif model != null:
		for p in model.pieces():
			var pid: String = String(p["id"])
			moves.append(GameMoves.mv("hold:" + pid, "PICK UP %s%s" % [pid, " (on cell %d)" % int(p["at"]) if int(p["at"]) >= 0 else ""], func(_a: Dictionary) -> String:
				rv.hold(pid)
				return ""))
	for i in (st.d.get("shop", []) as Array).size():
		if st.d["shop"][i] != null and (RaidPlan.why_buy(st, gs.RK, i) as Dictionary).is_empty():
			moves.append(_intent("buy:%d" % i, "BUY weapon %s" % str(st.d["shop"][i]), game, "buy:%d" % i,
				"%d credits" % RaidRolls.weapon_cost(st, gs.RK, String(st.d["shop"][i]))))
	if (RaidPlan.why_reroll(st) as Dictionary).is_empty():
		moves.append(_intent("reroll", "REROLL the weapon shelf", game, "reroll", "%d credits" % RaidPlan.reroll_cost(st)))
	for w in st.d.get("wpns", []):
		for o in st.d["ops"]:
			if (RaidPlan.why_equip(st, int(w["id"]), int(o["id"])) as Dictionary).is_empty():
				var m: String = "equip:%d:%d" % [int(w["id"]), int(o["id"])]
				moves.append(_intent(m, "GIVE weapon %s to %s" % [w["k"], o["cs"]], game, m))
	if not gs.c.rundo.is_empty():
		moves.append(_intent("undo", "UNDO the last planning move", game, "undo"))
	if BCampaignRaid.can_start(st):
		var n: int = rv.undocked_count()
		var send_it := func(_a: Dictionary) -> String:
			if rv.send_dialog != null and is_instance_valid(rv.send_dialog):
				return "The SEND IT question is still on screen: answer it (or wait for it to close)."
			rv.send_it()
			return ""
		moves.append(GameMoves.mv("send_it", "SEND IT (play the round)", send_it, [], "" if n == 0 else "%d weapon(s) will not fire: it asks first" % n))
	return moves


static func _after(game: BGame, rv: BRaidView) -> Array:
	var gs: BCampaignSession = game.gs
	var c: BCampaignState = gs.c
	var a: Dictionary = c.after
	var moves: Array = []
	if not bool(a.get("relicTaken", true)) and not (a.get("relics", []) as Array).is_empty():
		for id in a["relics"]:
			moves.append(_intent("relic:%s" % id, "TAKE relic %s" % id, game, "relic:%s" % id))
		moves.append(_intent("relic:skip", "SKIP the relic", game, "relic:skip"))
	for o in c.crew:
		if o.offers.is_empty():
			continue
		for i in (o.offers[0] as Array).size():
			var tk: String = String(((o.offers[0] as Array)[i] as Dictionary).get("k", ""))
			moves.append(_intent("talent:%d@%d" % [o.id, i], "TALENT %s for %s" % [tk, o.cs], game, "talent:%d@%d" % [o.id, i]))
	moves.append(_intent("continue", "CONTINUE", game, "continue"))
	moves.append_array(_mgmt(game, func(m: String) -> String: return _go(game, m), false))
	moves.append(GameMoves.mv("open_hq", "HQ WORKSHOP", func(_a: Dictionary) -> String:
		rv.emit_signal("hq_requested")
		return ""))
	return moves


# --- the end screen ---------------------------------------------------------------------------------------------------------

static func _end(game: BGame) -> Dictionary:
	var v: Control = game.view
	if v != null and is_instance_valid(v) and v.has_method("press_new"):
		return _title(game)  # BACK TO THE TITLE was pressed: the ended campaign is still the game's until another begins
	if v == null or not is_instance_valid(v) or not v.has_signal("new_campaign"):
		return {"screen": "end", "waiting": "the end screen is loading"}
	var seed_next: int = game.gs.c.seed + 1
	var moves: Array = []
	moves.append(GameMoves.mv("new_campaign", "NEW CAMPAIGN (next seed %d)" % seed_next, func(_a: Dictionary) -> String:
		v.emit_signal("new_campaign", seed_next)
		return ""))
	moves.append(GameMoves.mv("to_title", "BACK TO THE TITLE", func(_a: Dictionary) -> String:
		v.emit_signal("closed")
		return ""))
	return {"screen": "end", "moves": moves}
