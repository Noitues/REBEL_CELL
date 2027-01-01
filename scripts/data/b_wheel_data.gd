class_name BWheelData
extends BContentData
## One of the 29 corp wheels (wheels.json): 12 starting segments, a plan, a wall / seal target rule, and
## the build it counters. Generic content (NAME_MAP 8); the look comes from art, not from this schema.

const CRUSH_TYPES: Array[String] = ["", "crush", "wave"]
const WALL_RULES: Array[String] = ["", "arc", "key", "ptr", "ring"]
const SEAL_RULES: Array[String] = ["", "hit", "key", "ptr", "weak"]
## The export has 18 wheels with 11 listed segments and 11 newer ones with 12 (wheels.json says "12 starting
## segment types"). S0 / S3 must say whether the 12th is a start segment added by setup; until then both pass.
const LAYOUT_SIZES: Array[int] = [11, 12]

@export var display_name: String = ""
## The 12 starting segment types as "TYPE:count,TYPE:count" text (the export's own form).
@export var layout: String = ""
## The same layout parsed: segment type -> count (sums to 11 or 12, see LAYOUT_SIZES).
@export var layout_counts: Dictionary = {}
## Id of the plan this wheel runs ("" = none: a counter wheel or the boss, which has phases).
@export var plan_id: String = ""
## The plan step ids in order (the plan cycles).
@export var plan_steps: PackedStringArray = PackedStringArray()
## Wall target rule (WSMAP w): "" none | key | ring | arc | ptr. `wall_param` is wp (0 = none).
@export var wall_rule: String = ""
@export var wall_param: int = 0
## Seal target rule (WSMAP s): "" none | hit | key | ptr | weak. `seal_param` is sp (0 = none).
@export var seal_rule: String = ""
@export var seal_param: int = 0
## WSMAP `fixed` flag (1 = the rule's target is fixed for the fight; 0 = none).
@export var rule_fixed: int = 0
@export var beaten_by_builds: PackedStringArray = PackedStringArray()
@export var is_counter_wheel: bool = false
@export var is_new_kind: bool = false
## "" | "crush" | "wave": which damaging plan step the wheel uses (crush / the SURGE step).
@export var crush_type: String = ""
## Integrity added to every corp segment of this wheel at fight start (page `ARCHS[arch].hp||0`, a signed
## offset, not an override). The export gives -1 on 14 wheels, 1 on one, and omits it on the rest: omitted is 0
## (S3 fix: the S1 default -1 made the omitted wheels read -1).
@export var hp: int = 0
@export var counters: String = ""
@export var how: String = ""
## Array of Dictionary {build, answers (Array of card ids), weak (text)}: the counter wheel's answer per build.
@export var how_to_beat: Array = []
## Wheel status ids the wheel starts with (wst).
@export var wst: PackedStringArray = PackedStringArray()
@export_multiline var rule: String = ""
## Counter-wheel spec (cnt): {k, type, x}; empty = none. x is null in the export when unused.
@export var cnt: Dictionary = {}
@export var retake: String = ""
@export var reboot_type: String = ""
@export var sig_plan: bool = false
## The wheel spins back each END TURN (a second spin and pointer pass; page spin2Now's wheel). Slice S4.
@export var spins_back: bool = false
## The wheel's SPAWNERs brood at END TURN (page broodNow's wheel). Slice S4.
@export var brood: bool = false


func kind_name() -> String:
	return "wheel"


func validate() -> PackedStringArray:
	var errors := super.validate()
	var total: int = 0
	for t in layout_counts.keys():
		total += int(layout_counts[t])
	if not LAYOUT_SIZES.has(total):
		errors.append("Wheel %s: layout holds %d segments, expected one of %s." % [id, total, str(LAYOUT_SIZES)])
	if not CRUSH_TYPES.has(crush_type):
		errors.append("Wheel %s: unknown crush type '%s'." % [id, crush_type])
	if not WALL_RULES.has(wall_rule):
		errors.append("Wheel %s: unknown wall rule '%s'." % [id, wall_rule])
	if not SEAL_RULES.has(seal_rule):
		errors.append("Wheel %s: unknown seal rule '%s'." % [id, seal_rule])
	if (plan_id == "") != plan_steps.is_empty():
		errors.append("Wheel %s: plan_id and plan_steps disagree." % id)
	return errors
