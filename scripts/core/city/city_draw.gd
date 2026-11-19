class_name CityDraw
extends RefCounted
## PG4: a tiny seeded draw sequence for one city entity (a block, a parcel): `ArtSeed.derive(city_seed, stream, keys)` is its
## state, every draw advances only this object (splitmix64, ArtSeed's own), so nothing advances another stream and a result never
## depends on iteration order. Pure arithmetic: no global RNG.

var _state: int = 0


## The draw sequence of (`city_seed`, `stream`, `keys`) (ints or strings, as ArtSeed.derive).
static func make(city_seed: int, stream: StringName, keys: Array) -> CityDraw:
	var d := CityDraw.new()
	d._state = ArtSeed.derive(city_seed, String(stream), keys)
	return d


## The next draw in [0, 1).
func u() -> float:
	# ArtSeed.splitmix64 + ArtSeed.uniform inlined (same arithmetic; no array per draw).
	var s := _state + ArtSeed.SM_GAMMA
	_state = s
	var z := (s ^ ((s >> 30) & 0x3FFFFFFFF)) * ArtSeed.SM_MUL1
	z = (z ^ ((z >> 27) & 0x1FFFFFFFFF)) * ArtSeed.SM_MUL2
	z = z ^ ((z >> 31) & 0x1FFFFFFFF)
	return float((z >> 11) & 0x1FFFFFFFFFFFFF) / 9007199254740992.0


## The next draw as an int in [lo, hi] (inclusive).
func range_i(lo: int, hi: int) -> int:
	return lo + mini(int(u() * float(hi - lo + 1)), hi - lo)


## The next standard normal draw (Box-Muller, two uniforms).
func normal() -> float:
	var a := maxf(u(), 1.0e-12)
	var b := u()
	return sqrt(-2.0 * log(a)) * cos(TAU * b)


## The index of the greatest value of `us` (ties: the lowest index); -1 when empty.
static func argmax(us: Array) -> int:
	var best := -1
	for i in us.size():
		if best < 0 or float(us[i]) > float(us[best]):
			best = i
	return best


## Feeds `bytes` to hashing context `ctx` (an empty buffer is skipped: HashingContext refuses it).
static func feed(ctx: HashingContext, bytes: PackedByteArray) -> void:
	if not bytes.is_empty():
		ctx.update(bytes)


## The draw sequence whose state is `ArtSeed.state_close(state)` (a block's prefix state extended by a parcel's keys: PG4p, the same state
## `make` gives for the full key list).
static func from_state(state: int) -> CityDraw:
	var d := CityDraw.new()
	d._state = ArtSeed.state_close(state)
	return d
