class_name TakeoverPlan
extends RefCounted
## The corp's plan of a Takeover fight (ENGINE_ORDER A3.11, E3; page seqStepAt, wallPick, sealPick, keySeg,
## crushPick, wavePick, wavePath): the step of a turn as data (the plan step's ops, the signature step on every
## 3rd turn, the boss variants' appended ops in letter order) and the board picks the wall / seal / lock ops make.
## Pure static functions of the state; picks never draw from a stream. Ties: lower index (CLAUDE.md rule 7).

const WALL_KEY := "key"
const WALL_PTR := "ptr"
const WALL_SPLIT := "split"
const WALL_RING := "ring"
const WALL_ARC := "arc"
const WALL_PLAN := "plan"
const SEAL_WEAK := "weak"
const SEAL_HIT := "hit"
const SEAL_KEY := "key"
const SEAL_PTR := "ptr"
const AIM_CRUSH := "crush"
const AIM_WAVE := "wave"
## V58c junkGlitch 0: the plan step that dumped GLITCH, the junk it never adds, the op and size of the dump that replaces it.
const STEP_GLITCH := "gl"
const JUNK_GLITCH := "GLITCH"
const OP_JUNK_IN := "junk_in"
const GLITCH_DUMP_N := 2
const NO_DUMP_NAME := "NO DUMP"
## The boss variant that splits the wheel into compartments (its walls replace the wheel's wall rule).
const PV_SPLIT := "e"
## The variant condition: the step has no wall yet (vocabulary condition step_has_wall).
const COND_STEP_WALL := "step_has_wall"
## The parts of a v45 fight plan (plan_part).
const PART_OPENING := "opening"
const PART_LOOP := "loop"
const PART_ENRAGE := "enrage"


## Page `seqStepAt(s, t)`: {name, ops} of the plan step of turn `t`, or {} when the wheel has no plan that turn.
## Ops in order: the step's, the signature step's (every 3rd turn; with a v45 fight plan: the turn record's step and
## signature), each boss variant's (letter order) on its turns.
static func step_at(s: TakeoverState, t: int, C: TakeoverContent) -> Dictionary:
	if not s.cfg.seq_on or TakeoverRules.soft_on(s):
		return {}
	var k: String = ""
	var sig_on: bool = false
	var plan: BFightPlanData = TakeoverSetup.plan_of(s.cfg, C)
	if plan != null:
		# v45 (ENGINE_ORDER H.4): the step and the signature of turn t's record; the boss reads its current phase
		var rec: Array = BFightPlanData.record(plan.timeline(s.bp - 1 if s.cfg.boss else 0), t)
		k = String(rec[BFightPlanData.T_STEP])
		if k == "":
			return {}
		sig_on = int(rec[BFightPlanData.T_SIG]) != 0
	else:
		var list: Array = TakeoverRules.plan_list(s, C)
		k = String(list[(t - 1) % list.size()])
		sig_on = s.cfg.sig and t % 3 == 0
	var st: BPlanStepData = C.plan_steps[k]
	var nm: String = st.display_name
	var ops: Array = (st.ops.get("base", []) as Array).duplicate()
	if k == STEP_GLITCH and s.cfg.junk_glitch == 0:  # V58c: the GLITCH dump is gone (sqStep)
		var dump: Dictionary = _glitch_step(_cycle_keys(s, plan, C), C)
		nm = String(dump["name"])
		ops = dump["ops"]
	if sig_on:
		var sg: BPlanStepData = C.plan_steps[TakeoverRules.STEP_SIGNATURE]
		nm += " + " + sg.display_name
		ops.append_array(sg.ops.get("base", []))
	if s.cfg.boss:
		var x := TakeoverOpContext.make(s, C)
		for letter in _letters(s.cfg.pv):
			var v: Dictionary = C.rules.boss_variants.get(letter, {})
			if v.is_empty() or not v.has("ops"):
				continue
			var every: int = int(TakeoverAmt.value(v.get("every", 0), x, C))
			if every <= 0 or t % every != 0:
				continue
			if v.has("if") and String((v["if"] as Dictionary).get("c", "")) == COND_STEP_WALL:
				if _has_op(ops, "wall_corp") != (int((v["if"] as Dictionary).get("n", 0)) != 0):
					continue
			nm += " + " + String(v["name"])
			ops.append_array(v["ops"])
	return {"name": nm, "ops": ops}


## Page `seqKeys(s)`: the plan steps of one cycle of the wheel (a fight plan: its opening then its loop; else the wheel's list).
static func _cycle_keys(s: TakeoverState, plan: BFightPlanData, C: TakeoverContent) -> Array:
	if plan == null:
		return TakeoverRules.plan_list(s, C)
	var tl: Dictionary = plan.timeline(s.bp - 1 if s.cfg.boss else 0)
	var out: Array = []
	for r in (tl["opening"] as Array) + (tl["loop"] as Array):
		if String(r[BFightPlanData.T_STEP]) != "":
			out.append(String(r[BFightPlanData.T_STEP]))
	return out


## Page `sqStep(k, keys)` at junkGlitch 0 (V58c): the plan step `gl` (DUMP GLITCH) becomes DUMP <kind> (2) for the FIRST other junk kind
## among the steps of the same plan cycle (`keys`), else NO DUMP (no ops; the step still takes its turn, a signature on it still runs).
## The one function names and runs the step, so the strip, the forecast and the result agree.
static func _glitch_step(keys: Array, C: TakeoverContent) -> Dictionary:
	for o in keys:
		if String(o) == STEP_GLITCH or not C.plan_steps.has(String(o)):
			continue
		var st: BPlanStepData = C.plan_steps[String(o)]
		for op in (st.ops.get("base", []) as Array):
			if String(op.get("op", "")) == OP_JUNK_IN and String(op.get("card", "")) != JUNK_GLITCH:
				return {"name": st.display_name, "ops": [{"card": String(op["card"]), "n": GLITCH_DUMP_N, "op": OP_JUNK_IN}]}
	return {"name": NO_DUMP_NAME, "ops": []}


## Page `planPart(s, t)` (v45): which part of its fight plan the corp is in on turn `t`: {part: "opening" | "loop" |
## "enrage", i (the opening turn, else 0), n (opening turns), next (the part of turn t + 1)}; {} without a plan.
## The enrage starts at the escalation turn (STALL's delay included).
static func plan_part(s: TakeoverState, t: int, C: TakeoverContent) -> Dictionary:
	var plan: BFightPlanData = TakeoverSetup.plan_of(s.cfg, C)
	if plan == null:
		return {}
	var ol: int = (plan.timeline(0)["opening"] as Array).size()
	var ef: int = s.cfg.esc_from + s.esc_delay if s.cfg.esc_from > 0 else 0
	var at := func(u: int) -> String:
		if u <= ol:
			return PART_OPENING
		return PART_ENRAGE if ef > 0 and u >= ef else PART_LOOP
	var p: String = at.call(t)
	return {"part": p, "i": t if p == PART_OPENING else 0, "n": ol, "next": at.call(t + 1)}


## The letters of a variant string in order (page pvHas reads them one by one).
static func _letters(pv: String) -> Array:
	var out: Array = []
	for i in pv.length():
		out.append(pv.substr(i, 1))
	return out


static func _has_op(ops: Array, id: String) -> bool:
	for o in ops:
		if String(o.get("op", "")) == id:
			return true
	return false


## Page `keySeg(s)`: the corp's toughest live segment of the counter type, else its toughest (lower index on a tie).
static func key_seg(s: TakeoverState) -> int:
	var t: String = String(s.cfg.cnt.get("type", ""))
	var b: int = -1
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		if g.owner == TakeoverSegmentState.OWNER_CORP and g.hp > 0 and (t == "" or g.type == t) and (b < 0 or g.hp > s.segs[b].hp):
			b = i
	if b < 0:
		for i in s.segs.size():
			var g: TakeoverSegmentState = s.segs[i]
			if g.owner == TakeoverSegmentState.OWNER_CORP and g.hp > 0 and (b < 0 or g.hp > s.segs[b].hp):
				b = i
	return b


## Page `wallCount(cfg)`.
static func wall_count(s: TakeoverState, C: TakeoverContent) -> int:
	if s.cfg.pv.contains(PV_SPLIT):
		return maxi(0, C.lv("compN"))
	var w: BWheelData = C.wheels.get(s.cfg.arch, null)
	return maxi(0, s.cfg.wall_n + (w.wall_param if w != null else 0))


## Page `sealCount(cfg)`.
static func seal_count(s: TakeoverState, C: TakeoverContent) -> int:
	var w: BWheelData = C.wheels.get(s.cfg.arch, null)
	return maxi(0, s.cfg.seal_n + (w.seal_param if w != null else 0))


static func _wall_ok(s: TakeoverState, b: int) -> bool:
	var a: TakeoverSegmentState = s.segs[b]
	var c: TakeoverSegmentState = s.segs[TakeoverState.wrap(b + 1)]
	return a.owner == TakeoverSegmentState.OWNER_CORP and c.owner == TakeoverSegmentState.OWNER_CORP and a.hp > 0 and c.hp > 0


static func _live_corp(s: TakeoverState, i: int) -> bool:
	return s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and s.segs[i].hp > 0


## Page `wallPick(s)`: the boundaries (b = between b and b+1) the corp walls now, by the wheel's wall rule (the
## split rule of the compartments variant), ascending.
static func wall_pick(s: TakeoverState, C: TakeoverContent) -> Array:
	var n: int = wall_count(s, C)
	if n <= 0:
		return []
	var w: BWheelData = C.wheels.get(s.cfg.arch, null)
	var rule: String = WALL_SPLIT if s.cfg.pv.contains(PV_SPLIT) else (w.wall_rule if w != null and w.wall_rule != "" else WALL_KEY)
	var c: Array = []
	var N: int = TakeoverState.N
	match rule:
		WALL_KEY:
			var k: int = key_seg(s)
			if k >= 0:
				c = [TakeoverState.wrap(k - 1), k]
		WALL_PTR:
			for p in TakeoverRules.ptrs(s):
				var i: int = TakeoverState.wrap(int(p) - s.rot)
				c.append(TakeoverState.wrap(i - 1))
				c.append(i)
		WALL_SPLIT:
			var cuts: Array = []
			for k in n:
				var runs: Array = []
				for a in N:
					if not _live_corp(s, a) or (_live_corp(s, TakeoverState.wrap(a - 1)) and not cuts.has(TakeoverState.wrap(a - 1))):
						continue
					var e: int = a
					var ln: int = 1
					while _live_corp(s, TakeoverState.wrap(e + 1)) and not cuts.has(e) and ln < N:
						e = TakeoverState.wrap(e + 1)
						ln += 1
					if ln >= 2:
						runs.append([a, ln])
				if runs.is_empty():
					break
				runs = ProtoNum.sort_total(runs, func(r: Array) -> int: return -int(r[1]), func(r: Array) -> int: return int(r[0]))
				var b: int = TakeoverState.wrap(int(runs[0][0]) + int(runs[0][1]) / 2 - 1)
				if not _wall_ok(s, b):
					break
				cuts.append(b)
			c = cuts
		WALL_RING:
			var k: int = key_seg(s)
			if k >= 0:
				c.append(TakeoverState.wrap(k - 1))
				c.append(k)
				for d in range(2, C.lv("citadelArc") + 1):
					c.append(TakeoverState.wrap(k - d))
					c.append(TakeoverState.wrap(k + d - 1))
		WALL_ARC:
			var best: Array = []
			for a in N:
				if s.segs[a].is_ours() and not s.segs[TakeoverState.wrap(a - 1)].is_ours():
					var e: int = a
					var ln: int = 1
					while s.segs[TakeoverState.wrap(e + 1)].is_ours() and ln < N:
						e = TakeoverState.wrap(e + 1)
						ln += 1
					if best.is_empty() or ln > int(best[2]):
						best = [a, e, ln]
			if not best.is_empty():
				var r: int = -1
				var l: int = -1
				for d in range(1, N):
					if r < 0 and _wall_ok(s, TakeoverState.wrap(int(best[1]) + d)):
						r = TakeoverState.wrap(int(best[1]) + d)
					if l < 0 and _wall_ok(s, TakeoverState.wrap(int(best[0]) - d - 1)):
						l = TakeoverState.wrap(int(best[0]) - d - 1)
				if r >= 0:
					c.append(r)
				if l >= 0:
					c.append(l)
		_:
			assert(false, "wall rule %s has no pick" % rule)
	var out: Array = []
	for b in c:
		if not out.has(b) and _wall_ok(s, b):
			out.append(b)
	out = out.slice(0, n)
	IdSort.sort_ids(out)
	return out


## Page `sealPick(s)`: the corp segments it seals now, by the wheel's seal rule. None when you own sealMaxOwned or
## more, or the corp has fewer than sealMinCorp; never a segment sealed last turn; at most corp count - 1.
static func seal_pick(s: TakeoverState, C: TakeoverContent) -> Array:
	var n0: int = seal_count(s, C)
	if n0 <= 0 or s.owned() >= C.lv("sealMaxOwned"):
		return []
	var corp: Array = []
	for i in s.segs.size():
		if _live_corp(s, i):
			corp.append(i)
	if corp.size() < C.lv("sealMinCorp"):
		return []
	var n: int = mini(n0, corp.size() - 1)
	var prev: Array = s.flags.get("sealPrev", [])
	var cand: Array = corp.filter(func(i: int) -> bool: return not prev.has(i))
	var weak := func(a: Array) -> Array: return ProtoNum.sort_total(a, func(i: int) -> int: return s.segs[i].hp, func(i: int) -> int: return i)
	var w: BWheelData = C.wheels.get(s.cfg.arch, null)
	var rule: String = w.seal_rule if w != null and w.seal_rule != "" else SEAL_WEAK
	var order: Array = []
	match rule:
		SEAL_HIT:
			var ds: Dictionary = s.flags.get("dmgSeg", {})
			order = ProtoNum.sort_total(cand, func(i: int) -> int: return -int(ds.get(i, 0)), func(i: int) -> int: return s.segs[i].hp, func(i: int) -> int: return i)
		SEAL_KEY:
			var k: int = key_seg(s)
			order = cand.filter(func(i: int) -> bool: return i == k) + weak.call(cand.filter(func(i: int) -> bool: return i != k))
		SEAL_PTR:
			for p in TakeoverRules.ptrs(s):
				var i0: int = TakeoverState.wrap(int(p) - s.rot)
				for t in TakeoverState.N:
					var j: int = TakeoverState.wrap(i0 + t)
					if cand.has(j) and not order.has(j):
						order.append(j)
						break
			order = order + weak.call(cand.filter(func(i: int) -> bool: return not order.has(i)))
		_:
			order = weak.call(cand)
	return order.slice(0, n)


## Page `sealSet(s, S)`: the corp seals these segments (SEALED, and the snapshot sealFix restores).
static func seal_set(s: TakeoverState, list: Array) -> void:
	var snap: Dictionary = s.flags.get("sealSnap", {})
	for i in list:
		s.sealed.append(i)
		var g: TakeoverSegmentState = s.segs[i]
		g.st[TakeoverHit.ST_SEALED] = 1
		snap[i] = {"virus": g.virus, "st": g.st.duplicate(), "mark": s.marks.has(i)}
	s.flags["sealSnap"] = snap


## Page `crushPick(s)`: your toughest live segment a CRUSH can break (integrity <= the crush), else your toughest.
static func crush_pick(s: TakeoverState) -> int:
	var b: int = -1
	var cap: int = s.cfg.crush_dmg
	for j in s.segs.size():
		var g: TakeoverSegmentState = s.segs[j]
		if g.is_ours() and g.hp > 0 and g.hp <= cap and (b < 0 or g.hp > s.segs[b].hp):
			b = j
	if b < 0:
		for j in s.segs.size():
			var g: TakeoverSegmentState = s.segs[j]
			if g.is_ours() and g.hp > 0 and (b < 0 or g.hp > s.segs[b].hp):
				b = j
	return b


## Page `wavePick(s)`: the first segment of your longest held arc (going up the board), {} when you hold none.
static func wave_pick(s: TakeoverState) -> Dictionary:
	var N: int = TakeoverState.N
	var us := func(i: int) -> bool: return s.segs[TakeoverState.wrap(i)].is_ours() and s.segs[TakeoverState.wrap(i)].hp > 0
	var best_a: int = -1
	var best_l: int = 0
	for a in N:
		if us.call(a) and not us.call(a - 1):
			var ln: int = 1
			while us.call(a + ln) and ln < N:
				ln += 1
			if best_a < 0 or ln > best_l:
				best_a = a
				best_l = ln
	if best_a < 0:
		return {}
	return {"k": AIM_WAVE, "i": best_a, "dir": 1}


## Page `wavePath(s, aim)`: the segments a wave aimed at `aim` hits now: {path: [{j, d, sealed}], stop}.
static func wave_path(s: TakeoverState, aim: Dictionary) -> Dictionary:
	var path: Array = []
	var stop: String = "end"
	if aim.is_empty():
		return {"path": path, "stop": "none"}
	var j: int = int(aim["i"])
	var dir: int = int(aim["dir"])
	for m in s.cfg.wave_l:
		if m > 0:
			var pj: int = int(path[m - 1]["j"])
			if TakeoverRules.wl_blocked(s.pw, pj, dir, 1):
				stop = "wall"
				break
			j = TakeoverState.wrap(pj + dir)
		var g: TakeoverSegmentState = s.segs[j]
		if not g.is_ours() or g.hp <= 0:
			stop = "none" if m == 0 else "gap"
			break
		var sl: bool = TakeoverHit.is_ps(s, j)
		path.append({"j": j, "d": s.cfg.wave_b + s.cfg.wave_s * m, "sealed": sl})
		if sl:
			stop = "seal"
			break
	return {"path": path, "stop": stop}
