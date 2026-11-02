class_name RaidSearch
extends RefCounted
## RB1 raid bots (BOT_CONTRACT.md, raid workers): the evaluation and the search the raid workers share, over copies of the core
## state only (SolaceTideRules.forecast / launch / response_options / between_options / between are pure: they return new
## states and never write the raid, the campaign or the screen). Tool code, not game code; every knob is a tool knob.
##
## The score of a state (higher = better for the Cell): our HOME integrity, the owned Sites kept (OK, then DOWN), less the Heat and
## the INFECTED cards, plus a little for the Schematics held; a lost campaign is LOST_SCORE.
##
## What a decision can know: at PLAN the sealed A and the hunter street are hidden (every row of the forecast counts the same); at
## RESPONSE the REVEAL has shown the real sealed A (the screen draws it as SEALED A), so only its rows count; the hunter street is
## shown in the playout, after the commit. The bots never read `hunter_real`, nor `real_a` before the REVEAL.

## --- score knobs ---
const W_HOME := 10.0
const W_SITE_OK := 6.0
const W_SITE_DOWN := 3.0
const W_HEAT := 1.0
const W_INFECTED := 4.0
const W_SCHEMATICS := 0.5
const LOST_SCORE := -1000.0
## Two values closer than this tie (then the lower option id wins).
const EPS := 1e-6

## --- search knobs ---
## Outcome states (forecast rows and HQ-step states) one PLAN decision may evaluate in its deep stage.
const MAX_NODES := 6000
## Placements the deep stage looks at, the best of the shallow (HOLD forecast) stage first.
const PRUNE_KEEP := 10


## The score of `st` (see the class notes).
static func score(st: SolaceTideState) -> float:
	if st.lost != SolaceTideState.LOST_NONE:
		return LOST_SCORE
	var ok := 0
	var down := 0
	for id in st.owned:
		match int(st.owned[id]):
			SolaceTideState.Cond.OK:
				ok += 1
			SolaceTideState.Cond.DOWN:
				down += 1
	return W_HOME * st.home + W_SITE_OK * ok + W_SITE_DOWN * down - W_HEAT * st.heat - W_INFECTED * st.wound_count() \
		+ W_SCHEMATICS * st.schematics


## The best HQ step for `st`: [value, option] (the option as SolaceTideRules.between_options lists it).
static func hq_best(st: SolaceTideState, cfg: CampaignConfigData) -> Array:
	var best := -INF
	var pick: Array = []
	for o: Array in SolaceTideRules.between_options(st, cfg):
		var v := score(SolaceTideRules.between(st, o, cfg))
		if v > best + EPS:
			best = v
			pick = o
	if pick.is_empty():
		return [score(st), []]
	return [best, pick]


## The mean score of a forecast's rows (one row per outcome: the B slot is the corp's pick, both slots are the same outcome),
## only the rows of sealed A `a` when `a` >= 0. `hq`: each outcome is valued after its best HQ step (one beat further).
## Returns [value, outcomes evaluated].
static func rows_value(rows: Array, a: int, hq: bool, cfg: CampaignConfigData) -> Array:
	var sum := 0.0
	var n := 0
	var nodes := 0
	for r: Dictionary in rows:
		if int(r["b_slot"]) != 0 or (a >= 0 and int(r["a"]) != a):
			continue
		var ns: SolaceTideState = r["result"]["state"]
		if hq:
			var hb := hq_best(ns, cfg)
			sum += float(hb[0])
			nodes += SolaceTideRules.between_options(ns, cfg).size()
		else:
			sum += score(ns)
		n += 1
		nodes += 1
	return [sum / maxf(1.0, n), nodes]


## The sealed A indexes a forecast's rows hold, ascending.
static func a_values(rows: Array) -> Array[int]:
	var out: Array[int] = []
	for r: Dictionary in rows:
		if not out.has(int(r["a"])):
			out.append(int(r["a"]))
	IdSort.sort_ids(out)
	return out


## The shallow value of placement `p` (what the PLAN screen previews): the mean score of its HOLD forecast. [value, nodes].
static func hold_value(ctx: SolaceTideRules.Ctx, st: SolaceTideState, p: Dictionary) -> Array:
	return rows_value(SolaceTideRules.forecast(ctx, st, p, ["HOLD"]), -1, false, ctx.cfg)


## The deep value of placement `p`: this beat (PLAN) and the next two (RESPONSE after the REVEAL, then the HQ step). For each sealed
## A the best response for that A, each outcome after its best HQ step; the mean over A (the expectimax of what the player will know
## at each beat). [value, nodes].
static func deep_value(ctx: SolaceTideRules.Ctx, st: SolaceTideState, p: Dictionary) -> Array:
	var opts := SolaceTideRules.response_options(ctx, SolaceTideRules.launch(ctx, st, p))
	var best_by_a := {}
	var nodes := 0
	for r: Array in opts:
		var rows := SolaceTideRules.forecast(ctx, st, p, r)
		for a in a_values(rows):
			var rv := rows_value(rows, a, true, ctx.cfg)
			nodes += int(rv[1])
			if not best_by_a.has(a) or float(rv[0]) > float(best_by_a[a]) + EPS:
				best_by_a[a] = float(rv[0])
	var sum := 0.0
	for a in best_by_a:
		sum += float(best_by_a[a])
	return [sum / maxf(1.0, best_by_a.size()), nodes]


## A placement's stable id: its sentries in Site order (site=card[:named type]) and the ghost.
static func place_key(p: Dictionary) -> String:
	var sent: Dictionary = p["sentries"]
	var names: Dictionary = p.get("names", {})
	var sites: Array = sent.keys()
	IdSort.sort_ids(sites)
	var parts := PackedStringArray()
	for s in sites:
		var cid := String(sent[s])
		parts.append("%s=%s%s" % [s, cid, (":" + String(names[cid])) if names.has(cid) else ""])
	return "place[%s]%s" % [",".join(parts), "+ghost" if StringName(p["ghost"]) != &"" else ""]


## A response's stable id.
static func resp_key(r: Array) -> String:
	var parts := PackedStringArray()
	for x in r:
		parts.append(str(x))
	return "resp[%s]" % ",".join(parts)


## The index of the best of `values` (higher wins; a tie goes to the lower id of `keys`, IdSort order). -1 when empty.
static func best_index(values: Array, keys: Array) -> int:
	var bi := -1
	for i in values.size():
		if bi < 0:
			bi = i
			continue
		var v := float(values[i])
		var b := float(values[bi])
		if v > b + EPS or (absf(v - b) <= EPS and IdSort.less(keys[i], keys[bi])):
			bi = i
	return bi


## The spread of a decision's option values: {n, best, second, worst, spread (best - worst), gap (best - second), cls}. `cls`:
## "single" (one option), "flat" (every option scores the same), "dominant" (the best beats the second by DOMINANT_GAP or more),
## "tied" (several options share the best value, the rest are worse: a choice among equals), else "open".
static func spread(values: Array) -> Dictionary:
	var vs: Array = values.duplicate()
	IdSort.sort_ids(vs)
	vs.reverse()
	var n := vs.size()
	var out := {"n": n, "best": 0.0, "second": 0.0, "worst": 0.0, "spread": 0.0, "gap": 0.0, "cls": "single"}
	if n == 0:
		out["cls"] = "none"
		return out
	out["best"] = float(vs[0])
	out["worst"] = float(vs[n - 1])
	out["second"] = float(vs[1]) if n > 1 else float(vs[0])
	out["spread"] = float(out["best"]) - float(out["worst"])
	out["gap"] = float(out["best"]) - float(out["second"])
	if n == 1:
		out["cls"] = "single"
	elif float(out["spread"]) <= EPS:
		out["cls"] = "flat"
	elif float(out["gap"]) >= DOMINANT_GAP:
		out["cls"] = "dominant"
	elif float(out["gap"]) <= EPS:
		out["cls"] = "tied"
	else:
		out["cls"] = "open"
	return out


## The options offered as [[id, value], ...] (values rounded to 0.01), for the decision record.
static func offered(keys: Array, values: Array) -> Array:
	var out: Array = []
	for i in keys.size():
		out.append([String(keys[i]), snappedf(float(values[i]), 0.01)])
	return out


## A best option that beats the second best by this much (about one Site kept) leaves no real choice.
const DOMINANT_GAP := 5.0


## The tide raid flow on screen under `root` (null when no tide raid screen shows).
static func flow_of(root: Node) -> TideRaidFlow:
	var ts := GameMoves.visible_of(root, func(n: Node) -> bool: return n is TideRaidScreen) as TideRaidScreen
	return ts.flow if ts != null else null


## A card's placement signature (type, verb, wild): two cards of one signature are the same sentry.
static func card_sig(ctx: SolaceTideRules.Ctx, cid: String) -> String:
	var c: Array = ctx.cards[cid]
	return "%s|%s|%s" % [c[0], c[1], ctx.wild.has(cid)]
