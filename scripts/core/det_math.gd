class_name DetMath
extends RefCounted
## Thread-independent transcendental math for the deterministic core. Godot's `pow` and `exp` give different last bits on a
## WorkerThreadPool thread than on the main thread (Windows build: about 1 call in 3 differs by 1-2 ULP), so a city built on a
## worker (the async build, the prewarm) was not bit-identical to the same seed built on the main thread (test_city_a2 "same
## seed, byte-identical city"). These use only IEEE add, subtract, multiply, divide and exact power-of-two scaling, which round
## the same on every thread. Accurate to a few ULP; not for hot per-frame paths.

const LN2_HI := 0.6931471803691238
const LN2_LO := 1.9082149292705877e-10
const LN2 := 0.6931471805599453
const SQRT2 := 1.4142135623730951
## Series terms: ln's atanh series on [1/sqrt2, sqrt2) (|s| < 0.172) and exp's Taylor series on |r| <= ln2/2.
const LN_TERMS := 14
const EXP_TERMS := 20
## exp's range: over EXP_MAX the result overflows (INF); under EXP_MIN_NORMAL it would be subnormal, flushed to 0.0 so a
## thread with flush-to-zero set cannot differ (the IEEE underflow to 0.0 is at -745.13).
const EXP_MAX := 709.78
const EXP_MIN_NORMAL := -708.39


## x to the power p for x >= 0 (0 ^ p = 0 for p > 0, 1 for p == 0). NaN in, NaN out; INF ^ p = INF for p > 0.
static func pow_f(x: float, p: float) -> float:
	if is_nan(x) or is_nan(p):
		return NAN
	if p == 0.0:
		return 1.0
	if x <= 0.0:
		return 0.0
	if x == 1.0:
		return 1.0
	return exp_f(p * ln_f(x))


## The natural log of x: -INF for x <= 0; a non-finite x (INF, NaN) is returned as is.
static func ln_f(x: float) -> float:
	if is_nan(x) or is_inf(x):
		return x
	if x <= 0.0:
		return -INF
	var m := x
	var e := 0
	while m >= SQRT2:
		m *= 0.5
		e += 1
	while m < SQRT2 * 0.5:
		m *= 2.0
		e -= 1
	var s := (m - 1.0) / (m + 1.0)
	var s2 := s * s
	var term := s
	var sum := 0.0
	for k in LN_TERMS:
		sum += term / float(2 * k + 1)
		term *= s2
	return float(e) * LN2_HI + (2.0 * sum + float(e) * LN2_LO)


## e to the power x: NaN in, NaN out; INF over EXP_MAX (INF too); 0.0 under EXP_MIN_NORMAL (-INF too).
static func exp_f(x: float) -> float:
	if is_nan(x):
		return x
	if x > EXP_MAX:
		return INF
	if x < EXP_MIN_NORMAL:
		return 0.0
	var k := roundi(x / LN2)
	var r := (x - float(k) * LN2_HI) - float(k) * LN2_LO
	var sum := 1.0
	var term := 1.0
	for n in range(1, EXP_TERMS + 1):
		term *= r / float(n)
		sum += term
	while k > 0:
		sum *= 2.0
		k -= 1
	while k < 0:
		sum *= 0.5
		k += 1
	return sum
