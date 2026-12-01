class_name BRaidCounterData
extends BContentData
## A row of the corp unit counter chart (raid_counter.json `counters`, v58d, first draft): the role that answers
## `unit`. Data only: no rule reads it yet.

@export var unit: String = ""
@export var counter_role: String = ""
## A second role that also answers it ("" = none).
@export var alt_role: String = ""
@export_multiline var why: String = ""


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## Families that answer this unit (template).
@export var answered_by_family: PackedStringArray = PackedStringArray()
## Damage types that answer this unit.
@export var answered_by_damage_type: PackedStringArray = PackedStringArray()
## Damage tags that answer this unit.
@export var answered_by_damage_tag: PackedStringArray = PackedStringArray()


func kind_name() -> String:
	return "raid_counter"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if unit == "" or counter_role == "":
		errors.append("Raid counter %s: unit or counter role missing." % id)
	return errors
