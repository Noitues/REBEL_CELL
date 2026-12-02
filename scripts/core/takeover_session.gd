class_name TakeoverSession
extends RefCounted
## Card play of a Takeover fight (ENGINE_ORDER A2; page play / playable / why / canTarget / cardCost):
## legality with its reason as data, paying, the card's ops, the after-play riders and hooks, the kind
## counters, the boss phase and win / lose checks. Also the move ids of the goldens (`play:I`, `play:I@T`,
## `play:I@+1` / `@-1`, `undo`, `end`) and the undo stack (it never crosses an END TURN: end_turn clears it).
## END TURN itself is TakeoverResolver.

## Card targeting rules (BCardData.target).
const T_NONE := "none"
const T_ADJ := "adj"
const T_OURS := "ours"
const T_CORP := "corp"
const T_CORPV := "corpv"
const T_DIR := "dir"
const TARGETED: Array[String] = ["adj", "ours", "corp", "corpv"]
const KIND_POWER := "POWER"
const KIND_CHAIN := "CHAIN"
const KIND_MARK := "MARK"
## Why a card cannot be played (the `why` code; the screen words it through TextDb).
const WHY_OVER := "fight_over"
const WHY_JUNK := "junk"
const WHY_LOCKED := "play_lock"
const WHY_HEALTH := "health"
const WHY_ENERGY_X := "energy_x"
const WHY_ENERGY := "energy"
const WHY_RULE := "rule"
const WHY_TARGET := "no_target"
const TIERS: Array[String] = ["base", "up1", "up2"]
## The golden move id of END TURN.
const MOVE_END := "end"
## SY30 (G3, lever assist2): the move id of a bench assist, `assist:OID@WEDGE` (a free move; undo takes it back like a card).
const MOVE_ASSIST := "assist"

var s: TakeoverState = null
var C: TakeoverContent = null
## States before each card played this turn (undo).
var history: Array[TakeoverState] = []
## The event of the last card played (the view's arrows; S4's forecast trace).
var last: TakeoverEvent = null
## The event of the last END TURN.
var last_end: TakeoverEvent = null


## A session over fight `p_s`.
static func make(p_s: TakeoverState, p_C: TakeoverContent) -> TakeoverSession:
	var ss := TakeoverSession.new()
	ss.s = p_s
	ss.C = p_C
	TakeoverResolver.register()
	return ss


## Applies one golden move id; false when the move is refused (an illegal play) or unknown here.
func apply_move(m: String) -> bool:
	if m == "undo":
		return undo()
	if m == MOVE_END:
		return end_turn()
	if m.begins_with(MOVE_ASSIST + ":"):
		var q: PackedStringArray = m.substr(MOVE_ASSIST.length() + 1).split("@")
		if q.size() != 2 or not q[0].is_valid_int() or not q[1].is_valid_int():
			return false
		return assist(int(q[0]), int(q[1]))
	if not m.begins_with("play:"):
		return false
	var rest: String = m.substr(5)
	var target: int = -1
	var dir: int = 0
	var at: int = rest.find("@")
	if at >= 0:
		var t: String = rest.substr(at + 1)
		rest = rest.substr(0, at)
		if t.begins_with("+") or t.begins_with("-"):
			dir = int(t)
		else:
			target = int(t)
	return play(int(rest), target, dir)


## END TURN (TakeoverResolver.end_turn); the undo history is cleared (undo never crosses an END TURN). False when
## the fight is over. The event is kept in `last_end` (the screen's arrows and step list).
func end_turn() -> bool:
	if s.outcome != "":
		return false
	history.clear()
	last_end = TakeoverResolver.end_turn(s, C)
	return true


## SY30 (page fAssist): the bench assist of operative `oid` on wedge `i` (TakeoverAssist.apply), a free move kept on the undo history. False
## (nothing changes) when the fight is over or the assist is refused.
func assist(oid: int, i: int) -> bool:
	if s.outcome != "":
		return false
	var before: TakeoverState = s.copy()
	var ev: TakeoverEvent = TakeoverAssist.apply(s, C, oid, i)
	if ev == null:
		return false
	history.append(before)
	last = ev
	if s.outcome != "":
		history.clear()  # page fAssist: a finished fight keeps no undo
	return true


## Restores the state before the last card played this turn; false when there is none.
func undo() -> bool:
	if history.is_empty():
		return false
	s = history.pop_back()
	return true


## The tier ops of card `c` (base / up1 / up2: the ++ rider is already in up2).
func card_ops(c: TakeoverCardState) -> Array:
	var d: BCardData = C.card(c.k)
	return d.ops.get(TIERS[clampi(c.up, 0, 2)], [])


## Page `cardU(c)`: the card's printed cost at its tier (-1 = X).
func tier_cost(c: TakeoverCardState) -> int:
	var d: BCardData = C.card(c.k)
	if is_x(c):
		return -1
	if c.up >= 2:
		return d.cost_up2 if d.cost_up2 >= 0 else d.cost_up1
	return d.cost_up1 if c.up == 1 else d.cost


## True when the card costs X (all the energy left).
func is_x(c: TakeoverCardState) -> bool:
	var d: BCardData = C.card(c.k)
	return d.cost_x_up1 if c.up >= 1 else d.cost_x


## Page `cost0(s, c)`: the cost before the free-card limit.
func cost0(c: TakeoverCardState) -> int:
	if is_x(c):
		return s.en
	var d: BCardData = C.card(c.k)
	var r: Dictionary = TakeoverHooks.cost(s, C, c, tier_cost(c))
	if bool(r["set"]):
		return int(r["v"])
	var v: int = int(r["v"])
	if TagReads.kind_named(d.kind, KIND_MARK, s.cfg.tag_hooks) and s.cfg.syn_mark_cost > 0:
		v = maxi(0, v - s.cfg.syn_mark_cost)
	if not s.cfg.cost_kd.is_empty() and d.kind == String(s.cfg.cost_kd.get("kd", "")):
		v += int(s.cfg.cost_kd.get("n", 0))
	if TakeoverG1.on(s):  # SY28 (page g1Cost): OVERSEER, CHAIN RUNNER, after everything else
		return 0 if s.as_free > 0 else TakeoverG1.cost(s, _is_power(d), v + int(r["add"]))  # SY30: BANKER's bench assist, the next payload is free
	return 0 if s.as_free > 0 else v + int(r["add"])


## A POWER payload (page famIs(d.kd, "RIG", "POWER")).
func _is_power(d: BCardData) -> bool:
	return TagReads.kind_named(d.kind, KIND_POWER, s.cfg.tag_hooks)


## Page `cardCost(s, c)`: after freePerTurn zero-cost cards in a turn, a zero-cost card costs 1.
func card_cost(c: TakeoverCardState) -> int:
	var v: int = cost0(c)
	if v == 0 and not is_x(c) and s.cfg.free_per_turn > 0 and int(s.flags.get("freeN", 0)) >= s.cfg.free_per_turn:
		return 1
	return v


## Page `canTarget(s, c, i)`: card `c` may be aimed at segment `i`.
func can_target(c: TakeoverCardState, i: int) -> bool:
	var g: TakeoverSegmentState = s.segs[i]
	var d: BCardData = C.card(c.k)
	if (g.owner == TakeoverSegmentState.OWNER_CORP or TakeoverBoss1.q_sealed(s, i)) and TakeoverEffects.is_sealed(s, i):
		return false
	match d.target:
		T_ADJ:
			if g.owner != TakeoverSegmentState.OWNER_CORP:
				return false
			if not TakeoverG1.adj(s, i) and not (g.virus > 0 and _tag_rule(d, "tag_target_virus")):
				return false
			if not d.ops_tgt_hp_max.is_empty() and not _tag_rule(d, "splice_any_hp"):
				var x := _ctx(c, i)
				return g.hp <= int(TakeoverAmt.value(d.ops_tgt_hp_max, x, C, c.up))
			return true
		T_OURS:
			return g.is_ours() and _ok(c, i)
		T_CORP:
			return g.owner == TakeoverSegmentState.OWNER_CORP and _ok(c, i)
		T_CORPV:
			return g.owner == TakeoverSegmentState.OWNER_CORP and g.virus > 0
	return false


## Target refusal codes of one wedge (S8 view API, A-119 / B-091; the screen words them through TextDb, `rule`
## with the card's own `why` text).
const TW_NOT_CORP := "not_corp"
const TW_NOT_OURS := "not_ours"
const TW_SEALED := "sealed"
const TW_NOT_ADJ := "not_adjacent"
const TW_NO_VIRUS := "no_virus"
const TW_HP_CAP := "hp_cap"
const TW_RULE := "rule"
const TW_UNTARGETED := "untargeted"


## Why card `c` cannot be aimed at segment `i` ({} = it can, exactly when can_target is true): {code, text, ...}.
## `text` is the card's own `why` for a `rule` refusal ("" otherwise: the screen words the code); `hp_cap` carries
## `cap` and `hp`. The checks run in can_target's order, so the first failing one is reported.
func target_why(c: TakeoverCardState, i: int) -> Dictionary:
	var d: BCardData = C.card(c.k)
	if not TARGETED.has(d.target):
		return {"code": TW_UNTARGETED, "text": ""}
	var g: TakeoverSegmentState = s.segs[i]
	if (g.owner == TakeoverSegmentState.OWNER_CORP or TakeoverBoss1.q_sealed(s, i)) and TakeoverEffects.is_sealed(s, i):
		return {"code": TW_SEALED, "text": ""}
	match d.target:
		T_ADJ:
			if g.owner != TakeoverSegmentState.OWNER_CORP:
				return {"code": TW_NOT_CORP, "text": ""}
			if not TakeoverG1.adj(s, i) and not (g.virus > 0 and _tag_rule(d, "tag_target_virus")):
				return {"code": TW_NOT_ADJ, "text": ""}
			if not d.ops_tgt_hp_max.is_empty() and not _tag_rule(d, "splice_any_hp"):
				var cap: int = int(TakeoverAmt.value(d.ops_tgt_hp_max, _ctx(c, i), C, c.up))
				if g.hp > cap:
					return {"code": TW_HP_CAP, "text": "", "cap": cap, "hp": g.hp}
		T_OURS:
			if not g.is_ours():
				return {"code": TW_NOT_OURS, "text": ""}
			if not _ok(c, i):
				return {"code": TW_RULE, "text": d.why}
		T_CORP:
			if g.owner != TakeoverSegmentState.OWNER_CORP:
				return {"code": TW_NOT_CORP, "text": ""}
			if not _ok(c, i):
				return {"code": TW_RULE, "text": d.why}
		T_CORPV:
			if g.owner != TakeoverSegmentState.OWNER_CORP:
				return {"code": TW_NOT_CORP, "text": ""}
			if g.virus <= 0:
				return {"code": TW_NO_VIRUS, "text": ""}
	return {}


## The segments card `c` aimed at segment `i` acts on, in the order its ops' selectors list them (the resolver's
## order; the picked target first when a selector names it). Each selector is read on the board as it stands, the
## way the page snapshots a selector's list before the op runs. [] when the card cannot be aimed there.
func preview_targets(c: TakeoverCardState, i: int) -> Array:
	var d: BCardData = C.card(c.k)
	if TARGETED.has(d.target) and not can_target(c, i):
		return []
	var out: Array = []
	_collect_targets(card_ops(c), _ctx(c, i), out)
	if out.is_empty() and i >= 0:
		out.append(i)
	return out


func _collect_targets(ops: Array, x: TakeoverOpContext, out: Array) -> void:
	for op in ops:
		if not (op is Dictionary):
			continue
		if (op as Dictionary).has("sel"):
			for j in TakeoverEffects.select(op, x):
				if not out.has(j):
					out.append(j)
		for key in ["ops", "then", "else"]:
			var sub: Variant = (op as Dictionary).get(key, null)
			if sub is Array:
				_collect_targets(sub, x, out)


## Page `playable(s, c)`.
func playable(c: TakeoverCardState) -> bool:
	return why_not(c).is_empty() or String(why_not(c).get("why", "")) == WHY_TARGET


## Why card `c` cannot be played now ({} = it can): {"why": code, ...details}. Codes: junk (the card's own
## `why` text id), play_lock (the locking card), health, energy_x, energy (need / have, `limit` when the
## free-card limit made it cost 1), rule (the card's own `why`), no_target.
func why_not(c: TakeoverCardState) -> Dictionary:
	var d: BCardData = C.card(c.k)
	if s.outcome != "":
		return {"why": WHY_OVER}
	if d.junk and not _playable_junk(c):
		return {"why": WHY_JUNK, "card": c.k}
	var lock: String = _locked_by(c)
	if lock != "":
		return {"why": WHY_LOCKED, "by": lock}
	var php: int = int(s.cfg.play_hp.get(c.k, 0))
	if php > 0 and s.rhp <= php:
		return {"why": WHY_HEALTH, "need": php, "have": s.rhp}
	if is_x(c):
		if s.en < 1:
			return {"why": WHY_ENERGY_X, "have": s.en}
	else:
		var k: int = card_cost(c)
		if k > s.en:
			return {"why": WHY_ENERGY, "need": k, "have": s.en, "limit": k > cost0(c)}
	if d.target == T_NONE and not _ok(c, -1):
		return {"why": WHY_RULE, "card": c.k}
	if TARGETED.has(d.target):
		for i in s.segs.size():
			if can_target(c, i):
				return {}
		return {"why": WHY_TARGET, "card": c.k, "target": d.target}
	return {}


## Page `play(s, hi, tg)`: plays the card at hand index `hi` at segment `target` (or in direction `dir` for a
## "dir" card). False (and nothing changes) when it cannot be played.
func play(hi: int, target: int = -1, dir: int = 0) -> bool:
	if hi < 0 or hi >= s.deck.hand.size() or s.outcome != "":
		return false
	var c: TakeoverCardState = s.deck.hand[hi]
	var d: BCardData = C.card(c.k)
	var w: Dictionary = why_not(c)
	if not w.is_empty():
		return false
	if TARGETED.has(d.target) and (target < 0 or target >= s.segs.size() or not can_target(c, target)):
		return false
	if d.target == T_DIR and dir != 1 and dir != -1:
		return false
	# page legal moves: a card without a target is "play:H" only (SY5: a designer golden's "play:H@seg" on one is refused)
	if d.target == T_NONE and (target >= 0 or dir != 0):
		return false
	history.append(s.copy())
	var ev := TakeoverEvent.for_card()
	var cost: int = card_cost(c)
	# SY28 (page g1PlayStart): the talent discounts are used up before the free count reads cost0 again
	var g1sn: Dictionary = TakeoverG1.play_start(s, c, _is_power(d)) if TakeoverG1.on(s) else {}
	if not is_x(c) and cost0(c) == 0:
		s.flags["freeN"] = int(s.flags.get("freeN", 0)) + 1
	var x := _ctx(c, target if TARGETED.has(d.target) else -1)
	x.ev = ev
	x.dir = dir
	x.x_val = s.en if is_x(c) else 0
	s.en -= cost
	if s.as_free > 0 and not is_x(c):
		s.as_free = 0  # SY30 (G3): BANKER's free payload is used up by the next non-X play
	s.flags["zd"] = false
	s.deck.hand.remove_at(hi)
	if d.exhaust:
		s.deck.exh.append(c)
	else:
		s.deck.discard.append(c)
	var php: int = int(s.cfg.play_hp.get(c.k, 0))
	if php > 0:
		s.rhp = maxi(0, s.rhp - php)
		ev.uq_hp = php
		if s.rhp <= 0:
			s.flags["dead"] = true
			s.outcome = "lost"
	var chain_free: bool = TagReads.kind_named(d.kind, KIND_CHAIN, s.cfg.tag_hooks) and s.cfg.syn_chain > 0 and not s.flags.get("synChainUsed", false)
	s.flags["chainFree"] = chain_free
	if chain_free:
		s.flags["synChainUsed"] = true
	s.flags["nPlayed"] = int(s.flags.get("nPlayed", 0)) + 1
	var mk0: Array = []
	var keep_marks: bool = TakeoverHooks.has_row(s, C, "rule_mod", "marks_kept")
	if keep_marks:
		mk0 = s.marks.keys()
	run_card(c, x)
	var g1: bool = TakeoverG1.on(s)
	_after_play(c, d, x, mk0, keep_marks, 0 if g1 else -1)
	seal_fix()
	if g1:
		# SY28d (page play order): afterPlay, sealFix, g1PostPlay, then ENRAGE, ROOTACCESS, TWIN BREACH and PRIMED
		_g1_post_play(c, d, x, g1sn)
		if TagReads.kind_named(d.kind, KIND_POWER, s.cfg.tag_hooks):
			TakeoverHooks.fire(s, "power_played", x, -1, G1_LATE_HOOKS, 1)
		TakeoverHooks.fire(s, "play.after", x, -1, G1_LATE_HOOKS, 1)
	s.flags["chainFree"] = false
	s.kinds[d.kind] = int(s.kinds.get(d.kind, 0)) + 1
	boss_check()
	check()
	last = ev
	return true


## SY28 (page g1PostPlay): WRECKER (the very first payload of turn 1 happens `wr` times in all; its CORE form tags every hit of
## the repeats), then RESONANCE, STATIC BURST, SIGNAL BOOST, FOREMAN and CHAIN RUNNER (TakeoverG1.post_play).
func _g1_post_play(c: TakeoverCardState, d: BCardData, x: TakeoverOpContext, sn: Dictionary) -> void:
	var wr: int = int(s.cfg.g1.get("wr", 0))
	if wr > 1 and s.turn == 1 and int(s.flags.get("nPlayed", 0)) == 1 and s.outcome == "":
		for _r in range(1, wr):
			var ok: bool = true
			if d.target == T_NONE:
				ok = _ok(c, -1)
			elif d.target != T_DIR:
				ok = x.target >= 0 and can_target(c, x.target)
			if not ok or s.outcome != "":
				break
			s.g1wr_now = bool(s.cfg.g1.get("wrCore", false))
			run_card(c, x)
			s.g1wr_now = false
	TakeoverG1.post_play(s, x, sn)


## Runs the card's ops once (with the area flag while they run). Used by play and by replay_card.
func run_card(c: TakeoverCardState, x: TakeoverOpContext) -> void:
	var d: BCardData = C.card(c.k)
	s.aoe = TagReads.card_has(d, TakeoverEffects.TAG_AOE)
	x.infected_snap = null
	x.prev = 0
	TakeoverEffects.run(s, card_ops(c), x)
	s.aoe = false


## Page `check(s)`: you own all 12 -> won; you own 0 -> lost.
func check() -> void:
	check_state(s)


## `check` on any fight state (TakeoverAssist ends its free move with it).
static func check_state(st: TakeoverState) -> void:
	var o: int = st.owned()
	if o == TakeoverState.N:
		st.outcome = "won"
	elif o == 0:
		st.outcome = "lost"


## Page `bossCheck(s, ev)`: the boss phase moves to 2 (every corp segment gains `purge`) and 3 by owned count.
func boss_check() -> void:
	TakeoverBoss1.boss_check(s, C)


## Page `sealFix(s)`: a corp segment the corp sealed keeps the virus, statuses and mark it had when sealed.
func seal_fix() -> void:
	var snap: Dictionary = s.flags.get("sealSnap", {})
	for i in s.sealed:
		if not snap.has(i):
			continue
		var sn: Dictionary = snap[i]
		var g: TakeoverSegmentState = s.segs[i]
		g.virus = int(sn["virus"])
		g.st = (sn["st"] as Dictionary).duplicate()
		if bool(sn["mark"]):
			s.marks[i] = 1
		else:
			s.marks.erase(i)


## Page afterPlay + the tail of play: the second run of a replay POWER (U_TWICE), the marks a marks_kept POWER
## restores, then the power_played and play.after hooks (CATALYST, ENRAGE, the implants, TWIN BREACH, PRIMED).
## SY28d: the hook sources the page runs after g1PostPlay (its play order), held back by _after_play while the talents are on.
const G1_LATE_HOOKS: Array[String] = ["ENRAGE", "ROOTACCESS", "TWIN", "PRIMED"]


## `late_only` -1 = every hook (lever 0), 0 = all but G1_LATE_HOOKS (they fire after the talent post-play).
func _after_play(c: TakeoverCardState, d: BCardData, x: TakeoverOpContext, mk0: Array, keep_marks: bool, late_only: int = -1) -> void:
	for e in TakeoverHooks.rows(s, C, "replay_card", ""):
		replay(c, x, e["row"])
	if keep_marks:
		for k in mk0:
			var i: int = int(k)
			if not s.marks.has(i) and s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and s.segs[i].hp > 0:
				s.marks[i] = 1
	if TagReads.kind_named(d.kind, KIND_POWER, s.cfg.tag_hooks):
		TakeoverHooks.fire(s, "power_played", x, -1, G1_LATE_HOOKS, late_only)
	TakeoverHooks.fire(s, "play.after", x, -1, G1_LATE_HOOKS, late_only)


## A `replay_card` row: the card just played happens again, free (U_TWICE: up to max_turn times a turn, only for
## cards costing cost_min or more or X, not of skip_kinds, target re-checked; TWIN: `times` in a row while the corp
## target stands).
func replay(c: TakeoverCardState, x: TakeoverOpContext, r: Dictionary) -> void:
	var d: BCardData = C.card(c.k)
	if r.has("times"):
		var n: int = int(TakeoverAmt.value(r["times"], x, C))
		for k in n:
			if x.target >= 0 and s.segs[x.target].owner == TakeoverSegmentState.OWNER_CORP and s.segs[x.target].hp > 0:
				run_card(c, x)
		return
	if s.outcome != "" or d.junk or (r.get("skip_kinds", []) as Array).has(d.kind):
		return
	if not is_x(c) and tier_cost(c) < int(r.get("cost_min", 0)):
		return
	var used: int = int(s.flags.get("twiceN", 0))
	if used >= int(TakeoverAmt.value(r["max_turn"], x, C)):
		return
	s.flags["twiceN"] = used + 1
	var ok: bool = true
	if d.target == T_NONE:
		ok = _ok(c, -1)
	elif d.target != T_DIR:
		ok = x.target >= 0 and can_target(c, x.target)
	if ok:
		run_card(c, x)


func _ctx(c: TakeoverCardState, target: int) -> TakeoverOpContext:
	var x := TakeoverOpContext.make(s, C)
	x.card = c
	x.tier = clampi(c.up, 0, 2)
	x.target = target
	x.ev = TakeoverEvent.for_card()
	return x


## The card's `ok` rule at its tier (all conditions hold), tested at segment `i` (-1 = none).
func _ok(c: TakeoverCardState, i: int) -> bool:
	var d: BCardData = C.card(c.k)
	if d.ops_ok.is_empty():
		return true
	var x := _ctx(c, i)
	for cd in d.ops_ok[clampi(c.up, 0, d.ops_ok.size() - 1)]:
		if not TakeoverEffects.cond(cd, x):
			return false
	return true


## A rule_mod switch that applies to cards with the row's tag (backdoor_ok, splice).
func _tag_rule(d: BCardData, rule: String) -> bool:
	for e in TakeoverHooks.rows(s, C, "rule_mod", rule):
		if TagReads.card_has(d, String(e["row"].get("tag", ""))):
			return true
	return false


func _playable_junk(c: TakeoverCardState) -> bool:
	var j: BJunkData = C.junk.get(c.k, null)
	return j != null and j.playable_junk


## The junk card in hand whose play_lock refuses card `c` ("" = none). The lock card itself and cards with the
## row's except tag are free.
func _locked_by(c: TakeoverCardState) -> String:
	var d: BCardData = C.card(c.k)
	for e in TakeoverHooks.rows(s, C, "play_lock", ""):
		var by: String = String(e["src"])
		if c.k == by or TagReads.card_has(d, String(e["row"].get("except_tag", ""))):
			continue
		return by
	return ""
