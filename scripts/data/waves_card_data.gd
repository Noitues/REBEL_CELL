class_name WavesCardData
extends Resource
## One Shifting Waves card (GDD 2.7). The core resolves it by its `effect` (WavesResolver.apply); RAM is its only cost.

## What a card does (GDD 2.7): turn the tower, Strike a unit, Shove a unit one sector, Pull a unit one ring in (or the
## Adjuster into range), Twist a ring's next step, Scorch a sector, Trigger a unit, Brace a slice. BUG (GDD 6, the
## INFECTED card) is never played: drawn, it takes its draw slot with no replacement, drains `amount` RAM that turn
## and exhausts.
enum Effect { TURN, STRIKE, SHOVE, PULL, TWIST, SCORCH, TRIGGER, BRACE, BUG }

## The short GDD name used in WavesState (not a ContentRegistry id: v1 content already owns pull, turret and twist).
@export var kind: StringName
@export var ram: int = 1
## The card's own number: the tower turn for Nudge / Spin2 / Spin3 (played as +amount or -amount; a half turn has one
## direction), the RAM a Bug drains, 0 for cards whose numbers live in WavesConfigData.
@export var amount: int = 0
@export var effect: Effect = Effect.TURN


## Problems with this card (empty = valid).
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if kind == &"":
		errors.append("waves_card: no_id")
	if ram < 0 or amount < 0:
		errors.append("waves_card %s: negative" % kind)
	if effect == Effect.TURN and amount <= 0:
		errors.append("waves_card %s: turn_without_amount" % kind)
	if effect == Effect.BUG and (amount < 1 or ram != 0):
		errors.append("waves_card %s: bug_shape" % kind)
	return errors
