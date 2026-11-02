class_name WavesBot
extends RefCounted
## The Shifting Waves bots (GDD 2.10 skill tiers): GREEDY (this turn's best line), LOOKAHEAD (lookahead-2: the best
## candidate lines valued by the best line of next turn, hidden sectors guessed) and NOVICE (random card among those whose
## immediate effect beats not playing it). Port of docs/design/v2/waves_e12b/fast.py + _common_K/census.py.
## A bot plays a WavesSession through its public API (forks for planning; no private resolver path). RNG only from the
## passed-in `stream` (the bot's own stream: hidden-sector guesses, lookahead draws, the novice's choices). Every
## number is WavesConfigData's `bot_*` fields. Like the sim's greedy and lookahead, neither uses the SET step.

enum Policy { GREEDY, LOOKAHEAD, NOVICE }

## Float tie epsilon of the sim's comparisons (not a tuning number).
const EPS := 1e-9

var rules: WavesRules
var policy: Policy = Policy.GREEDY
## The last planned turn's expected {taken, dealt, kills} (GREEDY / LOOKAHEAD), for checking the plan on the real board.
var last_expected: Dictionary = {}
## BOT3: a node budget for LOOKAHEAD. 0 (the default) = today's behavior (every candidate is valued). > 0: candidates are valued in
## order (best greedy first) until the next-turn outcomes enumerated for this pick reach the budget (the candidate in progress
## finishes); the best valued so far wins. A count of outcome states, never a clock, so a pick is deterministic.
var look_node_budget: int = 0
## The outcome states the last LOOKAHEAD pick enumerated (a bot-side meter for the budget).
var last_look_nodes: int = 0
var _look_nodes: int = 0
var _stream: RandomNumberGenerator


## A bot of `p_policy` over `p_rules`, drawing from `p_stream`.
static func make(p_rules: WavesRules, p_policy: Policy, p_stream: RandomNumberGenerator) -> WavesBot:
	var b := WavesBot.new()
	b.rules = p_rules
	b.policy = p_policy
	b._stream = p_stream
	return b


## Plays `session` to the fight's end (or the turn cap: the lineup length plus `bot_turn_cap_extra`). Returns the turns
## played.
func play_fight(session: WavesSession) -> int:
	var cap := session.state.lineup.size() + rules.config.bot_turn_cap_extra
	var turns := 0
	while not session.is_over() and turns < cap:
		play_turn(session)
		turns += 1
	return turns


## Plays one whole turn on `session` (the card plays, then END TURN with the next draw) and returns the actions taken.
func play_turn(session: WavesSession) -> Array[WavesAction]:
	if session.is_over():
		return []
	if policy == Policy.NOVICE:
		return _novice_turn(session)
	var pick := _plan(session, true)
	var done: Array[WavesAction] = []
	for a in pick["plan"]:
		if session.is_over():
			break
		if not session.act(a):
			push_warning("WavesBot: a planned action is not legal on the real board")
			break
		done.append(a)
	return done


## The lab's BEST LINE (GDD 2.2): the line this bot would play from `session`'s board now, without playing it.
## Returns {plan: Array[WavesAction] (card plays, then END TURN), taken, dealt, kills, slost} (the line's result on the
## real board: HP lost, damage, kills, slice pips lost). `hidden` plans without seeing unrevealed sectors (as the bot
## plays); false plans on the true lineup. GREEDY and LOOKAHEAD only (a NOVICE has no plan: empty dictionary).
func best_line(session: WavesSession, hidden: bool = true) -> Dictionary:
	if policy == Policy.NOVICE or session.is_over():
		return {}
	var pick := _plan(session, hidden)
	var probe := session.fork()
	for a in pick["plan"]:
		if a.is_end():
			probe.apply_planned(a)
		elif probe.is_legal(a):
			probe.apply_planned(a)
	return {"plan": pick["plan"], "taken": probe.state.taken, "dealt": probe.state.dealt, "kills": probe.state.kills,
		"slost": _pool(session.state) - _pool(probe.state)}


func _plan(session: WavesSession, hidden: bool) -> Dictionary:
	var view := _hidden_view(session) if hidden else session.fork()
	var outs := _outcomes(view)
	var pick := _best(outs) if policy == Policy.GREEDY else _look_pick(outs)
	last_expected = {"taken": pick["taken"], "dealt": pick["dealt"], "kills": pick["kills"]}
	return pick


# --- scoring ------------------------------------------------------------------------------------------------------

## The sim's HP-first score of a turn's outcome.
func _score(taken: int, slost: int, dealt: int, kills: int) -> float:
	var cfg := rules.config
	return -cfg.bot_hp_weight * taken - cfg.bot_pip_weight * slost \
		+ cfg.bot_tie_weight * (cfg.bot_dmg_weight * dealt + cfg.bot_kill_weight * kills)


func _pool(st: WavesState) -> int:
	var n := 0
	for sl in st.tower:
		n += sl.hp
	return n


## The set-up term: RAM and slice HP left, plus (at the end of a turn) shield cover of the next landings and a burst gun
## facing an in-range Adjuster. Cached in the outcome.
func _setup(o: Dictionary) -> float:
	if o.has("setup"):
		return o["setup"]
	var cfg := rules.config
	var sess: WavesSession = o["end"]
	var st := sess.state
	var v := float(st.ram) + cfg.bot_setup_slice_weight * _pool(st)
	if st.done and not sess.is_over():
		var by_sector := {}
		for e in sess.next_landings():
			by_sector[int(e["sector"])] = int(by_sector.get(int(e["sector"]), 0)) + int(e["hit"])
		var cov := 0
		for sector in by_sector:
			var sl: WavesSliceState = st.tower[WavesGeometry.slice_at(st, sector, rules)]
			if rules.slice(sl.kind).role == WavesSliceData.Role.SHIELD and sl.hp > 0 and sl.glitched == 0:
				cov += mini(by_sector[sector], sl.hp)
		v += cfg.bot_setup_cover_weight * cov
		if WavesGeometry.adj_in_range(st, rules):
			var gs: WavesSliceState = st.tower[WavesGeometry.slice_at(st, WavesGeometry.adj_sector(st), rules)]
			var gd := rules.slice(gs.kind)
			if gd.role == WavesSliceData.Role.GUN and gd.shots >= cfg.bot_burst_shots and WavesDamage.active(gs):
				v += cfg.bot_setup_adjuster_gun
	o["setup"] = v
	return v


## Outcome order: score, then set-up, descending; then the plan key (a total, deterministic order).
func _better(a: Dictionary, b: Dictionary) -> bool:
	if a["score"] != b["score"]:
		return a["score"] > b["score"]
	var sa := _setup(a)
	var sb := _setup(b)
	if sa != sb:
		return sa > sb
	return String(a["tie"]) < String(b["tie"])


func _best(outs: Array[Dictionary]) -> Dictionary:
	var best := outs[0]
	for i in range(1, outs.size()):
		if _better(outs[i], best):
			best = outs[i]
	return best


# --- enumeration --------------------------------------------------------------------------------------------------

## A string identity of a board state for plan pruning (the sim's `key`): the numbers packed as bytes, the units of a
## ring in id order.
func _key(st: WavesState) -> String:
	var n := PackedInt32Array([st.rotation, st.run_hp, st.turn, st.ram, st.dealt, st.taken, st.kills, st.trigger_hits,
		st.refunds, int(st.turn_rider), int(st.done), st.next_wave, st.set_step, st.twist_ring, st.twist_amount,
		st.adjuster.hp, st.lash_count, int(st.adjuster_pulled)])
	for sl in st.tower:
		n.append(sl.hp)
		n.append(sl.glitched)
	n.append_array(st.brace)
	n.append_array(st.scorch)
	n.append_array(st.twisted_ids)
	var us := PackedStringArray()
	for r in st.rings:
		us.append("|")
		var q := PackedStringArray()
		for u in r.units:
			q.append("%d.%d.%d.%d.%d.%d.%d" % [u.id, u.hp, u.barrier, u.growth, u.sector, u.width, int(u.was_hit)])
		q.sort()
		us.append_array(q)
	return ",".join(PackedStringArray(st.hand)) + "/" + ",".join(PackedStringArray(st.discard)) + "/" \
		+ n.to_byte_array().hex_encode() + "/" + ";".join(us)


## True when something can land at this END TURN (ring NOW holds a unit, or the Adjuster lashes); otherwise no slice can
## soak and the only END TURN option is the plain one (what WavesResolver.end_options returns, without its probe).
func _may_land(st: WavesState) -> bool:
	return not st.rings[0].units.is_empty() or WavesGeometry.adj_lashes(st, rules)


## Every distinct end state of one turn from `root` (card plays in any order, then each plain END TURN option; the SET
## step is not searched). Each: {score, dealt, taken, kills, slost, plan: Array[WavesAction] (ending in END TURN unless
## a play ended the fight), tie, end: WavesSession (at the end of the turn, no draw)}. At most bot_plan_cap of them.
func _outcomes(root: WavesSession) -> Array[Dictionary]:
	var cap := rules.config.bot_plan_cap
	var pool0 := _pool(root.state)
	var seen := {}
	var outs := {}
	var out_list: Array[Dictionary] = []
	var stack: Array = [[root, [] as Array[WavesAction]]]
	seen[_key(root.state)] = true
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var s: WavesSession = item[0]
		var plan: Array[WavesAction] = item[1]
		var ends: Array[WavesAction] = []
		if s.is_over() or not _may_land(s.state):
			ends.append(WavesAction.end())
		else:
			for e in s.end_options():
				if e.set_step < 0:
					ends.append(e)
		for e in ends:
			var s2 := s.fork()
			s2.apply_planned(e)
			var st := s2.state
			var ek := _key(st)
			if outs.has(ek):
				continue
			if out_list.size() >= cap:
				continue
			var full: Array[WavesAction] = plan.duplicate()
			if not s.is_over():
				full.append(e)
			var slost := pool0 - _pool(st)
			var keys := PackedStringArray()
			for a in full:
				keys.append(a.key())
			var o := {"dealt": st.dealt, "taken": st.taken, "kills": st.kills, "slost": slost, "plan": full,
				"tie": ">".join(keys), "end": s2, "score": _score(st.taken, slost, st.dealt, st.kills)}
			outs[ek] = true
			out_list.append(o)
		if s.is_over():
			continue
		for a in s.legal_plays():
			var s3 := s.fork()
			s3.apply_planned(a)
			var k := _key(s3.state)
			if seen.has(k):
				continue
			seen[k] = true
			var np: Array[WavesAction] = plan.duplicate()
			np.append(a)
			stack.append([s3, np])
	return out_list


# --- lookahead ----------------------------------------------------------------------------------------------------

## The sim's candidates: the top k by order, the top k of the Pareto front (damage + kills, HP kept, set-up) by score,
## and the top k by score + set-up weight x set-up.
func _candidates(outs: Array[Dictionary]) -> Array[Dictionary]:
	var cfg := rules.config
	var k := cfg.bot_look_k
	var sorted := outs.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _better(a, b))
	var chosen: Array[Dictionary] = []
	var ids := {}
	for i in mini(k, sorted.size()):
		chosen.append(sorted[i])
		ids[sorted[i]["tie"]] = true
	# Pareto front over distinct (damage + kills, -taken, set-up) points
	var pts := {}
	var keys: Array = []
	for o in sorted:
		var p := Vector3(o["dealt"] + cfg.bot_kill_weight * o["kills"],-o["taken"], _setup(o))
		if not pts.has(p):
			pts[p] = o
			keys.append(p)
	var front: Array[Dictionary] = []
	for p: Vector3 in keys:
		var dominated := false
		for q: Vector3 in keys:
			if q != p and q.x >= p.x and q.y >= p.y and q.z >= p.z:
				dominated = true
				break
		if not dominated:
			front.append(pts[p])
	for i in mini(k, front.size()):
		if not ids.has(front[i]["tie"]):
			chosen.append(front[i])
			ids[front[i]["tie"]] = true
	var by_setup := sorted.duplicate()
	by_setup.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var va: float = a["score"] + cfg.bot_setup_weight * _setup(a)
		var vb: float = b["score"] + cfg.bot_setup_weight * _setup(b)
		return va > vb if va != vb else String(a["tie"]) < String(b["tie"]))
	for i in mini(k, by_setup.size()):
		if not ids.has(by_setup[i]["tie"]):
			chosen.append(by_setup[i])
			ids[by_setup[i]["tie"]] = true
	return chosen


## Lookahead-2's pick: the candidate with the best (its score + the mean best line of next turn over the same draws).
func _look_pick(outs: Array[Dictionary]) -> Dictionary:
	var cand := _candidates(outs)
	var seeds: Array[int] = []
	for _i in rules.config.bot_look_draws:
		seeds.append(_stream.randi())
	var best: Dictionary = {}
	var best_v := 0.0
	_look_nodes = 0
	for o in cand:
		if look_node_budget > 0 and not best.is_empty() and _look_nodes >= look_node_budget:
			break
		var v: float = o["score"] + _next_best(o, seeds)
		if best.is_empty() or v > best_v + EPS:
			best = o
			best_v = v
	last_look_nodes = _look_nodes
	return best


## The mean over `seeds` of the best one-turn score of the turn after outcome `o`.
func _next_best(o: Dictionary, seeds: Array[int]) -> float:
	var sess: WavesSession = o["end"]
	if sess.is_over():
		return 0.0
	var tot := 0.0
	for sd in seeds:
		var rr := RandomNumberGenerator.new()
		rr.seed = sd
		var f := sess.fork(rr)
		f.draw_next(rr)
		var best := -INF
		var xs := _outcomes(f)
		_look_nodes += xs.size()
		for x in xs:
			best = maxf(best, x["score"])
		tot += best
	return tot / seeds.size()


# --- hidden sectors -----------------------------------------------------------------------------------------------

## A planning copy of `session` whose waves not yet on the board carry guessed sectors (same kinds and widths, placed as
## the lineup places them); the bot cannot see them.
func _hidden_view(session: WavesSession) -> WavesSession:
	var view := session.fork()
	var st := view.state
	var cfg := rules.config
	for i in range(st.next_wave, st.lineup.size()):
		var specs: Array = st.lineup[i]
		var out: Array = []
		for _try in cfg.lineup_place_tries:
			var free: Array[bool] = []
			free.resize(cfg.sectors)
			free.fill(true)
			out = []
			var ok := true
			for e in specs:
				var w: int = e["width"]
				var opts := PackedInt32Array()
				for x in cfg.sectors:
					var fit := true
					for j in w:
						if not free[(x + j) % cfg.sectors]:
							fit = false
							break
					if fit:
						opts.append(x)
				if opts.is_empty():
					ok = false
					break
				var x0: int = opts[_stream.randi_range(0, opts.size() - 1)]
				for j in w:
					free[(x0 + j) % cfg.sectors] = false
				out.append({"kind": e["kind"], "width": w, "sector": x0})
			if ok:
				break
		st.lineup[i] = out
	return view


# --- novice -------------------------------------------------------------------------------------------------------

## The novice's turn: keep playing a random card among those whose immediate effect (this END TURN, nothing more
## played) beats not playing it; no planning; a random plain END TURN option.
func _novice_turn(session: WavesSession) -> Array[WavesAction]:
	var done: Array[WavesAction] = []
	var pool0 := _pool(session.state)
	while true:
		var acts := session.legal_plays()
		if acts.is_empty():
			break
		var base := _now_score(session, pool0)
		var good: Array[WavesAction] = []
		for a in acts:
			var f := session.fork()
			f.apply_planned(a)
			if _now_score(f, pool0) > base + EPS:
				good.append(a)
		if good.is_empty():
			break
		var pick := good[_stream.randi_range(0, good.size() - 1)]
		session.act(pick)
		done.append(pick)
		if session.is_over():
			return done
	var opts: Array[WavesAction] = []
	for e in session.end_options():
		if e.set_step < 0:
			opts.append(e)
	var e := opts[_stream.randi_range(0, opts.size() - 1)]
	session.act(e)
	done.append(e)
	return done


## The score of ending the turn now with no soak.
func _now_score(session: WavesSession, pool0: int) -> float:
	var f := session.fork()
	f.apply_planned(WavesAction.end())
	var st := f.state
	return _score(st.taken, pool0 - _pool(st), st.dealt, st.kills)
