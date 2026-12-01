class_name BRaidCounterData
extends BContentData
## A row of the corp unit counter chart (raid_counter.json `counters`, v58d, first draft): the role that answers
## `unit`. Data only: no rule reads it yet.

@export var unit: String = ""
@export var counter_role: String = ""
## A second role that also answers it ("" = none).
@export var alt_role: String = ""
@export_multiline var why: String = ""


func kind_name() -> String:
	return "raid_counter"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if unit == "" or counter_role == "":
		errors.append("Raid counter %s: unit or counter role missing." % id)
	return errors
