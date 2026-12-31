class_name BEnemyData
extends BContentData
## SY18 (prototype TS-A, enemies.json): one raid unit re-described in template words: a body, the non-default value of each
## behavior pair, and flat defense numbers. `proto_id` = the unit id of units.json (BUnitData, whose rows are untouched).
## A pair the row does not name takes its default (the first value of tags.json axes.enemy_behavior[pair]); the importer writes
## the default explicitly. Data only: no rule reads it yet.

@export var display_name: String = ""
## INFANTRY, VEHICLE, ROBOT or BOSS.
@export var body: String = ""
@export var speed: String = "NORMAL"
@export var layer: String = "GROUND"
@export var reach: String = "MELEE"
@export var approach: String = "DIRECT"
@export var entry: String = "FRONT"
@export var focus: String = "OBJECTIVE"
@export var group: String = "SOLO"
@export var armor: int = 0
## 0 until gap C5.
@export var shield: int = 0
@export var hp: int = 0


func kind_name() -> String:
	return "enemy"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if body == "":
		errors.append("Enemy %s: no body." % id)
	if hp <= 0:
		errors.append("Enemy %s: hp must be positive." % id)
	if armor < 0 or shield < 0:
		errors.append("Enemy %s: negative armor or shield." % id)
	return errors
