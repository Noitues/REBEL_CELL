class_name TakeoverOpening
extends RefCounted
## The v42 opening rule check (page `openingRows` / `openingCheck`, designer 2026-11-15): every enemy keeps a set
## sequence so the player can learn it, and a sequence must not open with a killing blow. The first END TURN with
## nothing played may cost at most openMaxLoss run health and must not break the start segment (the runner thrown
## out, or segment 0 lost). The check plays that END TURN for every wheel x strength row (1-6, elite; the boss wheel
## with each variant) x every start state the campaign can produce (each class x the start implants x Heat) x a seed
## list, with the street's own fight config (StreetSession.street_request, so the opening guard and the start table
## act as in a real street fight), and reports the worst loss and how often the start segment broke.
## What it walks (classes, start states, rows, boss variants, Heat values, seeds) is data: BTakeoverRulesData
## open_check (sequence_check.json `check`). No content id here.

## Violation reasons.
const WHY_LOSS := "opening_loss"
const WHY_BROKE := "opening_breaks_start"


## The check's spec: the data's open_check with `opts` over it (keys classes, states, rows, boss_variants, heats,
## seeds, seed0, campaign_seed, wheels; plus guard: int to force the opening guard, data_bonus: false to drop the
## start table).
## With planRule 1 (v45) the data is the plan check (rows 1-6, e1-e6, the boss without variants, one seed: a plan has
## no seed); with planRule 0 the v44 seeded check (open_check_v44).
static func spec(K: TakeoverContent, opts: Dictionary = {}) -> Dictionary:
	var d: Dictionary = ((K.rules.open_check if planned(K) else K.rules.open_check_v44) as Dictionary).duplicate(true)
	d.merge(opts, true)
	if not d.has("wheels"):
		var ws: Array = []
		for w in K.wheels.keys():
			if String(w) != "boss":
				ws.append(String(w))
		IdSort.sort_ids(ws)
		d["wheels"] = ws
	return d


## True when the fights take their v45 plans (fight lever planRule).
static func planned(K: TakeoverContent) -> bool:
	return K.lv("planRule") != 0


## The page's prototype rows of the check in force (v45 plan rows, or the v44 seeded rows with planRule 0).
static func page_rows(K: TakeoverContent) -> Array:
	return K.rules.open_check_rows if planned(K) else K.rules.open_check_rows_v44


## The fight jobs of a spec: {wheel, row, type, tier, pv} for every wheel x row, then the boss wheel per variant.
## Row "elite" = an elite on strength row 1 (v44); "e<k>" = an elite on strength row k (v45 plans).
static func jobs(sp: Dictionary) -> Array:
	var out: Array = []
	for w in sp["wheels"]:
		for r in sp["rows"]:
			var rs: String = String(r)
			var elite: bool = rs == "elite" or rs.begins_with("e")
			var tier: int = 1 if rs == "elite" else (int(rs.substr(1)) if elite else int(rs))
			out.append({"wheel": String(w), "row": rs, "type": "elite" if elite else "fight", "tier": tier, "pv": ""})
	for pv in sp["boss_variants"]:
		out.append({"wheel": "boss", "row": "boss", "type": "boss", "tier": 1, "pv": String(pv)})
	return out


## One operative of each class of the spec on a new campaign (page: newCampaign(seed), pick the class and the next
## one in the list, start): class -> {g: BCampaignSession, op: BOperativeState}.
static func crews(sp: Dictionary, K: TakeoverContent, RK: RaidContent) -> Dictionary:
	var out: Dictionary = {}
	var classes: Array = sp["classes"]
	for cls in classes:
		var other: String = ""
		for x in classes:
			if String(x) != String(cls):
				other = String(x)
				break
		var keep: int = BCampaignSession.roster_rule_override
		BCampaignSession.roster_rule_override = 0  # PV2: the page's newCampaign start (two classes picked), whatever the live rosterRule
		var g: BCampaignSession = BCampaignSession.new_campaign(int(sp["campaign_seed"]), K, RK)
		g.move0("op:" + String(cls))
		g.move0("op:" + other)
		g.move0("start")
		BCampaignSession.roster_rule_override = keep
		var op: BOperativeState = null
		for o in g.c.crew:
			if o.cls == String(cls):
				op = o
				break
		assert(op != null, "opening check: no %s in the crew" % cls)
		out[String(cls)] = {"g": g, "op": op}
	return out


## The fight config of one start state: the street's config with the state's implants and Heat set on the campaign
## for the call (restored after).
static func config(g: BCampaignSession, op: BOperativeState, job: Dictionary, imps: PackedStringArray, heat: int, sp: Dictionary, K: TakeoverContent) -> TakeoverFightConfig:
	var C: BCampaignState = g.c
	var save_imps: PackedStringArray = C.imps
	var save_heat: int = C.heat
	C.imps = imps
	C.heat = heat
	var hp: int = StreetSession.make(C, K).run_max_hp(op)
	var q: TakeoverFightRequest = StreetSession.street_request(C, K, op, String(job["type"]), int(job["tier"]), String(job["wheel"]), String(job["pv"]), hp, hp, 0)
	C.imps = save_imps
	C.heat = save_heat
	if sp.has("guard"):
		q.open_guard = int(sp["guard"])
	var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, K)
	if not bool(sp.get("data_bonus", true)) and cfg.plan_key == "":
		cfg.start_hp -= int(K.rules.open_start.get(open_key(job), 0))
	return cfg


## The start table key of a job (page OPEN_START: "wheel:row").
static func open_key(job: Dictionary) -> String:
	return "%s:%s" % [job["wheel"], job["row"]]


## One case: the first END TURN with nothing played. {loss, broke}.
static func play_case(cfg: TakeoverFightConfig, seed: int, deck: Array[TakeoverCardState], K: TakeoverContent) -> Dictionary:
	var s: TakeoverState = TakeoverSetup.new_fight(cfg, seed, deck, K)
	var h0: int = s.rhp
	var ev: TakeoverEvent = TakeoverResolver.end_turn(s, K)
	return {"loss": h0 - s.rhp, "broke": ev.thrown or not s.segs[0].is_ours()}


## Page `openingRows(o)`: one row per job {wheel, row, boss_variant, cases, max_loss, mean_loss, start_segment_broke,
## worst: {cls, imp, heat, seed, broke}} (the field names of sequence_check.json rows).
static func rows(K: TakeoverContent, RK: RaidContent, opts: Dictionary = {}) -> Array:
	var sp: Dictionary = spec(K, opts)
	var cr: Dictionary = crews(sp, K, RK)
	var out: Array = []
	var seed0: int = int(sp["seed0"])
	var n_seeds: int = int(sp["seeds"])
	for job in jobs(sp):
		var agg: Dictionary = {"wheel": job["wheel"], "row": job["row"], "boss_variant": job["pv"], "cases": 0, "max_loss": 0, "start_segment_broke": 0, "worst": null}
		if planned(K):
			agg["plan"] = open_key(job)
		var sum: int = 0
		for cls in sp["classes"]:
			var g: BCampaignSession = cr[String(cls)]["g"]
			var op: BOperativeState = cr[String(cls)]["op"]
			for st in sp["states"]:
				for h in sp["heats"]:
					var cfg: TakeoverFightConfig = config(g, op, job, PackedStringArray(st["imps"]), int(h), sp, K)
					for sd in range(seed0, seed0 + n_seeds):
						var r: Dictionary = play_case(cfg, sd, op.deck, K)
						agg["cases"] = int(agg["cases"]) + 1
						sum += int(r["loss"])
						if bool(r["broke"]):
							agg["start_segment_broke"] = int(agg["start_segment_broke"]) + 1
						if int(r["loss"]) > int(agg["max_loss"]) or (int(r["loss"]) == int(agg["max_loss"]) and agg["worst"] == null):
							agg["max_loss"] = int(r["loss"])
							agg["worst"] = {"cls": String(cls), "imp": String(st["name"]), "heat": int(h), "seed": sd, "broke": bool(r["broke"])}
		agg["mean_loss"] = roundi(100.0 * sum / maxi(1, int(agg["cases"]))) / 100.0
		out.append(agg)
	return out


## Page `openingCheck(o)`: {max_loss, rows, violations}; a violation is a row with its reason (`why`, `text`).
static func check(K: TakeoverContent, RK: RaidContent, opts: Dictionary = {}) -> Dictionary:
	var mx: int = int(opts.get("max_loss", K.lv("openMaxLoss")))
	var rs: Array = rows(K, RK, opts)
	return {"max_loss": mx, "rows": rs, "violations": violations(rs, mx)}


## The rows that break the rule, each with its reason in words.
static func violations(rs: Array, max_loss: int) -> Array:
	var out: Array = []
	for r in rs:
		var bv: String = String(r.get("boss_variant", ""))
		var where: String = "%s row %s%s" % [r["wheel"], r["row"], (" variant " + bv) if bv != "" else ""]
		var w: Variant = r["worst"]
		var case_tx: String = "" if w == null else " (worst: %s, %s, Heat %d, seed %d)" % [w["cls"], w["imp"], int(w["heat"]), int(w["seed"])]
		if int(r["start_segment_broke"]) > 0:
			out.append({"row": r, "why": WHY_BROKE, "text": "%s: the first END TURN with nothing played breaks the start segment in %d of %d cases%s." % [where, int(r["start_segment_broke"]), int(r["cases"]), case_tx]})
		elif int(r["max_loss"]) > max_loss:
			out.append({"row": r, "why": WHY_LOSS, "text": "%s: the first END TURN with nothing played costs %d run health (at most %d)%s." % [where, int(r["max_loss"]), max_loss, case_tx]})
	return out
