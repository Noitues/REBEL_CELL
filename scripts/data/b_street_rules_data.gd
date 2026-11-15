class_name BStreetRulesData
extends BContentData
## Street generation rules that are lists and labels rather than numbers (street_gen.json): node and room
## labels, floor and place names, the wheel archetype pools per tier, the counter wheels, the offer rule
## text. The numbers (layers, link chances, tier rows, reward weights, run health) are BStreetConfigData
## and BCampaignConfigData levers. One resource, id b_street_rules.

## Node type -> label ("fight" -> "ROUTER", ...).
@export var node_labels: Dictionary = {}
@export var room_labels: Dictionary = {}
@export var story_labels: PackedStringArray = PackedStringArray()
@export var places_mid: PackedStringArray = PackedStringArray()
@export var arch_pool_tier1: PackedStringArray = PackedStringArray()
@export var arch_pool_tier2plus: PackedStringArray = PackedStringArray()
@export var counter_wheels: PackedStringArray = PackedStringArray()
## Asset types a won fight counts (page `AKEYS`) and the cap per type and site (page `ASSET_CAP`): segments
## held over the cap pay credits (overCap).
@export var asset_keys: PackedStringArray = PackedStringArray()
@export var asset_cap: int = 0
## Implant pairs that exclude each other in rollImps (page code: LONG NUDGE / SNAP NUDGE), each [a, b].
@export var implant_exclusive: Array = []
@export_multiline var offer_rules: String = ""
## Opaque "streetGen" generation order note of the export (prose; the contract is in ENGINE_ORDER.md).
@export_multiline var generation_note: String = ""


func kind_name() -> String:
	return "street_rules"


func validate() -> PackedStringArray:
	var errors := super.validate()
	for t in ["fight", "elite", "event", "shop", "rack", "boss"]:
		if not node_labels.has(t):
			errors.append("Street rules: no label for node type '%s'." % t)
	if arch_pool_tier1.is_empty() or arch_pool_tier2plus.size() < arch_pool_tier1.size():
		errors.append("Street rules: archetype pools look wrong.")
	if asset_keys.is_empty() or asset_cap < 1:
		errors.append("Street rules: asset keys or asset cap missing.")
	return errors
