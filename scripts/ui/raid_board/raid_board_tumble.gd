class_name RaidBoardTumble
extends RefCounted
## How a BIKE is stopped by foam (WIPEOUT): it ploughs a way into the foam on its locked wheels, tilting over, until its front wheel is sunk to the axle
## and stuck; its tail comes up, and it falls on its side there, the wheel still in the foam. Pure: the same second gives the same place. All in the unit's
## own heights, as its model is built (it faces +z, the street is at 0); seconds count from the moment it meets the foam.

## The front axle, the middle of its weight.
const AXLE := Vector3(0.0, 0.245, 0.46)
const MIDDLE := Vector3(0.0, 0.38, 0.0)
## Its front lifts so far (radians) as it jumps forward, about its back wheel.
const LIFTS := 0.4
const BACK_WHEEL := -0.44
## So far (radians) it tilts as it ploughs, and lies in the end; so far its front has turned aside then.
const TILTS := 0.5
const LIES := 1.22
const TURNS := Vector2(0.18, 0.42)
## So far its nose is still down as it lies: the wheel is in the foam. Its axle lies so much higher then, on its own hub.
const NOSE := 0.12
const HUB := 0.1

var digs := 0.0  # seconds it ploughs
var deep := 0.0  # so far into the foam
var tips := 0.0  # radians its tail comes up when it is stuck
var takes := 0.0  # in so many seconds
var falls := 0.0  # and then it falls on its side in so many


func _init(look: RaidBoardLookData) -> void:
	digs = look.number(&"WIPE_DIGS")
	deep = look.number(&"WIPE_DEEP")
	tips = look.number(&"WIPE_TIPS")
	takes = look.number(&"WIPE_TIPS_TAKES")
	falls = look.number(&"WIPE_TOPPLES")


## How it stands as it jumps forward, `s` (0 to 1) of the way to the foam: its front wheel lifts and is down again.
static func bolt(s: float) -> Transform3D:
	var back := Vector3(0.0, 0.0, BACK_WHEEL)
	var lifts := Basis(Vector3.RIGHT, -LIFTS * sin(PI * clampf(s, 0.0, 1.0)))
	return Transform3D(Basis.IDENTITY, back) * Transform3D(lifts, -(lifts * back))


## How far (own heights) it has ploughed `t` seconds after it met the foam: it is stopped short, not braked.
func ploughed(t: float) -> float:
	var s := clampf(t / digs, 0.0, 1.0)
	return deep * (1.0 - pow(1.0 - s, 1.5))


## When its wheel is stuck, when its tail is up, and when it lies.
func sticks() -> float:
	return digs


func up() -> float:
	return digs + takes


func rests() -> float:
	return up() + falls


## How the whole of it stands `t` seconds after it met the foam, over the point it has ploughed to; its wheels are turned to `side` (1: its right, -1:
## its left) when it lies.
func place(t: float, side: float) -> Transform3D:
	if t <= 0.0:
		return Transform3D.IDENTITY
	var stuck := smoothstep(0.0, 1.0, clampf(t / digs, 0.0, 1.0))
	var tail := 1.0 - pow(1.0 - clampf((t - digs) / takes, 0.0, 1.0), 2.0)
	var down := pow(clampf((t - up()) / falls, 0.0, 1.0), 2.0)
	var roll := lerpf(TILTS * stuck, LIES, down) * side
	var turn := lerpf(TURNS.x * stuck, TURNS.y, down) * side
	var nose := lerpf(tips * tail, NOSE, down)
	var foot := Vector3(0.0, 0.0, AXLE.z)
	var tilts := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, roll)
	return Transform3D(tilts, foot + Vector3.UP * HUB * absf(sin(roll)) - tilts * foot) * Transform3D(Basis(Vector3.RIGHT, nose), AXLE - Basis(Vector3.RIGHT, nose) * AXLE)
