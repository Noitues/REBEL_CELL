class_name RaidLegend
extends RefCounted
## RV1: the unit legend of the raid's incoming list (the unfolded work order): one short player line per C5 unit kind that
## comes (Aegis Walker shield, Shade Rover stealth + reveal range, Crawler slow + armor, Scrap Swarm bodies) and the six C6
## unit states with their tick counts (DISRUPTED, STUNNED, SLOWED, FROZEN, BURNING, CORRUPTED). Every number is the raid
## config's (`BRaidConfigData`), every word a TextDb key. Pure data, view only.

## The C5 kinds that carry a legend line (content proto ids).
const KINDS: Array[String] = ["A", "K", "N", "Z"]
## The six states: frame letter, the baked ring status (RaidVehicle), in the order the legend lists them.
const STATES: Array[Array] = [
	["D", RaidVehicle.STATUS_DISRUPTED], ["U", RaidVehicle.STATUS_STUNNED], ["L", RaidVehicle.STATUS_SLOWED],
	["F", RaidVehicle.STATUS_FROZEN], ["B", RaidVehicle.STATUS_BURNING], ["C", RaidVehicle.STATUS_CORRUPTED]]


## The kinds of `rows` (BRaidWorkOrder.rows_of) that have a legend line, in id order.
static func kinds_in(rows: Array) -> Array[String]:
	var seen: Dictionary = {}
	for r in rows:
		for ln in (r["lanes"] as Dictionary):
			for kd in (r["lanes"][ln] as Dictionary):
				if KINDS.has(String(kd)):
					seen[String(kd)] = true
	var out: Array[String] = []
	for kd in KINDS:
		if seen.has(kd):
			out.append(kd)
	return out


## The legend line of unit kind `kind` (config `lv`); "" for a kind with none.
static func unit_line(kind: String, lv: BRaidConfigData) -> String:
	match kind:
		"A":
			return TranslationServer.translate("AEGIS WALKER: shield soaks first")
		"K":
			return TranslationServer.translate("CRAWLER: slow, armor trims hits")
		"N":
			return TranslationServer.translate("SCRAP SWARM: %d bodies, each dies") % lv.swarm_pack
		"Z":
			return TranslationServer.translate("SHADE ROVER: hidden till %d cells") % lv.stealth_r
	return ""


## True when the C6 states can occur in this raid (the weapon lever is on).
static func states_on(lv: BRaidConfigData) -> bool:
	return lv != null and lv.r_weapon6 > 0


## The six states as [{letter, status, line}] with the config's tick counts.
static func state_rows(lv: BRaidConfigData) -> Array[Dictionary]:
	var lines: Dictionary = {
		"D": TranslationServer.translate("DISRUPTED %d ticks: robots can't act") % lv.disrupt_ticks,
		"U": TranslationServer.translate("STUNNED %d ticks: ranged can't act") % lv.stun_ticks,
		"L": TranslationServer.translate("SLOWED %d ticks: every %dth step") % [lv.slow_ticks, lv.slow_every],
		"F": TranslationServer.translate("FROZEN %d ticks: slowed unit stuck") % lv.frz_ticks,
		"B": TranslationServer.translate("BURNING %d ticks: %d a tick") % [lv.burn_ticks, lv.burn_dot],
		"C": TranslationServer.translate("CORRUPTED %d ticks: %d, spreads") % [lv.cor_ticks, lv.cor_dot]}
	var out: Array[Dictionary] = []
	for s in STATES:
		out.append({"letter": String(s[0]), "status": String(s[1]), "line": String(lines[String(s[0])])})
	return out


## The lines the legend adds to the document: a head for each block plus its rows.
static func line_count(rows: Array, lv: BRaidConfigData) -> int:
	var n: int = 0
	if lv == null:
		return 0
	var ks: int = kinds_in(rows).size()
	if ks > 0:
		n += 1 + ks
	if states_on(lv):
		n += 1 + STATES.size()
	return n
