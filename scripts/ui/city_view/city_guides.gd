class_name CityGuides
extends RefCounted
## The few main roads that lead the eye over the whole city: of the runs of streets that go on straight ahead and are mostly avenue the five with the
## longest way between houses. From the slant the houses hide the road itself, so its light on them (`light_at`) is what is seen of it.

const MANY := 5
## A run goes on over a crossing when it turns by less than this (radians), and counts when so much of its length is avenue.
const TURN := 0.3
const AVENUE_SHARE := 0.5
## Metres: houses stand beside it when one is so near; its light reaches so far; the grids both are looked up in.
const BESIDE := 60.0
const REACH := 62.0
const CELL := 15.0

## The numbers of the streets that belong to one of them.
var streets: Dictionary[int, bool] = {}
var _light: Dictionary[Vector2i, float] = {}


static func of(city: RaidBoardCity) -> CityGuides:
	var built: Dictionary[Vector2i, bool] = {}
	for foot in city.footprints:
		for p in foot:
			built[Vector2i((p / BESIDE).floor())] = true
	var at: Dictionary = {}  # corner -> streets
	var open: Array[int] = []
	for i in city.courses.size():
		if city.kinds[i] in [RaidBoardCity.Kind.STREET, RaidBoardCity.Kind.AVENUE, RaidBoardCity.Kind.BRIDGE]:
			open.append(i)
			for n: int in [city.ends[i].x, city.ends[i].y]:
				if not at.has(n):
					at[n] = []
				at[n].append(i)
	var long := city.courses.map(_length)
	open.sort_custom(func(a: int, b: int) -> bool: return a < b if long[a] == long[b] else long[a] > long[b])
	var used: Dictionary = {}
	var runs: Array[Array] = []  # [length, streets]
	for first in open:
		if used.has(first):
			continue
		used[first] = true
		var run: Array[int] = [first]
		for corner: int in [city.ends[first].x, city.ends[first].y]:
			var now := first
			while now >= 0:
				now = _ahead(city, at[corner], now, corner, used)
				if now >= 0:
					used[now] = true
					run.append(now)
					corner = city.ends[now].y if city.ends[now].x == corner else city.ends[now].x
		var all := 0.0
		var between := 0.0
		var avenue := 0.0
		for i in run:
			all += long[i]
			between += long[i] * _built(city.courses[i], built)
			avenue += long[i] if city.kinds[i] == RaidBoardCity.Kind.AVENUE else 0.0
		if avenue >= all * AVENUE_SHARE:
			runs.append([between, run])
	runs.sort_custom(func(a: Array, b: Array) -> bool: return a[1][0] < b[1][0] if a[0] == b[0] else a[0] > b[0])
	var out := CityGuides.new()
	for run in runs.slice(0, MANY):
		for i: int in run[1]:
			out.streets[i] = true
			out._shine(city.courses[i])
	return out


## How much of the light of one of them falls on the spot `p` (metres), 0 to 1.
func light_at(p: Vector2) -> float:
	return _light.get(Vector2i((p / CELL).floor()), 0.0)


func _shine(line: PackedVector2Array) -> void:
	var far := ceili(REACH / CELL)
	for k in line.size() - 1:
		var steps := maxi(1, ceili(line[k].distance_to(line[k + 1]) / CELL))
		for n in steps + 1:
			var p := line[k].lerp(line[k + 1], float(n) / steps)
			var mid := Vector2i((p / CELL).floor())
			for x in range(-far, far + 1):
				for y in range(-far, far + 1):
					var cell := mid + Vector2i(x, y)
					var k_light := 1.0 - ((Vector2(cell) + Vector2(0.5, 0.5)) * CELL).distance_to(p) / REACH
					if k_light > _light.get(cell, 0.0):
						_light[cell] = k_light


## The share of `line` that has houses on both sides.
static func _built(line: PackedVector2Array, built: Dictionary[Vector2i, bool]) -> float:
	var there := 0
	var all := 0
	for k in line.size() - 1:
		var side := (line[k + 1] - line[k]).normalized().orthogonal() * BESIDE * 0.8
		for n in 4:
			var p := line[k].lerp(line[k + 1], (n + 0.5) / 4.0)
			all += 1
			there += 1 if built.has(Vector2i(((p + side) / BESIDE).floor())) and built.has(Vector2i(((p - side) / BESIDE).floor())) else 0
	return float(there) / maxi(1, all)


## The street that goes on straightest from `now` over `corner` (-1: none does).
static func _ahead(city: RaidBoardCity, there: Array, now: int, corner: int, used: Dictionary) -> int:
	var from := _leaves(city, now, corner)
	var best := -1
	var least := TURN
	for i: int in there:
		var turn := PI - absf(from.angle_to(_leaves(city, i, corner)))
		if not used.has(i) and turn < least:
			least = turn
			best = i
	return best


static func _leaves(city: RaidBoardCity, i: int, corner: int) -> Vector2:
	var line := city.courses[i]
	return line[1] - line[0] if city.ends[i].x == corner else line[-2] - line[-1]


static func _length(line: PackedVector2Array) -> float:
	var out := 0.0
	for k in line.size() - 1:
		out += line[k].distance_to(line[k + 1])
	return out
