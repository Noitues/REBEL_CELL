class_name RaidBStroll
extends RefCounted
## A walk from one corner to the goal with nothing in the way, worked out ahead.

## The corners in order; how far along them somebody is after each step.
var corners: PackedInt32Array = []
var at: PackedInt32Array = []
## Steps in all; steps until each round's line is crossed.
var time: int = 0
var cross: PackedInt32Array = []
## A roadblock lies on it.
var smashes: bool = false
## A scout: steps after which it stops at a trap to cut it, and how long each time.
var stops: PackedInt32Array = []
var stop_length: int = 0


## Steps lost to cutting until step `t` of the walk.
func late(t: int) -> int:
	var v := 0
	for q in stops:
		if q < t:
			v += stop_length
	return v


## The same walk with stops for cutting.
func stopping(when: PackedInt32Array, length: int) -> RaidBStroll:
	var w := RaidBStroll.new()
	w.corners = corners
	w.at = at
	w.stops = when
	w.stop_length = length
	w.time = time + w.late(time)
	for t in cross:
		w.cross.append(t + w.late(t))
	return w
