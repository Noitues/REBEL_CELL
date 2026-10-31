class_name SolaceTideCampaign
extends RefCounted
## Phase 2b: the Solace Infected Tide inside a campaign (SOLACE_RAID_SPEC.md sections 2, 5, 6, 8, 9). CampaignRules calls
## this wherever `CorporationData.raid_model` is "tide". The tide's own block lives in `campaign.corp_theme.solace.tide`
## (the deck, the counters); everything else the tide reads (Heat, Schematics, HOME, the Sites' condition, the Exploits
## held) is the campaign's own. `load_state` builds a working SolaceTideState from both, SolaceTideRules plays on it, and
## `store_state` writes the result back, so the core rules stay testable without a campaign.
##
## Site mapping: a claimed Site is OK or DOWN (the node's condition), a TAKEN Site is TAKEN, a CLEARED Site waits in `pending`.
## Pure functions of the campaign, the corporation and the config; the raid's draws come from the `raids` stream of
## `raid_streams`, which depends only on the campaign seed and the raid's index (so a projection equals the result and a
## load resumes identically).

## The id prefix of a derived class card (an operative stationed on a Site): the card is never saved in the deck.
const CLASS_CARD_PREFIX := "c_"
## The node ids whose raid effect the tide reads (GDD 3.3): a Firewall Relay is a fixed sentry, a Proxy Relay takes 1 off a home hit.
const NODE_FIREWALL_RELAY := &"firewall_relay"
const NODE_PROXY_RELAY := &"proxy_relay"

## Boards by (City Grid instance, route length): a board is pure data built from the grid, never from a state.
static var _boards: Dictionary = {}


## True when `corp`'s campaign plays the Infected Tide.
static func applies(corp: CorporationData) -> bool:
	return corp != null and corp.uses_tide()


## True when `campaign` carries a tide (started by `start`).
static func active(campaign: CampaignState) -> bool:
	return campaign != null and campaign.corp_theme.solace.tide != null


## The tide block of a new campaign: the config's start deck, the ghost kit.
static func start(campaign: CampaignState, cfg: CampaignConfigData) -> void:
	campaign.corp_theme.solace.tide = SolaceTideState.start(cfg, campaign.grid.home_max_integrity)


## The board of `corp`'s City Grid.
static func board_for(corp: CorporationData, cfg: CampaignConfigData) -> SolaceTideBoard:
	var key := "%d:%d" % [corp.city_grid.get_instance_id(), cfg.solace_tide_route_max_links]
	if not _boards.has(key):
		_boards[key] = SolaceTideBoard.from_grid(corp.city_grid, cfg.solace_tide_route_max_links)
	return _boards[key]


## The `raids` RngService stream of raid number `raid_idx` (0-based) of a campaign seed: a pure function of both.
static func raid_streams(campaign_seed: int, raid_idx: int) -> RandomNumberGenerator:
	return RngStreams.seeded(RngStreams.derive_seed(campaign_seed, StringName("tide_raid_%d" % raid_idx))).get_stream(&"raids")


## The weakest Heat band the HOME hit of a raid queued by `source` may have (config): story and retaliation raids carry their own
## strength; every other source (cadence, Heat level) is decided by the Heat alone (0).
static func trigger_band(source: int, cfg: CampaignConfigData) -> int:
	match source:
		RC.RaidTriggerSource.STORY:
			return cfg.solace_tide_story_band
		RC.RaidTriggerSource.RETALIATION:
			return cfg.solace_tide_retaliation_band
	return 0


## The fixed HOME hit of a raid queued by `source` (0 = the Heat band decides): the Core raid hits for `core_raid_home_hit` (GDD 11.6).
static func forced_home_hit(source: int, cfg: CampaignConfigData) -> int:
	return cfg.core_raid_home_hit if source == RC.RaidTriggerSource.CORE else 0


## Raids fought so far (each one adds to exactly one of the two counters).
static func raids_fought(campaign: CampaignState) -> int:
	return campaign.raids_won + campaign.raids_lost


## INFECTED cards in the defense deck (0 outside a tide campaign): the Bloom's start and the Genome Core's strength read it.
static func infected_count(campaign: CampaignState) -> int:
	if not active(campaign):
		return 0
	var n := 0
	for c in campaign.corp_theme.solace.tide.deck:
		if c[2] == SolaceTideState.VERB_WOUND:
			n += 1
	return n


# ------------------------------------------------------------------------------------------------ campaign <-> state
## The tide's working state for `campaign`: its block plus the campaign fields it reads, and the class cards of the
## operatives stationed on Sites (R-C). Null without a tide.
static func load_state(campaign: CampaignState, corp: CorporationData, cfg: CampaignConfigData) -> SolaceTideState:
	if not active(campaign):
		return null
	var st := SolaceTideState.from_block(campaign.corp_theme.solace.tide.block_dict())
	var grid := campaign.grid
	st.heat = campaign.heat
	st.schematics = campaign.schematics
	st.home = grid.home_integrity
	st.home_max = grid.home_max_integrity
	st.deaths = campaign.deaths
	st.cools = campaign.heat_purchases
	st.won = campaign.outcome == CampaignState.Outcome.WON
	var ids: Array = grid.sites.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		if id == grid.home_site_id:
			continue
		match grid.status_of(id):
			GridState.SiteStatus.CLAIMED:
				st.owned[id] = SolaceTideState.Cond.DOWN if int(grid.site(id).get("condition", GridState.Condition.OK)) == GridState.Condition.DOWN \
					else SolaceTideState.Cond.OK
			GridState.SiteStatus.TAKEN:
				st.owned[id] = SolaceTideState.Cond.TAKEN
			GridState.SiteStatus.CLEARED:
				st.pending.append(id)
	var board := board_for(corp, cfg)
	var spokes: Array = board.chain.keys()
	IdSort.sort_ids(spokes)
	for id in ids:
		if id == grid.home_site_id or grid.status_of(id) != GridState.SiteStatus.CLAIMED:
			continue
		var node := StringName(String(grid.site(id).get("node_type", "")))
		if node == NODE_FIREWALL_RELAY and board.spoke_of.has(id):
			st.relays[id] = SolaceTideRules.TYPES[spokes.find(board.spoke_of[id]) % SolaceTideRules.TYPES.size()]
		# v2 (GDD 3.2, M10): a Proxy Relay has no raid effect (no raid proxies).
	for s in corp.city_grid.sites:
		if s == null:
			continue
		if s.objective == RC.SiteObjective.EXPLOIT and campaign.has_exploit(s.exploit_type):
			st.held.append(s.id)
		if s.objective == RC.SiteObjective.HEAT_REDUCTION and not grid.is_corporate(s.id):
			st.obj_done.append(s.id)
	IdSort.sort_ids(st.held)
	IdSort.sort_ids(st.obj_done)
	for o in campaign.living_operatives():
		var site := CampaignRules.stationed_site(campaign, o.id)
		var card := cfg.solace_tide_class_card(o.class_id)
		if site != &"" and not card.is_empty():
			st.deck.append([CLASS_CARD_PREFIX + String(o.id), card[1], card[2]])
			st.station_cards.append(CLASS_CARD_PREFIX + String(o.id))
			st.wild_cards.append(CLASS_CARD_PREFIX + String(o.id))  # M10 Q5w_B: the Safehouse station card is wild (GDD 3.2)
			if o.rank_picks.has(CampaignRules.RANK_PICK_GUARD):  # GDD 5.3: the 2-beam station card
				st.shield_beams[CLASS_CARD_PREFIX + String(o.id)] = cfg.rank_guard_shield_beams
	# M10 Q5w_B: CITY LOST at a fixed INFECTED count, COOL cut (GDD 7.3, 7.5)
	st.city_lost_at = cfg.city_lost_infected_at
	st.cool_cut = true
	st.sort_deck()
	return st


## Writes a played state back: the tide block (the derived class cards dropped), Heat, Schematics, HOME, the Sites' condition
## (a Site the tide took becomes TAKEN: its node, assets and operative are lost) and the outcome (`lost`). Returns events.
static func store_state(campaign: CampaignState, st: SolaceTideState) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var block := SolaceTideState.from_block(st.block_dict())
	var kept: Array = []
	for c in block.deck:
		if not String(c[0]).begins_with(CLASS_CARD_PREFIX):
			kept.append(c)
	block.deck = kept
	campaign.corp_theme.solace.tide = block
	campaign.heat = st.heat
	campaign.schematics = st.schematics
	var grid := campaign.grid
	grid.home_integrity = st.home
	grid.sites[grid.home_site_id]["integrity"] = st.home
	var ids: Array = st.owned.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var s := grid.site(id)
		var cond := int(st.owned[id])
		if cond == SolaceTideState.Cond.TAKEN:
			if grid.is_claimed(id):
				if String(s.get("stationed", "")) != "":
					# v2 port S7 (GDD 3.3, 5.4): the post Site was left DOWN and fell: the operative is wounded.
					var hurt := campaign.get_operative(StringName(String(s["stationed"])))
					if hurt != null:
						hurt.wounded = true
						hurt.on_post = false
					events.append({"type": "wounded", "operative": s["stationed"], "site": id,
						"text": "%s is wounded on TAKEN %s: back to the reserves, sits out the next netrun." % [s["stationed"], id]})
				s["status"] = GridState.SiteStatus.TAKEN
				s["node_type"] = ""
				s["integrity"] = 0
				s["max_integrity"] = 0
				s["condition"] = GridState.Condition.OK
				s["assets"] = []
				s["stationed"] = ""
				events.append({"type": "taken", "site": id, "text": "%s is TAKEN." % id})
		elif grid.is_claimed(id):
			if cond == SolaceTideState.Cond.DOWN and int(s.get("condition", GridState.Condition.OK)) != GridState.Condition.DOWN:
				s["condition"] = GridState.Condition.DOWN
				s["integrity"] = 0
				# GDD 5.4: a post Site left DOWN stays manned (on post until the next raid).
				events.append({"type": "down", "site": id, "text": "%s goes DOWN." % id})
	grid.frozen_links.clear()
	if st.lost != SolaceTideState.LOST_NONE:
		campaign.outcome = CampaignState.Outcome.LOST
		if st.lost == SolaceTideState.LOST_CITY:
			events.append({"type": "city_lost", "text": "CITY LOST: the infection outnumbers the healthy defenses. Campaign lost."})
		else:
			events.append({"type": "campaign_lost", "text": "The home server is BREACHED. Campaign lost."})
	return events


## The Bloom's start arguments for a netrun (R-D): the INFECTED count, the campaign's Heat band and whether a held Exploit gives
## the Virus key. Without a tide the count is 0 and BloomRules.begin changes nothing.
static func front_args(campaign: CampaignState, corp: CorporationData, cfg: CampaignConfigData) -> Dictionary:
	var virus := false
	if corp != null:
		for ex in corp.exploits:
			if ex != null and campaign.has_exploit(ex.exploit_type) and ex.bloom_pace_cut:
				virus = true
	return {"infected": infected_count(campaign), "band": SolaceRaidRules.heat_band_index(campaign, cfg), "virus": virus}


# ------------------------------------------------------------------------------------------------ the raid
## The automatic defense: the placement with the least damage over the forecast's 12 outcomes under HOLD (the config's
## weights; the first of equal ones). Returns {"place": ..., "resp": ["HOLD"]}.
static func auto_plan(ctx: SolaceTideRules.Ctx, st: SolaceTideState, cfg: CampaignConfigData) -> Dictionary:
	var best_place: Dictionary = {"sentries": {}, "ghost": &""}
	var best := -1
	var resp: Array = ["HOLD"]
	for place in SolaceTideRules.placements(ctx, st):
		var score := 0
		for row in SolaceTideRules.forecast(ctx, st, place, resp):
			score += _damage(st, row["result"]["state"], cfg)
		if best < 0 or score < best:
			best = score
			best_place = place
	return {"place": best_place, "resp": resp}


static func _damage(before: SolaceTideState, after: SolaceTideState, cfg: CampaignConfigData) -> int:
	var taken := 0
	var down := 0
	for s in after.owned.keys():
		var was := int(before.owned.get(s, -1))
		var now := int(after.owned[s])
		if now == SolaceTideState.Cond.TAKEN and was != SolaceTideState.Cond.TAKEN:
			taken += 1
		elif now == SolaceTideState.Cond.DOWN and was == SolaceTideState.Cond.OK:
			down += 1
	return maxi(0, before.home - after.home) * cfg.solace_tide_auto_home_weight + taken * cfg.solace_tide_auto_taken_weight \
		+ down * cfg.solace_tide_auto_down_weight


## Plays the pending tide raid out and applies it (SolaceTideRaid: open -> play -> resolve). `pending["plan"]` ({"place",
## "resp"}) is the player's defense; without it the automatic one is used. Returns events.
static func fight(campaign: CampaignState, corp: CorporationData, cfg: CampaignConfigData, _lookup: ContentLookup,
		pending: Dictionary) -> Array[Dictionary]:
	if not active(campaign):
		return []
	var raid := SolaceTideRaid.open(campaign, corp, cfg, pending)
	if raid.over:
		var lost_events := raid.open_events.duplicate()
		lost_events.append({"type": "raid_end", "won": false, "tier": "CITY LOST", "text": "Tide raid %d: CITY LOST in the DECAY." % (raid.raid_idx + 1)})
		return lost_events
	var plan: Dictionary = pending.get("plan", {})
	if plan.is_empty():
		raid.plan_auto()
	else:
		raid.place = plan["place"]
		raid.resp = plan["resp"]
	return raid.resolve()


## True when every Site of `b` has the condition `a` gives it.
static func owned_same(a: Dictionary, b: Dictionary) -> bool:
	for k in b.keys():
		if int(a.get(k, -1)) != int(b[k]):
			return false
	return true


# ------------------------------------------------------------------------------------------------ R-K: retake a TAKEN Site
## R-K (designer 2026-10-26): a won reclaim run on a TAKEN Site of a tide campaign brings the Site back claimed OK at once,
## with `solace_tide_retake_node` installed, for `solace_tide_retake_schematics` and `solace_tide_retake_heat` (the run's
## own Heat is paid by the run). With fewer Schematics, without the node in `lookup` or with the rule off it stays CLEARED
## (claim it again). An Exploit the Cell no longer holds comes back with its Heat, as for any run on its Site
## (SolaceTideRules.netrun_complete). Its INFECTED card stays: DOSE and CLEAN cure it. Called after the Site was cleared.
static func retaken(campaign: CampaignState, corp: CorporationData, cfg: CampaignConfigData, site: SiteData,
		lookup: ContentLookup) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not active(campaign) or not cfg.solace_tide_retake_taken or lookup == null or site == null:
		return events
	var node := lookup.get_content(cfg.solace_tide_retake_node) as NetworkNodeData
	if node == null or campaign.schematics < cfg.solace_tide_retake_schematics or not campaign.grid.is_cleared(site.id):
		return events
	campaign.schematics -= cfg.solace_tide_retake_schematics
	var s := campaign.grid.site(site.id)
	s["status"] = GridState.SiteStatus.CLAIMED
	s["node_type"] = String(node.id)
	s["integrity"] = node.integrity
	s["max_integrity"] = node.integrity
	s["condition"] = GridState.Condition.OK
	s["assets"] = []
	events.append({"type": "retaken", "site": site.id, "node": node.id,
		"text": "%s retaken: claimed again with a %s." % [site.id, node.display_name]})
	if cfg.solace_tide_retake_heat > 0:
		events.append_array(HeatRules.add_heat(campaign, cfg.solace_tide_retake_heat, cfg, "Site retaken"))
	if site.objective == RC.SiteObjective.EXPLOIT and not campaign.has_exploit(site.exploit_type):
		campaign.exploits.append(site.exploit_type)
		events.append({"type": "exploit", "exploit": site.exploit_type, "retake": true,
			"text": "Exploit taken back: %s (%d held)." % [RC.ExploitType.keys()[site.exploit_type], campaign.exploits.size()]})
		events.append_array(HeatRules.add_heat(campaign, cfg.exploit_heat + int(campaign.rule_modifier(cfg, RC.RuleModifierType.EXPLOIT_HEAT)), cfg, "Exploit taken back"))
	return events


# ------------------------------------------------------------------------------------------------ the netrun's close
## The close of every netrun, deaths included (SPEC section 2 and 6): a failed Genome Core breach counts (one retry, then
## the held Exploits are spent), a DOSE card arrives every `dose_every` netruns, the raid Heat levels the Heat has reached
## fire, the cadence counts the netrun and a raid is queued when it is due. `breach_failed` = a run on the Genome Core died.
## Returns events. The campaign's own rules already paid the netrun's Heat, Schematics and Exploit.
static func netrun_closed(campaign: CampaignState, corp: CorporationData, cfg: CampaignConfigData, breach_failed: bool) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not active(campaign) or campaign.is_over():
		return events
	var tide := campaign.corp_theme.solace.tide
	for o in campaign.roster:  # v2 port S7 (GDD 5.4): a wounded operative sat this netrun out
		o.wounded = false
	var core_raid := false
	if breach_failed:
		var scratch := SolaceTideState.new()
		scratch.breach_fails = tide.breach_fails
		if SolaceTideRules.breach_retry(scratch, cfg):
			campaign.exploits.clear()
			core_raid = true  # GDD 11.6: the Genome Core answers the failed retry with a raid at once
			events.append({"type": "exploits_spent", "text": "The breach failed again: Solace patched the Exploits. Take them again."})
		else:
			events.append({"type": "breach_retry", "text": "The breach failed. One more attempt is allowed."})
		tide.breach_fails = scratch.breach_fails
	var n := campaign.runs_completed + campaign.deaths
	if cfg.solace_tide_dose_every > 0 and n % cfg.solace_tide_dose_every == 0:
		SolaceTideRules.add_dose(tide)
		events.append({"type": "dose", "text": "A stolen antidote sample (DOSE) joins the defense deck."})
	var st := load_state(campaign, corp, cfg)
	if not cfg.solace_tide_city_lost_at_raid_end:  # R-I: only a raid's close checks CITY LOST
		SolaceTideRules.check_loss(st)
	if st.lost != SolaceTideState.LOST_NONE:
		events.append_array(store_state(campaign, st))
		return events
	var crossed := tide.heat_crossed
	tide.heat_crossed = false
	st = SolaceTideState.from_block(tide.block_dict())
	var reason := SolaceTideRules.raid_reason(st, cfg, crossed) if SolaceTideRules.note_netrun(st, cfg, crossed) else ""
	var source := RC.RaidTriggerSource.HEAT_THRESHOLD if crossed else RC.RaidTriggerSource.TERRITORY_CLAIM
	if story_raid_due(campaign, cfg, st):  # v2 port S7 (coordinator call for V1): the first raid is a story raid
		reason = REASON_STORY
		source = RC.RaidTriggerSource.STORY
	if core_raid:  # M10 NR6: a Core raid at the next raid slot; one already pending becomes it (the raid slot is taken once)
		reason = REASON_CORE
		source = RC.RaidTriggerSource.CORE
		if not campaign.pending_raids.is_empty():
			campaign.pending_raids[0]["source"] = source
			campaign.pending_raids[0]["cadence"] = reason
			events.append({"type": "raid_pending", "raid_id": campaign.pending_raids[0].get("raid_id", ""), "cadence": reason,
				"text": "The Genome Core answers: the coming raid is a Core raid (%s)." % _reason_text(reason, cfg, st)})
	if reason == REASON_STORY and not first_raid_has_site(campaign, corp, cfg):
		reason = ""  # V1j (R11): the first raid waits for a live Site (a raid with no Site is a flat hit with no decision, GDD 7.2 PLAN)
	if reason != "" and campaign.pending_raids.is_empty():  # at most one raid is pending
		var raid := CampaignRules.tide_raid_for(corp, crossed)
		campaign.pending_raids.append({"raid_id": String(raid.id) if raid != null else "", "source": source,
			"site_id": "", "corporation": String(campaign.corporation_id), "model": "tide", "cadence": reason})
		events.append({"type": "raid_pending", "raid_id": raid.id if raid != null else &"", "cadence": reason,
			"text": "A tide raid is coming (%s)." % _reason_text(reason, cfg, st)})
	tide.netruns_since_raid = st.netruns_since_raid
	return events


## v2 port S7: the cadence word of the story raid (the first raid of a v2 campaign).
const REASON_STORY := "STORY"
## P1 (GDD 11.6): the cadence tag of the Core raid a failed breach retry queues.
const REASON_CORE := "CORE"


## V1j (R11, coordinator call): false while no raid has been fought and no claimed Site stands OK. The first raid (the story raid
## or any other) is then not queued yet: PLAN places sentries on live owned Sites, so a raid with none has one outcome and no
## decision. The cadence keeps counting, so the raid comes at the first netrun close with a Site claimed. True once a raid was fought.
static func first_raid_has_site(campaign: CampaignState, corp: CorporationData, cfg: CampaignConfigData) -> bool:
	if raids_fought(campaign) > 0:
		return true
	var st := load_state(campaign, corp, cfg)
	if st == null:
		return true
	for id in st.owned:
		if int(st.owned[id]) == SolaceTideState.Cond.OK:
			return true
	return false


## v2 port S7 (coordinator call for V1, config story_raid_after_netruns): a v2 campaign that has fought no raid queues a
## story raid once that many netruns have closed (`st` = the tide block after this netrun was counted). It hits at the
## story band (`trigger_band`); the raid's start resets the cadence, so later raids follow it.
static func story_raid_due(campaign: CampaignState, cfg: CampaignConfigData, st: SolaceTideState) -> bool:
	return cfg.story_raid_after_netruns > 0 and raids_fought(campaign) == 0 \
		and st.netruns_since_raid >= cfg.story_raid_after_netruns


static func _reason_text(reason: String, cfg: CampaignConfigData, st: SolaceTideState) -> String:
	match reason:
		REASON_STORY:
			return "the corporation answers the first netrun"
		REASON_CORE:
			return "the Genome Core answers the failed breach, HOME takes %d" % cfg.core_raid_home_hit
		"MAJOR":
			return "Heat level crossed"
		"HEAT":
			return "%d Heat gained since the last raid" % st.heat_gained
	return "%d netruns since the last raid" % cfg.tide_raid_backstop_netruns


# ------------------------------------------------------------------------------------------------ the Armory (R-C)
## An Armory asset becomes a defense card (R-C): the type and verb come from its asset type (config). `guaranteed`: the asset was
## won at an Elite or the layer-4 Rack, so the card is dealt first into the next raid hand (GDD 7.2; v1 only, a v2 campaign ignores it). Returns the card or [].
static func asset_banked(campaign: CampaignState, cfg: CampaignConfigData, lookup: ContentLookup, asset_id: StringName,
		guaranteed: bool = false) -> Array:
	if not active(campaign) or lookup == null:
		return []
	var asset := lookup.get_content(asset_id) as DefenseAssetData
	if asset == null:
		return []
	var tide := campaign.corp_theme.solace.tide
	var tv := cfg.solace_tide_asset_card(int(asset.asset_type))
	# v2 (GDD 7.2, M10): an Elite / layer-4 Rack card goes to the defense deck but is no longer dealt first.
	SolaceTideRules.add_asset(tide, String(tv[0]), String(tv[1]), false)
	return _newest_asset_card(tide)


## R3 (GDD 7.2): an Elite fight was won; one GUARD card joins the campaign's defense deck (cap `elite_guard_cap`). Returns the card
## [id, type, verb] or [] (no tide, cap reached).
static func elite_won(campaign: CampaignState, cfg: CampaignConfigData) -> Array:
	if not active(campaign):
		return []
	return SolaceTideRules.add_elite_guard(campaign.corp_theme.solace.tide, cfg, campaign.campaign_seed)


static func _newest_asset_card(tide: SolaceTideState) -> Array:
	var id := "a%02d" % (tide.asset_n - 1)
	for c in tide.deck:
		if c[0] == id:
			return c
	return []


# ------------------------------------------------------------------------------------------------ the HQ step
## The CLEAN purchase's price (config).
static func clean_price(cfg: CampaignConfigData) -> int:
	return cfg.solace_tide_clean_price


## Why CLEAN is refused ("" when allowed): no tide, no INFECTED card, or too few Schematics.
static func clean_error(campaign: CampaignState, cfg: CampaignConfigData) -> String:
	if not active(campaign):
		return "This campaign has no infection."
	if infected_count(campaign) <= 0:
		return "No district is infected."
	if campaign.schematics < clean_price(cfg):
		return "CLEAN costs %d Schematics." % clean_price(cfg)
	return ""


## CLEAN (SPEC section 6): pays the price and removes the highest-id INFECTED card. Returns events.
static func clean(campaign: CampaignState, cfg: CampaignConfigData) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var err := clean_error(campaign, cfg)
	if err != "":
		events.append({"type": "refused", "text": err})
		return events
	var tide := campaign.corp_theme.solace.tide
	var worst := ""
	for c in tide.deck:
		if c[2] == SolaceTideState.VERB_WOUND and String(c[0]) > worst:
			worst = c[0]
	tide.remove_card(worst)
	campaign.schematics -= clean_price(cfg)
	events.append({"type": "clean", "card": worst, "cost": clean_price(cfg),
		"text": "CLEAN: one infected district is cured (-%d Schematics)." % clean_price(cfg)})
	return events


## The damage of one raid outcome in the automatic defense's weights (HOME points, newly TAKEN and newly DOWN Sites): what the
## tide screen ranks a response by. 0 is untouched; lower is better.
static func damage_of(before: SolaceTideState, after: SolaceTideState, cfg: CampaignConfigData) -> int:
	return _damage(before, after, cfg)
