class_name RaidBField
extends RefCounted
## How one kind of unit gets to one goal, as roadblocks and containers stand; what is shut only for a while is the
## planner's (RaidBPlanner). Never changed, but for what is worked out once it is asked for.

const FAR := RaidBWays.FAR
const NOBODY := -1
const _UNKNOWN := -2

var map: RaidBMap = null
var goal: int = 0
## Steps to the goal from every corner; what every street costs, 0: closed to them.
var d: PackedInt32Array = []
var cost: PackedInt32Array = []
## Undisturbed walks from a corner (RaidBAhead).
var strolls: Dictionary[int, RaidBStroll] = {}

var _next: PackedInt32Array = []
var _ways_of_one: bool = false


func _init(s: RaidBState, key: int) -> void:
	map = s.map
	goal = map.goal_corner(floori(key / 3.0) - 1)
	var truck := key % 3 == 1
	var bike := key % 3 == 2
	_price(s, truck, bike)
	var corners := map.city_corner.size()
	d.resize(corners)
	d.fill(FAR)
	_next.resize(corners)
	_next.fill(_UNKNOWN)
	for n in map.one:
		_ways_of_one = _ways_of_one or n >= 0
	d[goal] = 0
	var todo := PackedInt32Array([goal])
	var k := 0
	while k < todo.size():
		var a := todo[k]
		k += 1
		for i in range(map.first[a], map.first[a + 1]):
			var e := map.by[i]
			var o := map.to[i]
			var v := d[a] + cost[e]
			if cost[e] > 0 and v < d[o] and map.one[e] != o:
				d[o] = v
				todo.append(o)


## The usual way on from corner `n`: an entry of `map.by` and `map.to`, or -1 when there is none.
func next(n: int) -> int:
	var known := _next[n]
	if known != _UNKNOWN:
		return known
	var best := NOBODY
	var v := FAR
	if n != goal:
		for i in range(map.first[n], map.first[n + 1]):
			var q := cost[map.by[i]]
			if q > 0 and d[map.to[i]] + q < v and enters(n, i):
				v = d[map.to[i]] + q
				best = i
	_next[n] = best
	return best


## Whether entry `i` may be walked from corner `n`: a ONE WAY may forbid it.
func enters(n: int, i: int) -> bool:
	return not _ways_of_one or map.one[map.by[i]] != n


## Steps a truck needs for the roadblock on street `e`.
static func smash(s: RaidBState, e: int) -> int:
	if s.map.steel[e]:
		return s.rules.steel
	return s.rules.smash + s.rules.parked * int(s.sites.get("GARAGE", 0))


func _price(s: RaidBState, truck: bool, bike: bool) -> void:
	cost.resize(map.ends.size())
	for e in cost.size():
		var free := not map.closed[e] and not (truck and map.kinds[e] == RaidBoardCity.Kind.ALLEY)
		cost[e] = 1 + (s.rules.rubble * (2 if bike else 1) if map.slow[e] else 0) if free else 0
	for e in s.blocks:
		if cost[e]:
			cost[e] = cost[e] + smash(s, e) if truck else 0
	for e in s.shut:
		cost[e] = 0
