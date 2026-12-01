class_name RewardRules
extends RefCounted
## Campaign B reward rolls (ENGINE_ORDER D3, E4, E6; street_gen.json offer_rules): rollOffer, rollImps, rollPowers,
## the unique roll and the dominant builds, each on the page's stream in the page's draw order. Pools come from the
## data in the page's key order (BTakeoverRulesData card_order / implant_order); weights are levers.

const KIND_POWER := "POWER"
const RARITY_START := "start"
## Page rarity letters of the weight levers (rw<C|U|R><tier>, iw<C|U|R><tier>, priceCard<C|U|R>).
const RARITY_LETTER: Dictionary = {"common": "C", "uncommon": "U", "rare": "R"}
## Page drawFrom guard (draw attempts per call).
const DRAW_GUARD := 200
## The unique cost kind that adds junk cards to the deck.
const UQ_COST_JUNK := "junk"


## Page `rollOffer(R, classes, n, rich, nClass)` on the campaign stream: n cards, nClass of them from the class
## pools first, then neutral, then class again; POWER cards only when rich; shuffled at the end.
static func roll_offer(c: BCampaignState, classes: PackedStringArray, n: int, rich: bool, n_class: int, K: TakeoverContent) -> PackedStringArray:
	var cp: Array = []
	for cls in classes:
		for k in (K.classes[cls] as BClassData).class_pool:
			if not cp.has(k) and _offerable(c, k, rich, K):
				cp.append(k)
	var np: Array = []
	for k in K.rules.neutral_cards:
		if not cp.has(k) and _offerable(c, k, rich, K):
			np.append(k)
	var out: Array = []
	_draw_from(c, cp, mini(n_class, n), rich, out, K)
	_draw_from(c, np, n, rich, out, K)
	_draw_from(c, cp, n, rich, out, K)
	c.rng.shuffle(out)
	return PackedStringArray(out)


static func _offerable(c: BCampaignState, k: String, rich: bool, K: TakeoverContent) -> bool:
	if c.ban.has(k):
		return false
	var d: BCardData = K.card(k)
	if d.one_per_cell:
		for o in c.crew:
			for x in o.deck:
				if x.k == k:
					return false
	return rich or not TagReads.kind_named(d.kind, KIND_POWER, K.lv("tagHooks"))


## The rich tier of the weights: 0 normal, 1 rich, 2 rich on a tier 3+ street.
static func _tier(c: BCampaignState, rich: bool) -> int:
	if not rich:
		return 0
	return 2 if c.street != null and c.street.d_st >= 3 else 1


static func _draw_from(c: BCampaignState, pool: Array, target: int, rich: bool, out: Array, K: TakeoverContent) -> void:
	var tr: int = _tier(c, rich)
	var w: Dictionary = {}
	for r in RARITY_LETTER.keys():
		w[r] = K.lv("rw%s%d" % [RARITY_LETTER[r], tr])
	var guard: int = 0
	while out.size() < target and guard < DRAW_GUARD:
		guard += 1
		var tot: int = 0
		for k in pool:
			if not out.has(k):
				tot += int(w[K.card(k).rarity])
		if tot <= 0:
			break
		var x: float = c.rng.next_float() * float(tot)
		for k in pool:
			if out.has(k):
				continue
			x -= float(w[K.card(k).rarity])
			if x <= 0.0:
				out.append(k)
				break


## Page `rollImps(R, n)` on the campaign stream: n implants the cell does not carry, weighted by rarity (iw<r>1, or
## iw<r>2 on a tier 3+ street); spike implants only with the spikeImplants lever; exclusive pairs never together.
static func roll_imps(c: BCampaignState, n: int, K: TakeoverContent) -> PackedStringArray:
	var spikes: bool = K.lv("spikeImplants") > 0
	var pool: Array = []
	for k in K.rules.implant_order:
		if c.imps.has(k) or c.ban.has(k):
			continue
		if not spikes and (K.implants[k] as BImplantData).spike:
			continue
		if (K.implants[k] as BImplantData).new_1130 and K.lv("gap1130") == 0:  # SY16: PILOTLIGHT is never offered at gap1130 0
			continue
		var excl: bool = false
		for pair in K.street_rules.implant_exclusive:
			if (k == pair[0] and c.imps.has(pair[1])) or (k == pair[1] and c.imps.has(pair[0])):
				excl = true
		if not excl:
			pool.append(k)
	var tr: int = 2 if c.street != null and c.street.d_st >= 3 else 1
	var out: Array = []
	while out.size() < n:
		var rest: Array = pool.filter(func(k: String) -> bool: return not out.has(k))
		if rest.is_empty():
			break
		var tot: int = 0
		for k in rest:
			tot += _imp_w(k, tr, K)
		var x: float = c.rng.next_float() * float(tot)
		var got: bool = false
		for k in rest:
			x -= float(_imp_w(k, tr, K))
			if x <= 0.0:
				out.append(k)
				got = true
				break
		if not got:
			break
	return PackedStringArray(out)


static func _imp_w(k: String, tr: int, K: TakeoverContent) -> int:
	return K.lv("iw%s%d" % [RARITY_LETTER[(K.implants[k] as BImplantData).rarity], tr])


## Page `rollPowers(R, n)`: one shuffle of every POWER card (page key order, not banned) on the campaign stream; the
## first n.
static func roll_powers(c: BCampaignState, n: int, K: TakeoverContent) -> PackedStringArray:
	var L: Array = []
	for k in K.rules.card_order:
		if TagReads.kind_named(K.card(k).kind, KIND_POWER, K.lv("tagHooks")) and not c.ban.has(k):
			L.append(k)
	c.rng.shuffle(L)
	return PackedStringArray(L.slice(0, n))


## Page `domBuilds(deck)`: up to two builds whose non-starter cards make at least domShare % of the deck, by count
## then build id.
static func dom_builds(deck: Array[TakeoverCardState], K: TakeoverContent) -> PackedStringArray:
	var rows: Array = []
	var n: float = float(maxi(1, deck.size()))
	for bid in K.builds.keys():
		var B: BBuildData = K.builds[bid]
		var k: int = 0
		for c in deck:
			if K.card(c.k).rarity != RARITY_START and B.cards.has(c.k):
				k += 1
		if float(k) * 100.0 / n >= float(K.lv("domShare")):
			rows.append([String(bid), k])
	rows = ProtoNum.sort_total(rows, func(r: Array) -> int: return -int(r[1]), func(r: Array) -> String: return String(r[0]))
	var out: PackedStringArray = PackedStringArray()
	for r in rows.slice(0, 2):
		out.append(String(r[0]))
	return out


## Page `uniqueRoll(C, op)` (ENGINE_ORDER E4): every T3 rack visit counts; chance uniquePct<visit> (1..3); ONE
## draw on the unique stream; on a hit the unique list is shuffled on the SAME stream and stably sorted by score
## (4 = the unique's build is dominant in the deck, +2 its class is the runner's, +1 a build of that class); the
## first uniqueOffer are offered. Returns {opts, chance, roll, idx, done} or {} (no offer).
static func unique_roll(c: BCampaignState, op: BOperativeState, site_name: String, K: TakeoverContent) -> Dictionary:
	var idx: int = c.uq_sites.size()
	c.uq_sites.append(site_name)
	var chance: int = unique_pct(idx, K)
	var st: ProtoRng = ProtoRng.from_state(ProtoRng.unique_roll_seed(c.seed, idx))
	var roll: int = ProtoNum.js_floor(st.next_float() * 100.0)
	var have: int = 1 if c.uq_found != "" else 0
	var forced: bool = c.uq_force
	c.uq_force = false
	var per: int = K.lv("uniquePerCampaign")
	var hit: bool = per > 0 and have < per and (forced or roll < chance)
	if not hit:
		return {}
	var dom: PackedStringArray = dom_builds(op.deck if op != null else ([] as Array[TakeoverCardState]), K)
	var L: Array = []
	for k in K.rules.card_order:
		if K.card(k).unique and not c.ban.has(k):
			L.append(k)
	st.shuffle(L)
	var sc := func(k: String) -> int:
		var ud: Dictionary = K.card(k).unique_def
		var ub: String = String(ud.get("build", ""))
		var s: int = 4 if dom.has(ub) else 0
		if op != null and String(ud.get("class", "")) == op.cls:
			s += 2
		if op != null and K.builds.has(ub) and (K.builds[ub] as BBuildData).class_id == op.cls:
			s += 1
		return s
	L = ProtoNum.sort_total(L, func(k: String) -> int: return -int(sc.call(k)))
	var opts: Array = L.slice(0, K.lv("uniqueOffer"))
	return {"opts": opts, "chance": chance, "roll": roll, "idx": idx + 1, "done": false}


## Page `uniquePct(idx)`: the chance of the idx-th T3 rack visit (uniquePct1..3, the third and later use 3).
static func unique_pct(idx: int, K: TakeoverContent) -> int:
	return K.lv("uniquePct%d" % mini(3, idx + 1))


## Page `uqJunk(deck, uid)`: the junk cards a unique adds when taken (cost kind junk: n copies of its card).
static func unique_junk(k: String, K: TakeoverContent) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var cost: Dictionary = K.card(k).unique_def.get("cost", {})
	if String(cost.get("k", "")) == UQ_COST_JUNK:
		for i in int(cost.get("n", 0)):
			out.append(String(cost["card"]))
	return out
