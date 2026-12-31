class_name ProtoNum
extends RefCounted
## JavaScript number semantics for the Campaign B port (PORT_SPEC 5.3): rounding, floor, `|0`,
## `%`, ToInt32 / ToUint32, Math.imul, and the total-order sort helper. Pure static helpers.

const M32: int = 0xFFFFFFFF
const TWO32: float = 4294967296.0


## ToInt32 of an integer: wraps to [-2^31, 2^31).
static func to_int32(x: int) -> int:
	var u: int = x & M32
	return u - 0x100000000 if u >= 0x80000000 else u


## ToUint32 of an integer: wraps to [0, 2^32).
static func to_uint32(x: int) -> int:
	return x & M32


## ToInt32 of a JS double (NaN and infinities give 0): truncates toward zero, then wraps mod 2^32.
## Exact for any finite double (fmod is exact), so products above 2^53 keep the double rounding.
static func to_int32_f(x: float) -> int:
	if is_nan(x) or is_inf(x):
		return 0
	var t: float = fmod(floorf(x) if x >= 0.0 else ceilf(x), TWO32)
	if t < 0.0:
		t += TWO32
	return to_int32(int(t))


## JS `x | 0` on a double.
static func trunc32(x: float) -> int:
	return to_int32_f(x)


## Math.imul: the low 32 bits of the product, as a signed int32. Split in 16-bit halves so no
## intermediate leaves 64-bit range.
static func imul(a: int, b: int) -> int:
	var au: int = a & M32
	var bu: int = b & M32
	var al: int = au & 0xFFFF
	var ah: int = au >> 16
	var bl: int = bu & 0xFFFF
	var bh: int = bu >> 16
	var r: int = (al * bl + (((ah * bl + al * bh) & 0xFFFF) << 16)) & M32
	return to_int32(r)


## Math.round: halves toward +infinity (GDScript round() goes away from zero). Returns an int.
static func js_round(x: float) -> int:
	var f: float = floorf(x)
	if x - f >= 0.5:
		return int(f) + 1
	return int(f)


## Math.floor (rounds toward -infinity, also for negatives). Returns an int.
static func js_floor(x: float) -> int:
	return int(floorf(x))


## JS `%` on doubles: the result takes the sign of the dividend. b == 0 gives NaN as in JS.
static func js_mod(a: float, b: float) -> float:
	return fmod(a, b)


## JS `%` on integers: sign of the dividend (-7 % 3 == -1). b == 0 returns 0 (JS gives NaN;
## rule code never divides by zero).
static func js_imod(a: int, b: int) -> int:
	if b == 0:
		return 0
	var r: int = absi(a) % absi(b)
	return -r if a < 0 else r


## A new array sorted by a TOTAL order: `key_of(item)`, then `content_id_of(item)`, then
## `node_id_of(item)` (either id callable may be left invalid to skip it), then the original index,
## so the result is stable by construction and never depends on sort_custom being unstable
## (CLAUDE.md rule 7). Keys and ids are compared with `<` (same type per callable).
static func sort_total(items: Array, key_of: Callable, content_id_of: Callable = Callable(), node_id_of: Callable = Callable()) -> Array:
	var recs: Array = []
	for i in items.size():
		var item: Variant = items[i]
		var cid: Variant = content_id_of.call(item) if content_id_of.is_valid() else 0
		var nid: Variant = node_id_of.call(item) if node_id_of.is_valid() else 0
		recs.append([key_of.call(item), cid, nid, i, item])
	recs.sort_custom(_rec_less)
	var out: Array = []
	for rec in recs:
		out.append(rec[4])
	return out


static func _rec_less(a: Array, b: Array) -> bool:
	for k in 4:
		if a[k] < b[k]:
			return true
		if b[k] < a[k]:
			return false
	return false
