class_name RaidBWays
extends RefCounted
## Distances and ways in the city, counted in streets from corner to corner. Pure questions: nothing is kept.

const FAR := 999


## Streets from the nearest of `from` to every corner, FAR where there is no way. `shut`: 1 per street nobody gets through (empty: none). `most`: no farther than that (0: all).
static func far(city: RaidBCity, from: PackedInt32Array, shut: PackedByteArray = [], most: int = 0) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(city.corners.size())
	d.fill(FAR)
	for n in from:
		d[n] = 0
	var row := from.duplicate()
	var first := city.first
	var by := city.by
	var to := city.to
	var open := shut.is_empty()
	var k := 0
	while k < row.size():
		var n := row[k]
		k += 1
		var v := d[n] + 1
		if most > 0 and v > most:
			break
		for i in range(first[n], first[n + 1]):
			var o := to[i]
			if d[o] == FAR and (open or not shut[by[i]]):
				d[o] = v
				row.append(o)
	return d


## Steps to corner `goal` from every corner, for a unit on foot or a truck, the lasting works counted. `inside`: 1 per corner that may be used (empty: all).
static func steps_to(city: RaidBCity, w: RaidBWorks, rules: RaidBGroundData, goal: int, truck: bool, inside: PackedByteArray = []) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(city.corners.size())
	d.fill(FAR)
	d[goal] = 0
	var todo: Array[PackedInt32Array] = [PackedInt32Array([goal])]
	var first := city.first
	var by := city.by
	var to := city.to
	var kinds := city.kinds
	var shut := w.shut
	var steel := w.steel
	var slow := w.slow
	var one := w.one
	var all := inside.is_empty()
	var v := 0
	while v < todo.size():
		for a in todo[v]:
			if d[a] != v:
				continue
			for i in range(first[a], first[a + 1]):
				var o := to[i]
				var e := by[i]
				if d[o] <= v or shut[e] or not all and not inside[o] or one[e] == o:
					continue
				var q := v + 1
				if truck:
					if kinds[e] == RaidBCity.ALLEY:
						continue
					if steel[e]:
						q += rules.steel
				elif steel[e]:
					continue
				if slow[e]:
					q += rules.rubble
				if q < d[o]:
					d[o] = q
					while todo.size() <= q:
						todo.append(PackedInt32Array())
					todo[q].append(o)
		v += 1
	return d


## The way on foot from `a` to `b` along `d` (steps_to `b`); null when there is none.
static func way_to(city: RaidBCity, w: RaidBWorks, rules: RaidBGroundData, d: PackedInt32Array, a: int, b: int) -> RaidBWay:
	if d[a] >= FAR:
		return null
	var out := RaidBWay.new()
	out.corners.append(a)
	var n := a
	while n != b:
		var found := -1
		for i in range(city.first[n], city.first[n + 1]):
			var e := city.by[i]
			if w.shut[e] or w.steel[e] or w.one[e] == n:
				continue
			var o := d[city.to[i]]
			if o < FAR and o + 1 + (rules.rubble if w.slow[e] else 0) == d[n]:
				found = i
				break
		if found < 0:
			return null
		n = city.to[found]
		out.corners.append(n)
		out.streets.append(city.by[found])
	return out


## Another way from `a` to `b` than over the streets `used`, which cost more when it is looked for: x = its length, y = how many of those streets it uses all the same. (FAR, FAR) when there is none.
static func second(city: RaidBCity, w: RaidBWorks, rules: RaidBGroundData, used: PackedInt32Array, a: int, b: int) -> Vector2i:
	var cost := PackedInt32Array()
	cost.resize(city.corners.size())
	cost.fill(FAR)
	cost[a] = 0
	var over: Dictionary[int, int] = {}
	var back: Dictionary[int, int] = {}
	var done := PackedByteArray()
	done.resize(city.corners.size())
	var todo: Array[PackedInt32Array] = [PackedInt32Array([a])]
	var v := 0
	while v < todo.size():
		for n in todo[v]:
			if done[n] or cost[n] != v:
				continue
			done[n] = 1
			if n == b:
				var out := Vector2i.ZERO
				var x := b
				while x != a:
					out.x += 1
					out.y += 1 if used.has(over[x]) else 0
					x = back[x]
				return out
			if v >= rules.second_most:
				continue
			for i in range(city.first[n], city.first[n + 1]):
				var e := city.by[i]
				if w.shut[e]:
					continue
				var o := city.to[i]
				var c := v + (rules.used_cost if used.has(e) else 1)
				if c < cost[o]:
					cost[o] = c
					over[o] = e
					back[o] = n
					while todo.size() <= c:
						todo.append(PackedInt32Array())
					todo[c].append(o)
		v += 1
	return Vector2i(FAR, FAR)
