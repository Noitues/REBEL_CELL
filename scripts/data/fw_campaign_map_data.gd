class_name FwCampaignMapData
extends FwContentData
## GENERATED (tools/import_fw, FWB12). The table from Campaign B ids to the four-wedge perk rows (FwPerkData proto ids): every wheel2
## sticker id (BTalentWheelConfigData.w2_talents: signatures, majors, minors, the CROSS-TRAINED flavors) and every Campaign B implant
## (content/b/implant proto ids). The importer fails on a Campaign B id with no row, so the street seam never guesses an id.
## Lives in content/fourwedge/fw_campaign_map.tres.

const MAP_PATH: String = "res://content/fourwedge/fw_campaign_map.tres"

## Campaign B wheel2 sticker id -> FwPerkData proto id (talents.json).
@export var talents: Dictionary = {}
## Campaign B implant id -> FwPerkData proto id (implants.json, "I_" + the id).
@export var implants: Dictionary = {}

static var _shipped: FwCampaignMapData = null


## The shipped table, loaded once.
static func shipped() -> FwCampaignMapData:
	if _shipped == null:
		_shipped = load(MAP_PATH) as FwCampaignMapData
	return _shipped


func kind_name() -> String:
	return "map"


func validate() -> PackedStringArray:
	var errors: PackedStringArray = super.validate()
	if talents.is_empty() or implants.is_empty():
		errors.append("map '%s': the talent and implant tables are both needed." % id)
	for part in [talents, implants]:
		for k in part.keys():
			if String(k) == "" or String(part[k]) == "":
				errors.append("map '%s': an empty id ('%s' -> '%s')." % [id, k, part[k]])
	return errors


## The errors of this table against four-wedge `content` (every target is a perk row; empty = valid).
func check(content: FwContent) -> PackedStringArray:
	var errors: PackedStringArray = validate()
	for part in [talents, implants]:
		for k in part.keys():
			if not content.perks.has(String(part[k])):
				errors.append("map: %s -> %s is not a perk row." % [k, part[k]])
	return errors
