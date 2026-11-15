class_name BUniqueData
extends BContentData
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
## Opaque "$fn:<path>" reference to the prototype's effect function until S1b.
@export var effect_ref: String = ""
@export_multiline var text_base: String = ""
@export_multiline var text_up1: String = ""


func kind_name() -> String:
	return "unique"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if not COST_KINDS.has(cost_kind):
		errors.append("Unique %s: unknown cost kind '%s'." % [id, cost_kind])
	if class_id == "" or build == "":
		errors.append("Unique %s: class or build missing." % id)
	if effect_ref != "" and not effect_ref.begins_with("$fn:"):
		errors.append("Unique %s: effect_ref is not a $fn: reference." % id)
	return errors
