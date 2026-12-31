class_name RaidBCity
extends RefCounted
## The city as the raid's rules need it: which corners a street joins, what blocks they enclose, where a site can stand.
## Made once from the board's own city (`content/city/city.json`), so corners, streets and blocks have one numbering for
## the board, the rules and the browser build. Never changed after that. x east, y south, metres.

const TUNNEL := RaidBoardCity.Kind.TUNNEL
const ALLEY := RaidBoardCity.Kind.ALLEY
## Houses are looked up by squares of this side.
const CELL := 100.0

var corners: PackedVector2Array = []
var kinds: PackedInt32Array = []
var ends: Array[Vector2i] = []
var courses: Array[PackedVector2Array] = []
## What leads away from corner n: entries `first[n]` up to but not `first[n + 1]` of `by` (the street) and `to` (the corner it leads to), by the number of that corner.
var first: PackedInt32Array = []
var by: PackedInt32Array = []
var to: PackedInt32Array = []
var blocks: Array[RaidBBlock] = []
## The blocks at each corner.
var blocks_at: Array[PackedInt32Array] = []
## 1 for a block that lies on the river.
var on_water: PackedByteArray = []
var places: Array[RaidBPlace] = []
## The smallest and the largest corner of all.
var low: Vector2 = Vector2.ZERO
var high: Vector2 = Vector2.ZERO


func _init(from: RaidBoardCity, rules: RaidBGroundData) -> void:
	corners = from.corners
	kinds = from.kinds
	ends = from.ends
	courses = from.courses
	low = corners[0]
	high = corners[0]
	for p in corners:
		low = low.min(p)
		high = high.max(p)
	_link()
	_enclose()
	_wet(from.river, rules)
	_find_places(from.footprints, rules)


## The length of (x, y), to the last bit what the browser's Math.hypot gives: who is nearer must not depend on the machine.
static func length(x: float, y: float) -> float:
	x = absf(x)
	y = absf(y)
	var most := maxf(x, y)
	if most == 0.0:
		return 0.0
	var a := x / most
	var sum := a * a
	var b := y / most
	# what the first sum lost is nothing, for it began at 0
	return sqrt(sum + b * b) * most


## Metres between corners `a` and `b`.
func apart(a: int, b: int) -> float:
	return length(corners[a].x - corners[b].x, corners[a].y - corners[b].y)


## How many streets meet at corner `n`.
func meet(n: int) -> int:
	return first[n + 1] - first[n]


func _link() -> void:
	var at: Array[Array] = []
	at.resize(corners.size())
	for n in corners.size():
		at[n] = []
	for e in ends.size():
		at[ends[e].x].append(Vector2i(ends[e].y, e))
		at[ends[e].y].append(Vector2i(ends[e].x, e))
	first.append(0)
	for l in at:
		l.sort()
		for q: Vector2i in l:
			to.append(q.x)
			by.append(q.y)
		first.append(to.size())


## Walks round every block, always taking the next street at a corner. A tunnel runs below and encloses nothing.
func _enclose() -> void:
	# per corner: [direction, street], turning round it
	var out: Array[Array] = []
	out.resize(corners.size())
	blocks_at.resize(corners.size())
	for n in corners.size():
		out[n] = []
		blocks_at[n] = PackedInt32Array()
	for e in ends.size():
		if kinds[e] == TUNNEL:
			continue
		var l := courses[e]
		var z := l.size() - 1
		out[ends[e].x].append([atan2(l[1].y - l[0].y, l[1].x - l[0].x), e])
		out[ends[e].y].append([atan2(l[z - 1].y - l[z].y, l[z - 1].x - l[z].x), e])
	for l in out:
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var seen := PackedByteArray()
	seen.resize(ends.size() * 2)
	var sides: Array[PackedInt32Array] = []
	sides.resize(ends.size())
	for n in corners.size():
		for q: Array in out[n]:
			var run: Array[Vector2i] = []
			var e: int = q[1]
			var from := n
			while not seen[_side(e, from)]:
				seen[_side(e, from)] = 1
				run.append(Vector2i(e, from))
				from = _other(e, from)
				var l := out[from]
				var j := 0
				while l[j][1] != e:
					j += 1
				e = l[(j + l.size() - 1) % l.size()][1]
			if not run.is_empty():
				_block(run, sides)
	for l in sides:
		if l.size() == 2 and l[0] != l[1]:
			if not blocks[l[0]].next.has(l[1]):
				blocks[l[0]].next.append(l[1])
			if not blocks[l[1]].next.has(l[0]):
				blocks[l[1]].next.append(l[0])
	for b in blocks:
		b.next.sort()
		for n in b.corners:
			blocks_at[n].append(b.id)


func _side(e: int, from: int) -> int:
	return e * 2 + (0 if from == ends[e].x else 1)


func _other(e: int, n: int) -> int:
	return ends[e].y if n == ends[e].x else ends[e].x


## The block with these streets round it, each with the corner it is walked from; none when they run round the outside.
func _block(run: Array[Vector2i], sides: Array[PackedInt32Array]) -> void:
	var line := PackedVector2Array()
	for q in run:
		var l := courses[q.x].duplicate()
		if q.y == ends[q.x].y:
			l.reverse()
		line.append_array(l.slice(1))
	var twice := 0.0
	var x := 0.0
	var y := 0.0
	for i in line.size():
		var p := line[i]
		var o := line[(i + 1) % line.size()]
		var c := float(p.x) * float(o.y) - float(o.x) * float(p.y)
		twice += c
		x += (float(p.x) + float(o.x)) * c
		y += (float(p.y) + float(o.y)) * c
	var area := twice / 2
	if area <= 0.0:
		return
	var b := RaidBBlock.new()
	b.id = blocks.size()
	b.x = x / 6 / area
	b.y = y / 6 / area
	b.size = area
	for q in run:
		sides[q.x].append(b.id)
		if not b.corners.has(q.y):
			b.corners.append(q.y)
		if not b.streets.has(q.x):
			b.streets.append(q.x)
	blocks.append(b)


func _wet(river: PackedVector2Array, rules: RaidBGroundData) -> void:
	var xs := PackedFloat64Array()
	var ys := PackedFloat64Array()
	for i in river.size():
		var a := river[i]
		var b := river[(i + 1) % river.size()]
		var dx := float(b.x) - float(a.x)
		var dy := float(b.y) - float(a.y)
		var n := maxi(1, ceili(length(dx, dy) / rules.river_step))
		for k in n:
			xs.append(float(a.x) + dx * k / n)
			ys.append(float(a.y) + dy * k / n)
	on_water.resize(blocks.size())
	for b in blocks:
		on_water[b.id] = 1 if _touches(b, xs, ys, rules.water) else 0


func _touches(b: RaidBBlock, xs: PackedFloat64Array, ys: PackedFloat64Array, near: float) -> bool:
	var line := PackedVector2Array()
	for e in b.streets:
		line.append_array(courses[e])
	var box := Rect2(line[0], Vector2.ZERO)
	for p in line:
		box = box.expand(p)
	box = box.grow(near + 1.0)
	for i in xs.size():
		if not box.has_point(Vector2(xs[i], ys[i])):
			continue
		for p in line:
			if length(p.x - xs[i], p.y - ys[i]) < near:
				return true
	return false


## The corners where three streets or more meet and a house of a site's size stands near, with the nearest such house.
func _find_places(footprints: Array[PackedVector2Array], rules: RaidBGroundData) -> void:
	var xs := PackedFloat64Array()
	var ys := PackedFloat64Array()
	var cells: Dictionary[Vector2i, PackedInt32Array] = {}
	for i in footprints.size():
		var f := footprints[i]
		var x := 0.0
		var y := 0.0
		var twice := 0.0
		for k in f.size():
			var p := f[k]
			var o := f[(k + 1) % f.size()]
			x += p.x
			y += p.y
			twice += float(p.x) * float(o.y) - float(o.x) * float(p.y)
		x /= f.size()
		y /= f.size()
		xs.append(x)
		ys.append(y)
		var size := absf(twice / 2)
		if size >= rules.site_size.x and size <= rules.site_size.y:
			var c := Vector2i(floori(x / CELL), floori(y / CELL))
			if not cells.has(c):
				cells[c] = PackedInt32Array()
			cells[c].append(i)
	for n in corners.size():
		if meet(n) < 3 or _tunnel_at(n):
			continue
		var p := corners[n]
		var best := -1
		var least := rules.site_near
		for cx in range(floori((p.x - rules.site_near) / CELL), floori((p.x + rules.site_near) / CELL) + 1):
			for cy in range(floori((p.y - rules.site_near) / CELL), floori((p.y + rules.site_near) / CELL) + 1):
				for i: int in cells.get(Vector2i(cx, cy), PackedInt32Array()):
					var d := length(xs[i] - p.x, ys[i] - p.y)
					if d < least or best < 0 and d <= least:
						best = i
						least = d
		if best >= 0:
			var q := RaidBPlace.new()
			q.corner = n
			q.house = best
			q.x = p.x
			q.y = p.y
			places.append(q)


func _tunnel_at(n: int) -> bool:
	for k in range(first[n], first[n + 1]):
		if kinds[by[k]] == TUNNEL:
			return true
	return false
