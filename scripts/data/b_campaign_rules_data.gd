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
## v37 stationed cells and v38 site raids are in the port scope (designer 2026-11-15, PORT_SPEC section 14): no held marker.
## v37 stationed cells (campaign.json `stations`). Array of Dictionary {id, name, last_runner_pinned, others_pinned,
## regroup_unpins, restation_free, pin_text}, one row per pinRule value 0..3, read from the prototype's own pinOf / moveFree.
@export var station_pin_rules: Array = []
## Array of Dictionary {id_form, screen, rule, code}: the station / advance / evac move grammar.
@export var station_moves: Array = []
@export_multiline var station_reach_rule: String = ""
@export_multiline var station_raid_rule: String = ""
## roster / forecast / trace_road / anchor / auto_place / after_raid -> opaque "$fn:" reference.
@export var station_raid_refs: Dictionary = {}
## The stationing functions (reach, pins, restation, advance, evacuate, roster, trace road) -> opaque "$fn:" reference.
@export var station_flow_refs: Dictionary = {}
## v38 site raids (campaign.json `stations.site_raids`): the numbered rules (target, layout, size, roster, result, PURGE recall).
@export var site_raid_rules: PackedStringArray = PackedStringArray()
## State field -> meaning (site.claimedAt, C.claimSeq, the route's sr block, the roster kinds).
@export var site_raid_state_fields: Dictionary = {}
## The site-raid functions (target, route, rosters, trim, health, rounds, evacuated end) -> opaque "$fn:" reference.
@export var site_raid_flow_refs: Dictionary = {}
## Slice S7 (campaign.json `crew_roll`): the callsigns an operative roll picks from (page AM NAMES, in page order).
@export var callsigns: PackedStringArray = PackedStringArray()
## The operative classes in page order (page OPK): the new-campaign candidates and the recruit pool walk it.
@export var op_classes: PackedStringArray = PackedStringArray()
## The class order of a random class roll (page Object.keys(AM.CLS)).
@export var class_order: PackedStringArray = PackedStringArray()
## The common core of every starter deck (page STARTER_CORE): the first starterSize minus the class starters of it.
@export var starter_core: PackedStringArray = PackedStringArray()
## The device kinds the HQ workshop can raise to star 2 (page WS_DEVK, `ws:dev:K`).
@export var workshop_devices: PackedStringArray = PackedStringArray()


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
	if station_pin_rules.size() != 4:
		errors.append("Campaign rules: expected 4 station pin rules (pinRule 0..3).")
	for i in station_pin_rules.size():
		if int((station_pin_rules[i] as Dictionary).get("id", -1)) != i:
			errors.append("Campaign rules: station pin rule %d is out of order." % i)
	if station_moves.is_empty():
		errors.append("Campaign rules: no station moves.")
	for ref in station_flow_refs.values():
		if not String(ref).begins_with("$fn:"):
			errors.append("Campaign rules: station flow reference '%s' is not a $fn: reference." % ref)
	if site_raid_rules.is_empty():
		errors.append("Campaign rules: no site raid rules.")
	for key in ["siteRaidTarget", "siteRaidRoute", "siteRosterOf", "recallRosterOf", "smallTrim", "smallHp", "smallLv", "smallEvacEnd"]:
		if not String(site_raid_flow_refs.get(key, "")).begins_with("$fn:"):
			errors.append("Campaign rules: site raid function '%s' has no $fn: reference." % key)
	if callsigns.is_empty() or op_classes.is_empty() or class_order.is_empty() or starter_core.is_empty() or workshop_devices.is_empty():
		errors.append("Campaign rules: the crew roll lists (callsigns, classes, class order, starter core, workshop devices) must not be empty.")
	return errors
