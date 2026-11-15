class_name BTraitData
extends BContentData
## An operative trait (traits.json), rolled at recruit. `signature_for` lists the classes whose signature
## set holds it (traits.json `class_signature`).

@export var display_name: String = ""
@export_multiline var text: String = ""
@export var signature_for: PackedStringArray = PackedStringArray()
## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}
## "raid" = the effect is a raid rule, held with the raid kit (RAID HOLD); ops is then empty.
@export var ops_held: String = ""


func kind_name() -> String:
	return "trait"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or text == "":
		errors.append("Trait %s: name or text missing." % id)
	errors.append_array(BOpData.check_row("Trait %s" % id, ops, ["base"]))
	return errors
