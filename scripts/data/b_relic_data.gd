class_name BRelicData
extends BContentData
## A relic (campaign.json `relics`): a raid reward kept for the campaign. Its effect is a rule in the raid
## slice; only the name and text are data here.

@export var display_name: String = ""
@export_multiline var text: String = ""


func kind_name() -> String:
	return "relic"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or text == "":
		errors.append("Relic %s: name or text missing." % id)
	return errors
