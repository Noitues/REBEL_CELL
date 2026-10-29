class_name CityLampPlan
extends RefCounted
## G1 round 9: where the street lamps stand, from the road network (never scattered). Pure: lot-space in, lot-space out, no nodes, no RNG.
## A lamp stands along the kerbs of street lots that have a building beside them, at the four corners of a built-up intersection, and on a bridge that belongs to a street; never on open ground, plazas or the river bank.
## Streets are irregular on purpose: the line's brightness drifts (smooth seeded noise), side streets are dimmer than avenues, and a share of the lots dim as outages.

## How far a kerb lamp stands from the street's centre line (share of a lot).
const CURB := 0.40
## A bridge rail lamp (share of a lot from the centre line).
const RAIL := 0.46
## How far inside the lot a plaza-edge or quay lamp stands from the lot edge (share of a lot).
const EDGE_IN := 0.14
## A bridge lot carries a lamp only when a building or plaza lies within this many lots (the bridge belongs to a street, not to the river).
const BRIDGE_REACH := 4
## The share of lamps that are out (seeded hash, never dice), and the intensity range of the rest.
const OUT_SHARE := 0.13
const INTENSITY_MIN := 0.45
## A lamp in an outage lot keeps this share of its brightness (a dim gap, not a hole), and the noise cell size (lots).
const OUT_DIM := 0.15
const NOISE_LOTS := 1.5
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## The lamps (lot space) for `streets` ({"lot", "along_i", "along_j"} records), `plazas` (lots), a river test `is_river(i, j) -> bool` and a water test `is_water(i, j) -> bool`.
## G1 round 10 (night-light guide): from altitude the kerb lamps merge into continuous amber lines, so `per_lot` lamps (2 = one per 3 BU) stand along each kerb of a street lot, on every side that has a building (or, on a
## bridge, both rails: a string of lights along the span); an intersection lot gets all four corners; plazas and open ground get none (`plaza_spacing` > 0 puts a sparse few on plaza edges beside a building).
## Returned sorted by (y, x) so the result never depends on dictionary order. Outages and per-lamp intensity are applied by `image` (a dim gap, not a hole).
static func lamps(streets: Array, plazas: Array, is_river: Callable, is_water: Callable, per_lot: int = 2, built: Dictionary = {}, lamp_seed: int = 0, plaza_spacing: int = 0) -> PackedVector2Array:
	var n_per := maxi(per_lot, 1)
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
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var qc: Vector2 = c + Vector2(sx, sy) * CURB
					out[_key(qc)] = qc
			continue
		var lat := Vector2(1.0, 0.0) if ai else Vector2(0.0, 1.0)
		var dir := Vector2(0.0, 1.0) if ai else Vector2(1.0, 0.0)
		var bridge := bool(is_river.call(l.x, l.y))
		for sd in [-1.0, 1.0]:
			var nb := Vector2i(l.x + int(sd * lat.x), l.y + int(sd * lat.y))
			if not open_ok and not bridge and not (built.has(nb) or plaza_at.has(nb)):
				continue
			for k in n_per:
				var f := (float(k) + 0.5) / float(n_per) - 0.5
				var q: Vector2 = c + lat * sd * (RAIL if bridge else CURB) + dir * f
				out[_key(q)] = q
	var psp := plaza_spacing
	if psp > 0:
		for p in plazas:
			var pl: Vector2i = p
			for d in DIRS:
				var n := pl + d
				if plaza_at.has(n) or bool(is_water.call(n.x, n.y)):
					continue
				if not open_ok and not built.has(n):
					continue
				var along2 := pl.y if d.x != 0 else pl.x
				if posmod(along2, psp) != 0:
					continue
				var q3 := Vector2(pl.x + 0.5, pl.y + 0.5) + Vector2(d) * (0.5 - EDGE_IN)
				out[_key(q3)] = q3
	return _sorted(out)


## Placement audit: the lamps of `lamp_lots` that do not stand on a street lot (`street_lots`: lot -> true; a lamp on the kerb of a street lot or just outside the lot edge on the neighbouring street lot is fine). Returns the offending lamps.
static func audit(lamp_lots: PackedVector2Array, street_lots: Dictionary) -> PackedVector2Array:
	var bad := PackedVector2Array()
	for q in lamp_lots:
		if not street_lots.has(Vector2i(floori(q.x), floori(q.y))):
			bad.append(q)
	return bad


## Placement audit of bridges: every lamp that stands in a bridge lot (a street lot over river water) sits on one of the two rails (RAIL from the centre line); the offenders are returned.
static func audit_rails(lamp_lots: PackedVector2Array, streets: Array, is_river: Callable) -> PackedVector2Array:
	var along := {}
	for s: Dictionary in streets:
		var l: Vector2i = s["lot"]
		if bool(is_river.call(l.x, l.y)) and bool(s["along_i"]) != bool(s["along_j"]):
			along[l] = bool(s["along_i"])
	var bad := PackedVector2Array()
	for q in lamp_lots:
		var l := Vector2i(floori(q.x), floori(q.y))
		if not along.has(l):
			continue
		var lat := absf(q.x - (float(l.x) + 0.5)) if bool(along[l]) else absf(q.y - (float(l.y) + 0.5))
		if absf(lat - RAIL) > 0.001:
			bad.append(q)
	return bad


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
## One lamp per texel (a clash keeps the one that sorts first). A = the lamp's own brightness: a smooth seeded noise along the street (`intensity_min` .. 1, so the line varies from lamp to lamp without
## speckle) times its street's scale (`street_scale`: lot -> 0..1, avenues bright, side streets dimmer) and an outage dip over a lot (`OUT_SHARE` of the lots dim to `OUT_DIM`, a gap in the line).
## `lot_bu` is the lot size; `centre` the lot at the world origin (CityConfig.district_centre).
static func image(lamp_lots: PackedVector2Array, rect: Rect2i, lot_bu: float, centre: Vector2, cell_bu: float, lamp_seed: int = 0, intensity_min: float = INTENSITY_MIN, street_scale: Dictionary = {}) -> Image:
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
		var lot := Vector2i(floori(q.x), floori(q.y))
		var sc: float = street_scale.get(lot, 1.0)
		img.set_pixel(cx, cy, Color(wq.x / cell_bu - float(cx), wq.y / cell_bu - float(cy), 1.0, intensity(lamp_seed, q, intensity_min) * sc * (OUT_DIM if _out(lamp_seed, q) else 1.0)))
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


## The lamp at lot point `q`'s brightness (`intensity_min`..1): value noise over the lot plane (a seeded hash on a 1.5-lot grid, smoothly blended), so neighbouring lamps along a street agree and the line drifts.
static func intensity(lamp_seed: int, q: Vector2, intensity_min: float = INTENSITY_MIN) -> float:
	var p := q / NOISE_LOTS
	var i0 := Vector2i(floori(p.x), floori(p.y))
	var f := p - Vector2(i0)
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var a := _hf(lamp_seed, i0.x, i0.y, 9)
	var b := _hf(lamp_seed, i0.x + 1, i0.y, 9)
	var c := _hf(lamp_seed, i0.x, i0.y + 1, 9)
	var d := _hf(lamp_seed, i0.x + 1, i0.y + 1, 9)
	var v := lerpf(lerpf(a, b, f.x), lerpf(c, d, f.x), f.y)
	return intensity_min + (1.0 - intensity_min) * v


## True when the lamp at `q` stands in an outage lot (OUT_SHARE of the lots, by a seeded hash): both kerbs of the lot dim together, a gap in the line.
static func _out(lamp_seed: int, q: Vector2) -> bool:
	return _hf(lamp_seed, floori(q.x), floori(q.y), 23) < OUT_SHARE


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
