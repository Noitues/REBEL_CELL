class_name FwBossData
extends FwContentData
## GENERATED (tools/import_fw, FWB37). The HQ boss rules and the bench assists of engine v26 (data/boss.json). `bosses`: boss id -> {bars, ph2,
## ph3, quar, quar3b, late, life, mend, abilities, sites, names, lines}; `order` = the quarantine order by slot; `assists`: class -> {tg, line}.
## The page's English (names, lines) is the source; the player sees it through strings.csv. Lives in content/fourwedge/fw_boss.tres.

@export var bosses: Dictionary = {}
@export var order: PackedInt32Array = PackedInt32Array()
@export var assists: Dictionary = {}


func kind_name() -> String:
	return "boss"


func validate() -> PackedStringArray:
	var errors: PackedStringArray = super.validate()
	if bosses.is_empty() or order.size() != 12 or assists.is_empty():
		errors.append("boss '%s': bosses, a 12-slot order and assists are all needed." % id)
	for b in bosses.keys():
		var r: Dictionary = bosses[b]
		if r["bars"].size() != 3 or r["quar"].size() != 3 or r["life"].size() != 3:
			errors.append("boss '%s': bars / quar / life need three entries." % b)
		for site in (r["sites"] as Dictionary).keys():
			if not r["abilities"].has(r["sites"][site]):
				errors.append("boss '%s': site %s switches off an unknown ability." % [b, site])
	return errors
