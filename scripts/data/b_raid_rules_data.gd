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
	for kind in emplacement_kinds:
		var eo: Variant = emplacement_ops.get(kind)
		if not eo is Dictionary:
			errors.append("Raid rules: emplacement kind %s has no ops." % kind)
			continue
		errors.append_array(BOpData.check_row("Raid rules emplacement %s" % kind, eo, ["asset", "slot"]))
	return errors
