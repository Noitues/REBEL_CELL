class_name CampaignRules
extends RefCounted
## Campaign-layer rules (GDD 3, 4.1, 4.4, 5.3-5.4, 7.3, 8.4, 11.4, 11.7): new campaigns,
## Site availability and Rank gating, what a finished run does to the Grid (clearing,
## Exploits, story beats, Intel links, win), claiming and nodes, repair, recruiting,
## stationing, Heat purchases, Armory deployment and raid setup/projection/playout.
## Pure functions over CampaignState + content; every mutating call returns events.

const RELAY_TYPES := [RC.NetworkNodeType.RELAY, RC.NetworkNodeType.FIREWALL_RELAY, RC.NetworkNodeType.PROXY_RELAY]
## launch_error's refusal while a netrun is under way (ANIM-R1 M1).
const RUN_IN_PROGRESS := "A run is already in progress: finish it first." # TR


# --- Campaign start ------------------------------------------------------------------

## GDD 5.4 opening: rookies, Schematics, the Grid with home claimed, a random story path.
## `ice_level` applies the ICE ladder from the start (HEAT_OBJECTIVE_SITES switches off
## that many Heat-objective Sites, the last by id); `home_variant` (GDD 3.1) adds its
## internal nodes' integrity, asset slots and built-in defenses to the home server.
## v2 port S7 (GDD 5.3): the rank-up rewards an operative picks from at each rank of config rank_pick_ranks.
const RANK_PICK_SOCKET := &"socket"
const RANK_PICK_REFIT := &"refit"
const RANK_PICK_GUARD := &"guard2"
const RANK_PICKS: Array[StringName] = [RANK_PICK_SOCKET, RANK_PICK_REFIT, RANK_PICK_GUARD]


static func new_campaign(corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup, campaign_seed: int, class_data: ClassData, home_node: NetworkNodeData, ice_level: int = 0, home_variant: HomeServerVariantData = null) -> CampaignState:
	var c := CampaignState.new()
	c.corporation_id = corp.id
	c.start_class_id = class_data.id
	c.campaign_seed = campaign_seed
	c.city_seed = city_seed_for(campaign_seed)
	c.ice_level = ice_level
	c.schematics = config.starting_schematics
	for i in config.starting_rookies:
		c.recruit(class_data)
	c.grid = GridState.from_grid(corp.city_grid, home_node)
	if home_node != null:
		c.grid.sites[c.grid.home_site_id]["node_type"] = String(home_node.id)
	if home_variant != null:
		c.home_variant_id = home_variant.id
		for n in home_variant.internal_nodes:
			if n == null:
				continue
			c.grid.home_max_integrity += n.integrity
			c.grid.home_asset_slots += n.asset_slots
			if n.built_in_asset != null:
				c.grid.home_built_in.append(String(n.built_in_asset.id))
		c.grid.home_integrity = c.grid.home_max_integrity
		c.grid.sites[c.grid.home_site_id]["integrity"] = c.grid.home_max_integrity
		c.grid.sites[c.grid.home_site_id]["max_integrity"] = c.grid.home_max_integrity
	c.story_path_id = pick_story_path(corp, campaign_seed)
	if uses_tide(corp):
		SolaceTideCampaign.start(c, config)  # the Infected Tide: this corporation's raid rules (CorporationData.raid_model)
	if EyeRules.applies(corp):
		c.corp_theme.halcyon.eye_index = EyeRules.draw_start(campaign_seed, config)  # stored, never redrawn
	var fewer := -int(c.rule_modifier(config, RC.RuleModifierType.HEAT_OBJECTIVE_SITES))
	if fewer > 0:
		var objectives: Array[StringName] = []
		for s in corp.city_grid.sites:
			if s != null and s.objective == RC.SiteObjective.HEAT_REDUCTION:
				objectives.append(s.id)
		objectives.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
		for i in mini(fewer, objectives.size()):
			c.disabled_objectives.append(objectives[objectives.size() - 1 - i])
	return c


## True when `corp`'s campaign plays the Infected Tide instead of the raid resolver (CorporationData.raid_model).
static func uses_tide(corp: CorporationData) -> bool:
	return corp != null and corp.uses_tide()


## The Site's objective for this campaign (NONE when ICE switched it off).
static func site_objective(campaign: CampaignState, site: SiteData) -> int:
	if site == null:
		return RC.SiteObjective.NONE
	if campaign.disabled_objectives.has(site.id):
		return RC.SiteObjective.NONE
	return site.objective


## Plan 2 NA-12: the campaign's city seed, 64 bits drawn from the campaign seed's own named
## stream (RngStreams.CITY_SEED_STREAM, made here: no saved stream advances); never 0 (0 = the
## fixed city).
static func city_seed_for(campaign_seed: int) -> int:
	var rng := RngStreams.make_stream(campaign_seed, RngStreams.CITY_SEED_STREAM)
	var hi := rng.randi()
	var lo := rng.randi()
	var s := (hi << 32) | lo
	return s if s != 0 else 1


static func pick_story_path(corp: CorporationData, campaign_seed: int) -> StringName:
	if corp.story_paths.is_empty():
		return &""
	var rng := RngStreams.make_stream(campaign_seed, &"events")
	var total := 0.0
	for p in corp.story_paths:
		if p != null:
			total += p.weight
	var roll := rng.randf() * total
	for p in corp.story_paths:
		if p == null:
			continue
		roll -= p.weight
		if roll <= 0.0:
			return p.id
	return corp.story_paths[corp.story_paths.size() - 1].id


static func story_path(campaign: CampaignState, corp: CorporationData) -> StoryPathData:
	for p in corp.story_paths:
		if p != null and p.id == campaign.story_path_id:
			return p
	return null


## Beats the player has earned so far (one per Exploit; the finale after the win).
static func revealed_beats(campaign: CampaignState, corp: CorporationData) -> Array[StoryBeatData]:
	var out: Array[StoryBeatData] = []
	var p := story_path(campaign, corp)
	if p == null:
		return out
	for i in mini(campaign.story_beats_revealed, p.beats.size()):
		out.append(p.beats[i])
	for i in range(p.beats.size(), campaign.story_beats_revealed):
		var bonus := i - p.beats.size()
		if bonus < p.bonus_beats.size():
			out.append(p.bonus_beats[bonus])
	if campaign.outcome == CampaignState.Outcome.WON and p.finale != null:
		out.append(p.finale)
	return out


# --- Sites and launching --------------------------------------------------------------------

static func site_data(corp: CorporationData, site_id: StringName) -> SiteData:
	return corp.city_grid.get_site(site_id)


## The Site a run on `site_id` jacks in from: home or a claimed Site linked to it (the target's own links, lowest id
## first; else an owned Site whose links name it, lowest id first); &"" when none. RunManager.jack_link's choice, shared
## so the jack, the run's path on the Grid and the street route ride one link (NA-26: the old 2D route layout is retired).
static func jack_from_site(corp: CorporationData, campaign: CampaignState, site_id: StringName) -> StringName:
	if corp == null or campaign == null or site_id == &"":
		return &""
	var to_site := site_data(corp, site_id)
	if to_site == null:
		return &""
	var owned: Array[StringName] = []
	if corp.city_grid != null:
		owned.append(corp.city_grid.home_site_id)
	if campaign.grid != null:
		owned.append_array(campaign.grid.claimed_ids())
	var links: Array = to_site.links.duplicate()
	IdSort.sort_ids(links)
	for l in links:
		if owned.has(l) and l != site_id:
			return l
	var mine := owned.duplicate()
	IdSort.sort_ids(mine)
	for o in mine:
		if o == site_id:
			continue
		var od := site_data(corp, o)
		if od != null and od.links.has(site_id):
			return o
	return &""


## Whether the Site touches the player's territory (home or a claimed/cleared Site).
static func touches_territory(campaign: CampaignState, corp: CorporationData, site_id: StringName) -> bool:
	for n in campaign.grid.neighbors(site_id, corp.city_grid):
		if campaign.grid.is_claimed(n) or campaign.grid.is_cleared(n):
			return true
	return false


## Sites a netrun can target now, sorted by id: corporate Sites next to the territory
## (the boss only with enough Exploits) and TAKEN Sites (Reclaim).
static func launchable_sites(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData) -> Array[SiteData]:
	var out: Array[SiteData] = []
	for s in corp.city_grid.sites:
		if s == null or s.id == corp.city_grid.home_site_id:
			continue
		if campaign.grid.is_taken(s.id) or is_retake(campaign, s):
			out.append(s)  # TAKEN: Reclaim. Tide: a claimed Exploit Site whose Exploit is not held (re-take run)
		elif campaign.grid.is_corporate(s.id) and touches_territory(campaign, corp, s.id):
			if s.objective == RC.SiteObjective.CENTRAL_SERVER and campaign.exploits.size() < config.min_exploits_for_breach:
				continue
			out.append(s)
	out.sort_custom(func(a: SiteData, b: SiteData) -> bool: return String(a.id) < String(b.id))
	return out


## Patrol targets (decision 2026-09-24, fixes a soft-lock found by the balance
## simulation): cleared or claimed Sites other than home and the boss can be run again
## as a full netrun with normal loot, Heat and Rank but no objective, so rookies
## recruited late can always rank up. Sorted by id.
static func patrol_sites(campaign: CampaignState, corp: CorporationData) -> Array[SiteData]:
	var out: Array[SiteData] = []
	for s in corp.city_grid.sites:
		if s == null or s.id == corp.city_grid.home_site_id or s.objective == RC.SiteObjective.CENTRAL_SERVER:
			continue
		if campaign.grid.is_cleared(s.id) or campaign.grid.is_claimed(s.id):
			out.append(s)
	out.sort_custom(func(a: SiteData, b: SiteData) -> bool: return String(a.id) < String(b.id))
	return out


static func is_patrol(campaign: CampaignState, site: SiteData) -> bool:
	return site != null and site.objective != RC.SiteObjective.CENTRAL_SERVER and site.id != campaign.grid.home_site_id \
		and (campaign.grid.is_cleared(site.id) or campaign.grid.is_claimed(site.id)) and not is_retake(campaign, site)


## Infected Tide (SPEC section 2): the Exploit Sites the Cell still owns whose Exploit is not held (the corporation patched
## them after a second failed breach) can be run again; the run takes the Exploit back and pays its Heat again. The same Sites
## as SolaceTideRules.retake_sites (a live claimed Exploit Site, Exploit not held). False without a tide.
static func is_retake(campaign: CampaignState, site: SiteData) -> bool:
	return SolaceTideCampaign.active(campaign) and site != null and site.objective == RC.SiteObjective.EXPLOIT \
		and campaign.grid.is_claimed(site.id) and site.id != campaign.grid.home_site_id and not campaign.has_exploit(site.exploit_type)


## Highest netrun tier the operative's Rank allows (GDD 5.3).
static func max_tier_for(op: OperativeState, class_data: ClassData) -> int:
	var tier := 1
	for r in class_data.rank_rewards:
		if r != null and r.rank <= op.rank:
			tier = maxi(tier, r.max_netrun_tier)
	return tier


## Whether a completed netrun at `tier` raises `op`'s Rank. v1 campaigns: always. v2 (GDD 5.3): only a clear at the
## operative's highest open tier (Rank 0 / 1 / 2 / 3 -> T1 / T2 / T3 / T4); a lower-tier clear does not count.
static func clear_counts_for_rank(campaign: CampaignState, op: OperativeState, class_data: ClassData, tier: int) -> bool:
	if not campaign.is_v2() or class_data == null:
		return true
	return tier >= max_tier_for(op, class_data)


## Empty when `op` may launch at `site`; otherwise why not. `run_in_progress`: a netrun
## is already under way (ANIM-R1 M1: a second JACK IN during the jack, or a launch from HQ
## while a saved run waits, must never start a second run and change the campaign).
static func launch_error(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, op: OperativeState, class_data: ClassData, site: SiteData, run_in_progress: bool = false) -> String:
	if campaign.is_over():
		return "The campaign is over."
	if run_in_progress:
		return RUN_IN_PROGRESS
	if op == null or not op.alive:
		return "That operative is not available."
	var busy := busy_error(campaign, op)
	if busy != "":
		return busy
	var allowed := is_patrol(campaign, site)
	for s in launchable_sites(campaign, corp, config):
		if s.id == site.id:
			allowed = true
	if not allowed:
		if site.objective == RC.SiteObjective.CENTRAL_SERVER:
			if campaign.exploits.size() < config.min_exploits_for_breach:
				return "The breach needs %d Exploits (%d held)." % [config.min_exploits_for_breach, campaign.exploits.size()]
			return "The breach needs a cleared or claimed Site next to it."
		return "%s is not reachable from your territory." % site.id
	if campaign.grid.is_taken(site.id):
		return ""
	if class_data == null or class_data.id != op.class_id:
		return "Class data for %s does not match its class %s." % [op.name, op.class_id]
	if site.tier > max_tier_for(op, class_data):
		return "%s is Rank %d: Tier %d needs a higher Rank." % [op.name, op.rank, site.tier]
	return ""


## v2 port S7 (GDD 5.4): why `op` cannot run a netrun now ("" when it can): on post until the next raid closes, or
## wounded (sits out the next netrun). v1 campaigns have neither.
static func busy_error(campaign: CampaignState, op: OperativeState) -> String:
	if not campaign.is_v2() or op == null:
		return ""
	if op.on_post:
		return "%s is on post until the next raid closes." % op.name
	if op.wounded:
		return "%s is wounded and sits out this netrun." % op.name
	return ""


## v2 port S7: the living operatives who may launch a netrun now (not on post, not wounded), roster order.
static func ready_operatives(campaign: CampaignState) -> Array[OperativeState]:
	var out: Array[OperativeState] = []
	for o in campaign.living_operatives():
		if busy_error(campaign, o) == "":
			out.append(o)
	return out


## W3-HQ C6: true when at least one living operative may launch at `site` (JACK IN is enabled
## exactly then; the same `launch_error` the launch itself uses).
static func can_deploy(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup, site: SiteData) -> bool:
	if site == null:
		return false
	for op in campaign.living_operatives():
		var cls := lookup.get_content(op.class_id) as ClassData
		if launch_error(campaign, corp, config, op, cls, site) == "":
			return true
	return false


## W3-HQ C6: true when every operative is flatlined (or none exists): the crew has to be
## rebuilt by a recruit (`rookie_price` is then the emergency price, which is 0 in the shipped
## config: the campaign never dead-ends with 0 Schematics).
static func needs_crew(campaign: CampaignState) -> bool:
	return campaign.living_operatives().is_empty()


## "netrun", "patrol", "boss" or "reclaim" for a launch at `site`. A patrol plays as a
## full netrun (NetrunSession kind "netrun"); only its completion differs.
static func run_kind_for(campaign: CampaignState, site: SiteData) -> String:
	if campaign.grid.is_taken(site.id):
		return "reclaim"
	if site.objective == RC.SiteObjective.CENTRAL_SERVER:
		return "boss"
	if is_patrol(campaign, site):
		return "patrol"
	return "netrun"  # includes a tide re-take run (is_retake)


## EX-11: the exploit building (its kind) a netrun at `site` of `corp` plays through, or &"" for a street netrun: an Exploit
## Site whose "<corp>/<exploit>" is in `config.exploit_building_kinds` and has a built shape (ExploitBuildingGraph.KINDS).
static func exploit_building_for(corp: CorporationData, site: SiteData, config: CampaignConfigData) -> StringName:
	if corp == null or site == null or site.objective != RC.SiteObjective.EXPLOIT:
		return &""
	var key := "%s/%s" % [corp.id, KeyLots.NAMES.get(site.exploit_type, "")]
	if not config.exploit_building_kinds.has(key):
		return &""
	var kind := StringName(String(config.exploit_building_kinds[key]))
	return kind if ExploitBuildingGraph.KINDS.has(kind) else &""


## Exploit effects on the final breach (GDD 11.7) as CombatSession overrides.
static func boss_overrides(campaign: CampaignState, corp: CorporationData) -> Dictionary:
	var out := {"remove_boss_pointers": 0, "boss_corrupt_slices": 0, "reveal_phases": false}
	for ex in corp.exploits:
		if ex == null or not campaign.has_exploit(ex.exploit_type):
			continue
		out["remove_boss_pointers"] = int(out["remove_boss_pointers"]) + ex.removes_boss_pointers
		out["reveal_phases"] = bool(out["reveal_phases"]) or ex.reveals_boss_phases
		for te in ex.breach_effects:
			if te == null:
				continue
			for e in te.effects:
				if e != null and e.type == RC.EffectType.APPLY_STATUS and e.status == RC.Status.CORRUPTED:
					out["boss_corrupt_slices"] = int(out["boss_corrupt_slices"]) + maxi(1, e.amount)
	return out


## R-F: the Genome Core is as strong as the city is infected. `boss_overrides` plus `boss_hp_pct` (the INFECTED cards at the
## breach times `solace_tide_boss_hp_pct_per_infected`) when the campaign plays the Infected Tide and the percent is above 0.
static func breach_overrides(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData) -> Dictionary:
	var out := boss_overrides(campaign, corp)
	var pct := SolaceTideCampaign.infected_count(campaign) * config.solace_tide_boss_hp_pct_per_infected
	if pct > 0:
		out["boss_hp_pct"] = pct
	return out


# --- Run outcomes -----------------------------------------------------------------------------

## What a completed run does to the campaign: clears the Site, extracts its Exploit
## (+Heat, story beat, Intel links), applies Heat objectives, or wins the breach.
static func on_run_completed(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, run: RunState, lookup: ContentLookup = null) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var site := site_data(corp, run.site_id)
	if site == null:
		return events
	if run.kind == "boss" or run.kind == NetrunSession.HQ_LADDER_KIND:
		campaign.outcome = CampaignState.Outcome.WON
		var p := story_path(campaign, corp)
		var boss_name := corp.final_boss.display_name if corp != null and corp.final_boss != null else "The final server"
		events.append({"type": "campaign_won", "text": "%s is down. Campaign WON." % boss_name})
		if p != null and p.finale != null:
			events.append({"type": "story_beat", "beat_id": p.finale.id, "text": "[%s] %s" % [p.finale.title, p.finale.text]})
		return events
	if run.kind == "netrun" and (run.patrol or is_patrol(campaign, site)):
		events.append({"type": "patrol_complete", "site": site.id, "text": "Patrol of %s complete: no objective, the Grid is unchanged." % site.id})
		if lookup != null:
			events.append_array(_node_passives_on_completion(campaign, corp, config, lookup))
		return events
	var retake := is_retake(campaign, site)
	if not retake:  # a re-take run leaves the claimed Site claimed
		campaign.grid.sites[site.id]["status"] = GridState.SiteStatus.CLEARED
		events.append({"type": "site_cleared", "site": site.id, "text": "%s cleared: it can be claimed now." % site.id})
	if run.kind == "reclaim":
		events.append_array(SolaceTideCampaign.retaken(campaign, corp, config, site, lookup))  # R-K
		return events
	match site_objective(campaign, site):
		RC.SiteObjective.EXPLOIT:
			if campaign.has_exploit(site.exploit_type):
				return events  # already held: no second copy, Heat or story beat
			if retake:
				campaign.exploits.append(site.exploit_type)
				events.append({"type": "exploit", "exploit": site.exploit_type, "retake": true,
					"text": "Exploit taken back: %s (%d held)." % [RC.ExploitType.keys()[site.exploit_type], campaign.exploits.size()]})
				events.append_array(HeatRules.add_heat(campaign, config.exploit_heat + int(campaign.rule_modifier(config, RC.RuleModifierType.EXPLOIT_HEAT)), config, "Exploit taken back"))
				return events  # no story beat, links or retaliation again
			campaign.exploits.append(site.exploit_type)
			events.append({"type": "exploit", "exploit": site.exploit_type, "text": "Exploit extracted: %s (%d held)." % [RC.ExploitType.keys()[site.exploit_type], campaign.exploits.size()]})
			var exploit_heat := config.exploit_heat + int(campaign.rule_modifier(config, RC.RuleModifierType.EXPLOIT_HEAT))
			events.append_array(HeatRules.add_heat(campaign, exploit_heat, config, "Exploit extracted"))
			for ex in corp.exploits:
				if ex != null and ex.exploit_type == site.exploit_type and ex.opens_locked_links:
					for s in corp.city_grid.sites:
						if s == null:
							continue
						for l in s.locked_links:
							campaign.grid.open_link(s.id, l)
							events.append({"type": "link_opened", "a": s.id, "b": l, "text": "Intel opened the link %s - %s." % [s.id, l]})
			var p := story_path(campaign, corp)
			campaign.story_beats_revealed += 1
			var beats := revealed_beats(campaign, corp)
			if p != null and not beats.is_empty():
				var beat := beats[beats.size() - 1]
				events.append({"type": "story_beat", "beat_id": beat.id, "text": "[%s] %s" % [beat.title, beat.text]})
				if beat.triggers_raid:
					events.append_array(queue_raid(campaign, corp, RC.RaidTriggerSource.STORY, &"", "The story beat %s" % beat.title))
			if campaign.heat >= config.retaliation_min_heat:
				events.append_array(queue_raid(campaign, corp, RC.RaidTriggerSource.RETALIATION, site.id, "Extracting the Exploit at %s under Heat %d" % [site.id, campaign.heat]))
		RC.SiteObjective.HEAT_REDUCTION:
			events.append_array(HeatRules.add_heat(campaign, site.heat_change, config, "Heat objective %s" % site.id))
	if lookup != null:
		events.append_array(_node_passives_on_completion(campaign, corp, config, lookup))
	return events


## H24 K4: what completing a run at `site` would do to the campaign now, worked out by
## applying `on_run_completed` to a copy (so the preview is the real result): the run
## kind, the Heat change, the Exploit gained (-1 for none), whether a raid is queued, the
## Schematics change, whether it wins the campaign, whether the Site becomes claimable,
## and the Sites it opens to netruns (ids, sorted). The campaign is not changed.
static func clear_preview(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, site: SiteData, lookup: ContentLookup = null) -> Dictionary:
	var copy := campaign.duplicate_state()
	var run := RunState.new()
	run.site_id = site.id
	run.kind = run_kind_for(campaign, site)
	run.patrol = run.kind == "patrol"
	if run.kind == "patrol":
		run.kind = "netrun"
	var before: Array[StringName] = []
	for s in launchable_sites(campaign, corp, config):
		before.append(s.id)
	on_run_completed(copy, corp, config, run, lookup)
	var opens: Array[StringName] = []
	for s in launchable_sites(copy, corp, config):
		if not before.has(s.id) and s.id != site.id:
			opens.append(s.id)
	var exploit := -1
	if copy.exploits.size() > campaign.exploits.size():
		exploit = copy.exploits[copy.exploits.size() - 1]
	var crosses: Array[int] = []
	for t in copy.thresholds_fired:
		if not campaign.thresholds_fired.has(t):
			crosses.append(int(t))
	crosses.sort()
	return {"kind": run_kind_for(campaign, site), "heat": copy.heat - campaign.heat, "crosses": crosses, "exploit": exploit,
		"raid": copy.pending_raids.size() > campaign.pending_raids.size(), "schematics": copy.schematics - campaign.schematics,
		"won": copy.outcome == CampaignState.Outcome.WON and campaign.outcome != CampaignState.Outcome.WON,
		"claimable": site.claimable and copy.grid.is_cleared(site.id) and not campaign.grid.is_cleared(site.id), "opens": opens}


## Queues the corporation's raid for `source` (GDD 4.4: story, retaliation, node-built).
## `entry` names the Site the threats enter from (empty = default entries). No raid of
## that source in the content = nothing happens.
static func queue_raid(campaign: CampaignState, corp: CorporationData, source: int, entry: StringName, why: String) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if SolaceTideCampaign.active(campaign):
		# The tide's raids come from its cadence and Heat levels (SolaceTideCampaign.netrun_closed). Designer ruling 2026-10-25: story
		# and retaliation triggers also queue one (claim and node-built stay off); it is fought like any tide raid and resets the cadence.
		if source == RC.RaidTriggerSource.STORY or source == RC.RaidTriggerSource.RETALIATION:
			var tr := _raid_for(corp, source)
			campaign.pending_raids.append({"raid_id": String(tr.id) if tr != null else "", "source": source, "site_id": String(entry),
				"corporation": String(campaign.corporation_id), "model": "tide"})
			events.append({"type": "raid_pending", "raid_id": tr.id if tr != null else &"", "source": source,
				"text": "%s provoked a raid%s." % [why, (": " + tr.display_name) if tr != null else ""]})
		return events
	var raid := _raid_for(corp, source)
	if raid == null:
		return events
	campaign.pending_raids.append({"raid_id": String(raid.id), "source": source, "site_id": String(entry), "corporation": String(campaign.corporation_id)})
	events.append({"type": "raid_pending", "raid_id": raid.id, "source": source,
		"text": "%s provoked a raid: %s." % [why, raid.display_name]})
	return events


## Node passives on netrun completion (GDD 3.2): Vault Terminal +3 Schematics, Proxy Relay
## -1 Heat (`NetworkNodeData.passive_effects`, trigger ON_NETRUN_COMPLETE, target CAMPAIGN),
## plus adjacency bonuses whose partner node type is an active neighbour. Nodes in id order.
static func _node_passives_on_completion(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for site_id in campaign.grid.claimed_ids():
		if not campaign.grid.is_active_node(site_id) or site_id == campaign.grid.home_site_id:
			continue
		var node := lookup.get_content(campaign.grid.node_type_of(site_id)) as NetworkNodeData
		if node == null:
			continue
		var effects: Array[TriggeredEffectData] = []
		for te in node.passive_effects:
			if te != null and te.trigger == RC.Trigger.ON_NETRUN_COMPLETE:
				effects.append(te)
		for bonus in node.adjacency_bonuses:
			if bonus == null:
				continue
			var partner := false
			for n in campaign.grid.neighbors(site_id, corp.city_grid):
				if campaign.grid.is_active_node(n):
					var nt := lookup.get_content(campaign.grid.node_type_of(n)) as NetworkNodeData
					if nt != null and nt.node_type == bonus.partner_type:
						partner = true
			if partner:
				for te in bonus.effects:
					if te != null and te.trigger == RC.Trigger.ON_NETRUN_COMPLETE:
						effects.append(te)
		for te in effects:
			for e in te.effects:
				if e == null:
					continue
				match e.type:
					RC.EffectType.GAIN_SCHEMATICS:
						campaign.schematics += e.amount
						events.append({"type": "node_passive", "site": site_id, "effect": e.type, "amount": e.amount,
							"text": "%s (%s): %+d Schematics." % [node.display_name, site_id, e.amount]})
					RC.EffectType.MODIFY_HEAT:
						events.append({"type": "node_passive", "site": site_id, "effect": e.type, "amount": e.amount,
							"text": "%s (%s): Heat %+d." % [node.display_name, site_id, e.amount]})
						events.append_array(HeatRules.add_heat(campaign, e.amount, config, node.display_name))
	return events


## Active Compiler Racks next to `site_id` (GDD 3.2): netruns launched there start with a
## bonus card offer.
static func compiler_racks_next_to(campaign: CampaignState, corp: CorporationData, lookup: ContentLookup, site_id: StringName) -> int:
	var n := 0
	for neighbour in campaign.grid.neighbors(site_id, corp.city_grid):
		if campaign.grid.is_active_node(neighbour):
			var node := lookup.get_content(campaign.grid.node_type_of(neighbour)) as NetworkNodeData
			if node != null and node.node_type == RC.NetworkNodeType.COMPILER_RACK:
				n += 1
	return n


# --- Claiming and nodes -----------------------------------------------------------------------

## The Profile unlock that gates `node`, or null when the node needs none.
static func unlock_for(lookup: ContentLookup, res: Resource) -> ProfileUnlockData:
	for id in lookup.ids_of_class(&"ProfileUnlockData"):
		var u := lookup.get_content(id) as ProfileUnlockData
		if u == null or u.unlocks == null or res == null:
			continue
		# By id too: a built REBEL_CELL is a new resource with the template's id.
		if u.unlocks == res or ("id" in res and "id" in u.unlocks and u.unlocks.get("id") == res.get("id")):
			return u
	return null


## Whether the node type may be installed under `profile` (null profile = no gating).
static func node_available(profile: ProfileState, lookup: ContentLookup, node: NetworkNodeData) -> bool:
	if node == null:
		return false
	if not node.profile_unlock_required or profile == null:
		return true
	var u := unlock_for(lookup, node)
	return u == null or profile.has_unlock(u.id)


## Empty when the Site can be claimed with `node_type_id`; otherwise why not.
static func claim_error(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup, site_id: StringName, node_type_id: StringName, profile: ProfileState = null) -> String:
	if campaign.is_over():
		return "The campaign is over."
	if not campaign.grid.is_cleared(site_id):
		return "%s is not a cleared Site." % site_id
	var node := lookup.get_content(node_type_id) as NetworkNodeData
	if node == null or node.node_type == RC.NetworkNodeType.HOME_SERVER:
		return "Choose a node type to install."
	if not node_available(profile, lookup, node):
		return "%s is locked: buy the Profile unlock first." % node.display_name
	if campaign.schematics < node.install_cost:
		return "Not enough Schematics (%d needed, %d held)." % [node.install_cost, campaign.schematics]
	var reachable := false
	for n in campaign.grid.neighbors(site_id, corp.city_grid):
		if n == campaign.grid.home_site_id:
			reachable = true
		elif campaign.grid.is_active_node(n):
			var nt := lookup.get_content(campaign.grid.node_type_of(n)) as NetworkNodeData
			if nt != null and nt.node_type in RELAY_TYPES:
				reachable = true
	if not reachable:
		return "%s is beyond your Relays: claim through a Relay or next to home." % site_id
	return ""


## Claims the Site and installs the node (GDD 3.1). Claiming next to a corporate Site or
## a node that provokes raids queues a TERRITORY_CLAIM raid (GDD 4.4).
static func claim(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup, site_id: StringName, node_type_id: StringName, profile: ProfileState = null) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var err := claim_error(campaign, corp, config, lookup, site_id, node_type_id, profile)
	if err != "":
		events.append({"type": "refused", "text": err})
		return events
	var node := lookup.get_content(node_type_id) as NetworkNodeData
	campaign.schematics -= node.install_cost
	var s := campaign.grid.site(site_id)
	s["status"] = GridState.SiteStatus.CLAIMED
	s["node_type"] = String(node_type_id)
	s["integrity"] = node.integrity
	s["max_integrity"] = node.integrity
	s["condition"] = GridState.Condition.OK
	s["assets"] = []
	events.append({"type": "claimed", "site": site_id, "node": node_type_id, "text": "Claimed %s with a %s (-%d Schematics)." % [site_id, node.display_name, node.install_cost]})
	var entry: StringName = &""
	for n in campaign.grid.neighbors(site_id, corp.city_grid):
		if campaign.grid.is_corporate(n) or campaign.grid.is_taken(n):
			entry = n
			break
	if node.triggers_raid:
		# Node-built raids (GDD 4.4): the corporation's NODE_BUILT raid, else the claim raid.
		if _raid_for(corp, RC.RaidTriggerSource.NODE_BUILT) != null:
			events.append_array(queue_raid(campaign, corp, RC.RaidTriggerSource.NODE_BUILT, entry, "Building a %s at %s" % [node.display_name, site_id]))
		else:
			events.append_array(queue_raid(campaign, corp, RC.RaidTriggerSource.TERRITORY_CLAIM, entry, "Building a %s at %s" % [node.display_name, site_id]))
	elif entry != &"":
		events.append_array(queue_raid(campaign, corp, RC.RaidTriggerSource.TERRITORY_CLAIM, entry, "Claiming %s" % site_id))
	return events


## Node upgrade (GDD 11.4: 30 then 60 Schematics): each level adds
## node_upgrade_integrity_pct of the base integrity and node_upgrade_asset_slots slots.
static func upgrade_cost(campaign: CampaignState, config: CampaignConfigData, site_id: StringName) -> int:
	var level := campaign.grid.upgrade_level_of(site_id)
	return config.node_upgrade_costs[level] if level < config.node_upgrade_costs.size() else -1


static func upgrade_node(campaign: CampaignState, config: CampaignConfigData, lookup: ContentLookup, site_id: StringName) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not campaign.grid.is_active_node(site_id) or site_id == campaign.grid.home_site_id:
		events.append({"type": "refused", "text": "%s has no working node to upgrade." % site_id})
		return events
	var cost := upgrade_cost(campaign, config, site_id)
	if cost < 0:
		events.append({"type": "refused", "text": "%s is fully upgraded." % site_id})
		return events
	if campaign.schematics < cost:
		events.append({"type": "refused", "text": "Not enough Schematics (%d needed)." % cost})
		return events
	var node := lookup.get_content(campaign.grid.node_type_of(site_id)) as NetworkNodeData
	var s := campaign.grid.site(site_id)
	campaign.schematics -= cost
	s["upgrade_level"] = int(s["upgrade_level"]) + 1
	var gain := roundi(node.integrity * config.node_upgrade_integrity_pct / 100.0)
	s["max_integrity"] = int(s["max_integrity"]) + gain
	s["integrity"] = int(s["integrity"]) + gain
	events.append({"type": "upgraded", "site": site_id, "level": s["upgrade_level"], "cost": cost,
		"text": "Upgraded %s to level %d (-%d Schematics): integrity +%d, +%d asset slot(s)." % [site_id, s["upgrade_level"], cost, gain, config.node_upgrade_asset_slots]})
	return events


## Buys a Profile unlock with the campaign's Schematics (GDD 3.4). The unlock is permanent.
static func purchase_unlock(campaign: CampaignState, profile: ProfileState, lookup: ContentLookup, unlock_id: StringName) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var u := lookup.get_content(unlock_id) as ProfileUnlockData
	if u == null:
		events.append({"type": "refused", "text": "No such unlock."})
		return events
	if profile.has_unlock(u.id):
		events.append({"type": "refused", "text": "%s is already unlocked." % u.display_name})
		return events
	for req in u.requires_unlock_ids:
		if not profile.has_unlock(req):
			events.append({"type": "refused", "text": "%s needs %s first." % [u.display_name, req]})
			return events
	if u.requires_all_corporations_at_ice >= 0:
		for id in lookup.ids_of_class(&"CorporationData"):
			var corp := lookup.get_content(id) as CorporationData
			if corp == null or corp.generated_from_profile:
				continue
			if profile.best_ice_for(corp.id) < u.requires_all_corporations_at_ice:
				events.append({"type": "refused", "text": "%s needs every corporation cleared at ICE %d." % [u.display_name, u.requires_all_corporations_at_ice]})
				return events
	if campaign.schematics < u.schematic_cost:
		events.append({"type": "refused", "text": "Not enough Schematics (%d needed)." % u.schematic_cost})
		return events
	campaign.schematics -= u.schematic_cost
	profile.add_unlock(u.id)
	events.append({"type": "unlocked", "unlock": u.id, "cost": u.schematic_cost, "text": "Unlocked %s (-%d Schematics)." % [u.display_name, u.schematic_cost]})
	return events


## Buys a one-time netrun boost (GDD 11.4) for the next run launched.
static func buy_boost(campaign: CampaignState, config: CampaignConfigData, boost_id: StringName) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var boost: NetrunBoostData = null
	for b in config.netrun_boosts:
		if b != null and b.id == boost_id:
			boost = b
	if boost == null:
		events.append({"type": "refused", "text": "No such boost."})
		return events
	if campaign.pending_boosts.has(boost.id):
		events.append({"type": "refused", "text": "%s is already queued for the next run." % boost.display_name})
		return events
	if campaign.schematics < boost.cost:
		events.append({"type": "refused", "text": "Not enough Schematics (%d needed)." % boost.cost})
		return events
	campaign.schematics -= boost.cost
	campaign.pending_boosts.append(boost.id)
	events.append({"type": "boost_bought", "boost": boost.id, "cost": boost.cost, "text": "Bought %s for the next run (-%d Schematics)." % [boost.display_name, boost.cost]})
	return events


static func _raid_for(corp: CorporationData, source: int) -> RaidData:
	for r in corp.raids:
		if r != null and r.trigger_source == source:
			return r
	return null


## Schematics to repair the DOWN node on `site_id` (ICE 13 REPAIR_COST_PCT included).
static func repair_cost(campaign: CampaignState, config: CampaignConfigData, lookup: ContentLookup, site_id: StringName) -> int:
	var node := lookup.get_content(campaign.grid.node_type_of(site_id)) as NetworkNodeData
	var pct := campaign.rule_modifier(config, RC.RuleModifierType.REPAIR_COST_PCT)
	return roundi(node.install_cost * node.repair_cost_ratio * (1.0 + pct / 100.0)) if node != null else 0


## Repairs a DOWN node for repair_cost_ratio x install cost (GDD 3.3).
static func repair(campaign: CampaignState, config: CampaignConfigData, lookup: ContentLookup, site_id: StringName) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var s := campaign.grid.site(site_id)
	if s.is_empty() or not campaign.grid.is_claimed(site_id) or int(s["condition"]) != GridState.Condition.DOWN:
		events.append({"type": "refused", "text": "%s is not a DOWN node." % site_id})
		return events
	var cost := repair_cost(campaign, config, lookup, site_id)
	if campaign.schematics < cost:
		events.append({"type": "refused", "text": "Not enough Schematics (%d needed)." % cost})
		return events
	campaign.schematics -= cost
	s["condition"] = GridState.Condition.OK
	s["integrity"] = s["max_integrity"]
	events.append({"type": "repaired", "site": site_id, "cost": cost, "text": "Repaired %s (-%d Schematics)." % [site_id, cost]})
	return events


## Home-server patch price for `points` of integrity (all missing points when < 0).
static func home_repair_price(campaign: CampaignState, config: CampaignConfigData, points: int = -1) -> int:
	var missing := campaign.grid.home_max_integrity - campaign.grid.home_integrity
	var n := missing if points < 0 else mini(points, missing)
	return ceili(maxi(0, n) * home_repair_point_cost(campaign, config))


## Schematics per home integrity point, with REPAIR_COST_PCT (ICE 13) applied.
static func home_repair_point_cost(campaign: CampaignState, config: CampaignConfigData) -> float:
	return config.home_repair_cost_per_point * (1.0 + campaign.rule_modifier(config, RC.RuleModifierType.REPAIR_COST_PCT) / 100.0)


## Patches the home server at HQ (decision 2026-09-24): restores up to `points` integrity
## (all missing points when < 0) for home_repair_cost_per_point Schematics each; with too
## few Schematics it restores what they buy.
static func repair_home(campaign: CampaignState, config: CampaignConfigData, points: int = -1) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var missing := campaign.grid.home_max_integrity - campaign.grid.home_integrity
	if missing <= 0:
		events.append({"type": "refused", "text": "The home server is at full integrity."})
		return events
	var wanted := missing if points < 0 else mini(points, missing)
	var per_point := home_repair_point_cost(campaign, config)
	var affordable := int(floor(campaign.schematics / maxf(0.0001, per_point)))
	var n := mini(wanted, affordable)
	if n <= 0:
		events.append({"type": "refused", "text": "Not enough Schematics to patch the home server."})
		return events
	var cost := ceili(n * per_point)
	campaign.schematics -= cost
	campaign.grid.home_integrity += n
	campaign.grid.site(campaign.grid.home_site_id)["integrity"] = campaign.grid.home_integrity
	events.append({"type": "home_repaired", "amount": n, "cost": cost,
		"text": "Patched the home server +%d (%d/%d, -%d Schematics)." % [n, campaign.grid.home_integrity, campaign.grid.home_max_integrity, cost]})
	return events


## Whether `cls` can be recruited under `profile` (GDD 3.4): classes with a Profile unlock
## need it; the rest (the Breaker) are always available. A null profile gates nothing.
static func class_available(profile: ProfileState, lookup: ContentLookup, cls: ClassData) -> bool:
	if cls == null:
		return false
	if profile == null:
		return true
	var u := unlock_for(lookup, cls)
	return u == null or profile.has_unlock(u.id)


## Whether a campaign against `corp` may start under `profile` (GDD 3.4): corporations
## with a Profile unlock need it; the rest (Solace) are always open. Null profile = open.
static func corporation_available(profile: ProfileState, lookup: ContentLookup, corp: CorporationData) -> bool:
	if corp == null:
		return false
	if profile == null:
		return true
	var u := unlock_for(lookup, corp)
	if u == null:
		return true
	# A free unlock (REBEL_CELL) opens by itself once its requirements are met.
	if u.schematic_cost == 0:
		return unlock_requirements_met(profile, lookup, u)
	return profile.has_unlock(u.id)


## Whether `profile` meets `u`'s requirements (other unlocks, every corporation cleared at
## an ICE level). Generated corporations never count toward "every corporation".
static func unlock_requirements_met(profile: ProfileState, lookup: ContentLookup, u: ProfileUnlockData) -> bool:
	for req in u.requires_unlock_ids:
		if not profile.has_unlock(req):
			return false
	if u.requires_all_corporations_at_ice >= 0:
		for id in lookup.ids_of_class(&"CorporationData"):
			var corp := lookup.get_content(id) as CorporationData
			if corp != null and not corp.generated_from_profile and profile.best_ice_for(corp.id) < u.requires_all_corporations_at_ice:
				return false
	return true


## Solace vertical: the corporation a new campaign is played against. `config.campaign_focus_corp` when it names a
## corporation in `lookup`, else `requested` (focus "" = all corporations). One place for every corp choice.
static func focused_corporation_id(config: CampaignConfigData, lookup: ContentLookup, requested: StringName, override: StringName = &"") -> StringName:
	var focus := focus_corp(config, override)
	if focus == &"":
		return requested
	if lookup != null and lookup.has(focus) and lookup.get_content(focus) is CorporationData:
		return focus
	return requested


## The focus corporation id: a non-empty `override` (the `--focus-corp=<id>` launch argument) wins over
## `config.campaign_focus_corp`; "" = all corporations.
static func focus_corp(config: CampaignConfigData, override: StringName = &"") -> StringName:
	if override != &"":
		return override
	return config.campaign_focus_corp if config != null else &""


## Corporations a new campaign may target, by id. With `config.campaign_focus_corp` set, only that corporation
## (whatever the profile has unlocked).
static func available_corporations(profile: ProfileState, lookup: ContentLookup, config: CampaignConfigData = null, override: StringName = &"") -> Array[CorporationData]:
	var out: Array[CorporationData] = []
	var focus_id := focus_corp(config, override)
	if focus_id != &"":
		var focus := lookup.get_content(focus_id) as CorporationData if lookup.has(focus_id) else null
		if focus != null:
			out.append(focus)
			return out
	for id in lookup.ids_of_class(&"CorporationData"):
		var corp := lookup.get_content(id) as CorporationData
		if corp != null and corporation_available(profile, lookup, corp):
			out.append(corp)
	out.sort_custom(func(a: CorporationData, b: CorporationData) -> bool:
		var ka := _corp_order(lookup, a)
		var kb := _corp_order(lookup, b)
		return ka < kb or (ka == kb and String(a.id) < String(b.id)))
	return out


static func _corp_order(lookup: ContentLookup, corp: CorporationData) -> int:
	var u := unlock_for(lookup, corp)
	if u == null:
		return -1
	if u.requires_all_corporations_at_ice >= 0:
		return 1 << 20
	return u.schematic_cost


## Base classes (no alternative_of) and alternatives the profile may recruit, by id.
static func available_classes(profile: ProfileState, lookup: ContentLookup) -> Array[ClassData]:
	var out: Array[ClassData] = []
	for id in lookup.ids_of_class(&"ClassData"):
		var cls := lookup.get_content(id) as ClassData
		if class_available(profile, lookup, cls):
			out.append(cls)
	return out


## Rookie price: rookie_cost, or emergency_rookie_cost when no operative is alive (the
## campaign can't stall with an empty roster and too few Schematics).
## v2 port S7: in a v2 campaign the emergency price also holds when every living operative is on post or wounded (no
## netrun could run, and a post only ends with a raid that needs a netrun: the campaign would stall).
static func rookie_price(campaign: CampaignState, config: CampaignConfigData) -> int:
	var stalled := campaign.living_operatives().is_empty() or (campaign.is_v2() and ready_operatives(campaign).is_empty())
	return mini(config.rookie_cost, config.emergency_rookie_cost) if stalled else config.rookie_cost


static func recruit(campaign: CampaignState, config: CampaignConfigData, class_data: ClassData) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var price := rookie_price(campaign, config)
	if campaign.schematics < price:
		events.append({"type": "refused", "text": "Not enough Schematics (%d needed)." % price})
		return events
	campaign.schematics -= price
	var op := campaign.recruit(class_data)
	events.append({"type": "recruited", "operative": op.id, "text": "Recruited %s (-%d Schematics)." % [op.name, price]})
	return events


## Stations `op_id` on a Safehouse-type node (GDD 5.4), recalling it from elsewhere.
static func station(campaign: CampaignState, lookup: ContentLookup, op_id: StringName, site_id: StringName) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var op := campaign.get_operative(op_id)
	if op == null or not op.alive:
		events.append({"type": "refused", "text": "No such living operative."})
		return events
	if not campaign.grid.is_active_node(site_id):
		events.append({"type": "refused", "text": "%s has no working node." % site_id})
		return events
	var node := lookup.get_content(campaign.grid.node_type_of(site_id)) as NetworkNodeData
	if node == null or node.station_slots <= 0:
		events.append({"type": "refused", "text": "%s has no station slot." % site_id})
		return events
	if campaign.grid.stationed_on(site_id) != &"" and campaign.grid.stationed_on(site_id) != op_id:
		events.append({"type": "refused", "text": "%s is already occupied." % site_id})
		return events
	var locked := recall_error(campaign, op_id)
	if locked != "" and stationed_site(campaign, op_id) != site_id:
		events.append({"type": "refused", "text": locked})
		return events
	if campaign.is_v2() and op.wounded:
		events.append({"type": "refused", "text": "%s is wounded and sits out until the next netrun closes." % op.name})
		return events
	recall(campaign, op_id)
	campaign.grid.site(site_id)["stationed"] = String(op_id)
	if campaign.is_v2():
		op.on_post = true  # GDD 5.4: on post until the next raid closes
	events.append({"type": "stationed", "operative": op_id, "site": site_id, "text": "%s is stationed on %s." % [op.name, site_id]})
	return events


## Rank 3 Inner Ring segment swap (GDD 6.4): `segment_index` (0-2) of the operative's
## ring becomes `segment_id`, one of the class's rank_ring_segment_options; an empty id
## restores the class default. The swap is free and can be redone between runs.
static func swap_ring_segment(campaign: CampaignState, lookup: ContentLookup, op_id: StringName, segment_index: int, segment_id: StringName) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var op := campaign.get_operative(op_id)
	if op == null or not op.alive:
		events.append({"type": "refused", "text": "No such living operative."})
		return events
	var cls := lookup.get_content(op.class_id) as ClassData
	var options := ring_segment_options(op, cls)
	if options.is_empty():
		events.append({"type": "refused", "text": "%s has no segment swaps yet (Rank 3 needed)." % op.name})
		return events
	if segment_index < 0 or segment_index >= RC.RING_SEGMENTS:
		events.append({"type": "refused", "text": "No such ring segment."})
		return events
	if segment_id != &"" and not options.has(segment_id):
		events.append({"type": "refused", "text": "%s is not a swap option for %s." % [segment_id, op.name]})
		return events
	while op.ring_segment_ids.size() < RC.RING_SEGMENTS:
		op.ring_segment_ids.append(&"")
	op.ring_segment_ids[segment_index] = segment_id
	events.append({"type": "segment_swapped", "operative": op_id, "index": segment_index, "segment": segment_id,
		"text": "%s ring segment %d is now %s." % [op.name, segment_index, segment_id if segment_id != &"" else "the class default"]})
	return events


## Segment ids the operative may swap in at its Rank (highest reward with options wins).
static func ring_segment_options(op: OperativeState, cls: ClassData) -> Array[StringName]:
	var out: Array[StringName] = []
	var best := 0
	for reward in cls.rank_rewards:
		if reward != null and reward.rank <= op.rank and reward.rank >= best and not reward.ring_segment_options.is_empty():
			best = reward.rank
			out.clear()
			for seg in reward.ring_segment_options:
				if seg != null:
					out.append(seg.id)
	return out


## v2 port S7 (GDD 5.4): why `op_id` cannot leave its post now ("" when it can): on post until the next raid closes.
static func recall_error(campaign: CampaignState, op_id: StringName) -> String:
	var op := campaign.get_operative(op_id)
	if campaign.is_v2() and op != null and op.alive and op.on_post:
		return "%s is on post until the next raid closes." % op.name
	return ""


## Takes `op_id` off its post. v2: refused (nothing changes) while it is on post (`recall_error`).
static func recall(campaign: CampaignState, op_id: StringName) -> void:
	if campaign.grid == null:  # a netrun-only campaign has no Grid
		return
	if recall_error(campaign, op_id) != "":
		return
	for id in campaign.grid.sites:
		if campaign.grid.site(id).get("stationed", "") == String(op_id):
			campaign.grid.site(id)["stationed"] = ""


## v2 port S7 (GDD 5.4): a raid closed: on a clean defense every operative still stationed gains +1 Rank, and every post
## ends (a stationed operative may now be recalled; it stays stationed until moved). v1 campaigns: nothing. Returns events.
static func close_posts(campaign: CampaignState, clean: bool) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not campaign.is_v2():
		return events
	for o in campaign.living_operatives():
		if clean and stationed_site(campaign, o.id) != &"":
			o.rank += 1
			events.append({"type": "rank_up", "operative": o.id, "rank": o.rank,
				"text": "Clean defense on post: %s is now Rank %d." % [o.name, o.rank]})
		o.on_post = false
	return events


## v2 port S7 (GDD 5.3): how many rank-up picks `op` is owed (the ranks of config rank_pick_ranks reached, less the picks
## made). Always 0 in a v1 campaign.
static func rank_picks_due(campaign: CampaignState, config: CampaignConfigData, op: OperativeState) -> int:
	if not campaign.is_v2() or op == null or not op.alive:
		return 0
	var reached := 0
	for r in config.rank_pick_ranks:
		if op.rank >= r:
			reached += 1
	return maxi(0, reached - op.rank_picks.size())


## The first living operative owed a rank-up pick (roster order), else null: the HQ shows its pick screen.
static func rank_pick_operative(campaign: CampaignState, config: CampaignConfigData) -> OperativeState:
	for o in campaign.living_operatives():
		if rank_picks_due(campaign, config, o) > 0:
			return o
	return null


## The picks `op` may take now (RANK_PICKS order): the socket always; the refit while its Waves tower still has a
## `rank_refit_from` slice; the 2-beam station card once. [] when no pick is owed.
static func rank_pick_options(campaign: CampaignState, config: CampaignConfigData, op: OperativeState) -> Array[StringName]:
	var out: Array[StringName] = []
	if rank_picks_due(campaign, config, op) <= 0:
		return out
	out.append(RANK_PICK_SOCKET)
	var tower := op.waves_tower if not op.waves_tower.is_empty() else _class_tower(config)
	if tower.has(config.rank_refit_from):
		out.append(RANK_PICK_REFIT)
	if not op.rank_picks.has(RANK_PICK_GUARD):
		out.append(RANK_PICK_GUARD)
	return out


static func _class_tower(config: CampaignConfigData) -> Array[StringName]:
	var out: Array[StringName] = []
	var cls := NetrunWaves.load_class(config)
	if cls != null:
		for s in cls.tower:
			out.append(s.kind)
	return out


## Takes the rank-up pick `pick` for `op_id` (GDD 5.3): SOCKET is capacity only (a second chip on a slice; no Waves chips
## ship yet); REFIT turns the first `rank_refit_from` slice of the Waves tower into `rank_refit_to`; GUARD makes the
## station card's sentry shield its Site for `rank_guard_shield_beams` beams. Returns events.
static func take_rank_pick(campaign: CampaignState, config: CampaignConfigData, op_id: StringName, pick: StringName) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var op := campaign.get_operative(op_id)
	if op == null or not rank_pick_options(campaign, config, op).has(pick):
		events.append({"type": "refused", "text": "No such rank-up pick now."})
		return events
	if pick == RANK_PICK_REFIT:
		NetrunWaves.init_operative(op, NetrunWaves.load_class(config))
		op.waves_tower[op.waves_tower.find(config.rank_refit_from)] = config.rank_refit_to
	op.rank_picks.append(pick)
	events.append({"type": "rank_pick", "operative": op_id, "pick": pick,
		"text": "%s takes the Rank %d reward: %s." % [op.name, op.rank, String(pick)]})
	return events


static func stationed_site(campaign: CampaignState, op_id: StringName) -> StringName:
	if campaign.grid == null:  # a netrun-only campaign has no Grid
		return &""
	for id in campaign.grid.sites:
		if campaign.grid.site(id).get("stationed", "") == String(op_id):
			return id
	return &""


static func heat_purchase_price(campaign: CampaignState, config: CampaignConfigData) -> int:
	return config.heat_purchase_cost + config.heat_purchase_increment * campaign.heat_purchases


## W3-GRID (C3): why Heat Scrub is unavailable now ("" when it can be bought).
static func scrub_error(campaign: CampaignState, config: CampaignConfigData) -> String:
	var price := heat_purchase_price(campaign, config)
	if campaign.heat <= 0:
		return "Heat is already 0: there is nothing to scrub."
	if campaign.schematics < price:
		return "Not enough Schematics (%d needed, %d held)." % [price, campaign.schematics]
	return ""


## Buys -heat_purchase_amount Heat (GDD 11.4: 25 Schematics, +10 per purchase).
static func buy_heat_reduction(campaign: CampaignState, config: CampaignConfigData) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var price := heat_purchase_price(campaign, config)
	if campaign.schematics < price:
		events.append({"type": "refused", "text": "Not enough Schematics (%d needed)." % price})
		return events
	campaign.schematics -= price
	campaign.heat_purchases += 1
	events.append({"type": "purchase", "price": price, "text": "Paid %d Schematics to scrub Heat." % price})
	events.append_array(HeatRules.add_heat(campaign, cool_heat_delta(campaign, config), config, "Heat purchase"))
	return events


## The Heat delta of one COOL / Heat purchase (negative): v2 campaigns -10 (GDD 4.4 / 11.4, config v2_cool_heat), v1 -heat_purchase_amount.
static func cool_heat_delta(campaign: CampaignState, config: CampaignConfigData) -> int:
	return config.v2_cool_heat if campaign.is_v2() else -config.heat_purchase_amount


# --- Armory and assets -------------------------------------------------------------------------

static func asset_slots(campaign: CampaignState, lookup: ContentLookup, site_id: StringName, config: CampaignConfigData = null) -> int:
	if site_id == campaign.grid.home_site_id:
		return campaign.grid.home_asset_slots
	var node := lookup.get_content(campaign.grid.node_type_of(site_id)) as NetworkNodeData
	var slots := node.asset_slots if node != null else 0
	if config != null:
		slots += campaign.grid.upgrade_level_of(site_id) * config.node_upgrade_asset_slots
	return slots


## Moves an Armory asset onto a claimed node (GDD 7.3).
static func deploy_asset(campaign: CampaignState, config: CampaignConfigData, lookup: ContentLookup, armory_index: int, site_id: StringName) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if armory_index < 0 or armory_index >= campaign.armory.size():
		events.append({"type": "refused", "text": "No such Armory asset."})
		return events
	if not campaign.grid.is_active_node(site_id):
		events.append({"type": "refused", "text": "%s has no working node." % site_id})
		return events
	var s := campaign.grid.site(site_id)
	if s["assets"].size() >= asset_slots(campaign, lookup, site_id, config):
		events.append({"type": "refused", "text": "%s has no free asset slot." % site_id})
		return events
	var asset := campaign.armory[armory_index]
	campaign.armory.remove_at(armory_index)
	s["assets"].append(String(asset))
	events.append({"type": "deployed", "asset": asset, "site": site_id, "text": "Deployed %s on %s." % [asset, site_id]})
	return events


## Repositions a deployed asset to another node (or back to the Armory with `to_site` empty).
static func move_asset(campaign: CampaignState, config: CampaignConfigData, lookup: ContentLookup, from_site: StringName, index: int, to_site: StringName) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var from := campaign.grid.site(from_site)
	if from.is_empty() or index < 0 or index >= from["assets"].size():
		events.append({"type": "refused", "text": "No such deployed asset."})
		return events
	var asset := StringName(String(from["assets"][index]))
	if to_site == &"":
		if campaign.armory.size() >= config.armory_capacity:
			events.append({"type": "refused", "text": "Armory full (%d)." % config.armory_capacity})
			return events
		from["assets"].remove_at(index)
		campaign.armory.append(asset)
		events.append({"type": "withdrawn", "asset": asset, "site": from_site, "text": "%s withdrawn from %s to the Armory." % [asset, from_site]})
		return events
	if not campaign.grid.is_active_node(to_site):
		events.append({"type": "refused", "text": "%s has no working node." % to_site})
		return events
	var to := campaign.grid.site(to_site)
	if to["assets"].size() >= asset_slots(campaign, lookup, to_site, config):
		events.append({"type": "refused", "text": "%s has no free asset slot." % to_site})
		return events
	from["assets"].remove_at(index)
	to["assets"].append(String(asset))
	events.append({"type": "moved", "asset": asset, "from": from_site, "to": to_site, "text": "%s moved %s -> %s." % [asset, from_site, to_site]})
	return events


# --- Raids ---------------------------------------------------------------------------------------

static func raid_strength_pct(campaign: CampaignState, config: CampaignConfigData, pending: Dictionary = {}, corp: CorporationData = null) -> float:
	var pct := campaign.rule_modifier(config, RC.RuleModifierType.RAID_STRENGTH_PCT)
	pct += float(campaign.next_raid_mods.get("strength_pct", 0))  # EV-01: a Terminal event's next-raid modifier
	# TAKEN_RAID_STRENGTH_PCT (ICE 14): raids entering from a TAKEN Site hit harder.
	if corp != null and not pending.is_empty():
		for entry in raid_entries(campaign, corp, pending):
			if campaign.grid.is_taken(entry):
				pct += campaign.rule_modifier(config, RC.RuleModifierType.TAKEN_RAID_STRENGTH_PCT)
				break
	return pct


static func raid_extra_waves(campaign: CampaignState, config: CampaignConfigData) -> int:
	return int(campaign.rule_modifier(config, RC.RuleModifierType.RAID_EXTRA_WAVE)) + int(campaign.next_raid_mods.get("extra_waves", 0))


static func pending_raid(campaign: CampaignState) -> Dictionary:
	return campaign.pending_raids[0] if not campaign.pending_raids.is_empty() else {}


## Rewrites "Raid incoming" events from HeatRules with the corporation's own raid name.
static func name_pending_raids(campaign: CampaignState, lookup: ContentLookup, events: Array[Dictionary]) -> void:
	for e in events:
		if e.get("type", "") != "raid_pending" or not e.has("shared_name"):
			continue
		var raid := raid_data({"raid_id": String(e["raid_id"]), "corporation": String(campaign.corporation_id)}, lookup)
		if raid != null:
			e["text"] = "Raid incoming: %s." % raid.display_name


## The RaidData for a pending raid. A corporation's raid that `replaces` the queued id
## (Heat-threshold raids are shared in the config) wins for that corporation's campaign.
static func raid_data(pending: Dictionary, lookup: ContentLookup) -> RaidData:
	var raid_id := StringName(String(pending.get("raid_id", "")))
	var corp_id := StringName(String(pending.get("corporation", "")))
	if corp_id != &"":
		for id in lookup.ids_of_class(&"RaidData"):
			var r := lookup.get_content(id) as RaidData
			if r != null and r.replaces == raid_id and r.corporation_id == corp_id:
				return r
	return lookup.get_content(raid_id) as RaidData


## Ruling 4 (2026-10-14): how many LIVING operatives are stationed on a node (a raid is defended by them).
static func stationed_count(campaign: CampaignState) -> int:
	if campaign == null:
		return 0
	var n := 0
	for o in campaign.living_operatives():
		if stationed_site(campaign, o.id) != &"":
			n += 1
	return n


## C9 (W3-RAID), ruling 4: true when no living operative is STATIONED when a raid is set to start (a raid is
## defended by the stationed crew): the raid setup warns and START DEFENSE asks first (it stays allowed).
static func raid_crew_warning(campaign: CampaignState) -> bool:
	return campaign != null and stationed_count(campaign) == 0


static func raid_entries(campaign: CampaignState, corp: CorporationData, pending: Dictionary) -> Array[StringName]:
	var site := String(pending.get("site_id", ""))
	if site != "":
		return [StringName(site)]
	return RaidResolver.default_entry_sites(campaign, corp.city_grid)


## Exact outcome if the raid ran now (setup phase, GDD 7.1).
static func project_raid(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup, pending: Dictionary) -> RaidResolver.RaidResult:
	if uses_tide(corp):
		return null  # the tide's preview is project_tide_raid (a Dictionary, not a resolver result)
	var raid := raid_data(pending, lookup)
	return RaidResolver.resolve(campaign, corp.city_grid, raid, lookup, config, raid_entries(campaign, corp, pending),
		raid_strength_pct(campaign, config, pending, corp), raid_extra_waves(campaign, config))


## Plays the raid out and applies it; the pending entry is consumed.
static func fight_raid(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup, pending: Dictionary) -> Array[Dictionary]:
	if uses_tide(corp):
		campaign.pending_raids.erase(pending)
		campaign.next_raid_mods = {}
		return SolaceTideCampaign.fight(campaign, corp, config, lookup, pending)
	var raid := raid_data(pending, lookup)
	var result := project_raid(campaign, corp, config, lookup, pending)
	campaign.pending_raids.erase(pending)
	campaign.next_raid_mods = {}  # EV-01: the event modifier is spent by this raid
	var events: Array[Dictionary] = result.events.duplicate()
	events.append_array(RaidResolver.apply(campaign, result, raid, config))
	name_pending_raids(campaign, lookup, events)  # a lost raid's Heat can queue the next one
	return events


## The tide raid's exact outcome if it ran now: the raid played on a copy of the campaign (so the preview is the result), as
## `campaign.last_raid` of that copy plus "events". {} when the corporation does not play the tide.
static func project_tide_raid(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup, pending: Dictionary) -> Dictionary:
	if not uses_tide(corp):
		return {}
	var copy := campaign.duplicate_state()
	var events := SolaceTideCampaign.fight(copy, corp, config, lookup, pending)
	var out := copy.last_raid.duplicate(true)
	out["events"] = events
	return out


## The raid content a queued tide raid carries (its name and warning in the lists): the Heat-threshold raid when a Heat level
## crossed, else the territory-claim raid; null when the corporation has none.
static func tide_raid_for(corp: CorporationData, crossed: bool) -> RaidData:
	var r := _raid_for(corp, RC.RaidTriggerSource.HEAT_THRESHOLD if crossed else RC.RaidTriggerSource.TERRITORY_CLAIM)
	return r if r != null else _raid_for(corp, RC.RaidTriggerSource.HEAT_THRESHOLD)


## What a closed netrun does to the Infected Tide (SolaceTideCampaign.netrun_closed): called by the netrun session after a
## run completes or dies. `breach_failed` = the run on the Genome Core died. No tide, no events.
static func on_run_closed(campaign: CampaignState, corp: CorporationData, config: CampaignConfigData, lookup: ContentLookup, breach_failed: bool) -> Array[Dictionary]:
	var events := SolaceTideCampaign.netrun_closed(campaign, corp, config, breach_failed)
	if lookup != null:
		name_pending_raids(campaign, lookup, events)
	return events


## The Solace HQ step (SPEC section 6) by the campaign's own rules: PATCH (every HOME point the Schematics buy), REPAIR one DOWN
## Site, then CLEAN (an INFECTED card) or COOL (the Heat purchase). `opt` = [repair Site id or &"", build "" / "CLEAN" / "COOL",
## patch bool]. Installing a CLEARED Site stays the player's claim action (it needs a node type). Returns events.
static func tide_hq_step(campaign: CampaignState, config: CampaignConfigData, lookup: ContentLookup, opt: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if bool(opt[2]):
		events.append_array(repair_home(campaign, config))
	if StringName(opt[0]) != &"":
		events.append_array(repair(campaign, config, lookup, StringName(opt[0])))
	match String(opt[1]):
		SolaceTideRules.BUILD_CLEAN:
			events.append_array(SolaceTideCampaign.clean(campaign, config))
		SolaceTideRules.BUILD_COOL:
			events.append_array(buy_heat_reduction(campaign, config))
	return events
