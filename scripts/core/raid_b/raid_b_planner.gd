class_name RaidBPlanner
extends RefCounted
## The quickest way of one kind of unit when corners and streets are shut for a while: they go round only if that is
## quicker than waiting. Made for one moment of a raid and good for that alone.

const FAR := RaidBWays.FAR
const WAIT := -1

var _map: RaidBMap
var _field: RaidBField
var _corners: Dictionary[int, int]
var _streets: Dictionary[int, int]
var _bike: bool
## Blocks of walking until everything is open again, and those already walked, from when `_kept` was made.
var _until: int = 0
var _from: int = 0
var _kept: RaidBDetours


func _init(s: RaidBState, key: int) -> void:
	_map = s.map
	_field = s.map.field(s, key)
	_bike = key % 3 == 2
	if s.shut_corners.is_empty() and s.shut_streets.is_empty():
		return
	var pace := 2 if _bike else 1
	_kept = _field.detours(s, pace)
	_from = _kept.age(s) * pace
	_corners = _kept.corners
	_streets = _kept.streets
	_until = _kept.until


## Where to go on from corner `n`, `blocks` of walking from now: an entry of `map.by` and `map.to`, or WAIT. Of equally quick ways: the usual one, then waiting, then round.
func next(n: int, blocks: int = 0) -> int:
	var t := _from + blocks
	if t >= _until:
		return _field.next(n)
	if n == _field.goal:
		return WAIT
	var best := _look(n, t)
	var usual := _field.next(n)
	if usual >= 0 and _is_best(usual, t, best):
		return usual
	if _look(n, t + 1) + 1 == best:
		return WAIT
	for i in range(_map.first[n], _map.first[n + 1]):
		if _field.enters(n, i) and _is_best(i, t, best):
			return i
	return WAIT


func _is_best(i: int, t: int, best: int) -> bool:
	if not _open(i, t):
		return false
	var q := _field.cost[_map.by[i]]
	return q + _look(_map.to[i], t + q) == best


func _open(i: int, t: int) -> bool:
	var e := _map.by[i]
	if _field.cost[e] == 0:
		return false
	var k := t >> 1 if _bike else t
	return int(_streets.get(e, 0)) <= k and int(_corners.get(_map.to[i], 0)) <= k


## Blocks left from corner `n`, `t` blocks from now, waits counted.
func _look(n: int, t: int) -> int:
	var d := _field.d
	if t >= _until or n == _field.goal:
		return d[n]
	var k := n * _until + t
	if _kept.known[k]:
		return _kept.known[k] - 1
	var v := FAR + _until
	var usual := _field.next(n)
	if usual >= 0 and _open(usual, t):
		var q := _field.cost[_map.by[usual]]
		v = q + _look(_map.to[usual], t + q)
	# nobody is quicker than with nothing shut: a way that cannot beat the best so far is not looked at
	if v > d[n]:
		for i in range(_map.first[n], _map.first[n + 1]):
			var q := _field.cost[_map.by[i]]
			if i != usual and q + d[_map.to[i]] < v and _field.enters(n, i) and _open(i, t):
				v = mini(v, q + _look(_map.to[i], t + q))
		if d[n] + 1 < v:
			v = mini(v, _look(n, t + 1) + 1)
	_kept.known[k] = v + 1
	return v
