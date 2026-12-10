class_name MovesB
extends RefCounted
## TOOLS1 (alpha audit S7): the game moves of Campaign B's screens (GameMoves). The black-box testers play through function calls
## only, so every B screen lists what a player can do there, read from the session and the screen's own model (never the Control
## tree), each move calling what its press calls:
##   - every view's `intent` signal ends in BGame.apply_intent, so a move that is a plain campaign move (a site pick, a card pick, a
##     shop buy) calls it with the move id the view would emit (`_go`); a refusal comes back in the session's words (BWords);
##   - a move the view shapes itself calls the view's own function: the four-wedge screen's `_play` / `_on_send_it` /
##     `_on_end_pressed`, the street's `click_room`, the raid screen's `hold` / `click_cell` / `send_it` / `close_playback`, the title's
##     `press_new` / `confirm_new`, the map's `hq_requested` door, an overlay's own `intent` / `closed` signals;
##   - a screen with nothing to decide yet says why (`waiting`).
## The listing order is model order (sites by id, operatives by crew order, cards by hand place), so it is deterministic.

const SEEDS: Array = [2, 7, 11]


## The listing of the Campaign B screen `game` shows: {screen, moves} or {screen, waiting}.
static func list(game: BGame) -> Dictionary:
	if game.loading():
		return {"screen": "loading", "waiting": "the city is loading"}
	if game.gs == null:
		return _title(game)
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
		(out["moves"] as Array).append(GameMoves.mv("menu", "MENU (save, load, new campaign, quit)", func(_a: Dictionary) -> String:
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
		v.call("press_new")
		(v.get("seed_edit") as LineEdit).text = str(a.get("seed", SEEDS[0]))
		v.call("confirm_new")
		return ""
	moves.append(GameMoves.mv("new_campaign", "NEW CAMPAIGN (pick a seed)", start, [GameMoves.arg("seed", _pairs(SEEDS, "seed "), SEEDS[0])]))
	var summary: Dictionary = v.get("summary") if v.get("summary") is Dictionary else {}
	if not summary.is_empty():
		moves.append(GameMoves.mv("continue", "CONTINUE the saved campaign", func(_a: Dictionary) -> String:
			return "" if bool(v.call("press_continue")) else "There is no saved campaign to continue."))
	return {"screen": "title", "moves": moves}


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
		moves.append(_intent("advance:yes", "ADVANCE the cell to the claimed site", game, "advance:yes"))
		moves.append(_intent("advance:no", "STAY where the cell is", game, "advance:no"))
		return {"screen": "map", "moves": moves}
	for s in c.sites:
		if gs.site_state(s) != "open":
			continue
		for o in c.crew:
			if gs.site_why(String(s["id"]), o.id).is_empty():
				moves.append(_intent("site:%s@%d" % [s["id"], o.id], "RUN site %s (tier %d) with %s" % [s["id"], int(s["tier"]), o.cs], game,
					"site:%s@%d" % [s["id"], o.id]))
	var dests: Array = [BCampaignState.HQ]
	dests.append_array(gs.claimed_ids())
	for o in c.crew:
		for d in dests:
			for pay in ["free", "cr", "heat"]:
				if gs.station_why(o, String(d), pay).is_empty():
					moves.append(_intent("station:%d@%s:%s" % [o.id, d, pay], "MOVE %s to %s (%s)" % [o.cs, d, pay], game,
						"station:%d@%s:%s" % [o.id, d, pay]))
	var v: Control = game.view
	if v != null and is_instance_valid(v) and v.has_signal("hq_requested"):
		moves.append(GameMoves.mv("open_hq", "HQ WORKSHOP (defense, repairs, lie low)", func(_a: Dictionary) -> String:
			v.emit_signal("hq_requested")
			return ""))
		for tab in ["recruit", "weapons", "talents", "dossier"]:
			moves.append(GameMoves.mv("open_" + tab, "HQ " + tab.to_upper(), func(_a: Dictionary) -> String:
				v.emit_signal("workshop_requested", tab)
				return ""))
	if moves.is_empty():
		return {"screen": "map", "waiting": "no site can be run and no cell can move"}
	return {"screen": "map", "moves": moves}


# --- the street ------------------------------------------------------------------------------------------------------------

static func _street(game: BGame) -> Dictionary:
	var c: BCampaignState = game.gs.c
	var v: Control = game.view
	var moves: Array = []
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
	for m in FwPlay.moves(s, a.content):
		var h: int = int(m["h"])
		var i: int = int(m["i"])
		var card: FwCardData = a.content.cards[s.hand[h]]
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
		if c.credits >= int(e["price"]):
			moves.append(_intent("nr:take:%d" % i, "TAKE %s (%s)" % [e["kind"], str(e.get("key", e.get("id", "")))], game, "nr:take:%d" % i,
				"%d credits" % int(e["price"])))
	moves.append(_intent("nr:skip", "SKIP the offer", game, "nr:skip"))
	return {"screen": "netrun_complete", "moves": moves}


# --- the HQ and the workshop (overlays over the map) ---------------------------------------------------------------------

static func _overlay(game: BGame, ov: Control) -> Dictionary:
	var gs: BCampaignSession = game.gs
	var moves: Array = []
	if ov.name == "MenuOverlay":
		moves.append(GameMoves.mv("close_menu", "RESUME (close the menu)", func(_a: Dictionary) -> String:
			ov.emit_signal("closed")
			return ""))
		return {"screen": "menu", "moves": moves}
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
		var items: Array = []
		items.append(["shop:heat", "LIE LOW (Heat down)", gs.shop_why("heat", ""), gs.K.lv("shopHeat")])
		items.append(["shop:net", "RESTORE the safety net", gs.shop_why("net", ""), gs.K.lv("shopNet")])
		items.append(["shop:hq", "REPAIR HQ integrity", gs.shop_why("hq", ""), gs.shop_hq_cost()])
		items.append(["ws:repair", "WORKSHOP repair", gs.ws_why("repair", ""), gs.ws_cost("repair")])
		items.append(["ws:inv", "WORKSHOP inventory +1", gs.ws_why("inv", ""), gs.ws_cost("inv")])
		items.append(["ws:depot", "WORKSHOP depot +1", gs.ws_why("depot", ""), gs.ws_cost("depot")])
		items.append(["ws:vault", "WORKSHOP vault +1", gs.ws_why("vault", ""), gs.ws_cost("vault")])
		for o in gs.c.crew:
			items.append(["ws:slot:%d" % o.id, "WEAPON SLOT +1 for %s" % o.cs, gs.ws_why("slot", str(o.id)), gs.ws_slot_cost()])
		for it in items:
			if (it[2] as Dictionary).is_empty():
				var m: String = String(it[0])
				var buy := func(_a: Dictionary) -> String: return send.call(m)
				moves.append(GameMoves.mv(m, String(it[1]), buy, [], "%d credits" % int(it[3])))
	return {"screen": "hq" if ov.name == "HqOverlay" else "workshop", "moves": moves}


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
	moves.append(GameMoves.mv("open_hq", "HQ WORKSHOP", func(_a: Dictionary) -> String:
		rv.emit_signal("hq_requested")
		return ""))
	return moves


# --- the end screen ---------------------------------------------------------------------------------------------------------

static func _end(game: BGame) -> Dictionary:
	var v: Control = game.view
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
