class_name BTraitData
extends BContentData
## An operative trait (traits.json), rolled at recruit. `signature_for` lists the classes whose signature
## set holds it (traits.json `class_signature`).

@export var display_name: String = ""
@export_multiline var text: String = ""
@export var signature_for: PackedStringArray = PackedStringArray()


func kind_name() -> String:
	return "trait"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or text == "":
		errors.append("Trait %s: name or text missing." % id)
	return errors
