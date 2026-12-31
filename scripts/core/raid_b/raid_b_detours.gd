class_name RaidBDetours
extends RefCounted
## What a RaidBPlanner has worked out while the same corners and streets stay shut. They only count down, so a step later
## the answers are the same ones, asked a step further on. Kept by the RaidBField they are for.

## Steps until each corner and street opens, and blocks of walking until all are open, from the moment this was made.
var corners: Dictionary[int, int]
var streets: Dictionary[int, int]
var until: int = 0
## Blocks left by corner and by blocks from that moment, plus 1; 0: not asked yet.
var known: PackedInt32Array = []

var _made: int = 0


func _init(s: RaidBState, pace: int, size: int) -> void:
	corners = s.shut_corners
	streets = s.shut_streets
	_made = s.time
	for n in corners:
		until = maxi(until, corners[n])
	for e in streets:
		until = maxi(until, streets[e])
	until *= pace
	if until:
		known.resize(size * (until + 1))


## Steps since it was made, when in raid `s` the same is still shut for as long as was said then; else -1.
func age(s: RaidBState) -> int:
	var by := s.time - _made
	return by if by >= 0 and _is_same(corners, s.shut_corners, by) and _is_same(streets, s.shut_streets, by) else -1


static func _is_same(was: Dictionary[int, int], now: Dictionary[int, int], by: int) -> bool:
	var left := 0
	for k in was:
		if was[k] > by:
			if now.get(k, 0) != was[k] - by:
				return false
			left += 1
	return left == now.size()
