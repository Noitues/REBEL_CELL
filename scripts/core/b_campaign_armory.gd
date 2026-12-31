class_name BCampaignArmory
extends RefCounted
## The city armory of the Campaign B campaign (prototype v44, campaign lever armoryRule; 0 = v43 exactly; raids
## PROVISIONAL). Every station (a claimed site with an operative, our HQ when an operative is there) sells
## armoryCityOffers weapons and armoryCityDevices devices between raids, rolled with the raid shop's own rolls from a
## seed per station id + raid count + campaign seed: fixed on reopen, new once the next raid resolves; paid with
## campaign credits; no reroll; open on the city map only. Moves `arm:w:STATION:I@OPID` (the weapon into that
## operative's locker: equipped if a slot is free, else a spare, refused at lockerMax spares) and `arm:d:STATION:I`
## (the device into the station's stock, cap siteStockMax). The stock arrives in that station's raid inventory
## (page makeRaid), leaves the stock at deploy, the unplaced stock devices come back at raid end, and a site taken
## back loses its stock. At raid end the site's unequipped drafted weapons go to the defender's locker (page armKeep).
## Pure: every number is a lever, every random draw is the page's seeded roll.

const WHY_ARMORY := "armory_refused"
const WHY_CREDITS := "not_enough_credits"
## Page stock key of our HQ (`C.siteStock.HQ`).
const HQ := "HQ"
## Page device source tag of a stock device in the raid inventory (`{src: "stock"}`).
const SRC_STOCK := "stock"
## Page move kinds: w = a weapon into a locker, d = a device into the stock.
const KIND_W := "w"
const KIND_D := "d"
## The site kind of a raid operative's station (`stn.kind`).
const STN_SITE := "site"

var _w: WeakRef = null
var g: BCampaignSession:
	get:
		return _w.get_ref() as BCampaignSession


static func make(p_g: BCampaignSession) -> BCampaignArmory:
	var a := BCampaignArmory.new()
	a._w = weakref(p_g)
	return a


func _c() -> BCampaignState:
	return g.c


func lv(id: String) -> int:
	return g.K.lv(id)


## The armory rule is on (campaign lever armoryRule).
func on() -> bool:
	return lv("armoryRule") != 0 and not g.old_raid_out


# ---------------------------------------------------------------- seeds and offers

## Page `armSeed(C, st)`: (imul(C.seed, 92821) + imul(raids + 1, 68917) + imul(hash(st), 7919)) | 0, hash = the
## page's h = imul(h, 31) + char code over the station id.
static func arm_seed(c_seed: int, raids_n: int, st: String) -> int:
	var h: int = 0
	for i in st.length():
		h = ProtoNum.to_int32_f(float(ProtoNum.imul(h, 31)) + float(st.unicode_at(i)))
	return ProtoNum.to_int32_f(float(ProtoNum.imul(c_seed, 92821)) + float(ProtoNum.imul(raids_n + 1, 68917)) + float(ProtoNum.imul(h, 7919)))


## Page `armoryRoll` state seed: (imul(seed, 0x9E3779B1) ^ 0x41726D) | 0.
static func roll_state_seed(seed: int) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(ProtoNum.to_int32(seed), 0x9E3779B1) ^ 0x41726D)


## The stand-in raid state the page's armoryRoll draws on: the raid levers with the workshop's (page
## {...AM.LVDEF, ...wsLv(C)}), the campaign kit, no ban, raidNo = raids so far + 1, its own rng.
func _stub(seed: int) -> BRaidState:
	var C := _c()
	var s := BRaidState.new()
	s.lv = g.RK.cfg.duplicate()
	BRaidState.apply_levers(s.lv, g.raid.ws_lv())
	s.d = {"rng": roll_state_seed(seed), "kit": C.kit.duplicate(true), "ban": [], "raidNo": C.raids.size() + 1, "ops": [],
		"noTraits": false, "tOnly": null}
	return s


## Page `armOffers(C, st)`: {w: [weapon key or null], d: [device key], wp: [price], dp: [price], sold: {w, d}}.
func offers(st: String) -> Dictionary:
	var C := _c()
	var s: BRaidState = _stub(arm_seed(C.seed, C.raids.size(), st))
	var R: BRaidRulesData = g.RK.raid_rules()
	var p: Array = RaidRolls.weapon_pool(s, g.RK)
	var w: Array = []
	var wp: Array = []
	for i in lv("armoryCityOffers"):
		var k: Variant = RaidRolls.rar_pick(s, g.RK, p, func(key: String) -> int: return RaidRolls.RARITY.find((g.RK.weapons[key] as BWeaponData).rarity)) if not p.is_empty() else null
		w.append(k)
		wp.append(RaidRolls.weapon_cost(s, g.RK, String(k)) if k != null else 0)
	var d: Array = []
	var dp: Array = []
	for i in lv("armoryCityDevices"):
		var k: String = String(RaidRolls.rar_pick(s, g.RK, Array(R.device_order), func(key: String) -> int: return (g.RK.devices[key] as BDeviceData).rar))
		d.append(k)
		dp.append(RaidRolls.device_cost(s, g.RK, k))
	return {"w": w, "d": d, "wp": wp, "dp": dp, "sold": sold_of(st)}


## Page `armSoldOf(C, st)`: the offers of station `st` bought since the last raid resolved.
func sold_of(st: String) -> Dictionary:
	var A: Dictionary = _c().arm_sold
	if A.is_empty() or int(A.get("n", -1)) != _c().raids.size() or not A.has(st):
		return {"w": [], "d": []}
	return A[st]


# ---------------------------------------------------------------- stations, lockers, stock

## Page `armStations(C)`: HQ (if an operative is there) and every claimed site with one, each with its operatives by id.
func stations() -> Array:
	var out: Array = []
	if not on() or not g.stationing():
		return out
	var ids: Array = [BCampaignState.HQ]
	ids.append_array(g.claimed_ids())
	for id in ids:
		var ops: Array[BOperativeState] = g.occupants(String(id))
		ops.sort_custom(func(a: BOperativeState, b: BOperativeState) -> bool: return a.id < b.id)
		if not ops.is_empty():
			out.append({"id": String(id), "ops": ops})
	return out


func _station(st: String) -> Dictionary:
	for S in stations():
		if String(S["id"]) == st:
			return S
	return {}


## Page `armSpare(op)`: the spare (unequipped) weapons in the operative's locker.
static func spares(o: BOperativeState) -> int:
	var n: int = 0
	for e in o.keep:
		if e.get(BCampaignRaid.F_LK) != null and int(e[BCampaignRaid.F_LK]) != 0 and int(e.get("eq", 0)) == 0:
			n += 1
	return n


## Page `armEquips(C, op)`: a weapon slot of the operative is free for a locker weapon (equipped entries < slots).
func equips(o: BOperativeState) -> bool:
	var n: int = 0
	for e in o.keep:
		if e.get(BCampaignRaid.F_LK) != null and int(e[BCampaignRaid.F_LK]) != 0 and int(e.get("eq", 0)) != 0:
			n += 1
	var s: BRaidState = _stub(0)
	var r: Dictionary = g.raid.op_record(o)
	r["xslot"] = int((_c().up["slots"] as Dictionary).get(o.id, 0))
	return n < RaidActs.make(s, g.RK).slots(r)


## Page `stockOf(C, key)`: the devices of a station's stock (a site no longer claimed has none).
func stock_of(key: String) -> Array:
	var S: Dictionary = _c().site_stock
	if not S.has(key):
		return []
	if key != HQ:
		var site: Dictionary = _c().site(key)
		if site.is_empty() or String(site["state"]) != "claimed":
			return []
	return S[key]


## Page `pruneStock(C)`: a site no longer claimed loses its stock.
func prune() -> void:
	var S: Dictionary = _c().site_stock
	for k in S.keys():
		if String(k) == HQ:
			continue
		var site: Dictionary = _c().site(String(k))
		if site.is_empty() or String(site["state"]) != "claimed":
			S.erase(k)


## Page `stockKey(C)`: the stock a raid draws on (the raided site for a site raid, else HQ).
func stock_key() -> String:
	var rt: Variant = _c().rctx.get("route")
	if rt is Dictionary and (rt as Dictionary).get("sr") != null:
		return String((rt as Dictionary)["sr"]["target"])
	return HQ


# ---------------------------------------------------------------- the buy

## Page `armWhy(C, kind, st, i, opId, mg)`: {} = the buy is legal, else the refusal (code, rule and the words). `mg`
## (v46, mergeAnytime) = buy and merge at once: the bought weapon is never stored, so a full locker does not refuse it.
func why(kind: String, st: String, i: int, op_id: int, mg: bool = false) -> Dictionary:
	var C := _c()
	if not on():
		return _no("off", "The armory is off (armoryRule 0).")
	if C.screen != BCampaignState.SCREEN_MAP or not C.adv.is_empty():
		return _no("closed", "The armory is open on the city map, outside a netrun and outside a raid.")
	var S: Dictionary = _station(st)
	if S.is_empty():
		return _no("no_station", "No armory at \"%s\": it needs an operative stationed there." % st, {"station": st})
	var of: Dictionary = offers(st)
	if kind == KIND_W:
		if i < 0 or i >= (of["w"] as Array).size() or of["w"][i] == null or (of["sold"]["w"] as Array).has(i):
			return _no("sold", "That offer is sold or does not exist.")
		var o: BOperativeState = null
		for q in S["ops"]:
			if (q as BOperativeState).id == op_id:
				o = q
		if o == null:
			return _no("no_op", "%s has no operative with that number." % st, {"op": op_id})
		var p: int = int(of["wp"][i])
		if mg:
			return _why_merge(o, String(of["w"][i]), p)
		if C.credits < p:
			return {"ok": false, "why": WHY_CREDITS, "need": p, "have": C.credits, "text": "Not enough credits: %dc needed, you have %dc." % [p, C.credits]}
		if not equips(o) and spares(o) >= lv("lockerMax"):
			return _no("locker_full", "%s's locker is full (%d spare weapons)." % [o.cs, lv("lockerMax")], {"op": o.cs, "max": lv("lockerMax")})
		return {}
	if kind == KIND_D:
		if i < 0 or i >= (of["d"] as Array).size() or of["d"][i] == null or (of["sold"]["d"] as Array).has(i):
			return _no("sold", "That offer is sold or does not exist.")
		var p: int = int(of["dp"][i])
		if C.credits < p:
			return {"ok": false, "why": WHY_CREDITS, "need": p, "have": C.credits, "text": "Not enough credits: %dc needed, you have %dc." % [p, C.credits]}
		if stock_of(st).size() >= lv("siteStockMax"):
			return _no("stock_full", "The %s stock is full (%d devices)." % [st, lv("siteStockMax")], {"station": st, "max": lv("siteStockMax")})
		return {}
	return _no("not_an_item", "Not an armory item.")


## Page armWhy's `mg` branch (v46): the merge must be legal with the bought copy (a lack of credits aside), and the
## credits cover the price plus the merge fee.
func _why_merge(o: BOperativeState, k: String, p: int) -> Dictionary:
	var C := _c()
	if not g.merge.on():
		return _no("off", "Merging in the city is off (mergeAnytime 0).")
	var w: Dictionary = g.merge.why(o.id, k, 1, k)
	if not w.is_empty() and String(w["why"]) != BCampaignMerge.WHY_CREDITS:
		return _no("no_merge", "That purchase would not merge: %s" % String(w["text"]), {"merge": w})
	var need: int = p + g.merge.fee(1)
	if C.credits < need:
		return {"ok": false, "why": WHY_CREDITS, "need": need, "have": C.credits, "text": "Not enough credits: %dc needed, you have %dc." % [need, C.credits]}
	return {}


func _no(rule: String, text: String, extra: Dictionary = {}) -> Dictionary:
	var r: Dictionary = {"ok": false, "why": WHY_ARMORY, "rule": rule, "text": text}
	r.merge(extra)
	return r


## Parses `w:STATION:I@OPID[:m]` / `d:STATION:I` (page /^(w|d):(HQ|[A-H]\d):(\d+)(?:@(\d+)(:m)?)?$/; `:m` = buy and
## merge, v46); {} = not an armory id.
static func parse(b: String) -> Dictionary:
	var re := RegEx.create_from_string("^(w|d):(HQ|[A-H]\\d):(\\d+)(?:@(\\d+)(:m)?)?$")
	var m := re.search(b)
	if m == null:
		return {}
	var op: int = -1 if m.get_string(4) == "" else int(m.get_string(4))
	return {"kind": m.get_string(1), "st": m.get_string(2), "i": int(m.get_string(3)), "op": op, "mg": m.get_string(5) != ""}


## Page `armMove(C, b)`: the buy (credits, the locker entry or the stock device, the offer marked sold).
func move(b: String) -> Dictionary:
	var C := _c()
	var m: Dictionary = parse(b)
	if m.is_empty():
		return _no("not_an_id", "Not an armory id: arm:w:STATION:I@OPID or arm:d:STATION:I.")
	var kind: String = m["kind"]
	var st: String = m["st"]
	var i: int = m["i"]
	var mg: bool = m["mg"]
	var w: Dictionary = why(kind, st, i, int(m["op"]), mg)
	if not w.is_empty():
		return w
	if kind == KIND_D and mg:
		return _no("not_legal", "That armory buy is not legal now.")
	var of: Dictionary = offers(st)
	if C.arm_sold.is_empty() or int(C.arm_sold.get("n", -1)) != C.raids.size():
		C.arm_sold = {"n": C.raids.size()}
	if not C.arm_sold.has(st):
		C.arm_sold[st] = {"w": [], "d": []}
	var sd: Dictionary = C.arm_sold[st]
	if kind == KIND_W:
		var o: BOperativeState = C.op(int(m["op"]))
		var eq: bool = equips(o)
		C.credits -= int(of["wp"][i])
		if mg:
			g.merge.apply(o, String(of["w"][i]), 1, String(of["w"][i]))
			(sd["w"] as Array).append(i)
			return g._ok()
		o.keep.append({"k": of["w"][i], "st": 1, "mod": null, BCampaignRaid.F_LK: 1, "eq": 1 if eq else 0})
		(sd["w"] as Array).append(i)
		return g._ok()
	C.credits -= int(of["dp"][i])
	if not C.site_stock.has(st):
		C.site_stock[st] = []
	(C.site_stock[st] as Array).append(of["d"][i])
	(sd["d"] as Array).append(i)
	return g._ok()


# ---------------------------------------------------------------- the raid side

## Page makeRaid (armoryRule 1): the stock of the raid's station into the raid inventory, tagged src stock.
func stock_into(s: BRaidState) -> void:
	if not on():
		return
	for k in stock_of(stock_key()):
		(s.d["dinv"] as Array).append({"id": int(s.d["did"]), "k": k, "src": SRC_STOCK})
		s.d["did"] = int(s.d["did"]) + 1


## Page deploy (armoryRule 1): the stock leaves for the raid.
func stock_out() -> void:
	if on() and _c().site_stock.has(stock_key()):
		_c().site_stock[stock_key()] = []


## Page aftermath (armoryRule 1): the unplaced stock devices come back (cut to siteStockMax), then the prune.
func stock_back(s: BRaidState) -> void:
	if not on():
		return
	var back: Array = []
	for d in s.d.get("dinv", []):
		if String(d.get("src", "")) == SRC_STOCK:
			back.append(d["k"])
	_c().site_stock[stock_key()] = back.slice(0, lv("siteStockMax"))
	prune()


## Page `armKeep(C, s, taken)` (armoryRule 1 with lockerRule 1): the unequipped drafted weapons the site paid for (not
## starters, not from the shared inventory, not claimed by a locker) go to the defender's locker (the lowest-id raid
## operative stationed at a site, else the lowest id), best star first then lowest id, up to lockerMax spares; then
## every locker keeps at most lockerMax spares (the oldest entries stay).
func keep_after(s: BRaidState, taken: Dictionary) -> void:
	if not on() or lv("lockerRule") == 0:
		return
	var C := _c()
	var ops: Array = (s.d["ops"] as Array).duplicate()
	ops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	var ds: Variant = null
	for x in ops:
		if x.get("stn") is Dictionary and String(x["stn"].get("kind", "")) == STN_SITE:
			ds = x
			break
	if ds == null and not ops.is_empty():
		ds = ops[0]
	var own: BOperativeState = null
	if ds != null:
		for o in C.crew:
			if o.cs == String(ds["cs"]):
				own = o
				break
	var cap: int = lv("lockerMax")
	if own != null:
		var left: Array = (s.d["wpns"] as Array).filter(func(w: Dictionary) -> bool:
			return w.get("own") == null and w.get("hold") == null and not w.get(BCampaignRaid.F_CY) and not taken.has(int(w["id"])))
		left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["st"]) > int(b["st"]) or (int(a["st"]) == int(b["st"]) and int(a["id"]) < int(b["id"])))
		for w in left:
			if spares(own) >= cap:
				break
			taken[int(w["id"])] = true
			own.keep.append(BCampaignRaid._locker_entry(w, 0))
	for o in C.crew:
		var n: int = 0
		var out: Array = []
		for e in o.keep:
			if e.get(BCampaignRaid.F_LK) == null or int(e[BCampaignRaid.F_LK]) == 0 or int(e.get("eq", 0)) != 0:
				out.append(e)
				continue
			n += 1
			if n <= cap:
				out.append(e)
		o.keep = out
