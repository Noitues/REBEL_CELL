class_name BDeviceData
extends BContentData
## A raid device (devices.json `devices`). `cost_lever` and `hp_lever` are the NAMES of raid levers
## (BRaidConfigData.PROTO_IDS values), not numbers. Behavior is hand-written in the prototype (opaque until
## the raid operations slice). `text` / `text_fn` as in BModData.

@export var display_name: String = ""
@export var abbr: String = ""
## Display color, "#rrggbb".
@export var color: String = ""
@export var cost_lever: String = ""
@export var hp_lever: String = ""
@export var job: String = ""
@export var rar: int = 1
@export_multiline var text: String = ""
@export var text_fn: String = ""
@export var roles: PackedStringArray = PackedStringArray()
@export var signature_for_classes: PackedStringArray = PackedStringArray()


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
	if text == "" and text_fn == "":
		errors.append("Device %s: no text." % id)
	if rar < 1 or rar > 3:
		errors.append("Device %s: rarity tier out of range." % id)
	return errors
