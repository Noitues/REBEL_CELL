class_name WavesCardData
extends Resource
## One Shifting Waves card (GDD 2.7). Its effect is resolved by id in the core (S1b); RAM is its only cost.

## The short GDD name used in WavesState (not a ContentRegistry id: v1 content already owns pull, turret and twist).
@export var kind: StringName
@export var ram: int = 1
## The card's own number: the tower turn for Nudge / Spin2 / Spin3 (played as +amount or -amount; a half turn has one
## direction), 0 for cards whose numbers live in WavesConfigData.
@export var amount: int = 0


## Problems with this card (empty = valid).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if kind == &"":
		errors.append("waves_card: no_id")
	if ram < 0 or amount < 0:
		errors.append("waves_card %s: negative" % kind)
	return errors
