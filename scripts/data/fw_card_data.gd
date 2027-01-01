class_name FwCardData
extends FwContentData
## GENERATED (tools/import_fw). One four-wedge card: ids and levers only; the card's rule is code in scripts/core/four_wedge.

const PLAYS_AS: Array[String] = ["buff", "now", "power"]
## Q = a unique (never offered), J = the dead card GLITCH (never offered); export v21.
const RARITIES: Array[String] = ["C", "U", "R", "Q", "J"]
## The key in `face` of a card that is not as the export has it: {number printed on its face: what it reads now}; its cost is `cost`.
const FACE_CHANGES: String = "changes"
## The dead card's rarity (GLITCH: never offered, it only pays its cost).
const RARITY_DEAD: String = "J"

@export var display_name: String = ""
@export var cost: int = 0
## SURGE X: the export's cost is "X" (all your energy, at least 1); `cost` reads 0.
@export var cost_x: bool = false
@export var rarity: String = "C"
## buff = sits on one of your wedges; now = acts when played; power = lasts the fight.
@export var plays_as: String = "buff"
@export var kind: String = ""
@export var target: String = ""
@export var family: String = ""
@export var tags: PackedStringArray = PackedStringArray()
@export var only_on: String = ""
@export var exhaust: bool = false
@export var converts_to: String = ""
@export var is_status: bool = false
@export var rule_text: String = ""
## The four readings [ATTACK, DEFEND, HEAL, STATUS] of a buff.
@export var readings: PackedStringArray = PackedStringArray()
@export var face: Dictionary = {}


func kind_name() -> String:
	return "card"


func validate() -> PackedStringArray:
	var errors: PackedStringArray = super.validate()
	if not PLAYS_AS.has(plays_as):
		errors.append("card '%s': plays_as '%s' unknown." % [id, plays_as])
	if not RARITIES.has(rarity):
		errors.append("card '%s': rarity '%s' unknown." % [id, rarity])
	if cost < 0:
		errors.append("card '%s': cost below 0." % id)
	return errors
