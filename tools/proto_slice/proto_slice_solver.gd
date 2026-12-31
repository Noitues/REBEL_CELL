extends SceneTree
## Puzzle check of slice prototype P2 (brief P_PROTO2 targets). Headless:
##   godot --headless --path . -s res://tools/proto_slice/proto_slice_solver.gd -- --seeds=200 --beam=6 --out=<file.json>
##       (--beam=0: a fast screen, GREEDY / RANDOM only; BEST and the line counts are skipped)
##       [--fight=NAME | --deck=main|guns|shields|tempo]  (the config; --deck = fight 2 with that deck, PROTO2g)
##       [--set=drone_hp=3 --set=deck.gun=5 --set=drone_consumed=0 --set=consistency=swap ...]  (overrides on a copy)
##       [--first=N]  (seeds 1000+N.. ; to split one set of seeds over several processes)
##       [--trace=<seed>]  (prints BEST's whole fight for one seed)
## Plays every seed three ways: BEST (beam search over whole-turn card lines with the draws known: a ceiling, not a
## human), GREEDY (this turn's best line only: HP lost now, then threat left; a careful human with no plan) and RANDOM
## (random legal installs until the energy runs out: a beginner clicking around). On BEST's own turns it enumerates every
## line (installs in any order, deduped by end state) and counts near-ties. Writes the numbers as JSON and prints a summary.

## Ranking only (the final pick is exact HP lost): future HP a drone still alive is worth, per breach, per drone HP left.
const THREAT_PER_HP := 0.5
## Ranking only: worth of one HP of slice left standing after END TURN in a socket a drone is coming at (INNER or OUTER,
## after its step), so lines that keep useful slices rank above lines that waste them.
const SLICE_CREDIT := 0.2
## A line is "near the best" when its score is within this many HP of the best line's.
const NEAR := 1.0
## Turn cap per fight (safety only; a fight still going then counts as lost).
const MAX_TURNS := 30
## The HP the policies play with (a win is judged against the real start HP afterwards, so one run serves every start HP).
const UNCAPPED_HP := 100000

## Consistency moves (PROTO2g): GREEDY does not see the deck's order. It judges a swap or a redraw by its mean value over
## this many shuffles of the cards it can't see (the same shuffles for every option), and a keep over this many draws of
## next turn's hand.
const HIDDEN_SAMPLES := 4
const KEEP_SAMPLES := 3
## GREEDY makes a swap only when it gains at least this much (HP, by its one-turn score), a redraw (once a fight) only
## when it gains this much.
const SWAP_MARGIN := 0.3
## KEEP: at most this many keep variants of one board stay in BEST's beam (the best by rank; keeps the beam bounded).
const KEEP_VARIANTS := 2
const REDRAW_MARGIN := 3.0
## Cached line sets and values are dropped past this many entries (memory bound).
const CACHE_MAX := 4000
## The real memory bound: every cache is dropped once the line and resolve caches hold this many states between them
## (each cached state is a full ProtoSliceState). Counting entries alone let one line set hold hundreds of states, and
## a swap run's GREEDY held 52 724 states (5.8 GB) inside one seed (2026-11-04 crashes). --max-held=N overrides.
const MAX_HELD_STATES := 20000
var max_held := MAX_HELD_STATES
var _held := 0

var cfg: ProtoSliceConfig
var first_seed: int = 0
## lines() and value() caches by state signature (cleared per seed and when full).
var _lines_cache: Dictionary = {}
var _value_cache: Dictionary = {}
## Consistency moves made by GREEDY: count, and turns played (for its use rate).
var greedy_cons_uses := 0
var greedy_cons_turns := 0
var _sample_rng := RandomNumberGenerator.new()
## --memstats: print one MEM line per BEST turn and per seed (memory probe).
var memstats := false


## One MEM line: Godot's static memory (MB) and what the caches hold (entries; states held by the line cache).
func _mem(tag: String) -> void:
	if not memstats:
		return
	var held := 0
	for v in _lines_cache.values():
		held += (v as Dictionary).size()
	print("MEM %s static_mb=%d lines=%d lines_states=%d resolve=%d value=%d" % [tag,
			OS.get_static_memory_usage() / 1048576, _lines_cache.size(), held, _resolve_cache.size(), _value_cache.size()])


## Counts `n` more cached states; past max_held every cache is dropped (memoization only: results are unchanged).
func _hold(n: int) -> void:
	_held += n
	if _held > max_held:
		_clear_caches()


func _clear_caches() -> void:
	_lines_cache.clear()
	_value_cache.clear()
	_resolve_cache.clear()
	_held = 0


func _init() -> void:
	var args := _args()
	var fight_name := String(args.get("fight", ProtoSliceConfig.DEFAULT_FIGHT))
	if args.has("deck"):
		fight_name = ProtoSliceConfig.deck_fight(String(args.deck))
	cfg = ProtoSliceConfig.load_fight(fight_name).duplicate(true)
	for kv in args.get("set", []):
		_override(String(kv))
	first_seed = int(args.get("first", "0"))
	memstats = args.has("memstats")
	max_held = int(args.get("max-held", str(MAX_HELD_STATES)))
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
	for prefix in ["deck_counts", "card_costs", "slice_hp", "slice_life", "wave_mix", "buff_area"]:
		var short: String = {"deck_counts": "deck.", "card_costs": "cost.", "slice_hp": "hp.", "slice_life": "life.",
				"wave_mix": "mix.", "buff_area": "area."}[prefix]
		if k.begins_with(short):
			var d: Dictionary = (cfg.get(prefix) as Dictionary).duplicate()
			d[k.trim_prefix(short)] = int(v)
			if (prefix == "wave_mix" or prefix == "deck_counts") and int(v) <= 0:
				d.erase(k.trim_prefix(short))
			cfg.set(prefix, d)
			return
	if k.begins_with("type."):
		# type.<kind>=hp,hit
		var types: Dictionary = cfg.drone_types.duplicate(true)
		var hh := v.split(",")
		types[k.trim_prefix("type.")] = {"hp": int(hh[0]), "hit": int(hh[1]) if hh.size() > 1 else 1}
		cfg.drone_types = types
		return
	if k == "drone_steps":
		var p := PackedInt32Array()
		for x in v.split(","):
			p.append(int(x))
		cfg.drone_steps = p
	elif k in ["drone_consumed", "distinct_landing_sectors", "gun_fires_all", "replace_allowed", "slice_holds_card",
			"decoy_absorbs_all"]:
		cfg.set(k, v == "1" or v == "true")
	elif k == "consistency":
		cfg.consistency = "" if v == "none" else v
	else:
		cfg.set(k, int(v))


# ------------------------------------------------------------------------------------------------ lines
## Every distinct end-of-turn state reachable this turn: end_key -> {state, line: [play]}. A line is installs in any
## order, the empty line included. With `cons` (BEST, PROTO2g) a line may start with one consistency move (a swap or a
## redraw: the solver makes them first; BEST sees what they draw, a ceiling) and, for KEEP, end with a keep mark on any
## card left in hand.
func lines(s: ProtoSliceState, cons: bool = false) -> Dictionary:
	var ck := "%s|%s" % [s.solver_key(), cons]
	if _lines_cache.has(ck):
		return _lines_cache[ck]
	var out: Dictionary = {}
	var seen: Dictionary = {}
	# A copy: the cached line set must not hold the caller's state (callers go on to change theirs).
	_dfs(s.copy(false), [], out, seen)
	if cons and (cfg.consistency == "swap" or cfg.consistency == "redraw"):
		for m in ProtoSliceRules.consistency_moves(s, cfg):
			var c := s.copy(false)
			if ProtoSliceRules.apply_consistency(c, cfg, m) != "":
				continue
			_dfs(c, [{"cons": String(m.do), "kind": String(m.kind), "socket": -1}], out, seen)
	if cons and cfg.consistency == "keep":
		for bk in out.keys():
			var st: ProtoSliceState = out[bk].state
			for m in ProtoSliceRules.consistency_moves(st, cfg):
				var c := st.copy(false)
				ProtoSliceRules.apply_consistency(c, cfg, m)
				var l: Array = (out[bk].line as Array).duplicate()
				l.append({"cons": "keep", "kind": String(m.kind), "socket": -1})
				out["%s|keep:%s" % [bk, m.kind]] = {"state": c, "line": l}
	if _lines_cache.size() > CACHE_MAX:
		_clear_caches()
	_lines_cache[ck] = out
	_hold(out.size())
	return out


## Plays `line` on `s` through the rules (a consistency step by its kind; the rest are card plays).
func apply_line(s: ProtoSliceState, line: Array) -> void:
	for p in line:
		if p.has("cons"):
			var hi := ProtoSliceRules.hand_index_of(s, String(p.kind)) if String(p.kind) != "" else -1
			ProtoSliceRules.apply_consistency(s, cfg, {"do": String(p.cons), "hand_index": hi, "kind": String(p.kind)})
		else:
			ProtoSliceRules.install(s, cfg, ProtoSliceRules.hand_index_of(s, p.kind), int(p.socket))


## True when `line` makes a consistency move.
func uses_cons(line: Array) -> bool:
	for p in line:
		if p.has("cons"):
			return true
	return false


## Line search in canonical order (PROTO2g, for speed; the same set of END TURN ends): a board buff (AMP, EXTEND, HARDEN,
## MIRROR) acts at END TURN on the slices standing then, so a line plays its slices (and CHARGE / DRAW) first and its
## board buffs last; a board buff is tried only where a slice stands (on empty sockets it is the same end as not playing
## it), and a slice never goes into a socket this line already filled (that only wastes the first card).
func _dfs(s: ProtoSliceState, line: Array, out: Dictionary, seen: Dictionary) -> void:
	var buffing := false
	var placed: Dictionary = {}
	for p in line:
		if p.has("cons"):
			continue
		var pk := String(p.kind)
		if cfg.is_buff(pk) and cfg.area_of(pk) >= 0:
			buffing = true
		elif not cfg.is_buff(pk):
			placed[int(p.socket)] = true
	var node_key := "%s|%d|%s|%d|%d|%d|%s" % [s.board_key(), s.energy, str(_sorted(s.hand)), s.swaps, s.redraws,
			s.draw_pile.size(), buffing]
	if seen.has(node_key):
		return
	seen[node_key] = true
	var bk := end_key(s)
	if not out.has(bk) or (out[bk].line as Array).size() > line.size():
		out[bk] = {"state": s, "line": line}
	var standing := false
	for k in s.sockets:
		standing = standing or String(k.kind) != ""
	for p in ProtoSliceRules.legal_plays(s, cfg):
		var kind := String(p.kind)
		var board_buff := cfg.is_buff(kind) and cfg.area_of(kind) >= 0
		if buffing and not board_buff:
			continue
		if not cfg.is_buff(kind) and placed.has(int(p.socket)):
			continue
		if board_buff:
			if not standing:
				continue
			var any := false
			for i in ProtoSliceRules.buff_sockets(cfg, {"kind": kind, "socket": int(p.socket)}):
				any = any or String(s.sockets[i].kind) != ""
			if not any:
				continue
		var c := s.copy(false)
		ProtoSliceRules.install(c, cfg, int(p.hand_index), int(p.socket))
		var l := line.duplicate()
		l.append({"kind": p.kind, "socket": int(p.socket)})
		_dfs(c, l, out, seen)


## A line's end state as END TURN will see it: the sockets and drones plus what this turn's buffs do to each standing
## slice (a buff on empty sockets is the same end as not playing it; two buffs with the same effect are one end).
func end_key(s: ProtoSliceState) -> String:
	var parts: PackedStringArray = []
	var fxs := ProtoSliceRules.buff_effects(s, cfg)
	for i in fxs.size():
		var fx: Dictionary = fxs[i]
		if String(fx.kind) == "":
			parts.append("-")
		else:
			parts.append("%s%d/%d/%d/%d/%d" % [String(fx.kind), int(fx.mirror_from), int(fx.amp), int(fx.plus),
					int(fx.bonus), int(fx.extend)])
	var b := s.board_key()
	var key := "%s|%s" % [b.substr(0, b.rfind(";")), ".".join(parts)]
	# PROTO2g: a swap or redraw changes the deck (later hands), so its ends are its own.
	if s.swaps > 0 or s.redraws > 0:
		key += "|%s" % var_to_str([s.draw_pile, s.discard.size(), s.rng_state, s.redraws])
	return key


func _sorted(a: Array) -> Array:
	var b := a.duplicate()
	b.sort()
	return b


## Threat left after END TURN minus the slices still standing (ranking only).
func threat(s: ProtoSliceState) -> float:
	if s.outcome == "lost":
		return 1000.0
	var t := 0.0
	var faced: Dictionary = {}
	for e in s.enemies:
		var kind := ProtoSliceRules.drone_kind(e)
		t += THREAT_PER_HP * cfg.breach_cost * cfg.drone_hit_of(kind) * float(e.hp) / float(cfg.drone_hp_of(kind))
		faced[posmod(int(e.sector) + int(e.step), cfg.sectors)] = true
	for i in s.sockets.size():
		if faced.has(i):
			t -= SLICE_CREDIT * int(s.sockets[i].hp)
	return t


## {lost, after, alive, ev} of resolving `s` (a line's end state) on a copy (cached by signature; read-only results).
func resolve(s: ProtoSliceState) -> Dictionary:
	var sig := s.solver_key()
	if _resolve_cache.has(sig):
		return _resolve_cache[sig]
	var c := s.copy(false)
	var ev := ProtoSliceRules.end_turn(c, cfg)
	var r := {"lost": int(ev.back().hp_lost), "after": c, "ev": ev}
	if _resolve_cache.size() > CACHE_MAX * 8:
		_clear_caches()
	_resolve_cache[sig] = r
	_hold(1)
	return r


var _resolve_cache: Dictionary = {}


## GREEDY's one-turn score of the best line from `s` (HP lost now plus the threat left; no consistency move).
func value(s: ProtoSliceState) -> float:
	var sig := s.solver_key()
	if _value_cache.has(sig):
		return _value_cache[sig]
	var best := INF
	var ls := lines(s)
	for bk in ls:
		var r := resolve(ls[bk].state)
		best = minf(best, float(r.lost) + threat(r.after))
	if _value_cache.size() > CACHE_MAX * 4:
		_value_cache.clear()
	_value_cache[sig] = best
	return best


## A copy of `s` as GREEDY sees it: the deck's order and the reshuffle unknown (the deck shuffled by sample `j`'s own
## rng, the reshuffle state rolled), so what a draw brings is a fair sample, not the real card.
func hidden(s: ProtoSliceState, j: int) -> ProtoSliceState:
	var c := s.copy(false)
	_sample_rng.seed = hash([s.seed, s.turn, s.swaps, s.redraws, j, 7717])
	ProtoSliceRules._shuffle(c.draw_pile, _sample_rng)
	c.rng_state = int(_sample_rng.randi())
	return c


## GREEDY's consistency move at the start of a turn (swap / redraw): the option whose mean value over HIDDEN_SAMPLES
## shuffles beats making none by its margin; at most one a turn (none for a redraw already used). Returns true when made.
func greedy_cons(s: ProtoSliceState) -> bool:
	if cfg.consistency != "swap" and cfg.consistency != "redraw":
		return false
	var moves := ProtoSliceRules.consistency_moves(s, cfg)
	if moves.is_empty():
		return false
	var margin := REDRAW_MARGIN if cfg.consistency == "redraw" else SWAP_MARGIN
	var best_v := value(s) - margin
	var best_m: Dictionary = {}
	var hid: Array = []
	for j in HIDDEN_SAMPLES:
		hid.append(hidden(s, j))
	for m in moves:
		var tot := 0.0
		for h in hid:
			var c := (h as ProtoSliceState).copy(false)
			ProtoSliceRules.apply_consistency(c, cfg, m)
			tot += value(c)
		var e := tot / HIDDEN_SAMPLES
		if e < best_v:
			best_v = e
			best_m = m
	if best_m.is_empty():
		return false
	ProtoSliceRules.apply_consistency(s, cfg, best_m)
	return true


## GREEDY's keep mark after its line (KEEP): the card left in hand whose next turn (END TURN resolved, the rest of next
## hand drawn from the cards it can't see, KEEP_SAMPLES draws) scores best; none when keeping nothing scores as well.
func greedy_keep(s: ProtoSliceState) -> bool:
	if cfg.consistency != "keep":
		return false
	var moves := ProtoSliceRules.consistency_moves(s, cfg)
	if moves.is_empty():
		return false
	var opts: Array = [{}]
	opts.append_array(moves)
	var best_v := INF
	var best_m: Dictionary = {}
	for m in opts:
		var c := s.copy(false)
		if not (m as Dictionary).is_empty():
			ProtoSliceRules.apply_consistency(c, cfg, m)
		ProtoSliceRules.end_turn(c, cfg)
		if c.outcome != "":
			return false
		var kept := 0 if (m as Dictionary).is_empty() else 1
		var tot := 0.0
		for j in KEEP_SAMPLES:
			var n := c.copy(false)
			# Next turn's drawn cards go back unseen; the hand is drawn again from a fair shuffle.
			n.draw_pile.append_array(n.hand.slice(kept))
			n.hand = n.hand.slice(0, kept)
			var h := hidden(n, j)
			ProtoSliceRules._draw_cards(h, cfg.hand_size - h.hand.size())
			tot += value(h)
		var e := tot / KEEP_SAMPLES
		if e < best_v - (0.0 if (m as Dictionary).is_empty() else SWAP_MARGIN):
			best_v = e
			best_m = m
	if best_m.is_empty():
		return false
	ProtoSliceRules.apply_consistency(s, cfg, best_m)
	return true


# ------------------------------------------------------------------------------------------------ policies
## BEST: beam search over whole turns with the draws known. Returns {hp_lost, won, turns: [{state, line}]}.
func play_best(seed: int, beam_w: int) -> Dictionary:
	var start := ProtoSliceRules.fight_from_seed(cfg, seed)
	var beam: Array = [{"state": start, "lost": 0, "path": []}]
	var finished: Array = []
	for t in MAX_TURNS:
		var kids: Array = []
		for node in beam:
			var s: ProtoSliceState = node.state
			var ls := lines(s, true)
			var keys := ls.keys()
			keys.sort()
			for bk in keys:
				var r := resolve(ls[bk].state)
				var after: ProtoSliceState = r.after
				var path: Array = (node.path as Array).duplicate()
				path.append({"state": s, "line": ls[bk].line})
				var kid := {"state": after, "lost": int(node.lost) + int(r.lost), "path": path}
				if after.outcome != "":
					finished.append(kid)
				else:
					kids.append(kid)
		_mem("best seed=%d turn=%d beam=%d kids=%d" % [seed, t, beam.size(), kids.size()])
		if kids.is_empty():
			break
		kids.sort_custom(func(a, b): return _rank(a) < _rank(b))
		beam = []
		var sigs: Dictionary = {}
		# KEEP (PROTO2g): the keep variants of one line rank alike (the score does not read the hand), so beam slots count
		# boards, and up to KEEP_VARIANTS keep variants of a board ride along (BEST sees the next hands at the next turn).
		# The beam MUST stay bounded (at most beam_w x KEEP_VARIANTS nodes): an uncapped variant count grew one seed's
		# beam to 12 GB on 2026-11-04 (the run_solver watchdog killed it).
		var bases: Dictionary = {}
		for k in kids:
			var ks: ProtoSliceState = k.state
			var sig: String = ks.solver_key()
			if sigs.has(sig):
				continue
			var base := "%s|%d|%d" % [ks.board_key(), ks.hp, ks.turn] if cfg.consistency == "keep" else sig
			if not bases.has(base) and bases.size() >= beam_w:
				continue
			if int(bases.get(base, 0)) >= KEEP_VARIANTS:
				continue
			sigs[sig] = true
			bases[base] = int(bases.get(base, 0)) + 1
			beam.append(k)
	if finished.is_empty():
		for k in beam:
			finished.append(k)
	finished.sort_custom(func(a, b): return _final(a) < _final(b))
	var best: Dictionary = finished[0]
	var fs: ProtoSliceState = best.state
	return {"hp_lost": cfg.start_hp - maxi(fs.hp, 0), "won": fs.outcome == "won", "turns": best.path}


func _rank(k: Dictionary) -> float:
	return float(k.lost) + threat(k.state)


func _final(k: Dictionary) -> float:
	var s: ProtoSliceState = k.state
	return (0.0 if s.outcome == "won" else 1000.0) + float(k.lost)


## GREEDY: this turn's best line by HP lost now plus threat left (no knowledge of later draws or waves past the one shown).
## PROTO2g: a swap / redraw first when its mean over unseen shuffles pays (greedy_cons), a keep mark after (greedy_keep).
func greedy_turn(s: ProtoSliceState) -> void:
	greedy_cons_turns += 1
	var used := greedy_cons(s)
	apply_line(s, greedy_line(s))
	used = greedy_keep(s) or used
	greedy_cons_uses += int(used)


## GREEDY's line for this turn (see greedy_turn).
func greedy_line(s: ProtoSliceState) -> Array:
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
	return best_line


## {plug, invest, pre}: installs of `line` on a socket an INNER drone faces at the start of the turn (plug), GUN installs
## on a socket no INNER drone faces (invest) and SHIELD installs there (pre).
func line_kinds(s: ProtoSliceState, line: Array) -> Dictionary:
	var faced: Dictionary = {}
	for e in s.enemies:
		if int(e.ring) == ProtoSliceState.INNER:
			faced[int(e.sector)] = true
	var out := {"plug": 0, "invest": 0, "pre": 0, "buff": 0}
	for p in line:
		if p.has("cons"):
			continue
		if cfg.is_buff(String(p.kind)):
			out.buff += 1
		elif faced.has(int(p.socket)):
			out.plug += 1
		elif String(p.kind) == "gun":
			out.invest += 1
		else:
			out.pre += 1
	return out


## RANDOM: random legal installs (a random card into a random socket) until no card can be played.
func random_turn(s: ProtoSliceState, rng: RandomNumberGenerator) -> void:
	while true:
		var ps := ProtoSliceRules.legal_plays(s, cfg)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		ProtoSliceRules.install(s, cfg, int(p.hand_index), int(p.socket))


## Plays a whole fight with `policy` (a Callable taking the state). Returns {hp_lost, won, turns, short}.
func play_policy(seed: int, policy: Callable) -> Dictionary:
	var s := ProtoSliceRules.fight_from_seed(cfg, seed)
	var turns := 0
	var short := 0
	for t in MAX_TURNS:
		if s.outcome != "":
			break
		if short_of_defends(s).short:
			short += 1
		turns += 1
		policy.call(s)
		ProtoSliceRules.end_turn(s, cfg)
	return {"hp_lost": cfg.start_hp - maxi(s.hp, 0), "won": s.outcome == "won", "turns": turns, "short": short}


# ------------------------------------------------------------------------------------------------ measures
## Dead hand at the start of a turn (PROTO2e): {no_slice: no slice card the hand can afford, dead: that, and no buff in
## hand can act on anything (no slice stands on the tower; DRAW and CHARGE always count as playable).}
func dead_hand(s: ProtoSliceState) -> Dictionary:
	var slice := false
	var live_buff := false
	var standing := false
	for k in s.sockets:
		standing = standing or String(k.kind) != ""
	for k in s.hand:
		if cfg.cost_of(k) > s.energy:
			continue
		if not cfg.is_buff(k):
			slice = true
		elif k == "draw" or k == "charge" or standing:
			live_buff = true
	return {"no_slice": not slice, "dead": not slice and not live_buff}


## "Short of defends" at the start of a turn: the hits this END TURN would put on EMPTY sockets if nothing is installed
## (after the guns already standing fire) outnumber the SHIELD cards the hand can afford. {breaches, shields, short,
## short_any (outnumber every card the hand can afford)}.
func short_of_defends(s: ProtoSliceState) -> Dictionary:
	var ev := ProtoSliceRules.preview(s, cfg)
	var breached: Dictionary = {}
	# Cover (PROTO2d): a socket whose hit costs HP or breaks the slice there needs a card to answer it.
	var uncovered: Dictionary = {}
	for e in ev:
		if e.type == "hit" and String(e.kind) == "":
			breached[int(e.socket)] = true
		if e.type == "hit" and (String(e.kind) == "" or bool(e.destroyed)):
			uncovered[int(e.socket)] = true
	var shields := 0
	var cards := 0
	var budget := s.energy
	var hand := s.hand.duplicate()
	hand.sort_custom(func(a, b): return cfg.cost_of(a) < cfg.cost_of(b))
	for k in hand:
		if cfg.cost_of(k) <= budget:
			budget -= cfg.cost_of(k)
			cards += 1
	budget = s.energy
	for k in s.hand:
		if k == "shield" and cfg.cost_of(k) <= budget:
			budget -= cfg.cost_of(k)
			shields += 1
	return {"breaches": breached.size(), "shields": shields, "short": breached.size() > shields,
			"short_any": breached.size() > cards, "short_cover": uncovered.size() > cards}


func run(seeds: int, beam_w: int) -> Dictionary:
	var turns := 0
	var multi := 0
	var forced := 0
	var short := 0
	var short_any := 0
	var drawn: Dictionary = {}
	var played: Dictionary = {}
	for k in ProtoSliceRules.KINDS:
		drawn[k] = 0
		played[k] = 0
	var plays := 0
	var best_tot := 0
	var best_wins := 0
	var best_lost: Array = []
	var greedy_tot := 0
	var greedy_wins := 0
	var greedy_turns := 0
	var greedy_short := 0
	var greedy_all_turns := 0
	var rand_tot := 0
	var rand_wins := 0
	var beats := 0
	var fight_turns := 0
	var rand_lost: Array = []
	var greedy_lost: Array = []
	var invest_turns := 0
	var differ_turns := 0
	var differ3_turns := 0
	var guns_by_turn: Array = [0, 0, 0, 0, 0, 0, 0, 0]
	var turn_count: Array = [0, 0, 0, 0, 0, 0, 0, 0]
	var nontrivial := 0
	var short_cover := 0
	var last3_turns := 0
	var last3_nontrivial := 0
	var dead_turns := 0
	var no_slice_turns := 0
	var buff_turns := 0
	var buff_over_slice := 0
	# HP changes nothing but the end: play with HP out of reach, judge a win against the real start HP afterwards.
	var real_hp := cfg.start_hp
	cfg.start_hp = UNCAPPED_HP
	var rng := RandomNumberGenerator.new()
	var cons_turns := 0
	var no_slice_played := 0
	var lines_tot := 0
	var lines_cons_tot := 0
	greedy_cons_uses = 0
	greedy_cons_turns = 0
	for i in seeds:
		var seed := 1000 + first_seed + i
		_clear_caches()
		_mem("seed_start seed=%d" % seed)
		var gr := play_policy(seed, greedy_turn)
		_mem("greedy_done seed=%d" % seed)
		greedy_tot += int(gr.hp_lost)
		greedy_wins += int(bool(gr.won) and int(gr.hp_lost) < real_hp)
		greedy_lost.append(int(gr.hp_lost))
		greedy_turns += int(gr.turns)
		greedy_short += int(gr.short)
		greedy_all_turns += int(gr.turns)
		rng.seed = seed * 7919
		var rnd := play_policy(seed, func(s: ProtoSliceState) -> void: random_turn(s, rng))
		rand_tot += int(rnd.hp_lost)
		rand_wins += int(bool(rnd.won) and int(rnd.hp_lost) < real_hp)
		rand_lost.append(int(rnd.hp_lost))
		if beam_w <= 0:
			continue
		var best := play_best(seed, beam_w)
		best_tot += int(best.hp_lost)
		best_wins += int(bool(best.won) and int(best.hp_lost) < real_hp)
		best_lost.append(int(best.hp_lost))
		if int(gr.hp_lost) - int(best.hp_lost) >= 2:
			beats += 1
		fight_turns += (best.turns as Array).size()
		var turn_i := 0
		for step in best.turns:
			var last3 := turn_i >= (best.turns as Array).size() - 3
			turn_i += 1
			var s: ProtoSliceState = step.state
			for k in s.hand:
				drawn[k] += 1
			var slices_installed := 0
			for p in step.line:
				if p.has("cons"):
					continue
				played[p.kind] += 1
				plays += 1
				slices_installed += int(not cfg.is_buff(String(p.kind)))
			cons_turns += int(uses_cons(step.line))
			no_slice_played += int(slices_installed == 0)
			lines_tot += lines(s).size()
			lines_cons_tot += lines(s, true).size()
			var bk := line_kinds(s, step.line)
			invest_turns += int(int(bk.invest) > 0)
			var dh := dead_hand(s)
			dead_turns += int(bool(dh.dead))
			no_slice_turns += int(bool(dh.no_slice))
			buff_turns += int(int(bk.buff) > 0)
			var slices_in_hand := 0
			for k in s.hand:
				slices_in_hand += int(not cfg.is_buff(k))
			var slices_played := slices_installed
			buff_over_slice += int(int(bk.buff) > 0 and slices_in_hand > slices_played)
			var gk := line_kinds(s, greedy_line(s))
			differ_turns += int(int(bk.plug) != int(gk.plug) or int(bk.invest) != int(gk.invest))
			differ3_turns += int(int(bk.plug) != int(gk.plug) or int(bk.invest) != int(gk.invest) or int(bk.pre) != int(gk.pre))
			var ti := mini(s.turn - 1, guns_by_turn.size() - 1)
			var gn := 0
			for k in s.sockets:
				gn += int(String(k.kind) == "gun")
			guns_by_turn[ti] += gn
			turn_count[ti] += 1
			var sd := short_of_defends(s)
			short += int(sd.short)
			short_any += int(sd.short_any)
			short_cover += int(sd.short_cover)
			var tie := _ties(s)
			turns += 1
			nontrivial += int(bool(tie.nontrivial))
			if last3:
				last3_turns += 1
				last3_nontrivial += int(bool(tie.nontrivial))
			if tie.near_distinct >= 2:
				multi += 1
			if tie.near_distinct <= 1:
				forced += 1
	var rate: Dictionary = {}
	var share: Dictionary = {}
	for k in ProtoSliceRules.KINDS:
		rate[k] = snappedf(float(played[k]) / maxf(float(drawn[k]), 1.0), 0.001)
		share[k] = snappedf(float(played[k]) / maxf(float(plays), 1.0), 0.001)
	var n := float(seeds)
	cfg.start_hp = real_hp
	var guns_avg: Array = []
	for i in guns_by_turn.size():
		guns_avg.append(snappedf(float(guns_by_turn[i]) / maxf(float(turn_count[i]), 1.0), 0.01))
	for k in rate.keys():
		if int(drawn[k]) == 0:
			rate.erase(k)
			share.erase(k)
	return {
		"consistency": cfg.consistency,
		"share_turns_cons_best": snappedf(float(cons_turns) / maxi(turns, 1), 0.001),
		"share_turns_cons_greedy": snappedf(float(greedy_cons_uses) / maxi(greedy_cons_turns, 1), 0.001),
		"share_turns_no_slice_played_best": snappedf(float(no_slice_played) / maxi(turns, 1), 0.001),
		"lines_per_turn_best": snappedf(float(lines_tot) / maxi(turns, 1), 0.1),
		"lines_per_turn_with_cons_best": snappedf(float(lines_cons_tot) / maxi(turns, 1), 0.1),
		"share_turns_dead_hand_best": snappedf(float(dead_turns) / maxi(turns, 1), 0.001),
		"share_turns_no_slice_card_best": snappedf(float(no_slice_turns) / maxi(turns, 1), 0.001),
		"share_turns_buff_played_best": snappedf(float(buff_turns) / maxi(turns, 1), 0.001),
		"share_turns_buff_over_slice_best": snappedf(float(buff_over_slice) / maxi(turns, 1), 0.001),
		"share_turns_nontrivial_best": snappedf(float(nontrivial) / maxi(turns, 1), 0.001),
		"share_turns_short_of_cover_best": snappedf(float(short_cover) / maxi(turns, 1), 0.001),
		"share_last3_nontrivial_best": snappedf(float(last3_nontrivial) / maxi(last3_turns, 1), 0.001),
		"hp_window": _hp_window(best_lost, greedy_lost, rand_lost),
		"share_turns_gun_invest_best": snappedf(float(invest_turns) / maxi(turns, 1), 0.001),
		"share_turns_plug_invest_differs": snappedf(float(differ_turns) / maxi(turns, 1), 0.001),
		"share_turns_plug_invest_pre_differs": snappedf(float(differ3_turns) / maxi(turns, 1), 0.001),
		"guns_standing_by_turn_best": guns_avg,
		"start_hp_for": {"random_0.60": _hp_for(rand_lost, 0.6), "random_0.85": _hp_for(rand_lost, 0.85),
				"greedy_0.95": _hp_for(greedy_lost, 0.95)},
		"random_lost_sorted": _sorted(rand_lost),
		"greedy_lost_sorted": _sorted(greedy_lost),
		"best_lost_sorted": _sorted(best_lost),
		"last3_turns": last3_turns,
		"seeds": seeds, "beam": beam_w, "turns": turns,
		"best_turns_per_fight": snappedf(float(fight_turns) / n, 0.01),
		"greedy_turns_per_fight": snappedf(float(greedy_turns) / n, 0.01),
		"share_turns_2plus_near_distinct": snappedf(float(multi) / maxi(turns, 1), 0.001),
		"share_turns_forced": snappedf(float(forced) / maxi(turns, 1), 0.001),
		"share_turns_short_of_defends_best": snappedf(float(short) / maxi(turns, 1), 0.001),
		"share_turns_short_of_any_best": snappedf(float(short_any) / maxi(turns, 1), 0.001),
		"share_turns_short_of_defends_greedy": snappedf(float(greedy_short) / maxi(greedy_all_turns, 1), 0.001),
		"play_rate_best": rate, "play_share_best": share,
		"best": {"win_rate": snappedf(best_wins / n, 0.001), "avg_hp_lost": snappedf(best_tot / n, 0.01),
				"max_hp_lost": best_lost.max() if not best_lost.is_empty() else 0},
		"greedy": {"win_rate": snappedf(greedy_wins / n, 0.001), "avg_hp_lost": snappedf(greedy_tot / n, 0.01)},
		"random": {"win_rate": snappedf(rand_wins / n, 0.001), "avg_hp_lost": snappedf(rand_tot / n, 0.01)},
		"best_beats_greedy_avg": snappedf((greedy_tot - best_tot) / n, 0.01) if beam_w > 0 else 0.0,
		"share_fights_best_beats_greedy_by_2": snappedf(beats / n, 0.001),
	}


## The share of these (uncapped) HP losses that a start HP of `hp` survives (a fight is won while HP stays above 0).
func _win_at(losses: Array, hp: int) -> float:
	var n := 0
	for x in losses:
		n += int(int(x) < hp)
	return float(n) / maxf(float(losses.size()), 1.0)


## Fight 2's start-HP window (brief PROTO2d): the start HPs at which GREEDY wins 0.60-0.85, RANDOM <= 0.20 and BEST
## >= 0.95 (BEST skipped at beam 0). {lo, hi (-1 = none), pick (the window's middle, else the HP with GREEDY nearest
## 0.725), at_pick: {best, greedy, random}}.
func _hp_window(best: Array, greedy: Array, rand: Array) -> Dictionary:
	var top := 1
	for arr in [best, greedy, rand]:
		for x in arr:
			top = maxi(top, int(x) + 2)
	var lo := -1
	var hi := -1
	var near_hp := 1
	var near_d := INF
	for h in range(1, top + 1):
		var g := _win_at(greedy, h)
		var ok := g >= 0.6 and g <= 0.85 and _win_at(rand, h) <= 0.2 and (best.is_empty() or _win_at(best, h) >= 0.95)
		if ok:
			if lo < 0:
				lo = h
			hi = h
		if absf(g - 0.725) < near_d:
			near_d = absf(g - 0.725)
			near_hp = h
	var pick := (lo + hi) / 2 if lo > 0 else near_hp
	return {"lo": lo, "hi": hi, "pick": pick, "at_pick": {"best": snappedf(_win_at(best, pick), 0.001),
			"greedy": snappedf(_win_at(greedy, pick), 0.001), "random": snappedf(_win_at(rand, pick), 0.001)}}


## The least start HP at which a share `share` of fights with these (uncapped) HP losses are won.
func _hp_for(losses: Array, share: float) -> int:
	if losses.is_empty():
		return 0
	var l := _sorted(losses)
	return int(l[clampi(ceili(share * l.size()) - 1, 0, l.size() - 1)]) + 1


## Near-ties of one turn: {lines, near_distinct}. A line's score is its HP lost this END TURN plus the threat left;
## "clearly different" = a different set of drones alive (with HP) after END TURN or different slices left standing.
func _ties(s: ProtoSliceState) -> Dictionary:
	var ls := lines(s)
	var scored: Array = []
	var best := INF
	for bk in ls:
		var r := resolve(ls[bk].state)
		var after: ProtoSliceState = r.after
		var sc := float(r.lost) + threat(after)
		best = minf(best, sc)
		var alive: PackedStringArray = []
		for e in after.enemies:
			alive.append("%d:%d" % [e.id, e.hp])
		scored.append({"score": sc, "sig": "%s|%s" % [",".join(alive), after.socket_key()]})
	var near: Dictionary = {}
	var near_lines := 0
	for x in scored:
		if float(x.score) <= best + NEAR:
			near[x.sig] = true
			near_lines += 1
	# Doing nothing: the line with no installs (the board as it stands).
	var r0 := resolve(s)
	var empty_score := float(r0.lost) + threat(r0.after)
	# A non-trivial choice: playing cards beats doing nothing by NEAR or more, and most ways to play them are worse.
	var nontrivial := empty_score - best >= NEAR and float(near_lines) <= 0.5 * float(scored.size())
	return {"lines": ls.size(), "near_distinct": near.size(), "nontrivial": nontrivial}


## Prints BEST's whole fight for `seed`: each turn's board, line and END TURN events (--trace=<seed>).
func trace(seed: int, beam_w: int) -> void:
	var best := play_best(seed, beam_w)
	print("TRACE seed=%d hp_lost=%d won=%s" % [seed, best.hp_lost, best.won])
	for step in best.turns:
		var s: ProtoSliceState = step.state
		print(" turn %d hp %d sockets %s hand %s enemies %s" % [s.turn, s.hp, s.socket_key(), str(s.hand), str(s.enemies)])
		var c := s.copy(false)
		apply_line(c, step.line)
		for p in step.line:
			print("   install %s -> %d" % [p.kind, p.socket])
		for e in ProtoSliceRules.end_turn(c, cfg):
			print("   ev %s" % str(e))


func summary(r: Dictionary) -> String:
	return ("SLICE_SOLVER seeds=%d beam=%d set=%s secs=%.1f | turns/fight best=%.2f greedy=%.2f | 2+near-distinct=%.3f "
			+ "forced=%.3f | short(best)=%.3f short-any=%.3f short(greedy)=%.3f | rate=%s share=%s | best win=%.3f lost=%.2f max=%d | "
			+ "greedy win=%.3f lost=%.2f | rand win=%.3f lost=%.2f | best<greedy by %.2f, by2 share=%.3f | hp for %s"
			+ " | invest=%.3f differs=%.3f guns/turn=%s | nontrivial=%.3f last3=%.3f | hp_window=%s"
			+ " | dead=%.3f noslice=%.3f buffturn=%.3f buff_over_slice=%.3f") % [r.seeds, r.beam,
			str(r.get("overrides", [])), r.get("seconds", 0.0), r.best_turns_per_fight, r.greedy_turns_per_fight,
			r.share_turns_2plus_near_distinct, r.share_turns_forced, r.share_turns_short_of_defends_best,
			r.share_turns_short_of_any_best, r.share_turns_short_of_defends_greedy, str(r.play_rate_best),
			str(r.play_share_best), r.best.win_rate, r.best.avg_hp_lost, r.best.max_hp_lost, r.greedy.win_rate,
			r.greedy.avg_hp_lost, r.random.win_rate, r.random.avg_hp_lost, r.best_beats_greedy_avg,
			r.share_fights_best_beats_greedy_by_2, str(r.start_hp_for), r.share_turns_gun_invest_best,
			r.share_turns_plug_invest_differs, str(r.guns_standing_by_turn_best), r.share_turns_nontrivial_best,
			r.share_last3_nontrivial_best, str(r.hp_window), r.share_turns_dead_hand_best, r.share_turns_no_slice_card_best,
			r.share_turns_buff_played_best, r.share_turns_buff_over_slice_best]
