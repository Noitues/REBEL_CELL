class_name BModData
extends BTaggedData
## A weapon mod (mods.json `mods`). `text` is the plain text (for a text built by code, the page's rendering of it).
## `rar` is the rarity tier 1..3.

@export var display_name: String = ""
@export var cost: int = 0
@export var rar: int = 1
@export_multiline var text: String = ""

## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## The template rarity: STARTER, COMMON, UNCOMMON, RARE, EPIC or UNIQUE ("" = none).
@export var rarity5: String = ""
## Template damage tags (PIERCE, AP, EXPLOSIVE, LINE ...).
@export var damage_tags: PackedStringArray = PackedStringArray()
## Enemy words this is strong against.
@export var strong_vs: PackedStringArray = PackedStringArray()
## States this applies (template state words).
@export var applies: PackedStringArray = PackedStringArray()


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
