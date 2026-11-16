class_name BRaidFacts
extends RefCounted
## The raid result as facts (S8c, PORT_SPEC 7.3: held, leaked, sites lost, HQ damage, keep, relics, XP; never a
## grade). Rows of [label, value] from the aftermath record (BCampaignState.after, page aftermath) and the crew.


## The fact rows of aftermath record `a` for crew `crew` (BOperativeState list).
static func rows(a: Dictionary, crew: Array) -> Array:
	var out: Array = []
	var held: bool = String(a.get("grade", "")) == BCampaignRaid.GRADE_HELD
	out.append([String(TranslationServer.translate("HELD")), String(TranslationServer.translate("yes")) if held else String(TranslationServer.translate("no"))])
	out.append([String(TranslationServer.translate("KILLED")), str(int(a.get("killed", 0)))])
	out.append([String(TranslationServer.translate("LEAKED")), str(int(a.get("leaked", 0)))])
	out.append([String(TranslationServer.translate("CORE")), "%d / %d" % [int(a.get("core", 0)), int(a.get("coreMax", 0))]])
	var lost: PackedStringArray = []
	if a.get("taken") != null:
		lost.append(String(a["taken"]))
	if a.get("retaken") != null:
		lost.append(String(a["retaken"]))
	out.append([String(TranslationServer.translate("SITES LOST")), ", ".join(lost) if not lost.is_empty() else String(TranslationServer.translate("none"))])
	out.append([String(TranslationServer.translate("HQ DAMAGE")), "%d  (%d > %d)" % [int(a.get("hqDmg", 0)), int(a.get("hq0", 0)), int(a.get("hqAfter", 0))]])
	out.append([String(TranslationServer.translate("CREDITS KEPT")), str(int(a.get("credKept", 0)))])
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
