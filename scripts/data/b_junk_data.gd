class_name BJunkData
extends BTaggedData
## One junk kind (junk.json): BURN, DEADCODE, GLITCH, HANDSHAKE, LEAK, TOLL. What the junk does lives in
## config levers named by `levers`.

@export var display_name: String = ""
@export var cost: int = 0
@export_multiline var text: String = ""
## The reason shown when the card cannot be played.
@export var why: String = ""
## Name of the lever that holds the BURN health cost ("" = none).
@export var lever_burn_hp: String = ""
## Names of the levers the junk reads (comma separated; "" = none).
@export var levers: String = ""
@export var playable_junk: bool = false
## Rank when an answer card exhausts junk from hand (page JUNKPRI: 0 = exhausted first); -1 = unranked (after the ranked).
@export var exhaust_rank: int = -1
## V58c (designer 2026-11-30): the row stays but no corp plan step adds it while the lever junkGlitch is 0.
@export var removed_1130: bool = false
@export var removed_note: String = ""
## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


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
	return "junk"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if text == "" or why == "":
		errors.append("Junk %s: text or why missing." % id)
	if exhaust_rank < -1:
		errors.append("Junk %s: exhaust_rank below -1." % id)
	errors.append_array(BOpData.check_row("Junk %s" % id, ops, ["base"]))
	return errors
