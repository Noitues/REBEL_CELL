class_name HqStrong
extends BotWorker
## BOT3: the HQ page of the `strong` profile. It plans toward the breach from the GDD's rules (11.6): 3 Exploits (one Exploit Site each:
## t2_intel, t2_breach, t2_virus), a Rank 3 operative (a clear at the operative's highest open tier raises Rank, so one T1, one T2 and
## one T3 clear in turn), a cleared or claimed Site next to the Genome Core (any T3), then the breach. Heat 50+ makes taking an Exploit
## a retaliation raid, and raids end the campaign through HOME (GDD 7.3), so the page also keeps HOME and DOWN Sites repaired and
## claims only what the plan or the defense needs. Every number is a named constant (tool knobs, not game tuning); what each assumes:
##
## - REPAIR before anything: a DOWN Site that is still DOWN when the next raid starts falls (GDD 3.3), and HOME is the only way to lose.
##   Assumes Schematics are scarce, so repair outranks claims, hires and boosts.
## - CLAIM_SITES: only the Sites the win path runs through (the home gates t1_a, t1_b, t1_c: the first ring districts, where a typed
##   sentry also guards HOME, GDD 7.2). Assumes each claim is a raid target the bot can defend and not an Exploit chase's side effect.
## - CLAIM_RESERVE Schematics are kept back from a claim for the next HOME repair. Assumes a HOME hit of about 26 to 44 (GDD 7.3).
## - SCRUB_HEAT: at or above this Heat a Heat-objective Site is run before the Exploit Sites. Assumes the objective's -5 / -8 beats the
##   Heat the run itself adds, and that Heat 50 (the retaliation level for an Exploit) is worth staying under.
## - RANK_UP_FIRST: a Tier 3 run comes before the Exploit Sites while the best living Rank is below 3 (it is the Rank-up clear).
## - The runner is the best-ranked ready operative (Rank is the breach's gate and the tier gate of every run).
## - BREACH_ONLY_AFTER_CLEAN: before the breach is launched the page first spends on CLEAN-ing nothing (not available at HQ) and
##   repairs; the breach is launched the first time it is listed, since every extra netrun is a raid risk (assumption, see the report).

const CLAIM_SITES: Array[String] = ["t1_a", "t1_b", "t1_c"]
const CLAIM_NODE_PREFERENCE: Array[String] = ["firewall_relay", "relay"]
const CLAIM_RESERVE := 20
const SCRUB_HEAT := 45
const RANK_UP_FIRST := true
const RANK_FOR_BREACH := 3
const PROTECT_RANK := 3

## true for the `strong2` profile (see `_protected_step`); the `strong` profile of the main sweep leaves it off.
var protect_rank3: bool = false


func screens() -> PackedStringArray:
	return PackedStringArray(["hq"])


func choose(listing: Dictionary, ctx: BotContext) -> Dictionary:
	var ids := BotWorker.ids_of(listing)
	var c := RunManager.campaign
	if c == null:
		return {}
	if ids.has("resume"):
		return {"id": "resume"}
	var rec := BotWorker.first_id(ids, "recover:")
	if rec != "":
		return {"id": rec}
	var rep := BotWorker.first_id(ids, "repair:")
	if rep != "":
		return {"id": rep}
	var patch := BotWorker.first_id(ids, "patch:")
	if patch != "":
		return {"id": patch}
	var claim := _claim(ids, c)
	if claim != "":
		return {"id": claim}
	if protect_rank3:
		var step := _protected_step(ids, c)
		if step != "":
			return {"id": step}
		return {}
	var swap := _runner(ids, c, ctx)
	if swap != "":
		return {"id": swap}
	var jack := _jack_in(ids, c)
	if jack != "":
		return {"id": jack}
	return {}  # HqDefault answers (hire, recall, patrol fallbacks)


## BOT3 `strong2`: protect the operatives at PROTECT_RANK (the breach's gate is a Rank 3 operative, and a run that kills one costs about
## twelve netruns to rebuild: seed 10 of the first sweep). Each Site is run by the LOWEST-ranked ready operative the rules let launch it
## (a rookie takes the Tier 1 runs, the Rank-up clears go to the operative whose highest open tier they are); a protected operative runs only the
## breach, unless nobody else may launch. Assumes a death costs more than the Heat of a slower rank spread. Returns the runner swap or the JACK IN.
func _protected_step(ids: Array[String], c: CampaignState) -> String:
	var sites: Array[SiteData] = []
	for sd in RunManager.launchable_sites():
		sites.append(sd)
	for sd in RunManager.patrol_sites():
		if not sites.has(sd):
			sites.append(sd)
	var ranked: Array = []
	for sd in sites:
		ranked.append([_rank(sd.id, c), String(sd.id), sd])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var ops: Array = CampaignRules.ready_operatives(c).duplicate()
	ops.sort_custom(func(a: OperativeState, b: OperativeState) -> bool: return a.rank < b.rank)  # stable for equal ranks? roster order kept below
	var hq := GameMoves._scene(RunManager.get_tree().root, GameMoves.HQ_SCRIPT)
	var cur: OperativeState = hq.call("selected_op") if hq != null else null
	for pass_n in 2:
		for row: Array in ranked:
			var sd: SiteData = row[2]
			for o: OperativeState in ops:
				if pass_n == 0 and o.rank >= PROTECT_RANK and sd.objective != RC.SiteObjective.CENTRAL_SERVER:
					continue
				if RunManager.launch_error(o.id, sd.id) != "":
					continue
				if cur != null and cur.id == o.id:
					var jack := "jack_in:%s" % sd.id
					return jack if ids.has(jack) else ""
				var swap := "runner:%s" % o.id
				return swap if ids.has(swap) else ""
	return ""


## A CLAIM of a plan Site when the Schematics cover it and CLAIM_RESERVE. The node: the first of CLAIM_NODE_PREFERENCE listed.
func _claim(ids: Array[String], c: CampaignState) -> String:
	var lookup := RunManager.lookup()
	for site in CLAIM_SITES:
		for node in CLAIM_NODE_PREFERENCE:
			var id := "claim:%s:%s" % [site, node]
			if not ids.has(id):
				continue
			var nd := lookup.get_content(StringName(node)) as NetworkNodeData
			if nd != null and c.schematics >= nd.install_cost + CLAIM_RESERVE:
				return id
	return ""


## The `runner:` move that puts the best-ranked ready operative on the page, when the one picked now ranks lower.
func _runner(ids: Array[String], c: CampaignState, _ctx: BotContext) -> String:
	var best: OperativeState = null
	for o in CampaignRules.ready_operatives(c):
		if best == null or o.rank > best.rank:
			best = o
	if best == null:
		return ""
	var hq := GameMoves._scene(RunManager.get_tree().root, GameMoves.HQ_SCRIPT)
	var cur: OperativeState = hq.call("selected_op") if hq != null else null
	if cur != null and cur.rank >= best.rank and CampaignRules.busy_error(c, cur) == "":
		return ""
	var id := "runner:%s" % best.id
	return id if ids.has(id) else ""


## The best-ranked listed JACK IN (ties: the listing's order), or "".
func _jack_in(ids: Array[String], c: CampaignState) -> String:
	var best := ""
	var best_rank := 1 << 30
	for id in ids:
		if not id.begins_with("jack_in:"):
			continue
		var r := _rank(StringName(id.trim_prefix("jack_in:")), c)
		if r < best_rank:
			best_rank = r
			best = id
	return best


## 0 the breach, 1 a Heat-objective Site while Heat >= SCRUB_HEAT, 2 the Rank-up Tier 3 run, 3 an Exploit Site whose Exploit is not
## held, 4 the T1 / T2 Site in front of an unheld Exploit Site, 5 any other fresh Site, 9 a patrol.
func _rank(site_id: StringName, c: CampaignState) -> int:
	var site := CampaignRules.site_data(RunManager.corporation, site_id)
	if site == null:
		return 5
	if site.objective == RC.SiteObjective.CENTRAL_SERVER:
		return 0
	if CampaignRules.is_patrol(c, site):
		return 9
	if site.objective == RC.SiteObjective.HEAT_REDUCTION:
		return 1 if c.heat >= SCRUB_HEAT else 6
	var best_rank := -1
	for o in c.living_operatives():
		best_rank = maxi(best_rank, o.rank)
	if RANK_UP_FIRST and site.tier == 3 and best_rank < RANK_FOR_BREACH and not _has_t3_owned(c):
		return 2
	if site.objective == RC.SiteObjective.EXPLOIT and not c.has_exploit(site.exploit_type):
		return 3
	if _opens_unheld_exploit(site, c):
		return 4
	return 5


func _has_t3_owned(c: CampaignState) -> bool:
	for s in RunManager.corporation.city_grid.sites:
		if s != null and s.tier == 3 and (c.grid.is_cleared(s.id) or c.grid.is_claimed(s.id)):
			return true
	return false


## True when `site` links to an Exploit Site whose Exploit the Cell does not hold.
func _opens_unheld_exploit(site: SiteData, c: CampaignState) -> bool:
	for l in site.links:
		var nx := CampaignRules.site_data(RunManager.corporation, l)
		if nx != null and nx.objective == RC.SiteObjective.EXPLOIT and not c.has_exploit(nx.exploit_type):
			return true
	return false
