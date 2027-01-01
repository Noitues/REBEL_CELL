class_name RaidBMap
extends RefCounted
## The streets of one raid, with numbers of their own from 0: corners and streets in the order of the city's. Made once a
## raid; only distances and ways that were asked for are added.

const NONE := -1
const FAR := RaidBWays.FAR

## Per corner: its number in the city, whose it is (RaidBHold), where it lies in metres, the tunnel it lies in or -1.
var city_corner: PackedInt32Array = []
var zone: PackedInt32Array = []
var spots: PackedVector2Array = []
var tunnel_of: PackedInt32Array = []
## Per street: its number in the city, its ends, its kind (RaidBoardCity.Kind), whose it is; 1: nobody gets through.
var city_street: PackedInt32Array = []
var ends: Array[Vector2i] = []
var kinds: PackedInt32Array = []
var lane: PackedInt32Array = []
var closed: PackedByteArray = []
## 1: a lasting work closed it.
var dead: PackedByteArray = []
## What leads away from corner n: entries `first[n]` up to but not `first[n + 1]` of `by` (the street) and `to`, by the number of that corner. Closed streets are not among them.
var first: PackedInt32Array = []
var by: PackedInt32Array = []
var to: PackedInt32Array = []
## Corners of each tunnel; streets that are a bridge or an overpass.
var tunnels: Array[PackedInt32Array] = []
var spans: PackedInt32Array = []
## The lasting works: per street 1 for a STEEL GATE, 1 for RUBBLE, the corner a ONE WAY cannot be walked from or -1; corners of a GRIDLOCK; the streets of each gate.
var steel: PackedByteArray = []
var slow: PackedByteArray = []
var one: PackedInt32Array = []
var jam: PackedInt32Array = []
var leaves: Array[PackedInt32Array] = []
## Where they come in and where they want to go; where later groups come in; how far from the goal each round ends.
var entry: int = 0
var exit: int = 0
var joins: PackedInt32Array = []
var lines: PackedInt32Array = []
## The last raid: the corners of the sites before our HQ, and the goal of each group (-1: our HQ).
var goals: PackedInt32Array = []
var aims: PackedInt32Array = []

var _areas: Dictionary[Vector2i, PackedInt32Array] = {}
var _hops: Dictionary[int, PackedInt32Array] = {}
var _fields: Dictionary[Array, RaidBField] = {}
var _walks: Dictionary[Array, PackedInt32Array] = {}


func _init(city: RaidBCity, hold: RaidBHold, streets: RaidBStreets, lasting: Array[Dictionary]) -> void:
	var works := RaidBWorks.new(city.ends.size(), lasting)
	city_corner = streets.corners
	var number := PackedInt32Array()
	number.resize(city.corners.size())
	number.fill(NONE)
	for i in city_corner.size():
		number[city_corner[i]] = i
		zone.append(hold.corners[city_corner[i]])
		spots.append(city.corners[city_corner[i]])
	var street_number: Dictionary[int, int] = {}
	for e in city.ends.size():
		var a := number[city.ends[e].x]
		var b := number[city.ends[e].y]
		if a < 0 or b < 0:
			continue
		street_number[e] = city_street.size()
		city_street.append(e)
		ends.append(Vector2i(a, b))
		kinds.append(city.kinds[e])
		lane.append(hold.streets[e])
		closed.append(1 if works.dead[e] or streets.works.has(e) else 0)
		dead.append(works.dead[e])
		steel.append(works.steel[e])
		slow.append(works.slow[e])
		one.append(number[works.one[e]] if works.one[e] >= 0 else NONE)
	entry = number[streets.from]
	exit = number[streets.site]
	lines = streets.lines
	for n in streets.joins:
		joins.append(number[n])
	if streets.last:
		for n in streets.goals.slice(0, -1):
			goals.append(number[n])
		for n in streets.aims:
			aims.append(NONE if n == streets.site else number[n])
	for n in works.jam:
		var i := number[n]
		if i >= 0 and i != exit and not goals.has(i) and not jam.has(i):
			jam.append(i)
	jam.sort()
	for q in lasting:
		if q["kind"] != "STEEL":
			continue
		var es := PackedInt32Array()
		for e: int in q.get("all", [q.get("e", NONE)]):
			if street_number.has(e):
				es.append(street_number[e])
		es.sort()
		if not es.is_empty():
			leaves.append(es)
	_link()
	_find_tunnels()
	for e in ends.size():
		if not closed[e] and kinds[e] in [RaidBoardCity.Kind.BRIDGE, RaidBoardCity.Kind.OVERPASS]:
			spans.append(e)


## Blocks from corner `n` to every corner, whatever stands in the streets.
func hop(n: int) -> PackedInt32Array:
	if not _hops.has(n):
		_hops[n] = far(PackedInt32Array([n]))
	return _hops[n]


## Blocks from the nearest of `from` to every corner. `no`: 1 per street nobody gets through (empty: none).
func far(from: PackedInt32Array, no: PackedByteArray = []) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(city_corner.size())
	d.fill(FAR)
	for n in from:
		d[n] = 0
	var row := from.duplicate()
	var k := 0
	while k < row.size():
		var n := row[k]
		k += 1
		for i in range(first[n], first[n + 1]):
			if d[to[i]] == FAR and (no.is_empty() or not no[by[i]]):
				d[to[i]] = d[n] + 1
				row.append(to[i])
	return d


## Blocks from the nearest of `from` to every corner with these roadblocks and these streets shut; kept while units and roadblocks stay as they are.
func walk_from(from: PackedInt32Array, blocks: PackedInt32Array, shut: PackedInt32Array) -> PackedInt32Array:
	var key: Array = [from, blocks, shut]
	if not _walks.has(key):
		var no := PackedByteArray()
		no.resize(ends.size())
		for e in blocks:
			no[e] = 1
		for e in shut:
			no[e] = 1
		_walks.clear()
		_walks[key] = far(from, no)
	return _walks[key]


## The corners within `r` blocks of corner `n`, in their order; in a tunnel all of the tunnel.
func area(n: int, r: int) -> PackedInt32Array:
	if tunnel_of[n] >= 0:
		return tunnels[tunnel_of[n]]
	var key := Vector2i(n, r)
	if not _areas.has(key):
		_areas[key] = near(PackedInt32Array([n]), r)
	return _areas[key]


## The corners within `r` blocks of any of `from`, in their order.
func near(from: PackedInt32Array, r: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for n in zone.size():
		for a in from:
			if hop(a)[n] <= r:
				out.append(n)
				break
	return out


## The street that leads from corner `a` to corner `b` beside it, or -1.
func street_between(a: int, b: int) -> int:
	for i in range(first[a], first[a + 1]):
		if to[i] == b:
			return by[i]
	return NONE


## The middle of street `e`, as the crow flies, in metres.
func middle(e: int) -> Vector2:
	return (spots[ends[e].x] + spots[ends[e].y]) / 2.0


## Whether a ONE WAY street begins or ends at corner `n`.
func is_one_way(n: int) -> bool:
	for i in range(first[n], first[n + 1]):
		if one[by[i]] >= 0:
			return true
	return false


## Where somebody going to `goal` (-1: the site of the raid or our HQ) goes.
func goal_corner(goal: int) -> int:
	return exit if goal < 0 else goal


## Whether a site or our HQ stands on corner `n`.
func is_place(n: int) -> bool:
	return n == exit or goals.has(n)


## The ways of units of this RaidBUnit.way_key, as the streets of `s` stand.
func field(s: RaidBState, key: int) -> RaidBField:
	var f: RaidBField = s.fields.get(key)
	if f != null:
		return f
	var full: Array = [key, s.blocks, s.shut, int(s.sites.get("GARAGE", 0)) if key % 3 == 1 else 0, s.small.get("TRUCK") if key % 3 == 1 else null]
	f = _fields.get(full)
	if f == null:
		if _fields.size() > s.rules.ways_kept:
			_fields.clear()
		f = RaidBField.new(s, key)
		_fields[full] = f
	s.fields[key] = f
	return f


func _link() -> void:
	var at: Array[Array] = []
	at.resize(city_corner.size())
	for n in at.size():
		at[n] = []
	for e in ends.size():
		if closed[e]:
			continue
		at[ends[e].x].append(Vector2i(ends[e].y, e))
		at[ends[e].y].append(Vector2i(ends[e].x, e))
	first.append(0)
	for l in at:
		l.sort()
		for q: Vector2i in l:
			to.append(q.x)
			by.append(q.y)
		first.append(to.size())


## Streets of a tunnel that hang together are one tunnel.
func _find_tunnels() -> void:
	tunnel_of.resize(city_corner.size())
	tunnel_of.fill(NONE)
	for e in ends.size():
		if closed[e] or kinds[e] != RaidBoardCity.Kind.TUNNEL or tunnel_of[ends[e].x] >= 0:
			continue
		var ns := PackedInt32Array([ends[e].x])
		tunnel_of[ends[e].x] = tunnels.size()
		var k := 0
		while k < ns.size():
			for i in range(first[ns[k]], first[ns[k] + 1]):
				if kinds[by[i]] == RaidBoardCity.Kind.TUNNEL and tunnel_of[to[i]] < 0:
					tunnel_of[to[i]] = tunnels.size()
					ns.append(to[i])
			k += 1
		ns.sort()
		tunnels.append(ns)
