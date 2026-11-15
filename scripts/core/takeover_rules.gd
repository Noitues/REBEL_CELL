class_name TakeoverRules
extends RefCounted
## Engine primitives of the Takeover fight shared by setup, card play and the operation handlers
## (page TK helpers: draw, cntKey, ptrs, the plan step of a turn). Pure static functions of the state.
## Card play (A2) is TakeoverSession; END TURN (A3) is S4.

## Plan step ids the wall / seal rule and the crush / wave rule put into a wheel's plan (page wsApply / rareApply).
const STEP_CHARGE := "ch"
const STEP_SHIELD := "sh"
const STEP_SEAL := "sl"
const STEP_WALL := "wl"
const STEPS_CRUSH: Array[String] = ["ca", "cr"]
const STEPS_WAVE: Array[String] = ["wa", "wv"]
const STEP_SIGNATURE := "sig"
const PLAN_DEFAULT := "def"
## The protocol type the THROTTLE counter keys on (a segment type, not content of a kind the id test scans).
const CACHE_TYPE := "CACHE"
## The rank of a junk kind with no exhaust rank (page junkOut: indexOf -1 -> 50).
const JUNK_UNRANKED := 50


## Page `cntKey(s, k)`: the wheel's counter rule `k` is live (a live, unscrambled, undisarmed corp
## segment of its key type stands).
static func cnt_key(s: TakeoverState, k: String) -> bool:
	if s.cfg.cnt.is_empty() or String(s.cfg.cnt.get("k", "")) != k:
		return false
	var kt: String = String(s.cfg.cnt.get("type", ""))
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		if g.owner == TakeoverSegmentState.OWNER_CORP and g.hp > 0 and g.type == kt and not s.scram.has(i) and not s.disarm.has(g.type):
			return true
	return false


## Page `nullOn(s)`: the NULL wheel (or a null turn) switches POWERs off.
static func null_on(s: TakeoverState) -> bool:
	if cnt_key(s, "null"):
		return true
	if s.flags.has("nullTurn"):
		var nt: int = int(s.flags["nullTurn"])
		return s.turn == nt or s.turn == nt + 1
	return false


## Page `pwr(s, k)`: the POWER `k` is active.
static func pwr(s: TakeoverState, k: String) -> bool:
	return int(s.powers.get(k, 0)) > 0 and not null_on(s)


## Page `softOn(s)`: the elite soft opening is still on.
static func soft_on(s: TakeoverState) -> bool:
	return not s.cfg.soft.is_empty() and s.turn <= int(s.cfg.soft["turns"])


## Page `ptrs(s)`: the pointer positions.
static func ptrs(s: TakeoverState) -> Array:
	if (s.cfg.p4 and not soft_on(s)) or s.bp >= 2:
		return [0, 3, 6, 9]
	return [0, 4, 8]


## Page `draw1(s)`: one card from the END of the draw pile. An empty pile takes the discard sorted by id
## and shuffled on the fight stream, but not during the play phase unless draw() runs. False when nothing
## could be drawn. A first junk card with the draw_junk trigger of an implant (FILTER) is exhausted instead.
static func draw1(s: TakeoverState, C: TakeoverContent) -> bool:
	var dk: TakeoverDeckState = s.deck
	if dk.draw.is_empty():
		if dk.discard.is_empty() or (s.ph == "play" and not s.drawing):
			return false
		var disc: Array = ProtoNum.sort_total(dk.discard, func(c: TakeoverCardState) -> int: return c.id)
		s.rng.shuffle(disc)
		var np: Array[TakeoverCardState] = []
		np.assign(disc)
		dk.draw = np
		dk.discard = []
	var dc: TakeoverCardState = dk.draw.pop_back()
	var def: BCardData = C.card(dc.k)
	if def != null and def.junk and not s.flags.has("filtered") and _has_draw_junk_cancel(s, C):
		s.flags["filtered"] = true
		dk.exh.append(dc)
		return draw1(s, C)
	dk.hand.append(dc)
	return true


## The `rule_mod` rows named `rule` of the POWERs in play (the standing rows of the content: BCardData.ops_power for the
## 12 non-unique POWER cards, BUniqueData.ops["power"] for the uniques), powers in id order. A NULL FIELD switches them off.
static func power_rules(s: TakeoverState, rule: String, C: TakeoverContent) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = s.powers.keys()
	IdSort.sort_ids(ids)
	for k in ids:
		if not pwr(s, String(k)):
			continue
		var rows: Array = []
		if C.uniques.has(k):
			rows = (C.uniques[k] as BUniqueData).ops.get("power", [])
		elif C.cards.has(k):
			rows = (C.cards[k] as BCardData).ops_power
		for row in rows:
			if String(row["op"]) == "rule_mod" and String(row["rule"]) == rule:
				out.append(row)
	return out


## Page `draw(s, pen)`: draws until the hand holds the hand size minus `pen` (at least 1).
static func draw(s: TakeoverState, pen: int, C: TakeoverContent) -> void:
	s.drawing = true
	var size: int = s.cfg.hand
	var set_rows: Array[Dictionary] = power_rules(s, "hand_size_set", C)
	if not set_rows.is_empty():
		size = TakeoverAmt.static_int(set_rows[0]["n"], C)
	else:
		for row in power_rules(s, "hand_add", C):
			size += TakeoverAmt.static_int(row["n"], C) * echo(s, C)
	var to: int = maxi(1, size - pen)
	while s.deck.hand.size() < to:
		if not draw1(s, C):
			break
	s.drawing = false


## Page `echo(s)`: the U_ECHO multiplier.
static func echo(s: TakeoverState, C: TakeoverContent) -> int:
	var rows: Array[Dictionary] = power_rules(s, "power_mul", C)
	return TakeoverAmt.static_int(rows[0]["n"], C) if not rows.is_empty() else 1


## The plan step name of turn `t` (page `seqStepAt(s, t).nm`), "" when the wheel has no plan that turn.
static func plan_step_name(s: TakeoverState, t: int, C: TakeoverContent) -> String:
	if not s.cfg.seq_on or soft_on(s):
		return ""
	var list: Array = plan_list(s, C)
	var k: String = String(list[(t - 1) % list.size()])
	var nm: String = (C.plan_steps[k] as BPlanStepData).display_name
	var has_wall: bool = _step_has(C, k, "wall")
	if s.cfg.sig and t % 3 == 0:
		nm += " + " + (C.plan_steps[STEP_SIGNATURE] as BPlanStepData).display_name
		has_wall = has_wall or _step_has(C, STEP_SIGNATURE, "wall")
	var pv: String = s.cfg.pv if s.cfg.boss else ""
	if pv.contains("a"):
		nm += " + STERILIZE"
	if pv.contains("b") and t % maxi(1, C.lv("purgeBEvery")) == 0:
		nm += " + STERILIZE ALL"
	if pv.contains("d") and t % maxi(1, C.lv("defEvery")) == 0:
		nm += " + DEFUSE"
	if pv.contains("e") and t % maxi(1, C.lv("compEvery")) == 0 and not has_wall:
		nm += " + COMPARTMENTS"
	return nm


## Page `seqOf(cfg)` (or the boss phase list): the plan step ids in order.
static func plan_list(s: TakeoverState, C: TakeoverContent) -> Array:
	if s.cfg.boss:
		return C.rules.boss_phases[maxi(0, s.bp - 1)]
	var plan: BPlanData = C.plans.get(s.cfg.arch, C.plans[PLAN_DEFAULT])
	var list: Array = Array(plan.steps)
	var w: BWheelData = C.wheels[s.cfg.arch]
	if w.rule_fixed == 0 and (w.wall_rule != "" or w.seal_rule != ""):
		var put := func(k: String) -> void:
			var i: int = list.find(STEP_CHARGE)
			if i < 0:
				i = list.find(STEP_SHIELD)
			if i < 0:
				list.append(k)
			else:
				list[i] = k
		if w.seal_rule != "" and s.cfg.seal_n > 0:
			put.call(STEP_SEAL)
		if w.wall_rule != "" and s.cfg.wall_n > 0:
			put.call(STEP_WALL)
	if s.cfg.rare != "" and s.cfg.rare_on and not w.sig_plan:
		list.append_array(STEPS_CRUSH if s.cfg.rare == "crush" else STEPS_WAVE)
	return list


static func _step_has(C: TakeoverContent, k: String, kind: String) -> bool:
	for f in (C.plan_steps[k] as BPlanStepData).effects:
		if String(f.get("kind", "")) == kind:
			return true
	return false


static func _has_draw_junk_cancel(s: TakeoverState, C: TakeoverContent) -> bool:
	for k in s.cfg.imps:
		var imp: BImplantData = C.implants.get(k, null)
		if imp == null:
			continue
		for op in imp.ops.get("base", []):
			if String(op["op"]) == "trigger" and String(op["on"]) == "draw_junk":
				return true
	return false


## Page `nb(i)`: the two neighbors of segment i.
static func nb(i: int) -> Array:
	return [TakeoverState.wrap(i - 1), TakeoverState.wrap(i + 1)]


## Page `within(i, r)`: the other segments within r of i, by index.
static func within(i: int, r: int) -> Array:
	var o: Array = []
	for k in range(1, r + 1):
		for j in [TakeoverState.wrap(i - k), TakeoverState.wrap(i + k)]:
			if j != i and not o.has(j):
				o.append(j)
	IdSort.sort_ids(o)
	return o


## Page `wlBlocked(W, i, d, k)`: a wall of `walls` stands on one of the k boundaries from i in direction d.
static func wl_blocked(walls: Array, i: int, d: int, k: int) -> bool:
	if walls.is_empty():
		return false
	for t in k:
		var b: int = TakeoverState.wrap(i + t) if d > 0 else TakeoverState.wrap(i - t - 1)
		if walls.has(b):
			return true
	return false


## The walls an effect of `side` must not cross: "p" (yours: the corp's walls), "c" (the corp's: your walls).
static func walls_of(s: TakeoverState, side: String) -> Array:
	return s.pw if side == "c" else s.walls


## Page `nbx(s, i, side)`: the neighbors an effect from i reaches (walls stop it).
static func nbx(s: TakeoverState, i: int, side: String) -> Array:
	var W: Array = walls_of(s, side)
	var out: Array = []
	for j in nb(i):
		if W.is_empty() or not wl_blocked(W, i, 1 if j == TakeoverState.wrap(i + 1) else -1, 1):
			out.append(j)
	return out


## Page `withinx(s, i, r, side)`: the segments within r an effect from i reaches (walls stop it), by index.
static func withinx(s: TakeoverState, i: int, r: int, side: String) -> Array:
	var W: Array = walls_of(s, side)
	if W.is_empty():
		return within(i, r)
	var o: Array = []
	for k in range(1, r + 1):
		if not wl_blocked(W, i, 1, k):
			o.append(TakeoverState.wrap(i + k))
		if not wl_blocked(W, i, -1, k):
			o.append(TakeoverState.wrap(i - k))
	var out: Array = []
	for j in o:
		if j != i and not out.has(j):
			out.append(j)
	IdSort.sort_ids(out)
	return out


## Page `adjOurs(s, i)`: one of i's neighbors is yours.
static func adj_ours(s: TakeoverState, i: int) -> bool:
	for j in nb(i):
		if s.segs[j].is_ours():
			return true
	return false


## Page `corpSegs(s)`: corp segments with integrity left, by index.
static func corp_segs(s: TakeoverState) -> Array:
	var out: Array = []
	for i in s.segs.size():
		if s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and s.segs[i].hp > 0:
			out.append(i)
	return out


## Page `throttled(s)`: the THROTTLE wheel's draw cap during the play phase (a live corp CACHE stands).
static func throttled(s: TakeoverState, C: TakeoverContent) -> bool:
	if s.cfg.cnt.is_empty() or String(s.cfg.cnt.get("k", "")) != "throttle" or s.ph != "play" or s.drawing:
		return false
	if int(s.flags.get("drawnT", 0)) < C.lv("cntThrottle"):
		return false
	for g in s.segs:
		if g.owner == TakeoverSegmentState.OWNER_CORP and g.type == CACHE_TYPE:
			return true
	return false


## Page `drawN(s, n)`: n single draws; in the play phase (outside draw()) at most drawCeil a turn, each one counted.
static func draw_n(s: TakeoverState, n: int, C: TakeoverContent) -> void:
	for i in n:
		if throttled(s, C):
			break
		var play_draw: bool = s.ph == "play" and not s.drawing
		if play_draw and int(s.flags.get("drawnT", 0)) >= C.lv("drawCeil"):
			break
		if play_draw:
			s.flags["drawnT"] = int(s.flags.get("drawnT", 0)) + 1
		draw1(s, C)


## Page `lockOn(s)`: the spin is locked this turn (the GYRO counter wheel, or a lock turn).
static func lock_on(s: TakeoverState) -> bool:
	if cnt_key(s, "gyro"):
		return true
	return s.flags.has("lockTurn") and s.turn == int(s.flags["lockTurn"]) + 1


## Page `spinNow(s)`: this END TURN's first spin as it stands (JAM / STALL 0, lock, REVERSE, then the NUDGE).
static func spin_now(s: TakeoverState, C: TakeoverContent) -> int:
	TakeoverSetup.intent_to(s, s.turn, C)
	if s.jam or s.stall:
		return 0
	var a: int = s.intent[s.turn - 1]
	if lock_on(s):
		return a
	return (-a if s.rev else a) + s.nudge


## Page `pointerLands(s)`: the segments the pointers land on after this END TURN's spin (distinct, pointer order).
static func pointer_lands(s: TakeoverState, C: TakeoverContent) -> Array:
	var r: int = TakeoverState.wrap(s.rot + spin_now(s, C))
	var out: Array = []
	for p in ptrs(s):
		var i: int = TakeoverState.wrap(p - r)
		if not out.has(i):
			out.append(i)
	return out


## Page `delayOf(s, base)`: a DELAYED charge's countdown (at least 1) after the build and the delay_add rows.
static func delay_of(s: TakeoverState, base: int, C: TakeoverContent) -> int:
	return maxi(1, base - s.cfg.syn_delay + TakeoverHooks.rule_n(s, C, "delay_add"))


## Page `hasJunk(s)`: a junk card is in hand.
static func has_junk(s: TakeoverState, C: TakeoverContent) -> bool:
	for c in s.deck.hand:
		var d: BCardData = C.card(c.k)
		if d != null and d.junk:
			return true
	return false


## Page `junkOut(s)`: exhausts the worst junk card in hand (BJunkData.exhaust_rank, page JUNKPRI; an unranked kind
## counts as JUNK_UNRANKED; first in hand on a tie). False when there is none.
static func junk_out(s: TakeoverState, C: TakeoverContent) -> bool:
	var b: int = -1
	var bp: int = JUNK_UNRANKED + 1
	for i in s.deck.hand.size():
		var c: TakeoverCardState = s.deck.hand[i]
		var d: BCardData = C.card(c.k)
		if d != null and d.junk:
			var j: BJunkData = C.junk.get(c.k, null)
			var q: int = j.exhaust_rank if j != null and j.exhaust_rank >= 0 else JUNK_UNRANKED
			if q < bp:
				bp = q
				b = i
	if b < 0:
		return false
	var dc: TakeoverCardState = s.deck.hand[b]
	s.deck.hand.remove_at(b)
	s.deck.exh.append(dc)
	return true


## Page `owned(s)` as a list: your segments by index.
static func ours(s: TakeoverState) -> Array:
	var out: Array = []
	for i in s.segs.size():
		if s.segs[i].is_ours():
			out.append(i)
	return out


## Page `armedTypes(s)`: the corp types armed at this END TURN as it stands (the real resolve on a copy, disarms
## cleared). The resolver is END TURN (slice S4): it registers itself in `armed_types_fn` (s, C) -> Array.
static var armed_types_fn: Callable = Callable()


## The armed corp types (see armed_types_fn); fails loudly until S4 provides the resolver.
static func armed_types(s: TakeoverState, C: TakeoverContent) -> Array:
	assert(armed_types_fn.is_valid(), "armed types need the END TURN resolver (slice S4)")
	if not armed_types_fn.is_valid():
		return []
	return armed_types_fn.call(s, C)
