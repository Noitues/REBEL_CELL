class_name BModData
extends BContentData
## A weapon mod (mods.json `mods`). `text` is the plain text, `text_fn` the opaque "$fn:" reference of a
## text built by code (either may be empty, never both). `rar` is the rarity tier 1..3.

@export var display_name: String = ""
@export var cost: int = 0
@export var rar: int = 1
@export_multiline var text: String = ""
@export var text_fn: String = ""


func kind_name() -> String:
	return "mod"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "":
		errors.append("Mod %s: no name." % id)
	if cost < 0 or rar < 1 or rar > 3:
		errors.append("Mod %s: cost or rarity tier out of range." % id)
	if text == "" and text_fn == "":
		errors.append("Mod %s: no text." % id)
	return errors
