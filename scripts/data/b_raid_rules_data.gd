class_name BRaidRulesData
extends BContentData
## Raid structure that is lists, tables and names rather than single numbers (weapons, emplacements, raid_levels,
## doctrines, roles, layouts, site_slots, ref_crews .json). The numbers themselves are BRaidConfigData levers; the
## `*_levers` tables here are the export's own grouped copies of them (the importer checks they equal the levers).
## One resource, id b_raid_rules.

## Reach shape levers and weapon levers by name (copies of raid levers).
@export var reach_shape_levers: Dictionary = {}
@export var weapon_levers: Dictionary = {}
## Claimed-site asset kinds and defense slot kinds, with their texts.
@export var emplacement_kinds: PackedStringArray = PackedStringArray()
@export var asset_text: Dictionary = {}
@export var slot_kinds: PackedStringArray = PackedStringArray()
@export var slot_text: Dictionary = {}
@export var slot_levers: Dictionary = {}
@export var emplacement_levers: Dictionary = {}
## Cell indexes of the fixed turret sites.
@export var turret_sites: PackedInt32Array = PackedInt32Array()
## Emplacement kind -> {"asset": [ops], "slot": [ops]} (what an asset / a defense slot of that kind does).
@export var emplacement_ops: Dictionary = {}
## SY18 (prototype TS-A tag schema, data only): the claimed-site asset kinds as template rows ({id, object_type SITE_ASSET, scope, family[],
## delivery}) and the hook of each kind's ops ({trigger, filters, verb, scaler}) by kind.
@export var site_asset_rows: Array = []
@export var emplacement_hooks: Dictionary = {}
@export var site_slot_levers: Dictionary = {}
## Raid length / strength tables: lever copies, the Heat -> unit health percent samples, the Heat marks of a raid.
@export var raid_level_levers: Dictionary = {}
@export var raid_round_levers: Dictionary = {}
@export var heat_hp_pct_samples: Dictionary = {}
@export var raid_heats: PackedInt32Array = PackedInt32Array()
## Doctrines in unlock order; doctrine -> build it punishes; doctrine -> pieces that work with it.
@export var doctrine_order: PackedStringArray = PackedStringArray()
@export var doctrine_punish: Dictionary = {}
@export var doctrine_synergy: Dictionary = {}
## Roles: display order, item -> roles per group (D devices, M mods, R talents, T traits, W weapons), class -> roles.
@export var role_order: PackedStringArray = PackedStringArray()
@export var role_tab: Dictionary = {}
@export var class_roles: Dictionary = {}
## Layouts: order, the prototype validator's error templates and levers, the generator's note.
@export var layout_order: PackedStringArray = PackedStringArray()
@export var layout_validator_rules: PackedStringArray = PackedStringArray()
@export var layout_validator_levers: Dictionary = {}
@export var layout_generator_note: String = ""
## Reference crews: line -> {chain, cls, nm, tx}, Heat marks, budget by Heat, strength names, star pairs.
@export var ref_crew_lines: Dictionary = {}
@export var ref_crew_heats: PackedInt32Array = PackedInt32Array()
@export var ref_crew_budget: Dictionary = {}
@export var ref_crew_strength: PackedStringArray = PackedStringArray()
@export var ref_crew_star: Dictionary = {}
## Engine tables (roles.json `engine_tables`, slice S6): the page's key orders of the weapon / device / mod / trait /
## talent objects (shop rolls and talent offers draw over them), the talents that stack, unit letters by the inline
## resolver test they meet (tank / skeet damage targets, the SNIPE resist), the SPAWNER strike rank by unit letter,
## and each class's raid weapon synergy (SHORT / LONG / TECH / BUILD, or none).
@export var weapon_order: PackedStringArray = PackedStringArray()
@export var device_order: PackedStringArray = PackedStringArray()
@export var mod_order: PackedStringArray = PackedStringArray()
@export var trait_order: PackedStringArray = PackedStringArray()
@export var talent_order: PackedStringArray = PackedStringArray()
@export var talent_stack: PackedStringArray = PackedStringArray()
## The trait x tag synergies in the page order (SYN): an act lists its synergies in this order.
@export var synergy_order: PackedStringArray = PackedStringArray()
## The chains in the page order (CHAINS): the ready list and the playback read this order.
@export var chain_order: PackedStringArray = PackedStringArray()
@export var unit_tags: Dictionary = {}
@export var strike_rank: Dictionary = {}
@export var class_weapon_syn: Dictionary = {}
## The link effect of two neighbors whose class pair has no link of its own ({id, k}; page LINKDEF).
@export var link_default: Dictionary = {}
## Relic effects the raid reads (relic id -> {income | shop_weapon | merge_n | claymore}), the round-3 rare offer
## ({weapon, p, star_weapon, star_other}) and the trait cap of the extra-trait talent.
@export var relic_effects: Dictionary = {}
@export var auction_rule: Dictionary = {}
@export var max_traits: int = 0


func kind_name() -> String:
	return "raid_rules"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if emplacement_kinds.is_empty() or slot_kinds.is_empty():
		errors.append("Raid rules: no emplacement or slot kinds.")
	if doctrine_order.is_empty() or layout_order.is_empty() or role_order.is_empty():
		errors.append("Raid rules: no doctrine, layout or role order.")
	for kind in slot_kinds:
		if not slot_text.has(kind):
			errors.append("Raid rules: slot kind %s has no text." % kind)
	for h in ref_crew_heats:
		if not ref_crew_budget.has(str(h)):
			errors.append("Raid rules: no reference crew budget for Heat %d." % h)
	if weapon_order.is_empty() or device_order.is_empty() or mod_order.is_empty() or trait_order.is_empty() or talent_order.is_empty():
		errors.append("Raid rules: an engine key order is empty.")
	for tag in ["tank", "skeet", "skeet_tags", "snipe_resist"]:
		if not unit_tags.get(tag) is Array or (unit_tags[tag] as Array).is_empty():
			errors.append("Raid rules: unit tag %s lists no unit." % tag)
	if strike_rank.is_empty():
		errors.append("Raid rules: no strike rank.")
	for kind in emplacement_kinds:
		var eo: Variant = emplacement_ops.get(kind)
		if not eo is Dictionary:
			errors.append("Raid rules: emplacement kind %s has no ops." % kind)
			continue
		errors.append_array(BOpData.check_row("Raid rules emplacement %s" % kind, eo, ["asset", "slot"]))
	return errors
