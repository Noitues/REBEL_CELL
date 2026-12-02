class_name ProtoRng
extends RefCounted
## The prototype's PRNG bit for bit (mulberry32 variant, state advanced before mixing; rng.json,
## PORT_SPEC 5.1). Pure GDScript with explicit 32-bit masks. The state is a JS int32 (signed).
## Streams are plain data: `copy()` gives an independent stream for forecasts, which must never
## advance the real ones. Seed derivations for every stream in rng.json are the static `*_seed`
## functions below (names are rng.json's, snake_case).

const ADD: int = 0x6D2B79F5
const M32: int = 0xFFFFFFFF

## The state as a signed int32 (what the page keeps in `{rng:int32}`).
var state: int = 0


## A stream whose state is `p_state` (ToInt32 applied).
static func from_state(p_state: int) -> ProtoRng:
	var r := ProtoRng.new()
	r.state = ProtoNum.to_int32(p_state)
	return r


## An independent stream with the same state; draws on it leave this one untouched.
func copy() -> ProtoRng:
	return ProtoRng.from_state(state)


func get_state() -> int:
	return state


func set_state(p_state: int) -> void:
	state = ProtoNum.to_int32(p_state)


## Next raw value as uint32 (the numerator before the division by 2^32).
func next_u32() -> int:
	state = ProtoNum.to_int32(state + ADD)
	var t: int = state & M32
	t = ProtoNum.imul(t ^ (t >> 15), t | 1) & M32
	t = (t ^ ((t + (ProtoNum.imul(t ^ (t >> 7), t | 61) & M32)) & M32)) & M32
	return (t ^ (t >> 14)) & M32


## Next float in [0, 1): next_u32() / 2^32 (exact in a double).
func next_float() -> float:
	return float(next_u32()) / ProtoNum.TWO32


## floor(next_float() * n): an int in [0, n).
func next_below(n: int) -> int:
	return int(floorf(next_float() * float(n)))


## Fisher-Yates from the end, in place; returns the same array (page `shuffle`).
func shuffle(a: Array) -> Array:
	var i: int = a.size() - 1
	while i > 0:
		var j: int = next_below(i + 1)
		var tmp: Variant = a[i]
		a[i] = a[j]
		a[j] = tmp
		i -= 1
	return a


## a[floor(next * len)] (page `pick`); one draw. Null on an empty array (the page gets undefined,
## still after the draw).
func pick(a: Array) -> Variant:
	var j: int = next_below(a.size())
	return a[j] if j < a.size() else null


# --- seed derivations (rng.json seed_expr; every result is an int32) ----------------------------

static func campaign_seed(p_seed: int) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(p_seed, 48271) + 12345)


## SY34 (page BOSS_POOL, ENGINE_ORDER AK): the named campaign stream "boss" that picks the HQ boss when the pool has two or more entries
## (the street / uq stream pattern). A pool of one never makes it.
static func boss_pool_seed(p_seed: int) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(p_seed, 0x9E3779B1) ^ ProtoNum.imul(7, 0x85EBCA6B) ^ 0x0B055B05)


static func operatives_seed(p_seed: int) -> int:
	return ProtoNum.imul(p_seed, 0x85EBCA6B) ^ 0x27D4EB2F


static func street_seed(p_seed: int, st: int) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(p_seed, 0x9E3779B1) ^ ProtoNum.imul(st + 1, 0x85EBCA6B) ^ 0x1B873593)


## `(fightSeed*2654435761)|0`: a DOUBLE product (loses low bits above 2^53), then ToInt32.
static func fight_seed(p_fight_seed: int) -> int:
	return ProtoNum.to_int32_f(float(p_fight_seed) * 2654435761.0)


static func fight_spin_seed(p_seed: int, t: int) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(p_seed, 0x2545F491) ^ ProtoNum.imul(t + 1, 0x9E3779B1))


static func fight_escalation_order_seed(p_seed: int) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(p_seed, 0x85EBCA6B) ^ 0x51ED27)


static func unique_roll_seed(campaign_seed_value: int, idx: int) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(campaign_seed_value, 0x9E3779B1) ^ ProtoNum.imul(idx + 1, 0x85EBCA6B) ^ 0x00C0FFEE)


## `raids_so_far` is C.raids.length; its product with 0x27D4EB2F is a plain double product (not imul).
static func raid_source_seed(campaign_seed_value: int, thr: int, raids_so_far: int) -> int:
	var mix: int = ProtoNum.to_int32_f(float(raids_so_far) * float(0x27D4EB2F))
	return ProtoNum.to_int32(ProtoNum.imul(campaign_seed_value, 0x9E3779B1) ^ ProtoNum.imul(thr + 1, 0x85EBCA6B) ^ mix)


static func raid_round_state_seed(p_raid_seed: int) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(p_raid_seed, 0x9E3779B1) ^ 0x2C1B3A)


## `(spec.seed|0)||1`: a zero seed counts as 1. `att` is the layout attempt (0..399).
static func raid_layout_seed(spec_seed: int, att: int) -> int:
	var s: int = ProtoNum.to_int32(spec_seed)
	if s == 0:
		s = 1
	return ProtoNum.to_int32(ProtoNum.imul(s, 0x9E3779B1) ^ ProtoNum.imul(att + 1, 0x85EBCA6B))


## The state IS the XOR (not multiplied).
static func raid_doctrine_pick_seed(p_raid_seed: int) -> int:
	return ProtoNum.to_int32(p_raid_seed ^ 0x3C6EF372)


## fightSeed(C, node) = (imul(C.seed,7919) + st*7907 + (D.seed|0)*613 + n.id*104729 + (streetNo||0)*15485863 + 13)|0
static func fight_seed_of(c_seed: int, st: int, d_seed: int, node_id: int, street_no: int) -> int:
	var sum: float = float(ProtoNum.imul(c_seed, 7919)) + float(st) * 7907.0 \
		+ float(ProtoNum.to_int32(d_seed)) * 613.0 + float(node_id) * 104729.0 \
		+ float(street_no) * 15485863.0 + 13.0
	return ProtoNum.to_int32_f(sum)


## raidSeed(C) = (imul(C.seed,92821) + rctx.seed*68917 + rctx.st*31)|0
static func raid_seed_of(c_seed: int, rctx_seed: int, rctx_st: int) -> int:
	var sum: float = float(ProtoNum.imul(c_seed, 92821)) + float(rctx_seed) * 68917.0 + float(rctx_st) * 31.0
	return ProtoNum.to_int32_f(sum)
