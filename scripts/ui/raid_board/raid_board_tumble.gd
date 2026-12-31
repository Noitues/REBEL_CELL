class_name RaidBoardTumble
extends RefCounted
## How a BIKE goes over its front wheel (WIPEOUT): docs/storyboards/raid/wipeout.md. Foam has the wheel, the bike turns about its axle, flies off it
## in one somersault, comes down on its side and slides. Pure: the same second gives the same place. All in the unit's own heights, as its model is
## built (it faces +z, the street is at 0); seconds count from the moment the foam has the wheel.

## The front axle, the middle of its weight, and the two red rings (front, back).
const AXLE := Vector3(0.0, 0.245, 0.46)
const MIDDLE := Vector3(0.0, 0.38, 0.0)
const RINGS: Array[Vector3] = [Vector3(0.0, 0.245, 0.46), Vector3(0.0, 0.245, -0.44)]
## Length of a bike; how far over it lies in the end (radians): its two wheels to the camera.
const LONG := 1.4
const LIES := 1.3
## It has turned so far (radians) as the foam grips, and when it leaves the wheel; the rest of the turn is in the air.
const GRIPPED := 0.3
const LEAVES := PI * 0.5
## It leaves the wheel after so much of the somersault's time, and rolls over on its side in the last so much of the flight.
const LEAVES_AT := 0.3
const ROLLS := 0.45
## It hangs after so much of the flight, and moves on meanwhile at so much of its speed.
const HANGS_AT := 0.42
const CREEPS := 0.12
## Its front lifts so far (radians) as it jumps forward.
const LIFTS := 0.4

var grip := 0.0  # seconds the foam has the wheel before it goes over
var over := 0.0  # seconds of the somersault
var high := 0.0  # so high above a straight line its middle flies
var far := 0.0  # bike lengths from the wheel to where it comes down
var slide := 0.0  # and so far it slides on
var slides := 0.0  # for so many seconds
var lies := 0.0  # so high its middle lies in the end: on the foam, not under it
var hangs := 0.0  # and so many seconds longer it is seen over the road, upside down


func _init(look: RaidBoardLookData) -> void:
	grip = look.number(&"WIPE_GRIP")
	over = look.number(&"WIPE_OVER")
	high = look.number(&"WIPE_HIGH")
	far = look.number(&"WIPE_FAR")
	slide = look.number(&"WIPE_SLIDE")
	slides = look.number(&"WIPE_SLIDES")
	lies = look.number(&"WIPE_LIES_HIGH")
	hangs = look.number(&"WIPE_HANGS")


## How it stands as it jumps forward, `s` (0 to 1) of the way to the foam: its front wheel lifts and is down again.
static func bolt(s: float) -> Transform3D:
	var back := Vector3(0.0, 0.0, RINGS[1].z)
	return Transform3D(Basis.IDENTITY, back) * Transform3D(Basis(Vector3.RIGHT, -LIFTS * sin(PI * clampf(s, 0.0, 1.0))), -(Basis(Vector3.RIGHT, -LIFTS * sin(PI * clampf(s, 0.0, 1.0))) * back))


## How far (in its heights) it lies from where the foam had it, in the end.
func reach() -> float:
	return AXLE.z + far * LONG + slide


## When it hits the street.
func lands() -> float:
	return grip + over + hangs


## Second `t` without the time it hangs over the road, where it all but stands still.
func _flown(t: float) -> float:
	var top := grip + over * lerpf(LEAVES_AT, 1.0, HANGS_AT)
	var held := clampf(t - top, 0.0, hangs)
	return t - held * (1.0 - CREEPS) - (hangs * CREEPS * clampf((t - top - hangs) / maxf(0.001, grip + over - top), 0.0, 1.0) if t > top + hangs else 0.0)


## Where the whole of it is `t` seconds after the foam has its wheel.
func place(t: float) -> Transform3D:
	if t <= 0.0:
		return Transform3D.IDENTITY
	var leaves := grip + over * LEAVES_AT
	if t < leaves:  # about the axle: it is caught there
		var turned := GRIPPED * smoothstep(0.0, 1.0, t / grip) if t < grip else lerpf(GRIPPED, LEAVES, pow((t - grip) / (leaves - grip), 1.4))
		return Transform3D(Basis.IDENTITY, AXLE) * Transform3D(Basis(Vector3.RIGHT, turned), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -AXLE)
	var from := AXLE + Basis(Vector3.RIGHT, LEAVES) * (MIDDLE - AXLE)
	var to := Vector3(0.0, lies, AXLE.z + far * LONG)
	var s := clampf((_flown(t) - leaves) / (grip + over - leaves), 0.0, 1.0)
	var at := from.lerp(to, s) + Vector3.UP * high * 4.0 * s * (1.0 - s)
	at.z += slide * (1.0 - pow(1.0 - clampf((t - lands()) / slides, 0.0, 1.0), 2.0))
	var way := Basis(Vector3.BACK, LIES * smoothstep(1.0 - ROLLS, 1.0, s)) * Basis(Vector3.RIGHT, lerpf(LEAVES, TAU, s))
	return Transform3D(way, at - way * MIDDLE)


## Where ring `i` (0 the front one) has been in the last `takes` seconds before `t`, the newest first; never from before it went over.
func trail(i: int, t: float, takes: float, points: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var last := minf(t, lands())
	for k in points:
		var then := t - takes * k / float(points - 1)
		if then > last:
			continue
		if then < grip:
			break
		out.append(place(then) * RINGS[i])
	return out
