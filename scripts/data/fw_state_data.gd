class_name FwStateData
extends FwContentData
## GENERATED (tools/import_fw). A named wedge state (names only: nothing resolves from them). `order` = position in the export.

@export var order: int = 0
@export var when: String = ""
@export var means: String = ""


func kind_name() -> String:
	return "state"
