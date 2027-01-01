class_name BDeviceData
extends BTaggedData
## A raid device (devices.json `devices`). `cost_lever` and `hp_lever` are the NAMES of raid levers
## (BRaidConfigData.PROTO_IDS values), not numbers. Behavior is its `ops` (the raid operations slice).

@export var display_name: String = ""
@export var abbr: String = ""
## Display color, "#rrggbb".
@export var color: String = ""
@export var cost_lever: String = ""
@export var hp_lever: String = ""
@export var job: String = ""
@export var rar: int = 1
@export_multiline var text: String = ""
@export var roles: PackedStringArray = PackedStringArray()
@export var signature_for_classes: PackedStringArray = PackedStringArray()

## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


## SY18 (prototype TS-A tag schema, data only): the template tag fields.
## The template rarity: STARTER, COMMON, UNCOMMON, RARE, EPIC or UNIQUE ("" = none).
@export var rarity5: String = ""
## The template class gate: one class, else NEUTRAL (export key `class`).
@export var tag_class: String = ""
## DIRECT, PLACED or AURA.
@export var delivery: String = ""
## Template damage type ("" = the row deals no damage).
@export var damage_type: String = ""
## Enemy words this is strong against.
@export var strong_vs: PackedStringArray = PackedStringArray()
## States this applies (template state words).
@export var applies: PackedStringArray = PackedStringArray()


func kind_name() -> String:
	return "device"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or abbr == "" or job == "":
		errors.append("Device %s: name, abbreviation or job missing." % id)
	if cost_lever == "" or hp_lever == "":
		errors.append("Device %s: cost or hp lever missing." % id)
	if not color.begins_with("#"):
		errors.append("Device %s: color '%s' is not #rrggbb." % [id, color])
	if text == "":
		errors.append("Device %s: no text." % id)
	if rar < 1 or rar > 3:
		errors.append("Device %s: rarity tier out of range." % id)
	errors.append_array(BOpData.check_row("Device %s" % id, ops, ["base"]))
	return errors
