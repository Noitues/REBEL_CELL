class_name BImplantRaid
extends RefCounted
## SY22 (prototype C4, page `C4H` / c4Has / c4Carried / impP; master lever implantRaid): 18 of the 54 implants carry a RAID half.
## The data is on the implant row (BImplantData: `raid_half`, `raid_hook`, `price_credits_old`, `text_full`). A half is ONE existing raid
## effect: a raid talent effect id the engine already reads (W_SANDBAG, W_PATCH, W_SPIKE, W_ACID, W_FUSE, W_TRACER, W_TILL, W_RELAY,
## W_RIG; they join the operative's effect list through TalentWheel.fx_ids, the page's fxOf) or IMPCT (imxPct percent damage through
## the DUG IN fraction carry). implantRaid 0 = SY21 exactly (old prices, netrun text, no effect list on the roster).
##
## HELD (designer has not ruled): the page's implant CARRIER rule (one operative carries each implant; only carriers get the raid
## half; a lost carrier's implants pass to the lowest id). NOT ported. Port default: the cell holds its implants (cell-wide today),
## so the raid half of every owned implant applies to every REAL operative fielded in the raid (a raid bot carries none). Parity holds
## because every golden runs at implantRaid 0. Nothing here draws from a stream.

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


## True when the implant's raid half is on (page c4Has: lever implantRaid and a half).
static func on(d: BImplantData, K: TakeoverContent) -> bool:
	return has_half(d) and K.lv("implantRaid") != 0


## Page `c4Ln`: the half's line, IMPCT with the imxPct number of the raid levers.
static func line(d: BImplantData, imx_pct: int) -> String:
	if token(d) == TOKEN_PERCENT:
		return "+%d%% damage on every hit" % imx_pct
	return String(d.raid_half.get("text", ""))


## Page `impP(k)`: the old price, plus c4PriceAdd when implantRaid and c4Price are on and the implant has a half.
static func price(d: BImplantData, K: TakeoverContent) -> int:
	if on(d, K) and K.lv("c4Price") != 0 and d.price_credits_old > 0:
		return d.price_credits_old + K.lv("c4PriceAdd")
	if has_half(d) and d.price_credits_old > 0:
		return d.price_credits_old
	return d.price_credits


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
