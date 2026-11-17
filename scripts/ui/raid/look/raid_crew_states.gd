class_name RaidCrewStates
extends RefCounted
## Art lane B, batch 4 (B-107 raid plates a-f, A-159 item b): the one-word state chip under each CREW sticker
## (HERE / HELPS / AT HQ / OFF / FELL BACK / DEFENDS) and the result chips over it (+XP, LEVEL UP), as plain data
## from the rules' roster of the stop shown (BCampaignRaid.roster_of: `where` by crew id), the route's fallen stops
## (rctx.fell) and the aftermath record (BCampaignState.after: crewStats, fell). Pure and static (no nodes, no RNG):
## RaidCrewLook only draws what this returns (test_raid_marks.gd). Reads state; never changes it.

## The chip words' ids (the look translates and inks them: RaidLook.crew_state_inks).
const HERE := "here"
const HELPS := "helps"
const AT_HQ := "at_hq"
const OFF := "off"
const FELL_BACK := "fell_back"
const DEFENDS := "defends"
## Every state in chip order (tests, the look's tables).
const ALL: Array[String] = [HERE, HELPS, AT_HQ, OFF, FELL_BACK, DEFENDS]
## The states whose sticker is grey vinyl (not fighting here and not standing by: the plates' OZZY OFF, MAKO FELL BACK).
const GREY: Array[String] = [OFF, FELL_BACK]
## The rules' roster kinds (BCampaignRaid.KIND_*, RaidSiteBuilder.roster).
const K_SITE := "site"
const K_SUPPORT := "support"
const K_HQ := "hq"
const K_RECALL := "recall"
const K_AWAY := "away"
const K_OUT := "out"


## The state of one operative from its roster entry `w` ({kind, site?, at?}; {} = not in the roster) while the raid
## runs: stationed at the stop HERE, a neighbour's supporter HELPS, at the HQ stop DEFENDS, out at our HQ AT HQ, out
## at a stop the raid already took FELL BACK (`fell`: the route's fallen stop ids; v47 routeFallbackFight 0 keeps the
## station there until the raid ends), any other out / away OFF.
static func of_entry(w: Dictionary, fell: Array) -> String:
	match String(w.get("kind", "")):
		K_SITE:
			return HERE
		K_SUPPORT:
			return HELPS
		K_HQ, K_RECALL:
			return DEFENDS
		K_OUT:
			var at: String = String(w.get("at", ""))
			if fell.has(at):
				return FELL_BACK
			return AT_HQ if at == BCampaignState.HQ else OFF
	return OFF


## Crew id -> state while the raid runs, for `ids` (the crew's ids) from the rules' roster `where` (keys are the ids
## as strings, as roster_of gives them) and the fallen stops `fell`. `fell_back` (crew ids) are FELL BACK whatever
## the roster says (a rules record of who fell back, when the rules keep one: rctx "fellBack").
static func during(ids: Array, where: Dictionary, fell: Array, fell_back: Array = []) -> Dictionary:
	var out: Dictionary = {}
	for id in ids:
		var w: Variant = where.get(str(id), where.get(id, {}))
		out[int(id)] = FELL_BACK if fell_back.has(int(id)) else of_entry(w if w is Dictionary else {}, fell)
	return out


## Crew id -> state on the result, from the aftermath record `a`: `crew` = [{id, cs, station}] (the stations now, after
## the rules' stnAfterRaid), `away_cs` the operative away ("" = none), `where` the rules' roster of the last stop
## (roster_of; {} when the record has no route). A held raid keeps the roster's states (nothing fell back). A lost one:
## who fought the last stop (crewStats) DEFENDS at an HQ stop, else is HERE; the operative away is OFF; an operative now
## at our HQ who did not fight it FELL BACK (its site was taken: stnAfterRaid sent it home); the rest are OFF.
static func after(a: Dictionary, crew: Array, away_cs: String, where: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var ids: Array = crew.map(func(x: Dictionary) -> int: return int(x["id"]))
	var held: bool = String(a.get("grade", "")) == BCampaignRaid.GRADE_HELD
	if held:
		return during(ids, where, a.get("fell", []))
	var fought: Dictionary = {}
	for x in a.get("crewStats", []):
		fought[String(x["k"])] = true
	var hq_last: bool = _last_stop_hq(a)
	for x in crew:
		var id: int = int(x["id"])
		var cs: String = String(x["cs"])
		if fought.has(cs):
			out[id] = DEFENDS if hq_last else HERE
		elif cs == away_cs:
			out[id] = OFF
		elif String(x.get("station", "")) == BCampaignState.HQ:
			out[id] = FELL_BACK
		else:
			out[id] = OFF
	return out


## True when the last stop of record `a` was our HQ (its stop log's last kind, else its fallen stops' count against
## the route).
static func _last_stop_hq(a: Dictionary) -> bool:
	var st: Variant = a.get("stops")
	if st is Array and not (st as Array).is_empty():
		return String(((st as Array)[-1] as Dictionary).get("kind", "")) == K_HQ
	return false


## The result chips of the operative with callsign `cs` from aftermath record `a`: {xp: the XP gained (-1 = the record
## does not say how much; every operative that fought gains some), up: levels gained}; {} when it did not fight.
static func result_chips(a: Dictionary, cs: String) -> Dictionary:
	for x in a.get("crewStats", []):
		if String(x["k"]) == cs:
			return {"xp": int(x.get("xp", -1)), "up": int(x.get("up", 0))}
	return {}


## The salvage the crew kept from aftermath record `a` (the weapons the operatives keep for their next raid): [{cs, k,
## st}], crew order then the operative's keep order; [] when there is no record.
static func salvage(a: Dictionary, crew: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if a.is_empty():
		return out
	for o in crew:
		var op: BOperativeState = o
		for w in op.keep:
			if w is Dictionary and (w as Dictionary).has("k"):
				out.append({"cs": op.cs, "k": String(w["k"]), "st": int(w.get("st", 1))})
	return out
