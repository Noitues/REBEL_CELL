class_name SolaceTideTally
extends RefCounted
## Phase 3b: where INFECTED cards come from, as a tally the raid screen can show. Pure reads over SolaceTideState: nothing here
## changes a rule, it only explains the numbers the rules produced (DECAY TAKEN, the spread, DOSE cures, Sites lost in the raid,
## HOME hits).


## The start-of-raid INFECTED accounting for `pre`, the state as it stood before the start ran (SolaceTideRules.decay): {before, after,
## taken (DOWN Sites that fell to TAKEN, one INFECTED card each), spread (always false: SPREAD adds no INFECTED, GDD 7.4), cancelled
## (always false), cured (INFECTED cards a DOSE removed), doses (DOSE cards spent)}. `before + taken - cured == after` always (the tally
## test pins it). Runs the real start on a copy.
static func decay_tally(pre: SolaceTideState, cfg: CampaignConfigData) -> Dictionary:
	var downs := 0
	for s in pre.owned.keys():
		if int(pre.owned[s]) == SolaceTideState.Cond.DOWN:
			downs += 1
	var run := pre.duplicate_state()
	SolaceTideRules.decay(run, cfg)
	var doses := run.dose_spent
	return {"before": pre.wound_count(), "after": run.wound_count(), "taken": downs, "spread": false, "cancelled": false,
		"cured": doses, "doses": doses}


## The raid's INFECTED accounting: `before` (after DECAY) and `after` INFECTED cards, `sites` Sites lost in the raid (one card each),
## the rest is HOME hits: {before, after, added, sites, home}.
static func raid_tally(before: int, after: int, sites: int) -> Dictionary:
	var added := maxi(0, after - before)
	var from_sites := mini(sites, added)
	return {"before": before, "after": after, "added": added, "sites": from_sites, "home": added - from_sites}


# ------------------------------------------------------------------------------------------------ Phase 3d: read-only queries
## The raid tiers, worst first: the order the odds bar draws them in.
const TIERS_WORST_FIRST: Array[String] = ["CITY LOST", "BREACHED", "DAMAGED", "SITES LOST", "HOLDS"]


## The tier the player sees (the rules' four tiers, GDD 7.3, are shown as they are).
static func shown_tier(tier: String) -> String:
	return tier
## The presentation tier of an outcome that ends the run (the rules' `tier_of` never returns it).
const TIER_CITY_LOST := "CITY LOST"


## One outcome ladder (presentation only): marks every forecast row whose state ends the run with the tier CITY LOST, the raid's own tier kept in
## `raid_tier`. Returns `rows` (edited in place; the rules build fresh rows per call). `tier_of` is unchanged.
static func ladder(rows: Array) -> Array:
	for r in rows:
		if not r.has("raid_tier"):
			r["raid_tier"] = r["tier"]
		r["tier"] = shown_tier(String(r["tier"]))
		if (r["result"]["state"] as SolaceTideState).lost != SolaceTideState.LOST_NONE:
			r["tier"] = TIER_CITY_LOST
	return rows


## The odds of a forecast: how many of its outcome rows end in each tier, worst tier first, tiers with no row left out:
## [{tier, n}]. The sum of `n` is the number of rows (12 for a full forecast).
static func tier_odds(rows: Array) -> Array:
	var counts := {}
	for r in rows:
		var t := shown_tier(String(r["tier"]))
		counts[t] = int(counts.get(t, 0)) + 1
	var out: Array = []
	for t in TIERS_WORST_FIRST:
		if counts.has(t):
			out.append({"tier": t, "n": int(counts[t])})
	return out


## What a set of outcome rows (SolaceTideRules.forecast rows) does to the board relative to `before`, for the map to draw: {down (Sites that
## go OK -> DOWN on some row), taken (Sites a beam newly TAKES on some row), falls (H7c: Sites that fall at the close, DOWN with no sentry
## -> TAKEN, on some row and taken by a beam on none), home (the most HOME integrity any row loses), n}. The lists are sorted by id.
static func outcome_marks(rows: Array, before: SolaceTideState) -> Dictionary:
	var down := {}
	var taken := {}
	var falls := {}
	var home := 0
	for r in rows:
		var ns: SolaceTideState = r["result"]["state"]
		for s in ns.owned.keys():
			var was := int(before.owned.get(s, -1))
			var now := int(ns.owned[s])
			if now == SolaceTideState.Cond.DOWN and was == SolaceTideState.Cond.OK:
				down[s] = true
			elif now == SolaceTideState.Cond.TAKEN and was != SolaceTideState.Cond.TAKEN:
				taken[s] = true
		home = maxi(home, before.home - ns.home)
	for s in taken.keys():
		falls.erase(s)
	var d: Array = down.keys()
	var t: Array = taken.keys()
	var f: Array = falls.keys()
	IdSort.sort_ids(d)
	IdSort.sort_ids(t)
	IdSort.sort_ids(f)
	return {"down": d, "taken": t, "falls": f, "home": home, "n": rows.size()}


## One string that is equal for two forecasts exactly when every outcome ends alike (tier, HOME, Heat, every Site's condition).
static func outcome_signature(rows: Array) -> String:
	var parts := PackedStringArray()
	for r in rows:
		var ns: SolaceTideState = r["result"]["state"]
		var ks: Array = ns.owned.keys()
		IdSort.sort_ids(ks)
		var s := ""
		for k in ks:
			s += "%s=%d," % [k, int(ns.owned[k])]
		parts.append("%s/%d/%d/%s" % [r["tier"], ns.home, ns.heat, s])
	return "|".join(parts)


## Does card `card_id` standing on `site` do anything in `place` (under HOLD)? The type rule (a sentry only stops a beam of its own type) and the
## outcome test (the forecast with the card against the forecast without it) both count: {useless, why ("" | "type" | "none" | "same"),
## card_type, beam_types (the types of the beams that reach `site`, sorted)}. "type" = beams reach the Site but none is the card's type; "none" = no
## beam that fires reaches it; "same" = every outcome ends alike with or without the card. A card not yet in the placement is tried as if it stood
## on `site` (the ghost shown before it is placed); when that placement would hold more cards than the rules allow, only the type rule is applied.
static func sentry_check(ctx: SolaceTideRules.Ctx, st: SolaceTideState, place: Dictionary, site: StringName, card_id: String) -> Dictionary:
	var names: Dictionary = place.get("names", {})
	var ctype := SolaceTideRules.placed_type(ctx, names, card_id)
	var types := {}
	var lines: Array = []
	for i in ctx.n_known:
		lines.append(ctx.draw["known"][i])
	lines.append_array(ctx.draw["cands"])
	lines.append_array(ctx.draw["hunters"])
	for ln in lines:
		if (ln["cells"] as Array).has(site):
			types[String(ln["type"])] = true
	var bt: Array = types.keys()
	IdSort.sort_ids(bt)
	var out := {"useless": false, "why": "", "card_type": ctype, "beam_types": bt}
	if bt.is_empty():
		out["useless"] = true
		out["why"] = "none"
		return out
	if not types.has(ctype):
		out["useless"] = true
		out["why"] = "type"
		return out
	var with_s: Dictionary = (place["sentries"] as Dictionary).duplicate()
	with_s[site] = card_id
	if with_s.size() > ctx.cfg.solace_tide_max_placed:
		return out
	var without_s := with_s.duplicate()
	without_s.erase(site)
	var a := SolaceTideRules.forecast(ctx, st, {"sentries": with_s, "ghost": place["ghost"], "names": names}, ["HOLD"])
	var b := SolaceTideRules.forecast(ctx, st, {"sentries": without_s, "ghost": place["ghost"], "names": names}, ["HOLD"])
	if outcome_signature(a) == outcome_signature(b):
		out["useless"] = true
		out["why"] = "same"
	return out


## V1e (r10 change 1): the tier score of a forecast under HOLD: the sum over its outcomes of the tier rank (0 HOLDS, 1 SITES LOST, 2 DAMAGED,
## 3 BREACHED, 4 CITY LOST). Lower is better; two forecasts differ in tier when their scores differ.
static func tier_score(rows: Array) -> int:
	var total := 0
	for r in ladder(rows):
		total += TIERS_WORST_FIRST.size() - 1 - TIERS_WORST_FIRST.find(String(r["tier"]))
	return total


## V1e: the best plan of at most `max_sentries` sentries (no ghost) for a raid's context under HOLD, against the empty plan:
## {base (tier score of no sentry), best (lowest score of a sentry plan), breached (the best plan still has a BREACHED or worse outcome, so the ghost
## would be needed), plan (the best place dictionary)}. Ties break by the first plan in the oracle's order.
static func best_sentry_plan(ctx: SolaceTideRules.Ctx, st: SolaceTideState, max_sentries: int) -> Dictionary:
	var base := tier_score(SolaceTideRules.forecast(ctx, st, {"sentries": {}, "ghost": &""}, ["HOLD"]))
	var best := base
	var best_breached := true
	var best_plan: Dictionary = {}
	for p in SolaceTideRules.placements(ctx, st):
		if p["ghost"] != &"" or (p["sentries"] as Dictionary).is_empty() or (p["sentries"] as Dictionary).size() > max_sentries:
			continue
		var rows := ladder(SolaceTideRules.forecast(ctx, st, p, ["HOLD"]))
		var score := tier_score(rows)
		if score < best:
			best = score
			best_plan = p
			best_breached = false
			for r in rows:
				if (r["result"]["state"] as SolaceTideState).home <= 0 or String(r["tier"]) == TIER_CITY_LOST:
					best_breached = true
	return {"base": base, "best": best, "breached": best_breached, "plan": best_plan}


## V1e: does this raid teach the sentry (the story raid's rule)? Some plan of at most `max_sentries` sentries beats the empty plan's tier score
## and leaves no BREACHED outcome, and the raid is not a forced Core raid (`forced_home`): the ghost is not the only answer.
static func teaches_sentries(ctx: SolaceTideRules.Ctx, st: SolaceTideState, max_sentries: int) -> bool:
	if st.forced_home > 0:
		return false
	var b := best_sentry_plan(ctx, st, max_sentries)
	return int(b["best"]) < int(b["base"]) and not bool(b["breached"])


## True when no response can save the city: the INFECTED cards already outnumber the healthy ones (or HOME is gone) when the raid opens, and
## the raid only adds INFECTED cards, so every placement, every response and every outcome ends the campaign.
static func forced_loss(st: SolaceTideState) -> bool:
	return st.lost != SolaceTideState.LOST_NONE or st.home <= 0 or SolaceTideRules.loss_margin(st) == 0


## What the next DECAY does to `st` (the state at an HQ step, with the picks applied): runs the real DECAY on a copy. {downs (the DOWN Sites that
## fall), added (INFECTED cards net), margin (loss_margin after it), fatal (the city is lost the moment that raid closes, whatever the player does),
## near (one more INFECTED card after DECAY ends the city), tally (`decay_tally` of `st`: the whole forecast, DOWN to TAKEN, spread, DOSE)}.
static func next_decay(st: SolaceTideState, cfg: CampaignConfigData) -> Dictionary:
	var downs: Array = []
	for s in st.owned.keys():
		if int(st.owned[s]) == SolaceTideState.Cond.DOWN:
			downs.append(s)
	IdSort.sort_ids(downs)
	var run := st.duplicate_state()
	SolaceTideRules.decay(run, cfg)
	var margin := SolaceTideRules.loss_margin(run)
	var fatal := run.lost != SolaceTideState.LOST_NONE or margin == 0
	return {"downs": downs, "added": run.wound_count() - st.wound_count(), "margin": margin, "fatal": fatal, "near": not fatal and margin == 1,
		"tally": decay_tally(st, cfg)}
