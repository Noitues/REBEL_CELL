class_name BUnitData
extends BContentData
## A raid unit (units.json `units`). `hp_lever` names the raid lever that holds its health, `hp_value` is that
## lever's value in the export (the importer checks they agree). spd = cells per tick, br = barricade smash
## taken to break, smash = barricade damage it deals; armor = hits of that damage or less do nothing.

@export var display_name: String = ""
@export var color: String = ""
@export var hp_lever: String = ""
@export var hp_value: int = 0
@export var spd: int = 1
@export var br: int = 0
@export var smash: int = 0
@export var armor: int = 0
@export var air: bool = false
@export var flank: bool = false
@export var wreck: bool = false
## Ranged attack kind ("" = melee / none): "emp", "flank", ...
@export var rng: String = ""
@export_multiline var text: String = ""
@export_multiline var tell: String = ""

## Operations by slot ({slot: [{"op": id, ...params}]}), see BOpData / BOpVocabularyData.
@export var ops: Dictionary = {}


func kind_name() -> String:
	return "unit"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or text == "" or hp_lever == "":
		errors.append("Unit %s: name, text or hp lever missing." % id)
	if hp_value <= 0 or spd <= 0:
		errors.append("Unit %s: hp and speed must be positive." % id)
	if armor < 0 or smash < 0 or br < 0:
		errors.append("Unit %s: negative column." % id)
	errors.append_array(BOpData.check_row("Unit %s" % id, ops, ["base"]))
	return errors
