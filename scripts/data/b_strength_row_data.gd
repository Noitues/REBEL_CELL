class_name BStrengthRowData
extends BContentData
## One strength row (strength_table.json `rows`, the prototype's TK.TIER): the corp side of a fight by
## tier only, never by the player's build. Rows "1".."6", "elite", "boss". Column meanings are in
## BTakeoverRulesData.strength_columns. A column the export leaves out is written 0 / false / empty.

## Corp integrity added to every segment.
@export var hp: int = 0
@export var wall: int = 0
@export var seal: int = 0
## Retakes per turn.
@export var counter: int = 0
@export var flip: int = 0
@export var seq: int = 0
@export var shield: int = 0
@export var plan: int = 0
## Protocol VOLLEY / TRACE damage added.
@export var pro: int = 0
## Direct trace health (0 on every row in v36).
@export var hit: int = 0
## Escalation starts this many turns earlier.
@export var esc: int = 0
@export var crush: int = 0
@export var wave_b: int = 0
@export var wave_s: int = 0
@export var wave_l: int = 0
## Wheel buff status ids at fight start.
@export var buff: PackedStringArray = PackedStringArray()
## Elite rooms: protocol 4 on.
@export var p4: bool = false


func kind_name() -> String:
	return "strength_row"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if hp <= 0:
		errors.append("Strength row %s: hp must be positive." % id)
	if counter < 0 or wall < 0 or seal < 0:
		errors.append("Strength row %s: negative column." % id)
	return errors
