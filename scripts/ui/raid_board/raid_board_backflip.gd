class_name RaidBoardBackflip
extends RefCounted
## How a TRUCK is thrown off the roadblock it rams (BACKFIRE): docs/storyboards/raid/backfire.md. The blast under it lifts its nose over its tail, half
## a turn, and it lands behind on its roof. Pure: the same second gives the same place. In the unit's own heights, as its model is built (it faces +z,
## the street is at 0); seconds count from the blast.

## The middle of its weight, and how high that is when it lies on its roof.
const MIDDLE := Vector3(0.0, 0.38, 0.0)
const LIES_HIGH := 0.46
const LONG := 1.9
## In the first so much of its flight it only turns up, on its tail.
const RISES := 0.12

var still := 0.0  # seconds it hangs there in the light of the blast
var takes := 0.0  # seconds of the flight
var high := 0.0  # so high above a straight line its middle flies
var far := 0.0  # truck lengths back


func _init(look: RaidBoardLookData) -> void:
	still = look.number(&"FLIP_STILL")
	takes = look.number(&"FLIP_TAKES")
	high = look.number(&"FLIP_HIGH")
	far = look.number(&"FLIP_FAR")


## Seconds from the blast until it is down.
func lands() -> float:
	return still + takes


## How far behind its place it lies in the end.
func reach() -> float:
	return far * LONG


func place(t: float) -> Transform3D:
	var s := clampf((t - still) / takes, 0.0, 1.0)
	if s <= 0.0:
		return Transform3D.IDENTITY
	var away := clampf((s - RISES) / (1.0 - RISES), 0.0, 1.0)
	var at := MIDDLE.lerp(Vector3(0.0, LIES_HIGH, -reach()), away) + Vector3.UP * high * 4.0 * s * (1.0 - s)
	var way := Basis(Vector3.RIGHT, -PI * (1.0 - pow(1.0 - s, 1.5)))
	return Transform3D(way, at - way * MIDDLE)
