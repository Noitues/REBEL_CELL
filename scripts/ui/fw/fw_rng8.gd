class_name FwRng8
extends RefCounted
## FWB6: the art generator's string-keyed stream (fourwedge fw8_lib.js rng8: a murmur-style key hash seeding mulberry32), bit-exact, so
## the wheel SVG port (FwWheelSvg) draws the same tilts, loops and splats as the generator. A view helper, not a rules RNG: it never
## touches game state and takes no RngService stream (the look is a pure function of a fixed key, like the generator's).

var _a: int = 0


## A stream keyed by `key` (the generator's rng8(key)).
static func keyed(key: String) -> FwRng8:
	var h: int = _s32(1779033703 ^ key.length())
	for i in key.length():
		h = imul(h ^ key.unicode_at(i), 3432918353)
		var u: int = _u32(h)
		h = _s32(((u << 13) & 0xFFFFFFFF) | (u >> 19))
	var r := FwRng8.new()
	r._a = _u32(h)
	return r


## The next value in [0, 1), as the generator's closure returns it.
func next() -> float:
	var a: int = _s32(_s32(_a) + 0x6D2B79F5)
	_a = a
	var t: int = imul(a ^ (_u32(a) >> 15), 1 | a)
	t = _s32(t + imul(t ^ (_u32(t) >> 7), 61 | t)) ^ t
	return float(_u32(t ^ (_u32(t) >> 14))) / 4294967296.0


## JavaScript Math.imul: the low 32 bits of a * b as a signed 32-bit integer.
static func imul(a: int, b: int) -> int:
	var ua: int = _u32(a)
	var ub: int = _u32(b)
	var lo: int = (ua & 0xFFFF) * ub
	var hi: int = ((ua >> 16) * ub) & 0xFFFF
	return _s32(lo + (hi << 16))


static func _u32(x: int) -> int:
	return x & 0xFFFFFFFF


static func _s32(x: int) -> int:
	var u: int = x & 0xFFFFFFFF
	return u - 0x100000000 if u >= 0x80000000 else u
