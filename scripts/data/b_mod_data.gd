class_name BModData
extends BContentData
## A weapon mod (mods.json `mods`). `text` is the plain text (for a text built by code, the page's rendering of it).
## `rar` is the rarity tier 1..3.

@export var display_name: String = ""
@export var cost: int = 0
@export var rar: int = 1
@export_multiline var text: String = ""

## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


func kind_name() -> String:
	return "mod"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "":
		errors.append("Mod %s: no name." % id)
	if cost < 0 or rar < 1 or rar > 3:
		errors.append("Mod %s: cost or rarity tier out of range." % id)
	if text == "":
		errors.append("Mod %s: no text." % id)
	errors.append_array(BOpData.check_row("Mod %s" % id, ops, ["base"]))
	return errors
