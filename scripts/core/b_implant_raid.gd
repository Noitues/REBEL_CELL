class_name BImplantRaid
extends RefCounted
## SY22 (prototype C4, page `C4H` / c4Has / c4Carried / impP; master lever implantRaid): 18 of the 54 implants carry a RAID half.
## The data is on the implant row (BImplantData: `raid_half`, `raid_hook`, `price_credits_old`, `text_full`). A half is ONE existing raid
## effect: a raid talent effect id the engine already reads (W_SANDBAG, W_PATCH, W_SPIKE, W_ACID, W_FUSE, W_TRACER, W_TILL, W_RELAY,
## W_RIG; they join the operative's effect list through TalentWheel.fx_ids, the page's fxOf) or IMPCT (imxPct percent damage through
## the DUG IN fraction carry). implantRaid 0 = SY21 exactly (old prices, netrun text, no effect list on the roster).
##
## SY29 (prototype G2, lever scope2): the raid halves are OFF at scope2 1 and the export no longer carries them (`raid_half` is {} on every
## row; `has_half` is false): an implant is netrun-only, belongs to one operative and is active when that operative runs the street
## (BCampaignState.give_imp / run_imps; the old HELD carrier question is ruled and ported). This file keeps the PRICE rules: the old
## price (`price_base`, generated from the export's pre-G2 `price_credits_old` less the C4 add of the 18 implants that had a half),
## the scope2 0 price with the C4 add, and the G2 price table (`implPrice2`).
##
## Nothing here draws from a stream.

const EFFECT_TALENT := "talent_effect"
## The effect token of the percent-damage half (page `C4H[k].tok === "IMPCT"`).
const TOKEN_PERCENT := "IMPCT"


## True when the implant row carries a raid half (page c4Has without the lever).
static func has_half(d: BImplantData) -> bool:
	return d != null and not d.raid_half.is_empty()


## The effect token of the half: a raid talent id (W_...) or IMPCT; "" = no half.
static func token(d: BImplantData) -> String:
	if not has_half(d):
		return ""
	if String(d.raid_half.get("effect", "")) == EFFECT_TALENT:
		return String(d.raid_half.get("talent_effect", ""))
	return TOKEN_PERCENT


## True when the implant's raid half is on (page c4Has: lever implantRaid, a half, and not scope2).
static func on(d: BImplantData, K: TakeoverContent) -> bool:
	return has_half(d) and K.lv("implantRaid") != 0 and K.lv("scope2") == 0


## Page `c4Ln`: the half's line, IMPCT with the imxPct number of the raid levers.
static func line(d: BImplantData, imx_pct: int) -> String:
	if token(d) == TOKEN_PERCENT:
		return "+%d%% damage on every hit" % imx_pct
	return String(d.raid_half.get("text", ""))


## Page `impBase(k)`: the implant's own price before C4 and G2 (the value order of the G2 price table).
static func base_price(d: BImplantData, _K: TakeoverContent) -> int:
	return d.price_base


## Page `impPrice2(k)`: the implants in the old value order (old price, then id) take the prices implPriceLo .. implPriceHi in equal
## steps, rounded.
static func price2(d: BImplantData, K: TakeoverContent) -> int:
	var ids: Array = K.implants.keys()
	IdSort.sort_ids(ids)
	var order: Array = []
	for id in ids:
		order.append([base_price(K.implants[id] as BImplantData, K), String(id)])
	order.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and String(a[1]) < String(b[1])))
	var rank: int = 0
	for i in order.size():
		if String(order[i][1]) == String(d.proto_id):
			rank = i
	var lo: int = K.lv("implPriceLo")
	return lo + ProtoNum.js_round(float(K.lv("implPriceHi") - lo) * float(rank) / float(maxi(1, order.size() - 1)))


## Page `impP(k)` (before the haggle): at scope2 with implPrice2 the G2 table; else the old price, plus c4PriceAdd while implantRaid and
## c4Price are on at scope2 0 and the implant is one the C4 pass priced.
static func price(d: BImplantData, K: TakeoverContent) -> int:
	if K.lv("scope2") != 0 and K.lv("implPrice2") != 0:
		return price2(d, K)
	var p: int = base_price(d, K)
	if K.lv("scope2") == 0 and K.lv("implantRaid") != 0 and K.lv("c4Price") != 0 and d.price_credits_old > d.price_base:
		p += K.lv("c4PriceAdd")  # an implant the C4 pass priced by value: its pre-G2 price already holds the add
	return p


## The text a tooltip shows: `text_full` (netrun text + the raid line) while the half is on, else `text` (the netrun text).
## Goes through TextDb like every player-facing string.
static func shown_text(d: BImplantData, K: TakeoverContent = null) -> String:
	var kk: TakeoverContent = K if K != null else TakeoverContent.shared()
	if on(d, kk) and d.text_full != "":
		return TextDb.t(d, "text_full")
	return TextDb.t(d, "text")


## Page `c4Carried`, port default (cell-wide): the implants in `imps` whose half is on, sorted by implant id.
static func owned_halves(imps: Array, K: TakeoverContent) -> Array:
	var out: Array = []
	if K.lv("implantRaid") == 0:
		return out
	for k in imps:
		if on(K.implants.get(String(k)) as BImplantData, K):
			out.append(String(k))
	IdSort.sort_ids(out)
	return out


## The roster fields of a fielded operative (page raidCrew: `imxI` implant ids, `imx` effect tokens in the same order); empty = none.
static func roster_fields(imps: Array, K: TakeoverContent) -> Dictionary:
	var ids: Array = owned_halves(imps, K)
	if ids.is_empty():
		return {}
	var tokens: Array = []
	for k in ids:
		tokens.append(token(K.implants[k] as BImplantData))
	return {"imxI": ids, "imx": tokens}


## Page `tc(o, "IMPCT")`: how many percent-damage halves the operative record carries.
static func percent_count(o: Dictionary) -> int:
	var n: int = 0
	for t in o.get("imx", []):
		if String(t) == TOKEN_PERCENT:
			n += 1
	return n
