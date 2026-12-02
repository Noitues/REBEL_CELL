class_name BCardData
extends BTaggedData
## A Takeover card (cards.json: 174 playable, 14 unique, 6 junk rows). The numbers of a card's effect are
## are in `ops` (by tier); the three texts hold them as text and are checked against the ops by the export.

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
## One copy per cell (page `uniq`): never offered while any operative holds one.
@export var one_per_cell: bool = false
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
## Operations of the card by tier ({base, up1, up2}, the ++ rider included). Replaces the prototype's functions.
@export var ops: Dictionary = {}
## The "can it be played" rule by tier: [cond list base, +, ++]; empty = always playable (has_ok_rule false).
@export var ops_ok: Array = []
## A non-unique POWER card's standing effect while it is in play: the hook rows ([ops], one tier; the unique powers keep
## theirs in BUniqueData.ops). Empty = the card has none (METRONOME) or is not a non-unique POWER.
@export var ops_power: Array = []
## Tags the card gives the ones it plays with (e.g. "breach"); empty = none.
@export var ops_tags: PackedStringArray = PackedStringArray()
## SY35 (prototype PGA2, Q5): the card tags the engine reads instead of card names (TWIN breach, U_KEY splice, BACKDOOR backdoor_ok, GYROSTAB
## nudge, LONGNUDGE / SNAPNUDGE spin, ROOTACCESS / SNARE disabler, SHAPED / CLUSTERPACK aoe); `ops/cards.ops.json` tags equal them.
@export var tags: PackedStringArray = PackedStringArray()
## Highest integrity of a target the card accepts, by tier [base, +, ++] (amt); empty = no limit.
@export var ops_tgt_hp_max: Array = []
## Why the card cannot be played (text, "" = none).
@export var why: String = ""
## Which ++ rider the card carries ("" = none): draw | en | exp | plate | vir.
@export var up2_rider: String = ""
## For unique cards: the unique's own definition (the same data as the BUniqueData row).
@export var unique_def: Dictionary = {}


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## The template rarity: STARTER, COMMON, UNCOMMON, RARE, EPIC or UNIQUE ("" = none).
@export var rarity5: String = ""
## The template class gate: one class, else NEUTRAL (export key `class`).
@export var tag_class: String = ""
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
## Junk only: the uniques whose cost puts a copy in the deck for good (those copies are origin CREATED, lifetime DECK).
@export var created_by: PackedStringArray = PackedStringArray()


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
	errors.append_array(BOpData.check_row("Card %s" % id, ops, ["base", "up1", "up2"]))
	errors.append_array(BOpData.check_row("Card %s power" % id, {"power": ops_power}, ["power"]))
	if text_base == "":
		errors.append("Card %s: no base text." % id)
	return errors
