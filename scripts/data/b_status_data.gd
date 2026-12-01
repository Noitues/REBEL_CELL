class_name BStatusData
extends BTaggedData
## A Takeover status (statuses.json). Holder = who carries it; duration_rule = how it ends. The behavior
## is a closed set of handlers in rule code (slice S3); the numbers it uses are config levers named here.

const HOLDERS: Array[String] = ["runner", "seg", "wheel"]
const SIDES: Array[String] = ["buff", "debuff"]
const DURATION_RULES: Array[String] = ["", "count", "decay", "perm", "seal", "used"]

@export var display_name: String = ""
@export var holder: String = "seg"
@export var side: String = "buff"
@export var icon: String = ""
@export_multiline var text: String = ""
## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}
## Names of the config levers this status reads.
@export var levers: PackedStringArray = PackedStringArray()
## "" = none given in the export (the prototype has no rule for it).
@export var duration_rule: String = ""
## The start value of a wheel status (page `ST[k].init()`): the lever that gives it ("" = none), or text (a status that
## starts as the empty text, ADAPT), else 0. Only wheel statuses (holder "wheel") have one; the fight starts them at it.
@export var init_lever: String = ""
@export var init_text: bool = false
## True for the five runner-side debuffs the corp inflicts on the runner (statuses.json `debuffs`).
@export var runner_debuff: bool = false


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## The template state word this status is ("" = no template word).
@export var state_id: String = ""
## SY19 (prototype A2): who holds the state, template axis `holder` (YOU / YOURS / CORP / UNIT / THEIRS). The old `holder`
## (runner / wheel / seg) stays and is the one the port reads.
@export var state_holder: String = ""


func kind_name() -> String:
	return "status"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if not HOLDERS.has(holder):
		errors.append("Status %s: unknown holder '%s'." % [id, holder])
	if not SIDES.has(side):
		errors.append("Status %s: unknown side '%s'." % [id, side])
	if not DURATION_RULES.has(duration_rule):
		errors.append("Status %s: unknown duration rule '%s'." % [id, duration_rule])
	errors.append_array(BOpData.check_row("Status %s" % id, ops, ["base"]))
	if holder != "wheel" and (init_lever != "" or init_text):
		errors.append("Status %s: only a wheel status has a start value." % id)
	if init_lever != "" and init_text:
		errors.append("Status %s: start value is both a lever and text." % id)
	return errors
