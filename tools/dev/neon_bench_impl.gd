extends RefCounted
## PERF1 neon bench (headless): builds the city model for --seed (7), runs CityNeonKit.plan on all its buildings and on a
## subset (every 9th building dropped, as a street's hidden set does), prints each run's ms and a hash of the quads, so a speed-up
## can be checked for an identical plan:  godot --headless --path . -s tools/dev/neon_bench.gd -- [--seed=7] [--reps=2]
## (the work runs from _process: autoloads are not compiled before an -s script's _init).




func run(tree: SceneTree) -> void:
	var seed := 7
	var reps := 2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--reps="):
			reps = int(a.trim_prefix("--reps="))
	var cfg: CityConfig = CityView3D.CONFIG
	var t0 := Time.get_ticks_usec()
	var m := CityModel.build(cfg, seed)
	print("NEONBENCH model %.0f ms prisms=%d" % [(Time.get_ticks_usec() - t0) / 1000.0, m.prisms.size()])
	var plaza_lots: Array = []
	for pz: Dictionary in m.plazas:
		plaza_lots.append(pz["lot"])
	var sub: Array[Dictionary] = []
	for n in m.prisms.size():
		if n % 9 != 4:
			sub.append(m.prisms[n])
	for set_name in ["all", "sub"]:
		var prisms: Array[Dictionary] = m.prisms if set_name == "all" else sub
		for r in reps:
			var t1 := Time.get_ticks_usec()
			var quads := CityNeonKit.plan(cfg, prisms, m.streets, func(l: Vector2) -> float: return m.ground_at(l), seed, plaza_lots, m.crossings, m.fields)
			var ms := (Time.get_ticks_usec() - t1) / 1000.0
			var h := 0
			for q: Dictionary in quads:
				h = hash([h, var_to_str(q)])
			print("NEONBENCH %s plan %.0f ms quads=%d hash=%d" % [set_name, ms, quads.size(), h])
	tree.quit(0)
