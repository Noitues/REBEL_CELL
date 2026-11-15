class_name BImplantData
extends BContentData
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
## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


func kind_name() -> String:
	return "implant"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if not ["common", "uncommon", "rare"].has(rarity):
		errors.append("Implant %s: unknown rarity '%s'." % [id, rarity])
	if build == "":
		errors.append("Implant %s: no build." % id)
	if text == "":
		errors.append("Implant %s: no text." % id)
	errors.append_array(BOpData.check_row("Implant %s" % id, ops, ["base"]))
	return errors
