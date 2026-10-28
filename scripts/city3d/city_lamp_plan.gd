class_name CityLampPlan
extends RefCounted
## G1 round 9: where the street lamps stand, from the road network (never scattered). Pure: lot-space in, lot-space out, no nodes, no RNG.
## A lamp stands: on every street lot of a straight street at `spacing` lots, alternating sides (`CURB` lots off the centre line); at two opposite corners of an
## intersection lot (a hashed diagonal); along the edges of a plaza (HQ) lot that meets non-plaza ground; on a bridge that belongs to a street (a street lot over river water with buildings within BRIDGE_REACH lots: one kerb lamp, no rail rows). Round 10: no quay lamps, no lamps on open plazas. Nothing on open lots away from a road: a street with no building, plaza or quay on either side (a street through open ground) stays dark, so open areas never fill with a lamp lattice.
## Streets are irregular on purpose: the kerb lamps' phase differs per street line, their spacing is jittered along the street, a share is dropped (outages, seeded) and each has its own intensity.

## How far a kerb lamp stands from the street's centre line (share of a lot).
const CURB := 0.40
## A bridge rail lamp (share of a lot from the centre line).
const RAIL := 0.46
## How far inside the lot a plaza-edge or quay lamp stands from the lot edge (share of a lot).
const EDGE_IN := 0.14
## Kerb lamps slide along the street by up to this many lots (spacing jitter).
const JITTER := 0.35
## A bridge lot carries a lamp only when a building or plaza lies within this many lots (the bridge belongs to a street, not to the river).
const BRIDGE_REACH := 4
## The share of lamps that are out (seeded hash, never dice), and the intensity range of the rest.
const OUT_SHARE := 0.13
const INTENSITY_MIN := 0.45
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## The lamps (lot space) for `streets` ({"lot", "along_i", "along_j"} records), `plazas` (lots), a river test `is_river(i, j) -> bool` and a water test `is_water(i, j) -> bool`.
## `spacing` is the gap in lots between kerb lamps along a straight street (alternating sides). Returned sorted by (y, x) so the result never depends on dictionary order.
static func lamps(streets: Array, plazas: Array, is_river: Callable, is_water: Callable, spacing: int = 2, built: Dictionary = {}, lamp_seed: int = 0, plaza_spacing: int = 4) -> PackedVector2Array:
	var sp := maxi(spacing, 1)
	var plaza_at := {}
	for p in plazas:
		plaza_at[p] = true
	var out := {}
	var open_ok := built.is_empty()
	for s: Dictionary in streets:
		var l: Vector2i = s["lot"]
		var ai: bool = s["along_i"]
		var aj: bool = s["along_j"]
		var c := Vector2(l.x + 0.5, l.y + 0.5)
		if ai and aj:
			if not (open_ok or _built_count(built, l, 1) >= 2):
				continue
			# Two opposite corners of the four (a hashed diagonal per intersection): a lamp at every corner would stitch the blocks into a light grid.
			var diag := _h(lamp_seed, l.x, l.y) % 2
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					if (1 if sx * sy > 0.0 else 0) != diag:
						continue
					var qc: Vector2 = c + Vector2(sx, sy) * CURB
					if _out(lamp_seed, qc):
						continue
					out[_key(qc)] = qc
			continue
		var along := l.y if ai else l.x
		var line := l.x if ai else l.y
		var lat := Vector2(1.0, 0.0) if ai else Vector2(0.0, 1.0)
		var dir := Vector2(0.0, 1.0) if ai else Vector2(1.0, 0.0)
		var bridge := bool(is_river.call(l.x, l.y))
		var phase := _h(lamp_seed, line, 17) % sp
		if posmod(along + phase, sp) != 0:
			continue
		var side := 1.0 if posmod((along + phase) / sp + _h(lamp_seed, line, 5), 2) == 0 else -1.0
		var n_side := Vector2i(l.x + int(side * lat.x), l.y + int(side * lat.y))
		var n_other := Vector2i(l.x - int(side * lat.x), l.y - int(side * lat.y))
		if not open_ok and bridge and not _built_near(built, plaza_at, l, BRIDGE_REACH):
			continue
		if not open_ok and not bridge:
			var b1 := built.has(n_side) or plaza_at.has(n_side)
			var b2 := built.has(n_other) or plaza_at.has(n_other)
			if not (b1 or b2):
				continue
			# The lamp stands on the built side of the street when only one side is built.
			if b2 and not b1:
				side = -side
		var jit := (_hf(lamp_seed, l.x, l.y, 3) - 0.5) * 2.0 * JITTER
		# A bridge is part of its street: one kerb lamp, alternating sides, as on the street it carries (never a rail row, never a quay row).
		var q2: Vector2 = c + lat * side * (RAIL if bridge else CURB) + dir * jit
		if not _out(lamp_seed, q2):
			out[_key(q2)] = q2
	var psp := maxi(plaza_spacing, 1)
	for p in plazas:
		var pl: Vector2i = p
		for d in DIRS:
			var n := pl + d
			if plaza_at.has(n) or bool(is_water.call(n.x, n.y)):
				continue
			# A plaza edge lamp only where a building stands beside it (an open plaza stays dark), and only sparsely.
			if not open_ok and not built.has(n):
				continue
			var along2 := pl.y if d.x != 0 else pl.x
			if posmod(along2, psp) != 0:
				continue
			var q3 := Vector2(pl.x + 0.5, pl.y + 0.5) + Vector2(d) * (0.5 - EDGE_IN)
			if not _out(lamp_seed, q3):
				out[_key(q3)] = q3
	return _sorted(out)


## The highway zone: `lots` (the lots under elevated roads and their ramps) grown by `reach` lots, as a lot -> true dictionary. No streetlight stands in it.
static func highway_zone(lots: Array, reach: int) -> Dictionary:
	var out := {}
	for l in lots:
		var lv: Vector2i = l
		for dj in range(-reach, reach + 1):
			for di in range(-reach, reach + 1):
				out[lv + Vector2i(di, dj)] = true
	return out


## `lamp_lots` without the lamps that stand in a lot of `zone`.
static func without(lamp_lots: PackedVector2Array, zone: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in lamp_lots:
		if not zone.has(Vector2i(floori(q.x), floori(q.y))):
			out.append(q)
	return out


## `a` and `b` as one set, sorted.
static func merge(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var out := {}
	for q in a:
		out[_key(q)] = q
	for q in b:
		out[_key(q)] = q
	return _sorted(out)


## The lamp texture for the post: one texel per `cell_bu` square over the lot rect `rect`, R / G = the lamp's position inside its texel (0..1), B = on (255).
## One lamp per texel (a clash keeps the one that sorts first); A = the lamp's own intensity (INTENSITY_MIN..1, a seeded hash of its place). `lot_bu` is the lot size; `centre` the lot at the world origin (CityConfig.district_centre).
static func image(lamp_lots: PackedVector2Array, rect: Rect2i, lot_bu: float, centre: Vector2, cell_bu: float, lamp_seed: int = 0, intensity_min: float = INTENSITY_MIN) -> Image:
	var w := maxi(1, int(ceil(float(rect.size.x) * lot_bu / cell_bu)))
	var h := maxi(1, int(ceil(float(rect.size.y) * lot_bu / cell_bu)))
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var org := Vector2(float(rect.position.x) - centre.x, float(rect.position.y) - centre.y) * lot_bu
	for q in lamp_lots:
		var wq := (q - centre) * lot_bu - org
		var cx := floori(wq.x / cell_bu)
		var cy := floori(wq.y / cell_bu)
		if cx < 0 or cy < 0 or cx >= w or cy >= h:
			continue
		if img.get_pixel(cx, cy).b > 0.5:
			continue
		img.set_pixel(cx, cy, Color(wq.x / cell_bu - float(cx), wq.y / cell_bu - float(cy), 1.0, intensity(lamp_seed, q, intensity_min)))
	return img


static func _key(q: Vector2) -> Vector2i:
	return Vector2i(roundi(q.x * 64.0), roundi(q.y * 64.0))


static func _sorted(d: Dictionary) -> PackedVector2Array:
	var ks: Array = d.keys()
	ks.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var out := PackedVector2Array()
	for k in ks:
		out.append(d[k])
	return out


## The lamp at lot point `q`'s intensity (INTENSITY_MIN..1), a seeded hash of its place.
static func intensity(lamp_seed: int, q: Vector2, intensity_min: float = INTENSITY_MIN) -> float:
	return intensity_min + (1.0 - intensity_min) * _hf(lamp_seed, roundi(q.x * 8.0), roundi(q.y * 8.0), 9)


## True when the lamp at `q` is out (OUT_SHARE of them, by a seeded hash).
static func _out(lamp_seed: int, q: Vector2) -> bool:
	return _hf(lamp_seed, roundi(q.x * 8.0), roundi(q.y * 8.0), 23) < OUT_SHARE


## How many built lots lie within `r` lots (8-neighbourhood) of `l`.
static func _built_count(built: Dictionary, l: Vector2i, r: int) -> int:
	var n := 0
	for dj in range(-r, r + 1):
		for di in range(-r, r + 1):
			if built.has(Vector2i(l.x + di, l.y + dj)):
				n += 1
	return n


## Whether a built lot or a plaza lot lies within `r` lots (8-neighbourhood) of `l`.
static func _built_near(built: Dictionary, plaza_at: Dictionary, l: Vector2i, r: int) -> bool:
	for dj in range(-r, r + 1):
		for di in range(-r, r + 1):
			var n := Vector2i(l.x + di, l.y + dj)
			if built.has(n) or plaza_at.has(n):
				return true
	return false


## A deterministic non-negative integer hash of (lamp_seed, a, b).
static func _h(lamp_seed: int, a: int, b: int) -> int:
	var x: int = (lamp_seed * 73856093) ^ (a * 19349663) ^ (b * 83492791)
	x = ((x >> 13) ^ x) & 0x7fffffff
	x = (x * (x * x * 15731 + 789221) + 1376312589) & 0x7fffffff
	return x


static func _hf(lamp_seed: int, a: int, b: int, salt: int) -> float:
	return float(_h(lamp_seed + salt * 7919, a, b) % 100000) / 100000.0
