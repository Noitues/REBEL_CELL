class_name ImplantPrices
extends RefCounted
## SY29 (prototype G2, lever scope2 / implPrice2): the implant price rules. SY35 (prototype PGA2, Q7) removed the C4 raid halves, their
## price add and everything only they reached (the old BImplantRaid); what stays is the price: the old price (`price_base`, the export's
## pre-G2 `price_credits_old`) and the G2 price table (`implPrice2`). Nothing here draws from a stream.


## Page `impBase(k)`: the implant's own price before G2 (the value order of the G2 price table).
static func base_price(d: BImplantData, _K: TakeoverContent) -> int:
	return d.price_base


## Page `impPrice2(k)`: the implants in the old value order (old price, then id) take the prices implPriceLo .. implPriceHi in equal
## steps, rounded.
static func price2(d: BImplantData, K: TakeoverContent) -> int:
	var ids: Array = K.implants.keys()
	IdSort.sort_ids(ids)
	var order: Array = []
	for id in ids:
		if (K.implants[id] as BImplantData).fw_only:  # FWB34: the four-wedge implants are not in the G2 value order (flat price, `price`)
			continue
		order.append([base_price(K.implants[id] as BImplantData, K), String(id)])
	order.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and String(a[1]) < String(b[1])))
	var rank: int = 0
	for i in order.size():
		if String(order[i][1]) == String(d.proto_id):
			rank = i
	var lo: int = K.lv("implPriceLo")
	return lo + ProtoNum.js_round(float(K.lv("implPriceHi") - lo) * float(rank) / float(maxi(1, order.size() - 1)))


## Page `impP(k)` (before the haggle): at scope2 with implPrice2 the G2 table; else the old price.
static func price(d: BImplantData, K: TakeoverContent) -> int:
	if d.fw_only:  # FWB34: a flat placeholder price (the export's), outside the G2 table and the old value order
		return d.price_credits
	if K.lv("scope2") != 0 and K.lv("implPrice2") != 0:
		return price2(d, K)
	return base_price(d, K)
