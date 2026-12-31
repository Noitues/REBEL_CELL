class_name NbHash
extends RefCounted
## NB1: the notebook kit's seeded scatter. A pure integer hash (no RNG stream, no global
## randi / randf): the same (seed, key) always gives the same number, so the same title, cover
## or page lays out the same drips, tags and wobble every run.

const MASK := 0xFFFFFFFF


## A stable seed from a string (the same text always gives the same seed).
static func seed_of(p_text: String) -> int:
	return p_text.hash() & MASK


## A number in 0..1 for (seed, key).
static func unit(p_seed: int, p_key: int) -> float:
	var h: int = (p_seed * 374761393 + p_key * 668265263) & MASK
	h = ((h ^ (h >> 13)) * 1274126177) & MASK
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0


## A number in lo..hi for (seed, key).
static func range_f(p_seed: int, p_key: int, lo: float, hi: float) -> float:
	return lerpf(lo, hi, unit(p_seed, p_key))


## An int in 0..n-1 for (seed, key).
static func index(p_seed: int, p_key: int, n: int) -> int:
	return mini(int(unit(p_seed, p_key) * float(n)), maxi(n - 1, 0))
