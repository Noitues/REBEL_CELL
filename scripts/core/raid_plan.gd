class_name RaidPlan
extends RefCounted
## The raid's planning moves as player API (slice S7 part 2, raids PROVISIONAL; prototype AM buy / reroll / sell /
## equip / unequip / merge / unplace / pickTalent / buyRare / buyMod / fitMod / stripMod / train / fortify / buyDev /
## pickDev / setClay and their can* guards). Every move returns {ok: true} or {ok: false, why: <code>, text: <words>}
## (PORT_SPEC 13.2); `why_*` gives the same refusal without the move. Prices come from RaidRolls; no content id in
## code: the relic effects (merge_n, claymore), the barricade device (r_dev_wall), the stacking talents and the
## extra-trait rule come from the raid rules data.

## Page fixed engine numbers (not levers): copies of one weapon and star a merge takes (page mergeN without the
## relic), the star whose merge pays s4Fee, the top operative level (page nextXp / canTrain).
const MERGE_N: int = 3
const FEE_STAR: int = 4
const MAX_LV: int = 5
const RULE_EXTRA_TRAIT := "r_extra_trait"
const SRC_BOUGHT := "bought"
const SRC_FORTIFY := "FORTIFY %s"
const WHY_PHASE := "not_planning"
const WHY_CREDITS := "not_enough_credits"
const WHY_NO_SUCH := "no_such_thing"
const WHY_FULL := "inventory_full"
const WHY_RULE := "rule_refused"
const WHY_RESUPPLY := "resupply_no_reroll"


static func _no(why: String, text: String, extra: Dictionary = {}) -> Dictionary:
	var r: Dictionary = {"ok": false, "why": why, "text": text}
	r.merge(extra)
	return r


## {} when the raid is in its planning phase, else the refusal.
static func why_phase(s: BRaidState) -> Dictionary:
	if s.d.get("result") != null:
		return _no(WHY_PHASE, "The raid is over.")
	if String(s.d.get("phase", "")) != RaidSetup.PHASE_PLAN:
		return _no(WHY_PHASE, "The round is not in the planning phase.")
	return {}


static func _lack(s: BRaidState, cost: int, what: String) -> Dictionary:
	if int(s.d["credits"]) >= cost:
		return {}
	return _no(WHY_CREDITS, "Not enough credits: %s costs %dc, you have %dc." % [what, cost, int(s.d["credits"])], {"need": cost, "have": int(s.d["credits"])})


static func _w(s: BRaidState, wid: int) -> Variant:
	for w in s.d["wpns"]:
		if int(w["id"]) == wid:
			return w
	return null


static func _o(s: BRaidState, oid: int) -> Variant:
	for o in s.d["ops"]:
		if int(o["id"]) == oid:
			return o
	return null


static func _wn(k: RaidContent, key: String) -> String:
	return (k.weapons[key] as BWeaponData).display_name


## Page `armory(s)`: the weapons nobody holds.
static func armory(s: BRaidState) -> Array:
	return (s.d["wpns"] as Array).filter(func(w: Dictionary) -> bool: return w.get("hold") == null)


static func _relic_n(s: BRaidState, k: RaidContent, eff: String) -> int:
	var R: Dictionary = k.raid_rules().relic_effects
	for rel in R:
		if bool((s.d.get("kit", {}) as Dictionary).get(rel, false)) and (R[rel] as Dictionary).has(eff):
			return int(R[rel][eff])
	return 0


## Page `mergeN(s)`: copies a merge takes (a relic may lower it).
static func merge_n(s: BRaidState, k: RaidContent) -> int:
	var n: int = _relic_n(s, k, "merge_n")
	return n if n > 0 else MERGE_N


## Page `sellValue(s, w)`: the shop price times mergeN per star (up to sellStarCap).
static func sell_value(s: BRaidState, k: RaidContent, w: Dictionary) -> int:
	return RaidRolls.weapon_cost(s, k, String(w["k"])) * int(pow(merge_n(s, k), mini(int(w["st"]), s.lv.sell_star_cap) - 1))


static func merge_fee(s: BRaidState, st: int) -> int:
	return s.lv.s4_fee if st + 1 >= FEE_STAR else 0


static func reroll_cost(s: BRaidState) -> int:
	return s.lv.reroll + s.lv.reroll_step * int(s.d.get("rrN", 0))


static func mod_cost(s: BRaidState, k: RaidContent, key: String) -> int:
	return maxi(1, (k.mods[key] as BModData).cost - RaidRolls.haggle(s, k) - RaidAssist.price_off(s))  # SY30: BANKER's raid assist


static func train_cost(s: BRaidState) -> int:
	return s.lv.train_base + s.lv.train_step * int(s.d.get("trained", 0))


static func fort_sites(s: BRaidState) -> Array:
	return ((s.d.get("gspec", {}) as Dictionary).get("sites", []) as Array).filter(func(x: Dictionary) -> bool: return bool(x.get("claimed", false)) and not bool(x.get("source", false)))


static func fort_cost(s: BRaidState) -> int:
	return s.lv.fort_base + s.lv.fort_step * int(s.d.get("fort", 0))


static func _bag_mod(s: BRaidState, key: String) -> void:
	if not s.d.has("minv") or s.d["minv"] == null:
		s.d["minv"] = []
	if not s.d.has("mid") or s.d["mid"] == null:
		s.d["mid"] = 1
	(s.d["minv"] as Array).append({"id": int(s.d["mid"]), "k": key})
	s.d["mid"] = int(s.d["mid"]) + 1


# ---------------------------------------------------------------- the shop

static func why_buy(s: BRaidState, k: RaidContent, i: int) -> Dictionary:
	var shop: Array = s.d.get("shop", [])
	if i < 0 or i >= shop.size() or shop[i] == null:
		return _no(WHY_NO_SUCH, "No weapon in that shop slot.")
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	var key: String = String(shop[i])
	var l: Dictionary = _lack(s, RaidRolls.weapon_cost(s, k, key), "the %s" % _wn(k, key))
	if not l.is_empty():
		return l
	if armory(s).size() >= s.lv.armory:
		return _no(WHY_FULL, "The inventory is full (%d slots): sell, equip or merge first." % s.lv.armory)
	return {}


static func buy(s: BRaidState, k: RaidContent, i: int) -> Dictionary:
	var why: Dictionary = why_buy(s, k, i)
	if not why.is_empty():
		return why
	var key: String = String(s.d["shop"][i])
	s.d["credits"] = int(s.d["credits"]) - RaidRolls.weapon_cost(s, k, key)
	RaidAssist.spend_off(s)
	s.d["shop"][i] = null
	(s.d["wpns"] as Array).append({"id": int(s.d["wid"]), "k": key, "st": 1, "hold": null})
	s.d["wid"] = int(s.d["wid"]) + 1
	return {"ok": true}


static func why_reroll(s: BRaidState) -> Dictionary:
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	if RaidRolls.is_resupply(s) and s.lv.resupply_reroll == 0:
		return _no(WHY_RESUPPLY, "No reroll in the Resupply: from round 2 the shop is the Resupply, and only the round 1 Armory rerolls.")
	if int(s.d.get("freeRR", 0)) > 0:
		return {}
	return _lack(s, reroll_cost(s), "a reroll")


static func reroll(s: BRaidState, k: RaidContent) -> Dictionary:
	var why: Dictionary = why_reroll(s)
	if not why.is_empty():
		return why
	if int(s.d.get("freeRR", 0)) > 0:
		s.d["freeRR"] = int(s.d["freeRR"]) - 1
	else:
		s.d["credits"] = int(s.d["credits"]) - reroll_cost(s)
		s.d["rrN"] = int(s.d.get("rrN", 0)) + 1
	RaidRolls.roll_weapon_shop(s, k)
	return {"ok": true}


static func why_sell(s: BRaidState, wid: int) -> Dictionary:
	var w: Variant = _w(s, wid)
	if w == null:
		return _no(WHY_NO_SUCH, "No such weapon.")
	if w.get("own") != null:
		return _no(WHY_RULE, "A starter weapon cannot be sold.")
	return why_phase(s)


static func sell(s: BRaidState, k: RaidContent, wid: int) -> Dictionary:
	var why: Dictionary = why_sell(s, wid)
	if not why.is_empty():
		return why
	var w: Dictionary = _w(s, wid)
	s.d["credits"] = int(s.d["credits"]) + sell_value(s, k, w)
	if w.get("mod") != null:
		_bag_mod(s, String(w["mod"]))
	(s.d["wpns"] as Array).erase(w)
	RaidPlacement.normalize(s, k)
	return {"ok": true}


# ---------------------------------------------------------------- weapons on operatives

static func why_equip(s: BRaidState, wid: int, oid: int) -> Dictionary:
	var w: Variant = _w(s, wid)
	var o: Variant = _o(s, oid)
	if w == null or o == null:
		return _no(WHY_NO_SUCH, "No such weapon or operative.")
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	if w.get("hold") != null and int(w["hold"]) == oid:
		return _no(WHY_RULE, "%s already holds it." % String(o["cs"]))
	if RaidDock.sup_kept(s, w, oid):
		var ow: Variant = _o(s, w["own"] if w.get("own") != null else w["lk"])  # v43: a locker gun names its locker's owner
		return _no(RaidDock.WHY_SUP_KEPT, "%s covers from next door with its own guns: they stay with it in this fight." % String(ow["cs"]))
	return {}


## Page `equip`: a full operative swaps its last weapon to where this one came from.
static func equip(s: BRaidState, k: RaidContent, wid: int, oid: int) -> Dictionary:
	var why: Dictionary = why_equip(s, wid, oid)
	if not why.is_empty():
		return why
	var w: Dictionary = _w(s, wid)
	var o: Dictionary = _o(s, oid)
	var A := RaidActs.make(s, k)
	var h: Array = A.held(o)
	if h.size() >= A.slots(o):
		(h[-1] as Dictionary)["hold"] = w.get("hold")
		(h[-1] as Dictionary)["sock"] = null
	w["hold"] = oid
	w["sock"] = null
	RaidPlacement.normalize(s, k)
	return {"ok": true}


static func unequip(s: BRaidState, k: RaidContent, wid: int) -> Dictionary:
	var w: Variant = _w(s, wid)
	if w == null or w.get("hold") == null:
		return _no(WHY_NO_SUCH, "That weapon is not equipped.")
	if s.d.get("result") != null:
		return _no(WHY_PHASE, "The raid is over.")
	w["hold"] = null
	w["sock"] = null
	RaidPlacement.normalize(s, k)
	return {"ok": true}


## Page `starterAt(s, k, st)`.
static func starter_at(s: BRaidState, key: String, st: int) -> Variant:
	var g: Array = (s.d["wpns"] as Array).filter(func(w: Dictionary) -> bool: return w.get("own") != null and String(w["k"]) == key and int(w["st"]) == st)
	g.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	return g[0] if not g.is_empty() else null


## Page `mergePlan(s, k, st)`: the copies a merge uses (a starter copy first and kept), the one kept, the ones gone;
## null = no merge.
static func merge_plan(s: BRaidState, k: RaidContent, key: String, st: int) -> Variant:
	if st >= s.lv.star_max or st < 1 or not k.weapons.has(key):
		return null
	var n: int = merge_n(s, k)
	var g: Array = (s.d["wpns"] as Array).filter(func(w: Dictionary) -> bool: return String(w["k"]) == key and int(w["st"]) == st and w.get("own") == null)
	g.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ha: int = 0 if a.get("hold") == null else 1
		var hb: int = 0 if b.get("hold") == null else 1
		return ha < hb or (ha == hb and int(a["id"]) < int(b["id"])))
	var sw: Variant = starter_at(s, key, st)
	if sw != null:
		if g.size() < n - 1:
			return null
		var use: Array = [sw] + g.slice(0, n - 1)
		return {"k": key, "st": st, "use": use, "keep": sw, "gone": use.filter(func(w: Dictionary) -> bool: return w != sw), "starter": true}
	if g.size() < n:
		return null
	var use2: Array = g.slice(0, n)
	var eq: Array = use2.filter(func(w: Dictionary) -> bool: return w.get("hold") != null)
	var pool: Array = (eq if not eq.is_empty() else use2).duplicate()
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	var keep: Dictionary = pool[0]
	return {"k": key, "st": st, "use": use2, "keep": keep, "gone": use2.filter(func(w: Dictionary) -> bool: return w != keep), "starter": false}


static func why_merge(s: BRaidState, k: RaidContent, key: String, st: int) -> Dictionary:
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	if merge_plan(s, k, key, st) == null:
		return _no(WHY_RULE, "A merge needs %d copies of one weapon at the same star (a starter copy counts), below the top star." % merge_n(s, k))
	return _lack(s, merge_fee(s, st), "the star %d merge" % (st + 1))


static func merge(s: BRaidState, k: RaidContent, key: String, st: int) -> Dictionary:
	var why: Dictionary = why_merge(s, k, key, st)
	if not why.is_empty():
		return why
	var p: Dictionary = merge_plan(s, k, key, st)
	s.d["credits"] = int(s.d["credits"]) - merge_fee(s, st)
	for w in p["gone"]:
		if w.get("mod") != null:
			_bag_mod(s, String(w["mod"]))
	for w in p["gone"]:
		(s.d["wpns"] as Array).erase(w)
	p["keep"]["st"] = st + 1
	RaidPlacement.normalize(s, k)
	return {"ok": true}


# ---------------------------------------------------------------- operatives

## Page `unplace` (bench): the operative leaves its cell and remembers it.
static func bench(s: BRaidState, oid: int) -> Dictionary:
	var o: Variant = _o(s, oid)
	if o == null or o.get("spot") == null:
		return _no(WHY_NO_SUCH, "That operative is not placed.")
	if RaidDock.on(s):
		return _no(WHY_RULE, "%s is a beacon: it stays on its site." % String(o["cs"]))
	o["last"] = o["spot"]
	o["spot"] = null
	return {"ok": true}


static func why_talent(s: BRaidState, oid: int, i: int) -> Dictionary:
	var o: Variant = _o(s, oid)
	if o == null:
		return _no(WHY_NO_SUCH, "No such operative.")
	var offers: Array = o.get("offers", [])
	if offers.is_empty() or i < 0 or i >= (offers[0] as Array).size():
		return _no(WHY_NO_SUCH, "%s has no such talent offer." % String(o["cs"]))
	if s.d.get("result") != null:
		return _no(WHY_PHASE, "The raid is over.")
	return {}


## SY17 (page `skipTalent`, move `talent:OID@skip`): discards the waiting sheet offer of a full ring (the whole offer; the wheel is untouched,
## nothing is paid or refunded). Legal only at sheetFull 1 (`s.sheet_full`) for a sheet whose ring has no empty segment.
static func skip_talent(s: BRaidState, k: RaidContent, oid: int, norm: bool = true) -> Dictionary:
	var o: Variant = _o(s, oid)
	if o == null:
		return _no(WHY_NO_SUCH, "No such operative.")
	if s.d.get("result") != null:
		return _no(WHY_PHASE, "The raid is over.")
	var wy: Dictionary = TalentWheel2.why_skip(o, s.sheet_full) if TalentWheel2.is_w2(o.get("wheel")) else TalentWheel.why_skip(o, s.sheet_full)
	if not wy.is_empty():
		return _no(WHY_RULE, String(wy["text"]))
	TalentWheel.skip(o)
	if norm:
		RaidPlacement.normalize(s, k)
	return {"ok": true}


## Page `pickTalent(s, oid, i)`: the talent (and the extra-trait talent's trait) is learned; a later offer that now
## holds a talent the operative owns (and that does not stack) swaps it for the first free one.
## PTT2a: a wheel operative's pick places it (`place`: sticker j of a sheet on segment place[j] of its ring, "" = in order; a
## signature goes on the core); no later offer can hold it (the wheel's offers never repeat a waiting talent).
static func pick_talent(s: BRaidState, k: RaidContent, oid: int, i: int, norm: bool = true, place: String = "") -> Dictionary:
	var why: Dictionary = why_talent(s, oid, i)
	if not why.is_empty():
		return why
	var o: Dictionary = _o(s, oid)
	if TalentWheel2.is_w2(o.get("wheel")):  # SY28 (page wWhy / wPick dispatch to g1Why / g1Pick for a wheel2 wheel)
		var e2: Dictionary = o["offers"][0][i]
		var why2: String = TalentWheel2.why_pick(o, e2, place, s.sticker_fixed)
		if why2 != "":
			return _no(WHY_RULE, why2)
		TalentWheel2.pick(o, e2, place)
		(o["offers"] as Array).remove_at(0)
		if norm:
			RaidPlacement.normalize(s, k)
		return {"ok": true}
	if TalentWheel.on(o):
		var e: Dictionary = o["offers"][0][i]
		var wy: Dictionary = TalentWheel.why_pick(o, e, place)
		if not wy.is_empty():
			return _no(WHY_RULE, String(wy["text"]))
		TalentWheel.pick(o, e, place)
		if e.get("tr") != null and not (o["traits"] as Array).has(e["tr"]):
			(o["traits"] as Array).append(e["tr"])
		(o["offers"] as Array).remove_at(0)
		if norm:
			RaidPlacement.normalize(s, k)
		return {"ok": true}
	if place != "":
		return _no(WHY_NO_SUCH, "%s has no talent wheel to place on." % String(o["cs"]))
	apply_talent(o, o["offers"][0][i], k)
	(o["offers"] as Array).remove_at(0)
	var R: BRaidRulesData = k.raid_rules()
	for off in o["offers"]:
		for j in (off as Array).size():
			var x: Dictionary = off[j]
			if not R.talent_stack.has(String(x["k"])) and (o["tal"] as Array).has(x["k"]):
				for key in R.talent_order:
					var extra: bool = RaidActs._rule_in(RaidActs._ops(k.talents.get(key)), RULE_EXTRA_TRAIT)
					if extra or not (R.talent_stack.has(key) or not (o["tal"] as Array).has(key)):
						continue
					if (off as Array).any(func(y: Dictionary) -> bool: return String(y["k"]) == key):
						continue
					off[j] = {"k": key}
					break
	if norm:
		RaidPlacement.normalize(s, k)
	return {"ok": true}


## Page `applyTal(o, e)`: the talent joins; the extra-trait talent adds the trait named on the offer.
static func apply_talent(o: Dictionary, e: Dictionary, k: RaidContent) -> void:
	(o["tal"] as Array).append(e["k"])
	if RaidActs._rule_in(RaidActs._ops(k.talents.get(String(e["k"]))), RULE_EXTRA_TRAIT) and e.get("tr") != null and not (o["traits"] as Array).has(e["tr"]):
		(o["traits"] as Array).append(e["tr"])


static func why_train(s: BRaidState, oid: int) -> Dictionary:
	var o: Variant = _o(s, oid)
	if o == null:
		return _no(WHY_NO_SUCH, "No such operative.")
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	if int(o["lv"]) >= MAX_LV:
		return _no(WHY_RULE, "%s is at the top level." % String(o["cs"]))
	if int(s.d.get("trained", 0)) >= s.lv.train_max:
		return _no(WHY_RULE, "Training is used up for this raid (%d)." % s.lv.train_max)
	for x in s.d["ops"]:
		if not (x.get("offers", []) as Array).is_empty():
			return _no(WHY_RULE, "Pick the waiting talent first.")
	return _lack(s, train_cost(s), "training")


## Page `train`: XP for credits; a level-up rolls its talent offer.
static func train(s: BRaidState, k: RaidContent, oid: int) -> Dictionary:
	var why: Dictionary = why_train(s, oid)
	if not why.is_empty():
		return why
	var o: Dictionary = _o(s, oid)
	s.d["credits"] = int(s.d["credits"]) - train_cost(s)
	s.d["trained"] = int(s.d.get("trained", 0)) + 1
	o["xp"] = int(o["xp"]) + s.lv.train_xp
	while int(o["lv"]) < MAX_LV and int(o["xp"]) >= int(s.lv.get("xp%d" % (int(o["lv"]) + 1))):
		o["lv"] = int(o["lv"]) + 1
		RaidRolls.level_up(s, k, o)
	return {"ok": true}


# ---------------------------------------------------------------- the round-3 rare offer, mods, devices, the claymore

static func why_rare(s: BRaidState) -> Dictionary:
	var a: Variant = s.d.get("auction")
	if not a is Dictionary or a.get("wpn") == null or bool(a.get("wTaken", false)):
		return _no(WHY_NO_SUCH, "No rare weapon is on offer.")
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	var l: Dictionary = _lack(s, s.lv.rare_cost, "the rare weapon")
	if not l.is_empty():
		return l
	if armory(s).size() >= s.lv.armory:
		return _no(WHY_FULL, "The inventory is full (%d slots)." % s.lv.armory)
	return {}


static func buy_rare(s: BRaidState) -> Dictionary:
	var why: Dictionary = why_rare(s)
	if not why.is_empty():
		return why
	var a: Dictionary = s.d["auction"]
	s.d["credits"] = int(s.d["credits"]) - s.lv.rare_cost
	(s.d["wpns"] as Array).append({"id": int(s.d["wid"]), "k": a["wpn"]["k"], "st": a["wpn"]["st"], "hold": null})
	s.d["wid"] = int(s.d["wid"]) + 1
	a["wTaken"] = true
	return {"ok": true}


static func why_mbuy(s: BRaidState, k: RaidContent, i: int) -> Dictionary:
	var ms: Array = s.d.get("mshop", []) if s.d.get("mshop") is Array else []
	if i < 0 or i >= ms.size() or ms[i] == null:
		return _no(WHY_NO_SUCH, "No mod in that shop slot.")
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	var l: Dictionary = _lack(s, mod_cost(s, k, String(ms[i])), "the mod")
	if not l.is_empty():
		return l
	if (s.d.get("minv", []) as Array).size() >= s.lv.mod_bag:
		return _no(WHY_FULL, "The mod bag is full (%d)." % s.lv.mod_bag)
	return {}


static func buy_mod(s: BRaidState, k: RaidContent, i: int) -> Dictionary:
	var why: Dictionary = why_mbuy(s, k, i)
	if not why.is_empty():
		return why
	var key: String = String(s.d["mshop"][i])
	s.d["credits"] = int(s.d["credits"]) - mod_cost(s, k, key)
	RaidAssist.spend_off(s)
	s.d["mshop"][i] = null
	_bag_mod(s, key)
	return {"ok": true}


static func why_fit(s: BRaidState, k: RaidContent, mid: int, wid: int) -> Dictionary:
	var m: Variant = null
	for x in s.d.get("minv", []):
		if int(x["id"]) == mid:
			m = x
	if m == null:
		return _no(WHY_NO_SUCH, "No such mod in the bag.")
	var w: Variant = _w(s, wid)
	if w == null:
		return _no(WHY_NO_SUCH, "No such weapon.")
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	if w.get("mod") != null:
		return _no(WHY_RULE, "%s already carries %s: strip it first." % [_wn(k, String(w["k"])), (k.mods[String(w["mod"])] as BModData).display_name])
	return {}


static func fit_mod(s: BRaidState, k: RaidContent, mid: int, wid: int) -> Dictionary:
	var why: Dictionary = why_fit(s, k, mid, wid)
	if not why.is_empty():
		return why
	var m: Dictionary = {}
	for x in s.d["minv"]:
		if int(x["id"]) == mid:
			m = x
	(s.d["minv"] as Array).erase(m)
	_w(s, wid)["mod"] = m["k"]
	return {"ok": true}


static func why_strip(s: BRaidState, wid: int) -> Dictionary:
	var w: Variant = _w(s, wid)
	if w == null or w.get("mod") == null:
		return _no(WHY_NO_SUCH, "That weapon carries no mod.")
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	return _lack(s, s.lv.mod_fee, "stripping a mod")


static func strip_mod(s: BRaidState, wid: int) -> Dictionary:
	var why: Dictionary = why_strip(s, wid)
	if not why.is_empty():
		return why
	var w: Dictionary = _w(s, wid)
	s.d["credits"] = int(s.d["credits"]) - s.lv.mod_fee
	_bag_mod(s, String(w["mod"]))
	w["mod"] = null
	return {"ok": true}


static func why_fort(s: BRaidState) -> Dictionary:
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	if int(s.d.get("fort", 0)) >= mini(s.lv.fort_max, fort_sites(s).size()):
		return _no(WHY_RULE, "No claimed site on the route is left to fortify.")
	return _lack(s, fort_cost(s), "fortifying a site")


static func _barricade(k: RaidContent) -> String:
	for dk in k.raid_rules().device_order:
		if k.device_has(dk, RaidSetup.R_DEV_WALL):
			return dk
	return ""


## Page `fortify`: a sturdier barricade for the next claimed site, placed on the site's slot cell when it may stand.
static func fortify(s: BRaidState, k: RaidContent) -> Dictionary:
	var why: Dictionary = why_fort(s)
	if not why.is_empty():
		return why
	var site: Dictionary = fort_sites(s)[int(s.d.get("fort", 0))]
	s.d["credits"] = int(s.d["credits"]) - fort_cost(s)
	var bar: String = _barricade(k)
	var nd: Dictionary = {"id": int(s.d["did"]), "k": bar, "src": SRC_FORTIFY % String(site["id"]), "hp": RaidPlacement.dev_hp0(s, k, bar) + s.lv.fort_hp}
	s.d["did"] = int(s.d["did"]) + 1
	(s.d["dinv"] as Array).append(nd)
	s.d["fort"] = int(s.d.get("fort", 0)) + 1
	for sl in s.d.get("slots", []):
		if String(sl["id"]) == String(site["id"]):
			if s.lv.site_slots != 0 and RaidPlacement.why_dev(s, k, int(nd["id"]), int(sl["cell"])) == null:
				RaidPlacement.place_dev(s, k, int(nd["id"]), int(sl["cell"]))
			break
	return {"ok": true}


static func why_dbuy(s: BRaidState, k: RaidContent, i: int) -> Dictionary:
	var ds: Array = s.d.get("dshop", [])
	if i < 0 or i >= ds.size() or ds[i] == null:
		return _no(WHY_NO_SUCH, "No device in that shop slot.")
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	return _lack(s, RaidRolls.device_cost(s, k, String(ds[i])), "the device")


static func buy_dev(s: BRaidState, k: RaidContent, i: int) -> Dictionary:
	var why: Dictionary = why_dbuy(s, k, i)
	if not why.is_empty():
		return why
	var key: String = String(s.d["dshop"][i])
	s.d["credits"] = int(s.d["credits"]) - RaidRolls.device_cost(s, k, key)
	RaidAssist.spend_off(s)
	s.d["dshop"][i] = null
	(s.d["dinv"] as Array).append({"id": int(s.d["did"]), "k": key, "src": SRC_BOUGHT})
	s.d["did"] = int(s.d["did"]) + 1
	return {"ok": true}


## Page `pickDev`: a placed device goes back to the device inventory with its health.
static func pick_dev(s: BRaidState, id: int) -> Dictionary:
	var d: Variant = null
	for x in s.d["dev"]:
		if int(x["id"]) == id:
			d = x
	if d == null:
		return _no(WHY_NO_SUCH, "No such placed device.")
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	(s.d["dev"] as Array).erase(d)
	(s.d["dinv"] as Array).append({"id": d["id"], "k": d["k"], "src": d.get("src"), "hp": d["hp"]})
	return {"ok": true}


static func why_clay(s: BRaidState, k: RaidContent, c: int) -> Dictionary:
	var p: Dictionary = why_phase(s)
	if not p.is_empty():
		return p
	if _relic_n(s, k, "claymore") == 0:
		return _no(WHY_RULE, "The claymore needs its relic.")
	if c < 0 or c >= s.grid.cells.size():
		return _no(WHY_NO_SUCH, "No such cell.")
	var cl: RaidGrid.Cell = s.grid.cells[c]
	if not cl.road or cl.hq or cl.entry >= 0 or RaidPlacement._lost(s, c):
		return _no(WHY_RULE, "The claymore goes on a road cell the front has not passed (not an entry, not the Safehouse).")
	return {}


## Page `setClay`: the claymore's cell (the same cell again takes it back).
static func set_clay(s: BRaidState, k: RaidContent, c: int) -> Dictionary:
	var why: Dictionary = why_clay(s, k, c)
	if not why.is_empty():
		return why
	s.d["clay"] = null if s.d.get("clay") != null and int(s.d["clay"]) == c else c
	return {"ok": true}


# ---------------------------------------------------------------- the move grammar (page doMove0, raid screen)

## One planning move by its page id: buy:I, reroll, sell:W, equip:W:O | pair:W@O, unequip:W | unpair:W, merge:K:ST,
## place:O@CELL, bench:O, talent:O@I (PTT2a, a wheel sheet: talent:O@I@P, P = the segment of each sticker; SY17: talent:O@skip discards the sheet of a full ring), rare, mbuy:I, mfit:M@W, mstrip:W, train:O, fort, dbuy:I, dplace:D@CELL, dpick:D,
## clay:CELL. A pending talent offer blocks every move but `talent`.
static func move(s: BRaidState, k: RaidContent, a: String, b: String) -> Dictionary:
	if s.d.get("result") != null:
		return _no(WHY_PHASE, "The raid is over.")
	if a != "talent":
		for o in s.d["ops"]:
			if not (o.get("offers", []) as Array).is_empty():
				return _no(WHY_RULE, "%s has a talent to pick first." % String(o["cs"]))
	var xy: PackedStringArray = b.split("@")
	var n1: int = _ref(s, xy[0]) if xy.size() > 0 else -1
	var n2: int = _ref(s, xy[1]) if xy.size() > 1 else -1
	match a:
		"buy":
			return buy(s, k, n1)
		"reroll":
			return reroll(s, k)
		"sell":
			return sell(s, k, n1)
		"equip", "pair":
			var wi: int = n1
			var oi: int = n2
			if a == "equip":
				var q: PackedStringArray = b.split(":")
				wi = int(q[0]) if q.size() > 0 and q[0].is_valid_int() else -1
				oi = int(q[1]) if q.size() > 1 and q[1].is_valid_int() else -1
			return equip(s, k, wi, oi)
		"unequip", "unpair":
			return unequip(s, k, n1)
		"merge":
			var mq: PackedStringArray = b.split(":")
			if mq.size() != 2 or not mq[1].is_valid_int():
				return _no(WHY_NO_SUCH, "merge:WEAPON:STAR.")
			return merge(s, k, mq[0], int(mq[1]))
		"place":
			var why: Variant = RaidPlacement.why_place(s, k, n1, n2)
			if why != null:
				return _no(WHY_RULE, String(why))
			RaidPlacement.place(s, k, n1, n2)
			return {"ok": true}
		"bench":
			return bench(s, n1)
		"dock":
			return RaidDock.dock(s, k, n1, n2)
		"undock":
			return RaidDock.undock(s, n1)
		"talent":
			if xy.size() == 2 and xy[1] == "skip":
				return skip_talent(s, k, n1)
			return pick_talent(s, k, n1, n2, true, xy[2] if xy.size() > 2 else "")
		"rare":
			return buy_rare(s)
		"mbuy":
			return buy_mod(s, k, n1)
		"mfit":
			return fit_mod(s, k, n1, n2)
		"mstrip":
			return strip_mod(s, n1)
		"train":
			return train(s, k, n1)
		"fort":
			return fortify(s, k)
		"dbuy":
			return buy_dev(s, k, n1)
		"dplace":
			var wd: Variant = RaidPlacement.why_dev(s, k, n1, n2)
			if wd != null:
				return _no(WHY_RULE, String(wd))
			RaidPlacement.place_dev(s, k, n1, n2)
			return {"ok": true}
		"dpick":
			return pick_dev(s, n1)
		"clay":
			return set_clay(s, k, n1)
		"assist":  # SY30 (G3, page `assist:OID@TARGET`): a bench assist, planning only; TARGET = a node, a unit id or a device id
			if xy.size() != 2 or not xy[0].is_valid_int() or n2 < 0:
				return _no(WHY_NO_SUCH, "assist:OPERATIVE@TARGET.")
			var ar: Dictionary = RaidAssist.apply(s, k, n1, n2)
			if not bool(ar["ok"]):
				return _no(WHY_RULE, "This bench assist cannot be used now (%s)." % String(ar["why"]), {"rule": String(ar["why"])})
			return ar
	return _no(WHY_NO_SUCH, "Not a raid move: %s." % a)


## A cell or id reference: a number, or a cell name such as B4 (page cellRef).
static func _ref(s: BRaidState, v: String) -> int:
	if v.is_valid_int():
		return int(v)
	var rx := RegEx.create_from_string("^[A-Za-z]\\d+$")
	if rx.search(v) != null and s.grid != null:
		return RaidLayout.cell_ref(v, s.grid.w)
	return -1
