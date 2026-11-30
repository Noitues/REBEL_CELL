class_name BPortLeversData
extends Resource
## PK1 (designer 2026-11-30, K4 C): campaign levers the GAME (a city-mode campaign) plays at other values than the export's default.
## The export's `levers.json` stays the page's truth (generated, check_import clean); these are applied by name (the page's lever ids)
## after the city is built, so the prototype goldens and legacy-lever tests never see them. Shipped in `content/config/b_port_levers.tres`.
## Read-only at runtime.

const CONFIG_PATH := "res://content/config/b_port_levers.tres"

## Page lever id -> value, applied with `BCampaignSession.apply_levers` in city mode (aimRepair 1: the aimed /root repair is back).
@export var city_levers: Dictionary = {"aimRepair": 1}


## The shipped values.
static func shipped() -> BPortLeversData:
	return load(CONFIG_PATH) as BPortLeversData


## Problems: a lever the campaign does not know.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var known: Array = BCampaignConfigData.PROTO_IDS.values()
	for id in city_levers.keys():
		if not known.has(String(id)):
			errors.append("BPortLeversData: unknown campaign lever %s" % String(id))
	return errors
