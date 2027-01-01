class_name FwEnemyData
extends FwContentData
## GENERATED (tools/import_fw). A corp enemy: layout, wedge health, walls, signature status, power, spin list and buff script.
## `opening` / `loop`: rows of [slot, card]; slot NEEDLE_SLOT = every corp wedge under a needle that turn (the export's "N").

const NEEDLE_SLOT: int = -1

@export var display_name: String = ""
@export var tier: String = ""
@export var wedge_hp: int = 0
@export var walls: PackedInt32Array = PackedInt32Array()
@export var signature_status: String = ""
@export var power: String = ""
@export var power_text: String = ""
## 12 slots clockwise: owner "P" / "C" and the wedge type name.
@export var layout_owner: PackedStringArray = PackedStringArray()
@export var layout_type: PackedStringArray = PackedStringArray()
@export var spins: PackedInt32Array = PackedInt32Array()
@export var opening: Array = []
@export var loop: Array = []
@export var enrage_from: int = 0
## v25: the guided first fight's wheel (the engine forces the first moves, see FwGuide); never a street fight.
@export var guide: bool = false
## v26: the HQ boss id this enemy plays by (a key of FwBossData.bosses), "" = an ordinary enemy.
@export var boss: String = ""


func kind_name() -> String:
	return "enemy"


func validate() -> PackedStringArray:
	var errors: PackedStringArray = super.validate()
	if layout_owner.size() != layout_type.size() or layout_owner.is_empty():
		errors.append("enemy '%s': layout owner / type sizes differ or are empty." % id)
	if spins.is_empty():
		errors.append("enemy '%s': no spins." % id)
	if loop.is_empty():
		errors.append("enemy '%s': empty loop." % id)
	for s in walls:
		if s < 0 or s >= layout_owner.size():
			errors.append("enemy '%s': wall slot %d outside the layout." % [id, s])
	return errors
