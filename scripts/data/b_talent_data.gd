class_name BTalentData
extends BContentData
## A talent (talents.json): an operative level-up pick. Its numbers are in the text and in prototype
## functions until S1b; `class_id` "" = open to every class.

@export var display_name: String = ""
@export_multiline var text: String = ""
@export var class_id: String = ""
## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}
## "raid" = the effect is a raid rule, held with the raid kit (RAID HOLD); ops is then empty.
@export var ops_held: String = ""


func kind_name() -> String:
	return "talent"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or text == "":
		errors.append("Talent %s: name or text missing." % id)
	errors.append_array(BOpData.check_row("Talent %s" % id, ops, ["base"]))
	return errors
