class_name BRaidFacts
extends RefCounted
## The raid result as facts (S8c, PORT_SPEC 7.3: held, leaked, sites lost, HQ damage, keep, relics, XP; never a
## grade). Rows of [label, value] from the aftermath record (BCampaignState.after, page aftermath) and the crew.


## The facts of aftermath record `a` as data (A-135 gap 5: the FactsPanel seam's meta "facts", for the look's icons):
## `result` = the raid's make_result fields the record carries (killed, leaked, front, core, coreMax, rounds, tier,
## doctrine), then one key per worded row with its raw values (held, sites_lost, hq, credits_kept, heat, kept, crew,
## relics). Read only.
static func data(a: Dictionary, crew: Array) -> Dictionary:
	var res: Dictionary = {}
	for key in ["killed", "leaked", "front", "core", "coreMax", "rounds", "tier", "doctrine"]:
		if a.has(key):
			res[key] = a[key]
	var lost: Array = lost_sites(a)
	var kept: Dictionary = {}
	for o in crew:
		var op: BOperativeState = o
		if not op.keep.is_empty():
			kept[op.cs] = op.keep.size()
	var stats: Array = []
	for x in a.get("crewStats", []):
		stats.append({"cs": String(x["k"]), "kills": int(x.get("kills", 0)), "lv": int(x.get("lv", 1)), "up": int(x.get("up", 0))})
	return {"result": res, "grade": String(a.get("grade", "")), "held": String(a.get("grade", "")) == BCampaignRaid.GRADE_HELD,
		"killed": int(a.get("killed", 0)), "leaked": int(a.get("leaked", 0)), "core": int(a.get("core", 0)), "core_max": int(a.get("coreMax", 0)),
		"sites_lost": lost, "hq_dmg": int(a.get("hqDmg", 0)), "hq0": int(a.get("hq0", 0)), "hq_after": int(a.get("hqAfter", 0)),
		"credits_kept": credits_kept(a), "heat": int(a.get("heat", 0)), "heat_after": int(a.get("heatAfter", 0)), "kept": kept,
		"crew": stats, "relics": (a.get("relics", []) as Array).duplicate(), "relic_taken": bool(a.get("relicTaken", false))}


## RB1: every site the raid cost us (the record's `sitesLost`; older records fall back to the take-back and the retake). Pure.
static func lost_sites(a: Dictionary) -> Array:
	if a.get("sitesLost") is Array:
		return (a["sitesLost"] as Array).duplicate()
	var lost: Array = []
	for key in ["taken", "retaken"]:
		if a.get(key) != null and not lost.has(a[key]):
			lost.append(a[key])
	return lost


## RB1: the credits the whole raid brought home (`credKeptRaid`; older records: the last stop's `credKept`). Pure.
static func credits_kept(a: Dictionary) -> int:
	return int(a.get("credKeptRaid", a.get("credKept", 0)))


## The fact rows of aftermath record `a` for crew `crew` (BOperativeState list).
static func rows(a: Dictionary, crew: Array) -> Array:
	var out: Array = []
	var held: bool = String(a.get("grade", "")) == BCampaignRaid.GRADE_HELD
	out.append([String(TranslationServer.translate("HELD")), String(TranslationServer.translate("yes")) if held else String(TranslationServer.translate("no"))])
	out.append([String(TranslationServer.translate("KILLED")), str(int(a.get("killed", 0)))])
	out.append([String(TranslationServer.translate("LEAKED")), str(int(a.get("leaked", 0)))])
	out.append([String(TranslationServer.translate("CORE")), "%d / %d" % [int(a.get("core", 0)), int(a.get("coreMax", 0))]])
	var lost: Array = lost_sites(a)
	out.append([String(TranslationServer.translate("SITES LOST")), ", ".join(PackedStringArray(lost)) if not lost.is_empty() else String(TranslationServer.translate("none"))])
	out.append([String(TranslationServer.translate("HQ DAMAGE")), "%d  (%d > %d)" % [int(a.get("hqDmg", 0)), int(a.get("hq0", 0)), int(a.get("hqAfter", 0))]])
	out.append([String(TranslationServer.translate("CREDITS KEPT")), str(credits_kept(a))])
	out.append([String(TranslationServer.translate("HEAT")), "%d > %d" % [int(a.get("heat", 0)), int(a.get("heatAfter", 0))]])
	var keep: PackedStringArray = []
	for o in crew:
		var op: BOperativeState = o
		if not op.keep.is_empty():
			keep.append("%s %d" % [op.cs, op.keep.size()])
	out.append([String(TranslationServer.translate("WEAPONS KEPT")), ", ".join(keep) if not keep.is_empty() else String(TranslationServer.translate("none"))])
	var xp: PackedStringArray = []
	for x in a.get("crewStats", []):
		xp.append("%s %d %s, L%d%s" % [String(x["k"]), int(x.get("kills", 0)), String(TranslationServer.translate("kills")), int(x.get("lv", 1)),
			(" +%d" % int(x["up"])) if int(x.get("up", 0)) > 0 else ""])
	out.append([String(TranslationServer.translate("CREW")), "; ".join(xp)])
	var rel: Array = a.get("relics", [])
	out.append([String(TranslationServer.translate("RELICS")), (String(TranslationServer.translate("taken")) if bool(a.get("relicTaken", false)) else str(rel.size()) + " " + String(TranslationServer.translate("offered"))) if not rel.is_empty() else String(TranslationServer.translate("none"))])
	return out
