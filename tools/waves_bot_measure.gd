extends SceneTree
## Measures a Waves bot over seeded fights (GDD 2.10):
## `godot --headless --path . -s tools/waves_bot_measure.gd -- POLICY NODE TIER N [ADJ_EVERY [FIRST_SEED [BUGS]]]`
## POLICY greedy | look | novice; NODE router | elite | rack | rack_l4; TIER t1 .. t4 | breach; N fights, seeds FIRST..FIRST+N-1
## (default 1); ADJ_EVERY: the Adjuster is in every ADJ_EVERY-th seed (default 3; 1 = all, 0 = none); BUGS Bug cards in the
## draw pile (default 0). The deck is the shipped 13-card Hold-less Breaker deck.
## Prints the mean HP lost per fight as a share of run HP, wins and turns, and a LOSSES line (seed:adjuster:lost) for
## composing runs offline. Tool, not game code: no unit test.


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var policy: WavesBot.Policy = {"greedy": WavesBot.Policy.GREEDY, "look": WavesBot.Policy.LOOKAHEAD,
		"novice": WavesBot.Policy.NOVICE}[a[0]]
	var rules := WavesRules.load_default(WavesRules.DEFAULT_CLASS_PATH, StringName(a[2]))
	var n := int(a[3])
	var runner := WavesBotRunner.make(rules, policy, StringName(a[1]))
	if a.size() > 4:
		runner.adjuster_every = int(a[4])
	var first: int = int(a[5]) if a.size() > 5 else 1
	if a.size() > 6:
		runner.bugs = int(a[6])
	var t0 := Time.get_ticks_msec()
	var rs := runner.run(WavesBotRunner.seed_range(first, n))
	var wins := 0
	var turns := 0
	var sq := 0.0
	var mean: float = WavesBotRunner.mean_lost(rs)
	var parts := PackedStringArray()
	for r in rs:
		wins += int(r["win"])
		turns += int(r["turns"])
		sq += (float(r["lost"]) - mean) * (float(r["lost"]) - mean)
		parts.append("%d:%d:%d" % [r["seed"], int(r["adj"]), r["lost"]])
	var hp: int = rules.class_data.run_hp
	var sd := sqrt(sq / maxf(1.0, n - 1.0))
	print("RESULT %s %s %s n=%d adj_every=%d seeds %d.. bugs %d: lost %.3f pips (%.2f%% of %d; sd %.2f, se %.2f%%) wins %d%% turns %.2f secs %.1f" % [
		a[0], a[1], a[2], n, runner.adjuster_every, first, runner.bugs, mean, 100.0 * mean / hp, hp, sd,
		100.0 * sd / sqrt(n) / hp, 100 * wins / n, float(turns) / n, (Time.get_ticks_msec() - t0) / 1000.0])
	print("LOSSES ", " ".join(parts))
	quit()
