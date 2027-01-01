class_name EventRules
extends RefCounted
## SY32 (prototype C8, ENGINE_ORDER AI items 6-10; lever eventData): events as data. An event node draws one row of BEventData (tier,
## weight, requires, once; lever eventNew keeps the new_1201 rows in or out), shows its options with typed effects from a CLOSED verb
## set, and plays them through ev:OPTION[:CARDID]. EV_STASH is the dead drop (the port's TERMINAL code); every other row is played here.
## Draw order, exactly as the page: the pick (one draw when two or more rows are eligible), then per taken option the RANDOM outcome
## (one draw) and the effects in order (UPGRADE_RANDOM one draw, IMPLANT the implant roll, CARD_OFFER the supply roll).

## The closed verb set per effect field (page EV_VERBS); BEventData.validate and validate_content refuse any other.
const VERBS: Dictionary = {
	"cost": ["NONE", "CREDITS", "LOSE_CARD"],
	"loss": ["HEAT_UP"],
	"gain": ["HEAL", "IMPLANT", "UPGRADE_CARD", "UPGRADE_RANDOM", "CREDITS", "HEAT_DOWN", "CARD_OFFER"],
}
## The option conditions (page EV_VERBS.needs).
const NEEDS: PackedStringArray = ["STREET", "HURT", "IMPLANT_OFFER", "UPGRADEABLE", "NOTHING_ELSE", "HEAT_UP_OK", "HEAT_DOWN_OK", "SELLABLE"]
const EV_STASH := "EV_STASH"
const LEAVE := "leave"
const CHOOSE_CARD := "CARD"
const V_NONE := "NONE"
const V_CREDITS := "CREDITS"
const V_LOSE_CARD := "LOSE_CARD"
const V_HEAT_UP := "HEAT_UP"
const V_HEAL := "HEAL"
const V_IMPLANT := "IMPLANT"
const V_UPGRADE_CARD := "UPGRADE_CARD"
const V_UPGRADE_RANDOM := "UPGRADE_RANDOM"
const V_HEAT_DOWN := "HEAT_DOWN"
const V_CARD_OFFER := "CARD_OFFER"
## A sold card needs a deck above this size (page evSellable: deck.length > 6).
const SELL_DECK_MIN := 6


## The problems of one effect list of `field` (cost / loss / gain): an unknown verb, a bad n (whole, not negative). `where` names the option.
static func check_effects(field: String, list: Array, where: String) -> PackedStringArray:
	var errors := PackedStringArray()
	for x in list:
		if not x is Dictionary:
			errors.append("Event %s: a %s effect is not an object." % [where, field])
			continue
		var f: Dictionary = x
		if not (VERBS[field] as Array).has(String(f.get("verb", ""))):
			errors.append("Event %s: unknown %s verb '%s'." % [where, field, f.get("verb", "")])
		if f.has("n") and not (f["n"] is int and int(f["n"]) >= 0):
			errors.append("Event %s: bad n in a %s effect." % [where, field])
	return errors


# ---------------------------------------------------------------- the pick

## The rows that can come up at tier `tier` (1..3 or "HQ"): tier, lever eventNew (a new_1201 row), `once` not seen, `requires` met;
## sorted by proto id.
static func eligible(c: BCampaignState, K: TakeoverContent, tier: Variant) -> Array:
	var ids: Array = K.events.keys()
	IdSort.sort_ids(ids)
	var out: Array = []
	for id in ids:
		var e: BEventData = K.events[id]
		if not e.tiers.has(tier) or (K.lv("eventNew") == 0 and e.new_1201):
			continue
		if e.once and c.ev_seen.has(e.proto_id):
			continue
		if not _requires_met(c, e.requires):
			continue
		out.append(e)
	return out


static func _requires_met(c: BCampaignState, req: Dictionary) -> bool:
	for x in req.get("seen", []):
		if not c.ev_seen.has(String(x)):
			return false
	for x in req.get("held", []):
		if not _held(c, String(x)):
			return false
	if req.has("class"):
		var any: bool = false
		for k in req["class"]:
			for o in c.crew:
				if o.cls == String(k):
					any = true
		if not any:
			return false
	return true


static func _held(c: BCampaignState, id: String) -> bool:
	if c.imps.has(id):
		return true
	for o in c.crew:
		for x in o.deck:
			if x.k == id:
				return true
	return false


## Page `evPick(C)`: the event of a node. Nothing eligible = null; ONE eligible row = no draw; else one draw x = next * total weight,
## cumulative over the sorted ids. The picked id is recorded as seen.
static func pick(c: BCampaignState, K: TakeoverContent) -> BEventData:
	var el: Array = eligible(c, K, RewardRules.tier_of(c))
	if el.is_empty():
		return null
	var e: BEventData = el[el.size() - 1]
	if el.size() > 1:
		var tot: int = 0
		for r in el:
			tot += (r as BEventData).weight
		var x: float = c.rng.next_float() * float(tot)
		for r in el:
			x -= float((r as BEventData).weight)
			if x < 0.0:
				e = r
				break
	else:
		e = el[0]
	c.ev_seen.append(e.proto_id)
	return e


# ---------------------------------------------------------------- options

## The number of an effect: its lever's value, else its n (0 when it has none).
static func n_of(f: Dictionary, K: TakeoverContent) -> int:
	if f.has("lever"):
		return K.lv(String(f["lever"]))
	return int(f.get("n", 0))


## The runner's cards that can be sold: what it has won for the four-wedge deck; of the old deck not a unique, and only while the deck holds more than SELL_DECK_MIN cards.
static func sellable(ss: StreetSession) -> Array:
	var out: Array = []
	var op: BOperativeState = ss.runner()
	if op != null and ss.c.fw_goods:
		return ss.won_stickers(op)
	if op == null or op.deck.size() <= SELL_DECK_MIN:
		return out
	for x in op.deck:
		if not ss.K.card((x as TakeoverCardState).k).unique:
			out.append(x)
	return out


static func need(ss: StreetSession, t: String) -> bool:
	match t:
		"STREET":
			return ss.c.street != null
		"HURT":
			return ss.c.street != null and ss.c.street.hp < ss.c.street.max_hp
		"IMPLANT_OFFER":
			return ss.c.offer != null and ss.c.offer.imp != ""
		"UPGRADEABLE":
			return not ss.upgrade_targets(ss.runner()).is_empty()
		"NOTHING_ELSE":
			return ss.stash_leave_why().is_empty()
		"HEAT_UP_OK":
			return ss.c.heat < ss.K.lv("heatMax")
		"HEAT_DOWN_OK":
			return ss.c.heat >= 1
		"SELLABLE":
			return not sellable(ss).is_empty()
	return false


static func choices(ss: StreetSession, opt: Dictionary) -> Array:
	if String((opt["cost"] as Dictionary).get("verb", "")) == V_LOSE_CARD:
		return sellable(ss)
	return ss.upgrade_targets(ss.runner())


## Page `evWhy`: why option `opt` cannot be taken now ("" = it can). `arg` = the chosen card id of a `choose` option.
static func why(ss: StreetSession, opt: Dictionary, arg: String) -> String:
	var cost: Dictionary = opt["cost"]
	if String(cost.get("verb", "")) == V_CREDITS and ss.c.purse() < n_of(cost, ss.K):
		return "Not enough credits: %dc (you have %dc)." % [n_of(cost, ss.K), ss.c.purse()]
	for t in opt.get("needs", []):
		if not need(ss, String(t)):
			return "Not available now (%s)." % t
	if String(opt.get("choose", "")) == CHOOSE_CARD:
		if arg == "":
			return "Pick a card."
		var ok: bool = false
		for x in choices(ss, opt):
			if str((x as TakeoverCardState).id) == arg:
				ok = true
		if not ok:
			return "That card cannot be chosen."
	return ""


## Page `evPreview`: exactly what taking `opt` does, as typed effects {verb, n}. A FIXED option: cost, loss, gain. A RANDOM option lists
## its possible outcomes and the fallback.
static func preview(ss: StreetSession, opt: Dictionary) -> Dictionary:
	var out: Dictionary = {"cost": {"verb": (opt["cost"] as Dictionary)["verb"], "n": n_of(opt["cost"], ss.K)}, "loss": _fx(opt.get("loss", []), ss.K)}
	if opt.has("outcomes"):
		var oc: Array = []
		for q in opt["outcomes"]:
			var gain: Array = q["gain"]
			if ss.c.fw_goods and gain.any(func(f: Dictionary) -> bool: return String(f["verb"]) == V_UPGRADE_RANDOM):
				gain = opt.get("fallback", [])  # nothing can be upgraded: this is what it gives
			oc.append({"w": int(q["w"]), "gain": _fx(gain, ss.K)})
		out["outcomes"] = oc
		out["fallback"] = _fx(opt.get("fallback", []), ss.K)
	else:
		out["gain"] = _fx(opt.get("gain", []), ss.K)
	return out


static func _fx(list: Array, K: TakeoverContent) -> Array:
	var out: Array = []
	for f in list:
		out.append({"verb": String(f["verb"]), "n": n_of(f, K)})
	return out


## Page `evApply`: cost, loss, then the gain (a RANDOM option rolls its outcome on the campaign stream; an effect that cannot apply gives
## the fallback). Returns {cost, loss, gain} with what really happened.
static func apply(ss: StreetSession, opt: Dictionary, arg: String) -> Dictionary:
	var c: BCampaignState = ss.c
	var K: TakeoverContent = ss.K
	var cost: Dictionary = opt["cost"]
	var res: Dictionary = {"cost": {"verb": String(cost["verb"]), "n": n_of(cost, K)}, "loss": [], "gain": []}
	if String(cost["verb"]) == V_CREDITS:
		c.spend(n_of(cost, K))
	elif String(cost["verb"]) == V_LOSE_CARD:
		var op: BOperativeState = ss.runner()
		for x in sellable(ss):
			if str((x as TakeoverCardState).id) == arg:
				if c.fw_goods:
					op.fw_cards.remove_at(int(arg))
				else:
					op.deck.erase(x)
				break
		res["cost"]["id"] = int(arg)
	for l in opt.get("loss", []):
		var h: int = c.heat
		ss.heat_add(n_of(l, K))
		(res["loss"] as Array).append({"verb": V_HEAT_UP, "n": c.heat - h})
	var list: Array = opt.get("gain", [])
	if opt.has("outcomes"):
		var tot: int = 0
		for q in opt["outcomes"]:
			tot += int(q["w"])
		var x: float = c.rng.next_float() * float(tot)
		var chosen: Dictionary = (opt["outcomes"] as Array)[(opt["outcomes"] as Array).size() - 1]
		for r in opt["outcomes"]:
			x -= float(r["w"])
			if x < 0.0:
				chosen = r
				break
		list = chosen["gain"]
	for f in list:
		var g: Variant = _gain(ss, f, arg)
		if g == null and opt.has("fallback"):
			for f2 in opt["fallback"]:
				g = _gain(ss, f2, arg)
		if g != null:
			(res["gain"] as Array).append(g)
	return res


## Page `evGain`: one gain effect; null = it could not apply.
static func _gain(ss: StreetSession, f: Dictionary, arg: String) -> Variant:
	var c: BCampaignState = ss.c
	var K: TakeoverContent = ss.K
	var n: int = n_of(f, K)
	match String(f["verb"]):
		V_CREDITS:
			c.street.unb_credits += n
			return {"verb": V_CREDITS, "n": n}
		V_HEAL:
			return {"verb": V_HEAL, "n": ss.heal_run(n)}
		V_HEAT_DOWN:
			var h: int = c.heat
			c.heat = clampi(c.heat - n, 0, K.lv("heatMax"))
			return {"verb": V_HEAT_DOWN, "n": h - c.heat}
		V_IMPLANT:
			var rolled: PackedStringArray = RewardRules.roll_imps(c, 1, K)
			var k: String = ss.free_imp_event(rolled[0] if not rolled.is_empty() else "")
			if k == "":
				return null
			ss._give_imp(k)
			return {"verb": V_IMPLANT, "n": 1, "k": k}
		V_UPGRADE_CARD:
			for x in ss.upgrade_targets(ss.runner()):
				if str((x as TakeoverCardState).id) == arg:
					(x as TakeoverCardState).up = 1
					return {"verb": V_UPGRADE_CARD, "n": 1, "id": (x as TakeoverCardState).id}
			return null
		V_UPGRADE_RANDOM:
			var tg: Array = ss.upgrade_targets(ss.runner())
			if tg.is_empty():
				return null
			var card: TakeoverCardState = tg[c.rng.next_below(tg.size())]
			card.up = 1
			return {"verb": V_UPGRADE_RANDOM, "n": 1, "id": card.id}
		V_CARD_OFFER:
			ss.supply_offer(ss.runner())
			return {"verb": V_CARD_OFFER, "n": 1}
	return null


## Page `evMoves`: the legal move ids of the data event on screen, in option order (`ev:leave`, `ev:OPTION`, and `ev:OPTION:CARDID` per
## distinct card [key + upgrade] of a `choose` option). An option that cannot be taken is left out.
static func legal_ids(ss: StreetSession) -> PackedStringArray:
	var out := PackedStringArray()
	var ev: BEventData = ss.K.events.get(ss.c.offer.ev, null)
	if ev == null:
		return out
	for o in ev.options:
		var opt: Dictionary = o
		var oid: String = String(opt["id"])
		if oid == LEAVE:
			out.append("ev:" + LEAVE)
		elif String(opt.get("choose", "")) == CHOOSE_CARD:
			var seen: Dictionary = {}
			for x in choices(ss, opt):
				var cs: TakeoverCardState = x
				var key: String = "%s/%d" % [cs.k, cs.up]
				if seen.has(key):
					continue
				seen[key] = true
				if why(ss, opt, str(cs.id)) == "":
					out.append("ev:%s:%d" % [oid, cs.id])
		elif why(ss, opt, "") == "":
			out.append("ev:" + oid)
	return out


## Page `evBot` (cheap and plain, no design steering): scrub at Heat 40+, pry with 20+ credits, buy with 30+, sell a card above 14, a
## dirty job at low Heat and low credits, else leave. Returns an ev: move id.
static func bot_move(ss: StreetSession) -> String:
	var L: PackedStringArray = legal_ids(ss)
	var has := func(p: String) -> String:
		for m in L:
			if m.begins_with("ev:" + p):
				return m
		return ""
	var m: String = ""
	if ss.c.heat >= 40:
		m = has.call("scrub")
	if m == "" and ss.c.purse() >= 20:
		m = has.call("pry")
	if m == "" and ss.c.purse() >= 30:
		m = has.call("buy")
	if m == "" and ss.runner().deck.size() > 14:
		m = has.call("sell")
	if m == "" and ss.c.heat < 20 and ss.c.purse() < 20:
		m = has.call("job")
	return m if m != "" else "ev:" + LEAVE
