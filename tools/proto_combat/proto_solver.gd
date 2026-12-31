extends SceneTree
## Puzzle check of combat prototype P1 (brief P_PROTO1 check 1). Headless:
##   godot --headless --path . -s res://tools/proto_combat/proto_solver.gd -- --seeds=200 --beam=6 --out=<file.json>
##       (--beam=0: a fast screen, GREEDY / BASELINE / RANDOM only; BEST and the line counts are skipped)
##       [--set=drone_hit=3 --set=wave_size=3 ...]  (number overrides on a copy of proto_config.tres, for tuning tries)
## Plays every seed three ways: BEST (beam search over whole-turn card lines with the draws known: a ceiling, not a
## human), BASELINE ("turn so the most GUNs face enemies, then Zap the nearest") and RANDOM (random legal cards until
## none is left). On BEST's own turns it enumerates every line (card orders and targets, deduped by end state) and
## counts near-ties. Writes the numbers as JSON and prints a short summary.

const CONFIG := "res://tools/proto_combat/proto_config.tres"
## Beam ranking only: future HP a drone still alive is worth, per drone HP left (the final pick is exact HP lost).
const THREAT_PER_HP := 0.5
## A line is "near the best" when its score is within this many HP of the best line's.
const NEAR := 1.0
## Turn cap per fight (safety only).
const MAX_TURNS := 40

var cfg: ProtoConfig
## First seed offset (--first=N: seeds 1000+N...; for running one set of seeds in several processes).
var first_seed: int = 0


func _init() -> void:
	var args := _args()
	cfg = (load(CONFIG) as ProtoConfig).duplicate(true)
	for kv in args.get("set", []):
		_override(String(kv))
	first_seed = int(args.get("first", "0"))
	var seeds := int(args.get("seeds", "200"))
	var beam := int(args.get("beam", "6"))
	var out_path := String(args.get("out", ""))
	if args.has("trace"):
		trace(int(args.trace), beam)
		quit(0)
		return
	var t0 := Time.get_ticks_msec()
	var report := run(seeds, beam)
	report["overrides"] = args.get("set", [])
	report["seconds"] = (Time.get_ticks_msec() - t0) / 1000.0
	print(summary(report))
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(report, "  "))
		f.close()
	quit(0)


func _args() -> Dictionary:
	var out: Dictionary = {"set": []}
	for a in OS.get_cmdline_user_args():
		var s := String(a).trim_prefix("--")
		var eq := s.find("=")
		if eq < 0:
			continue
		var k := s.substr(0, eq)
		var v := s.substr(eq + 1)
		if k == "set":
			out["set"].append(v)
		else:
			out[k] = v
	return out


func _override(kv: String) -> void:
	var eq := kv.find("=")
	var k := kv.substr(0, eq)
	var v := kv.substr(eq + 1)
	if k.begins_with("deck."):
		var d: Dictionary = cfg.deck_counts.duplicate()
		d[k.trim_prefix("deck.")] = int(v)
		cfg.deck_counts = d
	elif k.begins_with("card_costs."):
		var c: Dictionary = cfg.card_costs.duplicate()
		c[k.trim_prefix("card_costs.")] = int(v)
		cfg.card_costs = c
	elif k == "tower_layout":
		cfg.tower_layout = PackedStringArray(v.split(",", true))
	elif k == "drone_steps":
		var p := PackedInt32Array()
		for x in v.split(","):
			p.append(int(x))
		cfg.drone_steps = p
	else:
		cfg.set(k, int(v))


# ------------------------------------------------------------------------------------------------ lines
## Every distinct end-of-turn state reachable this turn: board_key -> {state, line: [play]}. A line is cards and tower
## steps in any order (the first step of a turn is free, each further one costs energy), the empty line included.
func lines(s: ProtoState) -> Dictionary:
	var out: Dictionary = {}
	var seen: Dictionary = {}
	_dfs(s, [], out, seen)
	return out


## Plays `line` on `s` through the rules.
func apply_line(s: ProtoState, line: Array) -> void:
	for p in line:
		if p.kind == "turn":
			ProtoRules.turn_tower(s, cfg, int(p.target.dir))
		else:
			ProtoRules.play(s, cfg, ProtoRules.hand_index_of(s, p.kind), p.target)


func _dfs(s: ProtoState, line: Array, out: Dictionary, seen: Dictionary) -> void:
	var node_key := "%s|%d|%d|%s" % [s.board_key(), s.energy, s.turns_made, str(_sorted(s.hand))]
	if seen.has(node_key):
		return
	seen[node_key] = true
	var bk := s.board_key()
	if not out.has(bk) or (out[bk].line as Array).size() > line.size():
		out[bk] = {"state": s, "line": line}
	for p in ProtoRules.legal_plays(s, cfg):
		var c := s.copy(false)
		ProtoRules.play(c, cfg, int(p.hand_index), p.target)
		var l := line.duplicate()
		l.append({"kind": p.kind, "target": p.target})
		_dfs(c, l, out, seen)
	for dir in [-1, 1]:
		var c2 := s.copy(false)
		if ProtoRules.turn_tower(c2, cfg, dir) != "":
			continue
		var l2 := line.duplicate()
		l2.append({"kind": "turn", "target": {"dir": dir}})
		_dfs(c2, l2, out, seen)


func _sorted(a: Array) -> Array:
	var b := a.duplicate()
	b.sort()
	return b


## Threat left on the board after END TURN (beam ranking only).
func threat(s: ProtoState) -> float:
	if s.outcome == "lost":
		return 1000.0
	var t := 0.0
	for e in s.enemies:
		t += THREAT_PER_HP * cfg.drone_hit * float(e.hp) / float(cfg.drone_hp)
	return t


## {lost, after, alive} of resolving `s` (a line's end state) on a copy.
func resolve(s: ProtoState) -> Dictionary:
	var c := s.copy(false)
	var ev := ProtoRules.end_turn(c, cfg)
	var alive: Array = []
	for e in c.enemies:
		alive.append(int(e.id))
	var blocked: Array = []
	for e in ev:
		if e.type == "land" and bool(e.blocked):
			blocked.append(int(e.enemy))
	return {"lost": int(ev.back().hp_lost), "after": c, "alive": alive, "blocked": blocked}


# ------------------------------------------------------------------------------------------------ policies
## BEST: beam search over whole turns with the draws known. Returns {hp_lost, won, turns: [{state, line}]}.
func play_best(seed: int, beam_w: int) -> Dictionary:
	var start := ProtoRules.fight_from_seed(cfg, seed)
	var beam: Array = [{"state": start, "lost": 0, "path": []}]
	var finished: Array = []
	for t in MAX_TURNS:
		var kids: Array = []
		for node in beam:
			var s: ProtoState = node.state
			var ls := lines(s)
			for bk in ls:
				var r := resolve(ls[bk].state)
				var after: ProtoState = r.after
				var path: Array = (node.path as Array).duplicate()
				path.append({"state": s, "line": ls[bk].line})
				var kid := {"state": after, "lost": int(node.lost) + int(r.lost), "path": path}
				if after.outcome != "":
					finished.append(kid)
				else:
					kids.append(kid)
		if kids.is_empty():
			break
		kids.sort_custom(func(a, b): return _rank(a) < _rank(b))
		beam = []
		var keys: Dictionary = {}
		for k in kids:
			var sig: String = (k.state as ProtoState).signature()
			if keys.has(sig):
				continue
			keys[sig] = true
			beam.append(k)
			if beam.size() >= beam_w:
				break
	finished.sort_custom(func(a, b): return _final(a) < _final(b))
	var best: Dictionary = finished[0]
	var fs: ProtoState = best.state
	return {"hp_lost": cfg.start_hp - maxi(fs.hp, 0), "won": fs.outcome == "won", "turns": best.path}


func _rank(k: Dictionary) -> float:
	return float(k.lost) + threat(k.state)


func _final(k: Dictionary) -> float:
	var s: ProtoState = k.state
	return (0.0 if s.outcome == "won" else 1000.0) + float(k.lost) + 0.01 * float((k.path as Array).size())


## BASELINE: use the free turn step to put the most GUNs on enemies (stay put on a tie), then Zap the nearest.
func baseline_turn(s: ProtoState) -> void:
	var best_dir := 0
	var best_n := _guns_on_enemies(s, s.rotation)
	for dir in [-1, 1]:
		var n := _guns_on_enemies(s, posmod(s.rotation + dir, cfg.sectors))
		if n > best_n:
			best_n = n
			best_dir = dir
	if best_dir != 0:
		ProtoRules.turn_tower(s, cfg, best_dir)
	while s.hand.has("zap") and s.energy >= cfg.cost_of("zap") and not s.enemies.is_empty():
		var tgt := _nearest(s)
		ProtoRules.play(s, cfg, ProtoRules.hand_index_of(s, "zap"), {"enemy": int(tgt.id)})


func _guns_on_enemies(s: ProtoState, rot: int) -> int:
	var occupied: Dictionary = {}
	for e in s.enemies:
		occupied[int(e.sector)] = true
	var n := 0
	for slice in cfg.sectors:
		if cfg.tower_layout[slice] == ProtoRules.GUN and occupied.has(posmod(slice + rot, cfg.sectors)):
			n += 1
	return n


func _nearest(s: ProtoState) -> Dictionary:
	var best: Dictionary = {}
	for e in s.enemies:
		if best.is_empty() or int(e.ring) < int(best.ring) or (int(e.ring) == int(best.ring) and int(e.id) < int(best.id)):
			best = e
	return best


## GREEDY: this turn's best line by HP lost now plus threat left (no knowledge of later draws; a skilled human).
func greedy_turn(s: ProtoState) -> void:
	var ls := lines(s)
	var best_line: Array = []
	var best := INF
	var keys := ls.keys()
	keys.sort()
	for bk in keys:
		var r := resolve(ls[bk].state)
		var sc := float(r.lost) + threat(r.after)
		if sc < best:
			best = sc
			best_line = ls[bk].line
	apply_line(s, best_line)


## RANDOM: a random free step (left, right or none), then random legal cards until none is left.
func random_turn(s: ProtoState, rng: RandomNumberGenerator) -> void:
	var step := rng.randi_range(-1, 1)
	if step != 0:
		ProtoRules.turn_tower(s, cfg, step)
	while true:
		var ps := ProtoRules.legal_plays(s, cfg)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		ProtoRules.play(s, cfg, int(p.hand_index), p.target)


## Plays a whole fight with `policy` (a Callable taking the state). Returns {hp_lost, won}.
func play_policy(seed: int, policy: Callable) -> Dictionary:
	var s := ProtoRules.fight_from_seed(cfg, seed)
	for t in MAX_TURNS:
		if s.outcome != "":
			break
		policy.call(s)
		ProtoRules.end_turn(s, cfg)
	return {"hp_lost": cfg.start_hp - maxi(s.hp, 0), "won": s.outcome == "won"}


# ------------------------------------------------------------------------------------------------ the report
func run(seeds: int, beam_w: int) -> Dictionary:
	var turns := 0
	var multi := 0
	var forced := 0
	var flat := 0
	var mattered := 0
	var needed := 0
	var paid := 0
	var kill_m := 0
	var line_counts: Array = []
	var drawn: Dictionary = {}
	var played: Dictionary = {}
	for k in ProtoRules.KINDS:
		drawn[k] = 0
		played[k] = 0
	var best_tot := 0
	var base_tot := 0
	var rand_tot := 0
	var best_wins := 0
	var base_wins := 0
	var rand_wins := 0
	var beats := 0
	var greedy_tot := 0
	var greedy_wins := 0
	var greedy_beats := 0
	var greedy_lost: Array = []
	var fight_turns := 0
	var rng := RandomNumberGenerator.new()
	for i in seeds:
		var seed := 1000 + first_seed + i
		var best := play_best(seed, beam_w) if beam_w > 0 else {"hp_lost": 0, "won": false, "turns": []}
		var base := play_policy(seed, baseline_turn)
		rng.seed = seed * 7919
		var rnd := play_policy(seed, func(s: ProtoState) -> void: random_turn(s, rng))
		best_tot += int(best.hp_lost)
		base_tot += int(base.hp_lost)
		rand_tot += int(rnd.hp_lost)
		best_wins += int(best.won)
		base_wins += int(base.won)
		rand_wins += int(rnd.won)
		var gr := play_policy(seed, greedy_turn)
		greedy_tot += int(gr.hp_lost)
		greedy_lost.append(int(gr.hp_lost))
		greedy_wins += int(gr.won)
		if int(base.hp_lost) - int(gr.hp_lost) >= 2:
			greedy_beats += 1
		if int(base.hp_lost) - int(best.hp_lost) >= 2:
			beats += 1
		fight_turns += (best.turns as Array).size()
		for step in best.turns:
			var s: ProtoState = step.state
			for k in s.hand:
				drawn[k] += 1
			for p in step.line:
				if played.has(p.kind):
					played[p.kind] += 1
			var cs := s.copy(false)
			apply_line(cs, step.line)
			if cs.rotation != s.rotation:
				mattered += 1
			var nturn := 0
			for p in step.line:
				if p.kind == "turn":
					nturn += 1
			if nturn > cfg.free_turns:
				paid += 1
			if _kill_mattered(s, step.line):
				kill_m += 1
			var tie := _ties(s)
			if tie.needs_turn:
				needed += 1
			turns += 1
			line_counts.append(tie.lines)
			if tie.near_distinct >= 2:
				multi += 1
			if tie.near_distinct <= 1:
				forced += 1
			if tie.near_share >= 0.9:
				flat += 1
	var rate: Dictionary = {}
	var flags: Array = []
	for k in ProtoRules.KINDS:
		var r := float(played[k]) / maxf(float(drawn[k]), 1.0)
		rate[k] = snappedf(r, 0.001)
		if r > 0.8 or r < 0.1:
			flags.append(k)
	line_counts.sort()
	var g_mean := float(greedy_tot) / seeds
	var g_var := 0.0
	for x in greedy_lost:
		g_var += (float(x) - g_mean) * (float(x) - g_mean)
	var g_sd := sqrt(g_var / seeds)
	return {
		"seeds": seeds, "beam": beam_w, "turns": turns,
		"avg_turns_per_fight": snappedf(float(fight_turns) / seeds, 0.01),
		"median_lines_per_turn": line_counts[line_counts.size() / 2] if not line_counts.is_empty() else 0,
		"share_turns_2plus_near_distinct": snappedf(float(multi) / maxi(turns, 1), 0.001),
		"share_turns_forced": snappedf(float(forced) / maxi(turns, 1), 0.001),
		"share_turns_turn_mattered": snappedf(float(mattered) / maxi(turns, 1), 0.001),
		"share_turns_turn_needed": snappedf(float(needed) / maxi(turns, 1), 0.001),
		"share_turns_paid_extra_turn": snappedf(float(paid) / maxi(turns, 1), 0.001),
		"share_turns_kill_mattered": snappedf(float(kill_m) / maxi(turns, 1), 0.001),
		"share_turns_flat_90pct_near": snappedf(float(flat) / maxi(turns, 1), 0.001),
		"share_fights_best_beats_baseline_by_2": snappedf(float(beats) / seeds, 0.001),
		"play_rate_best": rate, "play_rate_flags": flags,
		"best": {"win_rate": snappedf(float(best_wins) / seeds, 0.001), "avg_hp_lost": snappedf(float(best_tot) / seeds, 0.01)},
		"baseline": {"win_rate": snappedf(float(base_wins) / seeds, 0.001), "avg_hp_lost": snappedf(float(base_tot) / seeds, 0.01)},
		"random": {"win_rate": snappedf(float(rand_wins) / seeds, 0.001), "avg_hp_lost": snappedf(float(rand_tot) / seeds, 0.01)},
		"skill_spread": snappedf(g_mean - float(best_tot) / seeds, 0.01) if beam_w > 0 else 0.0,
		"greedy": {"win_rate": snappedf(float(greedy_wins) / seeds, 0.001), "avg_hp_lost": snappedf(g_mean, 0.01), "sd_hp_lost": snappedf(g_sd, 0.01),
				"share_fights_beats_baseline_by_2": snappedf(float(greedy_beats) / seeds, 0.001)},
	}


## HP the best next-turn line loses from state `c` (an END TURN result; 1000 when the fight is lost).
func _next_lost(c: ProtoState) -> int:
	if c.outcome == "lost":
		return 1000
	if c.outcome != "":
		return 0
	var best := 1000
	var ls := lines(c)
	for bk in ls:
		best = mini(best, int(resolve(ls[bk].state).lost))
	return best


## kill-mattered: BEST's `line` kills an INNER drone (one standing on INNER at turn start) that a line killing no such
## drone would leave, and that changes the NEXT turn's HP lost.
func _kill_mattered(s: ProtoState, line: Array) -> bool:
	var inner0: Array = []
	for e in s.enemies:
		if int(e.ring) == ProtoState.INNER:
			inner0.append(int(e.id))
	if inner0.is_empty():
		return false
	var cs := s.copy(false)
	apply_line(cs, line)
	var r := resolve(cs)
	var killed := false
	for id in inner0:
		if not (r.alive as Array).has(id):
			killed = true
	if not killed:
		return false
	# The best line that kills none of them (fewest HP lost this turn, then least threat).
	var ls := lines(s)
	var keys := ls.keys()
	keys.sort()
	var alt_after: ProtoState = null
	var alt_score := INF
	for bk in keys:
		var ra := resolve(ls[bk].state)
		var all_alive := true
		for id in inner0:
			if not (ra.alive as Array).has(id):
				all_alive = false
		if not all_alive:
			continue
		var sc := float(ra.lost) + threat(ra.after)
		if sc < alt_score:
			alt_score = sc
			alt_after = ra.after
	if alt_after == null:
		return false
	return _next_lost(alt_after) != _next_lost(r.after)


## Near-ties of one turn: {lines, near_distinct, near_share}. A line's score is its HP lost this END TURN plus the threat
## left; "clearly different" = a different set of drones alive after END TURN or a different set of landings blocked
## (the tower turns for free, so a rotation alone is not a different line).
func _ties(s: ProtoState) -> Dictionary:
	var ls := lines(s)
	var scored: Array = []
	var best := INF
	var best_keep := INF
	for bk in ls:
		var st: ProtoState = ls[bk].state
		var r := resolve(st)
		var sc := float(r.lost) + threat(r.after)
		best = minf(best, sc)
		if st.rotation == s.rotation:
			best_keep = minf(best_keep, sc)
		scored.append({"score": sc, "sig": "%s|%s" % [str(r.alive), str(r.blocked)]})
	var near: Dictionary = {}
	var near_n := 0
	for x in scored:
		if float(x.score) <= best + NEAR:
			near[x.sig] = true
			near_n += 1
	return {"lines": ls.size(), "near_distinct": near.size(), "near_share": float(near_n) / maxf(scored.size(), 1.0),
			"needs_turn": best_keep > best + 0.0001}


## Prints BEST's whole fight for `seed`: each turn's board, line and END TURN events (--trace=<seed>).
func trace(seed: int, beam_w: int) -> void:
	var best := play_best(seed, beam_w)
	print("TRACE seed=%d hp_lost=%d won=%s" % [seed, best.hp_lost, best.won])
	for step in best.turns:
		var s: ProtoState = step.state
		print(" turn %d hp %d rot %d hand %s enemies %s" % [s.turn, s.hp, s.rotation, str(s.hand), str(s.enemies)])
		var c := s.copy(false)
		apply_line(c, step.line)
		for p in step.line:
			print("   play %s %s" % [p.kind, str(p.target)])
		for e in ProtoRules.end_turn(c, cfg):
			print("   ev %s" % str(e))


func summary(r: Dictionary) -> String:
	return ("PROTO_SOLVER seeds=%d beam=%d set=%s secs=%.1f | turns/fight=%.2f lines/turn(med)=%d | 2+near-distinct=%.3f "
			+ "forced=%.3f mattered=%.3f needed=%.3f flat=%.3f | best>base by2=%.3f | paid=%.3f killm=%.3f | play=%s flags=%s | best win=%.3f lost=%.2f | base win=%.3f "
			+ "lost=%.2f | rand win=%.3f lost=%.2f | greedy win=%.3f lost=%.2f sd=%.2f >base=%.3f | skill spread=%.2f") % [r.seeds, r.beam, str(r.get("overrides", [])), r.get("seconds", 0.0),
			r.avg_turns_per_fight, r.median_lines_per_turn, r.share_turns_2plus_near_distinct, r.share_turns_forced,
			r.share_turns_turn_mattered, r.share_turns_turn_needed, r.share_turns_flat_90pct_near, r.share_fights_best_beats_baseline_by_2, r.share_turns_paid_extra_turn, r.share_turns_kill_mattered, str(r.play_rate_best),
			str(r.play_rate_flags), r.best.win_rate, r.best.avg_hp_lost, r.baseline.win_rate, r.baseline.avg_hp_lost,
			r.random.win_rate, r.random.avg_hp_lost, r.greedy.win_rate, r.greedy.avg_hp_lost,
			r.greedy.sd_hp_lost, r.greedy.share_fights_beats_baseline_by_2, r.skill_spread]
