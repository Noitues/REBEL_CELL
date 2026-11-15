class_name BDoctrineData
extends BContentData
## A raid doctrine (doctrines.json `doctrines`): how the corp reshapes the waves, what counters it
## (`counter_text`) and which raid build it punishes (`punish`, "" for STANDARD). The order of the doctrines is
## BRaidRulesData.doctrine_order.

@export var display_name: String = ""
@export_multiline var text: String = ""
@export_multiline var counter_text: String = ""
@export var punish: String = ""


func kind_name() -> String:
	return "doctrine"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or text == "" or counter_text == "":
		errors.append("Doctrine %s: name or text missing." % id)
	return errors
