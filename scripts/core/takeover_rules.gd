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
