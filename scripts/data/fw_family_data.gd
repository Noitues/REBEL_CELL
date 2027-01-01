class_name FwFamilyData
extends FwContentData
## GENERATED (tools/import_fw). A family: its signature card and the cards it grows into.

@export var display_name: String = ""
@export var cls: String = ""
@export var signature: String = ""
@export var grow: PackedStringArray = PackedStringArray()
@export var idea: String = ""
@export var counter_enemy: String = ""


func kind_name() -> String:
	return "family"
