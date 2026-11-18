extends GutTest
## Same seed, same city whatever thread builds it. Godot's pow / exp differ in the last bits on a WorkerThreadPool thread, so
## A2 lots built by the async build or the prewarm (a worker) were not bit-identical to a main-thread build: test_city_a2's
## "same seed, byte-identical city" failed whenever a worker had filled the lots cache first (order-dependent). The builder's
## height curve now uses DetMath, whose results are bit-identical on every thread.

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
