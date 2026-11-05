extends SceneTree
## Puzzle check of lane wheel prototype P3. Run ONLY through the guarded launcher (CLAUDE.md "Solver runs"):
##   python tools/run_solver.py --max-par 1 --log <f> --expect-gb 1 -- --path . \
##       -s res://tools/proto_lanewheel/proto_lanewheel_solver.gd -- --fight=easy --seeds=10 --beam=4 --out=<file.json>
##       [--set=start_hp=20 --set=deck.gun=5 --set=cost.gun=2 --set=type.walker=2,3,0 --set=waves=2,2,3 ...]
##       [--first=N] (seeds 1000+N..)  [--trace=<seed>] (prints BEST's whole fight)
## Plays every seed four ways: BEST (beam search over whole turns with the draws known: a ceiling, not a human), GREEDY
## (this turn's best line: HP lost now plus half the HP the standing wheel would let through if nothing more were
## played), BLIND (GREEDY deciding on a board with only columns 1-3 visible: does lookahead matter?) and RANDOM (a
## beginner: half the turns a random wheel step, then random cards until none can be played).
## Memory is bounded by states held, not caches: a turn keeps at most MAX_LINES end states (and visits at most
## MAX_NODES), the beam keeps beam_w states, nothing is kept across turns but the beam.

## Ranking only: weight of the HP the standing wheel would let through afterwards (coast, see coast_loss).
const COAST_W := 0.5
## A line is "near the best" when its score is within this many HP of the best line's.
const NEAR := 1.0
## Turn cap per fight (safety only; a fight still going then counts as lost).
const MAX_TURNS := 40
## Bounds of one turn's line search (states held / visited).
const MAX_LINES := 6000
const MAX_NODES := 30000
## Columns BLIND sees.
const BLIND_COLS := 3
## The HP the policies play with (a win is judged against the real start HP afterwards).
const UNCAPPED_HP := 100000

var cfg: ProtoLaneWheelConfig
var first_seed: int = 0
var capped_turns: int = 0
## --blind=0 skips BLIND, --nontrivial=0 skips the per-turn line census on BEST's turns (the slow passes).
var do_blind: bool = true
var do_nontrivial: bool = true


func _init() -> void:
	var args := _args()
	cfg = ProtoLaneWheelConfig.load_fight(String(args.get("fight", ProtoLaneWheelConfig.DEFAULT_FIGHT))).duplicate(true)
	for kv in args.get("set", []):
		_override(String(kv))
	first_seed = int(args.get("first", "0"))
	do_blind = String(args.get("blind", "1")) != "0"
	do_nontrivial = String(args.get("nontrivial", "1")) != "0"
	var seeds := int(args.get("seeds", "10"))
	var beam := int(args.get("beam", "4"))
	if args.has("trace"):
		trace(int(args.trace), beam)
		quit(0)
		return
	var t0 := Time.get_ticks_msec()
	var report := run(seeds, beam)
	report["fight"] = String(args.get("fight", ProtoLaneWheelConfig.DEFAULT_FIGHT))
	report["overrides"] = args.get("set", [])
	report["seconds"] = (Time.get_ticks_msec() - t0) / 1000.0
	print(summary(report))
	var out_path := String(args.get("out", ""))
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
		if k == "set":
			out["set"].append(s.substr(eq + 1))
		else:
			out[k] = s.substr(eq + 1)
	return out


func _override(kv: String) -> void:
	var eq := kv.find("=")
	var k := kv.substr(0, eq)
	var v := kv.substr(eq + 1)
	for pair in [["deck.", "deck_counts"], ["cost.", "card_costs"], ["hp.", "slice_hp"], ["mix.", "kind_weights"]]:
		if k.begins_with(pair[0]):
			var d: Dictionary = (cfg.get(pair[1]) as Dictionary).duplicate()
			d[k.trim_prefix(pair[0])] = int(v)
			if pair[1] in ["deck_counts", "kind_weights"] and int(v) <= 0:
				d.erase(k.trim_prefix(pair[0]))
			cfg.set(pair[1], d)
			return
	if k.begins_with("type."):
		# type.<kind>=hp,hit,drift
		var types: Dictionary = cfg.enemy_types.duplicate(true)
		var p := v.split(",")
		types[k.trim_prefix("type.")] = {"hp": int(p[0]), "hit": int(p[1]), "drift": int(p[2]) if p.size() > 2 else 0}
		cfg.enemy_types = types
		return
	if k == "waves":
		var w := PackedInt32Array()
		for x in v.split(","):
			w.append(int(x))
		cfg.wave_sizes = w
		return
	cfg.set(k, int(v))


# ------------------------------------------------------------------------------------------------ lines
## Every distinct end-of-turn board reachable this turn: board_key -> {state, line: {rot, plays: [{kind, target}]}}.
## A wheel turn and cards commute (cards target lanes), so the turn is taken first, then cards in any order.
func lines(s: ProtoLaneWheelState) -> Dictionary:
	var out: Dictionary = {}
	var seen: Dictionary = {}
	var half := cfg.lanes / 2
	for r in range(-half + 1, half + 1):
		var c := s.copy(false)
		var ok := true
		for i in absi(r):
			if ProtoLaneWheelRules.rotate(c, cfg, signi(r)) != "":
				ok = false
				break
		if not ok:
			continue
		c.undo_stack = []
		_dfs(c, {"rot": r, "plays": []}, out, seen)
	return out


func _dfs(s: ProtoLaneWheelState, line: Dictionary, out: Dictionary, seen: Dictionary) -> void:
	if seen.size() >= MAX_NODES or out.size() >= MAX_LINES:
		return
	var hk := s.hand.duplicate()
	hk.sort()
	var node_key := "%s|%d|%s" % [s.board_key(), s.energy, str(hk)]
	if seen.has(node_key):
		return
	seen[node_key] = true
	var bk := s.board_key()
	var cost := _line_cost(line)
	if not out.has(bk) or _line_cost(out[bk].line) > cost:
		out[bk] = {"state": s, "line": line}
	for p in ProtoLaneWheelRules.legal_plays(s, cfg):
		var c := s.copy(false)
		ProtoLaneWheelRules.play(c, cfg, int(p.hand_index), int(p.target))
		c.undo_stack = []
		var plays: Array = (line.plays as Array).duplicate()
		plays.append({"kind": String(p.kind), "target": int(p.target)})
		_dfs(c, {"rot": int(line.rot), "plays": plays}, out, seen)


## A line's size (fewest cards, then the smallest wheel turn, wins between lines with one end board).
func _line_cost(line: Dictionary) -> int:
	return (line.plays as Array).size() * 10 + absi(int(line.rot))


## Plays `line` on `s` through the rules (a play that does not apply is skipped). Returns the plays that applied.
func apply_line(s: ProtoLaneWheelState, line: Dictionary) -> int:
	for i in absi(int(line.rot)):
		ProtoLaneWheelRules.rotate(s, cfg, signi(int(line.rot)))
	var n := 0
	for p in line.plays:
		var hi := ProtoLaneWheelRules.hand_index_of(s, String(p.kind))
		if hi >= 0 and ProtoLaneWheelRules.play(s, cfg, hi, int(p.target)) == "":
			n += 1
	return n


## HP the board would let through if nothing more were ever played: the enemies on it walk in against the standing
## slices, no new wave (ranking only).
func coast_loss(s: ProtoLaneWheelState) -> int:
	var c := s.copy(false)
	c.next_wave = c.waves.size()
	c.hand = []
	c.draw_pile = []
	c.discard = []
	var lost := 0
	for t in cfg.columns + 1:
		if c.enemies.is_empty() or c.outcome != "":
			break
		lost += int(ProtoLaneWheelRules.end_turn(c, cfg).back().hp_lost)
	return lost


## {lost, after, score} of ending the turn on `s` (a line's end state), on a copy.
func resolve(s: ProtoLaneWheelState) -> Dictionary:
	var c := s.copy(false)
	var lost := int(ProtoLaneWheelRules.end_turn(c, cfg).back().hp_lost)
	return {"lost": lost, "after": c, "score": lost + COAST_W * coast_loss(c)}


## The best line of `s` by score (ties: the earlier key in sorted order). {line, score, lost, scores: [all scores],
## nothing: the do-nothing line's score}.
func best_line(s: ProtoLaneWheelState) -> Dictionary:
	var ls := lines(s)
	var keys: Array = ls.keys()
	keys.sort()
	var best: Dictionary = {}
	var scores: Array = []
	var nothing := INF
	for k in keys:
		var r := resolve(ls[k].state)
		scores.append(float(r.score))
		var line: Dictionary = ls[k].line
		if int(line.rot) == 0 and (line.plays as Array).is_empty():
			nothing = float(r.score)
		if best.is_empty() or float(r.score) < float(best.score) - 0.0001 or (absf(float(r.score) - float(best.score))
				< 0.0001 and _line_cost(line) < _line_cost(best.line)):
			best = {"line": line, "score": float(r.score), "lost": int(r.lost)}
	best["scores"] = scores
	best["nothing"] = nothing
	return best


# ------------------------------------------------------------------------------------------------ policies
func _fresh(seed: int) -> ProtoLaneWheelState:
	var s := ProtoLaneWheelRules.fight_from_seed(cfg, 1000 + seed)
	s.hp = UNCAPPED_HP
	return s


## GREEDY on one turn.
func greedy_turn(s: ProtoLaneWheelState) -> Dictionary:
	var b := best_line(s)
	apply_line(s, b.line)
	return b.line


## BLIND on one turn: GREEDY's pick on a copy with only columns 1..BLIND_COLS visible and no next wave, played on the
## real board.
func blind_turn(s: ProtoLaneWheelState) -> Dictionary:
	var m := s.copy(false)
	m.enemies = m.enemies.filter(func(e): return int(e.col) <= BLIND_COLS)
	m.next_wave = m.waves.size()
	var b := best_line(m)
	apply_line(s, b.line)
	return b.line


## RANDOM on one turn.
func random_turn(s: ProtoLaneWheelState, rng: RandomNumberGenerator) -> Dictionary:
	var rot := 0
	if rng.randi_range(0, 1) == 1:
		rot = [ProtoLaneWheelRules.UP, ProtoLaneWheelRules.DOWN][rng.randi_range(0, 1)]
		ProtoLaneWheelRules.rotate(s, cfg, rot)
	var plays: Array = []
	for k in 10:
		var ps := ProtoLaneWheelRules.legal_plays(s, cfg)
		if ps.is_empty():
			break
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		ProtoLaneWheelRules.play(s, cfg, int(p.hand_index), int(p.target))
		plays.append({"kind": String(p.kind), "target": int(p.target)})
	return {"rot": rot, "plays": plays}


## Plays a whole fight with `policy` (a Callable taking the state, returning its line). {hp_lost, turns, lines}.
func play_policy(seed: int, policy: Callable) -> Dictionary:
	var s := _fresh(seed)
	var ls: Array = []
	while s.outcome == "" and s.turn <= MAX_TURNS:
		ls.append({"hand": s.hand.duplicate(), "line": policy.call(s)})
		ProtoLaneWheelRules.end_turn(s, cfg)
	if s.outcome == "":
		capped_turns += 1
	return {"hp_lost": UNCAPPED_HP - s.hp, "turns": s.turn, "lines": ls}


## BEST: beam search over whole turns with the draws known. {hp_lost, turns: [{state (turn start), line}]}.
func play_best(seed: int, beam_w: int) -> Dictionary:
	var beam: Array = [{"state": _fresh(seed), "lost": 0, "hist": []}]
	var done: Array = []
	for t in MAX_TURNS:
		var cands: Array = []
		for b in beam:
			var s: ProtoLaneWheelState = b.state
			var ls := lines(s)
			var keys: Array = ls.keys()
			keys.sort()
			for k in keys:
				var r := resolve(ls[k].state)
				var after: ProtoLaneWheelState = r.after
				var hist: Array = (b.hist as Array).duplicate()
				hist.append({"state": s, "line": ls[k].line})
				var lost := int(b.lost) + int(r.lost)
				# resolve's score already holds the coast term: reuse it (one coast per line, not two).
				var c := {"state": after, "lost": lost, "hist": hist, "rank": lost + float(r.score) - int(r.lost)}
				if after.outcome != "":
					done.append(c)
				else:
					cands.append(c)
		if cands.is_empty():
			break
		cands.sort_custom(func(a, b): return float(a.rank) < float(b.rank))
		beam = []
		var keys_kept: Dictionary = {}
		for c in cands:
			var st: ProtoLaneWheelState = c.state
			var key := st.board_key() + str(st.hand) + str(st.draw_pile.size())
			if keys_kept.has(key):
				continue
			keys_kept[key] = true
			beam.append(c)
			if beam.size() >= beam_w:
				break
	if done.is_empty():
		capped_turns += 1
		done = beam
	done.sort_custom(func(a, b): return int(a.lost) < int(b.lost))
	return {"hp_lost": int(done[0].lost), "turns": done[0].hist}


# ------------------------------------------------------------------------------------------------ the run
func run(seeds: int, beam_w: int) -> Dictionary:
	var best: Array = []
	var greedy: Array = []
	var blind: Array = []
	var rand: Array = []
	var rot_turns := 0
	var turns_total := 0
	var rot_hist: Dictionary = {}
	var in_hand: Dictionary = {}
	var played: Dictionary = {}
	var nontrivial := 0
	var nontrivial_last3 := 0
	var last3 := 0
	var agree := 0
	var lens: Array = []
	var g_in_hand: Dictionary = {}
	var g_played: Dictionary = {}
	var g_turns := 0
	var g_dead := 0
	for sd in range(first_seed, first_seed + seeds):
		var g := play_policy(sd, greedy_turn)
		greedy.append(int(g.hp_lost))
		for tn in g.lines:
			g_turns += 1
			if not (tn.hand as Array).any(func(k): return ProtoLaneWheelConfig.SLICE_KINDS.has(String(k))):
				g_dead += 1
			for k in tn.hand:
				g_in_hand[k] = int(g_in_hand.get(k, 0)) + 1
			for p in tn.line.plays:
				g_played[String(p.kind)] = int(g_played.get(String(p.kind), 0)) + 1
		if do_blind:
			blind.append(int(play_policy(sd, blind_turn).hp_lost))
		var rng := RandomNumberGenerator.new()
		rng.seed = 9000 + sd
		rand.append(int(play_policy(sd, func(s): return random_turn(s, rng)).hp_lost))
		if beam_w <= 0:
			continue
		var b := play_best(sd, beam_w)
		best.append(int(b.hp_lost))
		var ts: Array = b.turns
		lens.append(ts.size())
		for i in ts.size():
			var tn: Dictionary = ts[i]
			var s: ProtoLaneWheelState = tn.state
			var line: Dictionary = tn.line
			turns_total += 1
			var r := int(line.rot)
			rot_hist[str(r)] = int(rot_hist.get(str(r), 0)) + 1
			if r != 0:
				rot_turns += 1
			for k in s.hand:
				in_hand[k] = int(in_hand.get(k, 0)) + 1
			for p in line.plays:
				played[String(p.kind)] = int(played.get(String(p.kind), 0)) + 1
			if not do_nontrivial:
				continue
			var bl := best_line(s)
			var near := (bl.scores as Array).filter(func(x): return float(x) <= float(bl.score) + NEAR).size()
			var nt := float(bl.nothing) - float(bl.score) >= NEAR and near * 4 <= (bl.scores as Array).size()
			if nt:
				nontrivial += 1
			if i >= ts.size() - 3:
				last3 += 1
				if nt:
					nontrivial_last3 += 1
			if str(bl.line) == str(line):
				agree += 1
	var rep := {"seeds": seeds, "beam": beam_w, "start_hp": cfg.start_hp,
			"greedy": _stats(greedy), "random": _stats(rand), "capped_fights": capped_turns}
	if do_blind:
		rep["blind"] = _stats(blind)
	var g_rates: Dictionary = {}
	for k in g_in_hand:
		g_rates[k] = snappedf(float(g_played.get(k, 0)) / float(g_in_hand[k]), 0.01)
	rep["greedy_play_rate_when_in_hand"] = g_rates
	rep["greedy_dead_hand_share"] = snappedf(float(g_dead) / maxf(g_turns, 1), 0.01)
	if beam_w > 0:
		var rates: Dictionary = {}
		for k in in_hand:
			rates[k] = snappedf(float(played.get(k, 0)) / float(in_hand[k]), 0.01)
		rep["best"] = _stats(best)
		rep["best_turns_mean"] = _mean(lens)
		rep["rot_share"] = snappedf(float(rot_turns) / maxf(turns_total, 1), 0.01)
		rep["rot_hist"] = rot_hist
		rep["play_rate_when_in_hand"] = rates
		rep["nontrivial_share"] = snappedf(float(nontrivial) / maxf(turns_total, 1), 0.01)
		rep["nontrivial_last3"] = snappedf(float(nontrivial_last3) / maxf(last3, 1), 0.01)
		rep["greedy_agrees_with_best"] = snappedf(float(agree) / maxf(turns_total, 1), 0.01)
	return rep


func _mean(a: Array) -> float:
	var t := 0.0
	for x in a:
		t += float(x)
	return t / maxf(a.size(), 1)


func _stats(losses: Array) -> Dictionary:
	var m := _mean(losses)
	var v := 0.0
	for x in losses:
		v += (float(x) - m) * (float(x) - m)
	var wins := losses.filter(func(x): return int(x) < cfg.start_hp).size()
	return {"win": snappedf(float(wins) / maxf(losses.size(), 1), 0.01), "lost_mean": snappedf(m, 0.1),
			"lost_sd": snappedf(sqrt(v / maxf(losses.size(), 1)), 0.1), "losses": losses}


func summary(r: Dictionary) -> String:
	var out := "lanewheel %s seeds=%d beam=%d hp=%d %s (%.0f s)\n" % [r.fight, r.seeds, r.beam, r.start_hp,
			str(r.overrides), float(r.seconds)]
	for k in ["best", "greedy", "blind", "random"]:
		if r.has(k):
			out += "  %-6s win %.2f  lost %.1f (sd %.1f)  %s\n" % [k, float(r[k].win), float(r[k].lost_mean),
					float(r[k].lost_sd), str(r[k].losses)]
	out += "  greedy play_rate %s  dead hands %.2f\n" % [str(r.greedy_play_rate_when_in_hand),
			float(r.greedy_dead_hand_share)]
	if r.has("rot_share"):
		out += "  rot_share %.2f %s  play_rate %s\n  nontrivial %.2f (last3 %.2f)  greedy==best %.2f  turns %.1f  capped %d\n" % [
				float(r.rot_share), str(r.rot_hist), str(r.play_rate_when_in_hand), float(r.nontrivial_share),
				float(r.nontrivial_last3), float(r.greedy_agrees_with_best), float(r.best_turns_mean), int(r.capped_fights)]
	return out


## Prints BEST's whole fight for `seed`.
func trace(seed: int, beam_w: int) -> void:
	var b := play_best(seed, beam_w)
	print("seed %d BEST lost %d" % [seed, int(b.hp_lost)])
	for tn in b.turns:
		var s: ProtoLaneWheelState = tn.state
		var es: Array = s.enemies.map(func(e): return "%s%d@%d,%d" % [String(e.kind).substr(0, 1), int(e.hp),
				int(e.lane), int(e.col)])
		print("T%d hand %s socks %s | %s" % [s.turn, str(s.hand), s.board_key().split("|")[0], " ".join(es)])
		print("    line %s" % str(tn.line))
