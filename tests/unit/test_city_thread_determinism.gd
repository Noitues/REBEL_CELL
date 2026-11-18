extends GutTest
## Same seed, same city whatever thread builds it. Godot's pow / exp differ in the last bits on a WorkerThreadPool thread, so
## A2 lots built by the async build or the prewarm (a worker) were not bit-identical to a main-thread build: test_city_a2's
## "same seed, byte-identical city" failed whenever a worker had filled the lots cache first (order-dependent). The builder's
## height curve and the terrain's hills and mountains now use DetMath, whose results are bit-identical on every thread; its
## non-finite and out-of-range inputs end (no endless loop) with the IEEE answers.

const SEED := 1
const N := 3000
## DetMath against the engine's functions: relative error bound (a few ULP).
const REL_TOL := 1e-14

var _worker: Dictionary = {}


func _det_ops() -> Dictionary:
	var out := {"pow": [], "exp": [], "ln": []}
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	for i in N:
		var u := rng.randf()
		var p := rng.randf_range(0.2, 4.0)
		out["pow"].append(DetMath.pow_f(u, p))
		out["exp"].append(DetMath.exp_f(rng.randf_range(-30.0, 30.0)))
		out["ln"].append(DetMath.ln_f(rng.randf_range(1e-6, 1e6)))
	return out


func _lots() -> Array:
	var lots: Dictionary = CityA2Builder.lots_for(CityPlan.for_seed(SEED), CityPlan.plan_config(), NeonCity.HQ_LOTS,
		NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	var out: Array = []
	for c: Dictionary in lots["cells"]:
		for e: Dictionary in c["extrusions"]:
			out.append([float(e["h"]), float(e["z0"])])
	return out


func test_det_math_is_bit_identical_on_a_worker_thread() -> void:
	var main := _det_ops()
	var tid := WorkerThreadPool.add_task(func() -> void: _worker = _det_ops())
	WorkerThreadPool.wait_for_task_completion(tid)
	for k: String in main:
		var diffs := 0
		for i in N:
			if main[k][i] != _worker[k][i]:
				diffs += 1
		assert_eq(diffs, 0, "%s: the same bits on the main thread and a worker" % k)


func test_det_math_matches_the_engine_within_a_few_ulp() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in N:
		var u := rng.randf_range(1e-4, 1.0)
		var p := rng.randf_range(0.2, 4.0)
		var x := rng.randf_range(-30.0, 30.0)
		var y := rng.randf_range(1e-6, 1e6)
		assert_almost_eq(DetMath.pow_f(u, p), pow(u, p), absf(pow(u, p)) * REL_TOL, "pow(%s, %s)" % [u, p])
		assert_almost_eq(DetMath.exp_f(x), exp(x), exp(x) * REL_TOL, "exp(%s)" % x)
		assert_almost_eq(DetMath.ln_f(y), log(y), maxf(absf(log(y)), 1.0) * REL_TOL, "ln(%s)" % y)
	assert_eq(DetMath.pow_f(0.0, 2.0), 0.0, "0^p")
	assert_eq(DetMath.pow_f(0.7, 0.0), 1.0, "x^0")
	assert_eq(DetMath.pow_f(1.0, 3.3), 1.0, "1^p")


func test_lots_built_on_a_worker_equal_the_main_thread_build() -> void:
	CityPlan.forget_all()
	var main := _lots()
	CityPlan.forget_all()
	var tid := WorkerThreadPool.add_task(func() -> void: _worker = {"lots": _lots()})
	WorkerThreadPool.wait_for_task_completion(tid)
	var on_worker: Array = _worker["lots"]
	assert_eq(on_worker.size(), main.size(), "same extrusions")
	var diffs := 0
	for i in mini(main.size(), on_worker.size()):
		if main[i] != on_worker[i]:
			diffs += 1
	assert_eq(diffs, 0, "seed %d: every extrusion's height and base the same bits on a worker as on the main thread" % SEED)
	CityPlan.forget_all()


func test_det_math_non_finite_and_out_of_range_inputs() -> void:
	assert_eq(DetMath.ln_f(0.0), -INF, "ln 0")
	assert_eq(DetMath.ln_f(-2.0), -INF, "ln of a negative")
	assert_eq(DetMath.ln_f(INF), INF, "ln INF returns at once")
	assert_true(is_nan(DetMath.ln_f(NAN)), "ln NaN")
	assert_true(is_nan(DetMath.exp_f(NAN)), "exp NaN")
	assert_eq(DetMath.exp_f(INF), INF, "exp INF")
	assert_eq(DetMath.exp_f(800.0), INF, "exp overflows past 709.78")
	assert_eq(DetMath.exp_f(-INF), 0.0, "exp -INF")
	assert_eq(DetMath.exp_f(-800.0), 0.0, "exp underflows")
	assert_eq(DetMath.exp_f(-720.0), 0.0, "a subnormal result flushes to 0 (the same on a flush-to-zero thread)")
	assert_almost_eq(DetMath.exp_f(700.0), exp(700.0), exp(700.0) * REL_TOL, "exp near the top stays finite")
	assert_eq(DetMath.pow_f(INF, 2.0), INF, "INF ^ p")
	assert_eq(DetMath.pow_f(INF, -2.0), 0.0, "INF ^ -p")
	assert_eq(DetMath.pow_f(0.5, 5000.0), 0.0, "a tiny power underflows")
	assert_true(is_nan(DetMath.pow_f(NAN, 2.0)), "NaN ^ p")
	assert_true(is_nan(DetMath.pow_f(0.5, NAN)), "x ^ NaN")


func _terrain_arrays() -> Array:
	var p := CityPlan.for_seed(SEED)
	var t := CityA2Terrain.make(p.a2, CityPlan.plan_config(), p.rect, p.terrain._lot_bu)
	return [t.fine, t.coarse]


func test_terrain_built_on_a_worker_equals_the_main_thread_build() -> void:
	var main := _terrain_arrays()
	var tid := WorkerThreadPool.add_task(func() -> void: _worker = {"terrain": _terrain_arrays()})
	WorkerThreadPool.wait_for_task_completion(tid)
	var on_worker: Array = _worker["terrain"]
	assert_gt((main[0] as PackedFloat32Array).size(), 0, "the terrain has fine heights to compare")
	assert_eq(on_worker[0], main[0], "seed %d: the fine heights the same bits on a worker" % SEED)
	assert_eq(on_worker[1], main[1], "seed %d: the coarse heights the same bits on a worker" % SEED)
