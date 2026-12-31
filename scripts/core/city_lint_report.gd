class_name CityLintReport
extends RefCounted
## Formats CityLint sweeps: a one-line-per-rule table for the test log and the markdown report (rule x seed counts,
## worst offenders ready to paste into a build ask, what could not be checked). Pure.

const WORST_PER_RULE := 5

## The P1 layout rules (street hierarchy, height field, waterfront band, ramp ends): what each count means after them.
const P1_NOTES: Array[String] = [
	"Street hierarchy: one global grid, arterials every 8-12 lots (continuous across districts), local streets splitting each cell with a period of 4-6 lots that drifts by at most one lot per cell. A ground lot with no street beside it merges with a neighbour that has one (a 1 x 2 building). no_frontage falls by about 85% against the P0 layout.",
	"Height field: block-scale value noise, the neighbouring territory's range blended across territory borders, a falloff from the Old City centre, a step-down beside parks and water, and low breaks steered into the 3-4% band of the dense core (CityLowRise is the one definition of a low break; the core excludes lots within 4 of water or a park, where low rise is by rule). height_cliff falls by about 90%.",
	"Waterfront and river: the first lot from the sea / a river is a promenade / embankment park, the lots within 2 (sea) and 3 (river) are low-rise. Dense-zone open land (under decks, hillsides, given-back streets) is park, never bare grey: bare_in_dense is 0. A one-lot park strip between two streets is built on (or, under a deck, becomes a service lane).",
	"Sprawl thins in whole 4 x 4 blocks. Ramp ends: a ground, bare or park lot under a ramp end becomes a flagged street lot.",
	"singleton_building excludes the Solace lawn blocks and a Site's own building (both stand apart by design); site_on_road_or_park is unchanged by P1 (Sites were not moved).",
]

## Read with the before / after table: what changed with the P0 layout rules and why a count may not be zero.
const P0_NOTES: Array[String] = [
	"P0 rules cleared: corridors (all four classes), street_touches_sea, street_in_park, street_components, dead_end, site_without_street are at 0 or inside budget on every seed.",
	"Declared exemptions (flags in `lots[\"flagged\"]`, counted in `lots[\"street_info\"]`): plaza (A2 stations), cul_de_sac (a Site's street end; dead-end runs of at most `city_a2_cul_de_sac_max` lots), quay (A2 roads on the water or along the shore, and local shore runs), plan_end (an A2 road ending on its own), site_street, solace_border (the Solace park outline needs its border streets). A Site and its 8 neighbours are exempt from the corridor rule.",
	"bare_in_dense rose ~2%: lots under a deck or a given-back street in the dense zone become park strips (`city_a2_fill_depth`), the rest of the rise is the Site ring staying built and the sprawl edge.",
	"no_frontage rose ~7% (cul-de-sacs of up to 8 lots keep most stub frontage): grid lines no longer cross parks and shore streets that ended in the sea are trimmed, so the buildings beside them lose a street side. P1 (street hierarchy, block merge) owns the rest.",
	"park_street_both_sides rose: the corridor park strips are park lots with a street on both sides. P1.",
	"site_on_road_or_park was re-specified: a Site on a LOCAL street lot is by design (Sites are laid out before the street grid; the grid runs through them and the building stands beside the Site). The rule now counts Sites on an A2 road, an A2 park (Solace lawn exempt) or water. The 'before' figure uses the old definition (any street lot), so the two are not comparable; 773 Sites over 25 seeds remain, all on A2 road or park lots where no clean Site heading exists.",
]


## Plain-text table: rule, then one count per seed, then total and seeds over budget.
static func table(by_seed: Dictionary, seeds: Array) -> String:
	var lines: Array[String] = []
	lines.append("rule".rpad(26) + " ".join(seeds.map(func(s: int) -> String: return str(s).lpad(4))) + "   total  failing")
	for rule: StringName in CityLint.RULES:
		var cells: Array[String] = []
		var total := 0
		var failing := 0
		for s: int in seeds:
			var r: Dictionary = (by_seed[s] as Dictionary)[rule]
			cells.append(str(r["count"]).lpad(4))
			total += int(r["count"])
			if not r["ok"]:
				failing += 1
		lines.append(String(rule).rpad(26) + " ".join(cells) + "   %5d  %d/%d" % [total, failing, seeds.size()])
	return "\n".join(lines)


## Rules ordered by total count across seeds, highest first (ties by rule order).
static func ranked(by_seed: Dictionary, seeds: Array) -> Array:
	var rows: Array = []
	for ri in CityLint.RULES.size():
		var rule: StringName = CityLint.RULES[ri]
		var total := 0
		var failing := 0
		for s: int in seeds:
			var r: Dictionary = (by_seed[s] as Dictionary)[rule]
			total += int(r["count"])
			if not r["ok"]:
				failing += 1
		rows.append({"rule": rule, "total": total, "failing": failing, "order": ri, "structural": failing == seeds.size()})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["order"]) < int(b["order"]) if a["total"] == b["total"] else int(a["total"]) > int(b["total"]))
	return rows


## The markdown report.
static func markdown(by_seed: Dictionary, seeds: Array, title: String, before: Dictionary = {}, notes: Array = P0_NOTES) -> String:
	var L: Array[String] = []
	L.append("# %s" % title)
	L.append("")
	L.append("Generated by `tools/city_lint_report.py` (CityLint, %d seeds: %s). A rule is **structural** when its count is over budget on every seed." % [seeds.size(), ", ".join(seeds.map(func(s: int) -> String: return str(s)))])
	L.append("Thresholds are the `CityLint.DEFAULTS` dictionary (the campaign config has no lint section); clearances are in lots (1 lot = 121 m).")
	L.append("")
	L.append("## Rule x seed counts")
	L.append("")
	L.append("| rule | " + " | ".join(seeds.map(func(s: int) -> String: return str(s))) + " | total | seeds over budget |")
	L.append("|---|" + "---|".repeat(seeds.size() + 2))
	for rule: StringName in CityLint.RULES:
		var cells: Array[String] = []
		var total := 0
		var failing := 0
		for s: int in seeds:
			var r: Dictionary = (by_seed[s] as Dictionary)[rule]
			cells.append(str(r["count"]) if r["ok"] else "**%d**" % r["count"])
			total += int(r["count"])
			if not r["ok"]:
				failing += 1
		L.append("| %s | %s | %d | %d/%d%s |" % [rule, " | ".join(cells), total, failing, seeds.size(), " (structural)" if failing == seeds.size() else ""])
	L.append("")
	L.append("Bold = over budget. Budget per rule is in the offender sections.")
	L.append("")
	L.append("## Metrics")
	L.append("")
	L.append("| seed | street components | main component lots | low-rise share (band 3-4%) | dead-end budget | in-ring buildings |")
	L.append("|---|---|---|---|---|---|")
	for s: int in seeds:
		var d: Dictionary = by_seed[s]
		L.append("| %d | %d | %d | %.1f%% | %d | %d |" % [s, d[&"street_components"]["info"]["components"], d[&"street_components"]["info"]["main_size"],
			100.0 * float(d[&"low_rise_share"]["info"]["share"]), d[&"dead_end"]["budget"], d[&"singleton_building"]["population"]])
	L.append("")
	if not before.is_empty():
		L.append(before_after(before, by_seed, seeds))
		L.append("### Notes on the layout rules")
		L.append("")
		for note in notes:
			L.append("- " + note)
		L.append("")
	L.append("## Worst offenders (paste into a build ask)")
	L.append("")
	L.append("Lots are `(i, j)` in the city rect (lot grid, row = j). Per rule: the %d highest-scoring offenders across all seeds." % WORST_PER_RULE)
	L.append("")
	for rule: StringName in CityLint.RULES:
		var all: Array = []
		for s: int in seeds:
			for w: Dictionary in (by_seed[s] as Dictionary)[rule]["worst"]:
				all.append({"seed": s, "lot": w["lot"], "score": w["score"], "note": w["note"]})
		all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if a["score"] != b["score"]:
				return float(a["score"]) > float(b["score"])
			if a["seed"] != b["seed"]:
				return int(a["seed"]) < int(b["seed"])
			return a["lot"].y < b["lot"].y if a["lot"].y != b["lot"].y else a["lot"].x < b["lot"].x)
		L.append("### %s" % rule)
		if all.is_empty():
			L.append("")
			L.append("No offenders on any seed.")
			L.append("")
			continue
		L.append("")
		for k in mini(WORST_PER_RULE, all.size()):
			var e: Dictionary = all[k]
			L.append("- seed %d, lot (%d, %d): %s (score %.2f)" % [e["seed"], e["lot"].x, e["lot"].y, e["note"], e["score"]])
		L.append("")
	L.append("## Checks not implemented, or implemented in part")
	L.append("")
	for s in CityLint.NOT_IMPLEMENTED:
		L.append("- " + s)
	return "\n".join(L) + "\n"


## A before/after table of total counts per rule (before: rule -> total from an earlier sweep).
static func before_after(before: Dictionary, by_seed: Dictionary, seeds: Array) -> String:
	var L: Array[String] = ["## Before / after (total offenders over %d seeds)" % seeds.size(), "", "| rule | before | after |", "|---|---|---|"]
	for rule: StringName in CityLint.RULES:
		var total := 0
		for s: int in seeds:
			total += int((by_seed[s] as Dictionary)[rule]["count"])
		L.append("| %s | %s | %d |" % [rule, (str(int(before[String(rule)])) if before.has(String(rule)) else "n/a"), total])
	L.append("")
	return "\n".join(L)
