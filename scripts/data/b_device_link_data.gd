class_name BDeviceLinkData
extends BContentData
## A link effect (devices.json `link_effects`): what two operatives of the classes in the pair id (for example
## "FIXER+GUNNER") get while linked. `effect_key` is the prototype's effect code (`k`).

@export var effect_id: String = ""
@export var effect_key: String = ""
@export_multiline var text: String = ""


func kind_name() -> String:
	return "device_link"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if effect_id == "" or effect_key == "" or text == "":
		errors.append("Link effect %s: name, key or text missing." % id)
	if proto_id.split("+").size() != 2:
		errors.append("Link effect %s: proto id is not CLASS+CLASS." % id)
	return errors
