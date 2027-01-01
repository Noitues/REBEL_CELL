extends SceneTree
## PERF1 neon bench (headless): builds the city model for --seed (7), runs CityNeonKit.plan on all its buildings and on a
## subset (every 9th building dropped, as a street's hidden set does), prints each run's ms and a hash of the quads, so a speed-up
## can be checked for an identical plan:  godot --headless --path . -s tools/dev/neon_bench.gd -- [--seed=7] [--reps=2]
## The work is in neon_bench_impl.gd, loaded from _process (autoloads are not compiled before an -s script's _init).

var _started := false


func _process(_d: float) -> bool:
	if not _started:
		_started = true
		load("res://tools/dev/neon_bench_impl.gd").new().run(self)
	return false
