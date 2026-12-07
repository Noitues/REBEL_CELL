class_name FwRng
extends RefCounted
## The four-wedge export's random generator (32-bit, one stream per fight): the goldens pin its exact sequence, so it is the
## engine's own and not an RngService stream. Every number of it comes from FwConfigData (rng_seed_mul, rng_step). The stream
## is a value (`state`, a signed 32-bit int), so a copy of a fight copies its stream and a seeded replay is exact.

const WORD: int = 0x100000000
const HALF: int = 0x80000000
const MASK: int = 0xFFFFFFFF
## The generator's fixed mixing constants (the export's `rnd`): xor-shift widths and the two odd multipliers' "or" words.
const SHIFT_A: int = 15
const SHIFT_B: int = 7
const SHIFT_C: int = 14
const OR_A: int = 1
const OR_B: int = 61

var state: int = 0
var step: int = 0


## A stream seeded as the export seeds a fight: state = (seed * seed_mul) as int32.
static func seeded(seed: int, cfg: FwConfigData) -> FwRng:
	var r := FwRng.new()
	r.step = cfg.rng_step
	r.state = _signed(_imul(seed, cfg.rng_seed_mul))
	return r


## A stream continuing from a recorded signed state.
static func from_state(state_value: int, cfg: FwConfigData) -> FwRng:
	var r := FwRng.new()
	r.step = cfg.rng_step
	r.state = state_value
	return r


## The next float in [0, 1).
func next_float() -> float:
	state = _signed((state + step) & MASK)
	var t: int = state & MASK
	t = _imul(t ^ (t >> SHIFT_A), t | OR_A)
	t = (t ^ ((t + _imul(t ^ (t >> SHIFT_B), t | OR_B)) & MASK)) & MASK
	return float((t ^ (t >> SHIFT_C)) & MASK) / float(WORD)


## The next whole number in [0, n).
func next_int(n: int) -> int:
	return int(floor(next_float() * float(n)))


## Fisher-Yates from the end, one draw per swap, in place; returns `a`.
func shuffle(a: Array) -> Array:
	var i: int = a.size() - 1
	while i > 0:
		var j: int = int(floor(next_float() * float(i + 1)))
		var x: Variant = a[i]
		a[i] = a[j]
		a[j] = x
		i -= 1
	return a


static func _imul(a: int, b: int) -> int:
	return ((a & MASK) * (b & MASK)) & MASK


static func _signed(u: int) -> int:
	u &= MASK
	return u - WORD if u >= HALF else u
