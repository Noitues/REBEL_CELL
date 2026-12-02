class_name BTalentData
extends BTaggedData
## A talent (talents.json): an operative level-up pick. Its numbers are in the text and in prototype
## functions until S1b; `class_id` "" = open to every class.
## PTT2a (designer 2026-11-29, the talent sticker wheel): `tier` and `tag`. The generated talents (content/b/talent) keep both empty;
## their wheel tier and tag come from BTalentWheelConfigData.pool. The game-owned wheel talents (content/talent_wheel) carry them.

## Wheel tiers: SIGNATURE = the core (the first pick, it defines the build), MAJOR = the big sticker of a sheet, MINOR = an enhancer.
const TIER_SIGNATURE := "SIGNATURE"
const TIER_MAJOR := "MAJOR"
const TIER_MINOR := "MINOR"
const TIERS: Array[String] = [TIER_SIGNATURE, TIER_MAJOR, TIER_MINOR]

@export var display_name: String = ""
@export_multiline var text: String = ""
@export var class_id: String = ""
## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}
## PTT2a: the wheel tier (TIERS), "" = not set here (a generated talent: the wheel config's pool says).
@export var tier: String = ""
## PTT2a: the enhancer tag (a MINOR boosts the talents it touches that share it), "" = not set here.
@export var tag: String = ""
## SY12 (prototype V57): a gap1129 talent, offered only while the campaign lever gap1129 is 1.
@export var new_1129: bool = false


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## The template class gate: one class, else NEUTRAL (export key `class`).
@export var tag_class: String = ""
## The template tier: SIGNATURE, MAJOR, MINOR or SEAM (the old `tier` stays what the port reads).
@export var grower_tier: String = ""
## SY21 (prototype C2): the pre-C2 text (shown at talentBoth 0; `text` names both faces), the faces ({face NETRUN / RAID / BENCH, effect,
## open_tag + stacks, kept, lever ...}) and the `grows` numbers (what / value / base / pct of the netrun and raid face). Empty = none.
@export var text_old: String = ""
@export var faces: Array[Dictionary] = []
@export var grows: Dictionary = {}
## SY28 (G1, lever wheel2 1): the talent is retired from the wheel2 wheel (CROSS: the CROSS-TRAINED flavors replace it; W_CHAIN: no
## chain seam any more). Read only by the wheel2 rules; at wheel2 0 nothing changes.
@export var retired_wheel2: bool = false


func kind_name() -> String:
	return "talent"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or text == "":
		errors.append("Talent %s: name or text missing." % id)
	if tier != "" and not TIERS.has(tier):
		errors.append("Talent %s: tier '%s' is not one of %s." % [id, tier, ", ".join(TIERS)])
	errors.append_array(BOpData.check_row("Talent %s" % id, ops, ["base"]))
	return errors
