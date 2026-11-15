class_name BCampaignRulesData
extends BContentData
## Campaign structure that is lists and names rather than numbers (campaign.json): corps, city street
## names, hacks, Heat marks, class XP thresholds, starter weapon bias (raid weapon ids stay opaque strings:
## the raid kit is on hold), flow function references. The numbers (Heat, prices, recruit, HQ integrity,
## raid timing) are BCampaignConfigData levers. One resource, id b_campaign_rules.

@export var corps: PackedStringArray = PackedStringArray()
## The chain letters of the city grid ("ABCDEFGH").
@export var city_chains: String = ""
@export var avenue_names: PackedStringArray = PackedStringArray()
@export var cross_street_names: PackedStringArray = PackedStringArray()
@export var district_names: PackedStringArray = PackedStringArray()
## Array of Dictionary {id, name, text}: the Corp HQ hacks.
@export var hacks: Array = []
## The lever names of the raid marks, and their values (25, 50, 75, then the PURGE at 100).
@export var heat_mark_levers: PackedStringArray = PackedStringArray()
@export var heat_marks: PackedInt32Array = PackedInt32Array()
## Operative XP needed for levels 2..5 (classes.json `levels.xp`, equal to talents.json `xp_levers`).
@export var xp_thresholds: PackedInt32Array = PackedInt32Array()
## class id -> weapon ids (opaque strings).
@export var starter_weapon_bias: Dictionary = {}
## campaign.json `flow_code`: flow step -> opaque "$fn:" reference.
@export var flow_refs: Dictionary = {}


func kind_name() -> String:
	return "campaign_rules"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if corps.is_empty():
		errors.append("Campaign rules: no corps.")
	if heat_marks.size() != heat_mark_levers.size() or heat_marks.is_empty():
		errors.append("Campaign rules: Heat marks and their levers differ.")
	for i in range(1, heat_marks.size()):
		if heat_marks[i] <= heat_marks[i - 1]:
			errors.append("Campaign rules: Heat marks must rise.")
	if xp_thresholds.size() != 4:
		errors.append("Campaign rules: expected 4 XP thresholds.")
	return errors
