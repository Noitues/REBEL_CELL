extends SceneTree
## Puzzle check of hybrid prototype P4. Run ONLY through the guarded launcher (CLAUDE.md "Solver runs"):
##   python tools/run_solver.py --max-par 1 --expect-gb 1 --log <f> -- --path . \
##       -s res://tools/proto_hybrid/proto_hybrid_solver.gd -- --fight=easy --seeds=8 --beam=3 --out=<file.json>
##       [--deck=main|guns|shields|tempo] [--consistency=swap|keep|none]
##       [--set=slice_life=3 --set=deck.decoy=1 --set=cost.gun=2 --set=type.walker=2,3,0 --set=waves=3,3,4 ...]
##       [--first=N] (seeds 1000+N..)  [--trace=<seed>] (prints BEST's whole fight)  [--samples=N] (GREEDY's hidden
##       draws per consistency option)  [--best=0] (GREEDY / RANDOM only)
## Plays every seed three ways: BEST (beam search over whole turns with the draws known: a ceiling, not a human),
## GREEDY (this turn's best line: HP lost now plus half the HP the board would let through if nothing more were played;
## it decides a swap / keep over draws it can't see) and RANDOM (a beginner: half the turns a random wheel step, random
## cards until none can be played, half the turns a random swap / keep).
## Memory is bounded by states held: a turn's line search keeps at most MAX_LINES end states (and visits at most
## MAX_NODES), each beam node passes at most CAND_PER_NODE candidates on, the beam keeps beam_w boards (KEEP_VARIANTS
## keep variants each); nothing is cached across turns.

## Ranking only: weight of the HP the board would let through afterwards (coast_loss).
const COAST_W := 0.5
## Turn cap per fight (safety only; a fight still going then counts as lost).
const MAX_TURNS := 40
## Bounds of one turn's line search (states held / visited).
const MAX_LINES := 4000
const MAX_NODES := 20000
## Candidates one beam node passes to the next turn (the best by rank).
const CAND_PER_NODE := 24
## KEEP: at most this many keep variants of one board stay in BEST's beam.
const KEEP_VARIANTS := 2
## GREEDY makes a swap / keep mark only when it gains at least this much by its own score (HP).
const CONS_MARGIN := 0.3
## The HP the policies play with (a win is judged against the real start HP afterwards).
const UNCAPPED_HP := 100000
## The solver's card order for canonical lines: energy and draws first, slices before buffs (a buff is only tried on a
## lane a slice already stands in, so slices go first; the end state never depends on the order otherwise).
const ORDER: Array[String] = ["charge", "draw", "gun", "shield", "sweep", "repel", "decoy", "amp", "extend", "harden",
		"mirror"]

var cfg: ProtoHybridConfig
var first_seed: int = 0
var samples: int = 3
var capped := 0
var truncated_turns := 0
var _sample_rng := RandomNumberGenerator.new()


func _init() -> void:
	var args := _args()
	var fight := String(args.get("fight", ProtoHybridConfig.DEFAULT_FIGHT))
	cfg = ProtoHybridConfig.load_fight(fight, String(args.get("deck", "")),
			String(args.get("consistency", ""))).duplicate(true)
	for kv in args.get("set", []):
		_override(String(kv))
	first_seed = int(args.get("first", "0"))
	samples = int(args.get("samples", "3"))
	var seeds := int(args.get("seeds", "8"))
	var beam := int(args.get("beam", "3"))
	if String(args.get("best", "1")) == "0":
		beam = 0
	if args.has("trace"):
		trace(int(args.trace), maxi(beam, 1))
		quit(0)
		return
	var t0 := Time.get_ticks_msec()
	var report := run(seeds, beam)
	report["fight"] = fight
	report["deck"] = String(args.get("deck", cfg.default_deck))
	report["consistency"] = cfg.consistency
	report["overrides"] = args.get("set", [])
	report["seconds"] = (Time.get_ticks_msec() - t0) / 1000.0
	report["peak_static_mb"] = snappedf(OS.get_static_memory_peak_usage() / 1048576.0, 0.1)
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
	for pair in [["deck.", "deck_counts"], ["cost.", "card_costs"], ["hp.", "slice_hp"], ["mix.", "kind_weights"],
			["area.", "buff_area"]]:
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
	var cur: Variant = cfg.get(k)
	if cur is bool:
		cfg.set(k, v != "0" and v != "false")
	elif cur is String:
		cfg.set(k, v)
	else:
		cfg.set(k, int(v))


# ------------------------------------------------------------------------------------------------ lines
## Every distinct end-of-turn board reachable this turn: key -> {state, line: {rot, plays: [{kind, target}]}}. A wheel
## turn and cards commute (cards and buffs target lanes), so the turn is taken first, then cards in canonical order.
## The key holds the hand left only under "keep" (it decides what may stay).
func lines(s: ProtoHybridState) -> Dictionary:
	var out: Dictionary = {}
	var seen: Dictionary = {}
	# Smallest wheel turns first: an end board reached with no turn (or a smaller one) is credited to it, so a turn of an
	# empty or symmetric wheel never counts as a wheel turn.
	var half := cfg.lanes / 2
	var rots: Array = range(-half + 1, half + 1)
	rots.sort_custom(func(x, y): return absi(x) < absi(y) or (absi(x) == absi(y) and x < y))
	for r in rots:
		var c := s.copy(false)
		var ok := true
		for i in absi(r):
			if ProtoHybridRules.rotate(c, cfg, signi(r)) != "":
				ok = false
				break
		if not ok:
			continue
		c.undo_stack = []
		_dfs(c, {"rot": r, "plays": []}, -1, out, seen)
	if seen.size() >= MAX_NODES or out.size() >= MAX_LINES:
		truncated_turns += 1
	return out


func _end_key(s: ProtoHybridState) -> String:
	if cfg.consistency == "keep":
		var h := s.hand.duplicate()
		h.sort()
		return player_key(s) + "|" + str(h)
	return player_key(s)


## The player's side of the board (sockets and this turn's buffs): within one turn's line search the enemies never
## change (no card moves them), so this key tells end boards apart at a fraction of board_key's cost.
func player_key(s: ProtoHybridState) -> String:
	var parts: PackedStringArray = []
	for k in s.sockets:
		parts.append("%s%d.%d" % [String(k.kind), int(k.hp), int(k.life)] if String(k.kind) != "" else "-")
	var bs: Array = s.buffs.map(func(b): return "%s%d" % [String(b.kind), int(b.lane)])
	bs.sort()
	return ",".join(parts) + "|" + ",".join(bs)


func _dfs(s: ProtoHybridState, line: Dictionary, last: int, out: Dictionary, seen: Dictionary) -> void:
	if seen.size() >= MAX_NODES or out.size() >= MAX_LINES:
		return
	var hk := s.hand.duplicate()
	hk.sort()
	var node_key := "%s|%d|%s|%d" % [player_key(s), s.energy, str(hk), last]
	if seen.has(node_key):
		return
	seen[node_key] = true
	var ek := _end_key(s)
	if not out.has(ek) or _line_cost(out[ek].line) > _line_cost(line):
		out[ek] = {"state": s, "line": line}
	for p in ProtoHybridRules.legal_plays(s, cfg):
		var kind := String(p.kind)
		var key := ORDER.find(kind) * 100 + int(p.target) + 1
		if key < last or (key == last and not cfg.is_buff(kind)):
			continue
		if not _useful(s, kind, int(p.target)):
			continue
		var c := s.copy(false)
		ProtoHybridRules.play(c, cfg, int(p.hand_index), int(p.target))
		c.undo_stack = []
		var plays: Array = (line.plays as Array).duplicate()
		plays.append({"kind": kind, "target": int(p.target)})
		_dfs(c, {"rot": int(line.rot), "plays": plays}, key, out, seen)


## Solver pruning only (the rules allow it): a buff whose area holds no slice now does nothing (slices are played before
## buffs in canonical order); CHARGE with nothing left to spend it on is skipped.
func _useful(s: ProtoHybridState, kind: String, target: int) -> bool:
	match kind:
		"amp", "extend", "harden":
			for l in ProtoHybridRules.buff_lanes(cfg, {"kind": kind, "lane": target}):
				if String(s.sockets[l].kind) != "":
					return true
			return false
		"mirror":
			return String(s.sockets[target].kind) != ""
		"charge":
			return s.hand.any(func(k): return String(k) != "charge" and cfg.cost_of(String(k)) > s.energy)
	return true


## A line's size (fewest cards, then the smallest wheel turn, wins between lines with one end board).
func _line_cost(line: Dictionary) -> int:
	return (line.plays as Array).size() * 10 + absi(int(line.rot))


## Plays `line` on `s` through the rules (a play that does not apply is skipped). Returns the plays that applied.
func apply_line(s: ProtoHybridState, line: Dictionary) -> int:
	for i in absi(int(line.rot)):
		ProtoHybridRules.rotate(s, cfg, signi(int(line.rot)))
	var n := 0
	for p in line.plays:
		var hi := ProtoHybridRules.hand_index_of(s, String(p.kind))
		if hi >= 0 and ProtoHybridRules.play(s, cfg, hi, int(p.target)) == "":
			n += 1
	return n


## HP the board would let through if nothing more were played: the enemies on it walk in against the standing slices
## (their lifetimes run out), no new wave; once no slice stands, every enemy left costs its hit (ranking only).
func coast_loss(s: ProtoHybridState) -> int:
	var c := s.copy(false)
	c.next_wave = c.waves.size()
	c.hand = []
	c.draw_pile = []
	c.discard = []
	c.keep = []
	var lost := 0
	for t in cfg.columns + 1:
		if c.enemies.is_empty() or c.outcome != "":
			break
		if not c.sockets.any(func(k): return String(k.kind) != ""):
			break
		lost += int(ProtoHybridRules.end_turn(c, cfg).back().hp_lost)
	if c.outcome == "":
		for e in c.enemies:
			lost += int(cfg.enemy_type(String(e.kind)).hit)
	return lost


## {lost, after, score} of ending the turn on `s` (a line's end state), on a copy.
func resolve(s: ProtoHybridState) -> Dictionary:
	var c := s.copy(false)
	var lost := int(ProtoHybridRules.end_turn(c, cfg).back().hp_lost)
	return {"lost": lost, "after": c, "score": lost + COAST_W * coast_loss(c)}


## The best line of `s` by score (ties: the smaller line, then the earlier key). {line, score, lost, state (its end
## state before END TURN)}.
func best_line(s: ProtoHybridState) -> Dictionary:
	var ls := lines(s)
	var keys: Array = ls.keys()
	keys.sort()
	var best: Dictionary = {}
	for k in keys:
		var r := resolve(ls[k].state)
		var line: Dictionary = ls[k].line
		if best.is_empty() or float(r.score) < float(best.score) - 0.0001 or (absf(float(r.score) - float(best.score))
				< 0.0001 and _line_cost(line) < _line_cost(best.line)):
			best = {"line": line, "score": float(r.score), "lost": int(r.lost), "state": ls[k].state}
	return best


# ------------------------------------------------------------------------------------------------ policies
func _fresh(seed: int) -> ProtoHybridState:
	var s := ProtoHybridRules.fight_from_seed(cfg, 1000 + seed)
	s.hp = UNCAPPED_HP
	return s


## A copy of `s` as GREEDY sees it: the deck's order and the reshuffle unknown (sample `j`'s own shuffle), so what a draw
## brings is a fair sample, not the real card.
func hidden(s: ProtoHybridState, j: int) -> ProtoHybridState:
	var c := s.copy(false)
	_sample_rng.seed = hash([s.seed, s.turn, s.swaps, j, 7717])
	ProtoHybridRules._shuffle(c.draw_pile, _sample_rng)
	c.rng_state = int(_sample_rng.randi())
	return c


## GREEDY's swap at the start of a turn: the card whose swap scores best on average over `samples` unseen draws, when
## it beats keeping the hand by CONS_MARGIN. Returns {kind (swapped, "" = none), best (the best line of the hand kept,
## {} after a swap)}.
func greedy_swap(s: ProtoHybridState) -> Dictionary:
	var b0 := best_line(s)
	if cfg.consistency != "swap":
		return {"kind": "", "best": b0}
	var moves := ProtoHybridRules.consistency_moves(s, cfg)
	if moves.is_empty():
		return {"kind": "", "best": b0}
	var best_v := float(b0.score) - CONS_MARGIN
	var best_m: Dictionary = {}
	# Only a card the best line leaves in hand is worth swapping (a human's "swap the card I can't use"); this keeps
	# GREEDY to a few line searches a turn.
	var unused: Array = (b0.state as ProtoHybridState).hand
	var hid: Array = []
	for j in samples:
		hid.append(hidden(s, j))
	for m in moves:
		if not unused.has(String(m.kind)):
			continue
		var tot := 0.0
		for h in hid:
			var c := (h as ProtoHybridState).copy(false)
			ProtoHybridRules.apply_consistency(c, cfg, m)
			tot += float(best_line(c).score)
		if tot / samples < best_v:
			best_v = tot / samples
			best_m = m
	if best_m.is_empty():
		return {"kind": "", "best": b0}
	ProtoHybridRules.apply_consistency(s, cfg, best_m)
	return {"kind": String(best_m.kind), "best": {}}


## GREEDY's keep mark after its line: the card left in hand whose next turn (END TURN resolved, the rest of next hand
## drawn from unseen cards, `samples` draws) scores best, when it beats keeping nothing by CONS_MARGIN. "" = none.
func greedy_keep(s: ProtoHybridState) -> String:
	if cfg.consistency != "keep":
		return ""
	var moves := ProtoHybridRules.consistency_moves(s, cfg)
	if moves.is_empty():
		return ""
	var opts: Array = [{}]
	opts.append_array(moves)
	var best_v := INF
	var best_m: Dictionary = {}
	for m in opts:
		var c := s.copy(false)
		if not (m as Dictionary).is_empty():
			ProtoHybridRules.apply_consistency(c, cfg, m)
		ProtoHybridRules.end_turn(c, cfg)
		if c.outcome != "":
			return ""
		var kept := 0 if (m as Dictionary).is_empty() else 1
		var tot := 0.0
		for j in samples:
			var n := c.copy(false)
			n.draw_pile.append_array(n.hand.slice(kept))
			n.hand = n.hand.slice(0, kept)
			var h := hidden(n, j)
			ProtoHybridRules._draw_cards(h, cfg.hand_size - h.hand.size())
			tot += float(best_line(h).score)
		var e := tot / samples
		if e < best_v - (0.0 if (m as Dictionary).is_empty() else CONS_MARGIN):
			best_v = e
			best_m = m
	if best_m.is_empty():
		return ""
	ProtoHybridRules.apply_consistency(s, cfg, best_m)
	return String(best_m.kind)


## GREEDY on one turn: a swap first when it pays, the best line, a keep mark after. {rot, plays, cons}.
func greedy_turn(s: ProtoHybridState) -> Dictionary:
	var swr := greedy_swap(s)
	var sw := String(swr.kind)
	var b: Dictionary = swr.best if not (swr.best as Dictionary).is_empty() else best_line(s)
	apply_line(s, b.line)
	var kp := greedy_keep(s)
	return {"rot": int(b.line.rot), "plays": b.line.plays, "cons": sw if sw != "" else kp}


## RANDOM on one turn.
func random_turn(s: ProtoHybridState, rng: RandomNumberGenerator) -> Dictionary:
	var cons := ""
	var ms := ProtoHybridRules.consistency_moves(s, cfg)
	if cfg.consistency == "swap" and not ms.is_empty() and rng.randi_range(0, 1) == 1:
		var m: Dictionary = ms[rng.randi_range(0, ms.size() - 1)]
		ProtoHybridRules.apply_consistency(s, cfg, m)
		cons = String(m.kind)
	var rot := 0
	if rng.randi_range(0, 1) == 1:
		rot = [ProtoHybridRules.UP, ProtoHybridRules.DOWN][rng.randi_range(0, 1)]
		ProtoHybridRules.rotate(s, cfg, rot)
	var plays: Array = []
	for k in 12:
		var ps := ProtoHybridRules.legal_plays(s, cfg)
		if ps.is_empty():
			break
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		ProtoHybridRules.play(s, cfg, int(p.hand_index), int(p.target))
		plays.append({"kind": String(p.kind), "target": int(p.target)})
	ms = ProtoHybridRules.consistency_moves(s, cfg)
	if cfg.consistency == "keep" and not ms.is_empty() and rng.randi_range(0, 1) == 1:
		var m: Dictionary = ms[rng.randi_range(0, ms.size() - 1)]
		ProtoHybridRules.apply_consistency(s, cfg, m)
		cons = String(m.kind)
	return {"rot": rot, "plays": plays, "cons": cons}


## Plays a whole fight with `policy` (a Callable taking the state, returning its line). {hp_lost, turns, lines}.
func play_policy(seed: int, policy: Callable) -> Dictionary:
	var s := _fresh(seed)
	var ls: Array = []
	while s.outcome == "" and s.turn <= MAX_TURNS:
		var hand := s.hand.duplicate()
		ls.append({"hand": hand, "line": policy.call(s)})
		ProtoHybridRules.end_turn(s, cfg)
	if s.outcome == "":
		capped += 1
	return {"hp_lost": UNCAPPED_HP - s.hp, "turns": s.turn, "lines": ls}


## BEST's options at the start of a turn on `s`: no swap, or each swap (the draw known). [{state, cons}].
func _turn_starts(s: ProtoHybridState) -> Array:
	var out: Array = [{"state": s, "cons": ""}]
	if cfg.consistency == "swap":
		for m in ProtoHybridRules.consistency_moves(s, cfg):
			var c := s.copy(false)
			ProtoHybridRules.apply_consistency(c, cfg, m)
			out.append({"state": c, "cons": String(m.kind)})
	return out


## BEST: beam search over whole turns with the draws known. {hp_lost, turns: [{state (turn start), line}]}.
func play_best(seed: int, beam_w: int) -> Dictionary:
	var beam: Array = [{"state": _fresh(seed), "lost": 0, "hist": []}]
	var done: Array = []
	for t in MAX_TURNS:
		var cands: Array = []
		for b in beam:
			var s0: ProtoHybridState = b.state
			var mine: Array = []
			for st in _turn_starts(s0):
				var ls := lines(st.state)
				var keys: Array = ls.keys()
				keys.sort()
				for k in keys:
					var ends: Array = [{"state": ls[k].state, "keep": ""}]
					if cfg.consistency == "keep":
						for m in ProtoHybridRules.consistency_moves(ls[k].state, cfg):
							var kc := (ls[k].state as ProtoHybridState).copy(false)
							ProtoHybridRules.apply_consistency(kc, cfg, m)
							ends.append({"state": kc, "keep": String(m.kind)})
					for en in ends:
						var r := resolve(en.state)
						var after: ProtoHybridState = r.after
						var line: Dictionary = (ls[k].line as Dictionary).duplicate()
						line["cons"] = String(st.cons) if String(st.cons) != "" else String(en.keep)
						var lost := int(b.lost) + int(r.lost)
						mine.append({"state": after, "lost": lost, "parent": b, "turn": {"state": st.state, "line": line},
								"rank": lost + float(r.score) - int(r.lost)})
			mine.sort_custom(func(x, y): return float(x.rank) < float(y.rank))
			for c in mine.slice(0, CAND_PER_NODE * (1 + int(cfg.consistency == "keep"))):
				if (c.state as ProtoHybridState).outcome != "":
					done.append(c)
				else:
					cands.append(c)
		if cands.is_empty():
			break
		cands.sort_custom(func(x, y): return float(x.rank) < float(y.rank))
		beam = []
		var sigs: Dictionary = {}
		var bases: Dictionary = {}
		for c in cands:
			var st: ProtoHybridState = c.state
			var sig := st.board_key() + str(st.hand) + str(st.draw_pile.size()) + str(st.hp)
			if sigs.has(sig):
				continue
			var base := st.board_key() + str(st.hp)
			if not bases.has(base) and bases.size() >= beam_w:
				continue
			if int(bases.get(base, 0)) >= KEEP_VARIANTS:
				continue
			sigs[sig] = true
			bases[base] = int(bases.get(base, 0)) + 1
			beam.append(c)
	if done.is_empty():
		capped += 1
		done = beam
	done.sort_custom(func(x, y): return int(x.lost) < int(y.lost))
	var hist: Array = []
	var node: Variant = done[0]
	while node != null and (node as Dictionary).has("turn"):
		hist.push_front(node.turn)
		node = node.parent
	return {"hp_lost": int(done[0].lost), "turns": hist}


# ------------------------------------------------------------------------------------------------ the run
func _count_turn(acc: Dictionary, hand: Array, line: Dictionary) -> void:
	acc.turns = int(acc.turns) + 1
	var r := int(line.rot)
	acc.rot_hist[str(r)] = int(acc.rot_hist.get(str(r), 0)) + 1
	if r != 0:
		acc.rot_turns = int(acc.rot_turns) + 1
	if not hand.any(func(k): return not cfg.is_buff(String(k))):
		acc.dead = int(acc.dead) + 1
	var seen: Dictionary = {}
	for k in hand:
		if seen.has(k):
			continue
		seen[k] = true
		acc.in_hand[k] = int(acc.in_hand.get(k, 0)) + 1
	var pk: Dictionary = {}
	for p in line.plays:
		pk[String(p.kind)] = true
		acc.cards = int(acc.cards) + 1
		acc.energy_spent = int(acc.energy_spent) + cfg.cost_of(String(p.kind))
	for k in pk:
		acc.played[k] = int(acc.played.get(k, 0)) + 1
	acc.energy_spent = int(acc.energy_spent) + cfg.rotation_cost(r)
	if String(line.get("cons", "")) != "":
		acc.cons = int(acc.cons) + 1


func _acc() -> Dictionary:
	return {"turns": 0, "rot_turns": 0, "rot_hist": {}, "dead": 0, "in_hand": {}, "played": {}, "cons": 0, "cards": 0,
			"energy_spent": 0}


func _acc_report(acc: Dictionary) -> Dictionary:
	var rates: Dictionary = {}
	for k in acc.in_hand:
		rates[k] = snappedf(float(acc.played.get(k, 0)) / float(acc.in_hand[k]), 0.01)
	var n := maxf(float(acc.turns), 1.0)
	return {"turns": acc.turns, "rot_share": snappedf(float(acc.rot_turns) / n, 0.01), "rot_hist": acc.rot_hist,
			"play_rate_when_in_hand": rates, "dead_hand_share": snappedf(float(acc.dead) / n, 0.01),
			"cons_share": snappedf(float(acc.cons) / n, 0.01), "cards_per_turn": snappedf(float(acc.cards) / n, 0.01),
			"energy_per_turn": snappedf(float(acc.energy_spent) / n, 0.01)}


func run(seeds: int, beam_w: int) -> Dictionary:
	var best: Array = []
	var greedy: Array = []
	var rand: Array = []
	var g_acc := _acc()
	var b_acc := _acc()
	var lens: Array = []
	var per_seed_s: Array = []
	for sd in range(first_seed, first_seed + seeds):
		var t0 := Time.get_ticks_msec()
		var g := play_policy(sd, greedy_turn)
		greedy.append(int(g.hp_lost))
		for tn in g.lines:
			_count_turn(g_acc, tn.hand, tn.line)
		var rng := RandomNumberGenerator.new()
		rng.seed = 9000 + sd
		rand.append(int(play_policy(sd, func(s): return random_turn(s, rng)).hp_lost))
		if beam_w > 0:
			var b := play_best(sd, beam_w)
			best.append(int(b.hp_lost))
			lens.append((b.turns as Array).size())
			for tn in b.turns:
				var st: ProtoHybridState = tn.state
				_count_turn(b_acc, st.hand, tn.line)
		per_seed_s.append(snappedf((Time.get_ticks_msec() - t0) / 1000.0, 0.1))
	var rep := {"seeds": seeds, "beam": beam_w, "start_hp": cfg.start_hp, "slice_life": cfg.slice_life,
			"greedy": _stats(greedy), "random": _stats(rand), "capped_fights": capped,
			"truncated_turns": truncated_turns, "greedy_turns": _acc_report(g_acc), "seed_seconds": per_seed_s}
	if beam_w > 0:
		rep["best"] = _stats(best)
		rep["best_turns"] = _acc_report(b_acc)
		rep["best_turns_mean"] = snappedf(_mean(lens), 0.1)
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
	var out := "hybrid %s deck=%s cons=%s life=%d seeds=%d beam=%d hp=%d %s (%.0f s, peak %.0f MB)\n" % [r.fight,
			r.deck, r.consistency, int(r.slice_life), r.seeds, r.beam, r.start_hp, str(r.overrides), float(r.seconds),
			float(r.peak_static_mb)]
	for k in ["best", "greedy", "random"]:
		if r.has(k):
			out += "  %-6s win %.2f  lost %.1f (sd %.1f)  %s\n" % [k, float(r[k].win), float(r[k].lost_mean),
					float(r[k].lost_sd), str(r[k].losses)]
	for k in ["greedy_turns", "best_turns"]:
		if r.has(k):
			var a: Dictionary = r[k]
			out += "  %s: rot %.2f %s cons %.2f dead %.2f cards %.2f energy %.2f\n    play %s\n" % [k,
					float(a.rot_share), str(a.rot_hist), float(a.cons_share), float(a.dead_hand_share),
					float(a.cards_per_turn), float(a.energy_per_turn), str(a.play_rate_when_in_hand)]
	out += "  capped %d truncated turns %d seed s %s\n" % [int(r.capped_fights), int(r.truncated_turns),
			str(r.seed_seconds)]
	return out


## Prints BEST's whole fight for `seed`.
func trace(seed: int, beam_w: int) -> void:
	var b := play_best(seed, beam_w)
	print("seed %d BEST lost %d" % [seed, int(b.hp_lost)])
	for tn in b.turns:
		var s: ProtoHybridState = tn.state
		var es: Array = s.enemies.map(func(e): return "%s%d@%d,%d" % [String(e.kind).substr(0, 1), int(e.hp),
				int(e.lane), int(e.col)])
		print("T%d hand %s socks %s | %s" % [s.turn, str(s.hand), s.board_key().split("|")[0], " ".join(es)])
		print("    line %s" % str(tn.line))
