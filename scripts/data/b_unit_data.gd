class_name BUnitData
extends BTaggedData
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
## SY27 (FX2, rule 8): the FAST tag (the Bike). With tagReads2 1, SKEET and Flak Rounds hit a unit that flies or is fast.
@export var fast: bool = false
@export var wreck: bool = false
## Ranged attack kind ("" = melee / none): "emp", "flank", ...
@export var rng: String = ""
## SY23 (prototype C5, page UNITS): `shield` = the raid lever naming the shield pool ("" = none), `shield_lever` / `shield_value` the
## same lever and its value in the export (the importer checks they agree); `stealth`, `slow_n`, `swarm` = 1 on the behavior units
## (rules r_unit_stealth / r_unit_slow / r_unit_swarm, read only behind the raid levers rShield / rBehavior).
@export var shield: String = ""
@export var shield_lever: String = ""
@export var shield_value: int = 0
@export var stealth: int = 0
@export var slow_n: int = 0
@export var swarm: int = 0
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
