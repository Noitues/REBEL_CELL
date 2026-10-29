class_name WavesSliceData
extends Resource
## One tower slice type (GDD 2.6). Read-only at runtime; the slice's live HP is WavesSliceState.

enum Role { GUN, SHIELD, REPAIR }

## The short GDD name used in WavesState (not a ContentRegistry id: v1 content already owns pull, turret and twist).
@export var kind: StringName
@export var role: Role = Role.GUN
## Slice HP (intact / cracked / broken at 2).
@export var hp: int = 2
## Gun shots per END TURN (GUN only).
@export var shots: int = 0
## How much of one landing hit it blocks (SHIELD 2, any other slice 1).
@export var block: int = 1
## Damage dealt back to a unit whose landing it blocked (THORN, a reward slice).
@export var thorn: int = 0


## Problems with this slice (empty = valid).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if kind == &"":
		errors.append("waves_slice: no_id")
	if hp < 1:
		errors.append("waves_slice %s: hp_lt_1" % kind)
	if role == Role.GUN and shots < 1:
		errors.append("waves_slice %s: gun_without_shots" % kind)
	if block < 0 or thorn < 0:
		errors.append("waves_slice %s: negative" % kind)
	return errors
