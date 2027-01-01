class_name TakeoverHooks
extends RefCounted
## The hook rows of the content that are live in a fight, and the three ways rule code reads them:
## `fire` (the `trigger` rows on a hook), `damage` (the `damage_mod` rows at a stage of the E1 order) and
## `cost` (the `cost_mod` rows of cost0). A row is live when its source is: an implant the runner carries,
## a runner status with stacks, a status of the segment the hook is about, a wheel status the wheel has, a
## protocol type on the wheel (its passive rows), a POWER in play, a junk card in hand, or a boss variant of the
## fight (its standing rows; its step ops are TakeoverPlan's).
## Order (CLAUDE.md rule 7): `prio` (the page's code order on the same hook), then the source rank below,
## then the source id, then the row's index. Nothing here names a content id.

## A boss variant's standing rows (plans.json boss_variants: BAFFLE's damp) come first on their stage.
const RANK_VARIANT := 0
const RANK_IMPLANT := 1
const RANK_RUNNER := 2
const RANK_SEG := 3
const RANK_WHEEL := 4
const RANK_PROTOCOL := 5
const RANK_POWER := 6
const RANK_JUNK := 7
## prio and rank in one sort key: prio x PRIO_SCALE + rank.
const PRIO_SCALE := 100
## The condition of a hook row that must not fire from inside itself, and the state flag it holds meanwhile.
const COND_NEVER_NESTED := "never_nested"
const FLAG_IN_DEAD := "inDead"

const ONCE_TURN := "turn"
const ONCE_FIGHT := "fight"
const ONCE_END := "end_turn"
## U_ECHO (page `echo(s)`, ENGINE_ORDER A2 / powers.ops.json: "the echo rule is the engine's"): a non-unique POWER
## card's numbers on these trigger hooks and damage stages count x echo. The page multiplies FOOTHOLD and SLIPSTREAM in
## flip (L1072-1073) and CONVERGENCE in hitMods (L759); AEGIS, CATALYST, OVERWATCH, TEMPOENGINE and TWIN are not
## multiplied (their hooks are not listed). FUSION / FEEDBACK / OVERFLOW are TakeoverResolver's and TakeoverRules.draw.
## SY16: implants whose effect is the engine's (implants.ops.json PILOTLIGHT: the ops row models only the first fire as a lock-on at
## turn start; the page fires every TURRET / NODE you own pilotN times at END TURN, TakeoverResolver.end_turn). Their rows never run here.
const ENGINE_ONLY_IMPLANTS: Array[String] = ["PILOTLIGHT"]
const ECHO_HOOKS: Array[String] = ["take"]
const ECHO_STAGES: Array[String] = ["hitmods_card"]


## The live rows whose op is `op` (and, for trigger / damage_mod / rule_mod, whose `on` / `stage` / `rule` is `key`),
## for segment `seg` (-1 = no segment: no segment-status rows). Each entry: {row, rank, src, idx, seg}.
static func rows(s: TakeoverState, C: TakeoverContent, op: String, key: String, seg: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var add := func(rank: int, src: String, list: Array) -> void:
		for i in list.size():
			var r: Dictionary = list[i]
			if String(r.get("op", "")) != op:
				continue
			if key != "" and String(r.get(_key_field(op), "")) != key:
				continue
			out.append({"row": r, "rank": rank, "src": src, "idx": i, "seg": seg})
	if s.cfg.boss:
		for i in s.cfg.pv.length():
			var letter: String = s.cfg.pv.substr(i, 1)
			var v: Dictionary = C.rules.boss_variants.get(letter, {})
			if not v.is_empty():
				add.call(RANK_VARIANT, letter, v.get("ops", []))
	for k in _sorted(Array(s.cfg.imps)):
		var imp: BImplantData = C.implants.get(k, null)
		if imp != null and not ENGINE_ONLY_IMPLANTS.has(k) and imp.trigger == "":  # SY35: the six trigger implants run in TakeoverTrig2
			add.call(RANK_IMPLANT, k, imp.ops.get("base", []))
	for k in _sorted(s.rs.keys()):
		if int(s.rs[k]) > 0 and C.statuses.has(k):
			add.call(RANK_RUNNER, k, (C.statuses[k] as BStatusData).ops.get("base", []))
	if seg >= 0 and seg < s.segs.size():
		var st: Dictionary = s.segs[seg].st
		for k in _sorted(st.keys()):
			if int(st[k]) > 0 and C.statuses.has(k):
				add.call(RANK_SEG, k, (C.statuses[k] as BStatusData).ops.get("base", []))
	for k in _sorted(s.cs.keys()):
		if C.statuses.has(k):
			add.call(RANK_WHEEL, k, (C.statuses[k] as BStatusData).ops.get("base", []))
	if op == "damage_mod":
		var types: Array = []
		for g in s.segs:
			if not types.has(g.type):
				types.append(g.type)
		for t in _sorted(types):
			var p: BProtocolData = C.protocols.get(t, null)
			if p != null:
				add.call(RANK_PROTOCOL, t, p.ops.get("passive", []))
	for k in _sorted(s.powers.keys()):
		if not TakeoverRules.pwr(s, String(k)):
			continue
		if C.uniques.has(k):
			add.call(RANK_POWER, k, (C.uniques[k] as BUniqueData).ops.get("power", []))
		elif C.cards.has(k):
			add.call(RANK_POWER, k, (C.cards[k] as BCardData).ops_power)
	var seen: Dictionary = {}
	for c in s.deck.hand:
		if C.junk.has(c.k) and not seen.has(c.k):
			seen[c.k] = true
			add.call(RANK_JUNK, c.k, (C.junk[c.k] as BJunkData).ops.get("base", []))
	if out.size() <= 1:
		return out  # PERF4: nothing to order (most calls: no live row or one)
	var sorted: Array[Dictionary] = []
	sorted.assign(ProtoNum.sort_total(out, func(e: Dictionary) -> int: return int(e["row"].get("prio", 0)) * PRIO_SCALE + int(e["rank"]),
		func(e: Dictionary) -> String: return String(e["src"]), func(e: Dictionary) -> int: return int(e["idx"])))
	return sorted


## The U_ECHO multiplier for live row `e` (from `rows`): TakeoverRules.echo when `listed` (its hook or stage is in
## ECHO_HOOKS / ECHO_STAGES) and the row is a non-unique POWER card's, else 1.
static func echo_of(s: TakeoverState, C: TakeoverContent, e: Dictionary, listed: bool) -> int:
	if not listed or int(e["rank"]) != RANK_POWER or C.uniques.has(e["src"]) or not C.cards.has(e["src"]):
		return 1
	return TakeoverRules.echo(s, C)


## True when a live row of `op` / `key` exists (a rule_mod switch, a play_lock).
static func has_row(s: TakeoverState, C: TakeoverContent, op: String, key: String, seg: int = -1) -> bool:
	return not rows(s, C, op, key, seg).is_empty()


## Runs the trigger rows on hook `on` for segment `seg` (the hook's segment: selector self / taken), with the
## `if`, `once` and `every` of each row. `base` gives the card, target and event; returns the rows that ran.
static func fire(s: TakeoverState, on: String, base: TakeoverOpContext, seg: int = -1, late: Array = [], late_only: int = -1) -> int:
	var ran: int = 0
	for e in rows(s, base.C, "trigger", on, seg):
		var r: Dictionary = e["row"]
		# SY28d: `late` names the sources the play splits around the talent post-play (late_only 0 = skip them, 1 = only them)
		if late_only == 0 and late.has(String(e["src"])):
			continue
		if late_only == 1 and not late.has(String(e["src"])):
			continue
		var key: String = "%s:%s:%d" % [on, e["src"], int(e["idx"])]
		var x: TakeoverOpContext = base.derive(seg)
		x.pmul = echo_of(s, base.C, e, ECHO_HOOKS.has(on))
		if r.has("every"):
			var n: int = int(s.flags.get("every:" + key, 0)) + 1
			s.flags["every:" + key] = n
			if n % maxi(1, int(TakeoverAmt.value(r["every"], x, base.C))) != 0:
				continue
		if r.has("if") and not TakeoverEffects.cond(r["if"], x):
			continue
		var once: String = String(r.get("once", "none"))
		if once == ONCE_TURN:
			if int(s.flags.get("once:" + key, 0)) == s.turn:
				continue
			s.flags["once:" + key] = s.turn
		elif once == ONCE_FIGHT:
			if s.flags.has("once:" + key):
				continue
			s.flags["once:" + key] = s.turn
		elif once == ONCE_END:
			if base.ev.once.has(key):
				continue
			base.ev.once[key] = true
		# a never_nested row (U_DEAD) holds the inDead flag while it runs: its own flips do not fire it again
		var nest: bool = r.has("if") and r["if"] is Dictionary and String((r["if"] as Dictionary).get("c", "")) == COND_NEVER_NESTED
		if nest:
			s.flags[FLAG_IN_DEAD] = true
		TakeoverEffects.run(s, r["then"], x)
		if nest:
			s.flags.erase(FLAG_IN_DEAD)
		ran += 1
	return ran


## SY28: the stage of the FIREWALL shield and the selector of the BAFFLE dampening (the rows AP ROUNDS skips).
const STAGE_SHIELD := "hit0_shield"
## SY28d: the area stage (SHAPED), which also counts a talent hit (src g1) of an area payload, as the page.
const STAGE_AREA := "hitmods_area"
const SEL_DAMPED := "corp_damped"


## The damage `d` after the `damage_mod` rows of `stage` that match the hit (page src `src`: "" for a card or a
## fire, "virus", "pro", "counter", "tether", "cm"; `is_card` / `is_area` as hitMods works them out) on segment `i`.
## `cls` is the hit's damage class (TakeoverHit.dmg_class) for the rows with src "dominant_prev" (ADAPT: the class
## the wheel status holds).

static func damage(s: TakeoverState, C: TakeoverContent, stage: String, d: int, i: int, src: String, is_card: bool, x: TakeoverOpContext, cls: String = "") -> int:
	var applied: Dictionary = {}
	# SY28 (G1b): AP ROUNDS (a payload hit) skips the FIREWALL shield, the ADAPT cut and the dampening; STATIC BURST skips the shield
	var g1ap: bool = TakeoverG1.ap(s, src, x)
	if stage == STAGE_SHIELD and (g1ap or s.g1ign):
		return d
	for e in rows(s, C, "damage_mod", stage, i):
		var r: Dictionary = e["row"]
		var want: String = String(r.get("src", "any"))
		if g1ap and (want == "dominant_prev" or String(r.get("sel", "")) == SEL_DAMPED):
			continue
		if want == "dominant_prev":
			if cls == "" or str(s.cs.get(e["src"], "")) != cls:
				continue
		elif not _src_ok(want, src, is_card, s.aoe) and not (stage == STAGE_AREA and want == "area" and s.aoe and src == TakeoverG1.SRC_G1):  # SY28d: page SHAPED has no source check
			continue
		# rows of one source that differ only by `src` are alternatives (EXPOSED: card or area): one applies
		var alt: String = "%s:%s" % [e["src"], _without_src(r)]
		if applied.has(alt):
			continue
		var hx: TakeoverOpContext = x.derive(i)
		if r.has("sel") and not TakeoverEffects.in_sel(String(r["sel"]), i, hx):
			continue
		if r.has("if") and not TakeoverEffects.cond(r["if"], hx):
			continue
		applied[alt] = true
		var d0: int = d
		if r.has("add"):
			d += int(TakeoverAmt.value(r["add"], hx, C)) * echo_of(s, C, e, ECHO_STAGES.has(stage))
		if r.has("pct"):
			var p: float = float(d) * float(TakeoverAmt.value(r["pct"], hx, C)) / 100.0
			d += _rounded(p, String(r.get("round", "none")))
		if r.has("cap"):
			d = mini(d, int(TakeoverAmt.value(r["cap"], hx, C)))
		if bool(r.get("min1", false)) and d0 >= 1:
			d = maxi(1, d)
	return d


## Page cost0, the content's part: the `cost_mod` rows that apply to card `c`, from cost `v`. Returns {"set": bool,
## "v": the cost after the subtractions (each with its floor, row order), "add": the additions to make after the
## engine's own build cuts}. A `set` row (U_KEY) wins outright ({"set": true, "v": its value}).
static func cost(s: TakeoverState, C: TakeoverContent, c: TakeoverCardState, v: int) -> Dictionary:
	var def: BCardData = C.card(c.k)
	var adds: int = 0
	for e in rows(s, C, "cost_mod", ""):
		var r: Dictionary = e["row"]
		if not _cost_applies(s, C, r, def, String(e["src"])):
			continue
		var x := TakeoverOpContext.make(s, C)
		if r.has("set"):
			return {"set": true, "v": int(TakeoverAmt.value(r["set"], x, C)), "add": 0}
		var a: int = int(TakeoverAmt.value(r.get("add", 0), x, C))
		if bool(r.get("per_copy_in_hand", false)):
			var n: int = 0
			for h in s.deck.hand:
				if h.k == String(e["src"]):
					n += 1
			a *= n
			if r.has("cap_total"):
				a = mini(a, int(TakeoverAmt.value(r["cap_total"], x, C)))
		if a < 0:
			v = maxi(int(r.get("floor", 0)), v + a)
		else:
			adds += a
	return {"set": false, "v": v, "add": adds}


## The `n` of the first live rule_mod row named `rule` (0 when none; a row without `n` counts as 1).
static func rule_n(s: TakeoverState, C: TakeoverContent, rule: String) -> int:
	var tot: int = 0
	for e in rows(s, C, "rule_mod", rule):
		var r: Dictionary = e["row"]
		tot += int(TakeoverAmt.value(r.get("n", 1), TakeoverOpContext.make(s, C), C))
	return tot


static func _cost_applies(s: TakeoverState, C: TakeoverContent, r: Dictionary, def: BCardData, src: String) -> bool:
	match String(r.get("which", "")):
		"first_in_turn":
			return int(s.flags.get("nPlayed", 0)) == 0
		"first_while_zd":
			return bool(s.flags.get("zd", false))
		"kind":
			return TagReads.kind_named(def.kind, String(r["kind"]), s.cfg.tag_hooks)
		"tag":
			return TagReads.card_has(def, String(r["tag"]))
		"all_but_answers":
			return not def.junk and not def.ops_tags.has(TakeoverEffects.TAG_ANSWER)
	assert(false, "cost_mod which %s has no rule" % str(r.get("which")))
	return false


## A percentage change rounded as the row says: "up" rounds its size up (page `d - Math.ceil(d * pct / 100)`,
## `d + Math.ceil(...)`), "none" truncates it.
static func _rounded(p: float, mode: String) -> int:
	var m: int = int(ceilf(absf(p))) if mode == "up" else int(absf(p))
	return -m if p < 0.0 else m


static func _src_ok(want: String, src: String, is_card: bool, aoe: bool) -> bool:
	match want:
		"any": return true
		"card": return is_card
		"area": return aoe and src == ""
		"virus": return src == "virus"
		"protocol": return src == "pro"
		"counter": return src == "counter"
		"hostile": return src == "pro" or src == "counter"
		"tether": return src == "tether"
		"fire_card": return src == ""
	return false


static func _without_src(r: Dictionary) -> String:
	var d: Dictionary = r.duplicate()
	d.erase("src")
	return JSON.stringify(d, "", true)


static func _key_field(op: String) -> String:
	match op:
		"trigger": return "on"
		"damage_mod": return "stage"
		"rule_mod": return "rule"
	return "which"


static func _sorted(a: Array) -> Array:
	if a.size() <= 1:
		return a  # PERF4: read only by the callers; nothing to order
	var out: Array = a.duplicate()
	IdSort.sort_ids(out)
	return out
