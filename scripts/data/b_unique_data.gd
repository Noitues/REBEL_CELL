class_name BUniqueData
extends BTaggedData
## A unique power card (uniques.json): a power that lasts the fight, paid for with a cost kind. The cost
## and effect numbers are inside prototype functions until S1b; `cost_n` and the texts are data.

const COST_KINDS: Array[String] = ["corphp", "counter", "esc", "harden", "implant", "junk", "maxhp", "playhp", "start"]

@export var display_name: String = ""
@export var build: String = ""
## The class that owns the unique (class_id, because `class` is a GDScript keyword).
@export var class_id: String = ""
## cost_def.k: which kind of cost applyUq applies.
@export var cost_kind: String = ""
## cost_def.n: the size of the cost (a count or an amount; 0 = none).
@export var cost_n: int = 0
## cost_def.st: a status named by the cost ("" = none).
@export var cost_status: String = ""
## cost_def.card: a card named by the cost ("" = none; a junk kind for cost_kind junk).
@export var cost_card: String = ""
@export var cost_text: String = ""
## What the power does, as text ("" = none given).
@export_multiline var effect_text: String = ""
## The standing effect while the power is in play: {power: [ops]} (the card itself is the U_ row of BCardData).
@export var ops: Dictionary = {}
@export_multiline var text_base: String = ""
@export_multiline var text_up1: String = ""


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## The template rarity: STARTER, COMMON, UNCOMMON, RARE, EPIC or UNIQUE ("" = none).
@export var rarity5: String = ""
## Template card kind: ATTACK, POWER or POS (the old `kind` stays).
@export var card_kind: String = ""
## Template keywords: EXHAUST, INNATE, ONE_PER_CELL, JUNK, UNPLAYABLE.
@export var keywords: PackedStringArray = PackedStringArray()
## Template target word (the old `target` in upper case).
@export var card_target: String = ""
## How long a copy lives: DECK, FIGHT or TURN.
@export var lifetime: String = ""
## Where a copy comes from: REWARD, STARTER, CREATED or CORP.
@export var origin: String = ""
## The zone a copy enters: DRAW, DISCARD, HAND or EXHAUST.
@export var enters: String = ""


func kind_name() -> String:
	return "unique"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if not COST_KINDS.has(cost_kind):
		errors.append("Unique %s: unknown cost kind '%s'." % [id, cost_kind])
	if class_id == "" or build == "":
		errors.append("Unique %s: class or build missing." % id)
	errors.append_array(BOpData.check_row("Unique %s" % id, ops, ["power"]))
	return errors
