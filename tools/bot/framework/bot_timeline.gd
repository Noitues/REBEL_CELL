class_name BotTimeline
extends RefCounted
## BOT3: what a campaign record keeps besides the fight / netrun / raid lines: a snapshot of the campaign's state at each JACK IN,
## raid start and raid close, the breach readiness (what the rules require against what the Cell has), and why the campaign ended.
## Read only (campaign, grid, roster); tool code, not game code. Snapshots are small plain dictionaries for the JSON record.


## The campaign now: Heat, Schematics, HOME, the Exploits held, the Sites by condition, the crew and the breach readiness.
static func snapshot(tag: String, move: int, extra: Dictionary = {}) -> Dictionary:
	var c := RunManager.campaign
	var corp := RunManager.corporation
	if c == null or corp == null:
		return {"tag": tag, "move": move}
	var cfg := RunManager.config()
	var grid := c.grid
	var ok: Array[String] = []
	var down: Array[String] = []
	var taken: Array[String] = []
	var cleared: Array[String] = []
	var ids: Array = grid.sites.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		if id == grid.home_site_id:
			continue
		match grid.status_of(id):
			GridState.SiteStatus.CLAIMED:
				if int(grid.site(id).get("condition", GridState.Condition.OK)) == GridState.Condition.DOWN:
					down.append(String(id))
				else:
					ok.append(String(id))
			GridState.SiteStatus.TAKEN:
				taken.append(String(id))
			GridState.SiteStatus.CLEARED:
				cleared.append(String(id))
	var crew: Array = []
	for o in c.roster:
		crew.append([o.name, o.rank, 1 if o.alive else 0, 1 if o.wounded else 0, 1 if o.on_post else 0])
	var held: Array[String] = []
	for ex: int in c.exploits:
		held.append(String(RC.ExploitType.keys()[ex]))
	var out := {"tag": tag, "move": move, "netruns": c.runs_started, "completed": c.runs_completed, "deaths": c.deaths,
		"heat": c.heat, "schematics": c.schematics, "home": grid.home_integrity, "home_max": grid.home_max_integrity,
		"exploits": held, "ok": ok, "down": down, "taken": taken, "cleared": cleared, "crew": crew,
		"raids_won": c.raids_won, "raids_lost": c.raids_lost, "pending_raids": c.pending_raids.size(),
		"infected": SolaceTideCampaign.infected_count(c), "breach": breach_readiness(c, corp, cfg)}
	out.merge(extra, true)
	return out


## What the rules require of the final breach against what the Cell has: Exploits held / needed, the best living rank
## (the boss is a tier 4 Site: Rank 3 opens it), a cleared or claimed Site next to the boss, and whether the breach is launchable.
static func breach_readiness(c: CampaignState, corp: CorporationData, cfg: CampaignConfigData) -> Dictionary:
	var best_rank := -1
	for o in c.living_operatives():
		best_rank = maxi(best_rank, o.rank)
	var boss: SiteData = null
	for s in corp.city_grid.sites:
		if s != null and s.objective == RC.SiteObjective.CENTRAL_SERVER:
			boss = s
	var next_to := false
	if boss != null:
		next_to = CampaignRules.touches_territory(c, corp, boss.id)
	var listed := false
	for s in CampaignRules.launchable_sites(c, corp, cfg):
		if boss != null and s.id == boss.id:
			listed = true
	return {"exploits": c.exploits.size(), "need": cfg.min_exploits_for_breach, "best_rank": best_rank,
		"next_to_boss": next_to, "launchable": listed}


## The campaign's end in words: the outcome, the last raid (what it took) and what the Cell held.
static func end_reason(c: CampaignState) -> Dictionary:
	if c == null:
		return {}
	var out := {"outcome": CampaignState.Outcome.keys()[c.outcome], "raids_fought": c.raids_won + c.raids_lost}
	if not c.last_raid.is_empty():
		out["last_raid"] = raid_summary(c.last_raid)
	return out


## The part of `campaign.last_raid` the report reads.
static func raid_summary(r: Dictionary) -> Dictionary:
	return {"raid": r.get("raid", -1), "tier": String(r.get("tier", "")), "clean": bool(r.get("won", false)),
		"home_before": r.get("home_before", -1), "home_after": r.get("home_after", -1), "heat_delta": r.get("heat_delta", 0),
		"schematics_delta": r.get("schematics_delta", 0), "taken": r.get("taken", []), "down": r.get("down", []),
		"infected": r.get("infected", 0), "campaign_lost": bool(r.get("campaign_lost", false))}
