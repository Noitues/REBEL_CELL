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
## FWB34 (prototype FWPERKS): a four-wedge perk, offered (roll, shop) only while the street fight is four-wedge; never in Takeover mode. It has no build tag.
@export var fw_only: bool = false
## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## The template rarity: STARTER, COMMON, UNCOMMON, RARE, EPIC or UNIQUE ("" = none).
@export var rarity5: String = ""
## The modes the implant works in (today NETRUN).
@export var applies_to: PackedStringArray = PackedStringArray()
## SY35 (prototype PGA2, Q3): the one trigger the six opening-bonus implants state now (CORTEX ON_FIRE, PLATED ON_ASSIST_USED, EMITTER
## ON_LOSE, THORNCOAT ON_BLOCKED, DEEPWELL ON_REWARD, DOSSIERCHIP ON_POINTER_LANDS; "" = none) and the v76 text (the start-of-fight bonus
## it read before, shown at implTrig2 0). `ops` carry the trigger; the start bonuses of implTrig2 0 are the levers implStart*.
@export var trigger: String = ""
@export_multiline var text_old: String = ""
## The price before G2 (the pre-G2 price; the C4 raid-half add is gone from the page, PGA2 Q7). 0 = none.
@export var price_credits_old: int = 0
## SY29 (prototype G2, lever scope2): "ONE_OPERATIVE" = the implant belongs to one operative and is active when that operative runs
## the street ("" = no carrier record; scope2 0). `price_credits_old` is then the pre-G2 price.
@export var carrier: String = ""
## SY29 (G2): the price before C4 and G2 (the value order of the G2 price table; generated, `price_credits_old` less the C4 add).
@export var price_base: int = 0


func kind_name() -> String:
	return "implant"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if not ["common", "uncommon", "rare"].has(rarity):
		errors.append("Implant %s: unknown rarity '%s'." % [id, rarity])
	if build == "" and not new_1130 and not fw_only:
		errors.append("Implant %s: no build." % id)
	if text == "":
		errors.append("Implant %s: no text." % id)
	errors.append_array(BOpData.check_row("Implant %s" % id, ops, ["base"]))
	return errors
