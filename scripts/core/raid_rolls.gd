class_name RaidRolls
extends RefCounted
## The raid's own draws (ENGINE_ORDER E7; stream "raid round state" of rng.json, the state `d.rng` of the raid):
## the talent offer at a level-up, the three shops (weapons, devices, mods) and the round-3 rare offer; and the
## interest. Draw order and key orders are the page's (raid rules engine tables).

## Rarity names by the page's number (RAR).
const RARITY: Array[String] = ["", "common", "uncommon", "rare"]
const RARITY_LETTER: Array[String] = ["", "C", "U", "R"]
## The crew rule of the talent that teaches one more trait.
const RULE_EXTRA_TRAIT := "r_extra_trait"
## The crew rule of the shop discount talent.
const RULE_SHOP_DISCOUNT := "r_shop_discount"


## One draw in [0, 1) from the raid stream (page `rnd(s)`).
static func rnd(s: BRaidState) -> float:
	var r := ProtoRng.from_state(int(s.d["rng"]))
	var x: float = r.next_float()
	s.d["rng"] = r.get_state()
	return x


## Page `pick(s, a)`: one draw, then a[floor(x * len)] (null on an empty array, still after the draw).
static func pick(s: BRaidState, a: Array) -> Variant:
	var x: float = rnd(s)
	if a.is_empty():
		return null
	return a[int(floor(x * a.size()))]


## The talent offer of a level-up (page rollOffer): 3 talents drawn without replacement over the talent order (a
## talent not held unless it stacks; the extra-trait talent only below the trait cap; class talents of the class);
## the extra-trait talent also draws its trait.
static func roll_offer(s: BRaidState, k: RaidContent, o: Dictionary) -> Array:
	if TalentWheel.on(o) or s.lv.wheel_rule != 0:
		if not TalentWheel.on(o):  # page wRoll: `if(!o.wheel)o.wheel=wAdopt(o.tal,!!s.lv.wheel2)` under lv.wheelRule (SY11: a state injected from the page has none yet)
			o["wheel"] = TalentWheel2.adopt(Array(o.get("tal", []))) if s.lv.wheel2 != 0 else TalentWheel.adopt(Array(o.get("tal", [])))
		if TalentWheel2.is_w2(o["wheel"]):  # SY28 (page `if(o.wheel.w2)return g1Roll(s,o)`)
			return TalentWheel2.roll(s, o)
		return TalentWheel.roll(s, k, o)  # PTT2a: signatures for the core, else sticker sheets for the next ring
	var R: BRaidRulesData = k.raid_rules()
	var tal: Array = o.get("tal", [])
	var traits: Array = o.get("traits", [])
	var p: Array = []
	for key in R.talent_order:
		var t: BTalentData = k.talents.get(key)
		var extra: bool = RaidActs._rule_in(RaidActs._ops(t), RULE_EXTRA_TRAIT)
		if not (R.talent_stack.has(key) or not tal.has(key)):
			continue
		if extra and traits.size() >= R.max_traits:
			continue
		if t.class_id != "" and t.class_id != String(o["cls"]):
			continue
		p.append(key)
	var out: Array = []
	var i: int = 0
	while i < 3 and not p.is_empty():
		var idx: int = int(floor(rnd(s) * p.size()))
		var key2: String = p[idx]
		p.remove_at(idx)
		var e: Dictionary = {"k": key2}
		if RaidActs._rule_in(RaidActs._ops(k.talents.get(key2)), RULE_EXTRA_TRAIT):
			var free: Array = []
			for tr in R.trait_order:
				if not traits.has(tr):
					free.append(tr)
			e["tr"] = pick(s, free)
		out.append(e)
		i += 1
	return out


## A level-up's offer joins `o.offers` (page: always). PTT2a: a wheel operative with a full wheel gets none (an empty offer would block
## every move).
static func level_up(s: BRaidState, k: RaidContent, o: Dictionary) -> void:
	var off: Array = roll_offer(s, k, o)
	if off.is_empty() and TalentWheel.on(o):
		return
	(o["offers"] as Array).append(off)


## The weapon pool of the shop (page wpool): the weapon order without rare weapons (a relic may add one) and bans.
static func weapon_pool(s: BRaidState, k: RaidContent) -> Array:
	var R: BRaidRulesData = k.raid_rules()
	var unlocked: Dictionary = {}
	var kit: Dictionary = s.d.get("kit", {})
	for rel in R.relic_effects:
		if bool(kit.get(rel, false)) and (R.relic_effects[rel] as Dictionary).has("shop_weapon"):
			unlocked[String(R.relic_effects[rel]["shop_weapon"])] = true
	var ban: Array = s.d.get("ban", [])
	var out: Array = []
	for key in R.weapon_order:
		var w: BWeaponData = k.weapons[key]
		if (not w.rare or unlocked.has(key)) and not ban.has(key) and (not w.n6 or s.lv.r_weapon6 != 0) and (not w.n6b or s.lv.r_weapon6b != 0):  # SY24 (C6): the eight only with rWeapon6
			out.append(key)
	return out


## The rarity weight of rarity number `r` in this raid (levers rw<C|U|R><raid 1..4>).
static func rar_weight(s: BRaidState, k: RaidContent, r: int) -> int:
	var n: int = clampi(int(s.d.get("raidNo", 1)) if s.d.get("raidNo") != null else 1, 1, 4)
	return maxi(0, k.lever(s.lv, "rw%s%d" % [RARITY_LETTER[r], n]))


## Page rarPick: one draw over the weights of `keys` (a plain pick when they sum to 0).
static func rar_pick(s: BRaidState, k: RaidContent, keys: Array, rar_of: Callable) -> Variant:
	var w: Array = []
	var tot: int = 0
	for key in keys:
		var r: int = int(rar_of.call(key))
		var x: int = rar_weight(s, k, r if r > 0 else 1)
		w.append(x)
		tot += x
	if tot <= 0:
		return pick(s, keys)
	var y: float = rnd(s) * tot
	for i in keys.size():
		if y < w[i]:
			return keys[i]
		y -= w[i]
	return keys[keys.size() - 1]


static func _weapon_rar(k: RaidContent, key: String) -> int:
	return RARITY.find((k.weapons[key] as BWeaponData).rarity)


## The three shops in order (page rollShop = rollWShop, rollDShop, rollMShop).
static func roll_shop(s: BRaidState, k: RaidContent) -> void:
	var tr: int = TalentWheel2.trainer(s)
	roll_weapon_shop(s, k, s.lv.shop + tr if tr > 0 else -1)
	roll_device_shop(s, k, s.lv.shop_devices)
	roll_mod_shop(s, k, s.lv.mod_shop)


## Page `rollResupply(s)` (v44, armoryRule 1, round 2 on): resupplyOffers offers in total, weapon, device, mod in
## turn (2 = one weapon and one device), each drawn with the shop's own roll.
static func roll_resupply(s: BRaidState, k: RaidContent) -> void:
	var n: int = maxi(0, s.lv.resupply_offers) + TalentWheel2.trainer(s)
	var per: Array[int] = [0, 0, 0]
	for i in n:
		per[i % per.size()] += 1
	roll_weapon_shop(s, k, per[0])
	roll_device_shop(s, k, per[1])
	roll_mod_shop(s, k, per[2])


## Page `isResupply(s)` (v44): the raid's shop is the Resupply (armoryRule on and round 2 or later); round 1 is the
## Armory, the full shop.
static func is_resupply(s: BRaidState) -> bool:
	return s.lv.armory_rule != 0 and int(s.d.get("round", 1)) >= 2


## The device shop of `n` offers (page rollDShop).
static func roll_device_shop(s: BRaidState, k: RaidContent, n: int) -> void:
	var R: BRaidRulesData = k.raid_rules()
	var ds: Array = []
	for i in n:
		ds.append(rar_pick(s, k, Array(R.device_order), func(key: String) -> int: return (k.devices[key] as BDeviceData).rar))
	s.d["dshop"] = ds


## The mod shop of `n` offers (page rollMShop).
static func roll_mod_shop(s: BRaidState, k: RaidContent, n: int) -> void:
	var R: BRaidRulesData = k.raid_rules()
	var ms: Array = []
	for i in n:
		ms.append(rar_pick(s, k, Array(R.mod_order), func(key: String) -> int: return (k.mods[key] as BModData).rar))
	s.d["mshop"] = ms


## The weapon shop alone (a reroll redraws only this one, always the full lever SHOP count, as the page does);
## `n` < 0 = s.lv.shop.
static func roll_weapon_shop(s: BRaidState, k: RaidContent, n: int = -1) -> void:
	var p: Array = weapon_pool(s, k)
	var out: Array = []
	for i in (s.lv.shop if n < 0 else n):
		out.append(rar_pick(s, k, p, func(key: String) -> int: return _weapon_rar(k, key)) if not p.is_empty() else null)
	s.d["shop"] = out


## The round-3 rare offer (page openAuction): one draw for the rare weapon, else one pick of the pool.
static func open_auction(s: BRaidState, k: RaidContent) -> void:
	var R: BRaidRulesData = k.raid_rules()
	var ar: Dictionary = R.auction_rule
	var p: Array = []
	for key in weapon_pool(s, k):
		if not (k.weapons[key] as BWeaponData).rare:
			p.append(key)
	var rare_key: String = String(ar.get("weapon", ""))
	var long: bool = not (s.d.get("ban", []) as Array).has(rare_key) and rnd(s) < float(ar.get("p", 0.0))
	var key2: Variant = rare_key if long else (pick(s, p) if not p.is_empty() else null)
	var wpn: Variant = null
	if key2 != null:
		wpn = {"k": key2, "st": int(ar.get("star_weapon", 1)) if long else int(ar.get("star_other", 1))}
	s.d["auction"] = {"ops": [], "wpn": wpn, "wTaken": false}


## Interest on the credits held (page interestOf), capped by interestMax plus the crew's interest rules.
static func interest(s: BRaidState, k: RaidContent) -> int:
	if s.lv.interest_per <= 0:
		return 0
	var A := RaidActs.make(s, k)
	var cap: int = s.lv.interest_max
	var bank: int = 0
	for o in s.d["ops"]:
		for t in A.live_traits(o):
			for op in RaidActs._ops(k.traits.get(t)):
				if String(op.get("op", "")) == "rule_mod" and String(op.get("rule", "")) == RaidActs.RULE_INTEREST:
					cap += A._amt(op.get("n", 0), o, null)
		for t in RaidActs.rule_tal(o):
			for op in RaidActs._ops(k.talents.get(String(t))):
				if String(op.get("op", "")) == "rule_mod" and String(op.get("rule", "")) == RaidActs.RULE_INTEREST:
					bank = maxi(bank, A._amt(op.get("n", 0), o, null))
	return mini(cap + bank, int(floor(float(maxi(0, int(s.d["credits"]))) / float(s.lv.interest_per))))


## The shop discount (page haggle): haggleOff when an operative of the crew carries the shop-discount rule
## (r_shop_discount, HAGGLE), else 0.
static func haggle(s: BRaidState, k: RaidContent) -> int:
	var A := RaidActs.make(s, k)
	var m: int = 0
	for o in s.d["ops"]:
		if TalentWheel2.is_w2(o.get("wheel")):  # SY28d (AC 5): a wheel2 HAGGLER gives its raid number; the largest over the crew
			m = maxi(m, TalentWheel2.sig_n(o, RaidActs.W2_HAGGLE, TalentWheel2.MODE_RAID))
		elif A.has_rule(o, RULE_SHOP_DISCOUNT):
			m = maxi(m, s.lv.haggle_off)
	return m


## A weapon's shop price (page costOf): its cost plus WCOST, less the discount, at least 1.
static func weapon_cost(s: BRaidState, k: RaidContent, key: String) -> int:
	return maxi(1, (k.weapons[key] as BWeaponData).cost + s.lv.wcost - haggle(s, k) - RaidAssist.price_off(s))  # SY30: BANKER's raid assist


## A device's shop price (page devCostS): its cost lever (at least 1), less the discount, at least 1.
static func device_cost(s: BRaidState, k: RaidContent, key: String) -> int:
	return maxi(1, maxi(1, k.lever(s.lv, (k.devices[key] as BDeviceData).cost_lever)) - haggle(s, k) - RaidAssist.price_off(s))  # SY30: BANKER's raid assist
