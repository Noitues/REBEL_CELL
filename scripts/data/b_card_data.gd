class_name BCardData
extends BContentData
## A Takeover card (cards.json: 174 playable, 14 unique, 6 junk rows). The numbers of a card's effect are
## still inside its hand-written prototype function until slice S1b; the three texts hold them as text.

const RARITIES: Array[String] = ["common", "junk", "rare", "start", "uncommon", "unique"]
const TARGETS: Array[String] = ["adj", "corp", "corpv", "dir", "none", "ours"]
const KINDS: Array[String] = ["ATTACK", "BLOCK", "CHAIN", "DELAY", "DISABLE", "DRAW", "ENERGY", "FIRE", "MARK", "POS", "POWER", "SPLASH", "VIRUS"]
const UP2_RIDERS: Array[String] = ["", "draw", "en", "exp", "plate", "vir"]

@export var display_name: String = ""
## Energy cost of the base card. -1 with cost_x = the card costs X (all the energy left).
@export var cost: int = 0
## Cost of the + version (-1 with cost_x_up1 = X).
@export var cost_up1: int = 0
## Cost of the ++ version; -1 = the ++ version has the + cost (no cost cut).
@export var cost_up2: int = -1
@export var cost_x: bool = false
@export var cost_x_up1: bool = false
## "none" | "corp" | "corpv" | "adj" | "dir" | "ours": what the card must be aimed at.
@export var target: String = "none"
@export var archetype: String = ""
@export var archetype_name: String = ""
@export var rarity: String = "common"
## The card type (ATTACK, BLOCK, ...). Also the type of build tag the card synergizes with.
@export var kind: String = "ATTACK"
@export var exhaust: bool = false
@export var junk: bool = false
@export var unique: bool = false
## Innate: starts in the opening hand.
@export var inn: bool = false
@export var classes: PackedStringArray = PackedStringArray()
@export var neutral: bool = false
@export var in_pool: bool = false
@export var builds: PackedStringArray = PackedStringArray()
@export var builds_v18: PackedStringArray = PackedStringArray()
@export var price_credits: int = 0
@export_multiline var text_base: String = ""
@export_multiline var text_up1: String = ""
@export_multiline var text_up2: String = ""
@export var has_ok_rule: bool = false
@export var has_why: bool = false
## Short name used in some prototype texts ("" = none).
@export var nm: String = ""
## Opaque "$fn:<path>" references to the prototype functions until S1b turns them into operations.
@export var fn_ref: String = ""
@export var tx_ref: String = ""
@export var ok_ref: String = ""
## Why the card cannot be played (text, "" = none).
@export var why: String = ""
## Which ++ rider the card carries ("" = none): draw | en | exp | plate | vir.
@export var up2_rider: String = ""
## For unique cards: the unique's own definition (the same data as the BUniqueData row).
@export var unique_def: Dictionary = {}


func kind_name() -> String:
	return "card"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if not RARITIES.has(rarity):
		errors.append("Card %s: unknown rarity '%s'." % [id, rarity])
	if not TARGETS.has(target):
		errors.append("Card %s: unknown target '%s'." % [id, target])
	if not KINDS.has(kind):
		errors.append("Card %s: unknown kind '%s'." % [id, kind])
	if not UP2_RIDERS.has(up2_rider):
		errors.append("Card %s: unknown ++ rider '%s'." % [id, up2_rider])
	if cost < 0 and not cost_x:
		errors.append("Card %s: negative cost without cost_x." % id)
	if fn_ref != "" and not fn_ref.begins_with("$fn:"):
		errors.append("Card %s: fn_ref is not a $fn: reference." % id)
	if text_base == "":
		errors.append("Card %s: no base text." % id)
	return errors
