class_name FwPerkData
extends FwContentData
## GENERATED (tools/import_fw). A talent, implant or unique as the four-wedge fight sees it (export v20, ENGINE_ORDER section G): its
## state (FIGHT = a rule inside the fight, INPUT = a fight input, SEAM / NEEDS_LINE / NOT_BUILT / WAIT / DROP = no fight rule), the two numbers
## the rule reads (`n`, `n2`) and the hook words that describe it. The rule itself is code in FwResolver / FwPlay / FwFight.

const STATE_FIGHT: String = "FIGHT"
const STATE_INPUT: String = "INPUT"
const STATE_DROP: String = "DROP"
const KINDS: PackedStringArray = ["SIGNATURE", "MAJOR", "MINOR", "IMPLANT", "UNIQUE", "CROSS_TRAINED"]

## The Campaign B id (the export's id of an implant row without the "I_").
@export var campaign_b_id: String = ""
@export var display_name: String = ""
@export var kind: String = ""
@export var state: String = ""
@export var n: int = 0
@export var n2: int = 0
@export var line: String = ""
@export var hook_trigger: String = ""
@export var hook_filters: PackedStringArray = PackedStringArray()
@export var hook_verb: String = ""
@export var hook_scaler: String = ""
## Signatures only: the fight's family, the signature card, what EXTRA MAG (+1 number) and LONG ARM (+1 reach) change.
@export var family: String = ""
@export var cls: String = ""
@export var card: String = ""
@export var sig_number: String = ""
@export var sig_reach: String = ""
## Cross-trained rows only: the card added to the deck and the signature it belongs to.
@export var adds_card: String = ""
@export var of_signature: String = ""
## Uniques only (v21): the card is `card`, `family` is the unique's family ("" = class card); the cost in words, when it applies (deck = in every
## fight whose deck holds the card, play = paid when the card is played) and the card the campaign adds to the deck (adds_card, "GLITCH" or "").
@export var cost_line: String = ""
@export var cost_when: String = ""


func kind_name() -> String:
	return "perk"


func validate() -> PackedStringArray:
	var errors: PackedStringArray = super.validate()
	if not KINDS.has(kind):
		errors.append("perk '%s': unknown kind '%s'." % [id, kind])
	if state == "":
		errors.append("perk '%s': state is empty." % id)
	if kind == "SIGNATURE" and (family == "" or card == ""):
		errors.append("perk '%s': a signature names a family and a card." % id)
	if kind == "UNIQUE" and (card == "" or not ["deck", "play"].has(cost_when)):
		errors.append("perk '%s': a unique names its card and when its cost applies." % id)
	if kind == "CROSS_TRAINED" and adds_card == "":
		errors.append("perk '%s': a cross-trained row adds a card." % id)
	return errors
