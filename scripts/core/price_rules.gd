class_name PriceRules
extends RefCounted
## Campaign B prices (campaign.json `prices`, designer ruling 2026-11-12): repeatable actions RISE per use and per
## operative (removal, upgrade, upgrade to ++, transform), cards are FLAT per rarity, implants are priced one by one
## and never rise, an implant upgrade rises per implant upgraded, a reward reroll and a patch-up rise per use on
## that screen. Every number is a lever.

## Page maxUp(c): a unique card upgrades once, any other card twice.
const MAX_UP_UNIQUE := 1
const MAX_UP := 2


## SY28 (page `hag(C, p)`, HAGGLER netrun form, lever wheel2): price `p` less the street runner's HAGGLER number (TalentWheel2.hag_off),
## never below 0; only in a wheel2 campaign while a street run is open. Wraps the removal, upgrade, transform, reroll, implant, implant
## upgrade and card prices (never the patch-up).
static func hag(c: BCampaignState, p: int) -> int:
	if c == null or c.w2 == 0 or c.street == null:
		return p
	var op: BOperativeState = c.op(c.street.op)
	if op == null:
		return p
	return maxi(0, p - TalentWheel2.hag_off({"wheel": op.wheel}))


## Page `cardP(k)`: priceCard<C|U|R> by the card's rarity.
static func card_price(k: String, K: TakeoverContent) -> int:
	return K.lv("priceCard%s" % RewardRules.RARITY_LETTER[K.card(k).rarity])


## A four-wedge sticker costs what an old one of its rarity did.
static func fw_card_price(d: FwCardData, K: TakeoverContent) -> int:
	return K.lv("priceCard%s" % d.rarity)


## Page `impP(k)`: the implant's own price (the export resolves priceImpDefault).
static func implant_price(k: String, K: TakeoverContent) -> int:
	return ImplantPrices.price(K.implants[k] as BImplantData, K)


## Page `impUpPrice(C)`: impUpPrice + impUpStep x implants upgraded so far.
static func implant_up_price(c: BCampaignState, K: TakeoverContent) -> int:
	return K.lv("impUpPrice") + K.lv("impUpStep") * c.imp_up.size()


## Page `remP(C, o)`: shopRemove + removeStep x that operative's removals.
static func remove_price(o: BOperativeState, K: TakeoverContent) -> int:
	return K.lv("shopRemove") + K.lv("removeStep") * o.use_of(BOperativeState.USE_REMOVE)


## Page `upgPriceOf(C, c)`: + -> shopUpgrade + upgStep x the owner's + upgrades; ++ -> shopUpgrade + upg2Add + upg2Step
## x the owner's ++ upgrades.
static func upgrade_price(card: TakeoverCardState, owner: BOperativeState, K: TakeoverContent) -> int:
	if card.up > 0:
		return K.lv("shopUpgrade") + K.lv("upg2Add") + K.lv("upg2Step") * owner.use_of(BOperativeState.USE_UP2)
	return K.lv("shopUpgrade") + K.lv("upgStep") * owner.use_of(BOperativeState.USE_UP1)


## PTU1 MF5: the UPGRADE sticker's price on the mainframe pegboard = the upgrade price of an un-upgraded sticker for `owner`
## (every un-upgraded sticker costs the same, so the offer can be priced before a target is chosen).
static func upgrade_sticker_price(owner: BOperativeState, K: TakeoverContent) -> int:
	return K.lv("shopUpgrade") + K.lv("upgStep") * owner.use_of(BOperativeState.USE_UP1)


## Page `transformP(C, o)`.
static func transform_price(o: BOperativeState, K: TakeoverContent) -> int:
	return K.lv("transformPrice") + K.lv("transformStep") * o.use_of(BOperativeState.USE_TRANSFORM)


## Page `rerollPrice(o)`: rerollBase + rerollStep x rerolls of this reward.
static func reroll_price(rerolls: int, K: TakeoverContent) -> int:
	return K.lv("rerollBase") + K.lv("rerollStep") * rerolls


## Page `patchCostNow(C)`: patchCost + patchStep x patches this visit.
static func patch_price(patches: int, K: TakeoverContent) -> int:
	return K.lv("patchCost") + K.lv("patchStep") * patches


## Page `maxUp(c)`.
static func max_up(card: TakeoverCardState, K: TakeoverContent) -> int:
	return MAX_UP_UNIQUE if K.card(card.k).unique else MAX_UP


## Page `bumpUp(C, c)`: counts the upgrade for the card's owner (+ or ++ by the card's tier before it).
static func bump_up(card: TakeoverCardState, owner: BOperativeState) -> void:
	owner.bump_use(BOperativeState.USE_UP2 if card.up > 0 else BOperativeState.USE_UP1)


## Page `buyOps(C, k)`: the operatives whose class pool offers card k (class pool + neutral).
static func buy_ops(c: BCampaignState, k: String, K: TakeoverContent) -> Array[BOperativeState]:
	var out: Array[BOperativeState] = []
	for o in c.crew:
		if (K.classes[o.cls] as BClassData).class_pool.has(k) or K.rules.neutral_cards.has(k):
			out.append(o)
	return out


## Who receives a bought card (PORT_SPEC 13.2): the named operative, or the only eligible one when none is named.
## {op} on success, else {why: "no_operative" | "not_eligible" | "choose_operative", ops: [eligible ids]}.
static func buy_target(c: BCampaignState, k: String, op_id: int, K: TakeoverContent) -> Dictionary:
	var els: Array[BOperativeState] = buy_ops(c, k, K)
	var ids: Array = []
	for o in els:
		ids.append(o.id)
	if op_id > 0:
		for o in els:
			if o.id == op_id:
				return {"op": o}
		return {"why": "not_eligible" if c.op(op_id) != null else "no_operative", "ops": ids}
	if els.size() == 1:
		return {"op": els[0]}
	return {"why": "choose_operative" if els.size() > 1 else "not_eligible", "ops": ids}
