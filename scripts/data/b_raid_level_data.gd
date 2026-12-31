class_name BRaidLevelData
extends BContentData
## A raid length / strength tier (raid_levels.json `fights`: easy, normal, hard). `hp` is the corp's base
## health figure, `waves` one wave string per round (unit id letters, BUnitData.proto_id).

@export var display_name: String = ""
@export var hp: int = 0
@export var waves: PackedStringArray = PackedStringArray()


func kind_name() -> String:
	return "raid_level"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if display_name == "" or hp <= 0 or waves.is_empty():
		errors.append("Raid level %s: name, hp or waves missing." % id)
	return errors
