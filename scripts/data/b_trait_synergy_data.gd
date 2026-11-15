class_name BTraitSynergyData
extends BContentData
## A trait x weapon-tag synergy (traits.json `synergies`, with the short text of `pair_synergies`).

## The weapon tag group (HEAVY, EXPLOSIVE, ...).
@export var weapon_group: String = ""
## The proto id of the trait it needs.
@export var trait_id: String = ""
@export_multiline var text: String = ""
@export var short_text: String = ""

## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


func kind_name() -> String:
	return "trait_synergy"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if weapon_group == "" or trait_id == "" or text == "":
		errors.append("Trait synergy %s: group, trait or text missing." % id)
	errors.append_array(BOpData.check_row("Trait synergy %s" % id, ops, ["base"]))
	return errors
