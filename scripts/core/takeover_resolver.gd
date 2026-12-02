class_name TakeoverResolver
extends RefCounted
## END TURN of a Takeover fight (ENGINE_ORDER A3 steps 1-16, A5 healthTick, the post-resolve redraw; page resolve,
## endTurn, firePointers, proto, statusEnd, healthTick). The order of resolution is the engine's; what each
## protocol, plan step, status, implant, POWER and junk card does there is content: their ops (protocol `proto`,
## plan step ops, boss variant ops) and their hook rows (end.pre, end.energy_left, end.hand, end.marks, end.ticks,
## pointer.lands_*, proto.run, end.status, end.health, turn.energy, end.clean). Every act records its board changes
## in the event's trace (TakeoverEvent.record), which the forecast hands to the screen. Pure: the state and its fight
## stream are the only inputs; the forecast runs this same code on copies (TakeoverForecast).

## A3 step numbers of the trace (ENGINE_ORDER A3).
## Corp status keys the engine itself reads (closed enumeration of the engine; slice S5 moved them out of the lines).
const ST_WALL := "WALL"
## V59a (SY16): the implant that makes every TURRET / NODE you own fire at END TURN (page `cfg.imp.PILOTLIGHT`).
const IMP_PILOTLIGHT := "PILOTLIGHT"
const ST_ADAPT := "ADAPT"
const STEP_PRE := 1
const STEP_ESC := 3
const STEP_ENERGY := 4
const STEP_TICKS := 5
const STEP_CHARGES := 6
const STEP_WALLS := 7
const STEP_POINTERS := 8
const STEP_SPIN2 := 9
const STEP_BROOD := 10
const STEP_PLAN := 11
const STEP_EXTRA := 12
const STEP_COUNTER := 13
const STEP_ESCALATE := 14
const STEP_CLEAN := 15
const STEP_HEALTH := 16
## Trace source kinds.
const SRC_STATUS := "status"
## SY28: the trace label of the OVERRIDE hits at the END TURN clean-up.
const LABEL_G1_WEAR := "OVERRIDE"
const SRC_HOOK := "hook"
const SRC_VIRUS := "virus"
const SRC_CHARGE := "charge"
const SRC_POINTER := "pointer"
const SRC_PROTOCOL := "protocol"
const SRC_PLAN := "plan"
const SRC_COUNTER := "counter"
const SRC_ESCALATION := "escalation"
const SRC_HEALTH := "health"
## The plan act's type (page "SEQ") and the boss's CORE type.
const ACT_PLAN := "SEQ"
const TYPE_CORE := "CORE"
## The protocol types that trace the runner directly when the strength row's hit column is above 0 (A5.5;
## page proto `trace()` on TURRET VOLLEY and NODE TRACE).
const TRACE_TYPES: Array[String] = ["TURRET", "NODE"]
## The GHOST pointer's position (page const GHOST).
const GHOST_POS := 2
## The fight flag of the boss variant whose FIREWALLs scrub their neighbors (page scrubC).
const FLAG_SCRUB_FW := "boss_scrub_fw"
## The hooks' prio below which health_mod rows run before the plan penalty and direct trace (A5: BURN, TRACED,
## then CRUSH / WAVE and trace, then SHROUD).
const HEALTH_PEN_PRIO := 2
const OP_DEFUSE := "defuse"
## The END TURN report shows the next spins this far ahead; the page generates those intents then (endTurn's log
## line, page L1583 intentTo(s, s.turn + 3)), and the digest's intents include them.
const NEXT_SPINS_SHOWN := 3
const OUTCOME_LOST := "lost"
## SY26: the trace label of an AUTOCLAVE barrier crossing.
const LABEL_B1_CROSS := "b1.cross"


## Registers the armed-types reader of card play (TakeoverRules.armed_types_fn: DISARM, SNAP NUDGE).
static func register() -> void:
	if not TakeoverRules.armed_types_fn.is_valid():
		TakeoverRules.armed_types_fn = armed_types


## Page `armedTypes(s)`: the corp types this END TURN arms as the fight stands, in arming order: the resolver run on
## a copy with the disarms cleared. The pointer intents the copy generates are kept (the page's copy shares them).
static func armed_types(s: TakeoverState, C: TakeoverContent) -> Array:
	var t: TakeoverState = s.copy()
	t.disarm = []
	var ev: TakeoverEvent = resolve(t, C)
	keep_intents(s, t)
	var out: Array = []
	if C.lv("corpAllAct") != 0:  # SY35 (CORPACT): every type that acts (ev.ran) is a DISARM target
		for r in ev.ran:
			out.append(r)
		return out
	for a in ev.arm:
		if not out.has(a["type"]):
			out.append(a["type"])
	return out


## Page `armedAfter(s, extra)`: the corp types this END TURN would arm with the spin moved `extra` more (the resolver
## on a copy, disarms kept), in arming order (SNAP NUDGE).
static func armed_after(s: TakeoverState, C: TakeoverContent, extra: int) -> Array:
	var t: TakeoverState = s.copy()
	t.nudge += extra
	var ev: TakeoverEvent = resolve(t, C)
	keep_intents(s, t)
	var out: Array = []
	for a in ev.arm:
		if not out.has(a["type"]):
			out.append(a["type"])
	return out


## Copies the pointer intents a copy `t` generated past the end of `s`'s (the page's cloneS shares the arrays).
static func keep_intents(s: TakeoverState, t: TakeoverState) -> void:
	for k in range(s.intent.size(), t.intent.size()):
		s.intent.append(t.intent[k])
		s.intent2.append(t.intent2[k])


## Page `endTurn(s)`: resolve, then the hand is discarded (junk with an end.clean exhaust row is exhausted), the
## next turn's energy and the redraw. Returns the END TURN's event.
static func end_turn(s: TakeoverState, C: TakeoverContent) -> TakeoverEvent:
	var left: int = s.en
	var ev: TakeoverEvent = resolve(s, C)
	for c in s.deck.hand:
		if _exhausts_at_end(C, c.k):
			s.deck.exh.append(c)
		else:
			s.deck.discard.append(c)
	s.deck.hand = []
	var en: int = s.cfg.energy + s.bonus_e
	for e in TakeoverHooks.rows(s, C, "rule_mod", "energy_turn_add"):
		var v: int = int(TakeoverAmt.value(e["row"].get("n", 0), TakeoverOpContext.make(s, C), C))
		en += v * (TakeoverRules.echo(s, C) if int(e["rank"]) == TakeoverHooks.RANK_POWER and C.cards.has(e["src"]) else 1)
	var carry: int = TakeoverHooks.rule_n(s, C, "energy_carry")
	if carry > 0:
		en += mini(carry, left - ev.oc)
	s.en = en
	s.bonus_e = 0
	var x := TakeoverOpContext.make(s, C)
	x.ev = ev
	for e in TakeoverHooks.rows(s, C, "trigger", "turn.energy"):
		if int(e["rank"]) == TakeoverHooks.RANK_POWER:
			var e0: int = s.en
			_run_row(s, e, x, -1)
			if C.cards.has(e["src"]):
				s.en += (s.en - e0) * (TakeoverRules.echo(s, C) - 1)
	if s.flags.get("drainOn", false) or TakeoverRules.cnt_key(s, "drain"):
		s.en = mini(s.en, C.lv("cntDrainCap"))
		s.flags.erase("drainOn")
	for e in TakeoverHooks.rows(s, C, "trigger", "turn.energy"):
		if int(e["rank"]) != TakeoverHooks.RANK_POWER:
			_run_row(s, e, x, -1)
	s.flags["nPlayed"] = 0
	s.flags["drawnT"] = 0
	s.flags["twiceN"] = 0
	if TakeoverG1.on(s):
		s.g1edge = false  # SY28: EDGE and the CHAIN RUNNER discount are per turn
		s.g1cd = 0
	var ck: int = TakeoverHooks.rule_n(s, C, "chain_keep")
	s.chain = mini(s.chain, ck) if TakeoverHooks.has_row(s, C, "rule_mod", "chain_keep") else 0
	s.chain_e = 0
	s.flags["zd"] = true
	s.free_n = 0
	s.kinds = {}
	for f in ["cpUsed", "atUsed", "lw", "gunUsed", "twinUsed", "slipUsed", "synChainUsed", "chainFree", "freeN"]:
		s.flags.erase(f)
	if s.outcome == "":
		TakeoverRules.draw(s, s.draw_pen, C)
		s.drawing = true
		for k in s.bonus_d:
			TakeoverRules.draw1(s, C)
		s.drawing = false
	s.bonus_d = 0
	s.draw_pen = 0
	if s.outcome == "":
		TakeoverSetup.intent_to(s, s.turn + NEXT_SPINS_SHOWN, C)
	return ev


static func _exhausts_at_end(C: TakeoverContent, k: String) -> bool:
	var j: BJunkData = C.junk.get(k, null)
	if j == null:
		return false
	for r in j.ops.get("base", []):
		if String(r.get("op", "")) == "trigger" and String(r.get("on", "")) == "end.clean":
			for o in r.get("then", []):
				if String(o.get("op", "")) == "junk_exhaust":
					return true
	return false


## Page `resolve(s)`: END TURN in A3 order. Returns the event (its trace holds every change).
## SY17 (V59b, the page's wrapper): on turn 1 a tier 2 fight (cfg.t2_open_*) plays without its t2Ctr counter and t2Pro TURRET / NODE
## protocol damage (the opening rule: the first END TURN never breaks the start segment); they are restored after that one resolve.
static func resolve(s: TakeoverState, C: TakeoverContent) -> TakeoverEvent:
	var cf: TakeoverFightConfig = s.cfg
	if s.turn != 1 or cf == null or (cf.t2_open_ctr == 0 and cf.t2_open_pro == 0) or cf.pro.is_empty():
		return _resolve0(s, C)
	var k0: int = cf.counter
	var t0: int = int(cf.pro["turret"])
	var n0: int = int(cf.pro["node"])
	cf.counter -= cf.t2_open_ctr
	cf.pro["turret"] = t0 - cf.t2_open_pro
	cf.pro["node"] = n0 - cf.t2_open_pro
	var ev: TakeoverEvent = _resolve0(s, C)
	cf.counter = k0
	cf.pro["turret"] = t0
	cf.pro["node"] = n0
	return ev


static func _resolve0(s: TakeoverState, C: TakeoverContent) -> TakeoverEvent:
	var ev := TakeoverEvent.new()
	if s.outcome != "":
		return ev
	var x := TakeoverOpContext.make(s, C)
	x.ev = ev
	ev.t0 = s.turn
	ev.hp0 = s.rhp
	s.ph = "end"
	var sand: int = int(s.cfg.g1.get("sand", 0))  # SY28 SANDBAG: each wedge of yours has at least `sand` GUARD first
	if sand > 0:
		for i in s.segs.size():
			if s.segs[i].is_ours() and not int(s.guard.get(i, 0)) >= sand:
				s.guard[i] = sand
	# 1. seals drop, preResolve
	var b: PackedInt32Array = TakeoverEvent.board(s)
	_seal_drop(s, ev, C)
	_pre_resolve(s, x)
	ev.record(s, b, STEP_PRE, SRC_HOOK, -1, "end.pre")
	# 2. own0
	var own0: Array = []
	for g in s.segs:
		own0.append(g.owner)
	# 3. escalation counts
	var n0: int = esc_n(s)
	var m0: int = ramp_n(s)
	ev.esc = maxi(0, n0 - 1) if s.stall else n0
	ev.esc_step = not s.stall and n0 > 0
	ev.ramp = maxi(0, m0 - 1) if s.stall else m0
	s.esc_d = ramp_dmg(s, ev.ramp)
	# 4. unspent energy, junk in hand, mark ticks
	b = TakeoverEvent.board(s)
	if s.en > 0:
		for e in TakeoverHooks.rows(s, C, "trigger", "end.energy_left"):
			if TakeoverRules.ours(s).is_empty():
				break
			ev.oc = _energy_used(e["row"], x, C)
			_run_row(s, e, x, -1)
	for e in TakeoverHooks.rows(s, C, "trigger", "end.hand"):
		for k in _copies(s, e):
			_run_row(s, e, x, -1)
	TakeoverHooks.fire(s, "end.marks", x)
	ev.record(s, b, STEP_ENERGY, SRC_HOOK, -1, "end.energy")
	# 5. virus ticks (corp, CORRODE, yours), the wheel's clears
	_ticks(s, x)
	# 6. charges
	b = TakeoverEvent.board(s)
	var step: Dictionary = TakeoverPlan.step_at(s, s.turn, C)
	_defuse_pre(s, step, x)
	_charges_tick(s, x)
	if TakeoverRules.cnt_key(s, "defuse") and not s.charges.is_empty():
		s.charges.pop_front()
	ev.record(s, b, STEP_CHARGES, SRC_CHARGE, -1, "charges")
	# 7. walls down
	if not s.walls.is_empty():
		ev.walls_down = s.walls.duplicate()
		s.walls = []
		s.cs.erase(ST_WALL)
	# 8. spin + pointers
	ev.spin = TakeoverRules.spin_now(s, C)
	if TakeoverBoss1.on(s):
		_b1_cross(s, ev, ev.spin, C)
	s.rot = TakeoverState.wrap(s.rot + ev.spin)
	_fire_pointers(s, x, 1)
	# 9. second spin
	var s2: Variant = spin2_now(s, C)
	if s2 != null:
		ev.spin2 = int(s2)
		if TakeoverBoss1.on(s):
			_b1_cross(s, ev, int(s2), C)
		s.rot = TakeoverState.wrap(s.rot + int(s2))
		_fire_pointers(s, x, 2)
	# 10. brood
	b = TakeoverEvent.board(s)
	_brood(s, C)
	ev.record(s, b, STEP_BROOD, SRC_PROTOCOL, -1, "BROOD")
	# 11. plan step
	_plan_run(s, step, x)
	if TakeoverBoss1.on(s):
		TakeoverBoss1.seal(s, ev, C)  # SY26: the quarantine takes hold where a plan step would seal (W.4)
	# 12. boss CORE, LOCK ON, FAILOVER
	if s.cfg.boss and s.bp == 3 and TakeoverBoss1.stub_on(s):
		for i in s.segs.size():
			if s.segs[i].type == TYPE_CORE and s.segs[i].owner == TakeoverSegmentState.OWNER_CORP:
				if not ev.ran.has(TYPE_CORE):
					ev.ran.append(TYPE_CORE)
					ev.extra.append(i)
					_act_fire(s, x, i, STEP_EXTRA, SRC_PROTOCOL)
				break
	# V59a PILOT LIGHT (SY16, gap1130): every TURRET and NODE you own that is not locked on also fires here, pilotN times in all.
	var pilot: bool = s.cfg.has_imp(IMP_PILOTLIGHT)
	var lk: Array = s.lockon.duplicate()
	if pilot:
		for i in s.segs.size():
			if TakeoverEffects.is_gun(s.segs[i]) and not lk.has(i):
				lk.append(i)
	for i in lk:
		if s.segs[int(i)].is_ours():
			ev.extra.append(int(i))
			_act_fire(s, x, int(i), STEP_EXTRA, SRC_POINTER)
			if pilot and not s.lockon.has(i) and s.segs[int(i)].is_ours():
				for _n in range(1, C.lv("pilotN")):
					_act_fire(s, x, int(i), STEP_EXTRA, SRC_POINTER)
	if String(s.cfg.cnt.get("k", "")) == "failover":
		b = TakeoverEvent.board(s)
		_failover(s, C)
		ev.record(s, b, STEP_EXTRA, SRC_PROTOCOL, -1, "FAILOVER")
	# 13. counterattack
	_counterattack(s, x)
	# 14. boss phase, escalation step, soft opening end
	b = TakeoverEvent.board(s)
	_boss_check(s, ev, C)
	if ev.esc_step and s.cfg.esc_hp > 0 and (cap_off(s) or s.esc_steps * s.cfg.esc_hp < s.cfg.esc_hp_max):
		s.esc_steps += 1
		for g in s.segs:
			if g.owner == TakeoverSegmentState.OWNER_CORP:
				g.hp += s.cfg.esc_hp
	if not s.cfg.soft.is_empty() and s.turn == int(s.cfg.soft["turns"]) and int(s.cfg.soft["hp"]) > 0:
		for g in s.segs:
			if g.owner == TakeoverSegmentState.OWNER_CORP:
				g.hp += int(s.cfg.soft["hp"])
	ev.record(s, b, STEP_ESCALATE, SRC_ESCALATION, -1, "ESCALATION")
	# 15. clean-up
	b = TakeoverEvent.board(s)
	for i in s.flags.get("ps", []):
		if int(i) < s.segs.size() and not TakeoverEffects.is_sealed(s, int(i)):
			s.segs[int(i)].st.erase(TakeoverHit.ST_SEALED)
	s.pw = []
	s.flags["ps"] = []
	s.flags["psPay"] = {}
	_status_end(s, x)
	ev.record(s, b, STEP_CLEAN, SRC_STATUS, -1, "end.status")
	s.jam = false
	s.nudge = 0
	s.rev = false
	s.blackout = false
	s.lockon = []
	if TakeoverG1.on(s):
		b = TakeoverEvent.board(s)
		TakeoverG1.wear(s, x)  # SY28 OVERRIDE (its own trace step, so the trace still replays to the end board)
		ev.record(s, b, STEP_CLEAN, SRC_HOOK, -1, LABEL_G1_WEAR)
	var kg: Dictionary = _keep_guard(s, C)
	if int(s.cfg.g1.get("fort", 0)) != 0 and int(s.guard.get(0, 0)) > 0 and s.segs[0].is_ours():  # SY28 FORTIFIER: the beachhead
		kg[0] = maxi(int(kg.get(0, 0)), int(s.guard[0]))
	s.guard = kg
	s.cm = {}
	s.bulwark = 0
	s.scram = TakeoverG1.carry(s) if TakeoverG1.on(s) else []  # SY28 SIGNAL BOOST keeps its scrambles
	s.disarm = []
	s.flags["gpaid"] = {}
	s.flags["spoofUsed"] = false
	if s.stall:
		s.esc_delay += 1
	s.stall = false
	s.esc_d = 0
	s.turn += 1
	s.ph = "play"
	# 16. health, win / lose
	b = TakeoverEvent.board(s)
	_health_tick(s, x, own0)
	ev.record(s, b, STEP_HEALTH, SRC_HEALTH, -1, "health")
	var o: int = s.owned()
	if o == TakeoverState.N:
		s.outcome = "won"
	elif o == 0:
		s.outcome = OUTCOME_LOST
	if TakeoverBoss1.on(s) and s.outcome == "":
		TakeoverBoss1.next_outline(s, C)  # SY26: page b1Next, the outline for the coming END TURN
	return ev


# ------------------------------------------------------------------------------------------- escalation (page)

## Page `escN(s)`: the escalation step now (0 before cfg.escFrom; 0 = never).
static func esc_n(s: TakeoverState) -> int:
	var t: int = s.turn - s.esc_delay
	return t - s.cfg.esc_from + 1 if s.cfg.esc_from > 0 and t >= s.cfg.esc_from else 0


## Page `capOff(s)`: the soft caps have lifted.
static func cap_off(s: TakeoverState) -> bool:
	return s.cfg.esc_from > 0 and s.cfg.esc_cap_turns > 0 and s.turn - s.esc_delay >= s.cfg.esc_from + s.cfg.esc_cap_turns


## Page `escArms(s, n)`: the corp types escalation arms (the first escArmN of the escalation order).
static func esc_arms(s: TakeoverState, n: int) -> Array:
	var v: int = n * s.cfg.esc_arm
	if not cap_off(s):
		v = mini(v, s.cfg.esc_arm_max)
	return Array(s.esc_order).slice(0, maxi(0, v))


## Page `rampN(s)`.
static func ramp_n(s: TakeoverState) -> int:
	var t: int = s.turn - s.esc_delay
	return t - s.cfg.esc_dmg_from + 1 if s.cfg.esc_dmg_from > 0 and t >= s.cfg.esc_dmg_from else 0


## Page `rampDmg(s, m)`: the damage the ramp adds to corp protocol and counterattack hits.
static func ramp_dmg(s: TakeoverState, m: int) -> int:
	var c: TakeoverFightConfig = s.cfg
	if c.esc_dmg_every <= 0:
		return 0
	var v: int = c.esc_dmg * (m / c.esc_dmg_every)
	if cap_off(s):
		return mini(v, c.esc_dmg_max) + c.esc_dmg * (s.turn - s.esc_delay - c.esc_from - c.esc_cap_turns + 1)
	return mini(v, c.esc_dmg_max)


## Page `spin2Now(s)`: the second (back) spin of a wheel that spins twice, null for the others.
static func spin2_now(s: TakeoverState, C: TakeoverContent) -> Variant:
	var w: BWheelData = C.wheels.get(s.cfg.arch, null)
	if w == null or not w.spins_back or TakeoverRules.soft_on(s):
		return null
	TakeoverSetup.intent_to(s, s.turn, C)
	return 0 if s.jam or s.stall else s.intent2[s.turn - 1]


# ------------------------------------------------------------------------------------------- steps

## SY26 (ENGINE_ORDER W.3): the AUTOCLAVE barrier crossing of spin `d`, before the rotation changes (a trace act of the pointer step).
static func _b1_cross(s: TakeoverState, ev: TakeoverEvent, d: int, C: TakeoverContent) -> void:
	var b: PackedInt32Array = TakeoverEvent.board(s)
	TakeoverBoss1.cross(s, ev, s.rot, d, C)
	ev.record(s, b, STEP_POINTERS, SRC_PROTOCOL, -1, LABEL_B1_CROSS)


static func _seal_drop(s: TakeoverState, ev: TakeoverEvent, C: TakeoverContent) -> void:
	if TakeoverBoss1.on(s):
		TakeoverBoss1.seal_drop(s, ev, C)
		return
	var prev: Array = s.sealed.duplicate()
	for i in prev:
		s.segs[int(i)].st.erase(TakeoverHit.ST_SEALED)
	s.flags["sealPrev"] = prev
	s.sealed = []
	s.flags["sealSnap"] = {}
	ev.seals_down = prev


## Page preResolve: the end.pre rows in prio order. Rows of one prio that each heal the same selector by an amount
## are summed into one heal (page: OVERWATCH and OVERSEER add one sum to the weakest segment).
static func _pre_resolve(s: TakeoverState, x: TakeoverOpContext) -> void:
	var rows: Array[Dictionary] = TakeoverHooks.rows(s, x.C, "trigger", "end.pre")
	var k: int = 0
	while k < rows.size():
		var e: Dictionary = rows[k]
		var sel: String = _single_heal_sel(e["row"])
		if sel == "":
			_run_row(s, e, x, -1)
			k += 1
			continue
		var tot: int = 0
		var j: int = k
		while j < rows.size() and int(rows[j]["row"].get("prio", 0)) == int(e["row"].get("prio", 0)) and _single_heal_sel(rows[j]["row"]) == sel:
			var r: Dictionary = rows[j]["row"]
			if not r.has("if") or TakeoverEffects.cond(r["if"], x):
				tot += int(TakeoverAmt.value((r["then"] as Array)[0]["n"], x, x.C))
			j += 1
		if tot > 0:
			TakeoverEffects.run(s, [{"op": "heal", "sel": sel, "n": tot}], x)
		k = j


static func _single_heal_sel(r: Dictionary) -> String:
	var t: Array = r.get("then", [])
	if t.size() == 1 and String(t[0].get("op", "")) == "heal" and not r.has("every") and not r.has("once"):
		return String(t[0].get("sel", ""))
	return ""


## Runs one live trigger row (its if / then) for segment `seg`.
static func _run_row(s: TakeoverState, e: Dictionary, x: TakeoverOpContext, seg: int) -> void:
	var r: Dictionary = e["row"]
	var hx: TakeoverOpContext = x.derive(seg)
	if r.has("if") and not TakeoverEffects.cond(r["if"], hx):
		return
	TakeoverEffects.run(s, r["then"], hx)


## How many times a row runs: once, or once per copy in hand for a junk card's row (page counts LEAK / BURN cards).
static func _copies(s: TakeoverState, e: Dictionary) -> int:
	if int(e["rank"]) != TakeoverHooks.RANK_JUNK:
		return 1
	var n: int = 0
	for c in s.deck.hand:
		if c.k == String(e["src"]):
			n += 1
	return n


## The energy an end.energy_left row spends: the count its heal amount multiplies the lever by (page ev.oc).
static func _energy_used(r: Dictionary, x: TakeoverOpContext, C: TakeoverContent) -> int:
	for o in r.get("then", []):
		var n: Variant = o.get("n", 0)
		if n is Dictionary and (n as Dictionary).has("mul") and (n["mul"] is Dictionary) and (n["mul"] as Dictionary).has("count"):
			return int(TakeoverAmt.value(n["mul"], x, C))
	return 0


## A3.5: corp virus ticks (virusDmg through the virus_tick rows, read before the stack drops), the end.ticks rows
## of each corp segment (CORRODE through corrode_tick), your segments' virus ticks, then the wheel's clears
## (QUARANTINE, the scrubbing variant, PURGE).
static func _ticks(s: TakeoverState, x: TakeoverOpContext) -> void:
	var C: TakeoverContent = x.C
	var ev: TakeoverEvent = x.ev
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		if g.owner == TakeoverSegmentState.OWNER_CORP and g.virus > 0:
			var b: PackedInt32Array = TakeoverEvent.board(s)
			var d: int = TakeoverHooks.damage(s, C, "virus_tick", s.cfg.virus_dmg, i, TakeoverHit.SRC_VIRUS, false, x.derive(i))
			g.virus -= 1
			var pa: Array = ev.push_act("", -1, "")
			ev.src = "virus"
			TakeoverHit.hit(s, i, d, x, TakeoverHit.SRC_VIRUS)
			ev.pop_act(pa)
			ev.record(s, b, STEP_TICKS, SRC_VIRUS, i, "virus")
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		if g.owner == TakeoverSegmentState.OWNER_CORP:
			var b: PackedInt32Array = TakeoverEvent.board(s)
			s.flags["tickStage"] = "corrode_tick"
			for e in TakeoverHooks.rows(s, C, "trigger", "end.ticks", i):
				if int(e["rank"]) == TakeoverHooks.RANK_SEG and s.segs[i].owner == TakeoverSegmentState.OWNER_CORP:
					_run_row(s, e, x, i)
			s.flags.erase("tickStage")
			ev.record(s, b, STEP_TICKS, SRC_STATUS, i, "end.ticks")
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		if g.is_ours() and g.virus > 0 and not TakeoverBoss1.q_sealed(s, i):
			var b: PackedInt32Array = TakeoverEvent.board(s)
			g.virus -= 1
			ev.src = "virus"
			TakeoverHit.hit(s, i, int(s.cfg.pro["virus"]), x, TakeoverHit.SRC_VIRUS)
			ev.record(s, b, STEP_TICKS, SRC_VIRUS, i, "virus")
	var b2: PackedInt32Array = TakeoverEvent.board(s)
	if TakeoverRules.cnt_key(s, "quar"):
		for g in s.segs:
			if g.owner == TakeoverSegmentState.OWNER_CORP and g.virus > 0:
				g.virus = 0
	if s.cfg.boss and _variant_flag(s, C, FLAG_SCRUB_FW):
		_scrub_fw(s)
	if TakeoverRules.cnt_key(s, "purge"):
		s.marks = {}
	ev.record(s, b2, STEP_TICKS, SRC_PROTOCOL, -1, "clears")


## True when a boss variant of this fight carries fight flag `flag`.
static func _variant_flag(s: TakeoverState, C: TakeoverContent, flag: String) -> bool:
	for i in s.cfg.pv.length():
		var v: Dictionary = C.rules.boss_variants.get(s.cfg.pv.substr(i, 1), {})
		for o in v.get("ops", []):
			if String(o.get("op", "")) == "fight_flag" and String(o.get("flag", "")) == flag:
				return true
	return false


## Page scrubC: every live corp FIREWALL (not sealed) clears the virus of its corp neighbors (not sealed).
static func _scrub_fw(s: TakeoverState) -> void:
	var T: Array = []
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		if g.owner == TakeoverSegmentState.OWNER_CORP and g.hp > 0 and g.type == TakeoverHit.TYPE_FIREWALL and not TakeoverEffects.is_sealed(s, i):
			for j in TakeoverRules.nb(i):
				if not T.has(j):
					T.append(j)
	IdSort.sort_ids(T)
	for j in T:
		var h: TakeoverSegmentState = s.segs[j]
		if h.owner == TakeoverSegmentState.OWNER_CORP and h.hp > 0 and h.virus > 0 and not TakeoverEffects.is_sealed(s, j):
			h.virus = 0


## Page defusePre: a defuse op of this turn's plan step runs BEFORE the charges count down (JAM stops it).
static func _defuse_pre(s: TakeoverState, step: Dictionary, x: TakeoverOpContext) -> void:
	if step.is_empty() or s.jam:
		return
	for o in step["ops"]:
		if String(o.get("op", "")) == OP_DEFUSE:
			TakeoverEffects.run(s, [o], x)


## Page chargesTick: every charge counts down; those at 0 go off.
static func _charges_tick(s: TakeoverState, x: TakeoverOpContext) -> void:
	if s.charges.is_empty():
		return
	var keep: Array = []
	var now: Array = []
	for c in s.charges:
		var d: Dictionary = (c as Dictionary).duplicate()
		d["left"] = int(d["left"]) - 1
		if int(d["left"]) <= 0:
			now.append(d)
		else:
			keep.append(d)
	s.charges = keep
	for c in keep:
		x.ev.add_stop(STEP_CHARGES, TakeoverEvent.STOP_TICK, int(c["i"]), int(c["left"]), String(c.get("k", "")))
	TakeoverHit.fire_charges(s, now, x)


## Page firePointers(s, ev, pass): each pointer fires your segment or arms a corp type; escalation arms more
## (pass 1); every corp segment of each armed type (arming order) runs its protocol unless the type is disarmed.
static func _fire_pointers(s: TakeoverState, x: TakeoverOpContext, n_pass: int) -> void:
	var C: TakeoverContent = x.C
	var ev: TakeoverEvent = x.ev
	var armed: Array = []
	var soft: bool = TakeoverRules.soft_on(s)
	var times: int = maxi(1, TakeoverHooks.rule_n(s, C, "pointer_fire_times"))
	var landed: Array = []  # PRP2: your wedges a pointer (or the GHOST) landed on in this pass
	var cptr: Array = []  # SY35 (CORPACT): corp wedges a pointer landed on in this pass
	var esc_t: Array = []  # SY35 (CORPACT): the types escalation names (they act twice)
	var corp_all: bool = C.lv("corpAllAct") != 0
	for p in TakeoverRules.ptrs(s):
		var i: int = TakeoverState.wrap(int(p) - s.rot)
		ev.ptr.append(i)
		var g: TakeoverSegmentState = s.segs[i]
		if g.owner == TakeoverSegmentState.OWNER_CORP:
			TakeoverTrig2.on_pointer_corp(s, x, i)  # SY35 (DOSSIERCHIP)
			var b: PackedInt32Array = TakeoverEvent.board(s)
			ev.src = "pointer"
			TakeoverHooks.fire(s, "pointer.lands_corp", x, i)
			ev.record(s, b, STEP_POINTERS if n_pass == 1 else STEP_SPIN2, SRC_POINTER, i, "pointer")
		if g.is_ours():
			var b: PackedInt32Array = TakeoverEvent.board(s)
			TakeoverHooks.fire(s, "pointer.lands_ours", x, i)
			ev.record(s, b, STEP_POINTERS if n_pass == 1 else STEP_SPIN2, SRC_POINTER, i, "pointer")
			if s.cfg.all_act:
				if not landed.has(i):
					landed.append(i)
			else:
				for t in times:
					if t > 0 and not s.segs[i].is_ours():
						break
					_act_fire(s, x, i, STEP_POINTERS if n_pass == 1 else STEP_SPIN2, SRC_POINTER)
		elif not s.jam and not ev.fresh.has(i) and not (soft and not armed.has(g.type) and armed.size() >= int(s.cfg.soft["arm"])):
			ev.arm.append({"i": i, "type": g.type, "pass": n_pass, "esc": false})
			if corp_all:
				cptr.append(i)
			if not armed.has(g.type):
				armed.append(g.type)
	if TakeoverHooks.has_row(s, C, "rule_mod", "ghost_pointer"):
		var gi: int = TakeoverState.wrap(GHOST_POS - s.rot)
		if s.segs[gi].is_ours():
			ev.extra.append(gi)
			if s.cfg.all_act:
				if not landed.has(gi):
					landed.append(gi)
			else:
				_act_fire(s, x, gi, STEP_POINTERS if n_pass == 1 else STEP_SPIN2, SRC_POINTER)
	if s.cfg.all_act:
		_own_acts(s, x, n_pass, landed, times)
	if n_pass == 1 and not s.jam:
		for t in esc_arms(s, ev.esc):
			ev.arm.append({"i": -1, "type": t, "pass": 1, "esc": true})
			esc_t.append(t)
			if not armed.has(t):
				armed.append(t)
	if corp_all:
		_corp_acts(s, x, n_pass, armed, cptr, esc_t)
		return
	for t in armed:
		if ev.ran.has(t):
			continue
		ev.ran.append(t)
		if s.disarm.has(t) or s.perm_dis.has(t):
			ev.dis.append(t)
			continue
		var ix: Array = []
		for j in s.segs.size():
			if s.segs[j].owner == TakeoverSegmentState.OWNER_CORP and s.segs[j].type == t and not ev.fresh.has(j):
				ix.append(j)
		for j in ix:
			if s.segs[j].owner == TakeoverSegmentState.OWNER_CORP and s.segs[j].type == t:
				_act_fire(s, x, j, STEP_POINTERS if n_pass == 1 else STEP_SPIN2, SRC_PROTOCOL)


## SY35 (CORPACT, lever corpAllAct 1; page `corpActs`; designer 2026-12-02 "corp wedges act like yours"): the corp side of allAct. Pass 1: every
## corp wedge runs its protocol once, in ascending segment id; a wedge a pointer landed on this pass (`cptr`), or of a type escalation names
## (`esc_t`), runs it `pointed_acts` times (two full activations in a row, no doubled number). JAM: nothing acts. A DISARMed type (this END
## TURN or for good) does not act (listed in `ev.dis` once); a SEALED, SCRAMBLED or STUNNED wedge does not act at all (its second
## activation too); a wedge taken this END TURN (fresh) does not act; one that leaves the corp between its activations stops. The elite soft
## opening (turns 1..soft turns) keeps its cap: only the pointer-armed types plus the lowest-id types up to the cap, then escalation types.
## Pass 2 (GYRO): a type no pass has run acts as in pass 1; a pointed wedge of a type that already acted gets only its extra activation,
## unless a pass-1 pointer marked it (`ev.cmark`). `ev.cn[i]` = the activations that really ran; `ev.ran` = every type that acted or was disarmed.
static func _corp_acts(s: TakeoverState, x: TakeoverOpContext, n_pass: int, armed: Array, cptr: Array, esc_t: Array) -> void:
	if s.jam:
		return
	var ev: TakeoverEvent = x.ev
	var times: int = maxi(1, s.cfg.pointed_acts)
	var step: int = STEP_POINTERS if n_pass == 1 else STEP_SPIN2
	var allowed: Array = []
	var capped: bool = false
	if n_pass == 1 and TakeoverRules.soft_on(s) and not s.cfg.soft.is_empty():
		capped = true
		for t in armed:
			if not esc_t.has(t):
				allowed.append(t)
		for j in s.segs.size():
			if allowed.size() >= int(s.cfg.soft["arm"]):
				break
			var g: TakeoverSegmentState = s.segs[j]
			if g.owner == TakeoverSegmentState.OWNER_CORP and not ev.fresh.has(j) and not allowed.has(g.type):
				allowed.append(g.type)
		for t in esc_t:
			if not allowed.has(t):
				allowed.append(t)
	var first: Array = []
	var ix: Array = []
	for j in s.segs.size():
		if s.segs[j].owner == TakeoverSegmentState.OWNER_CORP and not ev.fresh.has(j):
			ix.append(j)
	for j in ix:
		var g: TakeoverSegmentState = s.segs[j]
		var t: String = g.type
		if g.owner != TakeoverSegmentState.OWNER_CORP:
			continue
		if ev.ran.has(t) and not first.has(t):
			if n_pass == 1 or not cptr.has(j) or ev.cmark.has(j) or s.disarm.has(t) or s.perm_dis.has(t):
				continue
			ev.cmark.append(j)
			_corp_act(s, x, j, t, times - 1, step)
			continue
		if n_pass == 1 and capped and not allowed.has(t):
			continue
		if n_pass != 1 and not armed.has(t):
			continue
		if not ev.ran.has(t):
			ev.ran.append(t)
			first.append(t)
		if s.disarm.has(t) or s.perm_dis.has(t):
			if not ev.dis.has(t):
				ev.dis.append(t)
			continue
		if cptr.has(j) and not ev.cmark.has(j):
			ev.cmark.append(j)
		_corp_act(s, x, j, t, times if (cptr.has(j) or esc_t.has(t)) else 1, step)


## One corp wedge's `n` activations (page `corpActs` act()): it stops when it left the corp, changed type, or a STUN stopped it; a switched-off
## wedge (SEALED, SCRAMBLED, STUNNED) does not act at all this END TURN, its second activation is skipped too.
static func _corp_act(s: TakeoverState, x: TakeoverOpContext, j: int, t: String, n: int, step: int) -> void:
	var ev: TakeoverEvent = x.ev
	for q in n:
		var g: TakeoverSegmentState = s.segs[j]
		if g.owner != TakeoverSegmentState.OWNER_CORP or g.type != t or ev.cstun.has(j):
			break
		var stun: bool = int(g.st.get(TakeoverHit.ST_STUN, 0)) > 0
		var live: bool = not stun and not TakeoverEffects.is_sealed(s, j) and not s.scram.has(j)
		if live:
			ev.cn[j] = int(ev.cn.get(j, 0)) + 1
		if stun:
			ev.cstun.append(j)
		_act_fire(s, x, j, step, SRC_PROTOCOL)
		if not live:
			break


## PRP2 (CB22, designer 2026-11-26 B): the order of your wedges' actions in an END TURN. Pass 1 (after the first spin): every wedge
## of yours still yours fires its normal action once, in ascending segment id; a wedge a pointer landed on this pass fires it
## `cfg.pointed_acts` times (x the pointer_fire_times rule), each a full activation, the extra ones directly after the first.
## A wedge taken this END TURN (fresh) or sealed does not fire; one that falls to the corp between its activations stops.
## Pass 2 (the second spin): only a wedge its pointer lands on now and that no pass-1 pointer marked fires the extra
## activations (it already acted once); the pass-1 marks stand. Then the corp protocols run as before.
static func _own_acts(s: TakeoverState, x: TakeoverOpContext, n_pass: int, landed: Array, times: int) -> void:
	var ev: TakeoverEvent = x.ev
	var step: int = STEP_POINTERS if n_pass == 1 else STEP_SPIN2
	var extra: int = maxi(0, s.cfg.pointed_acts - 1) * times + int(s.cfg.g1.get("quick", 0))  # SY28 QUICK DRAW
	var fresh_marks: Array = []
	for i in landed:
		if not ev.pointed.has(int(i)):
			fresh_marks.append(int(i))
	IdSort.sort_ids(fresh_marks)
	for i in fresh_marks:
		ev.pointed.append(i)
	IdSort.sort_ids(ev.pointed)
	if n_pass == 1:
		for i in s.segs.size():
			var n: int = 1 + (extra if fresh_marks.has(i) else 0)
			for t in n:
				if not s.segs[i].is_ours():
					break
				if t > 0:
					ev.add_stop(step, TakeoverEvent.STOP_DOUBLE, i, t + 1)
				_act_fire(s, x, i, step, SRC_POINTER)
	else:
		for i in fresh_marks:
			for t in extra:
				if not s.segs[i].is_ours():
					break
				ev.add_stop(step, TakeoverEvent.STOP_DOUBLE, i, t + 2)
				_act_fire(s, x, i, step, SRC_POINTER)


## One fire (yours or a corp protocol) as a trace act.
static func _act_fire(s: TakeoverState, x: TakeoverOpContext, i: int, step: int, src_kind: String) -> void:
	var b: PackedInt32Array = TakeoverEvent.board(s)
	var lab: String = "%s@%d" % [s.segs[i].type, i]
	x.ev.src = lab
	TakeoverHit.fire(s, i, x)
	x.ev.record(s, b, step, src_kind, i, lab)


## Page `proto(s, i, ev)`: a corp segment's protocol: nothing when sealed or scrambled; the proto.run rows (STUN
## cancels it); the BREACH counter's type ignores GUARD / BULWARK; the type's proto ops (TRACE_TYPES also trace the
## runner when the strength row says so); the wheel's RETAKE row; the counter rule's protocol effect.
static func proto(s: TakeoverState, i: int, x: TakeoverOpContext) -> void:
	var C: TakeoverContent = x.C
	var ev: TakeoverEvent = x.ev
	var g: TakeoverSegmentState = s.segs[i]
	if TakeoverEffects.is_sealed(s, i) or s.scram.has(i):
		return
	var pa: Array = ev.push_act(TakeoverEvent.SIDE_CORP, i, g.type)
	var px: TakeoverOpContext = x.derive(i)
	s.flags.erase("cancel")
	TakeoverHooks.fire(s, "proto.run", px, i)
	if String(s.flags.get("cancel", "")) == "protocol":
		s.flags.erase("cancel")
		ev.pop_act(pa)
		return
	var cnt: Dictionary = s.cfg.cnt
	if String(cnt.get("k", "")) == "breach" and String(cnt.get("type", "")) == g.type:
		s.flags["ignoreBlock"] = true
	TakeoverEffects.run(s, (C.protocols[g.type] as BProtocolData).ops.get("proto", []), px)
	if s.cfg.hit_runner > 0 and TRACE_TYPES.has(g.type) and g.owner == TakeoverSegmentState.OWNER_CORP:
		ev.trace_hp = mini(C.lv("traceMax"), ev.trace_hp + s.cfg.hit_runner)
	if not s.cfg.retake.is_empty() and String(s.cfg.retake["type"]) == g.type and g.owner == TakeoverSegmentState.OWNER_CORP:
		TakeoverEffects.run(s, C.rules.wheel_row_ops.get("retake", []), px)
	s.flags.erase("ignoreBlock")
	_cnt_proto(s, g, C)
	ev.pop_act(pa)


## Page cntProto: the counter rule of the wheel acts when a corp segment of its type runs.
static func _cnt_proto(s: TakeoverState, g: TakeoverSegmentState, C: TakeoverContent) -> void:
	var c: Dictionary = s.cfg.cnt
	if c.is_empty() or String(c.get("type", "")) != g.type or g.owner != TakeoverSegmentState.OWNER_CORP:
		return
	match String(c.get("k", "")):
		"purge": s.marks = {}
		"defuse":
			if not s.charges.is_empty():
				s.charges.pop_front()
		"quar":
			for h in s.segs:
				if h.owner == TakeoverSegmentState.OWNER_CORP and h.virus > 0:
					h.virus = 0
		"null": s.flags["nullTurn"] = s.turn
		"gyro": s.flags["lockTurn"] = s.turn
		"drain": s.flags["drainOn"] = true


## Page broodNow + the brood: every corp segment +floor(SPAWNERs x broodHp), capped over the fight.
static func _brood(s: TakeoverState, C: TakeoverContent) -> void:
	var w: BWheelData = C.wheels.get(s.cfg.arch, null)
	if w == null or not w.brood:
		return
	var P: Dictionary = s.cfg.pro
	if s.turn < int(P["broodFrom"]) or s.turn % maxi(1, int(P["broodEvery"])) != 0:
		return
	var sp: int = 0
	for g in s.segs:
		if g.type == TakeoverEffects.ECON_TYPES[0] and g.owner == TakeoverSegmentState.OWNER_CORP:
			sp += 1
	var room: int = maxi(0, int(P["broodMax"]) * s.brood_sp - s.brood_given)
	var add: int = mini(int(floorf(float(sp) * float(P["broodHp"]))), room)
	s.brood_given += add
	if add > 0:
		for g in s.segs:
			if g.owner == TakeoverSegmentState.OWNER_CORP:
				g.hp += add


## Page seqRun: the plan step's ops in order as the corp's plan act (JAM skips it; the defuse ran before the
## charges).
static func _plan_run(s: TakeoverState, step: Dictionary, x: TakeoverOpContext) -> void:
	if step.is_empty() or s.jam:
		return
	var ev: TakeoverEvent = x.ev
	var pa: Array = ev.push_act(TakeoverEvent.SIDE_CORP, -1, ACT_PLAN)
	ev.src = "plan:" + String(step["name"])
	for o in step["ops"]:
		if String(o.get("op", "")) == OP_DEFUSE:
			continue
		var b: PackedInt32Array = TakeoverEvent.board(s)
		TakeoverEffects.run(s, [o], x)
		ev.record(s, b, STEP_PLAN, SRC_PLAN, -1, String(o.get("op", "")))
	ev.pop_act(pa)


## Page failover: switched-off corp segments (scrambled / disarmed) gain cntFailoverHp; on a JAM turn the others
## gain cntFailoverJam.
static func _failover(s: TakeoverState, C: TakeoverContent) -> void:
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		if g.owner != TakeoverSegmentState.OWNER_CORP:
			continue
		if s.scram.has(i) or s.disarm.has(g.type):
			g.hp += C.lv("cntFailoverHp")
		elif s.jam:
			g.hp += C.lv("cntFailoverJam")


## A3.13: every unsealed corp segment next to one of yours deals counter (+1 in boss phase 3) + the ramp to it;
## the hits on one segment are summed (BLACKOUT: no counter, the ramp still adds).
static func _counterattack(s: TakeoverState, x: TakeoverOpContext) -> void:
	var ev: TakeoverEvent = x.ev
	var per: int = 0 if s.blackout else maxi(0, s.cfg.counter + (1 if s.bp == 3 and TakeoverBoss1.stub_on(s) else 0))
	var dmg: Array = []
	dmg.resize(TakeoverState.N)
	dmg.fill(0)
	ev.counter = per + s.esc_d
	var ghost: bool = int(s.cfg.g1.get("ghost", 0)) != 0  # SY28 GHOST: a disabled corp wedge does not counterattack
	for i in s.segs.size():
		if s.segs[i].owner == TakeoverSegmentState.OWNER_CORP and not TakeoverEffects.is_sealed(s, i) and not (ghost and TakeoverG1.dis(s, i)):
			for j in TakeoverRules.nb(i):
				if s.segs[j].is_ours():
					dmg[j] = int(dmg[j]) + per + s.esc_d
	ev.src = "counter"
	for j in TakeoverState.N:
		if int(dmg[j]) > 0 and s.segs[j].is_ours():
			var b: PackedInt32Array = TakeoverEvent.board(s)
			TakeoverHit.hit(s, j, int(dmg[j]), x, TakeoverHit.SRC_COUNTER)
			ev.record(s, b, STEP_COUNTER, SRC_COUNTER, -1, "counter")


static func _boss_check(s: TakeoverState, ev: TakeoverEvent, C: TakeoverContent) -> void:
	var r: Array = TakeoverBoss1.boss_check(s, C)
	if bool(r[0]):
		ev.purge = true
	if bool(r[1]):
		ev.p3 = true


## Page keepGuard: with a guard_keep row, your GUARD carries over up to n per segment; else it resets.
static func _keep_guard(s: TakeoverState, C: TakeoverContent) -> Dictionary:
	if not TakeoverHooks.has_row(s, C, "rule_mod", "guard_keep"):
		return {}
	var cap: int = TakeoverHooks.rule_n(s, C, "guard_keep")
	var g: Dictionary = {}
	var ks: Array = s.guard.keys()
	IdSort.sort_ids(ks)
	for k in ks:
		if s.segs[int(k)].is_ours() and int(s.guard[k]) > 0:
			g[k] = mini(int(s.guard[k]), cap)
	return g


## Page statusEnd: the end.status rows in prio order (HARDEN, PLATING, REBOOT: wheel / runner rows once, segment
## rows per segment holding the status), ADAPT learns, the per-turn tallies reset, then the decay statuses lose a
## stack (not on sealed segments).
static func _status_end(s: TakeoverState, x: TakeoverOpContext) -> void:
	var C: TakeoverContent = x.C
	var prios: Array = []
	var all: Array[Dictionary] = TakeoverHooks.rows(s, C, "trigger", "end.status")
	for i in s.segs.size():
		all.append_array(TakeoverHooks.rows(s, C, "trigger", "end.status", i).filter(func(e: Dictionary) -> bool: return int(e["rank"]) == TakeoverHooks.RANK_SEG))
	for e in all:
		var p: int = int(e["row"].get("prio", 0))
		if not prios.has(p):
			prios.append(p)
	IdSort.sort_ids(prios)
	for p in prios:
		for e in TakeoverHooks.rows(s, C, "trigger", "end.status"):
			if int(e["row"].get("prio", 0)) == p:
				_run_row(s, e, x, -1)
		var src_ids: Array = []
		for i in s.segs.size():
			for e in TakeoverHooks.rows(s, C, "trigger", "end.status", i):
				if int(e["rank"]) == TakeoverHooks.RANK_SEG and int(e["row"].get("prio", 0)) == p:
					_run_row(s, e, x, i)
	if s.cs.has(ST_ADAPT):
		var best: String = ""
		var bv: int = 0
		var by: Dictionary = s.flags.get("dmgBy", {})
		for c in [TakeoverHit.CL_CARD, TakeoverHit.CL_AREA, TakeoverHit.CL_FIRE, TakeoverHit.CL_VIRUS]:
			var v: int = int(by.get(c, 0))
			if v > bv:
				bv = v
				best = c
		s.cs[ST_ADAPT] = best
	s.flags["dmgBy"] = {}
	s.flags["hitT"] = {}
	s.flags["dmgSeg"] = {}
	for gi in s.segs.size():
		var g: TakeoverSegmentState = s.segs[gi]
		if TakeoverEffects.is_sealed(s, gi):
			continue
		for k in g.st.keys():
			var d: BStatusData = C.statuses.get(k, null)
			if (d != null and d.duration_rule == "decay") or k == TakeoverHit.ST_STUNCD:
				_dec(g.st, k)
				if d != null and not g.st.has(k):
					x.ev.add_stop(STEP_CLEAN, TakeoverEvent.STOP_EXPIRE, gi, 0, String(k))
	for k in s.rs.keys():
		var d: BStatusData = C.statuses.get(k, null)
		if d != null and d.duration_rule == "decay":
			_dec(s.rs, k)


static func _dec(o: Dictionary, k: String) -> void:
	if int(o.get(k, 0)) > 0:
		o[k] = int(o[k]) - 1
		if int(o[k]) <= 0:
			o.erase(k)


## Page healthTick (A5): the segments retaken since own0 cost hpPerLoss each; the end.health rows below
## HEALTH_PEN_PRIO (BURN per card in hand, TRACED doubling), then the plan's CRUSH / WAVE penalty and the direct trace
## (capped per fight), then the other rows (SHROUD absorbs); thrown out at 0 segments (hpWipe, re-entry on segment 0);
## 0 health loses the fight.
static func _health_tick(s: TakeoverState, x: TakeoverOpContext, own0: Array) -> void:
	var C: TakeoverContent = x.C
	var ev: TakeoverEvent = x.ev
	ev.hp_segs = []
	for i in TakeoverState.N:
		if String(own0[i]) == TakeoverSegmentState.OWNER_US and s.segs[i].owner == TakeoverSegmentState.OWNER_CORP:
			ev.hp_segs.append(i)
	ev.hp_lost = ev.hp_segs.size()
	ev.hp_cost = ev.hp_lost * s.cfg.hp_per_loss
	var rows: Array[Dictionary] = TakeoverHooks.rows(s, C, "trigger", "end.health")
	var pen_done: bool = false
	for e in rows:
		if not pen_done and int(e["row"].get("prio", 0)) >= HEALTH_PEN_PRIO:
			_health_pen(s, ev, C)
			pen_done = true
		for k in _copies(s, e):
			var hx: TakeoverOpContext = x.derive(-1)
			hx.prev = ev.hp_cost
			var r: Dictionary = e["row"]
			if r.has("if") and not TakeoverEffects.cond(r["if"], hx):
				continue
			TakeoverEffects.run(s, r["then"], hx)
	if not pen_done:
		_health_pen(s, ev, C)
	s.rhp -= ev.hp_cost
	if s.owned() == 0:
		ev.thrown = true
		ev.hp_wipe = s.cfg.hp_wipe
		s.rhp -= s.cfg.hp_wipe
		if s.rhp > 0:
			var g: TakeoverSegmentState = s.segs[0]
			g.owner = TakeoverSegmentState.OWNER_US
			g.hp = s.cfg.start_hp
			g.virus = 0
	if s.rhp <= 0:
		s.rhp = 0
		ev.dead = true
		s.flags["dead"] = true
		s.outcome = OUTCOME_LOST
	ev.hp1 = s.rhp


static func _health_pen(s: TakeoverState, ev: TakeoverEvent, C: TakeoverContent) -> void:
	if ev.trace_hp > 0:
		var room: int = maxi(0, C.lv("traceFight") - int(s.flags.get("traceTot", 0)))
		ev.trace_hp = mini(ev.trace_hp, room)
		s.flags["traceTot"] = int(s.flags.get("traceTot", 0)) + ev.trace_hp
	ev.hp_cost += ev.crush_pen + ev.trace_hp
