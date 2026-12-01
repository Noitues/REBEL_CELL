class_name BImplantData
extends BTaggedData
## A Takeover implant (implants.json). `plus` is the text of its upgraded (+) version; the numbers are in
## the texts until S1b.

@export var display_name: String = ""
@export var rarity: String = "common"
@export var price_credits: int = 0
@export_multiline var text: String = ""
@export_multiline var plus: String = ""
## A spike implant: a big effect with a cost.
@export var spike: bool = false
## The build tag the implant belongs to.
@export var build: String = ""
## SY16 (prototype V59a): a gap1130 implant (PILOTLIGHT), offered only while the campaign lever gap1130 is 1. It has no build tag.
@export var new_1130: bool = false
## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## The template rarity: STARTER, COMMON, UNCOMMON, RARE, EPIC or UNIQUE ("" = none).
@export var rarity5: String = ""
## The modes the implant works in (today NETRUN).
@export var applies_to: PackedStringArray = PackedStringArray()


func kind_name() -> String:
	return "implant"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if not ["common", "uncommon", "rare"].has(rarity):
		errors.append("Implant %s: unknown rarity '%s'." % [id, rarity])
	if build == "" and not new_1130:
		errors.append("Implant %s: no build." % id)
	if text == "":
		errors.append("Implant %s: no text." % id)
	errors.append_array(BOpData.check_row("Implant %s" % id, ops, ["base"]))
	return errors
