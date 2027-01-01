class_name RaidBoardBackflip
extends RefCounted
## How a TRUCK is thrown off the roadblock it rams (BACKFIRE): docs/storyboards/raid/backfire.md. The blast under it lifts its nose over its tail, half
## a turn, it lands behind on its roof and rolls on to its side, so that the roof with its square is seen. Pure: the same second gives the same place. In the unit's own heights, as its model is built (it faces +z,
## the street is at 0); seconds count from the blast.

## The middle of its weight, and how high that is when it lies on its roof.
const MIDDLE := Vector3(0.0, 0.38, 0.0)
const LIES_HIGH := 0.46
const LONG := 1.9
## In the first so much of its flight it only turns up, on its tail.
const RISES := 0.12
## It rolls so far (radians) in so many seconds after it is down, and its middle is so high then.
const ROLLS := 1.95
const ROLLS_FOR := 0.42
## So much of that (radians) it has already as it flies: its roof with the sign looks at us.
const LEANS := 0.42
const ON_SIDE := 0.44
## It strikes the road, is up again so high, and scrapes on so far (heights) while it rolls.
const BOUNCE := 0.42
const SCRAPES := 0.5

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
	return far * LONG + SCRAPES


## When it lies still.
func rests() -> float:
	return lands() + ROLLS_FOR


## Where the whole of it is; `side` = to which side of it (1 or -1, its own x) the roof looks in the end.
func place(t: float, side: float = 1.0) -> Transform3D:
	var s := clampf((t - still) / takes, 0.0, 1.0)
	if s <= 0.0:
		return Transform3D.IDENTITY
	var away := clampf((s - RISES) / (1.0 - RISES), 0.0, 1.0)
	var at := MIDDLE.lerp(Vector3(0.0, LIES_HIGH, -far * LONG), away) + Vector3.UP * high * 4.0 * s * (1.0 - s)
	var way := Basis(Vector3.RIGHT, -PI * (1.0 - pow(1.0 - s, 1.5)))
	var rolled := clampf((t - lands()) / ROLLS_FOR, 0.0, 1.0)
	at.y += (ON_SIDE - LIES_HIGH) * rolled + BOUNCE * sin(PI * rolled) * (1.0 - 0.4 * rolled)
	at.z -= SCRAPES * (1.0 - pow(1.0 - rolled, 2.0))
	way = Basis(Vector3.BACK, side * lerpf(LEANS * smoothstep(0.0, 0.5, s), ROLLS, rolled * (2.0 - rolled))) * way
	return Transform3D(way, at - way * MIDDLE)
