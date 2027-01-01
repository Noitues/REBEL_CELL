class_name BTraitData
extends BTaggedData
## An operative trait (traits.json), rolled at recruit. `signature_for` lists the classes whose signature
## set holds it (traits.json `class_signature`).

@export var display_name: String = ""
@export_multiline var text: String = ""
@export var signature_for: PackedStringArray = PackedStringArray()
## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## The template class gate: one class, else NEUTRAL (export key `class`).
@export var tag_class: String = ""


func kind_name() -> String:
	return "trait"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or text == "":
		errors.append("Trait %s: name or text missing." % id)
	errors.append_array(BOpData.check_row("Trait %s" % id, ops, ["base"]))
	return errors
