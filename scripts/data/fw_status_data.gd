class_name FwStatusData
extends FwContentData
## GENERATED (tools/import_fw). One status a wedge can hold (a count, capped at FwConfigData.st_max).

@export var reading: int = 0
@export var family: String = ""
@export var leaves: String = ""
@export var hook: String = ""
@export var sides: String = "BOTH"


func kind_name() -> String:
	return "status"


func validate() -> PackedStringArray:
	var errors: PackedStringArray = super.validate()
	if sides != "BOTH" and sides != "CORP":
		errors.append("status '%s': sides '%s' unknown." % [id, sides])
	return errors
